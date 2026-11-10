--!strict
-- config/Crate  GREYBOX (D50)
--
-- The Crank Crate: how a baby is got (replaces the cocoon shop + incubator). Whistle at your
-- pod, a stork drops a crate, you WIND its handle. The further the meter, the rarer the baby
-- when you POP the lid. But every crate has a hidden burst point; wind past it and the crate
-- bursts open by itself and you only get a Common.
--
-- The burst point is rolled once per crate from Survival (push-your-luck with a hidden
-- threshold, the Balloon Analogue Risk Task shape). Survival[i] = chance a crate is still
-- whole at Fill. Creaks and shudders grow as you near the point, plus fake creaks, so the
-- tell is honest but not exact.

local Crate = {}

Crate.CooldownSeconds = 6 -- between a pop/burst and the next whistle (greybox)
Crate.DropSeconds = 2.2 -- stork drop, sky to pod floor
Crate.WindPerSecond = 0.2 -- meter per second of holding Wind: an empty-to-full wind is 5 s
Crate.SafeFill = 0.3 -- never bursts below this, so a first crank always feels safe

-- Pop at Fill >= From gets this rarity. The top zone is thin on purpose.
Crate.Zones = {
	{ From = 0, Rarity = "Common" },
	{ From = 0.3, Rarity = "Rare" },
	{ From = 0.55, Rarity = "Epic" },
	{ From = 0.75, Rarity = "Legendary" },
	{ From = 0.92, Rarity = "Mythic" },
}

-- Chance the crate has not burst by Fill (straight lines between points). 1% never burst.
Crate.Survival = {
	{ Fill = 0.3, Alive = 1 },
	{ Fill = 0.55, Alive = 0.6 },
	{ Fill = 0.75, Alive = 0.25 },
	{ Fill = 0.92, Alive = 0.05 },
	{ Fill = 1, Alive = 0.01 },
}

Crate.WarnSpan = 0.15 -- shudder ramps up over this much meter before the burst point
Crate.FakeCreakChance = 0.6 -- per second while winding past SafeFill

function Crate.zoneAt(fill: number): string
	local r = "Common"
	for _, z in Crate.Zones do
		if fill >= z.From then
			r = z.Rarity
		end
	end
	return r
end

-- u in [0,1) -> burst fill (inverse of Survival). Returns 2 for "never bursts".
function Crate.burstFrom(u: number): number
	local pts = Crate.Survival
	if u < pts[#pts].Alive then
		return 2
	end
	for i = 2, #pts do
		local a, b = pts[i - 1], pts[i]
		if u >= b.Alive then
			local t = (a.Alive - u) / (a.Alive - b.Alive)
			return a.Fill + (b.Fill - a.Fill) * t
		end
	end
	return 1
end

return Crate
