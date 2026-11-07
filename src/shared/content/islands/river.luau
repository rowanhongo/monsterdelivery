--!strict
-- content/islands/river
--
-- River's houses. Unlock cost and order are in config/Islands; species in
-- content/species/river. Each house has Walking A, Walking B and Secret routes (Secret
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
	Id = "river",
	LaneKinds = { "Safe", "River", "SpringPad", "Hurdle" },
	Houses = {
		{ House = 1, SpeciesId = "river_01", Name = "River House 01" },
		{ House = 2, SpeciesId = "river_02", Name = "River House 02" },
		{ House = 3, SpeciesId = "river_03", Name = "River House 03" },
		{ House = 4, SpeciesId = "river_04", Name = "River House 04" },
		{ House = 5, SpeciesId = "river_05", Name = "River House 05" },
		{ House = 6, SpeciesId = "river_06", Name = "River House 06" },
		{ House = 7, SpeciesId = "river_07", Name = "River House 07" },
		{ House = 8, SpeciesId = "river_08", Name = "River House 08" },
		{ House = 9, SpeciesId = "river_09", Name = "River House 09" },
		{ House = 10, SpeciesId = "river_10", Name = "River House 10" },
		{ House = 11, SpeciesId = "river_11", Name = "River House 11" },
		{ House = 12, SpeciesId = "river_12", Name = "River House 12" },
		{ House = 13, SpeciesId = "river_13", Name = "River House 13" },
		{ House = 14, SpeciesId = "river_14", Name = "River House 14" },
		{ House = 15, SpeciesId = "river_15", Name = "River House 15" },
	} :: { House },
}

return island
