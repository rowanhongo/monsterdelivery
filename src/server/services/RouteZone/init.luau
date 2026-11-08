--!strict
-- RouteZone  (server service)  GREYBOX (D28, D29, D30)
--
-- OWNS: The playable routes on each island, built from parts. Every house has its own route
--   from its seed (config/Generator: islandId*10000 + house*10 + 1, Walking A), so every
--   level plays differently. Each route lives in its own folder (Route_<house>); during a
--   run the runner's client hides the other routes, so you only ever see your own (RunHud).
--
--   A route is a raised path over the island floor that winds left and right AT THE PADS
--   ONLY: every obstacle section runs dead straight, the way a Roblox obby reads. Sections:
--     Road      1-3 lanes of traffic
--     Hops      square platforms, the same 4-stud gap every time
--     Stairs    up 3-4 steps, a landing, and back down (never a blind drop)
--     Beam      one straight 4-wide beam
--     Pillars   round tops in a straight line, small height changes
--     Sweeper   a spinning bar on a big pad: hop over it
--   Bright goo lies on the floor under every jump section: falling is obviously bad.
--   Chevrons on each pad point the way. Cars and sweepers are DATA driven on every client
--   from the server clock (RunHud); a hit or a fall sends you to the last pad (RouteRun).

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
local SECTIONS = 7
local WALK = 18
local GAP = 4 -- every jump in the game is this long: learn it once
local C = Palette.Core
local CAR_COLOURS =
	{ C.StampRed, C.PostboxTeal, Palette.Rarity.Rare, Palette.Feedback.Warn, C.Butter }
local OBBY_COLOURS = { C.Butter, C.PostboxTeal, Palette.Feedback.Warn, Palette.Rarity.Rare }
local GOO = Palette.Rarity.Epic -- bright, reads as "don't touch"

export type Route = {
	House: number,
	Folder: Folder,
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
	local seconds = 0 -- the fastest clean run, for T
	local cars = Instance.new("Folder")
	cars.Name = "Cars"
	cars.Parent = f

	local function block(
		nm: string,
		bx: number,
		bz: number,
		sx: number,
		sz: number,
		top: number,
		color: Color3
	): Part
		local h = top - floorY
		return Greybox.part(
			f,
			nm,
			CFrame.new(bx, floorY + h / 2, bz),
			Vector3.new(sx, h, sz),
			color
		)
	end

	local function goo(fromZ: number, toZ: number)
		local len = fromZ - toZ
		Greybox.part(
			f,
			"Goo",
			CFrame.new(x, floorY + 0.15, (fromZ + toZ) / 2),
			Vector3.new(20, 0.3, len),
			GOO
		)
	end

	local function chevron(cz: number)
		for i = 0, 1 do
			local p = CFrame.new(x, Y + 0.2, cz - i * 2.2)
			for _, s in { -1, 1 } do
				Greybox.part(
					f,
					"Arrow",
					p * CFrame.Angles(0, math.rad(s * 40), 0) * CFrame.new(s * 1.1, 0, 0),
					Vector3.new(3, 0.2, 0.7),
					C.CreamPaper,
					{
						CanCollide = false,
					}
				)
			end
		end
	end

	local function pad()
		local depth = 14
		block("Pad", x, z - depth / 2, 24, depth, Y, pal.Ground)
		chevron(z - depth / 2 + 1)
		table.insert(
			checkpoints,
			CFrame.lookAt(Vector3.new(x, Y + 3, z - depth / 2), Vector3.new(x, Y + 3, z - depth))
		)
		z -= depth
		seconds += depth / WALK
	end

	local sections = {
		Road = function()
			for _ = 1, rng:NextInteger(1, 3) do
				local lz = z - 5
				block("Road", x, lz, 40, 10, Y, pal.Lane)
				Greybox.part(
					f,
					"Line",
					CFrame.new(x, Y + 0.05, lz - 4.8),
					Vector3.new(40, 0.1, 0.4),
					C.CreamPaper
				)
				local dir = if rng:NextNumber() < 0.5 then 1 else -1
				local speed = rng:NextNumber(10, 18)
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
		end,
		Hops = function()
			local z0 = z
			for i = 1, rng:NextInteger(3, 5) do
				z -= GAP
				block("Hop", x, z - 4, 8, 8, Y, OBBY_COLOURS[i % #OBBY_COLOURS + 1])
				z -= 8
				seconds += 12 / WALK + 0.3
			end
			z -= GAP
			goo(z0, z)
		end,
		Stairs = function()
			local n = rng:NextInteger(3, 4)
			for i = 1, n do
				block("Step", x, z - 3, 12, 6, Y + i * 1.5, OBBY_COLOURS[(i % 2) + 1])
				z -= 6
			end
			block("Landing", x, z - 5, 12, 10, Y + n * 1.5, C.CreamPaper)
			z -= 10
			for i = n - 1, 1, -1 do
				block("Step", x, z - 3, 12, 6, Y + i * 1.5, OBBY_COLOURS[(i % 2) + 1])
				z -= 6
			end
			seconds += ((2 * n - 1) * 6 + 10) / WALK + 0.2 * n
		end,
		Beam = function()
			local len = rng:NextInteger(18, 26)
			goo(z, z - len)
			block("Beam", x, z - len / 2, 4, len, Y, C.Walnut)
			z -= len
			seconds += len / WALK + 0.3
		end,
		Pillars = function()
			local z0 = z
			for i = 1, rng:NextInteger(4, 5) do
				z -= GAP
				local top = Y + (i % 2) * 1.2
				Greybox.disc(
					f,
					"Pillar",
					Vector3.new(x, (top + floorY) / 2, z - 3.5),
					7,
					top - floorY,
					OBBY_COLOURS[i % #OBBY_COLOURS + 1]
				)
				z -= 7
				seconds += 11 / WALK + 0.3
			end
			z -= GAP
			goo(z0, z)
		end,
		Sweeper = function()
			local depth = 24
			block("SweepPad", x, z - depth / 2, 24, depth, Y, C.CreamPaper)
			local hub = Vector3.new(x, Y + 1.2, z - depth / 2)
			Greybox.disc(f, "SweepHub", hub, 2.4, 2.4, C.StampRed)
			local bar = Greybox.part(
				cars,
				"Sweeper",
				CFrame.new(hub),
				Vector3.new(22, 1, 1),
				C.StampRed,
				{ CanCollide = false }
			)
			bar:SetAttribute("Speed", rng:NextNumber(1.6, 2.4)) -- radians per second
			bar:SetAttribute("Dir", if rng:NextNumber() < 0.5 then 1 else -1)
			z -= depth
			seconds += depth / WALK + 1
		end,
	}
	local order = { "Road", "Hops", "Stairs", "Beam", "Pillars", "Sweeper" }

	pad()
	local start = checkpoints[1]
	local last = ""
	for _ = 1, SECTIONS do
		local kind = order[rng:NextInteger(1, #order)]
		if kind == last then -- never the same section twice in a row
			kind = order[(table.find(order, kind) :: number) % #order + 1]
		end
		last = kind
		sections[kind]()
		pad()
		-- wind: the next section starts to one side (the pad below is wide enough to turn on)
		local nx = math.clamp(x + rng:NextNumber(-9, 9), origin.X - 30, origin.X + 30)
		block("Turn", (x + nx) / 2, z + 7, 24 + math.abs(nx - x), 14, Y, pal.Ground)
		x = nx
	end
	-- the house lot
	block("Lot", x, z - 15, 40, 30, Y, pal.Ground)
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
		Folder = f,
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
	local pal = (Palette.Island :: any)[id]
	local start = cfg.Start :: Vector3
	local floorY = start.Y - FLOOR_DROP
	local routes = {}
	local farZ = start.Z
	for h = 1, HOUSES do
		local rf = Instance.new("Folder")
		rf.Name = "Route_" .. h
		rf.Parent = f
		local origin = Vector3.new(start.X + (h - 2) * CORRIDOR, start.Y, start.Z + 7)
		local r, endZ = buildRoute(rf, h, houseNames[h] or "", origin, pal, floorY)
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
	for _ = 0, 17 do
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
