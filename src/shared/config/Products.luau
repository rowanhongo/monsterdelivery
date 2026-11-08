--!strict
-- config/Products
--
-- Everything sold for Robux. Every `id = 0` is a PLACEHOLDER until the item is created on
-- the Creator Dashboard; code must treat 0 as "not for sale yet" (never prompt it).
-- Prices are in Robux. No ads, no trading (gifting only). Rebirths are never sold.
--
-- Mystery Parcels are paid random items: show their odds, and hide and refuse them for any
-- player where PolicyService says ArePaidRandomItemsRestricted (server Policy service).
--
-- Gift versions: every pass and product has a gift product (Gifts below) bought by one
-- player for another.

export type Product = {
	Key: string,
	Name: string,
	PriceRobux: number,
	id: number, -- Roblox game pass / developer product / subscription id; 0 = not created
	Notes: string?,
}

local Products = {}

-- Subscription (monthly).
Products.Subscription = {
	DeliveryClub = {
		Key = "DeliveryClub",
		Name = "Delivery Club",
		PriceRobux = 115,
		id = 0,
		Notes = "+40% Tips, 4th patch slot, daily bonus cocoon, 1 free Golden Bottle/day, Club patch, chat tag",
	},
} :: { [string]: Product }

Products.Club = {
	TipsMultiplier = 1.4,
	-- The 4th patch slot is config/Patches.ClubDisplaySlots.
	DailyGoldenBottles = 1,
}

-- Game passes (one-time).
Products.Passes = {
	DoubleTips = { Key = "DoubleTips", Name = "2x Tips", PriceRobux = 299, id = 0 },
	VIP = {
		Key = "VIP",
		Name = "VIP",
		PriceRobux = 499,
		id = 0,
		Notes = "+10% walk speed, VIP patch, chat tag",
	},
	ExtraIncubators = { Key = "ExtraIncubators", Name = "+2 Incubators", PriceRobux = 349, id = 0 },
	ExtraCrib = { Key = "ExtraCrib", Name = "+4 Crib", PriceRobux = 249, id = 0 },
	ExtraJobSlots = { Key = "ExtraJobSlots", Name = "+2 Job Slots", PriceRobux = 249, id = 0 },
	DoubleWarm = { Key = "DoubleWarm", Name = "2x Warm Speed", PriceRobux = 399, id = 0 },
	AutoPlace = { Key = "AutoPlace", Name = "Auto-Place", PriceRobux = 149, id = 0 },
	WackyPanel = {
		Key = "WackyPanel",
		Name = "Wacky Panel",
		PriceRobux = 8_999,
		id = 0,
		Notes = "Self-only cosmetic commands; see config/Tuning.WackyPanel",
	},
} :: { [string]: Product }

Products.PassEffects = {
	DoubleTipsMultiplier = 2,
	VipSpeedBonus = 0.1,
}

-- Developer products (consumable).
Products.DevProducts = {
	DoubleThisDelivery = {
		Key = "DoubleThisDelivery",
		Name = "Double Tips (this delivery)",
		PriceRobux = 19,
		id = 0,
	},
	SpeedUp = { Key = "SpeedUp", Name = "Speed-up", PriceRobux = 39, id = 0 },
	FinishAllIncubators = {
		Key = "FinishAllIncubators",
		Name = "Finish All Incubators",
		PriceRobux = 99,
		id = 0,
	},
	LuckyHatch = { Key = "LuckyHatch", Name = "Lucky Hatch", PriceRobux = 79, id = 0 },
	ServerRestock = {
		Key = "ServerRestock",
		Name = "Server Restock",
		PriceRobux = 49,
		id = 0,
		Notes = "Restocks THIS server's Cocoon Shop (the global clock restock is unchanged)",
	},
	-- Tips amounts are PLACEHOLDERS (the spec gives prices only).
	TipsPackSmall = { Key = "TipsPackSmall", Name = "Tips Pack S", PriceRobux = 49, id = 0 },
	TipsPackMedium = { Key = "TipsPackMedium", Name = "Tips Pack M", PriceRobux = 199, id = 0 },
	TipsPackLarge = { Key = "TipsPackLarge", Name = "Tips Pack L", PriceRobux = 499, id = 0 },
	MythicCocoon = { Key = "MythicCocoon", Name = "Mythic Cocoon", PriceRobux = 999, id = 0 },
	CosmicCocoon = { Key = "CosmicCocoon", Name = "Cosmic Cocoon", PriceRobux = 1_499, id = 0 },
	MysteryParcelSmall = {
		Key = "MysteryParcelSmall",
		Name = "Mystery Parcel",
		PriceRobux = 49,
		id = 0,
	},
	MysteryParcelMedium = {
		Key = "MysteryParcelMedium",
		Name = "Big Mystery Parcel",
		PriceRobux = 199,
		id = 0,
	},
	MysteryParcelLarge = {
		Key = "MysteryParcelLarge",
		Name = "Huge Mystery Parcel",
		PriceRobux = 449,
		id = 0,
	},
	StampSkin1 = { Key = "StampSkin1", Name = "Stamp Skin (99)", PriceRobux = 99, id = 0 },
	StampSkin2 = { Key = "StampSkin2", Name = "Stamp Skin (249)", PriceRobux = 249, id = 0 },
	StampSkin3 = { Key = "StampSkin3", Name = "Stamp Skin (499)", PriceRobux = 499, id = 0 },
	BurpEffect1 = { Key = "BurpEffect1", Name = "Burp Effect (99)", PriceRobux = 99, id = 0 },
	BurpEffect2 = { Key = "BurpEffect2", Name = "Burp Effect (199)", PriceRobux = 199, id = 0 },
	BurpEffect3 = { Key = "BurpEffect3", Name = "Burp Effect (399)", PriceRobux = 399, id = 0 },
	FoundingCourierPack = {
		Key = "FoundingCourierPack",
		Name = "Founding Courier Pack",
		PriceRobux = 799,
		id = 0,
	},

	-- In-run boosts (config/Boosts says what each does).
	GoldenBottle = { Key = "GoldenBottle", Name = "Golden Bottle", PriceRobux = 49, id = 0 },
	LuckyBubble = { Key = "LuckyBubble", Name = "Lucky Bubble", PriceRobux = 39, id = 0 },
	CocoonMagnet = { Key = "CocoonMagnet", Name = "Cocoon Magnet", PriceRobux = 79, id = 0 },
	DeliveryCopter = { Key = "DeliveryCopter", Name = "Delivery Copter", PriceRobux = 25, id = 0 },
	TungRepellent = { Key = "TungRepellent", Name = "TUNG Repellent", PriceRobux = 39, id = 0 },
	DizzyShield = { Key = "DizzyShield", Name = "Dizzy Shield", PriceRobux = 29, id = 0 },
} :: { [string]: Product }

-- PLACEHOLDER Tips granted per pack.
Products.TipsPackAmounts = {
	TipsPackSmall = 5_000,
	TipsPackMedium = 25_000,
	TipsPackLarge = 75_000,
}

-- Gift versions: one developer product per giftable item, keyed by the item's Key.
-- Same price as the item. Rebirths and Double This Delivery (in-run, self-only) are not
-- giftable. Ids are placeholders.
Products.Gifts = {
	DeliveryClub = { id = 0 },
	DoubleTips = { id = 0 },
	VIP = { id = 0 },
	ExtraIncubators = { id = 0 },
	ExtraCrib = { id = 0 },
	ExtraJobSlots = { id = 0 },
	DoubleWarm = { id = 0 },
	AutoPlace = { id = 0 },
	WackyPanel = { id = 0 },
	SpeedUp = { id = 0 },
	FinishAllIncubators = { id = 0 },
	LuckyHatch = { id = 0 },
	TipsPackSmall = { id = 0 },
	TipsPackMedium = { id = 0 },
	TipsPackLarge = { id = 0 },
	MythicCocoon = { id = 0 },
	CosmicCocoon = { id = 0 },
	MysteryParcelSmall = { id = 0 },
	MysteryParcelMedium = { id = 0 },
	MysteryParcelLarge = { id = 0 },
	StampSkin1 = { id = 0 },
	StampSkin2 = { id = 0 },
	StampSkin3 = { id = 0 },
	BurpEffect1 = { id = 0 },
	BurpEffect2 = { id = 0 },
	BurpEffect3 = { id = 0 },
	FoundingCourierPack = { id = 0 },
	GoldenBottle = { id = 0 },
	LuckyBubble = { id = 0 },
	CocoonMagnet = { id = 0 },
	DeliveryCopter = { id = 0 },
	TungRepellent = { id = 0 },
	DizzyShield = { id = 0 },
} :: { [string]: { id: number } }

return Products
