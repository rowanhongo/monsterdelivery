--!strict
-- route/Solver  (pure functions)
--
-- OWNS: proving a generated route can be crossed, and measuring its fastest traversal
-- time (which sets T). Searches lane by lane over time using route/Schedule, at the base
-- walk speed (config/Tuning.Movement) with no boosts, so T never assumes a bonus.
--
-- STUB: not implemented yet.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RouteTypes = require(ReplicatedStorage.Shared.types.Route)

local Solver = {}

export type Result = {
	Solvable: boolean,
	FastestTime: number?, -- seconds
}

function Solver.solve(_route: RouteTypes.RouteDefinition): Result
	return { Solvable = false, FastestTime = nil }
end

return Solver
