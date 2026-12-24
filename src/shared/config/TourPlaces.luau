--!strict
-- config/TourPlaces  (Skullduggery)
--
-- WHERE THE TOUR'S THINGS STAND on each map (2026-12-24, free roam): the safes' places and the task
-- stations. Every place was measured in Studio: a clear box 6.4 wide, 10.6
-- tall and 4.4 deep with a wall behind it and open floor in front, well clear of every door.
-- `at` = { plan x, plan z, quarter turns }, in the map's plan units (config/MuseumLayout). In a
-- place's own frame the wall is behind (-Z) and the open front ahead (+Z), Y 0 the floor.
-- A task's id says what it is: services/Night/taskProps builds it, controllers/Night/tasks plays it.

export type Place = { number }
export type Station = { id: string, room: string, at: Place }
export type Places = {
	safes: { { room: string, at: Place } },
	tasks: { Station },
}

local TourPlaces = {}

TourPlaces.Museum = {
	safes = {
		{ room = "DinoHall", at = { 216, 54, 1 } },
		{ room = "DinoHall", at = { 224, 46, 0 } },
		{ room = "DinoHall", at = { 240, 134, 1 } },
		{ room = "Egypt", at = { 46, 96, 1 } },
		{ room = "Egypt", at = { 46, 144, 1 } },
		{ room = "Egypt", at = { 110, 96, 0 } },
		{ room = "Space", at = { 464, 56, 0 } },
		{ room = "Cafe", at = { 86, 236, 0 } },
		{ room = "Cafe", at = { 46, 260, 1 } },
		{ room = "Cafe", at = { 302, 236, 0 } },
		{ room = "Storeroom", at = { 362, 300, 1 } },
		{ room = "Storeroom", at = { 370, 314, 2 } },
		{ room = "OceanHall", at = { 486, 200, 1 } },
		{ room = "OceanHall", at = { 486, 336, 1 } },
		{ room = "Baths", at = { 46, 344, 1 } },
		{ room = "Baths", at = { 46, 376, 1 } },
		{ room = "Baths", at = { 62, 336, 0 } },
		{ room = "Baths", at = { 198, 336, 0 } },
		{ room = "Foyer", at = { 344, 454, 2 } },
		{ room = "Foyer", at = { 236, 440, 1 } },
		{ room = "Viking", at = { 446, 400, 1 } },
		{ room = "Viking", at = { 446, 448, 1 } },
		{ room = "Viking", at = { 454, 384, 0 } },
	},
	tasks = {
		{ id = "dino", room = "DinoHall", at = { 280, 174, 2 } },
		{ id = "mummy", room = "Egypt", at = { 46, 120, 1 } },
		{ id = "rocket", room = "Space", at = { 504, 160, 2 } },
		{ id = "toaster", room = "Cafe", at = { 198, 324, 2 } },
		{ id = "crate", room = "Storeroom", at = { 402, 244, 0 } },
		{ id = "puffer", room = "OceanHall", at = { 486, 264, 1 } },
		{ id = "bath", room = "Baths", at = { 158, 442, 2 } },
		{ id = "clock", room = "Foyer", at = { 324, 388, 0 } },
		{ id = "shield", room = "Viking", at = { 518, 376, 0 } },
	},
} :: Places

-- (aboard, plan units are studs; clear of the window drapes, the paintings and the furniture,
-- config/YachtBlocks)
TourPlaces.Yacht = {
	safes = {
		{ room = "SunDeck", at = { 84.3, 30, 3 } },
		{ room = "SunDeck", at = { 84.3, 100, 3 } },
		{ room = "Saloon", at = { 91.7, 50.3, 1 } },
		{ room = "Saloon", at = { 91.7, 100, 1 } },
		{ room = "Saloon", at = { 134, 119, 2 } },
		{ room = "Dining", at = { 183.7, 53, 1 } },
		{ room = "Dining", at = { 248.3, 12, 3 } },
		{ room = "Bar", at = { 186, 68.7, 0 } },
		{ room = "Bar", at = { 183.7, 114, 1 } },
		{ room = "Library", at = { 272, 10.4, 0 } },
		{ room = "Library", at = { 304, 10.4, 0 } },
		{ room = "Galley", at = { 308, 68.7, 0 } },
		{ room = "Galley", at = { 320.3, 76, 3 } },
		{ room = "Suite", at = { 327.7, 55, 1 } },
		{ room = "Suite", at = { 400.3, 108, 3 } },
		{ room = "Suite", at = { 374, 119, 2 } },
		{ room = "Bridge", at = { 425, 19.7, 0 } },
		{ room = "Bridge", at = { 407.7, 77.7, 1 } },
		{ room = "Bow", at = { 455.9, 52, 1 } },
		{ room = "Bow", at = { 455.9, 83, 1 } },
	},
	tasks = {
		{ id = "flamingo", room = "SunDeck", at = { 40, 79, 0 } },
		{ id = "clock", room = "Saloon", at = { 176.3, 16, 3 } },
		{ id = "lobster", room = "Dining", at = { 216, 10.4, 0 } },
		{ id = "cork", room = "Bar", at = { 201.7, 68.7, 0 } },
		{ id = "toaster", room = "Galley", at = { 255.7, 81, 1 } },
		{ id = "bath", room = "Suite", at = { 372, 10.4, 0 } },
		{ id = "horn", room = "Bridge", at = { 425, 110.3, 2 } },
		{ id = "anchor", room = "Bow", at = { 482, 39, 0 } },
	},
} :: Places

-- a place in the world, on its floor (`layout`: the map's)
function TourPlaces.frame(layout: any, at: Place): CFrame
	local o, S = layout.Origin, layout.Scale
	return CFrame.new(o.X + at[1] * S, o.Y, o.Z + at[2] * S)
		* CFrame.Angles(0, math.rad(90 * at[3]), 0)
end

function TourPlaces.of(map: string): Places?
	return (TourPlaces :: any)[map]
end

return TourPlaces
