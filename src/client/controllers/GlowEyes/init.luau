--!strict
-- GlowEyes  (client controller)  Skullduggery
--
-- OWNS: the eyes that light up red when a torch shines on them (the user, 2026-11-24: "have the
--   eyes on the T-Rex glow when you shine on them"). services/Museum puts each modelled room's
--   eye balls (MuseumLayout.ModelledRoom.glowEyes) in their sockets, hidden and tagged GlowEye;
--   this checks every switched-on torch each frame, and an eye inside a torch's beam with
--   nothing in between fades up to red, with a little red light; out of every beam it fades
--   back out. Your own torch's beam turns to the middle of your screen (controllers/TorchShaft),
--   so yours is taken from your view; everyone else's points straight out of its lens.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Layout = require(ReplicatedStorage.Shared.config.MuseumLayout)

local CFG = Layout.GlowEyes
local TAG = "GlowEye"

local GlowEyes = {}

type Eye = { part: BasePart, light: PointLight, lit: number, seenAt: number }

local eyes: { [BasePart]: Eye } = {}

local function add(part: Instance)
	if not part:IsA("BasePart") or eyes[part] then
		return
	end
	local light = part:FindFirstChildOfClass("PointLight")
	if light == nil then
		return
	end
	eyes[part] = { part = part, light = light, lit = 0, seenAt = -math.huge }
end

-- every switched-on torch: where its beam starts and which way it points
local function beams(): { { from: Vector3, dir: Vector3, ignore: Model } }
	local out = {}
	local me = Players.LocalPlayer
	for _, player in Players:GetPlayers() do
		local char = player.Character
		local tool = char and char:FindFirstChildOfClass("Tool")
		if char and tool and tool:GetAttribute("On") == true then
			for _, d in tool:GetDescendants() do
				if
					d:IsA("Beam")
					and d.Name == "Shaft"
					and d.Parent
					and d.Parent:IsA("BasePart")
				then
					local lens = d.Parent :: BasePart
					local dir = lens.CFrame.ZVector
					local from = lens.Position
					if player == me then
						local cam = workspace.CurrentCamera
						dir = cam.CFrame.LookVector
						from = cam.CFrame.Position
					end
					table.insert(out, { from = from, dir = dir, ignore = char })
					break
				end
			end
		end
	end
	return out
end

local function shone(eye: Eye, list: { { from: Vector3, dir: Vector3, ignore: Model } }): boolean
	local cosCone = math.cos(math.rad(CFG.coneDegrees))
	for _, b in list do
		local to = eye.part.Position - b.from
		local dist = to.Magnitude
		if dist < CFG.reach and dist > 0.1 and to.Unit:Dot(b.dir) >= cosCone then
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances = { b.ignore, eye.part }
			local hit = workspace:Raycast(b.from, to.Unit * (dist - CFG.skullDepth), params)
			if hit == nil then
				return true
			end
		end
	end
	return false
end

function GlowEyes.init() end

function GlowEyes.start()
	for _, p in CollectionService:GetTagged(TAG) do
		add(p)
	end
	CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(p)
		eyes[p :: BasePart] = nil
	end)
	RunService.RenderStepped:Connect(function(dt)
		if next(eyes) == nil then
			return
		end
		local now = os.clock()
		local list = beams()
		for _, eye in eyes do
			if #list > 0 and shone(eye, list) then
				eye.seenAt = now
			end
			local want = if now - eye.seenAt < CFG.holdSeconds then 1 else 0
			local rate = dt / (if want > eye.lit then CFG.fadeInSeconds else CFG.fadeOutSeconds)
			eye.lit = if want > eye.lit
				then math.min(want, eye.lit + rate)
				else math.max(want, eye.lit - rate)
			eye.part.Transparency = 1 - eye.lit
			eye.light.Brightness = CFG.light * eye.lit
		end
	end)
end

return GlowEyes
