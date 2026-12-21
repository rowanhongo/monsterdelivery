--!strict
-- Doors  (client controller)  Skullduggery
--
-- OWNS: swinging the museum's swing doors on this screen and their creak. services/Doors
--   builds them and sets each door model's "Open" attribute (-1, 0, 1: which side of the
--   wall they swing to); this turns each leaf on its hinge, smoothly, and plays the creak
--   from the doorway every time they open (the user, 2026-11-24: "if someone passes here,
--   anyone in the rooms close will hear it"): a 3D sound, so it is quieter further away and
--   gone past SwingDoor.hearStuds.
-- Your own approach opens a door on your screen at once, by the same rule as the server's
--   (SwingDoor.nearStuds plus leadSeconds of your speed), without waiting for the server's
--   word to come back over the network: that round trip was the "slight delay when I get
--   there" (the user, 2026-11-24). Everyone else's doors follow the server's "Open".
-- While the murder tour runs (workspace "NightPhase" is "Night") your own approach opens nothing:
--   the doors stay shut and the doorway is blocked (services/Doors).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local AudioBus = require(ReplicatedStorage.Shared.util.AudioBus)
local Layout = require(ReplicatedStorage.Shared.config.MuseumLayout)

local TAG = "SwingDoor"
local LEAVE_MARGIN = 3 -- studs past the reach before your own opening lets go (no flicker at the edge)

local Doors = {}

type Leaf = { model: Model, hinge: Vector3, closed: CFrame, extend: Vector3 }

-- a leaf turned `degrees` about the upright through its hinge
local function turned(l: Leaf, degrees: number): CFrame
	local hinge = CFrame.new(l.hinge)
	return hinge
		* CFrame.fromAxisAngle(Vector3.yAxis, math.rad(degrees))
		* hinge:Inverse()
		* l.closed
end

-- which way this leaf turns to swing toward `side` of the wall: the turn that carries the
-- leaf over to that side
local function signFor(l: Leaf, toward: Vector3): number
	local probe = CFrame.fromAxisAngle(Vector3.yAxis, math.rad(30)):VectorToWorldSpace(l.extend)
	return if probe:Dot(toward) > 0 then 1 else -1
end

local function watch(model: Instance)
	if not model:IsA("Model") then
		return
	end
	local cfg = Layout.SwingDoor
	local leaves: { Leaf } = {}
	for _, m in model:GetChildren() do
		local hinge, extend = m:GetAttribute("Hinge"), m:GetAttribute("Extend")
		if m:IsA("Model") and typeof(hinge) == "Vector3" and typeof(extend) == "Vector3" then
			table.insert(
				leaves,
				{ model = m, hinge = hinge, closed = m:GetPivot(), extend = extend }
			)
		end
	end
	local normal = model:GetAttribute("Normal")
	if #leaves == 0 or typeof(normal) ~= "Vector3" then
		return
	end

	-- the creak, from the middle of the doorway at head height
	local anchor = Instance.new("Attachment")
	anchor.Name = "CreakFrom"
	local mid = Vector3.zero
	for _, l in leaves do
		mid += l.hinge
	end
	anchor.WorldPosition = mid / #leaves + Vector3.new(0, 6, 0)
	anchor.Parent = workspace.Terrain
	local creak = Instance.new("Sound")
	creak.SoundId = cfg.creak
	creak.Volume = cfg.creakVolume
	creak.RollOffMode = Enum.RollOffMode.InverseTapered
	creak.RollOffMinDistance = 8
	creak.RollOffMaxDistance = cfg.hearStuds
	AudioBus.route(creak, AudioBus.SFX)
	creak.Parent = anchor

	-- how far open, 0 to 1, and toward which side
	local amount = Instance.new("NumberValue")
	local side = 0
	local tween: Tween? = nil
	local function pose()
		for _, l in leaves do
			local sign = if side == 0 then 1 else signFor(l, normal * side)
			l.model:PivotTo(turned(l, sign * cfg.openDegrees * amount.Value))
		end
	end
	amount.Changed:Connect(pose)

	-- the swing as shown: 0 shut, or the side it is open to
	local shown = 0
	local function swing(to: number, seconds: number)
		if to == shown then
			return
		end
		if tween then
			tween:Cancel()
		end
		local wasShut = shown == 0
		shown = to
		if to ~= 0 then
			side = to
			if wasShut then
				creak.TimePosition = 0
				creak:Play()
			end
			tween = TweenService:Create(
				amount,
				TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ Value = 1 }
			)
		else
			tween = TweenService:Create(
				amount,
				TweenInfo.new(cfg.closeSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut),
				{ Value = 0 }
			)
		end
		(tween :: Tween):Play()
	end

	local centre = mid / #leaves
	-- this door's reach (the Storeroom's is shorter), else the shared one
	local nearAttr, leadAttr = model:GetAttribute("Near"), model:GetAttribute("Lead")
	local near = if type(nearAttr) == "number" then nearAttr else cfg.nearStuds
	local lead = if type(leadAttr) == "number" then leadAttr else cfg.leadSeconds
	local fastestAttr = model:GetAttribute("Fastest")
	local fastest = if type(fastestAttr) == "number" then fastestAttr else cfg.fastestSeconds
	local mine = 0 -- the side your own approach opened it to, or 0
	local mySeconds = cfg.openSeconds
	local function server(): number
		local open = model:GetAttribute("Open")
		return if type(open) == "number" then open else 0
	end
	local function serverSeconds(): number
		local t = model:GetAttribute("OpenSeconds")
		return if type(t) == "number" then t else cfg.openSeconds
	end
	-- what this screen should show: open for you the moment you're in reach (already open the
	-- server's way, it stays that way: never flipped in your face), else the server's word
	local function reconcile()
		if mine ~= 0 then
			if shown == 0 then
				swing(mine, mySeconds)
			end
		elseif server() ~= 0 then
			if shown == 0 then
				swing(server(), serverSeconds())
			end
		else
			swing(0, cfg.closeSeconds)
		end
	end
	model:GetAttributeChangedSignal("Open"):Connect(reconcile)

	local step = RunService.Heartbeat:Connect(function()
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local was = mine
		if root == nil or workspace:GetAttribute("NightPhase") == "Night" then
			mine = 0
		else
			local off = root.Position - centre
			local flat = Vector3.new(off.X, 0, off.Z).Magnitude
			local v = root.AssemblyLinearVelocity
			local speed = Vector3.new(v.X, 0, v.Z).Magnitude
			local reach = near + speed * lead
			if math.abs(off.Y) >= 16 then
				flat = math.huge -- another floor
			end
			if mine == 0 and flat < reach then
				-- away from you, as the server would swing it
				mine = if off:Dot(normal) > 0 then -1 else 1
				local arrive = math.max(flat - 2, 0) / math.max(speed, 1)
				mySeconds = math.clamp(arrive, fastest, math.max(fastest, cfg.openSeconds))
			elseif mine ~= 0 and flat > reach + LEAVE_MARGIN then
				mine = 0
			end
		end
		if mine ~= was then
			reconcile()
		end
	end)
	model.AncestryChanged:Connect(function(_, parent)
		if parent == nil then
			step:Disconnect()
			anchor:Destroy()
		end
	end)
	-- already open when this screen joined: show it open, without a creak
	if server() ~= 0 then
		side = server()
		shown = side
		amount.Value = 1
	end
end

function Doors.init() end

function Doors.start()
	if not RunService:IsClient() then
		return
	end
	for _, m in CollectionService:GetTagged(TAG) do
		task.spawn(watch, m)
	end
	CollectionService:GetInstanceAddedSignal(TAG):Connect(watch)
end

return Doors
