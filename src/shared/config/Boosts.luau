--!strict
-- config/Boosts
--
-- In-run boosts, bought with Robux (developer products in config/Products, same keys).
--
--   Reward kind -- changes what the run PAYS. Does not affect S+ eligibility.
--   Assist kind -- makes the run EASIER. An assisted run can earn S but never S+.

export type Boost = {
	Id: string,
	Name: string,
	Kind: "Reward" | "Assist",
	Effect: string,
	Value: number,
}

local Boosts = {}

Boosts.ById = {
	GoldenBottle = {
		Id = "GoldenBottle",
		Name = "Golden Bottle",
		Kind = "Reward",
		Effect = "TipsMultiplier",
		Value = 3, -- x3 Tips for this delivery
	},
	LuckyBubble = {
		Id = "LuckyBubble",
		Name = "Lucky Bubble",
		Kind = "Reward",
		Effect = "ShinyAtDoorChance",
		Value = 0.05, -- 5% the baby turns Shiny at the door
	},
	CocoonMagnet = {
		Id = "CocoonMagnet",
		Name = "Cocoon Magnet",
		Kind = "Reward",
		Effect = "LostCocoonChance",
		Value = 0.12, -- lost cocoon chance on a Secret run becomes 12% (from 3%)
	},
	DeliveryCopter = {
		Id = "DeliveryCopter",
		Name = "Delivery Copter",
		Kind = "Assist",
		Effect = "SkipLanes",
		Value = 4, -- lanes skipped
	},
	TungRepellent = {
		Id = "TungRepellent",
		Name = "TUNG Repellent",
		Kind = "Assist",
		Effect = "NoTung",
		Value = 1, -- no TUNG ambushes this run
	},
	DizzyShield = {
		Id = "DizzyShield",
		Name = "Dizzy Shield",
		Kind = "Assist",
		Effect = "IgnoreHits",
		Value = 2, -- the next 2 hits do nothing
	},
} :: { [string]: Boost }

return Boosts
