--!strict
-- config/Jobs
--
-- Jobs, bought with Tips. One job slot (+2 with the Job Slots pass). A job levels up from
-- deliveries made WITH it equipped: level 2 at 10 deliveries, level 3 at 40.
--
-- EffectByLevel: the spec gives two values per job ("+5%/+12%"). Read as level 2 and
-- level 3; level 1 gives no passive and unlocks the job's gear. That reading is recorded
-- in DECISIONS.md as an interpretation to confirm.
--
-- Units: CostTips in Tips; Runner = walk speed fraction; Bodyguard = extra seconds on the
-- BURP window; Cocoon Hunter = added lost-cocoon chance (absolute, 0.01 = +1 point); Lucky
-- Charmer = added Shiny chance (absolute).

export type Job = {
	Id: string,
	Name: string,
	CostTips: number,
	Effect: string, -- what EffectByLevel measures
	EffectByLevel: { number }, -- index = job level
	Gear: { string }, -- config/Gear ids: tier 1, tier 2
}

local Jobs = {}

Jobs.BaseSlots = 1
Jobs.PassBonusSlots = 2
Jobs.DeliveriesForLevel = { 0, 10, 40 } -- level 1, 2, 3

Jobs.ById = {
	Runner = {
		Id = "Runner",
		Name = "Runner",
		CostTips = 1_000,
		Effect = "WalkSpeedFraction",
		EffectByLevel = { 0, 0.05, 0.12 },
		Gear = { "SpeedBoots", "RocketShoes" },
	},
	Bodyguard = {
		Id = "Bodyguard",
		Name = "Bodyguard",
		CostTips = 5_000,
		Effect = "BurpWindowSeconds",
		EffectByLevel = { 0, 0.3, 0.6 },
		Gear = { "BurpBooster", "MegaBurp" },
	},
	CocoonHunter = {
		Id = "CocoonHunter",
		Name = "Cocoon Hunter",
		CostTips = 25_000,
		Effect = "LostCocoonChance",
		EffectByLevel = { 0, 0.01, 0.03 },
		Gear = { "CocoonRadar", "LuckyMap" },
	},
	LuckyCharmer = {
		Id = "LuckyCharmer",
		Name = "Lucky Charmer",
		CostTips = 100_000,
		Effect = "ShinyChance",
		EffectByLevel = { 0, 0.005, 0.01 },
		Gear = { "LuckyRattle", "GoldenRattle" },
	},
} :: { [string]: Job }

return Jobs
