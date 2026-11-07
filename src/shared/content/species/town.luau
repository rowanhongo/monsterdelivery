--!strict
-- content/species/town
--
-- The 15 species of Town, one per house (each house is one species family: the
-- baby you deliver and its giant parent who lives there). NAMES ARE PLACEHOLDERS.
--
-- Rarity by house: 1-4 Common, 5-7 Rare, 8-10 Epic, 11-12 Legendary, 13 Mythic,
-- 14 Cosmic, 15 Secret. Tips is the fixed base pay per delivery, inside the rarity's
-- range in config/Rarities (before grade, variant, rebirth, passes and boosts).

export type Species = {
	Id: string,
	Name: string,
	Island: string,
	House: number,
	Rarity: string,
	Tips: number,
}

local species: { Species } = {
	{
		Id = "town_01",
		Name = "Town Species 01",
		Island = "town",
		House = 1,
		Rarity = "Common",
		Tips = 70,
	},
	{
		Id = "town_02",
		Name = "Town Species 02",
		Island = "town",
		House = 2,
		Rarity = "Common",
		Tips = 90,
	},
	{
		Id = "town_03",
		Name = "Town Species 03",
		Island = "town",
		House = 3,
		Rarity = "Common",
		Tips = 110,
	},
	{
		Id = "town_04",
		Name = "Town Species 04",
		Island = "town",
		House = 4,
		Rarity = "Common",
		Tips = 130,
	},
	{
		Id = "town_05",
		Name = "Town Species 05",
		Island = "town",
		House = 5,
		Rarity = "Rare",
		Tips = 600,
	},
	{
		Id = "town_06",
		Name = "Town Species 06",
		Island = "town",
		House = 6,
		Rarity = "Rare",
		Tips = 800,
	},
	{
		Id = "town_07",
		Name = "Town Species 07",
		Island = "town",
		House = 7,
		Rarity = "Rare",
		Tips = 1000,
	},
	{
		Id = "town_08",
		Name = "Town Species 08",
		Island = "town",
		House = 8,
		Rarity = "Epic",
		Tips = 5000,
	},
	{
		Id = "town_09",
		Name = "Town Species 09",
		Island = "town",
		House = 9,
		Rarity = "Epic",
		Tips = 6000,
	},
	{
		Id = "town_10",
		Name = "Town Species 10",
		Island = "town",
		House = 10,
		Rarity = "Epic",
		Tips = 7000,
	},
	{
		Id = "town_11",
		Name = "Town Species 11",
		Island = "town",
		House = 11,
		Rarity = "Legendary",
		Tips = 40_000,
	},
	{
		Id = "town_12",
		Name = "Town Species 12",
		Island = "town",
		House = 12,
		Rarity = "Legendary",
		Tips = 50_000,
	},
	{
		Id = "town_13",
		Name = "Town Species 13",
		Island = "town",
		House = 13,
		Rarity = "Mythic",
		Tips = 250_000,
	},
	{
		Id = "town_14",
		Name = "Town Species 14",
		Island = "town",
		House = 14,
		Rarity = "Cosmic",
		Tips = 1_200_000,
	},
	{
		Id = "town_15",
		Name = "Town Species 15",
		Island = "town",
		House = 15,
		Rarity = "Secret",
		Tips = 5_000_000,
	},
}

return species
