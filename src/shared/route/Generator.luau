--!strict
-- route/Generator  (pure functions)
--
-- OWNS: building a RouteDefinition from a seed. Pure: same seed in, same route out, on
-- every server and client, with no instances and no global randomness (util/Rng only).
-- That is what lets the client draw a route the server is simulating, and lets the
-- generator be tested on its own.
--
-- Rules (config/Generator): at least one safe lane after every 3 hazard lanes (those safe
-- lanes are checkpoints); deterministic obstacle schedules (route/Schedule); every route
-- must pass route/Solver; T = fastest traversal x 1.15.
--
-- STUB: only the seed formula is real.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GeneratorConfig = require(ReplicatedStorage.Shared.config.Generator)
local RouteTypes = require(ReplicatedStorage.Shared.types.Route)

local Generator = {}

-- seed = islandId * 10000 + house * 10 + routeIndex
function Generator.seedFor(islandId: number, house: number, kind: RouteTypes.RouteKind): number
	local rule = GeneratorConfig.Kinds[kind]
	assert(rule ~= nil, `[route.Generator] unknown route kind {kind}`)
	return GeneratorConfig.seedFor(islandId, house, rule.RouteIndex)
end

-- Builds the route for `seed`. STUB: not implemented yet.
function Generator.generate(
	_seed: number,
	_islandId: number,
	_house: number,
	_kind: RouteTypes.RouteKind
): RouteTypes.RouteDefinition?
	return nil
end

return Generator
