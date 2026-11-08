--!strict
-- config/Cocoons
--
-- Every cocoon item, and how the Cocoon Shop stocks them.
--
-- A cocoon is ISLAND x RARITY: it hatches a random species of that rarity from that
-- island (shared/content/species). So "town_rare" hatches one of Sweet Town's 9 Rares. Prices and warm times come from config/Rarities.
--
-- THE SHOP: restocks every 5 minutes on the UTC clock (util/Clock.restockIndex), the same
-- in every server. Each restock rolls 6 cocoons: each slot rolls a rarity from SlotWeights
-- and an island from all launch islands (the stock is global, so it cannot depend on one
-- player's unlocks). A player may only BUY cocoons for islands they have unlocked: the server
-- refuses the rest and the UI greys them out (D7). On top, a restock has a 1-in-100 chance to include a
-- Mythic and 1-in-500 a Cosmic. Secret cocoons are never stocked.

local Rarities = require(script.Parent.Rarities)

export type Cocoon = {
	Id: string,
	Island: string, -- config/Islands id
	Rarity: Rarities.RarityId,
	InShop: boolean, -- can the Cocoon Shop ever stock it
}

local Cocoons = {}

Cocoons.Shop = {
	-- The restock period itself is config/Tuning.CocoonShop.RestockSeconds (util/Clock reads it).
	CocoonsPerRestock = 6,
	-- Per-slot rarity weights for the 6 slots, in percent.
	SlotWeights = {
		{ Value = "Common", Weight = 60 },
		{ Value = "Rare", Weight = 28 },
		{ Value = "Epic", Weight = 10 },
		{ Value = "Legendary", Weight = 2 },
	},
	-- Per-RESTOCK chances that a Mythic / Cosmic cocoon is added to the stock.
	MythicChancePerRestock = 1 / 100,
	CosmicChancePerRestock = 1 / 500,
}

-- Rolled when the cocoon HATCHES, not when bought.
Cocoons.Variants = {
	ShinyChance = 0.05, -- 5%
	ShinyTipsMultiplier = 2,
	GoldenChance = 0.01, -- 1%
	GoldenTipsMultiplier = 5,
}

-- Speed-ups finish any one cocoon instantly.
Cocoons.SpeedUps = {
	FreePerUtcDay = 2,
	-- Extra speed-ups are the "SpeedUp" developer product (config/Products), 39 Robux.
}

Cocoons.ById = {
	town_common = { Id = "town_common", Island = "town", Rarity = "Common", InShop = true },
	town_rare = { Id = "town_rare", Island = "town", Rarity = "Rare", InShop = true },
	town_epic = { Id = "town_epic", Island = "town", Rarity = "Epic", InShop = true },
	town_legendary = { Id = "town_legendary", Island = "town", Rarity = "Legendary", InShop = true },
	town_mythic = { Id = "town_mythic", Island = "town", Rarity = "Mythic", InShop = true },
	town_cosmic = { Id = "town_cosmic", Island = "town", Rarity = "Cosmic", InShop = true },
	town_secret = { Id = "town_secret", Island = "town", Rarity = "Secret", InShop = false },

	river_common = { Id = "river_common", Island = "river", Rarity = "Common", InShop = true },
	river_rare = { Id = "river_rare", Island = "river", Rarity = "Rare", InShop = true },
	river_epic = { Id = "river_epic", Island = "river", Rarity = "Epic", InShop = true },
	river_legendary = {
		Id = "river_legendary",
		Island = "river",
		Rarity = "Legendary",
		InShop = true,
	},
	river_mythic = { Id = "river_mythic", Island = "river", Rarity = "Mythic", InShop = true },
	river_cosmic = { Id = "river_cosmic", Island = "river", Rarity = "Cosmic", InShop = true },
	river_secret = { Id = "river_secret", Island = "river", Rarity = "Secret", InShop = false },

	lava_common = { Id = "lava_common", Island = "lava", Rarity = "Common", InShop = true },
	lava_rare = { Id = "lava_rare", Island = "lava", Rarity = "Rare", InShop = true },
	lava_epic = { Id = "lava_epic", Island = "lava", Rarity = "Epic", InShop = true },
	lava_legendary = { Id = "lava_legendary", Island = "lava", Rarity = "Legendary", InShop = true },
	lava_mythic = { Id = "lava_mythic", Island = "lava", Rarity = "Mythic", InShop = true },
	lava_cosmic = { Id = "lava_cosmic", Island = "lava", Rarity = "Cosmic", InShop = true },
	lava_secret = { Id = "lava_secret", Island = "lava", Rarity = "Secret", InShop = false },
} :: { [string]: Cocoon }

-- The Team Cocoon (Team Missions): warms in 30 s and hatches Twins of a Common-Epic species.
Cocoons.TeamCocoon = {
	WarmSeconds = 30,
	Rarities = { "Common", "Rare", "Epic" } :: { Rarities.RarityId },
}

return Cocoons
