--!strict
-- config/Islands
--
-- The islands, in unlock order, and what unlocks each. The houses and species of each
-- island are content (shared/content/islands, shared/content/species).
--
-- Unlock rule: finish the PREVIOUS island's Big Delivery, then pay the Tips cost. Each
-- new island after Lava costs x5 the one before (River 500k, Lava 2.5M, next 12.5M, ...).
-- Big Delivery on an island unlocks after delivering to 10 DIFFERENT houses there.

export type Island = {
	Id: string,
	IslandId: number, -- the number used in route seeds (config/Generator)
	Name: string,
	Order: number,
	UnlockCostTips: number,
	RequiresBigDeliveryOf: string?, -- island id; nil = no requirement
	HazardLane: string, -- config/Lanes key for this island's signature hazard
}

local Islands = {}

Islands.HousesPerIsland = 15
-- Species per island (D10): 12 Common, 9 Rare, 9 Epic, 6 Legendary, 1 Mythic, 1 Cosmic, 1 Secret.
Islands.SpeciesPerIsland = 39
Islands.HousesForBigDelivery = 10
Islands.NextIslandCostMultiplier = 5

Islands.Order = { "town", "river", "lava" }

Islands.ById = {
	town = {
		Id = "town",
		IslandId = 1,
		Name = "Sweet Town", -- candy and dessert theme (D10)
		Order = 1,
		UnlockCostTips = 0,
		RequiresBigDeliveryOf = nil,
		HazardLane = "Road", -- cars
	},
	river = {
		Id = "river",
		IslandId = 2,
		Name = "River", -- theme tentatively Jungle; decided later
		Order = 2,
		UnlockCostTips = 500_000,
		RequiresBigDeliveryOf = "town",
		HazardLane = "River", -- logs
	},
	lava = {
		Id = "lava",
		IslandId = 3,
		Name = "Lava", -- theme tentatively Egypt; decided later
		Order = 3,
		UnlockCostTips = 2_500_000,
		RequiresBigDeliveryOf = "river",
		HazardLane = "Lava", -- rocks
	},
} :: { [string]: Island }

return Islands
