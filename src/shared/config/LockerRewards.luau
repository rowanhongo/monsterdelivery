--!strict
-- config/LockerRewards
--
-- The daily Locker: one weighted random reward from these 30 (one open per UTC day).
--
-- WEIGHTS ARE PERCENT and sum to 100. The spec fixes four of them -- Legendary egg 2%,
-- Mythic egg 0.5%, Cosmic egg 0.1%, locker patch 1% -- and the rest are PLACEHOLDERS
-- weighted toward the small rewards. The Locker is free (not a paid random item), so the
-- table may replicate; if it should be secret, move the weights to the server.

export type LockerReward = {
	Id: string,
	Kind: string, -- "Tips" | "Egg" | "SpeedUp" | "Gear" | "Boost" | "Product" | "Timed" | "Patch" | "Parcel"
	Amount: number, -- Tips amount, egg count, item count or minutes (per Kind)
	Item: string?, -- rarity, gear/boost/product key, or timed effect
	Weight: number, -- percent
}

local LockerRewards = {}

LockerRewards.List = {
	{ Id = "tips_100", Kind = "Tips", Amount = 100, Weight = 9 },
	{ Id = "tips_250", Kind = "Tips", Amount = 250, Weight = 9 },
	{ Id = "tips_500", Kind = "Tips", Amount = 500, Weight = 8 },
	{ Id = "tips_1000", Kind = "Tips", Amount = 1_000, Weight = 7 },
	{ Id = "tips_2500", Kind = "Tips", Amount = 2_500, Weight = 5 },
	{ Id = "tips_5000", Kind = "Tips", Amount = 5_000, Weight = 4 },
	{ Id = "tips_10000", Kind = "Tips", Amount = 10_000, Weight = 2.5 },
	{ Id = "tips_25000", Kind = "Tips", Amount = 25_000, Weight = 1 },

	{ Id = "common_x1", Kind = "Egg", Item = "Common", Amount = 1, Weight = 8 },
	{ Id = "common_x2", Kind = "Egg", Item = "Common", Amount = 2, Weight = 5 },
	{ Id = "common_x3", Kind = "Egg", Item = "Common", Amount = 3, Weight = 3 },
	{ Id = "rare_x1", Kind = "Egg", Item = "Rare", Amount = 1, Weight = 4 },
	{ Id = "rare_x2", Kind = "Egg", Item = "Rare", Amount = 2, Weight = 2 },
	{ Id = "epic_x1", Kind = "Egg", Item = "Epic", Amount = 1, Weight = 3 },
	{ Id = "legendary_x1", Kind = "Egg", Item = "Legendary", Amount = 1, Weight = 2 }, -- spec
	{ Id = "mythic_x1", Kind = "Egg", Item = "Mythic", Amount = 1, Weight = 0.5 }, -- spec
	{ Id = "cosmic_x1", Kind = "Egg", Item = "Cosmic", Amount = 1, Weight = 0.1 }, -- spec

	{ Id = "speedup_x1", Kind = "SpeedUp", Amount = 1, Weight = 5 },
	{ Id = "speedup_x2", Kind = "SpeedUp", Amount = 2, Weight = 2.5 },

	-- One reward that gives both items.
	{
		Id = "boots_and_booster",
		Kind = "Gear",
		Item = "SpeedBoots+BurpBooster",
		Amount = 1,
		Weight = 3,
	},
	{ Id = "lucky_rattle", Kind = "Gear", Item = "LuckyRattle", Amount = 1, Weight = 2 },

	{ Id = "golden_bottle", Kind = "Boost", Item = "GoldenBottle", Amount = 1, Weight = 2.5 },
	{ Id = "tung_repellent", Kind = "Boost", Item = "TungRepellent", Amount = 1, Weight = 2.5 },
	{ Id = "delivery_copter", Kind = "Boost", Item = "DeliveryCopter", Amount = 1, Weight = 2.5 },
	{ Id = "lucky_hatch", Kind = "Product", Item = "LuckyHatch", Amount = 1, Weight = 1.5 },

	{ Id = "double_tips_15", Kind = "Timed", Item = "DoubleTips", Amount = 15, Weight = 1.5 },
	{ Id = "double_tips_30", Kind = "Timed", Item = "DoubleTips", Amount = 30, Weight = 0.9 },
	{ Id = "double_warm_30", Kind = "Timed", Item = "DoubleWarm", Amount = 30, Weight = 1 },

	{ Id = "locker_patch", Kind = "Patch", Item = "Locker", Amount = 1, Weight = 1 }, -- spec
	-- A paid random item: where Policy restricts those, the Locker must swap this for Tips.
	{ Id = "mystery_parcel", Kind = "Parcel", Item = "MysteryParcelSmall", Amount = 1, Weight = 1 },
} :: { LockerReward }

return LockerRewards
