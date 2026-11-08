--!strict
-- Rng
--
-- Seeded randomness. Routes, obstacle schedules and Cocoon Shop stock must come out the same
-- on every server and every client for the same seed, so nothing that has to agree may
-- use math.random (one global stream, shared with every other caller). Each use builds
-- its own Random from a seed.
--
--     local rng = Rng.new(seed)
--     rng:int(1, 6)
--     rng:chance(0.05)
--     rng:weighted({ { Value = "Common", Weight = 60 }, { Value = "Rare", Weight = 28 } })
--
-- Odds that must stay secret are never passed through shared code paths that a client can
-- reach with real numbers -- the server rolls them and sends only the outcome.

local Rng = {}
Rng.__index = Rng

export type Rng = typeof(setmetatable(
	{} :: {
		random: Random,
	},
	Rng
))

export type WeightedEntry<T> = { Value: T, Weight: number }

function Rng.new(seed: number?): Rng
	return setmetatable({ random = if seed ~= nil then Random.new(seed) else Random.new() }, Rng)
end

-- Integer in [min, max], inclusive.
function Rng.int(self: Rng, min: number, max: number): number
	return self.random:NextInteger(min, max)
end

-- Number in [min, max).
function Rng.number(self: Rng, min: number?, max: number?): number
	return self.random:NextNumber(min or 0, max or 1)
end

-- True with probability p (0..1).
function Rng.chance(self: Rng, p: number): boolean
	return self.random:NextNumber() < p
end

-- Picks one entry by weight. Weights need not sum to anything in particular.
function Rng.weighted<T>(self: Rng, entries: { WeightedEntry<T> }): T
	local total = 0
	for _, entry in entries do
		total += entry.Weight
	end
	assert(total > 0, "[Rng] weighted() needs a positive total weight")
	local roll = self.random:NextNumber() * total
	for _, entry in entries do
		roll -= entry.Weight
		if roll < 0 then
			return entry.Value
		end
	end
	return entries[#entries].Value
end

-- Picks one element uniformly.
function Rng.pick<T>(self: Rng, list: { T }): T
	assert(#list > 0, "[Rng] pick() on an empty list")
	return list[self.random:NextInteger(1, #list)]
end

return Rng
