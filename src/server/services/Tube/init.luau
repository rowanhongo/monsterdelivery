--!strict
-- Tube  (server service)
--
-- OWNS: The HQ updraft tube, the only way between floors in both directions (D22, D25).
--   One "Choose floor" prompt inside the tube on every floor. Triggering it tells that
--   player's client to open the floor menu (TubeMenuOpened). The client answers with
--   RideTube(floor); the server checks the player is standing in the tube, then carries
--   them up or down the shaft and sets them down facing the doorway of that floor.
--
--   init()   wiring: bind remotes. Must not yield.
--   start()  waits for the HQ model, then builds the prompts.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local HqLayout = require(ReplicatedStorage.Shared.config.HqLayout)
local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Net = require(ReplicatedStorage.Shared.net)

local log = Logger.new("Tube")

local SPEED = 45 -- studs per second up or down the shaft
local SETTLE = 0.35 -- seconds to drift to the centre before rising
local REACH = 9 -- how far outside the tube wall a rider may stand when asking

local Tube = {}

local riding: { [Player]: boolean } = {}
local pivot: CFrame? = nil

local function floorStand(floor: number): Vector3
	local f = HqLayout.FLOORS[floor]
	-- just outside the doorway (the shaft itself is open, you would fall), feet on the tiles (R6 root sits 3 above the feet)
	local p = assert(pivot, "tube has no HQ pivot")
	return HqLayout.world(p, 0, -(HqLayout.TUBE_RADIUS + 5), f.Z + HqLayout.TILE_TOP + 3)
end

local function centreAt(floor: number): Vector3
	local f = HqLayout.FLOORS[floor]
	return HqLayout.world(assert(pivot, "tube has no HQ pivot"), 0, 0, f.Z + HqLayout.TILE_TOP + 3)
end

-- Which floor the root is standing on, if it is inside (or right at) the tube.
local function floorInTube(root: BasePart): number?
	local p = assert(pivot, "tube has no HQ pivot")
	local here = p:PointToObjectSpace(root.Position) -- (-x, z, y) in Blender terms
	if math.sqrt(here.X * here.X + here.Z * here.Z) > HqLayout.TUBE_RADIUS + REACH then
		return nil
	end
	local best, bestGap = nil, math.huge
	for i, f in HqLayout.FLOORS do
		local gap = math.abs(here.Y - (f.Z + HqLayout.TILE_TOP + 3))
		if gap < bestGap then
			best, bestGap = i, gap
		end
	end
	return if bestGap < 8 then best else nil
end

local function ride(player: Player, floor: number)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root == nil or riding[player] then
		return
	end
	local from = floorInTube(root)
	if from == nil or from == floor then
		log:debug("ride refused", { player = player.UserId, from = from, to = floor })
		return
	end
	riding[player] = true
	local p = assert(pivot, "tube has no HQ pivot")
	local face = HqLayout.world(p, 0, -100, 0) - HqLayout.world(p, 0, 0, 0) -- toward the doorway
	local start, top = centreAt(from), centreAt(floor)
	local look = Vector3.new(face.X, 0, face.Z).Unit
	root.Anchored = true
	local function go(to: Vector3, t: number)
		local tw = TweenService:Create(
			root,
			TweenInfo.new(t, Enum.EasingStyle.Sine),
			{ CFrame = CFrame.lookAt(to, to + look) }
		)
		tw:Play()
		tw.Completed:Wait()
	end
	go(start, SETTLE)
	go(top, math.abs(top.Y - start.Y) / SPEED)
	go(floorStand(floor), SETTLE)
	root.Anchored = false
	root.AssemblyLinearVelocity = Vector3.zero
	riding[player] = nil
	log:info("rode", { player = player.UserId, from = from, to = floor })
end

local function buildPrompts(model: Model)
	local folder = Instance.new("Folder")
	folder.Name = "TubePrompts"
	for i, f in HqLayout.FLOORS do
		local anchor = Instance.new("Part")
		anchor.Name = "Floor" .. i
		anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch =
			true, false, false, false
		anchor.Transparency = 1
		anchor.Size = Vector3.new(1, 1, 1)
		anchor.Position = HqLayout.world(model:GetPivot(), 0, -(HqLayout.TUBE_RADIUS + 2), f.Z + 5)
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Choose floor"
		prompt.ObjectText = "Updraft"
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 12
		prompt.RequiresLineOfSight = false
		prompt.Parent = anchor
		prompt.Triggered:Connect(function(player)
			if not riding[player] then
				Net.fireClient("TubeMenuOpened", player, i)
			end
		end)
		anchor.Parent = folder
	end
	folder.Parent = model
end

function Tube.init()
	Net.listen("RideTube", function(player, floor)
		if
			type(floor) ~= "number"
			or floor % 1 ~= 0
			or HqLayout.FLOORS[floor] == nil
			or pivot == nil
		then
			return
		end
		task.spawn(ride, player, floor)
	end)
	game:GetService("Players").PlayerRemoving:Connect(function(player)
		riding[player] = nil
	end)
end

function Tube.start()
	local model = HqLayout.findModel() or workspace:WaitForChild(HqLayout.MODEL_NAME, 30) :: Model?
	if model == nil then
		log:warn("no HQ model; tube disabled", { name = HqLayout.MODEL_NAME })
		return
	end
	pivot = model:GetPivot()
	buildPrompts(model)
	log:info("ready", { floors = #HqLayout.FLOORS })
end

return Tube
