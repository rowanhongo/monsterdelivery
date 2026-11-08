--!strict
-- RouteZone  (server service)  GREYBOX (D28)
--
-- OWNS: The playable route zone on each island, built from parts: a floating island top on
--   cloud puffs, Crossy-Road lanes from the Drop landing to the house, cars, and the house
--   door. Cars are DATA (attributes on each car part: lane, direction, speed, phase); every
--   client moves them from the shared server clock (RunHud), so all players see the same
--   traffic with no server streaming. Safe lanes are the checkpoints (SPEC Routes).
--   Greybox: one fixed lane layout per island, seeded from house 1 Walking A. The seeded
--   generator (shared/route) replaces buildLanes() when it is written.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Greybox = require(ReplicatedStorage.Shared.util.Greybox)
local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Palette = require(ReplicatedStorage.Shared.config.Palette)
local WorldLayout = require(ReplicatedStorage.Shared.config.WorldLayout)

local log = Logger.new("RouteZone")

-- S = safe (checkpoint), R = road. Starts and ends safe; never more than 3 roads in a row.
local LANES = "SRRSRRRSRRSRRRS"
local WALK_SPEED = 18
local CAR_COLOURS = {
	Palette.Core.StampRed,
	Palette.Core.PostboxTeal,
	Palette.Rarity.Rare,
	Palette.Feedback.Warn,
	Palette.Core.Butter,
}

export type Zone = {
	Island: string,
	Folder: Folder,
	Start: CFrame,
	Door: BasePart,
	HouseSign: BasePart,
	Checkpoints: { number }, -- world Z of each safe lane's centre, start first
	T: number, -- target time (s)
}

local RouteZone = {}

local zones: { [string]: Zone } = {}

function RouteZone.get(island: string): Zone?
	return zones[island]
end

local function build(id: string, cfg: any): Zone
	local f = Greybox.folder(workspace, "Island_" .. id)
	local pal = (Palette.Island :: any)[id]
	local depth, width = cfg.LaneDepth, cfg.LaneWidth
	local n = #LANES
	local start = cfg.Start :: Vector3
	local z0 = start.Z + depth / 2 -- the back edge of the first lane
	local length = n * depth + 30 -- lanes + the house lot
	local midZ = z0 - length / 2
	-- island top + cloud underside
	Greybox.part(
		f,
		"Ground",
		CFrame.new(start.X, start.Y - 3, midZ),
		Vector3.new(width + 30, 6, length + 16),
		pal.Ground
	)
	Greybox.part(
		f,
		"Cliff",
		CFrame.new(start.X, start.Y - 12, midZ),
		Vector3.new(width + 22, 12, length + 8),
		pal.Accent1
	)
	local rng = Random.new(10011)
	for i = 0, 13 do
		local t = i / 13
		local p = Vector3.new(
			start.X + rng:NextNumber(-30, 30),
			start.Y - 22 - rng:NextNumber(0, 10),
			z0 - t * length
		)
		Greybox.ball(
			f,
			"Puff",
			p,
			rng:NextNumber(26, 40),
			Palette.Core.CreamPaper,
			{ CanCollide = false }
		)
	end
	-- lanes
	local checkpoints = {}
	local cars = Instance.new("Folder")
	cars.Name = "Cars"
	cars.Parent = f
	local roadsInGroup = 0
	for i = 1, n do
		local kind = LANES:sub(i, i)
		local z = z0 - (i - 0.5) * depth
		if kind == "S" then
			table.insert(checkpoints, z)
			Greybox.part(
				f,
				"Safe" .. i,
				CFrame.new(start.X, start.Y + 0.1, z),
				Vector3.new(width, 0.2, depth),
				pal.Ground
			)
			-- candy trees along the verge
			for _, sx in { -1, 1 } do
				local x = start.X + sx * (width / 2 + 6)
				Greybox.part(
					f,
					"TreeStem",
					CFrame.new(x, start.Y + 2, z),
					Vector3.new(1, 4, 1),
					Palette.Core.CreamPaper
				)
				Greybox.ball(
					f,
					"TreeTop",
					Vector3.new(x, start.Y + 5.5, z),
					5,
					if i % 2 == 0 then pal.Accent2 else Palette.Core.Butter
				)
			end
			roadsInGroup = 0
		else
			roadsInGroup += 1
			Greybox.part(
				f,
				"Road" .. i,
				CFrame.new(start.X, start.Y + 0.1, z),
				Vector3.new(width, 0.2, depth),
				pal.Lane
			)
			Greybox.part(
				f,
				"Line" .. i,
				CFrame.new(start.X, start.Y + 0.25, z - depth / 2 + 0.2),
				Vector3.new(width, 0.1, 0.4),
				Palette.Core.CreamPaper
			)
			local dir = if i % 2 == 0 then 1 else -1
			local speed = rng:NextNumber(12, 22)
			local count = rng:NextInteger(2, 3)
			for c = 1, count do
				local car = Greybox.part(
					cars,
					"Car",
					CFrame.new(start.X, start.Y + 2, z),
					Vector3.new(7, 3.5, 5),
					CAR_COLOURS[rng:NextInteger(1, #CAR_COLOURS)],
					{
						CanCollide = false,
					}
				)
				car:SetAttribute("CentreX", start.X)
				car:SetAttribute("Span", width + 14)
				car:SetAttribute("Dir", dir)
				car:SetAttribute("Speed", speed)
				car:SetAttribute("Phase", (c - 1) / count + rng:NextNumber(0, 0.12))
				local roofPart = Greybox.part(
					car,
					"Roof",
					car.CFrame * CFrame.new(0, 2.4, 0),
					Vector3.new(4, 1.4, 4.4),
					Palette.Core.CreamPaper,
					{
						CanCollide = false,
						Anchored = false,
						Massless = true,
					}
				)
				local w = Instance.new("WeldConstraint")
				w.Part0, w.Part1 = car, roofPart
				w.Parent = roofPart
			end
		end
	end
	-- the house lot at the end
	local hz = z0 - n * depth - 15
	Greybox.part(
		f,
		"Lot",
		CFrame.new(start.X, start.Y + 0.1, hz),
		Vector3.new(width, 0.2, 30),
		pal.Ground
	)
	Greybox.part(
		f,
		"HouseBody",
		CFrame.new(start.X, start.Y + 7, hz - 6),
		Vector3.new(18, 14, 14),
		Palette.Core.CreamPaper
	)
	local roof = Greybox.part(
		f,
		"HouseRoofL",
		CFrame.new(start.X - 4.5, start.Y + 17, hz - 6) * CFrame.Angles(0, 0, math.rad(30)),
		Vector3.new(12, 1.5, 16),
		pal.Accent2
	)
	Greybox.part(
		f,
		"HouseRoofR",
		CFrame.new(start.X + 4.5, start.Y + 17, hz - 6) * CFrame.Angles(0, 0, math.rad(-30)),
		Vector3.new(12, 1.5, 16),
		roof.Color
	)
	local door = Greybox.part(
		f,
		"Door",
		CFrame.new(start.X, start.Y + 4, hz + 1.1),
		Vector3.new(5, 8, 0.6),
		Palette.Core.Butter
	)
	local sign = Greybox.sign(
		f,
		"HouseSign",
		CFrame.new(start.X, start.Y + 11, hz + 1.2) * CFrame.Angles(0, math.rad(180), 0),
		Vector2.new(14, 2.6),
		"",
		Palette.Core.Butter,
		Palette.Core.InkPlum
	)
	sign.CFrame = CFrame.lookAt(sign.Position, sign.Position + Vector3.new(0, 0, 1))
	-- forward distance / walk speed x 1.15, plus a little for waiting on traffic
	local T = (n * depth + 10) / WALK_SPEED * 1.15 + 6
	log:info("built", { island = id, lanes = n, T = math.floor(T * 10) / 10 })
	return {
		Island = id,
		Folder = f,
		Start = CFrame.lookAt(start + Vector3.new(0, 3, 0), start + Vector3.new(0, 3, -10)),
		Door = door,
		HouseSign = sign,
		Checkpoints = checkpoints,
		T = T,
	}
end

function RouteZone.init()
	for id, cfg in WorldLayout.Islands do
		zones[id] = build(id, cfg)
	end
end

function RouteZone.start() end

return RouteZone
