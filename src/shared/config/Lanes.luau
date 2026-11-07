--!strict
-- config/Lanes
--
-- Crossy Road-style lane kinds a route is built from. Every number here is a PLACEHOLDER
-- starting point for the generator; tune on real runs.
--
-- Units: Depth in studs (how far the lane is, start to door direction); speeds in
-- studs/second; periods in seconds between obstacles passing one point.

export type LaneKind = {
	Id: string,
	Hazard: boolean, -- false = a safe lane (and a checkpoint)
	Depth: number,
	SpeedMin: number?,
	SpeedMax: number?,
	PeriodMin: number?,
	PeriodMax: number?,
	ObstacleLength: number?, -- studs along the lane
	Islands: { string }?, -- nil = any island
	Notes: string,
}

local Lanes = {}

Lanes.ById = {
	Safe = {
		Id = "Safe",
		Hazard = false,
		Depth = 12,
		Notes = "Grass/pavement. Checkpoint: a hit sends you back to the last one.",
	},
	Road = {
		Id = "Road",
		Hazard = true,
		Depth = 12,
		SpeedMin = 14,
		SpeedMax = 30,
		PeriodMin = 2.0,
		PeriodMax = 4.5,
		ObstacleLength = 10,
		Islands = { "town" },
		Notes = "Cars. Getting hit = dizzy.",
	},
	River = {
		Id = "River",
		Hazard = true,
		Depth = 12,
		SpeedMin = 6,
		SpeedMax = 14,
		PeriodMin = 2.5,
		PeriodMax = 5.0,
		ObstacleLength = 14,
		Islands = { "river" },
		Notes = "Logs. Inverse hazard: you must be ON a log; water = fall.",
	},
	Lava = {
		Id = "Lava",
		Hazard = true,
		Depth = 12,
		SpeedMin = 5,
		SpeedMax = 12,
		PeriodMin = 2.5,
		PeriodMax = 5.0,
		ObstacleLength = 10,
		Islands = { "lava" },
		Notes = "Floating rocks over lava. Inverse hazard, like River.",
	},
	SpringPad = {
		Id = "SpringPad",
		Hazard = true,
		Depth = 24,
		Notes = "A gap crossed only by a spring pad (CollectionService tag SpringPad).",
	},
	Hurdle = {
		Id = "Hurdle",
		Hazard = true,
		Depth = 12,
		SpeedMin = 0,
		SpeedMax = 0,
		Notes = "Static hurdles to jump over; missing a jump = trip (dizzy).",
	},
} :: { [string]: LaneKind }

return Lanes
