--!strict
-- RouteZone  (server service)  GREYBOX (D28-D31)
--
-- OWNS: The playable routes on each island, built from parts. Every house has its own route
--   from its seed (config/Generator: islandId*10000 + house*10 + 1, Walking A), so every
--   level plays differently. Each route lives in its own folder (Route_<house>); during a
--   run the runner's client hides the other routes, so you only see your own (RunHud).
--
--   A route is a STREET at ground level (D31), Crossy-Road style, not floating platforms.
--   Hazards span the whole street so they cannot be walked round; hedges line the path
--   between them. Sweet Town's sections:
--     Road       1-3 lanes of cars
--     Logs       a river crossed on drifting logs (they carry you)
--     Bridge     a river crossed on a narrow plank bridge
--     Dumpsters  a flooded street crossed by hopping dumpster lids (4-stud gaps)
--     Hurdles    low fences across the street to jump
--     Spring     a spring pad that bounces you over a wall
--   Safe sidewalk pads between sections are the checkpoints; the path bends only there.
--   Water is the fall hazard: in the water = back to the last pad (RouteRun). Cars and logs
--   are DATA driven on every client from the server clock (RunHud).
--   Other islands get their own hazard set later (River: logs; Lava: lava rocks).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GeneratorConfig = require(ReplicatedStorage.Shared.config.Generator)
local Greybox = require(ReplicatedStorage.Shared.util.Greybox)
local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Palette = require(ReplicatedStorage.Shared.config.Palette)
local WorldLayout = require(ReplicatedStorage.Shared.config.WorldLayout)

local log = Logger.new("RouteZone")

local HOUSES = 3
local CORRIDOR = 110 -- studs between neighbouring routes
local STREET = 100 -- roads and rivers run this wide: no way round them
local PATH = 28 -- the walkable width between hedges
local SECTIONS = 7
local WALK = 18
local GAP = 4 -- every jump is this long
local C = Palette.Core
local WATER = Palette.Rarity.Rare
local CAR_COLOURS =
	{ C.StampRed, C.PostboxTeal, Palette.Rarity.Rare, Palette.Feedback.Warn, C.Butter }

export type Route = {
	House: number,
	Folder: Folder,
	Start: CFrame,
	Door: BasePart,
	Checkpoints: { CFrame }, -- each safe pad, start first; route runs toward -Z
	T: number,
	WaterY: number, -- a root below this is in the water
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
	pal: any
): (Route, number)
	local rng = Random.new(GeneratorConfig.seedFor(1, house, 1))
	local Y = origin.Y -- street level
	local x, z = origin.X, origin.Z
	local checkpoints: { CFrame } = {}
	local seconds = 0
	local movers = Instance.new("Folder")
	movers.Name = "Cars"
	movers.Parent = f

	local function slab(
		nm: string,
		cx: number,
		cz: number,
		sx: number,
		sz: number,
		top: number,
		color: Color3,
		depth: number?
	): Part
		local d = depth or 2
		return Greybox.part(f, nm, CFrame.new(cx, top - d / 2, cz), Vector3.new(sx, d, sz), color)
	end

	local function hedges(fromZ: number, toZ: number)
		local len = fromZ - toZ
		for _, s in { -1, 1 } do
			Greybox.part(
				f,
				"Hedge",
				CFrame.new(x + s * (PATH / 2 + 1.5), Y + 2.5, (fromZ + toZ) / 2),
				Vector3.new(3, 5, len),
				Palette.Feedback.Good
			)
		end
	end

	local function river(fromZ: number, toZ: number)
		local len = fromZ - toZ
		slab("RiverBed", x, (fromZ + toZ) / 2, STREET, len, Y - 4, pal.Accent1)
		Greybox.part(
			f,
			"Water",
			CFrame.new(x, Y - 1.25, (fromZ + toZ) / 2),
			Vector3.new(STREET, 0.5, len),
			WATER,
			{
				CanCollide = false,
				Transparency = 0.15,
			}
		)
	end

	local function pad()
		local depth = 14
		slab("Sidewalk", x, z - depth / 2, PATH, depth, Y, C.PaperShade)
		for i = 0, 1 do -- chevrons point the way
			for _, s in { -1, 1 } do
				Greybox.part(
					f,
					"Arrow",
					CFrame.new(x, Y + 0.1, z - 5 - i * 2.2)
						* CFrame.Angles(0, math.rad(s * 40), 0)
						* CFrame.new(s * 1.1, 0, 0),
					Vector3.new(3, 0.2, 0.7),
					C.Butter,
					{
						CanCollide = false,
					}
				)
			end
		end
		hedges(z, z - depth)
		table.insert(
			checkpoints,
			CFrame.lookAt(Vector3.new(x, Y + 3, z - depth / 2), Vector3.new(x, Y + 3, z - depth))
		)
		z -= depth
		seconds += depth / WALK
	end

	local function mover(
		kind: string,
		lz: number,
		size: Vector3,
		color: Color3,
		speed: number,
		dir: number,
		phase: number,
		top: number
	): Part
		local p = Greybox.part(
			movers,
			kind,
			CFrame.new(x, top - size.Y / 2, lz),
			size,
			color,
			{ CanCollide = kind == "Log" }
		)
		p:SetAttribute("CentreX", x)
		p:SetAttribute("Span", STREET + 14)
		p:SetAttribute("Dir", dir)
		p:SetAttribute("Speed", speed)
		p:SetAttribute("Phase", phase)
		return p
	end

	local sections = {
		Road = function()
			for _ = 1, rng:NextInteger(1, 3) do
				local lz = z - 5
				slab("Road", x, lz, STREET, 10, Y, pal.Lane)
				Greybox.part(
					f,
					"Line",
					CFrame.new(x, Y + 0.05, lz - 4.8),
					Vector3.new(STREET, 0.1, 0.4),
					C.CreamPaper
				)
				local dir = if rng:NextNumber() < 0.5 then 1 else -1
				local speed = rng:NextNumber(12, 20)
				local count = rng:NextInteger(2, 3)
				for c = 1, count do
					local car = mover(
						"Car",
						lz,
						Vector3.new(7, 3.5, 5),
						CAR_COLOURS[rng:NextInteger(1, #CAR_COLOURS)],
						speed,
						dir,
						(c - 1) / count + rng:NextNumber(0, 0.15),
						Y + 3.5
					)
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
		Logs = function()
			local lanes = rng:NextInteger(2, 3)
			river(z, z - lanes * 7)
			for i = 1, lanes do
				local lz = z - (i - 0.5) * 7
				local dir = if i % 2 == 0 then 1 else -1
				local speed = rng:NextNumber(5, 8)
				for c = 1, 3 do
					mover(
						"Log",
						lz,
						Vector3.new(16, 1.5, 5),
						C.Walnut,
						speed,
						dir,
						(c - 1) / 3,
						Y + 0.3
					)
				end
			end
			z -= lanes * 7
			seconds += lanes * 7 / WALK + lanes * 1.5
		end,
		Bridge = function()
			local len = rng:NextInteger(14, 22)
			river(z, z - len)
			slab("Bridge", x, z - len / 2, 4, len, Y + 0.6, C.ParcelKraft, 1.2)
			for _, s in { -1, 1 } do -- rope posts at the ends
				for _, ez in { z - 0.5, z - len + 0.5 } do
					Greybox.part(
						f,
						"BridgePost",
						CFrame.new(x + s * 2.4, Y + 1.8, ez),
						Vector3.new(0.8, 3.6, 0.8),
						C.Walnut
					)
				end
			end
			z -= len
			seconds += len / WALK + 0.4
		end,
		Dumpsters = function()
			local n = rng:NextInteger(3, 4)
			local len = n * (6 + GAP) + GAP
			river(z, z - len)
			local zz = z
			for i = 1, n do
				zz -= GAP
				local dx = if i % 2 == 0 then 3 else -3
				Greybox.part(
					f,
					"Dumpster",
					CFrame.new(x + dx, Y - 0.5, zz - 3),
					Vector3.new(9, 4, 6),
					C.PostboxTeal
				)
				Greybox.part(
					f,
					"DumpsterLid",
					CFrame.new(x + dx, Y + 1.7, zz - 3),
					Vector3.new(9.4, 0.4, 6.4),
					C.TealPressed
				)
				zz -= 6
			end
			z -= len
			seconds += len / WALK + n * 0.3
		end,
		Hurdles = function()
			local n = rng:NextInteger(3, 4)
			local len = n * 9 + 4
			slab("Street", x, z - len / 2, PATH, len, Y, pal.Lane)
			for i = 1, n do
				Greybox.part(
					f,
					"Hurdle",
					CFrame.new(x, Y + 1.25, z - i * 9),
					Vector3.new(PATH, 2.5, 0.8),
					C.CreamPaper
				)
				for _, s in { -1, 1 } do
					Greybox.part(
						f,
						"HurdleLeg",
						CFrame.new(x + s * (PATH / 2 - 1), Y + 1.25, z - i * 9),
						Vector3.new(0.8, 2.5, 1.6),
						C.StampRed
					)
				end
			end
			hedges(z, z - len)
			z -= len
			seconds += len / WALK + n * 0.25
		end,
		Spring = function()
			local len = 26
			slab("Street", x, z - len / 2, PATH, len, Y, pal.Lane)
			local spring =
				Greybox.disc(f, "SpringPad", Vector3.new(x, Y + 0.3, z - 6), 6, 0.6, C.StampRed)
			spring:SetAttribute("Launch", 75)
			Greybox.part(
				f,
				"Wall",
				CFrame.new(x, Y + 5, z - 14),
				Vector3.new(PATH, 10, 2),
				C.CreamPaper
			)
			hedges(z, z - len)
			z -= len
			seconds += len / WALK + 1
		end,
	}
	local order = { "Road", "Logs", "Bridge", "Dumpsters", "Hurdles", "Spring" }

	pad()
	local start = checkpoints[1]
	local last = ""
	for _ = 1, SECTIONS do
		local kind = order[rng:NextInteger(1, #order)]
		if kind == last then
			kind = order[(table.find(order, kind) :: number) % #order + 1]
		end
		last = kind
		sections[kind]()
		-- the path bends on the next sidewalk
		local nx = math.clamp(x + rng:NextNumber(-8, 8), origin.X - 26, origin.X + 26)
		local ox = x
		pad()
		slab("Bend", (ox + nx) / 2, z + 7, PATH + math.abs(nx - ox), 14, Y, C.PaperShade)
		x = nx
	end
	-- the house lot
	slab("Lot", x, z - 15, 40, 30, Y, pal.Ground)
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
		WaterY = Y + 1,
	},
		z - 30
end

local function build(id: string, cfg: any, houseNames: { string }): Zone
	local f = Greybox.folder(workspace, "Island_" .. id)
	local pal = (Palette.Island :: any)[id]
	local start = cfg.Start :: Vector3
	local routes = {}
	local farZ = start.Z
	for h = 1, HOUSES do
		local rf = Instance.new("Folder")
		rf.Name = "Route_" .. h
		rf.Parent = f
		local origin = Vector3.new(start.X + (h - 2) * CORRIDOR, start.Y, start.Z + 7)
		local r, endZ = buildRoute(rf, h, houseNames[h] or "", origin, pal)
		routes[h] = r
		farZ = math.min(farZ, endZ)
		log:info(
			"route",
			{ island = id, house = h, T = math.floor(r.T * 10) / 10, pads = #r.Checkpoints }
		)
	end
	-- grass everywhere around the streets, a cliff band and cloud puffs below
	local width = HOUSES * CORRIDOR + 40
	local length = start.Z + 30 - farZ
	local midZ = (start.Z + 30 + farZ) / 2
	Greybox.part(
		f,
		"Grass",
		CFrame.new(start.X, start.Y - 3, midZ),
		Vector3.new(width, 2, length),
		pal.Ground
	)
	Greybox.part(
		f,
		"Cliff",
		CFrame.new(start.X, start.Y - 12, midZ),
		Vector3.new(width - 8, 16, length - 8),
		pal.Accent1
	)
	local rng = Random.new(10011)
	for _ = 0, 17 do
		local p = Vector3.new(
			start.X + rng:NextNumber(-width / 2, width / 2),
			start.Y - 32 - rng:NextNumber(0, 10),
			farZ + rng:NextNumber(0, length)
		)
		Greybox.ball(f, "Puff", p, rng:NextNumber(40, 64), C.CreamPaper, { CanCollide = false })
	end
	if workspace:FindFirstChild("JungleTown") then
		-- deliveries run through the jungle town now; only the route times are still used
		-- (RouteRun's course length), so the old greybox island stays out of the world
		f.Parent = game:GetService("ServerStorage")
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
