--!strict
-- content/species/town
--
-- The 39 species of Sweet Town. Theme: candy and dessert plushies (D10). Names are final.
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
		Id = "town_minto",
		Name = "Minto",
		Island = "town",
		Rarity = "Common",
		Tips = 120,
		Tutorial = true,
	},
	{ Id = "town_puddin", Name = "Puddin", Island = "town", Rarity = "Common", Tips = 120 },
	{ Id = "town_sprinkle", Name = "Sprinkle", Island = "town", Rarity = "Common", Tips = 120 },
	{ Id = "town_gumdrop", Name = "Gumdrop", Island = "town", Rarity = "Common", Tips = 140 },
	{ Id = "town_biscoo", Name = "Biscoo", Island = "town", Rarity = "Common", Tips = 160 },
	{ Id = "town_crumbs", Name = "Crumbs", Island = "town", Rarity = "Common", Tips = 160 },
	{ Id = "town_fudgy", Name = "Fudgy", Island = "town", Rarity = "Common", Tips = 180 },
	{ Id = "town_toffee", Name = "Toffee", Island = "town", Rarity = "Common", Tips = 200 },
	{ Id = "town_pretzy", Name = "Pretzy", Island = "town", Rarity = "Common", Tips = 220 },
	{ Id = "town_nougat", Name = "Nougat", Island = "town", Rarity = "Common", Tips = 220 },
	{ Id = "town_jammy", Name = "Jammy", Island = "town", Rarity = "Common", Tips = 240 },
	{ Id = "town_sherbo", Name = "Sherbo", Island = "town", Rarity = "Common", Tips = 260 },
	-- Rare
	{ Id = "town_waffly", Name = "Waffly", Island = "town", Rarity = "Rare", Tips = 380 },
	{ Id = "town_jellybop", Name = "Jellybop", Island = "town", Rarity = "Rare", Tips = 440 },
	{ Id = "town_mochi", Name = "Mochi", Island = "town", Rarity = "Rare", Tips = 500 },
	{ Id = "town_churro", Name = "Churro", Island = "town", Rarity = "Rare", Tips = 540 },
	{ Id = "town_dunkle", Name = "Dunkle", Island = "town", Rarity = "Rare", Tips = 600 },
	{ Id = "town_custy", Name = "Custy", Island = "town", Rarity = "Rare", Tips = 660 },
	{ Id = "town_popkin", Name = "Popkin", Island = "town", Rarity = "Rare", Tips = 700 },
	{ Id = "town_cocoa", Name = "Cocoa", Island = "town", Rarity = "Rare", Tips = 760 },
	{ Id = "town_crepey", Name = "Crepey", Island = "town", Rarity = "Rare", Tips = 820 },
	-- Epic
	{ Id = "town_cupcub", Name = "Cupcub", Island = "town", Rarity = "Epic", Tips = 1_600 },
	{ Id = "town_marsh", Name = "Marsh", Island = "town", Rarity = "Epic", Tips = 1_800 },
	{ Id = "town_taffy", Name = "Taffy", Island = "town", Rarity = "Epic", Tips = 2_000 },
	{ Id = "town_tartle", Name = "Tartle", Island = "town", Rarity = "Epic", Tips = 2_200 },
	{ Id = "town_pavvy", Name = "Pavvy", Island = "town", Rarity = "Epic", Tips = 2_400 },
	{ Id = "town_eclairo", Name = "Eclairo", Island = "town", Rarity = "Epic", Tips = 2_600 },
	{ Id = "town_triffy", Name = "Triffy", Island = "town", Rarity = "Epic", Tips = 2_800 },
	{ Id = "town_parfy", Name = "Parfy", Island = "town", Rarity = "Epic", Tips = 3_000 },
	{ Id = "town_fizzle", Name = "Fizzle", Island = "town", Rarity = "Epic", Tips = 3_200 },
	-- Legendary
	{ Id = "town_sundae", Name = "Sundae", Island = "town", Rarity = "Legendary", Tips = 7_500 },
	{ Id = "town_macaroo", Name = "Macaroo", Island = "town", Rarity = "Legendary", Tips = 8_800 },
	{ Id = "town_tiramoo", Name = "Tiramoo", Island = "town", Rarity = "Legendary", Tips = 10_300 },
	{
		Id = "town_gelatoad",
		Name = "Gelatoad",
		Island = "town",
		Rarity = "Legendary",
		Tips = 11_700,
	},
	{
		Id = "town_sorbeast",
		Name = "Sorbeast",
		Island = "town",
		Rarity = "Legendary",
		Tips = 13_200,
	},
	{ Id = "town_pralinx", Name = "Pralinx", Island = "town", Rarity = "Legendary", Tips = 14_500 },
	-- Mythic
	{ Id = "town_bonbon", Name = "Bonbon", Island = "town", Rarity = "Mythic", Tips = 60_000 },
	-- Cosmic
	{
		Id = "town_stardrop",
		Name = "Stardrop",
		Island = "town",
		Rarity = "Cosmic",
		Tips = 300_000,
	},
	-- Secret
	{
		Id = "town_lollipoof",
		Name = "Lollipoof",
		Island = "town",
		Rarity = "Secret",
		Tips = 1_000_000,
	},
}

return species
