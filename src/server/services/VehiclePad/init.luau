--!strict
-- VehiclePad  (server service, D78)
--
-- OWNS: the round display pad in the back-left corner of every pod, with the owner's equipped
--   vehicle floating over it. The server places the pad and the vehicle; every client spins
--   and bobs anything tagged "VehicleFloat" (client VehiclePad), so the motion is smooth.
--   The pad shows the owner's parked vehicle (the "Vehicle" attribute, Vehicles service), or
--   nothing yet; its Equip prompt parks one you own. Pad colour comes later.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Greybox = require(ReplicatedStorage.Shared.util.Greybox)
local Palette = require(ReplicatedStorage.Shared.config.Palette)

local Station = require(script.Parent.Station) :: any

local VehiclePad = {}

local SPOT = Vector3.new(-13.5, 0, 14.5) -- pod-local: back-left corner (the front is -Z)
local GLOW = Palette.Core.PostboxTeal -- the ring and field; pad colours later
local HOVER = 3.5 -- studs above the pad top
local SIZE = 1.4 -- the pad is modelled 10 across; this makes it 14 so the vehicle sits inside the field

local PAD_COLOURS = {
	Top = Color3.fromHex("#E9DCC6"),
	Drum = Color3.fromHex("#D8BE97"),
	Foot = Color3.fromHex("#3B2A4A"),
}
local WALL = 32 -- beams round the force field

-- the force field: a ring of flat beams round the pad, solid-ish at the bottom and fading to
-- nothing at the top, so there is no lid (a cylinder part always draws a solid top)
local function field(parent: Instance, bottom: Vector3, radius: number, height: number)
	local anchor = Greybox.part(parent, "Field", CFrame.new(bottom), Vector3.one, GLOW, {
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
	})
	local width = 2 * math.pi * radius / WALL * 1.08
	for i = 1, WALL do
		local a = i / WALL * math.pi * 2
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		local at = bottom + out * radius
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Parent, a1.Parent = anchor, anchor
		-- the beam's face points along each attachment's secondary axis: outward
		a0.WorldCFrame = CFrame.fromMatrix(at, Vector3.yAxis, out)
		a1.WorldCFrame = CFrame.fromMatrix(at + Vector3.new(0, height, 0), Vector3.yAxis, out)
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = a0, a1
		beam.Width0, beam.Width1 = width, width
		beam.FaceCamera = false
		beam.Segments = 1
		beam.LightEmission = 0.6
		beam.Color = ColorSequence.new(GLOW)
		beam.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.55),
			NumberSequenceKeypoint.new(0.6, 0.85),
			NumberSequenceKeypoint.new(1, 1),
		})
		beam.Parent = anchor
	end
end

local function template(id: string): BasePart?
	local folder = ServerStorage:FindFirstChild("Vehicles")
	local v = folder and folder:FindFirstChild(id)
	return v :: BasePart?
end

-- every pod has the pedestal and its glow ring, claimed or not
local function pedestal(pod: any)
	local f = Greybox.folder(pod.Folder, "VehiclePad")
	local base = pod.Frame * CFrame.new(SPOT)
	-- the modelled pedestal (tools/blender/vehicle_pad.py, pivot at its base, top at 2.6)
	local pad = ServerStorage:WaitForChild("PodProps"):WaitForChild("VehiclePad"):Clone()
	pad:ScaleTo(pad:GetScale() * SIZE)
	pad:PivotTo(base)
	-- the lighting shows surfaces about twice as bright, so these are a step darker than the
	-- Blender preview's cream and paper shade to land on the same look
	for _, p in pad:GetDescendants() do
		if p:IsA("BasePart") and PAD_COLOURS[p.Name] then
			p.Color = PAD_COLOURS[p.Name]
			p.CastShadow = p.Name == "Drum"
		end
	end
	pad.Parent = f
	-- a glowing band hugging the bottom of the drum, and a force field round the vehicle
	local soft = { CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }
	soft.Material = Enum.Material.Neon
	Greybox.disc(
		f,
		"Glow",
		(base * CFrame.new(0, 0.65 * SIZE, 0)).Position,
		10.45 * SIZE,
		0.4,
		GLOW,
		soft
	)
end

-- the hologram (force field and floating vehicle) only while someone owns the pod
local owned: { [Player]: Instance } = {}

local function build(player: Player)
	local pod
	for _ = 1, 100 do
		pod = Station.pod(player)
		if pod then
			break
		end
		task.wait(0.2)
	end
	if
		pod == nil
		or player.Parent == nil
		or pod.Folder:WaitForChild("VehiclePad"):FindFirstChild("Hologram")
	then
		return
	end
	local f = Greybox.folder(pod.Folder.VehiclePad, "Hologram")
	owned[player] = f
	local top = (pod.Frame * CFrame.new(SPOT) * CFrame.new(0, 2.6 * SIZE, 0)).Position
	field(f, top, 4.4 * SIZE, 9)
	-- E to park a vehicle you own here (shown only while there is one to park)
	local anchor =
		Greybox.part(f, "EquipSpot", CFrame.new(top + Vector3.new(0, 2, 0)), Vector3.one, GLOW, {
			Transparency = 1,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
		})
	local prompt = Greybox.prompt(anchor, "Equip", "Vehicle")
	prompt.MaxActivationDistance = 14
	prompt.Enabled = false
	prompt.Triggered:Connect(function(who)
		if who == player then
			local Vehicles = require(script.Parent.Vehicles) :: any
			Vehicles.equip(player)
		end
	end)
	VehiclePad.refresh(player)
end

-- the parked vehicle floating over the owner's pad, and whether the Equip prompt shows
function VehiclePad.refresh(player: Player)
	local f = owned[player]
	if f == nil then
		return
	end
	local old = f:FindFirstChild("Vehicle")
	if old then
		old:Destroy()
	end
	local spot = f:FindFirstChild("EquipSpot") :: BasePart?
	local Vehicles = require(script.Parent.Vehicles) :: any
	local prompt = spot and spot:FindFirstChildOfClass("ProximityPrompt")
	if prompt then
		prompt.Enabled = Vehicles.canEquip(player)
	end
	local id = player:GetAttribute("Vehicle")
	local src = type(id) == "string" and template(id)
	if spot and src then
		local v = src:Clone()
		v.Anchored, v.CanCollide, v.CanTouch, v.CanQuery = true, false, false, false
		local mesh = v:FindFirstChildOfClass("SpecialMesh")
		if mesh then
			mesh.Scale *= 2 -- big enough to read across the pod
		end
		local home = spot.Position + Vector3.new(0, HOVER - 2, 0)
		v.CFrame = CFrame.new(home)
		v:SetAttribute("Home", home)
		v.Name = "Vehicle"
		CollectionService:AddTag(v, "VehicleFloat")
		v.Parent = f
	end
end

function VehiclePad.init() end

-- PARKED: the pad comes back on pod level 2 (rebirth 1); the back-right corner holds the
-- souvenir clouds (Displays). Nothing is built until then.
local PARKED = true

function VehiclePad.start()
	if PARKED then
		local _ = pedestal
		local _ = build
		return
	end
	task.spawn(function()
		while #Station.all() == 0 do
			task.wait(0.1)
		end
		for _, pod in Station.all() do
			pedestal(pod)
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		if owned[p] then
			owned[p]:Destroy()
			owned[p] = nil
		end
	end)
	local function go(p: Player)
		task.spawn(build, p)
	end
	Players.PlayerAdded:Connect(go)
	for _, p in Players:GetPlayers() do
		go(p)
	end
end

return VehiclePad
