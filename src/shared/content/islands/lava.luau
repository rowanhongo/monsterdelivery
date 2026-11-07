--!strict
-- content/islands/lava
--
-- Lava's houses. Unlock cost and order are in config/Islands; species in
-- content/species/lava. Each house has Walking A, Walking B and Secret routes (Secret
-- unlocks after both Walking routes are finished at any grade); the island also has one
-- Big Delivery. Route layouts are generated from seeds (config/Generator), not stored.
--
-- Placement in the world is by CollectionService tag (HouseDoor) with a `House` attribute
-- matching the index here. Lane kinds lists which lanes the generator may use here.

export type House = {
	House: number,
	SpeciesId: string,
	Name: string, -- placeholder
}

local island = {
	Id = "lava",
	LaneKinds = { "Safe", "Lava", "SpringPad", "Hurdle" },
	Houses = {
		{ House = 1, SpeciesId = "lava_01", Name = "Lava House 01" },
		{ House = 2, SpeciesId = "lava_02", Name = "Lava House 02" },
		{ House = 3, SpeciesId = "lava_03", Name = "Lava House 03" },
		{ House = 4, SpeciesId = "lava_04", Name = "Lava House 04" },
		{ House = 5, SpeciesId = "lava_05", Name = "Lava House 05" },
		{ House = 6, SpeciesId = "lava_06", Name = "Lava House 06" },
		{ House = 7, SpeciesId = "lava_07", Name = "Lava House 07" },
		{ House = 8, SpeciesId = "lava_08", Name = "Lava House 08" },
		{ House = 9, SpeciesId = "lava_09", Name = "Lava House 09" },
		{ House = 10, SpeciesId = "lava_10", Name = "Lava House 10" },
		{ House = 11, SpeciesId = "lava_11", Name = "Lava House 11" },
		{ House = 12, SpeciesId = "lava_12", Name = "Lava House 12" },
		{ House = 13, SpeciesId = "lava_13", Name = "Lava House 13" },
		{ House = 14, SpeciesId = "lava_14", Name = "Lava House 14" },
		{ House = 15, SpeciesId = "lava_15", Name = "Lava House 15" },
	} :: { House },
}

return island
