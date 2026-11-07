--!strict
-- content/islands/town
--
-- Sweet Town's 15 houses. Houses are DESTINATIONS, not species (D10): any baby from this
-- island can be delivered to any house, and the giant parent appears at that door. Each
-- house has Walking A, Walking B and Secret routes (Secret unlocks after both Walking
-- routes are finished at any grade); delivering to 10 different houses unlocks the Big
-- Delivery. Route layouts are generated from seeds (config/Generator), not stored.
--
-- Placement in the world is by CollectionService tag (HouseDoor) with a `House` attribute
-- matching the index here.

export type House = {
	House: number,
	Name: string, -- placeholder
}

local island = {
	Id = "town",
	LaneKinds = { "Safe", "Road", "SpringPad", "Hurdle" },
	Houses = {
		{ House = 1, Name = "Sweet Town House 01" },
		{ House = 2, Name = "Sweet Town House 02" },
		{ House = 3, Name = "Sweet Town House 03" },
		{ House = 4, Name = "Sweet Town House 04" },
		{ House = 5, Name = "Sweet Town House 05" },
		{ House = 6, Name = "Sweet Town House 06" },
		{ House = 7, Name = "Sweet Town House 07" },
		{ House = 8, Name = "Sweet Town House 08" },
		{ House = 9, Name = "Sweet Town House 09" },
		{ House = 10, Name = "Sweet Town House 10" },
		{ House = 11, Name = "Sweet Town House 11" },
		{ House = 12, Name = "Sweet Town House 12" },
		{ House = 13, Name = "Sweet Town House 13" },
		{ House = 14, Name = "Sweet Town House 14" },
		{ House = 15, Name = "Sweet Town House 15" },
	} :: { House },
}

return island
