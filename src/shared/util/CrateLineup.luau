--!strict
-- util/CrateLineup  GREYBOX (D51, D52)
--
-- The crate of a 15-minute UTC window. Rolled from the window number, so every server (and the
-- client's label) gets the same crate with no network traffic.

local Config = require(script.Parent.Parent.config.Crate)
local TownSpecies = require(script.Parent.Parent.content.species.town) :: any

export type Crate = { Window: number, Name: string, Mix: { [string]: { any } } }

local CrateLineup = {}

function CrateLineup.window(now: number): number
	return math.floor(now / Config.RotateSeconds)
end

function CrateLineup.get(window: number): Crate
	local rng = Random.new(window * 7919 + 104729)
	local mix = {}
	for rarity, n in Config.Mix do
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
	return { Window = window, Name = name .. " Crate", Mix = mix }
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
