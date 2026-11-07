--!strict
-- content/species/river
--
-- The 39 species of Island 2. Theme tentatively Jungle; names are placeholders until the theme is decided.
--
-- RARITY IS NOT TIED TO A HOUSE (D10): any baby can be delivered to any of the island's 15
-- houses, so a player never knows which rarity a house run will carry. Counts per island:
-- 12 Common, 9 Rare, 9 Epic, 6 Legendary, 1 Mythic, 1 Cosmic, 1 Secret.
-- Mythic, Cosmic and Secret babies drop an aura (config/Rarities.HasAura).
-- Tips is the fixed base pay per delivery, inside the rarity's range in config/Rarities.

export type Species = {
	Id: string,
	Name: string,
	Island: string,
	Rarity: string,
	Tips: number,
	Tutorial: boolean?, -- the guaranteed first hatch
}

local species: { Species } = {
	-- Common
	{
		Id = "river_island2common01",
		Name = "Island 2 Common 01",
		Island = "river",
		Rarity = "Common",
		Tips = 70,
	},
	{
		Id = "river_island2common02",
		Name = "Island 2 Common 02",
		Island = "river",
		Rarity = "Common",
		Tips = 70,
	},
	{
		Id = "river_island2common03",
		Name = "Island 2 Common 03",
		Island = "river",
		Rarity = "Common",
		Tips = 80,
	},
	{
		Id = "river_island2common04",
		Name = "Island 2 Common 04",
		Island = "river",
		Rarity = "Common",
		Tips = 90,
	},
	{
		Id = "river_island2common05",
		Name = "Island 2 Common 05",
		Island = "river",
		Rarity = "Common",
		Tips = 90,
	},
	{
		Id = "river_island2common06",
		Name = "Island 2 Common 06",
		Island = "river",
		Rarity = "Common",
		Tips = 100,
	},
	{
		Id = "river_island2common07",
		Name = "Island 2 Common 07",
		Island = "river",
		Rarity = "Common",
		Tips = 110,
	},
	{
		Id = "river_island2common08",
		Name = "Island 2 Common 08",
		Island = "river",
		Rarity = "Common",
		Tips = 120,
	},
	{
		Id = "river_island2common09",
		Name = "Island 2 Common 09",
		Island = "river",
		Rarity = "Common",
		Tips = 120,
	},
	{
		Id = "river_island2common10",
		Name = "Island 2 Common 10",
		Island = "river",
		Rarity = "Common",
		Tips = 130,
	},
	{
		Id = "river_island2common11",
		Name = "Island 2 Common 11",
		Island = "river",
		Rarity = "Common",
		Tips = 140,
	},
	{
		Id = "river_island2common12",
		Name = "Island 2 Common 12",
		Island = "river",
		Rarity = "Common",
		Tips = 140,
	},
	-- Rare
	{
		Id = "river_island2rare01",
		Name = "Island 2 Rare 01",
		Island = "river",
		Rarity = "Rare",
		Tips = 570,
	},
	{
		Id = "river_island2rare02",
		Name = "Island 2 Rare 02",
		Island = "river",
		Rarity = "Rare",
		Tips = 640,
	},
	{
		Id = "river_island2rare03",
		Name = "Island 2 Rare 03",
		Island = "river",
		Rarity = "Rare",
		Tips = 710,
	},
	{
		Id = "river_island2rare04",
		Name = "Island 2 Rare 04",
		Island = "river",
		Rarity = "Rare",
		Tips = 780,
	},
	{
		Id = "river_island2rare05",
		Name = "Island 2 Rare 05",
		Island = "river",
		Rarity = "Rare",
		Tips = 850,
	},
	{
		Id = "river_island2rare06",
		Name = "Island 2 Rare 06",
		Island = "river",
		Rarity = "Rare",
		Tips = 920,
	},
	{
		Id = "river_island2rare07",
		Name = "Island 2 Rare 07",
		Island = "river",
		Rarity = "Rare",
		Tips = 990,
	},
	{
		Id = "river_island2rare08",
		Name = "Island 2 Rare 08",
		Island = "river",
		Rarity = "Rare",
		Tips = 1060,
	},
	{
		Id = "river_island2rare09",
		Name = "Island 2 Rare 09",
		Island = "river",
		Rarity = "Rare",
		Tips = 1130,
	},
	-- Epic
	{
		Id = "river_island2epic01",
		Name = "Island 2 Epic 01",
		Island = "river",
		Rarity = "Epic",
		Tips = 4500,
	},
	{
		Id = "river_island2epic02",
		Name = "Island 2 Epic 02",
		Island = "river",
		Rarity = "Epic",
		Tips = 5000,
	},
	{
		Id = "river_island2epic03",
		Name = "Island 2 Epic 03",
		Island = "river",
		Rarity = "Epic",
		Tips = 5500,
	},
	{
		Id = "river_island2epic04",
		Name = "Island 2 Epic 04",
		Island = "river",
		Rarity = "Epic",
		Tips = 6000,
	},
	{
		Id = "river_island2epic05",
		Name = "Island 2 Epic 05",
		Island = "river",
		Rarity = "Epic",
		Tips = 6500,
	},
	{
		Id = "river_island2epic06",
		Name = "Island 2 Epic 06",
		Island = "river",
		Rarity = "Epic",
		Tips = 7000,
	},
	{
		Id = "river_island2epic07",
		Name = "Island 2 Epic 07",
		Island = "river",
		Rarity = "Epic",
		Tips = 7500,
	},
	{
		Id = "river_island2epic08",
		Name = "Island 2 Epic 08",
		Island = "river",
		Rarity = "Epic",
		Tips = 8000,
	},
	{
		Id = "river_island2epic09",
		Name = "Island 2 Epic 09",
		Island = "river",
		Rarity = "Epic",
		Tips = 8500,
	},
	-- Legendary
	{
		Id = "river_island2legendary01",
		Name = "Island 2 Legendary 01",
		Island = "river",
		Rarity = "Legendary",
		Tips = 35_500,
	},
	{
		Id = "river_island2legendary02",
		Name = "Island 2 Legendary 02",
		Island = "river",
		Rarity = "Legendary",
		Tips = 41_500,
	},
	{
		Id = "river_island2legendary03",
		Name = "Island 2 Legendary 03",
		Island = "river",
		Rarity = "Legendary",
		Tips = 47_000,
	},
	{
		Id = "river_island2legendary04",
		Name = "Island 2 Legendary 04",
		Island = "river",
		Rarity = "Legendary",
		Tips = 53_000,
	},
	{
		Id = "river_island2legendary05",
		Name = "Island 2 Legendary 05",
		Island = "river",
		Rarity = "Legendary",
		Tips = 58_500,
	},
	{
		Id = "river_island2legendary06",
		Name = "Island 2 Legendary 06",
		Island = "river",
		Rarity = "Legendary",
		Tips = 64_500,
	},
	-- Mythic
	{
		Id = "river_island2mythic01",
		Name = "Island 2 Mythic 01",
		Island = "river",
		Rarity = "Mythic",
		Tips = 300_000,
	},
	-- Cosmic
	{
		Id = "river_island2cosmic01",
		Name = "Island 2 Cosmic 01",
		Island = "river",
		Rarity = "Cosmic",
		Tips = 1_500_000,
	},
	-- Secret
	{
		Id = "river_island2secret01",
		Name = "Island 2 Secret 01",
		Island = "river",
		Rarity = "Secret",
		Tips = 5_000_000,
	},
}

return species
