--!strict
-- util/CrateLineup  GREYBOX (D51, D52)
--
-- The crate of a 15-minute UTC window. Rolled from the window number, so every server (and the
-- client's label) gets the same crate with no network traffic.

local Config = require(script.Parent.Parent.config.Crate)
local Rarities = require(script.Parent.Parent.config.Rarities)
local TownSpecies = require(script.Parent.Parent.content.species.town) :: any

export type Zone = { From: number, Rarity: string }
export type Crate = { Window: number, Name: string, Mix: { [string]: { any } }, Zones: { Zone } }

local CrateLineup = {}

function CrateLineup.window(now: number): number
	return math.floor(now / Config.RotateSeconds)
end

-- seconds until the next crate
function CrateLineup.secondsLeft(now: number): number
	return Config.RotateSeconds - (now % Config.RotateSeconds)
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
	-- this crate's own band widths (D66)
	local widths = {}
	local others = 0
	for _, b in Config.BandRanges do
		local w = rng:NextNumber(b.Min, b.Max)
		widths[b.Rarity] = w
		others += w
	end
	local room = 100 - Config.CommonMin
	local squeeze = if others > room then room / others else 1
	local zones = { { From = 0, Rarity = "Common" } }
	local at = 100 - others * squeeze
	for _, b in Config.BandRanges do
		table.insert(zones, { From = at / 100, Rarity = b.Rarity })
		at += widths[b.Rarity] * squeeze
	end
	local name = Config.Names[window % #Config.Names + 1]
	return { Window = window, Name = name .. " Crate", Mix = mix, Zones = zones }
end

-- one of the crate's babies of this rarity (falls back to Common if the rarity is empty)
function CrateLineup.pick(crate: Crate, rarity: string, rng: Random): any
	local pool = crate.Mix[rarity]
	if pool == nil or #pool == 0 then
		pool = crate.Mix.Common
	end
	return pool[rng:NextInteger(1, #pool)]
end

return CrateLineup
