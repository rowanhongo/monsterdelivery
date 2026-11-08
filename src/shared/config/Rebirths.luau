--!strict
-- config/Rebirths
--
-- Rebirth costs and rewards. A rebirth resets TIPS ONLY (cocoons, babies, incubators, crib,
-- islands, book and patches are kept). Rebirths are never sold for Robux.
-- Units: Tips; bonuses are fractions (0.05 = +5%).

export type Rebirth = {
	Number: number,
	CostTips: number,
	Unlocks: { string }, -- human-readable; the systems that gate on it read the number
}

local Rebirths = {}

Rebirths.MaxAtLaunch = 4
Rebirths.FirstCost = 100_000
Rebirths.CostMultiplier = 4.5

-- Each rebirth adds this much walk speed and Tips (additive: 3 rebirths = +15%).
Rebirths.SpeedBonusPerRebirth = 0.05
Rebirths.TipsBonusPerRebirth = 0.05

Rebirths.List = {
	{ Number = 1, CostTips = 100_000, Unlocks = { "Reborn patch" } },
	{ Number = 2, CostTips = 450_000, Unlocks = {} },
	{ Number = 3, CostTips = 2_025_000, Unlocks = { "Tier-2 gear" } },
	{ Number = 4, CostTips = 9_112_500, Unlocks = { "Incubator 7" } },
} :: { Rebirth }

-- Gates other systems read.
Rebirths.Gates = {
	Tier2Gear = 3,
	Incubator7 = 4,
	Incubator8 = 8,
}

return Rebirths
