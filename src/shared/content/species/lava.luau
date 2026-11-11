--!strict
-- content/species/lava
--
-- The 39 species of Island 3. Theme tentatively Egypt; names are placeholders until the theme is decided.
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
		Id = "lava_island3common01",
		Name = "Island 3 Common 01",
		Island = "lava",
		Rarity = "Common",
		Tips = 120,
	},
	{
		Id = "lava_island3common02",
		Name = "Island 3 Common 02",
		Island = "lava",
		Rarity = "Common",
		Tips = 140,
	},
	{
		Id = "lava_island3common03",
		Name = "Island 3 Common 03",
		Island = "lava",
		Rarity = "Common",
		Tips = 160,
	},
	{
		Id = "lava_island3common04",
		Name = "Island 3 Common 04",
		Island = "lava",
		Rarity = "Common",
		Tips = 160,
	},
	{
		Id = "lava_island3common05",
		Name = "Island 3 Common 05",
		Island = "lava",
		Rarity = "Common",
		Tips = 180,
	},
	{
		Id = "lava_island3common06",
		Name = "Island 3 Common 06",
		Island = "lava",
		Rarity = "Common",
		Tips = 200,
	},
	{
		Id = "lava_island3common07",
		Name = "Island 3 Common 07",
		Island = "lava",
		Rarity = "Common",
		Tips = 220,
	},
	{
		Id = "lava_island3common08",
		Name = "Island 3 Common 08",
		Island = "lava",
		Rarity = "Common",
		Tips = 220,
	},
	{
		Id = "lava_island3common09",
		Name = "Island 3 Common 09",
		Island = "lava",
		Rarity = "Common",
		Tips = 240,
	},
	{
		Id = "lava_island3common10",
		Name = "Island 3 Common 10",
		Island = "lava",
		Rarity = "Common",
		Tips = 260,
	},
	{
		Id = "lava_island3common11",
		Name = "Island 3 Common 11",
		Island = "lava",
		Rarity = "Common",
		Tips = 260,
	},
	{
		Id = "lava_island3common12",
		Name = "Island 3 Common 12",
		Island = "lava",
		Rarity = "Common",
		Tips = 280,
	},
	-- Rare
	{
		Id = "lava_island3rare01",
		Name = "Island 3 Rare 01",
		Island = "lava",
		Rarity = "Rare",
		Tips = 500,
	},
	{
		Id = "lava_island3rare02",
		Name = "Island 3 Rare 02",
		Island = "lava",
		Rarity = "Rare",
		Tips = 540,
	},
	{
		Id = "lava_island3rare03",
		Name = "Island 3 Rare 03",
		Island = "lava",
		Rarity = "Rare",
		Tips = 600,
	},
	{
		Id = "lava_island3rare04",
		Name = "Island 3 Rare 04",
		Island = "lava",
		Rarity = "Rare",
		Tips = 660,
	},
	{
		Id = "lava_island3rare05",
		Name = "Island 3 Rare 05",
		Island = "lava",
		Rarity = "Rare",
		Tips = 700,
	},
	{
		Id = "lava_island3rare06",
		Name = "Island 3 Rare 06",
		Island = "lava",
		Rarity = "Rare",
		Tips = 760,
	},
	{
		Id = "lava_island3rare07",
		Name = "Island 3 Rare 07",
		Island = "lava",
		Rarity = "Rare",
		Tips = 820,
	},
	{
		Id = "lava_island3rare08",
		Name = "Island 3 Rare 08",
		Island = "lava",
		Rarity = "Rare",
		Tips = 860,
	},
	{
		Id = "lava_island3rare09",
		Name = "Island 3 Rare 09",
		Island = "lava",
		Rarity = "Rare",
		Tips = 920,
	},
	-- Epic
	{
		Id = "lava_island3epic01",
		Name = "Island 3 Epic 01",
		Island = "lava",
		Rarity = "Epic",
		Tips = 2_000,
	},
	{
		Id = "lava_island3epic02",
		Name = "Island 3 Epic 02",
		Island = "lava",
		Rarity = "Epic",
		Tips = 2_200,
	},
	{
		Id = "lava_island3epic03",
		Name = "Island 3 Epic 03",
		Island = "lava",
		Rarity = "Epic",
		Tips = 2_400,
	},
	{
		Id = "lava_island3epic04",
		Name = "Island 3 Epic 04",
		Island = "lava",
		Rarity = "Epic",
		Tips = 2_600,
	},
	{
		Id = "lava_island3epic05",
		Name = "Island 3 Epic 05",
		Island = "lava",
		Rarity = "Epic",
		Tips = 2_800,
	},
	{
		Id = "lava_island3epic06",
		Name = "Island 3 Epic 06",
		Island = "lava",
		Rarity = "Epic",
		Tips = 3_000,
	},
	{
		Id = "lava_island3epic07",
		Name = "Island 3 Epic 07",
		Island = "lava",
		Rarity = "Epic",
		Tips = 3_200,
	},
	{
		Id = "lava_island3epic08",
		Name = "Island 3 Epic 08",
		Island = "lava",
		Rarity = "Epic",
		Tips = 3_400,
	},
	{
		Id = "lava_island3epic09",
		Name = "Island 3 Epic 09",
		Island = "lava",
		Rarity = "Epic",
		Tips = 3_600,
	},
	-- Legendary
	{
		Id = "lava_island3legendary01",
		Name = "Island 3 Legendary 01",
		Island = "lava",
		Rarity = "Legendary",
		Tips = 10_300,
	},
	{
		Id = "lava_island3legendary02",
		Name = "Island 3 Legendary 02",
		Island = "lava",
		Rarity = "Legendary",
		Tips = 11_700,
	},
	{
		Id = "lava_island3legendary03",
		Name = "Island 3 Legendary 03",
		Island = "lava",
		Rarity = "Legendary",
		Tips = 13_200,
	},
	{
		Id = "lava_island3legendary04",
		Name = "Island 3 Legendary 04",
		Island = "lava",
		Rarity = "Legendary",
		Tips = 14_500,
	},
	{
		Id = "lava_island3legendary05",
		Name = "Island 3 Legendary 05",
		Island = "lava",
		Rarity = "Legendary",
		Tips = 16_000,
	},
	{
		Id = "lava_island3legendary06",
		Name = "Island 3 Legendary 06",
		Island = "lava",
		Rarity = "Legendary",
		Tips = 17_400,
	},
	-- Mythic
	{
		Id = "lava_island3mythic01",
		Name = "Island 3 Mythic 01",
		Island = "lava",
		Rarity = "Mythic",
		Tips = 60_000,
	},
	-- Cosmic
	{
		Id = "lava_island3cosmic01",
		Name = "Island 3 Cosmic 01",
		Island = "lava",
		Rarity = "Cosmic",
		Tips = 300_000,
	},
	-- Secret
	{
		Id = "lava_island3secret01",
		Name = "Island 3 Secret 01",
		Island = "lava",
		Rarity = "Secret",
		Tips = 1_000_000,
	},
}

return species
