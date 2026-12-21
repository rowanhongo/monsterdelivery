--!strict
-- config/Rebirths
--
-- Rebirth costs and rewards (docs/PROGRESSION_LOOP.md). Paid in STARS; resets your gems
-- (Tips) to 0 and keeps everything else (stops, islands, box slots, cosmetics). Each rebirth
-- raises the box-slot cap. Rebirths are never sold for Robux (star packs are the shortcut).
-- Bonuses are fractions (0.05 = +5%).

export type Rebirth = {
	Number: number,
	CostGems: number, -- paid in gems; your other gems are kept (2026-11-22: no more reset)
	MinLevel: number, -- your level must be at least this (2026-11-22: 5, 25, 50, 75)
	SlotCap: number, -- most box slots you can own at this rebirth
	Unlocks: { string }, -- human-readable; the systems that gate on it read the number
}

local Rebirths = {}

Rebirths.MaxAtLaunch = 4
Rebirths.SlotCapAtStart = 1 -- box slots before any rebirth

-- Each rebirth adds this much walk speed and Tips (additive: 3 rebirths = +15%).
Rebirths.SpeedBonusPerRebirth = 0.05
Rebirths.TipsBonusPerRebirth = 0.05

Rebirths.List = {
	{ Number = 1, CostGems = 2500, MinLevel = 5,
		 SlotCap = 3, Unlocks = { "Pod level 2", "Vehicles" } },
	{ Number = 2, CostGems = 15000, MinLevel = 25, SlotCap = 5, Unlocks = {} },
	{ Number = 3, CostGems = 40000, MinLevel = 50, SlotCap = 7, Unlocks = {} },
	{ Number = 4, CostGems = 80000, MinLevel = 75, SlotCap = 10, Unlocks = {} },
} :: { Rebirth }

-- Gates other systems read.
Rebirths.Gates = {
	Tier2Gear = 3,
	Incubator7 = 4,
	Incubator8 = 8,
}

return Rebirths
