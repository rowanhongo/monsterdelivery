--!strict
-- config/Gear
--
-- Single-use job gear, bought with Tips. A player carries at most 2 gear items in total,
-- and a gear item works only while its job is equipped. Tier 2 needs rebirth 3.
--
-- EFFECT VALUES ARE PLACEHOLDERS: the spec names each item and its price but not what it
-- does in numbers. Each is the obvious one-run version of its job's passive; tune later.

export type Gear = {
	Id: string,
	Name: string,
	Job: string, -- config/Jobs id
	Tier: number, -- 1 or 2
	CostTips: number,
	RebirthsRequired: number,
	Effect: string,
	Value: number, -- placeholder magnitude, units per Effect
}

local Gear = {}

Gear.CarryLimit = 2

Gear.ById = {
	SpeedBoots = {
		Id = "SpeedBoots",
		Name = "Speed Boots",
		Job = "Runner",
		Tier = 1,
		CostTips = 500,
		RebirthsRequired = 0,
		Effect = "WalkSpeedFraction",
		Value = 0.15, -- placeholder: +15% speed for one run
	},
	RocketShoes = {
		Id = "RocketShoes",
		Name = "Rocket Shoes",
		Job = "Runner",
		Tier = 2,
		CostTips = 5_000,
		RebirthsRequired = 3,
		Effect = "WalkSpeedFraction",
		Value = 0.3, -- placeholder
	},
	BurpBooster = {
		Id = "BurpBooster",
		Name = "Burp Booster",
		Job = "Bodyguard",
		Tier = 1,
		CostTips = 800,
		RebirthsRequired = 0,
		Effect = "BurpWindowSeconds",
		Value = 0.5, -- placeholder
	},
	MegaBurp = {
		Id = "MegaBurp",
		Name = "Mega Burp",
		Job = "Bodyguard",
		Tier = 2,
		CostTips = 8_000,
		RebirthsRequired = 3,
		Effect = "BarricadeBurps",
		Value = 1, -- placeholder: one burp breaks a barricade
	},
	CocoonRadar = {
		Id = "CocoonRadar",
		Name = "Cocoon Radar",
		Job = "CocoonHunter",
		Tier = 1,
		CostTips = 2_000,
		RebirthsRequired = 0,
		Effect = "LostCocoonChance",
		Value = 0.03, -- placeholder: +3 points for one Secret run
	},
	LuckyMap = {
		Id = "LuckyMap",
		Name = "Lucky Map",
		Job = "CocoonHunter",
		Tier = 2,
		CostTips = 20_000,
		RebirthsRequired = 3,
		Effect = "LostCocoonChance",
		Value = 0.08, -- placeholder
	},
	LuckyRattle = {
		Id = "LuckyRattle",
		Name = "Lucky Rattle",
		Job = "LuckyCharmer",
		Tier = 1,
		CostTips = 5_000,
		RebirthsRequired = 0,
		Effect = "ShinyChance",
		Value = 0.02, -- placeholder: +2 points on the next hatch
	},
	GoldenRattle = {
		Id = "GoldenRattle",
		Name = "Golden Rattle",
		Job = "LuckyCharmer",
		Tier = 2,
		CostTips = 50_000,
		RebirthsRequired = 3,
		Effect = "GoldenChance",
		Value = 0.02, -- placeholder
	},
} :: { [string]: Gear }

return Gear
