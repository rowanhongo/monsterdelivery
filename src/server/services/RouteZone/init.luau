--!strict
-- RouteZone  (server service)  GREYBOX (D28, D29)
--
-- OWNS: The playable routes on each island, built from parts. Every house has its own route,
--   generated from its seed (config/Generator: islandId*10000 + house*10 + 1 for Walking A),
--   so every level plays differently. A route is a raised, winding path over the island
--   floor: safe pads (the checkpoints), road groups with traffic, and obby sections (gap
--   jumps, rising steps, narrow beams, pillar hops). Falling off onto the island floor or
--   being hit by a car sends you back to the last pad (RouteRun).
--   Cars are DATA (attributes: CentreX, Span, Dir, Speed, Phase); every client drives them
--   from the shared server clock (RunHud).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GeneratorConfig = require(ReplicatedStorage.Shared.config.Generator)
local Greybox = require(ReplicatedStorage.Shared.util.Greybox)
local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Palette = require(ReplicatedStorage.Shared.config.Palette)
local WorldLayout = require(ReplicatedStorage.Shared.config.WorldLayout)

local log = Logger.new("RouteZone")

local HOUSES = 3 -- greybox: the board's three houses each get a route
local CORRIDOR = 110 -- studs between neighbouring routes
local FLOOR_DROP = 10 -- the island floor sits this far under the route
local SECTIONS = 7 -- obstacle groups per route, a pad between each
local WALK = 18
local C = Palette.Core
local CAR_COLOURS =
	{ C.StampRed, C.PostboxTeal, Palette.Rarity.Rare, Palette.Feedback.Warn, C.Butter }
local OBBY_COLOURS = { C.Butter, C.PostboxTeal, Palette.Feedback.Warn, Palette.Rarity.Rare }

export type Route = {
	House: number,
	Start: CFrame,
	Door: BasePart,
	Checkpoints: { CFrame }, -- each safe pad, start first; route runs toward -Z
	T: number,
	FloorY: number, -- below this you fell off
}
export type Zone = { Island: string, Folder: Folder, Routes: { [number]: Route } }

local RouteZone = {}

local zones: { [string]: Zone } = {}

function RouteZone.get(island: string): Zone?
	return zones[island]
end

function RouteZone.route(island: string, house: number): Route?
	local z = zones[island]
	return z and z.Routes[house]
end

-- A raised block whose top is at `top`, standing on the island floor.
local function block(
	f: Instance,
	name: string,
	x: number,
	z: number,
	sx: number,
	sz: number,
	top: number,
	floorY: number,
	color: Color3
): Part
	local h = top - floorY
	return Greybox.part(f, name, CFrame.new(x, floorY + h / 2, z), Vector3.new(sx, h, sz), color)
end

local function buildRoute(
	f: Folder,
	house: number,
	name: string,
	origin: Vector3,
	pal: any,
	floorY: number
): (Route, number)
	local rng = Random.new(GeneratorConfig.seedFor(1, house, 1))
	local Y = origin.Y
	local x, z = origin.X, origin.Z
	local checkpoints: { CFrame } = {}
	local seconds = 0 -- estimate of the fastest clean run, for T
	local cars = f:FindFirstChild("Cars") :: Folder

	local function pad()
		local depth = 14
		block(f, "Pad", x, z - depth / 2, 24, depth, Y, floorY, pal.Ground)
		table.insert(
			checkpoints,
			CFrame.lookAt(Vector3.new(x, Y + 3, z - depth / 2), Vector3.new(x, Y + 3, z - depth))
		)
		z -= depth
		seconds += depth / WALK
	end

	local function road(lanes: number)
		for i = 1, lanes do
			local lz = z - 5
			block(f, "Road", x, lz, 40, 10, Y, floorY, pal.Lane)
			Greybox.part(
				f,
				"Line",
				CFrame.new(x, Y + 0.05, lz - 4.8),
				Vector3.new(40, 0.1, 0.4),
				C.CreamPaper
			)
			local dir = if rng:NextNumber() < 0.5 then 1 else -1
			local speed = rng:NextNumber(12, 22)
			local count = rng:NextInteger(1, 2)
			for c = 1, count do
				local car = Greybox.part(
					cars,
					"Car",
					CFrame.new(x, Y + 2, lz),
					Vector3.new(7, 3.5, 5),
					CAR_COLOURS[rng:NextInteger(1, #CAR_COLOURS)],
					{
						CanCollide = false,
					}
				)
				car:SetAttribute("CentreX", x)
				car:SetAttribute("Span", 54)
				car:SetAttribute("Dir", dir)
				car:SetAttribute("Speed", speed)
				car:SetAttribute("Phase", (c - 1) / count + rng:NextNumber(0, 0.2))
				local roof = Greybox.part(
					car,
					"Roof",
					car.CFrame * CFrame.new(0, 2.4, 0),
					Vector3.new(4, 1.4, 4.4),
					C.CreamPaper,
					{
						CanCollide = false,
						Anchored = false,
						Massless = true,
					}
				)
				local w = Instance.new("WeldConstraint")
				w.Part0, w.Part1 = car, roof
				w.Parent = roof
			end
			z -= 10
			seconds += 10 / WALK + 1.2
		end
	end

	local obby = {
		-- gap jumps: square platforms, a jumpable gap between, wandering sideways
		function()
			for i = 1, rng:NextInteger(3, 5) do
				z -= 5
				local px = x + rng:NextNumber(-4, 4)
				block(
					f,
					"Hop",
					px,
					z - 3.5,
					7,
					7,
					Y + rng:NextNumber(0, 2),
					floorY,
					OBBY_COLOURS[i % #OBBY_COLOURS + 1]
				)
				z -= 7
				seconds += 12 / WALK + 0.4
			end
			z -= 5
		end,
		-- rising steps up to a ledge, then a drop back to the path
		function()
			local n = rng:NextInteger(3, 5)
			for i = 1, n do
				block(f, "Step", x, z - 4, 10, 8, Y + i * 1.6, floorY, OBBY_COLOURS[(i % 2) + 1])
				z -= 8
			end
			block(f, "Ledge", x, z - 5, 10, 10, Y + n * 1.6, floorY, C.CreamPaper)
			z -= 10
			seconds += (n * 8 + 10) / WALK + 0.3 * n
		end,
		-- narrow beams that zig-zag
		function()
			local side = if rng:NextNumber() < 0.5 then -1 else 1
			for i = 1, rng:NextInteger(2, 3) do
				local bx = x + side * 3
				block(f, "Beam", bx, z - 7, 2.6, 14, Y + 1.5, floorY, C.Walnut)
				block(f, "BeamJoin", bx, z - 14.5, 9, 3, Y + 1.5, floorY, C.ParcelKraft)
				side = -side
				z -= 16
				seconds += 16 / WALK + 0.3
			end
		end,
		-- pillar hops: round tops at different heights
		function()
			for i = 1, rng:NextInteger(4, 6) do
				z -= 4
				local px = x + (if i % 2 == 0 then 5 else -5)
				local top = Y + rng:NextNumber(0.5, 3.5)
				Greybox.disc(
					f,
					"Pillar",
					Vector3.new(px, (top + floorY) / 2, z - 3),
					6,
					top - floorY,
					OBBY_COLOURS[i % #OBBY_COLOURS + 1]
				)
				z -= 6
				seconds += 10 / WALK + 0.4
			end
			z -= 4
		end,
	}

	pad()
	local start = checkpoints[1]
	for s = 1, SECTIONS do
		-- wind: each section starts a little to one side, so the path snakes
		x = math.clamp(x + rng:NextNumber(-12, 12), origin.X - 30, origin.X + 30)
		if rng:NextNumber() < 0.45 then
			road(rng:NextInteger(1, 3))
		else
			obby[rng:NextInteger(1, #obby)]()
		end
		x = math.clamp(x + rng:NextNumber(-8, 8), origin.X - 30, origin.X + 30)
		pad()
		if s == SECTIONS then
			break
		end
	end
	-- the house lot
	block(f, "Lot", x, z - 15, 40, 30, Y, floorY, pal.Ground)
	local hz = z - 20
	Greybox.part(f, "HouseBody", CFrame.new(x, Y + 7, hz), Vector3.new(18, 14, 14), C.CreamPaper)
	local roofL = Greybox.part(
		f,
		"HouseRoof",
		CFrame.new(x - 4.5, Y + 17, hz) * CFrame.Angles(0, 0, math.rad(30)),
		Vector3.new(12, 1.5, 16),
		pal.Accent2
	)
	Greybox.part(
		f,
		"HouseRoof",
		CFrame.new(x + 4.5, Y + 17, hz) * CFrame.Angles(0, 0, math.rad(-30)),
		roofL.Size,
		pal.Accent2
	)
	local door =
		Greybox.part(f, "Door", CFrame.new(x, Y + 4, hz + 7.1), Vector3.new(5, 8, 0.6), C.Butter)
	door:SetAttribute("House", house)
	local sign = Greybox.sign(
		f,
		"HouseSign",
		CFrame.new(x, Y + 11, hz + 7.2),
		Vector2.new(14, 2.6),
		name,
		C.Butter,
		C.InkPlum
	)
	sign.CFrame = CFrame.lookAt(sign.Position, sign.Position + Vector3.new(0, 0, 1))
	seconds += 20 / WALK
	return {
		House = house,
		Start = start,
		Door = door,
		Checkpoints = checkpoints,
		T = seconds * 1.15,
		FloorY = floorY,
	},
		z - 30
end

local function build(id: string, cfg: any, houseNames: { string }): Zone
	local f = Greybox.folder(workspace, "Island_" .. id)
	local cars = Instance.new("Folder")
	cars.Name = "Cars"
	cars.Parent = f
	local pal = (Palette.Island :: any)[id]
	local start = cfg.Start :: Vector3
	local floorY = start.Y - FLOOR_DROP
	local routes = {}
	local farZ = start.Z
	for h = 1, HOUSES do
		local origin = Vector3.new(start.X + (h - 2) * CORRIDOR, start.Y, start.Z + 7)
		local r, endZ = buildRoute(f, h, houseNames[h] or "", origin, pal, floorY)
		routes[h] = r
		farZ = math.min(farZ, endZ)
		log:info(
			"route",
			{ island = id, house = h, T = math.floor(r.T * 10) / 10, pads = #r.Checkpoints }
		)
	end
	-- the island floor under every route, a cliff band and cloud puffs below
	local width = HOUSES * CORRIDOR + 40
	local length = start.Z + 30 - farZ
	local midZ = (start.Z + 30 + farZ) / 2
	Greybox.part(
		f,
		"IslandFloor",
		CFrame.new(start.X, floorY - 3, midZ),
		Vector3.new(width, 6, length),
		pal.Ground:Lerp(C.InkPlum, 0.12)
	)
	Greybox.part(
		f,
		"Cliff",
		CFrame.new(start.X, floorY - 14, midZ),
		Vector3.new(width - 8, 16, length - 8),
		pal.Accent1
	)
	local rng = Random.new(10011)
	for i = 0, 17 do
		local p = Vector3.new(
			start.X + rng:NextNumber(-width / 2, width / 2),
			floorY - 30 - rng:NextNumber(0, 10),
			farZ + rng:NextNumber(0, length)
		)
		Greybox.ball(f, "Puff", p, rng:NextNumber(40, 64), C.CreamPaper, { CanCollide = false })
	end
	return { Island = id, Folder = f, Routes = routes }
end

function RouteZone.init()
	local town = require(ReplicatedStorage.Shared.content.islands.town) :: any
	local names = {}
	for i, h in town.Houses do
		names[i] = h.Name
	end
	for id, cfg in WorldLayout.Islands do
		zones[id] = build(id, cfg, names)
	end
end

function RouteZone.start() end

return RouteZone
