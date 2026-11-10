--!strict
-- util/CrateLineup  GREYBOX (D51)
--
-- The three crates on offer in a 15-minute UTC window. Rolled from the window number, so every
-- server (and the client's menu) gets the same lineup with no network traffic. The server alone
-- rolls what comes OUT of a crate; the client only reads names.

local Config = require(script.Parent.Parent.config.Crate)
local Rarities = require(script.Parent.Parent.config.Rarities)
local TownSpecies = require(script.Parent.Parent.content.species.town) :: any

export type Entry = { Species: any, Weight: number, Order: number }
export type Crate = { Slot: number, Name: string, Mix: { Entry } }

local CrateLineup = {}

function CrateLineup.window(now: number): number
	return math.floor(now / Config.RotateSeconds)
end

function CrateLineup.secondsLeft(now: number): number
	return Config.RotateSeconds - (now % Config.RotateSeconds)
end

local function take(rng: Random, rarity: string, n: number, into: { Entry })
	local pool = {}
	for _, sp in TownSpecies do
		if sp.Rarity == rarity and not sp.Tutorial then
			table.insert(pool, sp)
		end
	end
	for _ = 1, math.min(n, #pool) do
		local sp = table.remove(pool, rng:NextInteger(1, #pool))
		table.insert(into, {
			Species = sp,
			Weight = (Config.BaseWeight :: any)[rarity],
			Order = (Rarities.ById :: any)[rarity].Order,
		})
	end
end

local function rollTop(rng: Random): string
	local total = 0
	for _, t in Config.TopRarity do
		total += t.Weight
	end
	local r = rng:NextNumber() * total
	for _, t in Config.TopRarity do
		r -= t.Weight
		if r <= 0 then
			return t.Rarity
		end
	end
	return Config.TopRarity[1].Rarity
end

function CrateLineup.get(window: number): { Crate }
	local out = {}
	local names = table.clone(Config.Names)
	for slot = 1, Config.PerWindow do
		local rng = Random.new(window * 7919 + slot * 104729)
		local name = table.remove(names, rng:NextInteger(1, #names)) :: string
		local top = rollTop(rng)
		local topOrder = (Rarities.ById :: any)[top].Order
		local mix: { Entry } = {}
		take(rng, "Common", Config.Commons, mix)
		for _, id in Rarities.Order do
			local order = (Rarities.ById :: any)[id].Order
			if order > 1 and order <= topOrder then
				local n = if order == topOrder
					then 1
					else rng:NextInteger(Config.PerTier.Min, Config.PerTier.Max)
				take(rng, id, n, mix)
			end
		end
		table.insert(out, { Slot = slot, Name = name .. " Crate", Mix = mix })
	end
	return out
end

-- luck 0..1 tilts the weights toward the crate's rarer babies.
function CrateLineup.roll(crate: Crate, luck: number, rng: Random): any
	local total = 0
	local ws = {}
	for i, e in crate.Mix do
		ws[i] = e.Weight * math.exp(Config.LuckTilt * luck * (e.Order - 1))
		total += ws[i]
	end
	local r = rng:NextNumber() * total
	for i, e in crate.Mix do
		r -= ws[i]
		if r <= 0 then
			return e.Species
		end
	end
	return crate.Mix[1].Species
end

-- a burst gives one of the crate's Commons
function CrateLineup.common(crate: Crate, rng: Random): any
	local commons = {}
	for _, e in crate.Mix do
		if e.Order == 1 then
			table.insert(commons, e.Species)
		end
	end
	return commons[rng:NextInteger(1, #commons)]
end

return CrateLineup
