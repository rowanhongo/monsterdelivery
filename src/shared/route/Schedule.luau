--!strict
-- route/Schedule  (pure functions)
--
-- OWNS: where every obstacle in a lane is at time t. Deterministic from the lane's Speed,
-- Period and Phase, so the server, every client and the solver agree without sending
-- obstacle positions over the network -- only the run's start time.
--
-- STUB: not implemented yet.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RouteTypes = require(ReplicatedStorage.Shared.types.Route)

local Schedule = {}

-- Positions along the lane (studs from its left edge) of every obstacle at time `t`
-- seconds after the run started. STUB.
function Schedule.obstaclesAt(_lane: RouteTypes.Lane, _t: number, _laneWidth: number): { number }
	return {}
end

-- Whether a point `x` studs along the lane is blocked (Road/Hurdle) or unsupported
-- (River/Lava) at time `t`. STUB.
function Schedule.isHazardAt(_lane: RouteTypes.Lane, _x: number, _t: number): boolean
	return false
end

return Schedule
