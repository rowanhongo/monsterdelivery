--!strict
-- content/islands/town
--
-- Town's houses. Unlock cost and order are in config/Islands; species in
-- content/species/town. Each house has Walking A, Walking B and Secret routes (Secret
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
	Id = "town",
	LaneKinds = { "Safe", "Road", "SpringPad", "Hurdle" },
	Houses = {
		{ House = 1, SpeciesId = "town_01", Name = "Town House 01" },
		{ House = 2, SpeciesId = "town_02", Name = "Town House 02" },
		{ House = 3, SpeciesId = "town_03", Name = "Town House 03" },
		{ House = 4, SpeciesId = "town_04", Name = "Town House 04" },
		{ House = 5, SpeciesId = "town_05", Name = "Town House 05" },
		{ House = 6, SpeciesId = "town_06", Name = "Town House 06" },
		{ House = 7, SpeciesId = "town_07", Name = "Town House 07" },
		{ House = 8, SpeciesId = "town_08", Name = "Town House 08" },
		{ House = 9, SpeciesId = "town_09", Name = "Town House 09" },
		{ House = 10, SpeciesId = "town_10", Name = "Town House 10" },
		{ House = 11, SpeciesId = "town_11", Name = "Town House 11" },
		{ House = 12, SpeciesId = "town_12", Name = "Town House 12" },
		{ House = 13, SpeciesId = "town_13", Name = "Town House 13" },
		{ House = 14, SpeciesId = "town_14", Name = "Town House 14" },
		{ House = 15, SpeciesId = "town_15", Name = "Town House 15" },
	} :: { House },
}

return island
