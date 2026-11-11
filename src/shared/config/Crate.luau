--!strict
-- config/Crate  GREYBOX (D50, D51, D52)
--
-- The Crank Crate: how a baby is got. Stand in your pod's red zone and whistle: a stork comes
-- out of the sky portal with the current crate and drops it in front of you. TAP to wind (C on
-- PC, the TAP button on phones). Above the crate: a timer and a bar in rarity bands with a
-- marker, so you always know what you'd get right now.
--   * keep a steady pace (taps per second above Cruise) and the marker climbs;
--   * slow down and it drains back toward Common;
--   * tap faster than Safe and the crate STRAINS: cracks spread, and at full strain it bursts
--     early, still giving the band you reached (D61). Ease off and the strain settles.
-- When the timer runs out the crate opens. You get a baby of the band
-- the marker is in, picked from the current crate's babies of that rarity.
--
-- One crate at a time, changing every RotateSeconds on the UTC clock (same in every server).
-- Every crate holds every rarity; what changes is WHICH babies are in it.

local Crate = {}

Crate.TimerSeconds = 8
Crate.ArriveSeconds = 3.5 -- whistle to the stork letting go above your pod
Crate.FallSeconds = 0.5 -- the stork lets go; the crate drops onto the pod
Crate.FallHeight = 12 -- the lowest point of the stork's arc, above the crate's resting spot
Crate.LandAhead = 8 -- the crate lands this far in front of you
Crate.CooldownSeconds = 3
Crate.MaxTapsPerSecond = 14 -- extra taps are ignored (anti auto-clicker)

Crate.TapSmoothing = 0.5 -- seconds: the tap pace is a smoothed rate, so the meters glide
Crate.Cruise = 3.5 -- taps/s: below this the marker drains
Crate.Safe = 5.5 -- taps/s: above this the crate strains
Crate.LuckGain = 0.145 -- marker per second, per tap/s above Cruise (D59)
Crate.LuckTaper = 0.85 -- the climb slows near the top: gain x (1 - LuckTaper x marker)
Crate.LuckDrain = 0.18 -- marker per second, per tap/s below Cruise
Crate.StrainGain = 3 -- strain per second, per tap/s above Safe
Crate.StrainEase = 0.08 -- strain per second while at or under Safe
Crate.StrainKeep = 0.5 -- easing off never takes strain below this share of its peak: cracks stay

-- The bands on the bar: opening with the marker at or past From gives this rarity.
Crate.Zones = {
	{ From = 0, Rarity = "Common" },
	{ From = 0.55, Rarity = "Rare" },
	{ From = 0.75, Rarity = "Epic" },
	{ From = 0.9, Rarity = "Legendary" },
	{ From = 0.99, Rarity = "Mythic" },
}

-- The rotation: one crate per window, holding this many babies of each rarity.
Crate.RotateSeconds = 15 * 60
Crate.Mix = { Common = 3, Rare = 2, Epic = 2, Legendary = 1, Mythic = 1 }
Crate.Names = {
	"Candy",
	"Puffy",
	"Snuggle",
	"Sprinkle",
	"Cloudy",
	"Jelly",
	"Toasty",
	"Bubbly",
	"Fizzy",
	"Cosy",
	"Sugar",
	"Marshmallow",
}

function Crate.zoneAt(luck: number): string
	local r = "Common"
	for _, z in Crate.Zones do
		if luck >= z.From then
			r = z.Rarity
		end
	end
	return r
end

return Crate
