--!strict
-- content/species/river
--
-- The 15 species of River, one per house (each house is one species family: the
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
		Id = "river_01",
		Name = "River Species 01",
		Island = "river",
		House = 1,
		Rarity = "Common",
		Tips = 80,
	},
	{
		Id = "river_02",
		Name = "River Species 02",
		Island = "river",
		House = 2,
		Rarity = "Common",
		Tips = 100,
	},
	{
		Id = "river_03",
		Name = "River Species 03",
		Island = "river",
		House = 3,
		Rarity = "Common",
		Tips = 120,
	},
	{
		Id = "river_04",
		Name = "River Species 04",
		Island = "river",
		House = 4,
		Rarity = "Common",
		Tips = 140,
	},
	{
		Id = "river_05",
		Name = "River Species 05",
		Island = "river",
		House = 5,
		Rarity = "Rare",
		Tips = 700,
	},
	{
		Id = "river_06",
		Name = "River Species 06",
		Island = "river",
		House = 6,
		Rarity = "Rare",
		Tips = 900,
	},
	{
		Id = "river_07",
		Name = "River Species 07",
		Island = "river",
		House = 7,
		Rarity = "Rare",
		Tips = 1100,
	},
	{
		Id = "river_08",
		Name = "River Species 08",
		Island = "river",
		House = 8,
		Rarity = "Epic",
		Tips = 5500,
	},
	{
		Id = "river_09",
		Name = "River Species 09",
		Island = "river",
		House = 9,
		Rarity = "Epic",
		Tips = 6500,
	},
	{
		Id = "river_10",
		Name = "River Species 10",
		Island = "river",
		House = 10,
		Rarity = "Epic",
		Tips = 7500,
	},
	{
		Id = "river_11",
		Name = "River Species 11",
		Island = "river",
		House = 11,
		Rarity = "Legendary",
		Tips = 45_000,
	},
	{
		Id = "river_12",
		Name = "River Species 12",
		Island = "river",
		House = 12,
		Rarity = "Legendary",
		Tips = 55_000,
	},
	{
		Id = "river_13",
		Name = "River Species 13",
		Island = "river",
		House = 13,
		Rarity = "Mythic",
		Tips = 300_000,
	},
	{
		Id = "river_14",
		Name = "River Species 14",
		Island = "river",
		House = 14,
		Rarity = "Cosmic",
		Tips = 1_500_000,
	},
	{
		Id = "river_15",
		Name = "River Species 15",
		Island = "river",
		House = 15,
		Rarity = "Secret",
		Tips = 6_000_000,
	},
}

return species
