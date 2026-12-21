--!strict
-- Lobby  (server service)
--
-- OWNS: the lobby courtyard (config/LobbyLayout): placing its model, its collision and the
--   spawn. Going to the map is services/Rounds'.
-- HOW: the model (tools/blender/lobby.py, imported by the user into
--   ServerStorage.Skullduggery.Rooms.Lobby) is placed with its anchor on LobbyLayout.Centre and
--   turned round like every museum room (Blender's export arrives turned 180 degrees), then
--   dressed by services/Museum (palette, glow, lamps, sign lettering). None of its meshes
--   collide: invisible boxes and cylinders from the layout do, which needs no CollisionFidelity
--   step in Edit after an import. Without the model the collision still builds (a bare floor and
--   walls), so the lobby works before the import.
-- THE SIDE MENU'S INVENTORY AND SHOP take you to their pads (the user, 2026-12-07: "if I click
--   items, it should just take me there... If I click shop, it takes me to the shop"): `LobbyGo`
--   puts your body on the pad, turned the way the pad faces (the courtyard for the inventory, the
--   counter for the shop); the pad opens its folder on your screen. In the lobby only.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Net = require(ReplicatedStorage.Shared.net)
local Layout = require(ReplicatedStorage.Shared.config.LobbyLayout)
local Museum = require(script.Parent.Museum)
local AntiCheat = require(script.Parent.AntiCheat)
local outskirts = require(script.outskirts)

local log = Logger.new("Lobby")

local Lobby = {}

local C = Layout.Centre

-- Blender (x, y, z) from the courtyard's centre -> the world
local function at(t: { number }): Vector3
	return C + Vector3.new(t[1], t[3], -t[2])
end

local function solid(name: string, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = true
	p.CanQuery = true -- the torch's light stops on it (controllers/TorchShaft)
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Parent = parent
	return p
end

local function buildCollision(folder: Folder)
	for k, b in Layout.Boxes do
		local p = solid("Box" .. k, folder)
		p.Size = Vector3.new(b.size[1], b.size[3], b.size[2])
		p.Position = at(b.at)
	end
	if not Layout.HallOpen then -- the hall's doors are shut
		local d = Layout.HallDoor
		local p = solid("HallDoor", folder)
		p.Size = Vector3.new(d.size[1], d.size[3], d.size[2])
		p.Position = at(d.at)
	end
	for k, c in Layout.Cylinders do
		local p = solid("Cylinder" .. k, folder)
		p.Shape = Enum.PartType.Cylinder
		p.Size = Vector3.new(c.h, c.r * 2, c.r * 2)
		-- a cylinder part runs along its X axis: stand it up
		p.CFrame = CFrame.new(at(c.at)) * CFrame.Angles(0, 0, math.pi / 2)
	end
end

local function placeModel(folder: Folder): boolean
	local store = ServerStorage:FindFirstChild("Skullduggery")
	local rooms = store and store:FindFirstChild("Rooms")
	local src = rooms and rooms:FindFirstChild("Lobby")
	if src == nil or not src:IsA("Model") then
		log:warn("no lobby model yet: import Lobby.fbx into ServerStorage.Skullduggery.Rooms.Lobby")
		return false
	end
	local m = src:Clone()
	local anchor = m:FindFirstChild("Lobby_Anchor", true)
	if anchor == nil or not anchor:IsA("BasePart") then
		log:warn("lobby model has no Lobby_Anchor")
		return false
	end
	m:PivotTo(
		CFrame.new(C) * CFrame.Angles(0, math.pi, 0) * CFrame.new(-anchor.Position) * m:GetPivot()
	)
	anchor:Destroy()
	Museum.dress(m, "Lobby", Layout.Model, C)
	m.Name = "LobbyModel"
	m.Parent = folder
	return true
end

-- NOTHING BEHIND THE INVENTORY'S PAD (the user, 2026-12-19: "when I walk to this back part here,
-- the inventory switches off. I just shouldn't be able to walk... to the back... I move forward
-- and out of the inventory"): an unseen wall just behind the half pad's straight edge (the strip
-- between it and the mirror), as wide as the pad and a bit, so the only way off it is forward,
-- out into the courtyard (controllers/Wardrobe's Pad.still keeps it open to 1 stud behind)
local function blockAlcove(folder: Folder)
	local pad = Layout.DressingPad
	local back = 0.6 -- studs behind the straight edge
	local wide = pad.radius * 2 + 1
	local p = solid("InventoryBack", folder)
	p.CanQuery = false -- (no camera or torch ray stops on it)
	local o = Vector3.new(pad.open[1], 0, -pad.open[2]).Unit
	local edge = at({ pad.at[1] - pad.open[1] * back, pad.at[2] - pad.open[2] * back, 6 })
	p.Size = Vector3.new(0.4, 12, wide)
	p.CFrame = CFrame.lookAt(edge, edge + o) * CFrame.Angles(0, math.pi / 2, 0)
end

-- the pads (half pads: you're put a little in from the straight edge), and the way you face on each
-- (world)
local function standOn(pad: { at: { number }, open: { number }, radius: number }): { number }
	return {
		pad.at[1] + pad.open[1] * pad.radius * 0.45,
		pad.at[2] + pad.open[2] * pad.radius * 0.45,
	}
end
local PADS = {
	Inventory = { at = standOn(Layout.DressingPad), face = Vector3.new(1, 0, 0) },
	Shop = { at = standOn(Layout.ShopPad), face = Vector3.new(1, 0, 0) },
}
local lastGo: { [Player]: number } = {}

local function go(player: Player, where: any)
	local pad = if type(where) == "string" then (PADS :: any)[where] else nil
	local c = player.Character
	local root = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	if pad == nil or root == nil or hum == nil or hum.Health <= 0 then
		return
	end
	if player:GetAttribute("InRound") == true or os.clock() - (lastGo[player] or 0) < 1 then
		return
	end
	lastGo[player] = os.clock()
	-- (standing: the root's height over the floor)
	local up = hum.HipHeight + root.Size.Y / 2 + 0.2
	local p = at({ pad.at[1], pad.at[2], 0.1 }) + Vector3.new(0, up, 0)
	root.AssemblyLinearVelocity = Vector3.zero
	c:PivotTo(CFrame.lookAt(p, p + pad.face) * (root.CFrame:ToObjectSpace(c:GetPivot())))
	AntiCheat.moved(player, root.Position)
end

function Lobby.init()
	Net.listen("LobbyGo", go)
	game:GetService("Players").PlayerRemoving:Connect(function(p)
		lastGo[p] = nil
	end)
end

function Lobby.start()
	local folder = Instance.new("Folder")
	folder.Name = "Lobby"
	buildCollision(folder)
	blockAlcove(folder)
	local placed = placeModel(folder)
	outskirts(folder:FindFirstChild("LobbyModel"), folder)
	if Layout.SpawnHere then
		local spawn = Instance.new("SpawnLocation")
		spawn.Name = "LobbySpawn"
		spawn.Anchored = true
		spawn.Size = Vector3.new(8, 1, 8)
		local p = at({ Layout.Spawn[1], Layout.Spawn[2], -0.4 })
		spawn.CFrame = CFrame.lookAt(p, p + Vector3.new(0, 0, -1)) -- facing north, at the tree
		spawn.Transparency = 1
		spawn.CanCollide = false
		spawn.CanQuery = false
		spawn.Duration = 0
		spawn.Neutral = true
		spawn.Parent = folder
		for _, d in workspace:GetDescendants() do
			if d:IsA("SpawnLocation") and d ~= spawn then
				d.Enabled = false
			end
		end
	end
	folder.Parent = workspace
	log:info("built", { model = placed })
end

return Lobby
