--!strict
-- Doors  (server service)  Skullduggery
--
-- OWNS: the museum's swing doors (MuseumLayout.Doors entries with swing = true; the Foyer's
--   three doorways first, the user 2026-11-24: "simple wooden doors... they open themselves
--   when someone is close... every time they open they'll be making a creak sound").
--   Hangs a pair of wooden doors in each doorway, filling it to the top, and decides
--   when they open: anyone within SwingDoor.nearStuds opens them, swinging AWAY from whoever
--   came first (pushed open, never into your face); they close a moment after the last person
--   has gone. It only sets the door model's "Open" attribute (-1, 0 or 1: which side they
--   swing to); every screen swings the doors and plays the creak itself
--   (controllers/Doors), so the swing is smooth and the creak comes from the door, quieter
--   the further away you are.
-- The doors don't collide: they always open before you reach them, and a solid door
--   swinging on someone would shove them about.
-- The Storeroom's doorway has one wide leaf of the same wooden door instead of a pair
--   (`single`; the user, 2026-11-25: "one door, not two swinging wide... i just wanted one
--   panel instead of 2, can even look like the others").
-- The leaves are modelled in Blender (the user, 2026-11-25: "use Blender for the doors too,
--   because the door models... look pretty basic"); see template() below.
-- SHUT FOR THE MURDER TOUR (the user, 2026-12-06: "other doors to other rooms shouldn't be
--   opening... if you pass a door, it still opens"): while workspace "NightPhase" is "Night" no
--   door opens, and a see-through stop in each doorway is solid, so nobody walks out of the room
--   (the tour moves rooms by map: services/Night). After the tour they open as before.
--   The high openings between rooms (MuseumLayout.Openings, `tourField`: Dino Hall's balcony onto
--   Egypt's pyramid and the Space deck) get a force field across them then, seen and solid.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Layout = require(ReplicatedStorage.Shared.config.MuseumLayout)

local log = Logger.new("Doors")

local TAG = "SwingDoor"
local CHECK = 0.1 -- seconds between checks
local GAP = 0.05 -- at the hinge, and each side of the middle

local Doors = {}

type Door = {
	model: Model,
	centre: Vector3,
	normal: Vector3,
	open: number, -- -1, 0, 1
	emptySince: number?,
	near: number, -- studs: anyone this close opens it
	lead: number, -- seconds of a runner's travel seen ahead
	fastest: number, -- seconds: its quickest swing
}

local doors: { Door } = {}

-- the murder tour is on: every door shut, every doorway blocked
local function touring(): boolean
	return workspace:GetAttribute("NightPhase") == "Night"
end

-- the modelled leaves (tools/blender/museum_rooms.py build_doors, Doors.fbx), imported into
-- ServerStorage.Skullduggery.Doors: "DoorLeaf_Pair" (the pairs in the 12-wide doorways),
-- "DoorLeaf_Wide" (the pair in the Long Gallery's 20-wide doorway) and "DoorLeaf_Single" (the
-- Storeroom). Each was built with its hinge edge on Blender x 0, running to x = width, up to
-- z = height, its faces along y; the import turns Blender (x, y, z) into (-x, z, y), so a half
-- turn about the upright puts it back in the leaf's own frame (x from the hinge, y up).
local function template(kind: string): MeshPart?
	local store = ServerStorage:FindFirstChild("Skullduggery")
	local doors = store and store:FindFirstChild("Doors")
	local t = doors and doors:FindFirstChild("DoorLeaf_" .. kind, true)
	return if t and t:IsA("MeshPart") then t else nil
end

-- one leaf: hinged at `hinge` (on the floor), reaching `width` along `extend`
local function leaf(
	parent: Instance,
	name: string,
	hinge: Vector3,
	extend: Vector3,
	width: number,
	height: number,
	kind: string
)
	local m = Instance.new("Model")
	m.Name = name
	-- the leaf's own frame: x along the leaf from the hinge, y up, z through the wall
	local frame = CFrame.fromMatrix(hinge, extend, Vector3.yAxis)
	local mesh = template(kind)
	if mesh == nil then
		log:warn("no modelled door leaf: import Doors.fbx", { kind = kind, door = parent.Name })
		return
	end
	local p = mesh:Clone()
	p.Name = "Leaf"
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.TextureID = Layout.PaletteTexture
	p.CFrame = frame
		* CFrame.new(width / 2, height / 2, 0)
		* CFrame.Angles(0, math.pi, 0)
		* mesh.CFrame.Rotation
	-- the modelled leaf stretched to this doorway's width (the corridors' ends are 16 wide; the
	-- leaves were modelled for 12 and 20)
	local best, bestDot = 1, -1
	local axes = { p.CFrame.RightVector, p.CFrame.UpVector, p.CFrame.LookVector }
	for k, v in axes do
		local dot = math.abs(v:Dot(extend))
		if dot > bestDot then
			best, bestDot = k, dot
		end
	end
	local size = p.Size
	p.Size = Vector3.new(
		if best == 1 then width else size.X,
		if best == 2 then width else size.Y,
		if best == 3 then width else size.Z
	)
	p.Parent = m
	m.WorldPivot = frame
	m:SetAttribute("Hinge", hinge)
	m:SetAttribute("Extend", extend)
	m.Parent = parent
end

local function build(folder: Instance, spec: any, n: number)
	local S = Layout.Scale
	local o = Layout.Origin
	local centre = Vector3.new(o.X + spec.at.X * S, o.Y, o.Z + spec.at.Y * S)
	-- through the doorway, and along its width
	local normal = if spec.axis == "x" then Vector3.xAxis else Vector3.zAxis
	local along = if spec.axis == "x" then Vector3.zAxis else Vector3.xAxis
	local height = Layout.DoorHeight - 0.1
	local w = spec.width / 2 - GAP * 2
	local model = Instance.new("Model")
	model.Name = string.format("Door_%s_%s", spec.a, spec.b)
	if spec.single then
		-- one leaf, hung at that end, clear of the linings (0.1 into the doorway) at both
		local s = spec.single :: number
		local hinge = centre + along * s * (spec.width / 2 - 0.15)
		local extend = -along * s
		leaf(model, "Leaf", hinge, extend, spec.width - 0.3 - GAP, spec.height or height, "Single")
	else
		-- the 12-wide doorways' leaves (5.9) or the Long Gallery's 20-wide one's (9.9)
		local kind = if w > 7 then "Wide" else "Pair"
		leaf(model, "LeafA", centre - along * (spec.width / 2 - GAP), along, w, height, kind)
		leaf(model, "LeafB", centre + along * (spec.width / 2 - GAP), -along, w, height, kind)
	end
	-- the stop that blocks the doorway while the tour is on (solid only then: Doors.start)
	local stop = Instance.new("Part")
	stop.Name = "DoorStop"
	stop.Anchored = true
	stop.CanCollide = false
	stop.CanQuery = false
	stop.CanTouch = false
	stop.Transparency = 1
	stop.Size = Vector3.new(spec.width, Layout.DoorHeight, 1)
	stop.CFrame =
		CFrame.fromMatrix(centre + Vector3.new(0, Layout.DoorHeight / 2, 0), along, Vector3.yAxis)
	stop.Parent = model
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- all leaves arrive together
	model:SetAttribute("Normal", normal)
	model:SetAttribute("Open", 0)
	-- its reach, for every screen's own opening too (controllers/Doors)
	local near = spec.nearStuds or Layout.SwingDoor.nearStuds
	local lead = spec.leadSeconds or Layout.SwingDoor.leadSeconds
	local fastest = spec.fastestSeconds or Layout.SwingDoor.fastestSeconds
	model:SetAttribute("Near", near)
	model:SetAttribute("Lead", lead)
	model:SetAttribute("Fastest", fastest)
	model.Parent = folder
	CollectionService:AddTag(model, TAG)
	table.insert(doors, {
		model = model,
		centre = centre,
		normal = normal,
		open = 0,
		near = near,
		lead = lead,
		fastest = fastest,
	})
	log:debug("door built", { door = model.Name, n = n })
end

-- the nearest body within reach of a door (across the floor), or nil, with how soon it
-- arrives. A runner is seen further out (they cover more ground before the door can move)
-- and the door swings faster for them, so it is open by the time they reach it.
local function nearest(d: Door): (Vector3?, number)
	local best: Vector3?, bestTime = nil, math.huge
	-- players, and anything else tagged DoorOpener (services/Night's test bots)
	local bodies: { Instance } = CollectionService:GetTagged("DoorOpener")
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(bodies, p.Character)
		end
	end
	for _, character in bodies do
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			local off = root.Position - d.centre
			local flat = Vector3.new(off.X, 0, off.Z).Magnitude
			local v = root.AssemblyLinearVelocity
			local speed = Vector3.new(v.X, 0, v.Z).Magnitude
			local reach = d.near + speed * d.lead
			if flat < reach and math.abs(off.Y) < 16 then
				local arrive = math.max(flat - 2, 0) / math.max(speed, 1)
				if arrive < bestTime then
					best, bestTime = root.Position, arrive
				end
			end
		end
	end
	return best, bestTime
end

function Doors.init() end

function Doors.start()
	local museum = workspace:WaitForChild("Museum", 60)
	if museum == nil then
		log:warn("no museum: no doors")
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "SwingDoors"
	for n, spec in Layout.Doors do
		if (spec :: any).swing then
			build(folder, spec, n)
		end
	end
	-- the high openings' force fields (shown and solid on the tour only)
	local fields: { BasePart } = {}
	for n, o in Layout.Openings do
		if o.tourField then
			local S = Layout.Scale
			local at = Layout.Origin + Vector3.new(o.at.X * S, (o.bottom + o.top) / 2, o.at.Y * S)
			local field = Instance.new("Part")
			field.Name = "TourField" .. n
			field.Anchored = true
			field.CanCollide = false
			field.CanQuery = false -- (the camera sees through it)
			field.CanTouch = false
			field.CastShadow = false
			field.Material = Enum.Material.ForceField
			field.Color = Color3.fromHex("#8FD3FF")
			field.Transparency = 1
			local h = o.top - o.bottom
			field.Size = if o.axis == "x"
				then Vector3.new(0.4, h, o.width)
				else Vector3.new(o.width, h, 0.4)
			field.Position = at
			field.Parent = folder
			table.insert(fields, field)
		end
	end
	folder.Parent = museum
	-- the tour: every doorway blocked while it runs
	local function block()
		local on = touring()
		for _, d in doors do
			local stop = d.model:FindFirstChild("DoorStop") :: BasePart?
			if stop then
				stop.CanCollide = on
			end
		end
		for _, f in fields do
			f.CanCollide = on
			f.Transparency = if on then 0 else 1
		end
	end
	workspace:GetAttributeChangedSignal("NightPhase"):Connect(block)
	block()
	task.spawn(function()
		while true do
			task.wait(CHECK)
			local now = os.clock()
			local shut = touring()
			for _, d in doors do
				local who: Vector3?, arrive = nil, 0
				if not shut then
					who, arrive = nearest(d)
				end
				if who then
					d.emptySince = nil
					if d.open == 0 then
						-- away from whoever opened it
						local side = (who - d.centre):Dot(d.normal)
						d.open = if side > 0 then -1 else 1
						local cfg = Layout.SwingDoor
						d.model:SetAttribute(
							"OpenSeconds",
							math.clamp(arrive, d.fastest, math.max(d.fastest, cfg.openSeconds))
						)
						d.model:SetAttribute("Open", d.open)
					end
				elseif d.open ~= 0 then
					d.emptySince = d.emptySince or now
					if now - (d.emptySince :: number) >= Layout.SwingDoor.closeAfter then
						d.open = 0
						d.emptySince = nil
						d.model:SetAttribute("Open", 0)
					end
				end
			end
		end
	end)
	log:info("doors ready", { count = #doors })
end

return Doors
