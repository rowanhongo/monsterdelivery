--!strict
-- config/Rarities
--
-- The seven cocoon rarities, in order. Every cocoon, species and reward keys off these ids.
--
-- Units: prices in Tips or Robux; WarmSeconds in seconds of real time in an incubator;
-- TipsMin/TipsMax is the range a species of this rarity pays per delivery (before grade,
-- variant and boosts). How each rarity appears in the Cocoon Shop is in config/Cocoons.

export type RarityId = "Common" | "Rare" | "Epic" | "Legendary" | "Mythic" | "Cosmic" | "Secret"

export type Rarity = {
	Id: RarityId,
	Order: number, -- 1 = most common
	PriceTips: number?, -- nil = not sold for Tips
	PriceRobux: number?, -- nil = not sold for Robux (the product itself is in config/Products)
	WarmSeconds: number,
	TipsMin: number,
	TipsMax: number?, -- nil = open-ended (Secret is "5M+")
	Color: Color3, -- placeholder UI colour
	HasAura: boolean, -- babies of this rarity drop an aura (D10; auras ported from Anime Nexus later)
}

local Rarities = {}

Rarities.Order = {
	"Common",
	"Rare",
	"Epic",
	"Legendary",
	"Mythic",
	"Cosmic",
	"Secret",
} :: { RarityId }

Rarities.ById = {
	Common = {
		Id = "Common",
		HasAura = false,
		Order = 1,
		PriceTips = 50,
		PriceRobux = nil,
		WarmSeconds = 60,
		TipsMin = 60,
		TipsMax = 150,
		Color = Color3.fromRGB(200, 200, 200),
	},
	Rare = {
		Id = "Rare",
		HasAura = false,
		Order = 2,
		PriceTips = 400,
		PriceRobux = nil,
		WarmSeconds = 3 * 60,
		TipsMin = 500,
		TipsMax = 1_200,
		Color = Color3.fromRGB(90, 160, 255),
	},
	Epic = {
		Id = "Epic",
		HasAura = false,
		Order = 3,
		PriceTips = 3_000,
		PriceRobux = nil,
		WarmSeconds = 20 * 60,
		TipsMin = 4_000,
		TipsMax = 9_000,
		Color = Color3.fromRGB(170, 90, 255),
	},
	Legendary = {
		Id = "Legendary",
		HasAura = false,
		Order = 4,
		PriceTips = 25_000,
		PriceRobux = nil,
		WarmSeconds = 45 * 60,
		TipsMin = 30_000,
		TipsMax = 70_000,
		Color = Color3.fromRGB(255, 180, 40),
	},
	Mythic = {
		Id = "Mythic",
		HasAura = true,
		Order = 5,
		PriceTips = 150_000,
		PriceRobux = 999,
		WarmSeconds = 2 * 3600,
		TipsMin = 200_000,
		TipsMax = 450_000,
		Color = Color3.fromRGB(255, 80, 120),
	},
	Cosmic = {
		Id = "Cosmic",
		HasAura = true,
		Order = 6,
		PriceTips = 1_000_000,
		PriceRobux = 1_499,
		WarmSeconds = 4 * 3600,
		TipsMin = 1_000_000,
		TipsMax = 2_500_000,
		Color = Color3.fromRGB(60, 230, 230),
	},
	-- Never sold: Secret cocoons come only from lost cocoons on Secret runs.
	Secret = {
		Id = "Secret",
		HasAura = true,
		Order = 7,
		PriceTips = nil,
		PriceRobux = nil,
		WarmSeconds = 8 * 3600,
		TipsMin = 5_000_000,
		TipsMax = nil,
		Color = Color3.fromRGB(30, 30, 30),
	},
} :: { [RarityId]: Rarity }

return Rarities
