--!strict
-- types/Route
--
-- Shapes shared by the route generator, solver and schedule (shared/route) and by the
-- RouteRun service and RunHud controller. Pure data: no instances, so the generator can be
-- tested without a DataModel.

local Route = {}

-- Which route on a house. The number is part of the seed (see shared/config/Generator).
export type RouteKind = "WalkingA" | "WalkingB" | "Secret" | "Team" | "BigDelivery"

-- One lane of a route, front (start) to back (door).
export type Lane = {
	Index: number,
	Kind: string, -- shared/config/Lanes key: "Safe", "Road", "River", "Lava", "SpringPad", "Hurdle"
	Checkpoint: boolean, -- safe lanes are checkpoints: a hit sends you back to the last one
	Direction: number, -- 1 or -1: which way the obstacles travel
	Speed: number, -- studs/second the obstacles travel
	Period: number, -- seconds between obstacles at a fixed point
	Phase: number, -- seconds offset into the period at t = 0
}

export type RouteDefinition = {
	Seed: number,
	IslandId: number,
	House: number,
	Kind: RouteKind,
	Lanes: { Lane },
	TungSpots: { number }, -- lane indices that hold a TUNG ambush (empty when none)
	FastestTime: number, -- seconds, from the solver
	TargetTime: number, -- T = FastestTime x Generator.TargetMultiplier
}

return Route
