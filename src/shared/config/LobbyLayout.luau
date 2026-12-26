--!strict
-- config/LobbyLayout
--
-- THE LOBBY (2026-11-25): a walled stone courtyard at night, the calm place every map leaves from
-- (the user: "something simple like courtyard and maybe a gate in front of it. Nothing crazy
-- because it's not the main thing. But it still looks nice and detailed ... at night ... but
-- maybe illuminated somehow"). Modelled in Blender (tools/blender/lobby.py) and imported by the
-- user into ServerStorage.Skullduggery.Rooms.Lobby; services/Lobby places it and adds the
-- collision below.
--
-- In it: the iron gate on the south wall (visual: the way out to a map, no animation), a round
-- stone bed in the middle with the courtyard tree (modelled again 2026-11-25, each tree its own
-- pieces so the user can swap any), a clear ring round it for congas, strings of lights over it,
-- the doubloon stall (the shop) against the east wall, the west wall kept clear for leaderboards,
-- and on the north side the lodge, a hall you walk into, where the map vote will be (only its
-- stage and boards so far).
--
-- Coordinates are the model's Blender ones (x east, y north, z up, from the courtyard's centre at
-- floor level); services/Lobby turns them into the world (x, z, -y) round Centre.

export type Box = { at: { number }, size: { number } }
export type Cylinder = { at: { number }, r: number, h: number }

local LobbyLayout = {}

-- the courtyard's centre at floor level, in the world (the museum starts at z 2700; the gate
-- faces it)
LobbyLayout.Centre = Vector3.new(0, 1000, 2450)

-- everyone spawns here (MuseumLayout.SpawnHere is off), facing the tree
LobbyLayout.SpawnHere = true
LobbyLayout.Spawn = { 0, -28 }

-- the lobby is lit brighter than the maps: the night look with MuseumLayout.DayLighting over it
-- (controllers/MuseumLighting; the user, 2026-11-25)
LobbyLayout.DayBright = true

-- the world box this screen counts as the lobby for the night look (controllers/MuseumLighting)
LobbyLayout.Extent = { min = Vector3.new(-80, -10, -75), max = Vector3.new(80, 80, 130) } -- world offsets from Centre

-- the hall's doors (the lodge, where map voting will be): shut while the game has one map (the
-- user, 2026-11-25: "have it so that that voting room door can be closed for now"). Shut, this
-- box fills the doorway (services/Lobby); the model draws the doors closed.
LobbyLayout.HallOpen = false
LobbyLayout.HallDoor = { at = { 0, 41, 4.8 }, size = { 7, 2, 9.6 } }

-- invisible collision (the model itself never collides): the floor, tall walls (a jump lifts the
-- head about 21.5), the gate pillars, wall piers, corner blocks, the tree's bed, the hall, urns, beds and
-- the stall
LobbyLayout.Boxes = {
	{ at = { 0, 0, -0.9 }, size = { 104, 84, 2 } }, -- floor, top at 0.1
	-- north wall and the hall's front, open at its door (x -3.5..3.5, 9.6 high)
	{ at = { -27.75, 41, 20 }, size = { 48.5, 2, 40 } },
	{ at = { 27.75, 41, 20 }, size = { 48.5, 2, 40 } },
	{ at = { 0, 41, 24.8 }, size = { 7, 2, 30.4 } },
	-- the hall (the lodge, where the voting will be): its walls, floor, stage and steps, fireplace
	{ at = { -14.5, 55, 20 }, size = { 1, 30, 40 } },
	{ at = { 14.5, 55, 20 }, size = { 1, 30, 40 } },
	{ at = { 0, 69.5, 20 }, size = { 28, 1, 40 } },
	{ at = { 0, 56, -0.9 }, size = { 28, 28, 2 } },
	{ at = { 0, 64, 0.6 }, size = { 28, 10, 1.2 } },
	{ at = { 0, 58.6, 0.4 }, size = { 28, 0.8, 0.8 } },
	{ at = { 0, 57.8, 0.2 }, size = { 28, 0.8, 0.4 } },
	{ at = { 13.25, 52, 3.6 }, size = { 1.5, 6.4, 7.2 } },
	{ at = { 12.7, 47.4, 0.5 }, size = { 1.5, 1.5, 1 } },
	{ at = { 0, -41, 20 }, size = { 104, 2, 40 } }, -- south wall and the gate
	{ at = { -51, 0, 20 }, size = { 2, 84, 40 } }, -- west wall
	{ at = { 51, 0, 20 }, size = { 2, 84, 40 } }, -- east wall
	{ at = { -11, -40.6, 11 }, size = { 4.8, 4.8, 22 } }, -- gate pillars
	{ at = { 11, -40.6, 11 }, size = { 4.8, 4.8, 22 } },
	-- wall piers
	{ at = { -40, 39.3, 9 }, size = { 3.6, 1.6, 18 } },
	{ at = { -24, 39.3, 9 }, size = { 3.6, 1.6, 18 } },
	{ at = { 24, 39.3, 9 }, size = { 3.6, 1.6, 18 } },
	{ at = { 40, 39.3, 9 }, size = { 3.6, 1.6, 18 } },
	{ at = { -40, -39.3, 9 }, size = { 3.6, 1.6, 18 } },
	{ at = { -26, -39.3, 9 }, size = { 3.6, 1.6, 18 } },
	{ at = { 26, -39.3, 9 }, size = { 3.6, 1.6, 18 } },
	{ at = { 40, -39.3, 9 }, size = { 3.6, 1.6, 18 } },
	{ at = { -49.3, -30, 9 }, size = { 1.6, 3.6, 18 } },
	{ at = { -49.3, -18, 9 }, size = { 1.6, 3.6, 18 } },
	{ at = { -49.3, 18, 9 }, size = { 1.6, 3.6, 18 } },
	{ at = { -49.3, 30, 9 }, size = { 1.6, 3.6, 18 } },
	{ at = { 49.3, -30, 9 }, size = { 1.6, 3.6, 18 } },
	{ at = { 49.3, -12, 9 }, size = { 1.6, 3.6, 18 } },
	{ at = { 49.3, 24, 9 }, size = { 1.6, 3.6, 18 } },
	{ at = { 49.3, 33, 9 }, size = { 1.6, 3.6, 18 } },
	-- corner blocks
	{ at = { -48.9, -38.9, 8.6 }, size = { 2.4, 2.4, 17.2 } },
	{ at = { 48.9, -38.9, 8.6 }, size = { 2.4, 2.4, 17.2 } },
	{ at = { -48.9, 38.9, 8.6 }, size = { 2.4, 2.4, 17.2 } },
	{ at = { 48.9, 38.9, 8.6 }, size = { 2.4, 2.4, 17.2 } },
	-- the terrace before the lodge (0.8 high) and its step; the courtyard's details: the well's
	-- posts, the notice board, the hand cart, the woodpile, the crates and sacks, the dressing
	-- alcove's wardrobe and stool
	{ at = { 0, 37.25, 0.4 }, size = { 28, 5.5, 0.8 } },
	{ at = { 0, 34.1, 0.2 }, size = { 28, 0.8, 0.4 } },
	{ at = { -14.6, 37.25, 0.75 }, size = { 1.2, 6.3, 1.5 } },
	{ at = { 14.6, 37.25, 0.75 }, size = { 1.2, 6.3, 1.5 } },
	{ at = { -32.1, -20, 3 }, size = { 0.4, 0.4, 6 } },
	{ at = { -27.9, -20, 3 }, size = { 0.4, 0.4, 6 } },
	{ at = { -21, -36.8, 3 }, size = { 4.4, 0.6, 6 } },
	{ at = { 34.5, -15.6, 1.5 }, size = { 3.4, 5.4, 3 } },
	{ at = { 19.5, 37.6, 1.5 }, size = { 4.6, 1.6, 3 } },
	{ at = { 21.3, -36.3, 1.6 }, size = { 5.4, 2.6, 3.2 } },
	{ at = { -49, 27, 3.4 }, size = { 1.6, 2.2, 6.8 } },
	{ at = { -48.3, 21, 0.4 }, size = { 1.6, 1.6, 0.8 } },
	-- corner flower beds
	{ at = { -45.5, -38.25, 0.6 }, size = { 9, 3.5, 1.2 } },
	{ at = { -48.25, -35.5, 0.6 }, size = { 3.5, 9, 1.2 } },
	{ at = { 45.5, -38.25, 0.6 }, size = { 9, 3.5, 1.2 } },
	{ at = { 48.25, -35.5, 0.6 }, size = { 3.5, 9, 1.2 } },
	{ at = { -45.5, 38.25, 0.6 }, size = { 9, 3.5, 1.2 } },
	{ at = { -48.25, 35.5, 0.6 }, size = { 3.5, 9, 1.2 } },
	{ at = { 45.5, 38.25, 0.6 }, size = { 9, 3.5, 1.2 } },
	{ at = { 48.25, 35.5, 0.6 }, size = { 3.5, 9, 1.2 } },
	-- the stall: the counter, everything behind it, its front posts, the crate
	{ at = { 42.6, 6, 2 }, size = { 2, 16.2, 4 } },
	{ at = { 46.8, 6, 2 }, size = { 6.4, 17.8, 4 } },
	{ at = { 41, -2.5, 6 }, size = { 1.2, 1.2, 12 } },
	{ at = { 41, 14.5, 6 }, size = { 1.2, 1.2, 12 } },
	{ at = { 47.5, -4.7, 0.9 }, size = { 2.1, 2.1, 1.8 } },
} :: { Box }

LobbyLayout.Cylinders = {
	-- the courtyard tree's trunk
	{ at = { 0, 4, 7.5 }, r = 2.3, h = 15 },
	{ at = { 0, 4, 0.45 }, r = 5, h = 0.9 }, -- the curb round the tree's bed
	{ at = { -15, -37.4, 1.5 }, r = 1.5, h = 3 }, -- urns
	{ at = { 15, -37.4, 1.5 }, r = 1.5, h = 3 },
	-- the well, the lamp posts round the cobbled ring (lobby.py details)
	{ at = { -30, -20, 0.8 }, r = 2.45, h = 1.6 },
	{ at = { 13.44, 17.44, 5 }, r = 0.55, h = 10 },
	{ at = { -13.44, 17.44, 5 }, r = 0.55, h = 10 },
	{ at = { -13.44, -9.44, 5 }, r = 0.55, h = 10 },
	{ at = { 13.44, -9.44, 5 }, r = 0.55, h = 10 },
	{ at = { 44.5, 16.5, 1.5 }, r = 1.1, h = 3 }, -- barrels
	{ at = { 47, 16.9, 1.5 }, r = 1.1, h = 3 },
	{ at = { 45.8, 18.9, 1.5 }, r = 1.1, h = 3 },
	{ at = { 41.2, -5.3, 3.8 }, r = 0.5, h = 7.6 }, -- the hat tree
} :: { Cylinder }

-- the model's dressing, the same fields as a museum room (MuseumLayout.ModelledRoom): nothing
-- in it collides (solid is empty: the boxes above do it); glow, lights and signs from lobby.py.
-- Each string of lights is two pieces, Lobby_FestoonN (its wire) and Lobby_FestoonNBulbs (glowing),
-- so they can be moved round the tree. Only "Glow" lights are used (a halo, no light source:
-- services/Museum.dress).
LobbyLayout.Model = {
	solid = {},
	glass = { "Glass" }, -- the lodge's window panes
	glow = {
		"LampGlow",
		"Festoon1Bulbs",
		"Festoon2Bulbs",
		"Festoon3Bulbs",
		"Festoon4Bulbs",
		"Festoon5Bulbs",
		"Festoon6Bulbs",
		"Festoon7Bulbs",
		"Festoon8Bulbs",
	},
	lights = {
		{ kind = "Glow", at = { -40.0, 37.2, 8.8 }, range = 22, brightness = 1.6, size = { 4 } },
		{ kind = "Glow", at = { -24.0, 37.2, 8.8 }, range = 22, brightness = 1.6, size = { 4 } },
		{ kind = "Glow", at = { 24.0, 37.2, 8.8 }, range = 22, brightness = 1.6, size = { 4 } },
		{ kind = "Glow", at = { 40.0, 37.2, 8.8 }, range = 22, brightness = 1.6, size = { 4 } },
		{ kind = "Glow", at = { -40.0, -37.2, 8.8 }, range = 22, brightness = 1.6, size = { 4 } },
		{ kind = "Glow", at = { -26.0, -37.2, 8.8 }, range = 22, brightness = 1.6, size = { 4 } },
		{ kind = "Glow", at = { 26.0, -37.2, 8.8 }, range = 22, brightness = 1.6, size = { 4 } },
		{ kind = "Glow", at = { 40.0, -37.2, 8.8 }, range = 22, brightness = 1.6, size = { 4 } },
		{ kind = "Glow", at = { -47.2, -30.0, 8.8 }, range = 22, brightness = 1.6, size = { 4 } },
		{ kind = "Glow", at = { -47.2, 30.0, 8.8 }, range = 22, brightness = 1.6, size = { 4 } },
		{ kind = "Glow", at = { 47.2, -30.0, 8.8 }, range = 22, brightness = 1.6, size = { 4 } },
		{ kind = "Glow", at = { 47.2, -12.0, 8.8 }, range = 22, brightness = 1.6, size = { 4 } },
		{ kind = "Glow", at = { 47.2, 24.0, 8.8 }, range = 22, brightness = 1.6, size = { 4 } },
		{ kind = "Glow", at = { 47.2, 33.0, 8.8 }, range = 22, brightness = 1.6, size = { 4 } },
		{
			kind = "Glow",
			at = { -48.37, -17.0, 9.74 },
			range = 20,
			brightness = 1.4,
			size = { 3.5 },
		},
		{
			kind = "Glow",
			at = { -48.37, 17.0, 9.74 },
			range = 20,
			brightness = 1.4,
			size = { 3.5 },
		},
		{ kind = "Glow", at = { -11.0, -41.0, 23.0 }, range = 30, brightness = 2.0, size = { 6 } },
		{ kind = "Glow", at = { 11.0, -41.0, 23.0 }, range = 30, brightness = 2.0, size = { 6 } },
		{ kind = "Glow", at = { 0, -41.0, 15.8 }, range = 18, brightness = 1.2, size = { 3 } },
		{ kind = "Glow", at = { -7.6, -54.0, 9.2 }, range = 18, brightness = 1.4, size = { 3.5 } },
		{ kind = "Glow", at = { 7.6, -70.0, 9.2 }, range = 18, brightness = 1.4, size = { 3.5 } },
		{ kind = "Glow", at = { -7.6, -88.0, 9.2 }, range = 18, brightness = 1.4, size = { 3.5 } },
		{ kind = "Glow", at = { -5.1, 38.62, 6.28 }, range = 18, brightness = 1.4, size = { 3 } },
		{ kind = "Glow", at = { 5.1, 38.62, 6.28 }, range = 18, brightness = 1.4, size = { 3 } },
		{ kind = "Lamp", at = { -8.2, 66.4, 11.5 }, range = 12, brightness = 0.8 },
		{ kind = "Lamp", at = { 0.0, 66.4, 11.5 }, range = 12, brightness = 0.8 },
		{ kind = "Lamp", at = { 8.2, 66.4, 11.5 }, range = 12, brightness = 0.8 },
		{ kind = "Glow", at = { 12.8, 52.0, 1.4 }, range = 20, brightness = 1.6, size = { 4.5 } },
		{ kind = "Glow", at = { 0, 50.0, 14.8 }, range = 30, brightness = 1.6, size = { 7 } },
		{ kind = "Glow", at = { 0, 61.0, 14.8 }, range = 30, brightness = 1.6, size = { 7 } },
		{ kind = "Glow", at = { -12.62, 46.5, 7.88 }, range = 18, brightness = 1.2, size = { 3 } },
		{ kind = "Glow", at = { -12.62, 55.5, 7.88 }, range = 18, brightness = 1.2, size = { 3 } },
		{ kind = "Glow", at = { -12.62, 64.5, 7.88 }, range = 18, brightness = 1.2, size = { 3 } },
		{ kind = "Glow", at = { 12.62, 46.5, 7.88 }, range = 18, brightness = 1.2, size = { 3 } },
		{ kind = "Glow", at = { 12.62, 64.5, 7.88 }, range = 18, brightness = 1.2, size = { 3 } },
		{ kind = "Glow", at = { 39.47, -2.5, 7.15 }, range = 18, brightness = 1.5, size = { 3 } },
		{ kind = "Glow", at = { 39.47, 14.5, 7.15 }, range = 18, brightness = 1.5, size = { 3 } },
		{ kind = "Lamp", at = { 46.4, 6.0, 9.6 }, range = 14, brightness = 1.0 },
		{ kind = "Lamp", at = { 41.6, 1.0, 9.8 }, range = 14, brightness = 1.1 },
		{ kind = "Lamp", at = { 41.6, 11.0, 9.8 }, range = 14, brightness = 1.1 },
	},
	signs = {
		VoteSign = {
			lines = { "CHOOSE THE NEXT MAP" },
			at = { 0.0, 68.26, 12.4 },
			normal = { 0, -1, 0 },
			up = { 0, 0, 1 },
			size = { 12.0, 1.1 },
			style = "velvet",
		},
		StallSign = {
			lines = { "SHOP" },
			at = { 40.24, 6.0, 9.65 },
			normal = { -1, 0, 0 },
			up = { 0, 0, 1 },
			size = { 4.6, 1.3 },
			style = "velvet",
		},
		StallSignBack = {
			lines = { "SHOP" },
			at = { 40.61, 6.0, 9.65 },
			normal = { 1, 0, 0 },
			up = { 0, 0, 1 },
			size = { 4.6, 1.3 },
			style = "velvet",
		},
	},
}

-- the doubloon (the currency) on screen: the gold render from lobby.py -- coin, uploaded by the
-- user (2026-11-25; an Image asset). Nothing shows it yet: there is no currency display.
LobbyLayout.DoubloonIcon = "rbxassetid://75613452081989"

-- signs of life (controllers/LobbyLife, on each screen only): fireflies drifting round the tree's
-- crown and over the flower beds, smoke from the hall's chimney. Blender coordinates, like the rest.
LobbyLayout.Life = {
	fireflies = {
		{ at = { 0, 4, 13 }, size = { 30, 30, 10 }, rate = 3 },
		{ at = { -45.5, -35.5, 2.5 }, size = { 8, 8, 3 }, rate = 0.8 },
		{ at = { 45.5, -35.5, 2.5 }, size = { 8, 8, 3 }, rate = 0.8 },
		{ at = { -45.5, 35.5, 2.5 }, size = { 8, 8, 3 }, rate = 0.8 },
		{ at = { 45.5, 35.5, 2.5 }, size = { 8, 8, 3 }, rate = 0.8 },
	},
	chimney = { 16.3, 52, 34 },
}

-- THE INVENTORY (the dressing room until 2026-12-07; the user: "name it something that Roblox
-- players will understand"): the alcove on the west wall, its tall gilt mirror at x -49.65 facing
-- east. A glowing pad on the floor in front of it (controllers/Wardrobe); stand on it (or press the
-- side menu's INVENTORY, which brings you here) and you turn to face the courtyard, the camera
-- frames you from the front, and your things open beside you to WEAR, never to buy. Radius 4.2
-- (2.6 was "too small"), moved out from the mirror so the bigger ring clears the wardrobe and stool.
-- A HALF PAD since 2026-12-07 ("make them semicircles... popping off", "increase their size a bit"):
-- `at` is its straight edge's middle, just clear of the stool, `open` the way it opens (east).
LobbyLayout.DressingPad = {
	at = { -47.3, 24 }, -- its straight edge's middle (Blender x, y)
	open = { 1, 0 },
	radius = 5.6,
	-- its look (controllers/Wardrobe/pad; the twelfth pass's team-pad look: Illegal Soccer's red
	-- and blue, the shop's red the stall's awning), glowing since the thirteenth
	look = { colour = "#2D5FA8" },
	mirror = { -49.4, 24, 5.4 }, -- the mirror's face, at a skeleton's eye height
	-- ITS SIGN (Wardrobe/pad's Pad.sign), facing east: big floating letters on a velvet board (the
	-- user, 2026-12-07, thirteenth pass: "have a signboard, but the text on top of it floats and
	-- make it bigger"), high in the alcove from afar, easing down as you come in
	sign = {
		text = "INVENTORY",
		near = { -48.6, 24, 12.6 },
		far = { -48.6, 24, 14.6 },
		facing = { 1, 0 },
		size = { 9, 2.2 },
		grow = 1.5,
		board = true,
	},
}

-- THE SHOP's pad, before the stall's counter (the user, 2026-12-07: "put something
-- glowing in front of it... Same color"): stand on it and the day's stock opens (controllers/Shop)
-- A HALF PAD since 2026-12-07 ("make them semicircles, like half of it is popping from the shop...
-- increase their size a bit"): its straight edge along the counter's front (x 41.6), between the
-- stall's posts (y -2.5 and 14.5), opening west into the courtyard.
-- (this one first: THE FREE GUN'S STAND, controllers/FreeGun. The user, 2026-12-25, of a tab in the
-- rewards window: "putting it there is not good because it won't be easy to see". Right in front of
-- where you arrive, a little to the right: off the straight way to the tree and to the shop, outside
-- the conga ring)
LobbyLayout.FreeGunPad = {
	at = { 9, -13.5 }, -- its middle (a whole round pad)
	radius = 3.4,
	look = { colour = "#38B6F0" }, -- the GLACIER's ice
	gun = 4.6, -- the gun's middle, studs up
	sign = {
		text = "FREE GUN",
		near = { 9, -13.5, 8.2 },
		far = { 9, -13.5, 8.8 },
		facing = { 0, -1 },
		size = { 8.4, 2 },
		grow = 1.25,
	},
}
LobbyLayout.ShopPad = {
	at = { 41.5, 6 },
	open = { -1, 0 },
	radius = 7.4,
	look = { colour = "#B3242F" },
	-- ITS SIGN, facing west: SHOP in big floating letters, no board (the stall has its own; the
	-- user, 2026-12-07, thirteenth pass: "just have it say shop and it also floats above it
	-- bigger. Because the people who are away can't read the sign"), over the stall's roof from
	-- afar, easing down onto the awning's top as you come in (never over the stall's own SHOP
	-- board, which two SHOPs stacked made a muddle of)
	sign = {
		text = "SHOP",
		near = { 38.4, 6, 12.9 },
		far = { 39, 6, 15.8 },
		facing = { -1, 0 },
		size = { 8, 2.6 },
		grow = 1.9,
	},
}

-- THE LEADERBOARDS (services/Records; the user, 2026-12-07: "2 on one side of the wall, the side
-- for the shop, and... the side for the dressing room"): two on the west wall by the inventory,
-- between its lamps; two by the shop, one on the east wall south of the stall and one on the south
-- wall's east bay (the east wall north of the stall is barrels and too narrow). `at` is the
-- board's middle on the wall's face (Blender), `normal` the way it faces, `stat` what it ranks.
LobbyLayout.Boards = {
	{ stat = "Kills", title = "MOST KILLS", at = { -49.85, -8.5, 7.6 }, normal = { 1, 0 } },
	-- (on the south wall's west bay since 2026-12-24: HowToPlay has its old place;
	-- out from the wall between its piers, so the ivy there hangs behind it)
	{ stat = "Wins", title = "MOST WINS", at = { -33, -38.6, 7.6 }, normal = { 0, 1 } },
	{ stat = "Earned", title = "MOST DOUBLOONS", at = { 49.85, -21, 7.6 }, normal = { -1, 0 } },
	{ stat = "Caught", title = "MURDERERS CAUGHT", at = { 33, -39.85, 7.6 }, normal = { 0, 1 } },
}
LobbyLayout.BoardSize = { 11, 9 } -- studs wide and tall
-- HOW TO PLAY, the same board beside the inventory (services/Records)
LobbyLayout.HowToPlay = { title = "HOW TO PLAY", at = { -49.85, 8.5, 7.6 }, normal = { 1, 0 } }

-- WIND WISPS blowing through the courtyard (the user, 2026-12-07: "some wind wisp effect in the
-- lobby would be really cool"; controllers/LobbyWisps): thin pale ribbons riding a breeze from the
-- gate's side to the hall's, over the walls and round the tree. Blender units round the centre.
LobbyLayout.Wisps = {
	count = 14, -- alive at once
	life = { 2.6, 4.2 }, -- seconds each
	speed = 22, -- studs a second along the breeze
	width = 0.32,
	area = { x = { -60, 60 }, y = { -55, 45 }, z = { 3, 22 } },
	wind = { 0.35, 1 }, -- the breeze's way (Blender x, y): from the south-west, toward the hall
}

-- EYES PAST THE GATE (controllers/GateEyes; the user, 2026-12-08: "it would be super cool and
-- creepy if outside the gate, you see some yellow eyes looking back at you... more open the longer
-- you stay out, and then maybe they all close"). Remade 2026-12-09 (the user: "they appear too
-- much, too fast, especially when I'm moving back, and they don't look like they're far... on the
-- sides as well, like of the bushes, not just like out in front. Maybe just one on the path...
-- every time I come to the gate, maybe there's like a 50% chance"):
--   * a VISIT is coming up to the gate after `away` seconds elsewhere; only `chance` of visits
--     show any eyes at all;
--   * the stare only builds while you stand about (slower than `still`): walking off backwards,
--     still looking out, never sets them off;
--   * the eyes are where you'd see something hiding: `sides` pairs peering round the trunks of the
--     trees beside the lane, and one pair out on the path, `reach` studs off, inside `cone` degrees
--     of straight out through the gate; real size (a small creature's eyes), so they look far;
--   * after `first` seconds of looking the first pair opens, the next every `every`; at `snap`
--     every one shuts at once. Walk away and they close slowly.
-- Neon only, no lights (late light pop-in reads as fake).
LobbyLayout.GateEyes = {
	zone = { x = { -24, 24 }, y = { -40, -16 } }, -- where you stand to be watched (by the gate)
	lookOut = 0.35, -- how squarely your view must face out (the dot with the way out)
	chance = 0.5, -- a visit shows them this often
	away = 15, -- seconds away from the gate before coming back is a new visit
	still = 3, -- studs a second: moving faster than this, the stare doesn't build
	first = 3.5, -- seconds of looking before the first pair opens
	every = { 2.5, 4 }, -- seconds between one pair opening and the next
	opening = 1.8, -- seconds for a pair to open all the way
	snap = 15, -- seconds of staring before they all shut at once
	sides = 3, -- pairs round the trees' trunks
	-- studs past the gate (at 178 a true-size pair was a 3 px speck: 2026-12-09; 45-130 still too
	-- small to spot through the gate, and 40-100 at 1 stud specks still, 2026-12-16: "I'm also not
	-- seeing them")
	reach = { 30, 75 },
	cone = 40, -- degrees either side of straight out
	height = { 2.5, 6 }, -- studs off the ground (crouched in the undergrowth)
	colour = "#F2C230",
	size = 1.3, -- an eye's width (studs; 0.8 till 2026-12-16)
	gap = 1.25, -- between a pair's eyes
}

-- THE OUTSKIRTS (services/Lobby/outskirts; the user, 2026-12-07: "I look outside and I just see
-- like the white outside walls of the museum, which is really bad... surrounded by... more trees...
-- some green paths... a green field outside the gate that extends forever... I think that's
-- creepy"): a dark grass field to the horizon, a forest round the courtyard (the model's own 28
-- tree meshes, cloned, turned and sized at random, the same every server), thickest to the south
-- so the museum behind it never shows, and a dirt path from the gate's lane winding off into the
-- trees past a few dim lanterns. Blender units round the centre. Nothing out here collides (the
-- walls keep everyone in).
LobbyLayout.Outskirts = {
	fieldTop = -0.4, -- the grass's top (the courtyard floor is at 0.1: well clear, never coplanar)
	fieldColour = "#2B3F27",
	reach = 3000, -- the field runs this far each way ("forever": the night fog eats its edge)
	-- (no hole for the museum since 2026-12-07: it is 400 studs below, config/MuseumLayout)
	-- THE FOREST, to the horizon (the user, 2026-12-07: "I like the trees. Just have them extend out
	-- as far as the eye can see from the lobby"): rings of the lobby's own trees, sparser and taller
	-- the farther out, so the far ones still read as a treeline through the fog
	trees = {
		seed = 1313,
		inner = 72, -- clear of the walls (and the trees the model already has)
		rings = {
			{ to = 330, count = 300, scale = { 0.9, 1.6 } },
			{ to = 700, count = 620, scale = { 1.3, 2.1 } },
			{ to = 1300, count = 700, scale = { 1.9, 3 } },
		},
	},
	-- the path: from the lane's end, Blender (x, y) points, 9 wide, dirt
	path = {
		width = 9,
		colour = "#4A3A2A",
		points = {
			{ 0, -110 },
			{ -6, -135 },
			{ -24, -160 },
			{ -52, -176 },
			{ -88, -184 },
			{ -130, -205 },
			{ -170, -236 },
		},
		lanterns = { 2, 4, 6 }, -- a lantern by these points
	},
}

return LobbyLayout
