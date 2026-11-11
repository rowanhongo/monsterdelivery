--!strict
-- util/CrateLineup  GREYBOX (D51, D69)
--
-- What a restock holds. Rolled from the window number (and the player for stock), so every
-- server and the client's shop get the same answer with no network traffic.
--   get(window)            this Quick restock's name and babies of each rarity
--   stock(userId, q, b)    how many of each tier this player may buy, and the lucky tier

local Config = require(script.Parent.Parent.config.Crate)
local Rarities = require(script.Parent.Parent.config.Rarities)
local TownSpecies = require(script.Parent.Parent.content.species.town) :: any

export type Crate = { Window: number, Name: string, Mix: { [string]: { any } } }
export type Stock = { Counts: { [string]: number }, Lucky: string? }

local CrateLineup = {}

function CrateLineup.window(now: number, shelf: string?): number
	return math.floor(now / (Config.Shelves :: any)[shelf or "Quick"])
end

-- seconds until that shelf restocks
function CrateLineup.secondsLeft(now: number, shelf: string?): number
	local every = (Config.Shelves :: any)[shelf or "Quick"]
	return every - (now % every)
end

function CrateLineup.get(window: number): Crate
	local rng = Random.new(window * 7919 + 104729)
	local mix = {}
	-- in rarity order, never dictionary order, so server and client roll the same crate
	for _, rarity in Rarities.Order do
		local n = (Config.Mix :: any)[rarity]
		if n == nil then
			continue
		end
		local pool = {}
		for _, sp in TownSpecies do
			if sp.Rarity == rarity and not sp.Tutorial then
				table.insert(pool, sp)
			end
		end
		local picked = {}
		for _ = 1, math.min(n, #pool) do
			table.insert(picked, table.remove(pool, rng:NextInteger(1, #pool)))
		end
		mix[rarity] = picked
	end
	local name = Config.Names[window % #Config.Names + 1]
	return { Window = window, Name = name .. " Restock", Mix = mix }
end

-- This player's stock for the current Quick and Big windows (before anything is bought).
function CrateLineup.stock(userId: number, quick: number, big: number): Stock
	local counts = {}
	local inStock = {}
	for i, t in Config.Tiers do
		local window = if t.Shelf == "Big" then big else quick
		local rng = Random.new((userId % 1_000_003) * 31 + window * 7919 + i * 104729)
		local n = if rng:NextNumber() < t.Chance then t.Count else 0
		counts[t.Id] = n
		if n ~= 0 and i < #Config.Tiers then
			table.insert(inStock, t.Id)
		end
	end
	local rng = Random.new((userId % 1_000_003) * 17 + quick * 4241)
	local lucky = nil
	if #inStock > 0 and rng:NextNumber() < Config.LuckyChance then
		lucky = inStock[rng:NextInteger(1, #inStock)]
	end
	return { Counts = counts, Lucky = lucky }
end

-- one rarity from a tier's odds (percent)
function CrateLineup.roll(odds: { [string]: number }, rng: Random): string
	local r = rng:NextNumber() * 100
	local last = "Common"
	for _, rarity in Rarities.Order do
		local p = odds[rarity]
		if p then
			last = rarity
			if r < p then
				return rarity
			end
			r -= p
		end
	end
	return last
end

-- one of the restock's babies of this rarity (falls back to Common if the rarity is empty)
function CrateLineup.pick(crate: Crate, rarity: string, rng: Random): any
	local pool = crate.Mix[rarity]
	if pool == nil or #pool == 0 then
		pool = crate.Mix.Common
	end
	return pool[rng:NextInteger(1, #pool)]
end

return CrateLineup
