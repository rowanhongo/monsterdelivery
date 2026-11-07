--!strict
-- config/Generator
--
-- Rules for the seeded procedural routes (shared/route). A route is fully determined by
-- its seed, so every server and client builds the same route for the same house:
--
--     seed = islandId * 10000 + house * 10 + routeIndex
--
-- routeIndex: 1 Walking A, 2 Walking B, 3 Secret, 4 Team, 9 Big Delivery (house = 0 for
-- Big Delivery, which belongs to the island rather than a house).
--
-- Every route must pass the solver: a reachable path exists through the deterministic
-- obstacle schedule. Target time T = fastest traversal x 1.15.

export type RouteKindRule = {
	RouteIndex: number,
	DurationMin: number, -- seconds, target length of a good run
	DurationMax: number,
	TungAmbushes: number, -- fixed count; Walking uses TungChance instead
	TungChance: number?, -- Walking only: chance this run has one ambush
}

local Generator = {}

Generator.SEED_ISLAND_FACTOR = 10_000
Generator.SEED_HOUSE_FACTOR = 10

-- At least one safe lane (a checkpoint) after every 3 hazard lanes.
Generator.MaxHazardLanesInARow = 3

-- T = fastest traversal x this.
Generator.TargetMultiplier = 1.15

-- How many times the generator may re-roll a sub-seed before failing a route loudly.
Generator.MaxSolveAttempts = 20

Generator.Kinds = {
	WalkingA = {
		RouteIndex = 1,
		DurationMin = 60,
		DurationMax = 75,
		TungAmbushes = 0,
		TungChance = 0.5,
	},
	WalkingB = {
		RouteIndex = 2,
		DurationMin = 60,
		DurationMax = 75,
		TungAmbushes = 0,
		TungChance = 0.5,
	},
	Secret = { RouteIndex = 3, DurationMin = 75, DurationMax = 90, TungAmbushes = 1 },
	-- Team duration is not in the spec; Walking's range is the placeholder.
	Team = { RouteIndex = 4, DurationMin = 60, DurationMax = 75, TungAmbushes = 0 },
	-- "About 120 s" in the spec; +-10 s is the placeholder band.
	BigDelivery = { RouteIndex = 9, DurationMin = 110, DurationMax = 130, TungAmbushes = 2 },
} :: { [string]: RouteKindRule }

function Generator.seedFor(islandId: number, house: number, routeIndex: number): number
	return islandId * Generator.SEED_ISLAND_FACTOR
		+ house * Generator.SEED_HOUSE_FACTOR
		+ routeIndex
end

return Generator
