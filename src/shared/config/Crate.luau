--!strict
-- config/Crate  GREYBOX (D50, D51)
--
-- The Crank Crate: how a baby is got. Stand in your pod's red zone, whistle, pick one of the
-- three crates on offer, and a stork brings it. Then TAP to wind (C on PC, the TAP button on
-- phones). A timer shows above the crate:
--   * keep a steady pace (taps per second above Cruise) and LUCK rises;
--   * slow down and luck drains back toward Common;
--   * tap faster than Safe and the crate STRAINS: cracks spread, and at full strain it bursts
--     (a Common). Ease off and the strain settles.
-- POP whenever you like; when the timer runs out it pops by itself. Luck tilts the roll toward
-- the crate's rarer babies. The crate's mix is never shown, so nobody knows a crate's best baby.
--
-- The three crates on offer change every RotateSeconds on the UTC clock, the same in every
-- server (seeded by the window number).

local Crate = {}

Crate.TimerSeconds = 12
Crate.ArriveSeconds = 3 -- whistle to the stork over your crate (it flies at a stork's pace)
Crate.FallSeconds = 0.8 -- the stork lets go; the crate drops onto the pod
Crate.CooldownSeconds = 3
Crate.MaxTapsPerSecond = 14 -- extra taps are ignored (anti auto-clicker)

Crate.Cruise = 3 -- taps/s: below this, luck drains
Crate.Safe = 4.5 -- taps/s: above this, the crate strains
Crate.LuckGain = 0.05 -- luck per second, per tap/s above Cruise
Crate.LuckDrain = 0.08 -- luck per second, per tap/s below Cruise
Crate.StrainGain = 0.3 -- strain per second, per tap/s above Safe
Crate.StrainEase = 0.2 -- strain per second while at or under Safe
Crate.LuckTilt = 1.8 -- weight x e^(LuckTilt * luck * (rarity order - 1))

-- The lineup: three crates every 15 minutes, each with its own small hidden mix.
Crate.RotateSeconds = 15 * 60
Crate.PerWindow = 3
Crate.Commons = 3 -- every crate has this many Commons (a burst always has one to give)
Crate.TopRarity = { -- each crate rolls its best rarity from these weights
	{ Rarity = "Rare", Weight = 40 },
	{ Rarity = "Epic", Weight = 35 },
	{ Rarity = "Legendary", Weight = 20 },
	{ Rarity = "Mythic", Weight = 5 },
}
Crate.PerTier = { Min = 1, Max = 2 } -- species of each rarity between Common and the top
Crate.BaseWeight = { -- chance weight of ONE species of this rarity inside a crate
	Common = 30,
	Rare = 12,
	Epic = 5,
	Legendary = 1.5,
	Mythic = 0.3,
}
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

return Crate
