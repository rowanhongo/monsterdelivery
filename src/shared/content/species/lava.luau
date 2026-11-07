--!strict
-- content/species/lava
--
-- The 15 species of Lava, one per house (each house is one species family: the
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
		Id = "lava_01",
		Name = "Lava Species 01",
		Island = "lava",
		House = 1,
		Rarity = "Common",
		Tips = 90,
	},
	{
		Id = "lava_02",
		Name = "Lava Species 02",
		Island = "lava",
		House = 2,
		Rarity = "Common",
		Tips = 110,
	},
	{
		Id = "lava_03",
		Name = "Lava Species 03",
		Island = "lava",
		House = 3,
		Rarity = "Common",
		Tips = 130,
	},
	{
		Id = "lava_04",
		Name = "Lava Species 04",
		Island = "lava",
		House = 4,
		Rarity = "Common",
		Tips = 150,
	},
	{
		Id = "lava_05",
		Name = "Lava Species 05",
		Island = "lava",
		House = 5,
		Rarity = "Rare",
		Tips = 800,
	},
	{
		Id = "lava_06",
		Name = "Lava Species 06",
		Island = "lava",
		House = 6,
		Rarity = "Rare",
		Tips = 1000,
	},
	{
		Id = "lava_07",
		Name = "Lava Species 07",
		Island = "lava",
		House = 7,
		Rarity = "Rare",
		Tips = 1200,
	},
	{
		Id = "lava_08",
		Name = "Lava Species 08",
		Island = "lava",
		House = 8,
		Rarity = "Epic",
		Tips = 6000,
	},
	{
		Id = "lava_09",
		Name = "Lava Species 09",
		Island = "lava",
		House = 9,
		Rarity = "Epic",
		Tips = 7500,
	},
	{
		Id = "lava_10",
		Name = "Lava Species 10",
		Island = "lava",
		House = 10,
		Rarity = "Epic",
		Tips = 9000,
	},
	{
		Id = "lava_11",
		Name = "Lava Species 11",
		Island = "lava",
		House = 11,
		Rarity = "Legendary",
		Tips = 50_000,
	},
	{
		Id = "lava_12",
		Name = "Lava Species 12",
		Island = "lava",
		House = 12,
		Rarity = "Legendary",
		Tips = 70_000,
	},
	{
		Id = "lava_13",
		Name = "Lava Species 13",
		Island = "lava",
		House = 13,
		Rarity = "Mythic",
		Tips = 400_000,
	},
	{
		Id = "lava_14",
		Name = "Lava Species 14",
		Island = "lava",
		House = 14,
		Rarity = "Cosmic",
		Tips = 2_000_000,
	},
	{
		Id = "lava_15",
		Name = "Lava Species 15",
		Island = "lava",
		House = 15,
		Rarity = "Secret",
		Tips = 7_000_000,
	},
}

return species
