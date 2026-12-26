--!strict
-- config/MuseumLayout  (Skullduggery: the Bone Museum, plan v4)
--
-- The museum floor plan as data. docs/skeleton/museum-layout.md is the design; this is the
-- same plan in numbers, and services/Museum builds the greybox from it.
--
-- PLAN UNITS: the plan is drawn on a 680 x 480 grid, x east, y south (y becomes world +Z).
--   Scale turns plan units into studs. It is sized like a Roblox murder-mystery map, not by
--   walk time (the user, 2026-11-24: the 1,190-stud museum was "too huge for a roblox game"):
--   MM2-style classic maps are 150x150 to 225x225 studs (DevForum, "Project: Foshes Map
--   Design Guide"), and Mad Studio's guide gives ~200x200 per 16 players. The skeleton is
--   ~1.5x a default avatar (7.8 studs at scale 1.6), so 0.5 studs per unit makes the museum
--   ~300 x 215 studs: the top of that range in body lengths. Crossing it takes ~7 s at
--   WalkSpeed 42 (MM2's maps take ~10-14 s at 16), so if it plays too fast, walk speed is
--   the knob to turn, not the map.
--   Corridor and door WIDTHS are in studs, not plan units: they are set by the skeleton's
--   body (about 3 studs wide), not by the map's scale.
-- COLOURS: each room's floor colour from the plan (Skullduggery's own colours, not MD's
--   Palette, which is Monster Delivery's colour bible).

local MuseumLayout = {}

-- the one size number: studs per plan unit
MuseumLayout.Scale = 0.5

-- world placement: plan (0, 0) sits here, floor top at this height. Far from the HQ
-- (0, 500, 0) and clear of both cloud layers' footprint (they end near z +1250).
-- 400 STUDS UNDER THE LOBBY'S FIELD since 2026-12-07 (the user: "I can still see the white walls of
-- the museum. Like, move it under the lobby. I shouldn't see the museum from afar"): it stood
-- level with the lobby (y 1000), 250 studs past the gate, and its 50-stud walls rose over any
-- treeline. Now the lobby's grass and forest run on over where it was (services/Lobby/outskirts).
MuseumLayout.Origin = Vector3.new(-170, 600, 2700)

MuseumLayout.Cell = 1 -- studs; the build grid (walls snap to it)
MuseumLayout.FloorThickness = 2
-- HEADROOM (2026-11-24, the user: "too many places I can jump and hit my head", then
-- "on top of the pirate ship I still hit my head"): measured in Play, a jump puts the
-- skeleton's head ~21.5 studs above what it stands on (JumpPower 63). So every ceiling,
-- doorway and balcony underside is at least Clearance above the floor below it; the
-- builder warns about any space that breaks this.
MuseumLayout.Clearance = 24
-- FLOORS (the user, 2026-11-24: "no white floors in any rooms, my feet disappear"): every
-- floor, platform and stair is clearly darker than the ivory bones (#F4EBD9, luminance
-- ~0.83). The museum's lighting renders surfaces about twice as bright as their colour, so
-- a floor must stay at or under 0.3 to read darker than the bones on screen; the builder
-- warns about any walkable colour brighter than this
MuseumLayout.MaxFloorLuminance = 0.3
-- GREYBOX: one floor colour everywhere for now (the user, 2026-11-24); each room gets its own
-- floor when it is modelled, room by room. Set to nil to use the per-room colours below.
MuseumLayout.FloorColor = Color3.fromHex("#7D746A") :: Color3?
MuseumLayout.DoorHeight = 24 -- every ground doorway
-- WIDTH (the user, 2026-11-24: "wide enough to fit 2.5 people"): a skeleton is 4.2 studs
-- wide with its arms, so every corridor, doorway and stair below is at least 12 studs clear.

-- HEIGHTS (v4, 2026-11-24): every space has a floor and a ceiling, in studs above the
--   museum floor. Different ceilings are what make big halls feel big and corridors tight.
--   An area's `group` is the room it belongs to: areas in one group are open to each other
--   (a pit in a room), areas in different groups only meet through a door.

export type Room = {
	name: string,
	label: string?,
	box: { number }, -- x, y, w, h in plan units
	color: Color3,
	ceiling: number, -- studs
	floor: number?, -- studs, default 0
	group: string?, -- default: its own name
}

export type Corridor = {
	name: string,
	label: string,
	points: { Vector2 }, -- centreline in plan units, axis-aligned segments
	width: number, -- studs
	ceiling: number, -- studs
	color: Color3,
	pillars: { spacing: number, offset: number, size: number }?, -- studs
}

export type Door = {
	a: string, -- area names joined by this opening
	b: string,
	at: Vector2, -- plan units, on (or between) the two areas
	axis: "x" | "y", -- the direction you walk through it
	width: number, -- studs
	-- a pair of wooden doors that swing open by themselves when anyone comes near, creaking
	-- (services/Doors, controllers/Doors)
	swing: boolean?,
	-- one wide leaf instead of the pair, hung at this end of the doorway: 1 = the +x / +z end,
	-- -1 = the other (the Storeroom; the user, 2026-11-25: "one panel instead of 2")
	single: number?,
	height: number?,
	-- this door's own reach (SwingDoor.nearStuds / leadSeconds otherwise)
	nearStuds: number?,
	leadSeconds: number?,
	fastestSeconds: number?, -- its quickest swing (SwingDoor.fastestSeconds otherwise) -- the leaves' height, when a modelled lintel comes lower than DoorHeight
}

-- an opening high in a wall (onto a balcony): plan point on the wall, studs for the rest.
export type Opening = {
	at: Vector2,
	axis: "x" | "y",
	width: number,
	bottom: number,
	top: number,
}

-- a raised floor: a slab (walk under it) or a solid block (walk only on top)
export type Platform = { name: string, box: { number }, top: number, solid: boolean, color: Color3 }

-- a ramp: plan box, rising from `low` to `high` toward `rise`. Rises over 4 studs are built
-- as stairs (visible steps over an invisible ramp you actually walk on), lower ones as slopes
export type Ramp = { box: { number }, low: number, high: number, rise: "N" | "S" | "E" | "W" }

local function c(h: string): Color3
	return Color3.fromHex(h)
end

MuseumLayout.Rooms = {
	{
		name = "DinoHall",
		label = "DINOSAURS", -- (short names since 2026-12-21, the user: "simpler names")
		box = { 210, 40, 240, 140 },
		color = c("#B08D57"),
		ceiling = 50,
	},
	{
		name = "Egypt",
		label = "EGYPT",
		box = { 40, 50, 170, 110 },
		color = c("#B8862F"),
		ceiling = 50,
	},
	{
		name = "Space",
		label = "SPACE",
		box = { 450, 50, 190, 120 },
		color = c("#1E1A33"),
		ceiling = 50,
	},
	{
		name = "Cafe",
		label = "CAFÉ",
		box = { 40, 230, 272, 100 },
		color = c("#B23A48"),
		ceiling = 24,
	},
	{
		name = "Storeroom",
		label = "STOREROOM",
		box = { 356, 230, 94, 90 },
		color = c("#B98B5A"),
		ceiling = 24,
	},
	-- v4: stretched south to meet the Pirate Ship (the Dock Walk is gone, 2026-11-24). Modelled
	-- (2026-11-24) as a Victorian natural-history hall: an iron vault rising to a glazed lantern at
	-- 37.7 with a blue whale's skeleton hung under it, never lower than 25 (24 over the walkway).
	{
		name = "OceanHall",
		label = "OCEAN",
		box = { 480, 170, 160, 200 },
		color = c("#1F6F8B"),
		ceiling = 38,
	},
	{
		-- the old Spa (the user, 2026-11-24: a spa makes no sense in a museum): an excavated
		-- Roman bath house on show. Its coffered vault rises to 34; nothing below 24.
		name = "Baths",
		label = "BATHS",
		box = { 40, 330, 190, 120 },
		color = c("#3E8C7E"),
		ceiling = 34,
	},
	{
		name = "Foyer",
		label = "FOYER",
		box = { 230, 380, 210, 80 },
		color = c("#7A2E3A"),
		ceiling = 26,
	},
	{
		-- the old Pirate Ship (the user, 2026-11-24: not museum-fitting): a Viking gallery, a
		-- longhouse hall under a pitched timber roof. The roof's tie beams are at 30 (24 over the
		-- raised longhouse floor); the ridge rises to 40.
		name = "Viking",
		label = "VIKINGS",
		box = { 440, 370, 200, 100 },
		color = c("#6B4226"),
		ceiling = 40,
	},
} :: { Room }

-- painted inside rooms, after them: sunken floors (same group: open) and the sub-room
MuseumLayout.Insets = {
	{
		name = "OceanPit",
		box = { 505, 200, 110, 140 },
		color = c("#155A73"),
		ceiling = 38,
		floor = -4,
		group = "OceanHall",
	},
	{
		name = "GreatBath",
		box = { 130, 370, 40, 40 },
		color = c("#2A9D8F"),
		ceiling = 34,
		floor = -3,
		group = "Baths",
	},
	-- the one sub-room: low, small, one door: the Roman hot room off the Baths
	{
		name = "Caldarium",
		label = "CALDARIUM",
		box = { 40, 395, 55, 55 },
		color = c("#8C7A6B"),
		ceiling = 24,
	},
} :: { Room }

local CORRIDOR = c("#8A8F98")

MuseumLayout.Corridors = {
	{
		name = "TombTunnel",
		label = "TOMB TUNNEL",
		points = {
			Vector2.new(90, 160),
			Vector2.new(90, 172),
			Vector2.new(150, 172),
			Vector2.new(150, 218),
			Vector2.new(110, 218),
			Vector2.new(110, 230),
		},
		width = 16, -- wider again (the user, 2026-11-24); still dim, winding, blind at each turn
		ceiling = 24,
		color = c("#A08A6A"), -- dim sandstone
	},
	{
		name = "LongGallery",
		label = "LONG GALLERY",
		-- one bend near the Foyer end (the user, 2026-11-24): no straight sight line from
		-- Dino Hall to the lobby, and a blind corner below the side doors
		points = {
			Vector2.new(334, 180),
			Vector2.new(334, 345),
			Vector2.new(385, 345),
			Vector2.new(385, 380),
		},
		width = 20, -- (the user, 2026-11-24: "corridors a bit wider again")
		ceiling = 24,
		color = CORRIDOR,
		-- pilasters against the walls: the middle stays 17 studs clear
		pillars = { spacing = 20, offset = 9.25, size = 1.5 },
	},
} :: { Corridor }

-- SWING DOORS (the user, 2026-11-24: "in the foyer let's just build simple wooden doors...
-- they open themselves when someone is close... every time they open they'll be making a
-- creak sound, so if someone passes here anyone in the rooms close will hear it"). Full
-- doorway height: the doorways are 24 tall so a jump never hits a head, so a fixed panel
-- above shorter doors would break that.
MuseumLayout.SwingDoor = {
	nearStuds = 8, -- anyone this close (across the floor) opens them
	-- seconds of travel seen ahead: a runner is seen this much further out, so the door is open
	-- by the time they reach it ("still a slight delay when I get there", the user, 2026-11-24).
	-- Was 11 + 0.7 s (27 studs out at a run): "they open when I'm a bit far... if I'm at the
	-- center of the room the door isn't opening" (the user, 2026-11-24). Your own screen opens
	-- your door with no network wait, so a short lead is enough.
	leadSeconds = 0.3,
	closeAfter = 1.2, -- seconds after the last person is gone
	openDegrees = 85,
	openSeconds = 0.6,
	fastestSeconds = 0.2, -- a runner's door swings in this (OpenSeconds is for a walker)
	closeSeconds = 1.1,
	creak = "rbxassetid://9120839010", -- Pro Sound Effects "Wood Door Creak Squeak 2", 2 s
	creakVolume = 1.4, -- 0.7 doubled (the user, 2026-11-30: everything louder)
	hearStuds = 90, -- the creak fades out over this far: the rooms next door hear it
}

MuseumLayout.Doors = {
	-- EVERY DOORWAY HAS DOORS (the user, 2026-12-05: "add a set of doors to every room... another good
	-- warning system"): each creaks open for whoever comes through, the monster too (services/Doors)
	-- room to room, through a shared wall
	{
		a = "Egypt",
		b = "DinoHall",
		at = Vector2.new(210, 103),
		axis = "x",
		width = 12,
		swing = true,
	},
	{
		a = "DinoHall",
		b = "Space",
		at = Vector2.new(450, 108),
		axis = "x",
		width = 12,
		swing = true,
	},
	{
		a = "Space",
		b = "OceanHall",
		at = Vector2.new(560, 170),
		axis = "y",
		width = 12,
		swing = true,
	},
	{
		a = "OceanHall",
		b = "Viking",
		at = Vector2.new(560, 370),
		axis = "y",
		width = 12,
		swing = true,
	},
	{ a = "Cafe", b = "Baths", at = Vector2.new(120, 330), axis = "y", width = 12, swing = true },
	{ a = "Baths", b = "Foyer", at = Vector2.new(230, 413), axis = "x", width = 12, swing = true },
	{
		a = "Foyer",
		b = "Viking",
		at = Vector2.new(440, 418),
		axis = "x",
		width = 12,
		swing = true,
	},
	{
		a = "Baths",
		b = "Caldarium",
		at = Vector2.new(95, 425),
		axis = "x",
		width = 12,
		swing = true,
	},
	-- corridor ends, full corridor width
	{
		a = "Egypt",
		b = "TombTunnel",
		at = Vector2.new(90, 160),
		axis = "y",
		width = 16,
		swing = true,
	},
	{
		a = "TombTunnel",
		b = "Cafe",
		at = Vector2.new(110, 230),
		axis = "y",
		width = 16,
		swing = true,
	},
	{
		a = "DinoHall",
		b = "LongGallery",
		at = Vector2.new(334, 180),
		axis = "y",
		width = 20,
		swing = true,
	},
	{
		a = "LongGallery",
		b = "Foyer",
		at = Vector2.new(385, 380),
		axis = "y",
		width = 20,
		swing = true,
	},
	-- side doors off the Long Gallery
	{
		a = "Cafe",
		b = "LongGallery",
		at = Vector2.new(313, 277),
		axis = "x",
		width = 12,
		swing = true,
	},
	-- one leaf, hung at the south end (its pull is by the fuse box), under the Storeroom's
	-- lintel lining (21.4)
	{
		a = "LongGallery",
		b = "Storeroom",
		at = Vector2.new(355, 275),
		axis = "x",
		width = 12,
		swing = true,
		single = 1,
		height = 21.3,
		-- opens only when you are nearly at it, so nobody inside hears the creak long before you
		-- arrive (the user, 2026-11-25: "should open when someone is a bit closer... so it doesn't
		-- allow someone to be alerted too fast"). The Foyer's doors open 8 studs off plus 0.3 s of
		-- travel (~20 at WalkSpeed 42); this one 3.5 plus 0.1 s (~7.7 moving at full speed)
		nearStuds = 3.5,
		leadSeconds = 0.1,
		-- with so little warning it swung open in 0.2 s and "looks like it teleports" (the user,
		-- 2026-11-25): it never swings faster than this
		fastestSeconds = 0.55,
	},
} :: { Door }

-- the high loop: Dino Hall's balcony (+19) joins Egypt's pyramid top and the Space deck
-- through these openings high in Dino Hall's west and east walls.
MuseumLayout.Openings = {
	{ at = Vector2.new(210, 77), axis = "x", width = 12, bottom = 25, top = 49 },
	{ at = Vector2.new(450, 82), axis = "x", width = 12, bottom = 25, top = 49 },
	-- the Foyer mirror: a window in the south wall onto a mirrored copy of the room (Mirror)
	{ at = Vector2.new(255, 460), axis = "y", width = 14, bottom = 1, top = 15 },
} :: { Opening }

local SLAB = c("#8C8070")

MuseumLayout.Platforms = {
	-- Dino Hall balcony along the north, west and east walls; walk under it (18 studs headroom)
	{ name = "BalconyNorth", box = { 210, 40, 240, 24 }, top = 25, solid = false, color = SLAB },
	{ name = "BalconyWest", box = { 210, 64, 26, 56 }, top = 25, solid = false, color = SLAB },
	{ name = "BalconyEast", box = { 424, 64, 26, 56 }, top = 25, solid = false, color = SLAB },
	{
		name = "PyramidTop",
		box = { 150, 50, 60, 40 },
		top = 25,
		solid = true,
		color = c("#B08A3A"),
	},
	-- the stair landings, in the corners
	{ name = "LandingWest", box = { 210, 154, 26, 26 }, top = 12.5, solid = true, color = SLAB },
	{ name = "LandingEast", box = { 424, 154, 26, 26 }, top = 12.5, solid = true, color = SLAB },
	{ name = "LandingSpace", box = { 614, 50, 26, 26 }, top = 12.5, solid = true, color = SLAB },
	{
		name = "SpaceDeck",
		box = { 450, 50, 110, 50 },
		top = 25,
		solid = false,
		color = c("#3A3460"),
	},
	-- v4 simplified (2026-11-24): one raised floor and a gangplank; the Viking Hall's longhouse floor
	{ name = "ShipDeck", box = { 480, 395, 120, 55 }, top = 6, solid = true, color = c("#8A5A33") },
} :: { Platform }

MuseumLayout.Ramps = {
	-- stairs run along the walls with a TURN (the user, 2026-11-24: "a real staircase has a
	-- turn", "I shouldn't bump into a wall"): the bottom flight comes out of the room toward
	-- the wall, climbs to a landing in the corner (Platforms), turns, and the top flight runs
	-- up along the wall. Halfway is 12.5. Every flight is 13 wide (12 clear).
	{ box = { 236, 154, 36, 26 }, low = 0, high = 12.5, rise = "W" }, -- Dino Hall west, bottom
	{ box = { 210, 120, 26, 34 }, low = 12.5, high = 25, rise = "N" }, -- Dino Hall west, top
	{ box = { 388, 154, 36, 26 }, low = 0, high = 12.5, rise = "E" }, -- Dino Hall east, bottom
	{ box = { 424, 120, 26, 34 }, low = 12.5, high = 25, rise = "N" }, -- Dino Hall east, top
	{ box = { 60, 50, 90, 40 }, low = 0, high = 25, rise = "E" }, -- the pyramid's steps
	{ box = { 614, 76, 26, 36 }, low = 0, high = 12.5, rise = "N" }, -- Space deck, bottom
	{ box = { 560, 50, 54, 26 }, low = 12.5, high = 25, rise = "W" }, -- Space deck, top
	{ box = { 455, 410, 25, 25 }, low = 0, high = 6, rise = "E" }, -- the gangplank
	{ box = { 548, 200, 24, 20 }, low = -4, high = 0, rise = "N" }, -- into the Ocean pit
	{ box = { 548, 320, 24, 20 }, low = -4, high = 0, rise = "S" },
	{ box = { 130, 378, 10, 24 }, low = -3, high = 0, rise = "W" }, -- out of the hot tub
} :: { Ramp }

-- railings on the open edges of the upper level (plan segments), 3 studs tall
MuseumLayout.Rails = {
	{ Vector2.new(236, 64), Vector2.new(424, 64) },
	{ Vector2.new(236, 64), Vector2.new(236, 120) },
	{ Vector2.new(424, 64), Vector2.new(424, 120) },
	{ Vector2.new(150, 90), Vector2.new(210, 90) },
	{ Vector2.new(450, 100), Vector2.new(560, 100) },
	{ Vector2.new(560, 76), Vector2.new(560, 100) }, -- the Space stair lands at y 50-76
}

-- the front doors (closed until sunrise): a marker on the Foyer's south wall, plan units
MuseumLayout.FrontDoors = { at = Vector2.new(335, 460), width = 20 }

-- every spawn (join, reset, Play in Studio) lands in the Foyer at Arrive, not in Monster
-- Delivery's HQ: services/Museum adds the SpawnLocation and turns the HQ's off, and
-- services/Station stops moving new characters to the HQ or their pod (the user, 2026-11-24)
-- Off since 2026-11-25: everyone spawns in the lobby courtyard (config/LobbyLayout.SpawnHere).
MuseumLayout.SpawnHere = false

-- where a traveller arrives in the museum (plan units). The BACK TO LOBBY pad beside it was
-- removed (the user, 2026-11-24: "no longer necessary")
MuseumLayout.Arrive = Vector2.new(335, 410)

-- MODELLED ROOMS (2026-11-24): rooms modelled in Blender (tools/blender/museum_rooms.py) and
-- imported by the user into ServerStorage.Skullduggery.Rooms as a Model named after the room.
-- Each is an interior skin plus props built around the room's centre at floor level; its
-- '<Room>_Anchor' part marks that point. The greybox stays underneath for collision and the
-- outside faces; services/Museum places the model and drops the greybox's stand-in markers.
-- solid: the mesh names (after '<Room>_') that players bump into; everything else is
--   walk-through (wall skin, carpet, ceiling, signs).
-- glass: see-through meshes (display cases, snow globes).
-- signs: lettering on a flat panel the placer lines up with a sign's face. Each face is
--   recorded in museum_rooms.py as the sign is modelled (build() prints this table), in the
--   room's Blender coordinates: at = the face's centre, normal = which way it faces, up = the
--   way up along it (a crooked or tilted sign has a tilted up), size = width and height.
--   lines: the first line is the title, the rest smaller underneath. style picks the colours.
--   (The words used to go on the sign mesh's bounding box, which drifted off tilted signs and
--   overlapped them - the user, 2026-11-24.)
-- the one palette texture every modelled room is coloured from (art/skullduggery/textures/
-- museum_palette.png, uploaded by the user). Set on every room mesh so a room never
-- depends on the copy the importer uploads.
-- Re-uploaded 2026-11-24 after new colours were added (coir, marble, amethyst): new colours only
-- ever go on the END of the palette, so a re-upload never shifts an existing colour.
-- Re-uploaded again 2026-11-24 for the Roman Baths' ten colours (PompeiiRed .. TileRed).
-- Now the texture that came in with Egypt's import (2026-11-24): its four colours (Sand ..
-- Faience) filled the palette's last slots; every earlier swatch is where it was.
MuseumLayout.PaletteTexture = "rbxassetid://138974986179618"

-- ROOM LAMPS GIVE NO LIGHT (the user, 2026-12-07: the warm light that "floods in later"): Roblox
-- switches point and surface lights on seconds after you arrive, so every room first showed cool
-- and even, then washed warm. The rooms are lit by the Lighting look alone; a lamp is its glowing
-- shade and, for "Glow" lights, its halo (services/Museum.dress). A light's range and brightness
-- below are no longer read.

-- lights: the room's lamps, in the room's Blender coordinates (x east, y north, z up, from the
--   room centre at floor level; museum_rooms.py puts each lamp there). "Point" is a lamp,
--   "Moon" a cold wash down from the ceiling (a SurfaceLight on a size x by y panel). "Glow"
--   is a lit shade's soft warm halo (size = {across, in studs}) with a faint short warm light
--   that washes the wall around it.
export type RoomLight = {
	kind: "Point" | "Moon" | "Glow",
	at: { number },
	range: number,
	brightness: number,
	size: { number }?,
}

export type RoomSign = {
	lines: { string },
	at: { number },
	normal: { number },
	up: { number },
	size: { number },
	style: "card" | "brass" | "velvet" | "paper",
}

-- Every room's ceiling mesh is in its `solid` list (2026-11-25): the greybox ceilings above the
-- modelled rooms mostly don't collide where they are hidden, so a skeleton standing on a cupboard
-- or a shelf jumped its head up through the roof (the user: "my head can actually pass the
-- roof"). The ceiling mesh itself stops it, at the surface you see (beams and pipes included).
export type ModelledRoom = {
	-- a corridor's model has no room box to sit on: its anchor goes here (plan units, at floor
	-- level). Rooms leave it out and sit on their box's centre.
	anchor: Vector2?,
	solid: { string },
	glass: { string }?,
	glow: { string }?, -- lamp shades: Neon in ShadeColor, so they read as lit
	water: { string }?, -- see-through water
	lights: { RoomLight }?,
	signs: { [string]: RoomSign }?,
	-- invisible boxes the torch's light stops on (TorchShaft), in Blender (x, y, z) from the room
	-- centre like lights; `tilt` turns one about the room's x axis, `roll` about its y axis
	-- (degrees, Blender's sense: the Ocean Hall's vault slopes across the room).
	-- A modelled room's meshes are walk-through and unqueryable, so without these the shaft ran
	-- on through the roof timbers to the hidden greybox ceiling behind them
	lightStops: { { at: { number }, size: { number }, tilt: number?, roll: number? } }?,
	-- greybox parts the model draws itself, by name ("Platform_SpaceDeck", "Rail", "Step"):
	-- hidden (still colliding) wherever their middle is inside the room (services/Museum)
	hides: { string }?,
	-- eyes that glow when a torch shines on them (controllers/GlowEyes): balls of `size` studs
	-- across, centred `at` in Blender (x, y, z) like lightStops, deep in an eye socket
	glowEyes: { { at: { number }, size: number } }?,
}

MuseumLayout.Modelled = {
	Foyer = {
		solid = {
			"TicketDesk",
			"GiftShop",
			"PostcardRack",
			"Decor",
			"Ropes",
			"Solid",
			"SignStand",
			"Ceiling",
		},
		glass = { "Glass" },
		glow = { "LampGlow" },
		lights = {
			-- the brass wall lamps give no light: their shades glow instead (the "LampGlow" mesh),
			-- so they look like the source while the moon and the room's other lamps do the
			-- lighting (the user, 2026-11-24: "just tint them")
			-- the banker's lamps on the ticket desk and the gift counter
			{ kind = "Point", at = { -29, 6.8, 5.5 }, range = 12, brightness = 1.8 },
			{ kind = "Point", at = { 41.5, 11.8, 5.5 }, range = 12, brightness = 1.8 },
			-- the ring chandelier over the spawn rug
			{ kind = "Point", at = { 0, 5, 23.5 }, range = 30, brightness = 1.1 },
			-- WARM GLOW (the user, 2026-11-24: "a warm, soft glow coming from the lamps in the
			-- foyer, a very soft glow vibe, very warm"): a halo round each lit shade and a faint
			-- warm wash on the wall behind it. Each shade's centre, from museum_rooms.py:
			-- wall_lamp puts it at (x, y + face * (out + 1.2), 15.6 + 1.75).
			{
				kind = "Glow",
				at = { -21, -17.8, 17.35 },
				range = 10,
				brightness = 0.8,
				size = { 4 },
			},
			{
				kind = "Glow",
				at = { 21, -17.8, 17.35 },
				range = 10,
				brightness = 0.8,
				size = { 4 },
			},
			{
				kind = "Glow",
				at = { -30, 17.3, 17.35 },
				range = 10,
				brightness = 0.8,
				size = { 4 },
			},
			{
				kind = "Glow",
				at = { -12, 17.3, 17.35 },
				range = 10,
				brightness = 0.8,
				size = { 4 },
			},
			{
				kind = "Glow",
				at = { 45, 17.8, 17.35 },
				range = 10,
				brightness = 0.8,
				size = { 4 },
			},
			-- the chandelier's ring of six shades, as one wide halo
			{ kind = "Glow", at = { 0, 5, 24.9 }, range = 0, brightness = 0, size = { 9 } },
			-- the banker's lamps' shades
			{ kind = "Glow", at = { -29, 6.8, 5.6 }, range = 0, brightness = 0, size = { 2.2 } },
			{ kind = "Glow", at = { 41.5, 11.8, 5.6 }, range = 0, brightness = 0, size = { 2.2 } },
			-- moonlight from the ceiling, three panels across the room
			{
				kind = "Moon",
				at = { -35, 0, 25.2 },
				range = 28,
				brightness = 1.4,
				size = { 30, 36 },
			},
			{ kind = "Moon", at = { 0, 0, 25.2 }, range = 28, brightness = 1.4, size = { 30, 36 } },
			{
				kind = "Moon",
				at = { 35, 0, 25.2 },
				range = 28,
				brightness = 1.4,
				size = { 30, 36 },
			},
		},
		-- from museum_rooms.py's build("Foyer") printout (2026-11-24)
		signs = {
			ClosedSign = {
				lines = { "MUSEUM CLOSED", "OPENS AT SUNRISE" },
				at = { 7.5, -12.372, 4.923 },
				normal = { 0.0, 0.9781, 0.2079 },
				up = { 0.0, -0.2079, 0.9781 },
				size = { 3.5, 2.2 },
				style = "card",
			},
			-- the founders' name plaques: an homage to hear / speak / see no evil, the first
			-- clue of the cross-map mystery (the user, 2026-11-24; what it unlocks is open)
			FounderHear = {
				lines = { "HEAR" },
				at = { -39, 18.8, 8.6 },
				normal = { 0, -1, 0 },
				up = { 0, 0, 1 },
				size = { 2.6, 0.7 },
				style = "brass",
			},
			FounderSpeak = {
				lines = { "SPEAK" },
				at = { -21, 18.8, 8.6 },
				normal = { 0, -1, 0 },
				up = { 0, 0, 1 },
				size = { 2.6, 0.7 },
				style = "brass",
			},
			FounderSee = {
				lines = { "SEE" },
				at = { -3, 18.8, 8.6 },
				normal = { 0, -1, 0 },
				up = { 0, 0, 1 },
				size = { 2.6, 0.7 },
				style = "brass",
			},
			Plaque = {
				lines = { "THE BONE MUSEUM" },
				at = { 0, -18.265, 17.85 },
				normal = { 0, 1, 0 },
				up = { 0, 0, 1 },
				size = { 9.6, 0.85 },
				style = "brass",
			},
			TicketSign = {
				lines = { "TICKETS" },
				at = { -30, 6.94, 9.0 },
				normal = { 0, -1, 0 },
				up = { 0, 0, 1 },
				size = { 3.5, 1.0 },
				style = "velvet",
			},
			GeodeCard = {
				lines = { "GEODES" },
				at = { 36, 5.74, 1.4 },
				normal = { 0, -1, 0 },
				up = { 0, 0, 1 },
				size = { 1.6, 0.6 },
				style = "paper",
			},
			WonkySignS = {
				lines = { "GIFT SHOP" },
				at = { 30, -1.36, 21.5 },
				normal = { 0, -1, 0 },
				up = { 0.1392, 0, 0.9903 },
				size = { 8.6, 1.6 },
				style = "velvet",
			},
			WonkySignN = {
				lines = { "GIFT SHOP" },
				at = { 30, -0.64, 21.5 },
				normal = { 0, 1, 0 },
				up = { 0.1392, 0, 0.9903 },
				size = { 8.6, 1.6 },
				style = "velvet",
			},
			FounderPlaque = {
				lines = { "THE FOUNDER" },
				at = { -46.24, 13.5, 4.3 },
				normal = { 1, 0, 0 },
				up = { 0, 0, 1 },
				size = { 1.9, 0.5 },
				style = "brass",
			},
		},
	},
	-- the Roman Baths (museum_rooms.py build_baths, 2026-11-24)
	Baths = {
		solid = { "Columns", "Fountain", "Solid", "CaldariumProps", "Ropes", "Vault" },
		glass = { "Glass" },
		glow = { "LampGlow" },
		water = { "Water" },
		lights = {
			-- the bronze wall lamps' shades, from the LampGlow mesh: three on the north wall,
			-- two on the south, two in the Caldarium
			{
				kind = "Glow",
				at = { -29, 27.9, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{ kind = "Glow", at = { 7, 27.9, 15.55 }, range = 10, brightness = 0.8, size = { 3 } },
			{ kind = "Glow", at = { 34, 27.9, 15.55 }, range = 10, brightness = 0.8, size = { 3 } },
			{
				kind = "Glow",
				at = { 7.5, -27.9, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { 34.5, -27.9, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { -40.4, -4.45, 13.75 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { -33.75, -28.05, 13.75 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			-- moonlight down through the skylight along the vault's crown, faint: at the Foyer's 1.4
			-- the pale columns and the Caldarium's front glared ("too bright", the user, 2026-11-24); at 0.55 the middle
			-- under the skylight was still lighter than the rest ("tuck in here at the center a bit")
			{
				kind = "Moon",
				at = { -30, 0, 33.5 },
				range = 38,
				brightness = 0.3,
				size = { 28, 6 },
			},
			{ kind = "Moon", at = { 0, 0, 33.5 }, range = 38, brightness = 0.3, size = { 28, 6 } },
			{
				kind = "Moon",
				at = { 30, 0, 33.5 },
				range = 38,
				brightness = 0.3,
				size = { 28, 6 },
			},
		},
		-- from museum_rooms.py's build("Baths") printout (2026-11-24)
		signs = {
			CaldariumSign = {
				lines = { "CALDARIUM" },
				at = { -18.58, -17.5, 25.25 },
				normal = { 1, 0, 0 },
				up = { 0, 0, 1 },
				size = { 10.4, 1.4 },
				style = "brass",
			},
			KitCard = {
				lines = { "BATH KIT", "OIL FLASK, SCRAPERS, COINS" },
				at = { 15.5, 25.248, 3.324 },
				normal = { 0, -0.5736, 0.8192 },
				up = { 0, 0.8192, 0.5736 },
				size = { 2.3, 1.4 },
				style = "card",
			},
			HypocaustCard = {
				lines = { "HYPOCAUST", "HOW ROMAN FLOORS WERE HEATED" },
				at = { 24.754, -19.377, 3.324 },
				normal = { -0.5111, 0.2604, 0.8192 },
				up = { 0.7299, -0.3719, 0.5736 },
				size = { 2.3, 1.4 },
				style = "card",
			},
			BathCard = {
				lines = { "THE GREAT BATH", "STEPS DOWN, MIND THE WATER" },
				at = { -6.552, 4.0, 3.324 },
				normal = { -0.5736, 0, 0.8192 },
				up = { 0.8192, 0, 0.5736 },
				size = { 2.3, 1.4 },
				style = "card",
			},
			MosaicCard = {
				lines = { "MEMENTO MORI", "FLOOR MOSAIC, 1ST CENTURY" },
				at = { -15.0, 9.248, 3.324 },
				normal = { 0, -0.5736, 0.8192 },
				up = { 0, 0.8192, 0.5736 },
				size = { 2.3, 1.4 },
				style = "card",
			},
		},
	},
	-- the Viking Hall (2026-11-24), museum_rooms.py build("Viking")
	Viking = {
		solid = { "Solid", "Ropes", "Roof" },
		-- the roof: tie beams, king posts, the wall posts, the ridge and the two boarded slopes;
		-- the platform, steps and walls
		lightStops = {
			-- the platform's planks (top 6.2) and the eight gangplank steps
			{ at = { 0, -1.25, 6.1 }, size = { 60, 27.5, 0.2 } },
			{ at = { -41.7188, -1.25, 0.1875 }, size = { 1.5625, 12.5, 0.375 } },
			{ at = { -40.1562, -1.25, 0.5625 }, size = { 1.5625, 12.5, 1.125 } },
			{ at = { -38.5938, -1.25, 0.9375 }, size = { 1.5625, 12.5, 1.875 } },
			{ at = { -37.0312, -1.25, 1.3125 }, size = { 1.5625, 12.5, 2.625 } },
			{ at = { -35.4688, -1.25, 1.6875 }, size = { 1.5625, 12.5, 3.375 } },
			{ at = { -33.9062, -1.25, 2.0625 }, size = { 1.5625, 12.5, 4.125 } },
			{ at = { -32.3438, -1.25, 2.4375 }, size = { 1.5625, 12.5, 4.875 } },
			{ at = { -30.7812, -1.25, 2.8125 }, size = { 1.5625, 12.5, 5.625 } },
			-- the walls, at the battens' fronts (0.55 in), leaving the doorways open
			{ at = { -22.75, 24.2, 15 }, size = { 53.5, 0.5, 30 } },
			{ at = { 32.75, 24.2, 15 }, size = { 33.5, 0.5, 30 } },
			{ at = { 10, 24.2, 27 }, size = { 12, 0.5, 6 } },
			{ at = { 0, -24.2, 15 }, size = { 99, 0.5, 30 } },
			{ at = { -49.2, -14.75, 15 }, size = { 0.5, 19.5, 30 } },
			{ at = { -49.2, 15.75, 15 }, size = { 0.5, 17.5, 30 } },
			{ at = { -49.2, 1, 27 }, size = { 0.5, 12, 6 } },
			{ at = { 49.2, 0, 15 }, size = { 0.5, 49, 30 } },
			{ at = { -42, 0, 30.55 }, size = { 1.2, 48.8, 1.1 } },
			{ at = { -42, 0, 34.75 }, size = { 0.8, 0.8, 7.3 } },
			{ at = { -42, 23.9, 15 }, size = { 1.2, 1.1, 30 } },
			{ at = { -42, -23.9, 15 }, size = { 1.2, 1.1, 30 } },
			{ at = { -21, 0, 30.55 }, size = { 1.2, 48.8, 1.1 } },
			{ at = { -21, 0, 34.75 }, size = { 0.8, 0.8, 7.3 } },
			{ at = { -21, 23.9, 15 }, size = { 1.2, 1.1, 30 } },
			{ at = { -21, -23.9, 15 }, size = { 1.2, 1.1, 30 } },
			{ at = { 0, 0, 30.55 }, size = { 1.2, 48.8, 1.1 } },
			{ at = { 0, 0, 34.75 }, size = { 0.8, 0.8, 7.3 } },
			{ at = { 0, 23.9, 15 }, size = { 1.2, 1.1, 30 } },
			{ at = { 0, -23.9, 15 }, size = { 1.2, 1.1, 30 } },
			{ at = { 21, 0, 30.55 }, size = { 1.2, 48.8, 1.1 } },
			{ at = { 21, 0, 34.75 }, size = { 0.8, 0.8, 7.3 } },
			{ at = { 21, 23.9, 15 }, size = { 1.2, 1.1, 30 } },
			{ at = { 21, -23.9, 15 }, size = { 1.2, 1.1, 30 } },
			{ at = { 42, 0, 30.55 }, size = { 1.2, 48.8, 1.1 } },
			{ at = { 42, 0, 34.75 }, size = { 0.8, 0.8, 7.3 } },
			{ at = { 42, 23.9, 15 }, size = { 1.2, 1.1, 30 } },
			{ at = { 42, -23.9, 15 }, size = { 1.2, 1.1, 30 } },
			{ at = { 0, 0, 38.9 }, size = { 99, 0.9, 1 } },
			{ at = { 0, 12.29, 34.92 }, size = { 99, 26.2, 0.25 }, tilt = -20.58 },
			{ at = { 0, -12.29, 34.92 }, size = { 99, 26.2, 0.25 }, tilt = 20.58 },
		},
		glass = { "Glass" },
		glow = { "LampGlow" },
		lights = {
			-- the brass wall lamps' shades: five along each long wall
			{
				kind = "Glow",
				at = { -46.5, 22.7, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { -31.5, 22.7, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { -10.5, 22.7, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { 31.5, 22.7, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { 46.5, 22.7, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { -46.5, -22.7, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { -31.5, -22.7, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { -10.5, -22.7, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { 31.5, -22.7, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { 46.5, -22.7, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			-- moonlight down through the smoke hole over the hearth, faint like the Baths' skylight
			{
				kind = "Moon",
				at = { -3, 0, 39.3 },
				range = 38,
				brightness = 0.3,
				size = { 7, 4.5 },
			},
		},
		signs = {
			LonghouseCard = {
				lines = { "THE LONGHOUSE", "A WHOLE FAMILY SLEPT HERE" },
				at = { -27.552, -11.5, 9.324 },
				normal = { -0.5736, 0, 0.8192 },
				up = { 0.8192, 0, 0.5736 },
				size = { 2.3, 1.4 },
				style = "card",
			},
			ProwCard = {
				lines = { "DRAGON PROW", "FOUND IN A BOG, STILL CROSS" },
				at = { 33.948, -7.5, 3.324 },
				normal = { -0.5736, 0, 0.8192 },
				up = { 0.8192, 0, 0.5736 },
				size = { 2.3, 1.4 },
				style = "card",
			},
			RuneCard = {
				lines = { "RUNE STONE", "IT SAYS: ULF WAS HERE" },
				at = { 35.955, 13.474, 3.324 },
				normal = { -0.4967, -0.2868, 0.8192 },
				up = { 0.7094, 0.4096, 0.5736 },
				size = { 2.3, 1.4 },
				style = "card",
			},
			GraveCard = {
				lines = { "WARRIOR GRAVE", "HE WAS FACING THE OTHER WAY" },
				at = { -40.9, -16.848, 3.324 },
				normal = { 0, 0.5736, 0.8192 },
				up = { 0, -0.8192, 0.5736 },
				size = { 2.3, 1.4 },
				style = "card",
			},
			WeaponsCard = {
				lines = { "SWORD, AXES, SPEAR", "SHARPER THAN THEY LOOK" },
				at = { -33.6, 21.148, 3.324 },
				normal = { 0, -0.5736, 0.8192 },
				up = { 0, 0.8192, 0.5736 },
				size = { 2.3, 1.4 },
				style = "card",
			},
			HornsCard = {
				lines = { "THE TRUTH ABOUT HORNS", "VIKINGS NEVER WORE THEM" },
				at = { 21.8, 20.948, 3.324 },
				normal = { 0, -0.5736, 0.8192 },
				up = { 0, 0.8192, 0.5736 },
				size = { 2.3, 1.4 },
				style = "card",
			},
			HoardCard = {
				lines = { "SILVER HOARD", "BURIED, NEVER FETCHED" },
				at = { 38.048, -17.5, 3.324 },
				normal = { -0.5736, 0, 0.8192 },
				up = { 0.8192, 0, 0.5736 },
				size = { 2.3, 1.4 },
				style = "card",
			},
			MapPlaque = {
				lines = { "VIKING VOYAGES" },
				at = { -48.58, 15.5, 3.6 },
				normal = { 1, 0, 0 },
				up = { 0, 0, 1 },
				size = { 4.8, 0.85 },
				style = "card",
			},
		},
	},
	-- the Ocean Hall (2026-11-24), museum_rooms.py build("OceanHall")
	OceanHall = {
		solid = { "Solid", "Glass", "Ropes", "Roof" }, -- the tank and case glass is solid: you can't walk into it
		glass = { "Glass" },
		glow = { "LampGlow" },
		water = { "Water" },
		lightStops = {
			-- the walls, half a stud in (in front of the plaster, tiles and frieze), doorways open
			{ at = { -22.75, 49.25, 19 }, size = { 33.5, 0.5, 38 } },
			{ at = { 22.75, 49.25, 19 }, size = { 33.5, 0.5, 38 } },
			{ at = { 0, 49.25, 31 }, size = { 12, 0.5, 14 } },
			{ at = { -22.75, -49.25, 19 }, size = { 33.5, 0.5, 38 } },
			{ at = { 22.75, -49.25, 19 }, size = { 33.5, 0.5, 38 } },
			{ at = { 0, -49.25, 31 }, size = { 12, 0.5, 14 } },
			{ at = { 39.25, 0, 13.5 }, size = { 0.5, 99, 27 } },
			{ at = { -39.25, 0, 13.5 }, size = { 0.5, 99, 27 } },
			-- the floors: the walkway's tiles and thresholds, the kerb round the pit, the pit's
			-- floor (without them the disc was lifted to the room's highest floor, 4 over the pit)
			{ at = { 0, 42.7, 0.1 }, size = { 79, 13.6, 0.2 } },
			{ at = { 0, -42.7, 0.1 }, size = { 79, 13.6, 0.2 } },
			{ at = { -33.95, 0, 0.1 }, size = { 11.1, 71.8, 0.2 } },
			{ at = { 33.95, 0, 0.1 }, size = { 11.1, 71.8, 0.2 } },
			{ at = { 0, 35.45, 0.1 }, size = { 12, 0.9, 0.2 } },
			{ at = { 0, -35.45, 0.1 }, size = { 12, 0.9, 0.2 } },
			{ at = { 27.7, 0, 0.19 }, size = { 1.4, 71.8, 0.2 } },
			{ at = { -27.7, 0, 0.19 }, size = { 1.4, 71.8, 0.2 } },
			{ at = { -16.75, 35.2, 0.19 }, size = { 21.5, 1.4, 0.2 } },
			{ at = { 16.75, 35.2, 0.19 }, size = { 21.5, 1.4, 0.2 } },
			{ at = { -16.75, -35.2, 0.19 }, size = { 21.5, 1.4, 0.2 } },
			{ at = { 16.75, -35.2, 0.19 }, size = { 21.5, 1.4, 0.2 } },
			{ at = { 0, 0, -3.86 }, size = { 54.4, 69.4, 0.2 } },
			-- the pit's tiled walls (the steps' openings left out) and the steps down to it
			{ at = { 27.45, 0, -1.95 }, size = { 0.5, 70, 3.9 } },
			{ at = { -16.75, 34.75, -1.95 }, size = { 21.5, 0.5, 3.9 } },
			{ at = { 16.75, 34.75, -1.95 }, size = { 21.5, 0.5, 3.9 } },
			{ at = { -27.45, 0, -1.95 }, size = { 0.5, 70, 3.9 } },
			{ at = { -16.75, -34.75, -1.95 }, size = { 21.5, 0.5, 3.9 } },
			{ at = { 16.75, -34.75, -1.95 }, size = { 21.5, 0.5, 3.9 } },
			{ at = { 0, 25.625, -3.825 }, size = { 12, 1.25, 0.15 } },
			{ at = { 0, 26.875, -3.575 }, size = { 12, 1.25, 0.65 } },
			{ at = { 0, 28.125, -3.325 }, size = { 12, 1.25, 1.15 } },
			{ at = { 0, 29.375, -3.075 }, size = { 12, 1.25, 1.65 } },
			{ at = { 0, 30.625, -2.825 }, size = { 12, 1.25, 2.15 } },
			{ at = { 0, 31.875, -2.575 }, size = { 12, 1.25, 2.65 } },
			{ at = { 0, 33.125, -2.325 }, size = { 12, 1.25, 3.15 } },
			{ at = { 0, 34.375, -2.075 }, size = { 12, 1.25, 3.65 } },
			{ at = { 0, -25.625, -3.825 }, size = { 12, 1.25, 0.15 } },
			{ at = { 0, -26.875, -3.575 }, size = { 12, 1.25, 0.65 } },
			{ at = { 0, -28.125, -3.325 }, size = { 12, 1.25, 1.15 } },
			{ at = { 0, -29.375, -3.075 }, size = { 12, 1.25, 1.65 } },
			{ at = { 0, -30.625, -2.825 }, size = { 12, 1.25, 2.15 } },
			{ at = { 0, -31.875, -2.575 }, size = { 12, 1.25, 2.65 } },
			{ at = { 0, -33.125, -2.325 }, size = { 12, 1.25, 3.15 } },
			{ at = { 0, -34.375, -2.075 }, size = { 12, 1.25, 3.65 } },
			-- the vault: twelve boarded slopes a side (turned about the room's y axis), the lantern
			{ at = { -38.452, 0, 27.181 }, size = { 2.903, 99, 0.25 }, roll = -25.285 },
			{ at = { -35.824, 0, 28.412 }, size = { 2.894, 99, 0.25 }, roll = -24.905 },
			{ at = { -33.191, 0, 29.613 }, size = { 2.877, 99, 0.25 }, roll = -24.145 },
			{ at = { -30.555, 0, 30.763 }, size = { 2.852, 99, 0.25 }, roll = -23.005 },
			{ at = { -27.915, 0, 31.844 }, size = { 2.821, 99, 0.25 }, roll = -21.485 },
			{ at = { -25.27, 0, 32.834 }, size = { 2.786, 99, 0.25 }, roll = -19.591 },
			{ at = { -22.622, 0, 33.719 }, size = { 2.75, 99, 0.25 }, roll = -17.335 },
			{ at = { -19.97, 0, 34.482 }, size = { 2.714, 99, 0.25 }, roll = -14.735 },
			{ at = { -17.315, 0, 35.109 }, size = { 2.682, 99, 0.25 }, roll = -11.826 },
			{ at = { -14.656, 0, 35.59 }, size = { 2.655, 99, 0.25 }, roll = -8.652 },
			{ at = { -11.995, 0, 35.915 }, size = { 2.636, 99, 0.25 }, roll = -5.277 },
			{ at = { -9.332, 0, 36.079 }, size = { 2.626, 99, 0.25 }, roll = -1.773 },
			{ at = { 38.452, 0, 27.181 }, size = { 2.903, 99, 0.25 }, roll = -154.715 },
			{ at = { 35.824, 0, 28.412 }, size = { 2.894, 99, 0.25 }, roll = -155.095 },
			{ at = { 33.191, 0, 29.613 }, size = { 2.877, 99, 0.25 }, roll = -155.855 },
			{ at = { 30.555, 0, 30.763 }, size = { 2.852, 99, 0.25 }, roll = -156.995 },
			{ at = { 27.915, 0, 31.844 }, size = { 2.821, 99, 0.25 }, roll = -158.515 },
			{ at = { 25.27, 0, 32.834 }, size = { 2.786, 99, 0.25 }, roll = -160.409 },
			{ at = { 22.622, 0, 33.719 }, size = { 2.75, 99, 0.25 }, roll = -162.665 },
			{ at = { 19.97, 0, 34.482 }, size = { 2.714, 99, 0.25 }, roll = -165.265 },
			{ at = { 17.315, 0, 35.109 }, size = { 2.682, 99, 0.25 }, roll = -168.174 },
			{ at = { 14.656, 0, 35.59 }, size = { 2.655, 99, 0.25 }, roll = -171.348 },
			{ at = { 11.995, 0, 35.915 }, size = { 2.636, 99, 0.25 }, roll = -174.723 },
			{ at = { 9.332, 0, 36.079 }, size = { 2.626, 99, 0.25 }, roll = -178.227 },
			{ at = { -8, 0, 36.6 }, size = { 0.1, 99, 1.5 } },
			{ at = { 8, 0, 36.6 }, size = { 0.1, 99, 1.5 } },
			{ at = { 0, 0, 37.75 }, size = { 16, 99, 0.1 } },
		},
		lights = {
			-- the brass wall lamps' shades: four on each wall
			{
				kind = "Glow",
				at = { -32, 47.85, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { -32, -47.85, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { -14, 47.85, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { -14, -47.85, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { 14, 47.85, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { 14, -47.85, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { 32, 47.85, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { 32, -47.85, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { 37.85, -45.5, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { -37.85, -45.5, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { 37.85, -33, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { -37.85, -33, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { 37.85, 33, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { -37.85, 33, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { 37.85, 45.5, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { -37.85, 45.5, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			-- moonlight down through the lantern's glass, faint like the other rooms' skylights
			{ kind = "Moon", at = { 0, 0, 37.5 }, range = 42, brightness = 0.3, size = { 15, 96 } },
			-- each tank lit from under its hood, cold like water, and the reef tank from above. The wall
			-- tanks' lamps are 8.5 over the sand, so they burn brighter and reach further (at 1.2 and 9 the
			-- tanks were black in Play, 2026-11-24)
			{
				kind = "Moon",
				at = { -37.5, 16.5, 11.4 },
				range = 13,
				brightness = 3,
				size = { 2.6, 13 },
			},
			{
				kind = "Moon",
				at = { -37.5, -16.5, 11.4 },
				range = 13,
				brightness = 3,
				size = { 2.6, 13 },
			},
			{
				kind = "Moon",
				at = { 37.5, 16.5, 11.4 },
				range = 13,
				brightness = 3,
				size = { 2.6, 13 },
			},
			{
				kind = "Moon",
				at = { 37.5, -16.5, 11.4 },
				range = 13,
				brightness = 3,
				size = { 2.6, 13 },
			},
			{ kind = "Moon", at = { 0, 0, 4.8 }, range = 10, brightness = 1.2, size = { 8, 8 } },
		},
		signs = {
			KelpCard = {
				lines = { "KELP FOREST" },
				at = { -35.56, 16.5, 12.3 },
				normal = { 1, 0, 0 },
				up = { 0, 0, 1 },
				size = { 5, 0.45 },
				style = "card",
			},
			CoralCard = {
				lines = { "CORAL GARDEN" },
				at = { -35.56, -16.5, 12.3 },
				normal = { 1, 0, 0 },
				up = { 0, 0, 1 },
				size = { 5, 0.45 },
				style = "card",
			},
			DeepCard = {
				lines = { "THE DEEP" },
				at = { 35.56, 16.5, 12.3 },
				normal = { -1, 0, 0 },
				up = { 0, 0, 1 },
				size = { 5, 0.45 },
				style = "card",
			},
			JellyCard = {
				lines = { "MOON JELLIES" },
				at = { 35.56, -16.5, 12.3 },
				normal = { -1, 0, 0 },
				up = { 0, 0, 1 },
				size = { 5, 0.45 },
				style = "card",
			},
			SuitCard = {
				lines = { "DIVING SUIT", "NOBODY IS INSIDE. PROBABLY." },
				at = { 34.348, -5.2, 3.324 },
				normal = { -0.5736, 0, 0.8192 },
				up = { 0.8192, 0, 0.5736 },
				size = { 2.3, 1.4 },
				style = "card",
			},
			DepthPlaque = {
				lines = { "HOW DEEP IS THE OCEAN" },
				at = { -38.86, 0, 3.55 },
				normal = { 1, 0, 0 },
				up = { 0, 0, 1 },
				size = { 5.9, 0.85 },
				style = "card",
			},
			JawCard = {
				lines = { "MEGALODON JAW", "SMILE FOR THE CAMERA" },
				at = { -30.5, 45.948, 3.324 },
				normal = { 0, -0.5736, 0.8192 },
				up = { 0, 0.8192, 0.5736 },
				size = { 2.3, 1.4 },
				style = "card",
			},
			FishCard = {
				lines = { "COELACANTH", "EXTINCT, THEN SUDDENLY NOT" },
				at = { 30.5, 45.948, 3.324 },
				normal = { 0, -0.5736, 0.8192 },
				up = { 0, 0.8192, 0.5736 },
				size = { 2.3, 1.4 },
				style = "card",
			},
			ShellCard = {
				lines = { "SHELLS OF THE SEVEN SEAS", "PLEASE DO NOT LISTEN TO THEM" },
				at = { -30.5, -45.948, 3.324 },
				normal = { 0, 0.5736, 0.8192 },
				up = { 0, -0.8192, 0.5736 },
				size = { 2.3, 1.4 },
				style = "card",
			},
			TuskCard = {
				lines = { "NARWHAL TUSK", "IT IS A TOOTH. REALLY." },
				at = { 31.5, -45.948, 3.324 },
				normal = { 0, 0.5736, 0.8192 },
				up = { 0, -0.8192, 0.5736 },
				size = { 2.3, 1.4 },
				style = "card",
			},
			ReefCard = {
				lines = { "CORAL REEF", "PLEASE DO NOT TAP THE GLASS" },
				at = { 0, -7.652, -0.676 },
				normal = { 0, -0.5736, 0.8192 },
				up = { 0, 0.8192, 0.5736 },
				size = { 2.3, 1.4 },
				style = "card",
			},
			BellCard = {
				lines = { "DIVING BELL, 1890", "ROOM FOR TWO. AIR FOR ONE." },
				at = { -15, 11.948, -0.676 },
				normal = { 0, -0.5736, 0.8192 },
				up = { 0, 0.8192, 0.5736 },
				size = { 2.3, 1.4 },
				style = "card",
			},
			ClamCard = {
				lines = { "GIANT CLAM", "HAS NEVER EATEN A DIVER" },
				at = { 15, -12.548, -0.676 },
				normal = { 0, 0.5736, 0.8192 },
				up = { 0, -0.8192, 0.5736 },
				size = { 2.3, 1.4 },
				style = "card",
			},
			WhaleCard = {
				lines = { "BLUE WHALE", "BIGGER THAN ANY DINOSAUR" },
				at = { 9, -22.552, -0.676 },
				normal = { 0, -0.5736, 0.8192 },
				up = { 0, 0.8192, 0.5736 },
				size = { 2.3, 1.4 },
				style = "card",
			},
		},
	},
	-- THE SPACE ROOM (2026-11-24): an old observatory hall with the space race on its floor
	-- (tools/blender/museum_rooms.py build_space). The deck, landing, deck rails and stair steps are
	-- modelled, so the greybox ones are hidden (they still collide)
	Space = {
		-- the jar and case glass is solid: you can't walk into it; the stair and deck rails too
		-- (the user, 2026-11-25: "I'm phasing through them")
		solid = { "Solid", "Glass", "Ropes", "Vault", "Rails" },
		glass = { "Glass" },
		glow = { "LampGlow" }, -- the wall lamps' shades, the desk lamp and the orrery's sun
		water = { "Water" },
		hides = { "Platform_SpaceDeck", "Platform_LandingSpace", "Rail", "Step" },
		-- the walls (doorways open), the floor and the moon's dust, the deck's top, girders and
		-- underside, every step and the landing, the vault's boarded slopes (tilted about x), the slit
		lightStops = {
			{ at = { 0, 29.325, 19.2 }, size = { 94, 0.35, 38.4 } },
			{ at = { -22.75, -29.325, 19.2 }, size = { 48.5, 0.35, 38.4 } },
			{ at = { 30.25, -29.325, 19.2 }, size = { 33.5, 0.35, 38.4 } },
			{ at = { 7.5, -29.325, 31.2 }, size = { 12, 0.35, 14.4 } },
			{ at = { -46.825, -17.25, 25 }, size = { 0.35, 24.5, 50 } },
			{ at = { -46.825, 1, 37 }, size = { 0.35, 12, 26 } },
			{ at = { -46.825, 7.5, 25 }, size = { 0.35, 1, 50 } },
			{ at = { -46.825, 14, 12.5 }, size = { 0.35, 12, 25 } },
			{ at = { -46.825, 14, 41.7 }, size = { 0.35, 12, 16.6 } },
			{ at = { -46.825, 24.75, 25 }, size = { 0.35, 9.5, 50 } },
			{ at = { 46.825, 0, 25 }, size = { 0.35, 59, 50 } },
			{ at = { 0, -28.675, 39.071 }, size = { 94, 2.496, 0.2 }, tilt = 29.783 },
			{ at = { 0, -26.505, 40.303 }, size = { 94, 2.486, 0.2 }, tilt = 29.358 },
			{ at = { 0, -24.332, 41.504 }, size = { 94, 2.466, 0.2 }, tilt = 28.506 },
			{ at = { 0, -22.155, 42.655 }, size = { 94, 2.437, 0.2 }, tilt = 27.221 },
			{ at = { 0, -19.974, 43.736 }, size = { 94, 2.4, 0.2 }, tilt = 25.495 },
			{ at = { 0, -17.789, 44.728 }, size = { 94, 2.36, 0.2 }, tilt = 23.326 },
			{ at = { 0, -15.601, 45.614 }, size = { 94, 2.316, 0.2 }, tilt = 20.715 },
			{ at = { 0, -13.408, 46.378 }, size = { 94, 2.274, 0.2 }, tilt = 17.674 },
			{ at = { 0, -11.211, 47.006 }, size = { 94, 2.235, 0.2 }, tilt = 14.234 },
			{ at = { 0, -9.011, 47.488 }, size = { 94, 2.203, 0.2 }, tilt = 10.446 },
			{ at = { 0, -6.808, 47.814 }, size = { 94, 2.18, 0.2 }, tilt = 6.384 },
			{ at = { 0, -4.603, 47.979 }, size = { 94, 2.168, 0.2 }, tilt = 2.148 },
			{ at = { 0, 28.675, 39.071 }, size = { 94, 2.496, 0.2 }, tilt = 150.217 },
			{ at = { 0, 26.505, 40.303 }, size = { 94, 2.486, 0.2 }, tilt = 150.642 },
			{ at = { 0, 24.332, 41.504 }, size = { 94, 2.466, 0.2 }, tilt = 151.494 },
			{ at = { 0, 22.155, 42.655 }, size = { 94, 2.437, 0.2 }, tilt = 152.779 },
			{ at = { 0, 19.974, 43.736 }, size = { 94, 2.4, 0.2 }, tilt = 154.505 },
			{ at = { 0, 17.789, 44.728 }, size = { 94, 2.36, 0.2 }, tilt = 156.674 },
			{ at = { 0, 15.601, 45.614 }, size = { 94, 2.316, 0.2 }, tilt = 159.285 },
			{ at = { 0, 13.408, 46.378 }, size = { 94, 2.274, 0.2 }, tilt = 162.326 },
			{ at = { 0, 11.211, 47.006 }, size = { 94, 2.235, 0.2 }, tilt = 165.766 },
			{ at = { 0, 9.011, 47.488 }, size = { 94, 2.203, 0.2 }, tilt = 169.554 },
			{ at = { 0, 6.808, 47.814 }, size = { 94, 2.18, 0.2 }, tilt = 173.616 },
			{ at = { 0, 4.603, 47.979 }, size = { 94, 2.168, 0.2 }, tilt = 177.852 },
			{ at = { 0, -3.45, 48.6 }, size = { 94, 0.1, 2.2 } },
			{ at = { 0, 3.45, 48.6 }, size = { 94, 0.1, 2.2 } },
			{ at = { 0, 0, 49.6 }, size = { 94, 7, 0.1 } },
			{ at = { 0, 0, 0.1 }, size = { 94, 59, 0.2 } },
			{ at = { -28, -14, 0.26 }, size = { 25, 18, 0.12 } },
			{ at = { -28, -14, 0.26 }, size = { 30, 10, 0.12 } },
			{ at = { -28, -14, 0.26 }, size = { 14, 23, 0.12 } },
			{ at = { -19.75, 17.05, 24.95 }, size = { 54.5, 24.9, 0.1 } },
			{ at = { -19.75, 4.5, 23.8 }, size = { 54.5, 0.1, 2 } },
			{ at = { 8, 11.6, 23.8 }, size = { 0.1, 12.4, 2 } },
			{ at = { -19.75, 17.45, 23.75 }, size = { 54.5, 24.1, 0.1 } },
			{ at = { 41, -0.182, 0.284 }, size = { 12, 1.636, 0.568 } },
			{ at = { 41, 1.455, 0.852 }, size = { 12, 1.636, 1.705 } },
			{ at = { 41, 3.091, 1.42 }, size = { 12, 1.636, 2.841 } },
			{ at = { 41, 4.727, 1.989 }, size = { 12, 1.636, 3.977 } },
			{ at = { 41, 6.364, 2.557 }, size = { 12, 1.636, 5.114 } },
			{ at = { 41, 8, 3.125 }, size = { 12, 1.636, 6.25 } },
			{ at = { 41, 9.636, 3.693 }, size = { 12, 1.636, 7.386 } },
			{ at = { 41, 11.273, 4.261 }, size = { 12, 1.636, 8.523 } },
			{ at = { 41, 12.909, 4.83 }, size = { 12, 1.636, 9.659 } },
			{ at = { 41, 14.545, 5.398 }, size = { 12, 1.636, 10.795 } },
			{ at = { 41, 16.182, 5.966 }, size = { 12, 1.636, 11.932 } },
			{ at = { 33.523, 23.5, 6.534 }, size = { 2.955, 12, 13.068 } },
			{ at = { 30.818, 23.5, 7.102 }, size = { 2.455, 12, 14.205 } },
			{ at = { 28.364, 23.5, 7.67 }, size = { 2.455, 12, 15.341 } },
			{ at = { 25.909, 23.5, 8.239 }, size = { 2.455, 12, 16.477 } },
			{ at = { 23.455, 23.5, 8.807 }, size = { 2.455, 12, 17.614 } },
			{ at = { 21, 23.5, 9.375 }, size = { 2.455, 12, 18.75 } },
			{ at = { 18.545, 23.5, 9.943 }, size = { 2.455, 12, 19.886 } },
			{ at = { 16.091, 23.5, 10.511 }, size = { 2.455, 12, 21.023 } },
			{ at = { 13.636, 23.5, 11.08 }, size = { 2.455, 12, 22.159 } },
			{ at = { 11.182, 23.5, 11.648 }, size = { 2.455, 12, 23.295 } },
			{ at = { 8.727, 23.5, 12.216 }, size = { 2.455, 12, 24.432 } },
			{ at = { 41, 23.25, 6.25 }, size = { 12, 12.5, 12.5 } },
		},
		-- the brass wall lamps' shades (under the deck and above it), the orrery's sun, the
		-- astronomer's desk lamp, a cold light in the alien's jar, moonlight down the slit
		lights = {
			{
				kind = "Glow",
				at = { -8, -27.85, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { 20, -27.85, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { 37, -27.85, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { -35.5, 27.85, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { -22, 27.85, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { -9, 27.85, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { -45.35, -24.5, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { -45.35, -10, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { -45.35, 17.5, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { 45.35, -26, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { 45.35, -5, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { -36, 27.85, 32.05 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { -8, 27.85, 32.05 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { -45.35, 25, 32.05 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{ kind = "Glow", at = { 2, -9, 35 }, range = 18, brightness = 0.9, size = { 7 } },
			{ kind = "Point", at = { -42.5, 25.1, 29.7 }, range = 12, brightness = 1.8 },
			{ kind = "Moon", at = { -12, 21, 9 }, range = 9, brightness = 1.5, size = { 3, 3 } },
			{
				kind = "Moon",
				at = { -31, 0, 49.3 },
				range = 50,
				brightness = 0.3,
				size = { 30, 6.5 },
			},
			{
				kind = "Moon",
				at = { 0, 0, 49.3 },
				range = 50,
				brightness = 0.3,
				size = { 30, 6.5 },
			},
			{
				kind = "Moon",
				at = { 31, 0, 49.3 },
				range = 50,
				brightness = 0.3,
				size = { 30, 6.5 },
			},
		},
		signs = {
			RocketCard = {
				lines = { "THE BONE-1 ROCKET", "HAS NEVER LEFT THE FLOOR" },
				at = { 18.548, -17, 3.324 },
				normal = { -0.5736, 0, 0.8192 },
				up = { 0.8192, 0, 0.5736 },
				size = { 2.3, 1.4 },
				style = "card",
			},
			OrreryCard = {
				lines = { "THE GRAND ORRERY", "THE PLANETS, IN ORDER (USUALLY)" },
				at = { 2, -18.652, 3.324 },
				normal = { 0, -0.5736, 0.8192 },
				up = { 0, 0.8192, 0.5736 },
				size = { 2.3, 1.4 },
				style = "card",
			},
			LanderCard = {
				lines = { "LUNAR LANDER", "THE REAL ONE IS STILL UP THERE" },
				at = { -36, -8.548, 3.324 },
				normal = { 0, 0.5736, 0.8192 },
				up = { 0, -0.8192, 0.5736 },
				size = { 2.3, 1.4 },
				style = "card",
			},
			AstroCard = {
				lines = { "THE ASTRONAUT", "STILL WAITING FOR A LIFT HOME" },
				at = { -20.448, -3, 3.324 },
				normal = { 0.5736, 0, 0.8192 },
				up = { -0.8192, 0, 0.5736 },
				size = { 2.3, 1.4 },
				style = "card",
			},
			CapsuleCard = {
				lines = { "RETURN CAPSULE", "CAME BACK WITH ONE EXTRA PASSENGER" },
				at = { -32, 11.848, 3.324 },
				normal = { 0, -0.5736, 0.8192 },
				up = { 0, 0.8192, 0.5736 },
				size = { 2.3, 1.4 },
				style = "card",
			},
			AlienCard = {
				lines = { "ALIEN SKELETON", "IT IS ONLY SLEEPING" },
				at = { -12, 15.748, 3.324 },
				normal = { 0, -0.5736, 0.8192 },
				up = { 0, 0.8192, 0.5736 },
				size = { 2.3, 1.4 },
				style = "card",
			},
			MeteorCard = {
				lines = { "METEORITES", "ONE OF THEM IS STILL WARM" },
				at = { 1.5, 21.148, 3.324 },
				normal = { 0, -0.5736, 0.8192 },
				up = { 0, 0.8192, 0.5736 },
				size = { 2.3, 1.4 },
				style = "card",
			},
			ScopeCard = {
				lines = { "THE GREAT REFRACTOR", "SOMETHING UP THERE LOOKED BACK" },
				at = { -22, 12.448, 28.324 },
				normal = { 0, -0.5736, 0.8192 },
				up = { 0, 0.8192, 0.5736 },
				size = { 2.3, 1.4 },
				style = "card",
			},
			GlobeCard = {
				lines = { "CELESTIAL GLOBE", "THE SKY, FROM THE OUTSIDE" },
				at = { -2.137, 20.363, 28.324 },
				normal = { -0.4056, -0.4056, 0.8192 },
				up = { 0.5792, 0.5792, 0.5736 },
				size = { 2.3, 1.4 },
				style = "card",
			},
			EarthPlaque = {
				lines = { "EARTHRISE, FROM THE MOON" },
				at = { -27, -28.86, 5.6 },
				normal = { 0, 1, 0 },
				up = { 0, 0, 1 },
				size = { 5.9, 0.85 },
				style = "card",
			},
			MoonPlaque = {
				lines = { "A MAP OF THE MOON" },
				at = { -46.36, -17, 8.4 },
				normal = { 1, 0, 0 },
				up = { 0, 0, 1 },
				size = { 4.9, 0.85 },
				style = "card",
			},
			PlanetsPlaque = {
				lines = { "OUR SOLAR SYSTEM (NOT TO SCALE)" },
				at = { 46.36, -15.75, 10.1 },
				normal = { -1, 0, 0 },
				up = { 0, 0, 1 },
				size = { 6.7, 0.85 },
				style = "card",
			},
			HeavensPlaque = {
				lines = { "THE MAP OF THE HEAVENS" },
				at = { -22, 28.86, 27.4 },
				normal = { 0, -1, 0 },
				up = { 0, 0, 1 },
				size = { 5.9, 0.85 },
				style = "card",
			},
			StarPlaque = {
				lines = { "THE NORTHERN SKY" },
				at = { -42, 28.86, 6.9 },
				normal = { 0, -1, 0 },
				up = { 0, 0, 1 },
				size = { 4.9, 0.85 },
				style = "card",
			},
			BlueprintPlaque = {
				lines = { "HOW TO BUILD A ROCKET" },
				at = { 21, 17.11, 5.6 },
				normal = { 0, -1, 0 },
				up = { 0, 0, 1 },
				size = { 5.5, 0.85 },
				style = "card",
			},
		},
	},
	-- THE DINO HALL (2026-11-24): a Victorian hall of warm stone, an arcade on granite columns
	-- carrying the balcony, a T. rex striding at a Triceratops on one plinth, two Pteranodons
	-- overhead (tools/blender/museum_rooms.py build_dino). Its balconies, landings, rails and
	-- stair steps are modelled, so the greybox ones are hidden (they still collide)
	DinoHall = {
		-- the plinth, columns and benches, the bones, and the stair and balcony rails (the user,
		-- 2026-11-25: "the rails on the staircases, I'm phasing through them")
		solid = { "Solid", "Skeletons", "Vault", "Rails" },
		-- the T. rex's eyes light red in a torch's beam (the user, 2026-11-24): in its sockets,
		-- from build_dino's skull (local (11.45, +-0.8, 11.98) placed by its 12 degree turn)
		glowEyes = {
			{ at = { -0.967, 1.663, 13.23 }, size = 0.46 },
			{ at = { -0.635, 0.099, 13.23 }, size = 0.46 },
		},
		glass = { "Glass" },
		glow = { "LampGlow" },
		hides = {
			"Platform_BalconyNorth",
			"Platform_BalconyWest",
			"Platform_BalconyEast",
			"Platform_LandingWest",
			"Platform_LandingEast",
			"Rail",
			"Step",
		},
		-- the walls (doorways open), the vault's boards and slot, the floor, the plinth, the
		-- balcony's top and underside, the columns and arches, every step and landing
		lightStops = {
			{ at = { 0, 34.325, 19 }, size = { 119, 0.35, 38 } },
			{ at = { -33.75, -34.325, 19 }, size = { 51.5, 0.35, 38 } },
			{ at = { 2, -34.325, 31 }, size = { 20, 0.35, 14 } },
			{ at = { 35.75, -34.325, 19 }, size = { 47.5, 0.35, 38 } },
			{ at = { -59.325, -18.5, 25 }, size = { 0.35, 32, 50 } },
			{ at = { -59.325, 3.5, 37 }, size = { 0.35, 12, 26 } },
			{ at = { -59.325, 10, 25 }, size = { 0.35, 1, 50 } },
			{ at = { -59.325, 16.5, 12.5 }, size = { 0.35, 12, 25 } },
			{ at = { -59.325, 16.5, 41.7 }, size = { 0.35, 12, 16.6 } },
			{ at = { -59.325, 28.5, 25 }, size = { 0.35, 12, 50 } },
			{ at = { 59.325, -19.75, 25 }, size = { 0.35, 29.5, 50 } },
			{ at = { 59.325, 1, 37 }, size = { 0.35, 12, 26 } },
			{ at = { 59.325, 7.5, 25 }, size = { 0.35, 1, 50 } },
			{ at = { 59.325, 14, 12.5 }, size = { 0.35, 12, 25 } },
			{ at = { 59.325, 14, 41.7 }, size = { 0.35, 12, 16.6 } },
			{ at = { 59.325, 27.25, 25 }, size = { 0.35, 14.5, 50 } },
			{ at = { 0, -33.485, 38.171 }, size = { 119, 2.919, 0.2 }, tilt = 29.462 },
			{ at = { 0, -30.94, 39.596 }, size = { 119, 2.907, 0.2 }, tilt = 29.041 },
			{ at = { 0, -28.392, 40.987 }, size = { 119, 2.884, 0.2 }, tilt = 28.194 },
			{ at = { 0, -25.84, 42.318 }, size = { 119, 2.851, 0.2 }, tilt = 26.918 },
			{ at = { 0, -23.284, 43.569 }, size = { 119, 2.809, 0.2 }, tilt = 25.207 },
			{ at = { 0, -20.724, 44.716 }, size = { 119, 2.762, 0.2 }, tilt = 23.056 },
			{ at = { 0, -18.161, 45.74 }, size = { 119, 2.713, 0.2 }, tilt = 20.469 },
			{ at = { 0, -15.594, 46.623 }, size = { 119, 2.664, 0.2 }, tilt = 17.459 },
			{ at = { 0, -13.022, 47.349 }, size = { 119, 2.62, 0.2 }, tilt = 14.057 },
			{ at = { 0, -10.447, 47.906 }, size = { 119, 2.583, 0.2 }, tilt = 10.313 },
			{ at = { 0, -7.87, 48.282 }, size = { 119, 2.557, 0.2 }, tilt = 6.302 },
			{ at = { 0, -5.29, 48.473 }, size = { 119, 2.543, 0.2 }, tilt = 2.12 },
			{ at = { 0, 33.485, 38.171 }, size = { 119, 2.919, 0.2 }, tilt = 150.538 },
			{ at = { 0, 30.94, 39.596 }, size = { 119, 2.907, 0.2 }, tilt = 150.959 },
			{ at = { 0, 28.392, 40.987 }, size = { 119, 2.884, 0.2 }, tilt = 151.806 },
			{ at = { 0, 25.84, 42.318 }, size = { 119, 2.851, 0.2 }, tilt = 153.082 },
			{ at = { 0, 23.284, 43.569 }, size = { 119, 2.809, 0.2 }, tilt = 154.793 },
			{ at = { 0, 20.724, 44.716 }, size = { 119, 2.762, 0.2 }, tilt = 156.944 },
			{ at = { 0, 18.161, 45.74 }, size = { 119, 2.713, 0.2 }, tilt = 159.531 },
			{ at = { 0, 15.594, 46.623 }, size = { 119, 2.664, 0.2 }, tilt = 162.541 },
			{ at = { 0, 13.022, 47.349 }, size = { 119, 2.62, 0.2 }, tilt = 165.943 },
			{ at = { 0, 10.447, 47.906 }, size = { 119, 2.583, 0.2 }, tilt = 169.687 },
			{ at = { 0, 7.87, 48.282 }, size = { 119, 2.557, 0.2 }, tilt = 173.698 },
			{ at = { 0, 5.29, 48.473 }, size = { 119, 2.543, 0.2 }, tilt = 177.88 },
			{ at = { 0, -3.95, 48.85 }, size = { 119, 0.1, 1.5 } },
			{ at = { 0, 3.95, 48.85 }, size = { 119, 0.1, 1.5 } },
			{ at = { 0, 0, 49.6 }, size = { 119, 8, 0.1 } },
			{ at = { 0, 0, 0.1 }, size = { 119, 69, 0.2 } },
			{ at = { 0, 0, 1.25 }, size = { 34, 23, 0.1 } },
			{ at = { -17, 0, 1.25 }, size = { 16.1, 16.1, 0.1 } },
			{ at = { 17, 0, 1.25 }, size = { 16.1, 16.1, 0.1 } },
			{ at = { 0, 28.75, 24.95 }, size = { 119, 11.5, 0.1 } },
			{ at = { 0, 28.75, 24 }, size = { 119, 11.5, 0.1 } },
			{ at = { -53.25, 9, 24.95 }, size = { 12.5, 28, 0.1 } },
			{ at = { -53.25, 9, 24 }, size = { 12.5, 28, 0.1 } },
			{ at = { 53.25, 9, 24.95 }, size = { 12.5, 28, 0.1 } },
			{ at = { 53.25, 9, 24 }, size = { 12.5, 28, 0.1 } },
			{ at = { -47, 23, 9.5 }, size = { 1.3, 1.3, 19 } },
			{ at = { -37.6, 23, 9.5 }, size = { 1.3, 1.3, 19 } },
			{ at = { -28.2, 23, 9.5 }, size = { 1.3, 1.3, 19 } },
			{ at = { -18.8, 23, 9.5 }, size = { 1.3, 1.3, 19 } },
			{ at = { -9.4, 23, 9.5 }, size = { 1.3, 1.3, 19 } },
			{ at = { 0, 23, 9.5 }, size = { 1.3, 1.3, 19 } },
			{ at = { 9.4, 23, 9.5 }, size = { 1.3, 1.3, 19 } },
			{ at = { 18.8, 23, 9.5 }, size = { 1.3, 1.3, 19 } },
			{ at = { 28.2, 23, 9.5 }, size = { 1.3, 1.3, 19 } },
			{ at = { 37.6, 23, 9.5 }, size = { 1.3, 1.3, 19 } },
			{ at = { 47, 23, 9.5 }, size = { 1.3, 1.3, 19 } },
			{ at = { -42.3, 23, 22.25 }, size = { 9.4, 1.1, 2 } },
			{ at = { -32.9, 23, 22.25 }, size = { 9.4, 1.1, 2 } },
			{ at = { -23.5, 23, 22.25 }, size = { 9.4, 1.1, 2 } },
			{ at = { -14.1, 23, 22.25 }, size = { 9.4, 1.1, 2 } },
			{ at = { -4.7, 23, 22.25 }, size = { 9.4, 1.1, 2 } },
			{ at = { 4.7, 23, 22.25 }, size = { 9.4, 1.1, 2 } },
			{ at = { 14.1, 23, 22.25 }, size = { 9.4, 1.1, 2 } },
			{ at = { 23.5, 23, 22.25 }, size = { 9.4, 1.1, 2 } },
			{ at = { 32.9, 23, 22.25 }, size = { 9.4, 1.1, 2 } },
			{ at = { 42.3, 23, 22.25 }, size = { 9.4, 1.1, 2 } },
			{ at = { -47, 13.667, 9.5 }, size = { 1.3, 1.3, 19 } },
			{ at = { -47, 4.333, 9.5 }, size = { 1.3, 1.3, 19 } },
			{ at = { -47, -5, 9.5 }, size = { 1.3, 1.3, 19 } },
			{ at = { -47, 18.333, 22.25 }, size = { 1.1, 9.333, 2 } },
			{ at = { -47, 9, 22.25 }, size = { 1.1, 9.333, 2 } },
			{ at = { -47, -0.333, 22.25 }, size = { 1.1, 9.333, 2 } },
			{ at = { 47, -5, 9.5 }, size = { 1.3, 1.3, 19 } },
			{ at = { 47, 4.333, 9.5 }, size = { 1.3, 1.3, 19 } },
			{ at = { 47, 13.667, 9.5 }, size = { 1.3, 1.3, 19 } },
			{ at = { 47, -0.333, 22.25 }, size = { 1.1, 9.333, 2 } },
			{ at = { 47, 9, 22.25 }, size = { 1.1, 9.333, 2 } },
			{ at = { 47, 18.333, 22.25 }, size = { 1.1, 9.333, 2 } },
			{ at = { -29.818, -28.5, 0.284 }, size = { 1.636, 12, 0.568 } },
			{ at = { -31.455, -28.5, 0.852 }, size = { 1.636, 12, 1.705 } },
			{ at = { -33.091, -28.5, 1.42 }, size = { 1.636, 12, 2.841 } },
			{ at = { -34.727, -28.5, 1.989 }, size = { 1.636, 12, 3.977 } },
			{ at = { -36.364, -28.5, 2.557 }, size = { 1.636, 12, 5.114 } },
			{ at = { -38, -28.5, 3.125 }, size = { 1.636, 12, 6.25 } },
			{ at = { -39.636, -28.5, 3.693 }, size = { 1.636, 12, 7.386 } },
			{ at = { -41.273, -28.5, 4.261 }, size = { 1.636, 12, 8.523 } },
			{ at = { -42.909, -28.5, 4.83 }, size = { 1.636, 12, 9.659 } },
			{ at = { -44.545, -28.5, 5.398 }, size = { 1.636, 12, 10.795 } },
			{ at = { -46.182, -28.5, 5.966 }, size = { 1.636, 12, 11.932 } },
			{ at = { -53.5, -21.227, 6.534 }, size = { 12, 1.545, 13.068 } },
			{ at = { -53.5, -19.682, 7.102 }, size = { 12, 1.545, 14.205 } },
			{ at = { -53.5, -18.136, 7.67 }, size = { 12, 1.545, 15.341 } },
			{ at = { -53.5, -16.591, 8.239 }, size = { 12, 1.545, 16.477 } },
			{ at = { -53.5, -15.045, 8.807 }, size = { 12, 1.545, 17.614 } },
			{ at = { -53.5, -13.5, 9.375 }, size = { 12, 1.545, 18.75 } },
			{ at = { -53.5, -11.955, 9.943 }, size = { 12, 1.545, 19.886 } },
			{ at = { -53.5, -10.409, 10.511 }, size = { 12, 1.545, 21.023 } },
			{ at = { -53.5, -8.864, 11.08 }, size = { 12, 1.545, 22.159 } },
			{ at = { -53.5, -7.318, 11.648 }, size = { 12, 1.545, 23.295 } },
			{ at = { -53.5, -5.773, 12.216 }, size = { 12, 1.545, 24.432 } },
			{ at = { -53.25, -28.25, 6.25 }, size = { 12.5, 12.5, 12.5 } },
			{ at = { 29.818, -28.5, 0.284 }, size = { 1.636, 12, 0.568 } },
			{ at = { 31.455, -28.5, 0.852 }, size = { 1.636, 12, 1.705 } },
			{ at = { 33.091, -28.5, 1.42 }, size = { 1.636, 12, 2.841 } },
			{ at = { 34.727, -28.5, 1.989 }, size = { 1.636, 12, 3.977 } },
			{ at = { 36.364, -28.5, 2.557 }, size = { 1.636, 12, 5.114 } },
			{ at = { 38, -28.5, 3.125 }, size = { 1.636, 12, 6.25 } },
			{ at = { 39.636, -28.5, 3.693 }, size = { 1.636, 12, 7.386 } },
			{ at = { 41.273, -28.5, 4.261 }, size = { 1.636, 12, 8.523 } },
			{ at = { 42.909, -28.5, 4.83 }, size = { 1.636, 12, 9.659 } },
			{ at = { 44.545, -28.5, 5.398 }, size = { 1.636, 12, 10.795 } },
			{ at = { 46.182, -28.5, 5.966 }, size = { 1.636, 12, 11.932 } },
			{ at = { 53.5, -21.227, 6.534 }, size = { 12, 1.545, 13.068 } },
			{ at = { 53.5, -19.682, 7.102 }, size = { 12, 1.545, 14.205 } },
			{ at = { 53.5, -18.136, 7.67 }, size = { 12, 1.545, 15.341 } },
			{ at = { 53.5, -16.591, 8.239 }, size = { 12, 1.545, 16.477 } },
			{ at = { 53.5, -15.045, 8.807 }, size = { 12, 1.545, 17.614 } },
			{ at = { 53.5, -13.5, 9.375 }, size = { 12, 1.545, 18.75 } },
			{ at = { 53.5, -11.955, 9.943 }, size = { 12, 1.545, 19.886 } },
			{ at = { 53.5, -10.409, 10.511 }, size = { 12, 1.545, 21.023 } },
			{ at = { 53.5, -8.864, 11.08 }, size = { 12, 1.545, 22.159 } },
			{ at = { 53.5, -7.318, 11.648 }, size = { 12, 1.545, 23.295 } },
			{ at = { 53.5, -5.773, 12.216 }, size = { 12, 1.545, 24.432 } },
			{ at = { 53.25, -28.25, 6.25 }, size = { 12.5, 12.5, 12.5 } },
		},
		-- the brass wall lamps' shades (under the balcony and above it), moonlight down the slot
		lights = {
			{
				kind = "Glow",
				at = { -40, 32.85, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { -12, 32.85, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { 12, 32.85, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { 40, 32.85, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { -20, -32.85, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { 24, -32.85, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { -57.85, 16.5, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { 57.85, 14.5, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { -45, 32.85, 32.05 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { -15, 32.85, 32.05 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { 15, 32.85, 32.05 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { 45, 32.85, 32.05 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { -48, -32.85, 32.05 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { 48, -32.85, 32.05 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { -57.85, 2, 32.05 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{ kind = "Glow", at = { 57.85, 0, 32.05 }, range = 10, brightness = 0.8, size = { 3 } },
			{
				kind = "Moon",
				at = { -40, 0, 49.3 },
				range = 50,
				brightness = 0.3,
				size = { 38, 7.5 },
			},
			{
				kind = "Moon",
				at = { 0, 0, 49.3 },
				range = 50,
				brightness = 0.3,
				size = { 38, 7.5 },
			},
			{
				kind = "Moon",
				at = { 40, 0, 49.3 },
				range = 50,
				brightness = 0.3,
				size = { 38, 7.5 },
			},
		},
		signs = {
			IchthyPlaque = {
				lines = { "ICHTHYOSAUR, THE SEA DRAGON" },
				at = { 0, 33.86, 4.9 },
				normal = { 0, -1, 0 },
				up = { 0, 0, 1 },
				size = { 7.1, 0.85 },
				style = "card",
			},
			AmmonitePlaque = {
				lines = { "AMMONITES, OLDER THAN THE DINOSAURS" },
				at = { 0, 33.86, 27.5 },
				normal = { 0, -1, 0 },
				up = { 0, 0, 1 },
				size = { 7.1, 0.85 },
				style = "card",
			},
			HallSign = {
				lines = { "THE AGE OF DINOSAURS" },
				at = { 2, -33.79, 28 },
				normal = { 0, 1, 0 },
				up = { 0, 0, 1 },
				size = { 10, 1.1 },
				style = "card",
			},
			TRexCard = {
				lines = { "TYRANNOSAURUS REX", "STILL HUNGRY" },
				at = { -12, -14.652, 3.324 },
				normal = { 0, -0.5736, 0.8192 },
				up = { 0, 0.8192, 0.5736 },
				size = { 2.3, 1.4 },
				style = "card",
			},
			TriCard = {
				lines = { "TRICERATOPS", "THREE HORNS, NO PATIENCE" },
				at = { 19, -14.652, 3.324 },
				normal = { 0, -0.5736, 0.8192 },
				up = { 0, 0.8192, 0.5736 },
				size = { 2.3, 1.4 },
				style = "card",
			},
			PteroCard = {
				lines = { "PTERANODON", "NOT A DINOSAUR. DON'T TELL IT." },
				at = { -33, -6.552, 3.324 },
				normal = { 0, -0.5736, 0.8192 },
				up = { 0, 0.8192, 0.5736 },
				size = { 2.3, 1.4 },
				style = "card",
			},
		},
	},
	-- Egypt (2026-11-24): the Great Stair of a stepped pyramid up to its summit (the greybox's
	-- ramp and PyramidTop), a tomb front with a false door and jackal shrines under it, the
	-- sneezing mummy on a lion bier under a moonlit light well among papyrus columns, a granite
	-- sarcophagus, obelisks at the Tomb Tunnel, sand drifts; build_egypt in museum_rooms.py
	Egypt = {
		-- the columns, obelisks, bier, coffins, sarcophagus, shrines, capstone, statue, wall case
		solid = { "Solid", "Ceiling" },
		glass = { "Glass" },
		glow = { "LampGlow" },
		-- the summit and the rail along its edge, and the stair's steps: the model draws them
		hides = { "Platform_PyramidTop", "Rail", "Step" },
		-- the walls (doorways open), the ceiling and the well, the floor, every step, the summit,
		-- its cornice and parapet, the columns, the exhibits
		lightStops = {
			{ at = { 0, 26.825, 25 }, size = { 84, 0.35, 50 } },
			{ at = { -33.5, -26.825, 25 }, size = { 17, 0.35, 50 } },
			{ at = { -17.5, -26.825, 37 }, size = { 15, 0.35, 26 } },
			{ at = { 16, -26.825, 25 }, size = { 52, 0.35, 50 } },
			{ at = { -41.825, 0, 25 }, size = { 0.35, 54, 50 } },
			{ at = { 41.825, -15.75, 25 }, size = { 0.35, 22.5, 50 } },
			{ at = { 41.825, 1.5, 37 }, size = { 0.35, 12, 26 } },
			{ at = { 41.825, 7.75, 25 }, size = { 0.35, 0.5, 50 } },
			{ at = { 41.825, 14, 12.5 }, size = { 0.35, 12, 25 } },
			{ at = { 41.825, 14, 41.7 }, size = { 0.35, 12, 16.6 } },
			{ at = { 41.825, 23.5, 25 }, size = { 0.35, 7, 50 } },
			{ at = { 0, 10.25, 49.7 }, size = { 84, 33.5, 0.2 } },
			{ at = { 0, -20.25, 49.7 }, size = { 84, 13.5, 0.2 } },
			{ at = { -26.75, -10, 49.7 }, size = { 30.5, 7, 0.2 } },
			{ at = { 20.75, -10, 49.7 }, size = { 42.5, 7, 0.2 } },
			{ at = { -6, -10, 49.6 }, size = { 11, 7, 0.1 } },
			{ at = { 0, 0, 0.1 }, size = { 84, 54, 0.2 } },
			{ at = { -31.429, 17.45, 0.298 }, size = { 2.143, 19.1, 0.595 } },
			{ at = { -29.286, 17.45, 0.893 }, size = { 2.143, 19.1, 1.786 } },
			{ at = { -27.143, 17.45, 1.488 }, size = { 2.143, 19.1, 2.976 } },
			{ at = { -25, 17.45, 2.083 }, size = { 2.143, 19.1, 4.167 } },
			{ at = { -22.857, 17.45, 2.679 }, size = { 2.143, 19.1, 5.357 } },
			{ at = { -20.714, 17.45, 3.274 }, size = { 2.143, 19.1, 6.548 } },
			{ at = { -18.571, 17.45, 3.869 }, size = { 2.143, 19.1, 7.738 } },
			{ at = { -16.429, 17.45, 4.464 }, size = { 2.143, 19.1, 8.929 } },
			{ at = { -14.286, 17.45, 5.06 }, size = { 2.143, 19.1, 10.119 } },
			{ at = { -12.143, 17.45, 5.655 }, size = { 2.143, 19.1, 11.31 } },
			{ at = { -10, 17.45, 6.25 }, size = { 2.143, 19.1, 12.5 } },
			{ at = { -7.857, 17.45, 6.845 }, size = { 2.143, 19.1, 13.69 } },
			{ at = { -5.714, 17.45, 7.44 }, size = { 2.143, 19.1, 14.881 } },
			{ at = { -3.571, 17.45, 8.036 }, size = { 2.143, 19.1, 16.071 } },
			{ at = { -1.429, 17.45, 8.631 }, size = { 2.143, 19.1, 17.262 } },
			{ at = { 0.714, 17.45, 9.226 }, size = { 2.143, 19.1, 18.452 } },
			{ at = { 2.857, 17.45, 9.821 }, size = { 2.143, 19.1, 19.643 } },
			{ at = { 5, 17.45, 10.417 }, size = { 2.143, 19.1, 20.833 } },
			{ at = { 7.143, 17.45, 11.012 }, size = { 2.143, 19.1, 22.024 } },
			{ at = { 9.286, 17.45, 11.607 }, size = { 2.143, 19.1, 23.214 } },
			{ at = { 11.429, 17.45, 12.202 }, size = { 2.143, 19.1, 24.405 } },
			{ at = { 27.25, 17.45, 12.5 }, size = { 29.5, 19.1, 25 } },
			{ at = { 26.55, 7.45, 23.5 }, size = { 28.1, 0.9, 2.6 } },
			{ at = { 26.55, 7.5, 26.25 }, size = { 28.1, 0.7, 2.5 } },
			{ at = { 36.5, 23.5, 27 }, size = { 5, 5, 4 } },
			{ at = { 17.5, 4.75, 2 }, size = { 3.2, 5.6, 4 } },
			{ at = { 37, 4.75, 2 }, size = { 3.2, 5.6, 4 } },
			{ at = { -20, -1, 22.25 }, size = { 3.2, 3.2, 44.5 } },
			{ at = { 8, -1, 22.25 }, size = { 3.2, 3.2, 44.5 } },
			{ at = { -20, -19, 22.25 }, size = { 3.2, 3.2, 44.5 } },
			{ at = { 8, -19, 22.25 }, size = { 3.2, 3.2, 44.5 } },
			{ at = { -6, -10, 0.45 }, size = { 13, 7, 0.9 } },
			{ at = { -6, -7.6, 4.5 }, size = { 3, 2, 8 } },
			{ at = { 23, -14, 2.2 }, size = { 10.6, 5.6, 4.4 } },
			{ at = { -29.6, -24.4, 9.6 }, size = { 3.4, 3.4, 19.2 } },
			{ at = { -5.4, -24.4, 9.6 }, size = { 3.4, 3.4, 19.2 } },
			{ at = { -38.6, 24, 4.8 }, size = { 2.8, 2.8, 9.6 } },
		},
		-- the brass wall lamps' shades and the tripod lamps' alabaster bowls; moonlight down the well
		lights = {
			{ kind = "Glow", at = { -15.1, -10, 4.9 }, range = 10, brightness = 0.8, size = { 3 } },
			{ kind = "Glow", at = { 3.1, -10, 4.9 }, range = 10, brightness = 0.8, size = { 3 } },
			{
				kind = "Glow",
				at = { -36, -25.35, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { 3, -25.35, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { 33, -25.35, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { -30, -25.35, 32.75 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { 0, -25.35, 32.75 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { 30, -25.35, 32.75 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { -40.35, -20, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { -40.35, 1.5, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { -40.35, -14, 32.75 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { -40.35, 14, 32.75 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { 40.35, -16, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { 40.35, -14, 32.75 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { 40.35, 23.8, 33.75 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { -38, 25.35, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { -24, 25.35, 15.55 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { -8, 25.35, 34.75 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Glow",
				at = { 24, 25.35, 33.75 },
				range = 10,
				brightness = 0.8,
				size = { 3 },
			},
			{
				kind = "Moon",
				at = { -6, -10, 49.3 },
				range = 50,
				brightness = 0.35,
				size = { 11, 7 },
			},
		},
		signs = {
			StairCard = {
				lines = { "THE GREAT STAIR", "MIND THE CAPSTONE" },
				at = { -35.0, 3.948, 3.324 },
				normal = { -0.0, -0.5736, 0.8192 },
				up = { 0.0, 0.8192, 0.5736 },
				size = { 2.3, 1.4 },
				style = "card",
			},
			CapstoneCard = {
				lines = { "THE CAPSTONE", "IT WAS STRAIGHT THIS MORNING" },
				at = { 30.948, 23.5, 28.324 },
				normal = { -0.5736, 0.0, 0.8192 },
				up = { 0.8192, -0.0, 0.5736 },
				size = { 2.3, 1.4 },
				style = "card",
			},
			TombCard = {
				lines = { "THE FALSE DOOR", "THE DEAD USE IT. YOU CAN'T." },
				at = { 27.25, 2.148, 3.324 },
				normal = { -0.0, -0.5736, 0.8192 },
				up = { 0.0, 0.8192, 0.5736 },
				size = { 2.3, 1.4 },
				style = "card",
			},
			MummyCard = {
				lines = { "THE SNEEZING MUMMY", "BLESS HIM" },
				at = { -3.0, -16.452, 3.324 },
				normal = { -0.0, -0.5736, 0.8192 },
				up = { 0.0, 0.8192, 0.5736 },
				size = { 2.3, 1.4 },
				style = "card",
			},
			SarcCard = {
				lines = { "A GRANITE SARCOPHAGUS", "THE LID WAS SHUT YESTERDAY" },
				at = { 16.518, -18.049, 3.324 },
				normal = { 0.1962, -0.539, 0.8192 },
				up = { -0.2802, 0.7698, 0.5736 },
				size = { 2.3, 1.4 },
				style = "card",
			},
			TunnelSign = {
				lines = { "TO THE TOMBS" },
				at = { -17.5, -26.38, 29.2 },
				normal = { 0.0, 1.0, 0.0 },
				up = { 0, 0, 1 },
				size = { 8.6, 1.0 },
				style = "card",
			},
			HallSign = {
				lines = { "ANCIENT EGYPT" },
				at = { 41.38, 0.7, 30.0 },
				normal = { -1.0, 0.0, 0.0 },
				up = { 0, 0, 1 },
				size = { 9.0, 1.0 },
				style = "card",
			},
			HeartPlaque = {
				lines = { "THE WEIGHING OF THE HEART (SKELETONS EXEMPT)" },
				at = { -41.36, -10.0, 6.0 },
				normal = { 1.0, 0.0, 0.0 },
				up = { 0.0, 0.0, 1.0 },
				size = { 8.5, 0.85 },
				style = "card",
			},
			CanopicPlaque = {
				lines = { "CANOPIC JARS (ORGANS NOT INCLUDED)" },
				at = { -41.46, 17.0, 6.3 },
				normal = { 1.0, 0.0, 0.0 },
				up = { 0.0, 0.0, 1.0 },
				size = { 6.5, 0.85 },
				style = "card",
			},
			StatueCard = {
				lines = { "A KING, PROBABLY", "DO NOT MAKE EYE CONTACT" },
				at = { -34.963, 19.463, 3.324 },
				normal = { 0.4056, -0.4056, 0.8192 },
				up = { -0.5792, 0.5792, 0.5736 },
				size = { 2.3, 1.4 },
				style = "card",
			},
		},
	},
	-- THE CAFE (2026-11-24): the museum's cafeteria (tools/blender/museum_rooms.py build_cafe): long
	-- tables with benches, a serving line, a drop ceiling; cover for the killer (the serving line,
	-- the planter dividers, the tray island, vending machines, the tray rack)
	Cafe = {
		solid = { "Solid", "Glass", "Ceiling" }, -- the glass of the sneeze guard and the vending machines is solid
		glass = { "Glass" },
		glow = { "LampGlow" }, -- the fluorescent panels' diffusers
		-- the walls (doorways open), the floor, the drop ceiling, the planter dividers
		lightStops = {
			{ at = { -54, 24.325, 12 }, size = { 27, 0.35, 24 } },
			{ at = { 21, 24.325, 12 }, size = { 93, 0.35, 24 } },
			{ at = { -50.5, -24.325, 12 }, size = { 34, 0.35, 24 } },
			{ at = { 22.5, -24.325, 12 }, size = { 90, 0.35, 24 } },
			{ at = { -67.325, 0, 12 }, size = { 0.35, 49, 24 } },
			{ at = { 67.325, -14.25, 12 }, size = { 0.35, 20.5, 24 } },
			{ at = { 67.325, 16.25, 12 }, size = { 0.35, 16.5, 24 } },
			{ at = { 0, 0, 23.57 }, size = { 135, 49, 0.1 } },
			{ at = { 0, 0, 0.1 }, size = { 135, 49, 0.2 } },
			{ at = { 0.6, -10.25, 4.25 }, size = { 25.2, 1.6, 8.5 } },
			{ at = { 24.4, -10.25, 4.25 }, size = { 15.2, 1.6, 8.5 } },
		},
		-- one fluorescent panel in four casts light (all of them glow), so it is as dark as the other rooms
		lights = {
			{
				kind = "Glow",
				at = { -60, -10.5, 23.1 },
				range = 14,
				brightness = 0.9,
				size = { 4 },
			},
			{ kind = "Glow", at = { -60, 7.5, 23.1 }, range = 14, brightness = 0.9, size = { 4 } },
			{
				kind = "Glow",
				at = { -36, -10.5, 23.1 },
				range = 14,
				brightness = 0.9,
				size = { 4 },
			},
			{ kind = "Glow", at = { -36, 7.5, 23.1 }, range = 14, brightness = 0.9, size = { 4 } },
			{
				kind = "Glow",
				at = { -12, -10.5, 23.1 },
				range = 14,
				brightness = 0.9,
				size = { 4 },
			},
			{ kind = "Glow", at = { -12, 7.5, 23.1 }, range = 14, brightness = 0.9, size = { 4 } },
			{ kind = "Glow", at = { 12, -10.5, 23.1 }, range = 14, brightness = 0.9, size = { 4 } },
			{ kind = "Glow", at = { 12, 7.5, 23.1 }, range = 14, brightness = 0.9, size = { 4 } },
			{ kind = "Glow", at = { 36, -10.5, 23.1 }, range = 14, brightness = 0.9, size = { 4 } },
			{ kind = "Glow", at = { 36, 7.5, 23.1 }, range = 14, brightness = 0.9, size = { 4 } },
			{ kind = "Glow", at = { 60, -10.5, 23.1 }, range = 14, brightness = 0.9, size = { 4 } },
			{ kind = "Glow", at = { 60, 7.5, 23.1 }, range = 14, brightness = 0.9, size = { 4 } },
		},
		signs = {
			CafeSign = {
				lines = { "CAFETERIA" },
				at = { 10, 23.53, 15.6 },
				normal = { 0, -1, 0 },
				up = { 0, 0, 1 },
				size = { 14.6, 1.6 },
				style = "paper",
			},
			TraySign = {
				lines = { "PLEASE CLEAR", "YOUR TRAY" },
				at = { -31, 2.33, 6.6 },
				normal = { 0, -1, 0 },
				up = { 0, 0, 1 },
				size = { 4, 1.3 },
				style = "paper",
			},
			WetFloor = {
				lines = { "CAUTION", "WET FLOOR" },
				at = { -19.3, -6.686, 1.58 },
				normal = { 0, -0.9781, 0.2079 },
				up = { 0, 0.2079, 0.9781 },
				size = { 1.3, 1.6 },
				style = "paper",
			},
			PosterSoup = {
				lines = { "HOT SOUP" },
				at = { -60, -24.05, 15.8 },
				normal = { 0, 1, 0 },
				up = { 0, 0, 1 },
				size = { 4.8, 1.2 },
				style = "card",
			},
			PosterHands = {
				lines = { "WASH YOUR HANDS" },
				at = { -8, -24.05, 15.8 },
				normal = { 0, 1, 0 },
				up = { 0, 0, 1 },
				size = { 4.8, 1.2 },
				style = "card",
			},
			PosterBread = {
				lines = { "FRESH BREAD" },
				at = { 12, -24.05, 15.8 },
				normal = { 0, 1, 0 },
				up = { 0, 0, 1 },
				size = { 4.8, 1.2 },
				style = "card",
			},
			PosterSpecial = {
				lines = { "TODAY'S SPECIAL" },
				at = { 55, -24.05, 15.8 },
				normal = { 0, 1, 0 },
				up = { 0, 0, 1 },
				size = { 4.8, 1.2 },
				style = "card",
			},
			PosterCoffee = {
				lines = { "COFFEE" },
				at = { -56, 24.05, 15.8 },
				normal = { 0, -1, 0 },
				up = { 0, 0, 1 },
				size = { 4.8, 1.2 },
				style = "card",
			},
			PosterApple = {
				lines = { "AN APPLE A DAY" },
				at = { 56, 24.05, 15.8 },
				normal = { 0, -1, 0 },
				up = { 0, 0, 1 },
				size = { 4.8, 1.2 },
				style = "paper",
			},
			PosterQueue = {
				lines = { "PLEASE QUEUE HERE" },
				at = { -67.05, 17, 15.8 },
				normal = { 1, 0, 0 },
				up = { 0, 0, 1 },
				size = { 4.8, 1.2 },
				style = "card",
			},
			PosterThanks = {
				lines = { "THANK YOU, COME AGAIN" },
				at = { 67.05, -15, 15.8 },
				normal = { -1, 0, 0 },
				up = { 0, 0, 1 },
				size = { 4.8, 1.2 },
				style = "velvet",
			},
		},
	},
	-- THE STOREROOM (2026-11-25): the one dead end (tools/blender/museum_rooms.py build_storeroom): block
	-- walls, a bare concrete ceiling with caged bulbs, the janitor's corner, and the security desk
	-- with a CCTV monitor for each room (the live head counts on them are not coded yet: see
	-- docs/skeleton/HANDOFF.md for where each screen is). Cover for the killer: three shelving rows
	-- and three crate stacks on pallets, all 8.6+ tall.
	Storeroom = {
		solid = { "Solid", "Ceiling" },
		glow = { "LampGlow" }, -- the bulbs and the monitors' screens
		-- the walls (the doorway open), the floor, the ceiling, the shelving backs, the crate stacks
		lightStops = {
			{ at = { 0, 21.825, 12 }, size = { 46, 0.35, 24 } },
			{ at = { 0, -21.825, 12 }, size = { 46, 0.35, 24 } },
			{ at = { -22.825, -13.75, 12 }, size = { 0.35, 16.5, 24 } },
			{ at = { -22.825, 14.25, 12 }, size = { 0.35, 15.5, 24 } },
			{ at = { 22.825, 0, 12 }, size = { 0.35, 44, 24 } },
			{ at = { 0, 0, 23.8 }, size = { 46, 44, 0.4 } },
			{ at = { 0, 0, 0.1 }, size = { 46, 44, 0.2 } },
			{ at = { -7, -9.5, 5 }, size = { 0.3, 13, 9 } },
			{ at = { -7, 10.5, 5 }, size = { 0.3, 11, 9 } },
			{ at = { 14, -9, 5 }, size = { 0.3, 12, 9 } },
			{ at = { 4, 1, 4.357 }, size = { 5.3, 5.3, 8.714 } },
			{ at = { 3, -15, 4.415 }, size = { 5.3, 5.3, 8.829 } },
			{ at = { 10, 16, 4.381 }, size = { 5.3, 5.3, 8.762 } },
		},
		-- five caged bulbs, dim, so it is as dark as the other rooms
		lights = {
			{ kind = "Glow", at = { -16, 1, 18.9 }, range = 13, brightness = 0.75, size = { 2.5 } },
			{ kind = "Glow", at = { -1, 9, 18.9 }, range = 13, brightness = 0.75, size = { 2.5 } },
			{ kind = "Glow", at = { -1, -9, 18.9 }, range = 13, brightness = 0.75, size = { 2.5 } },
			{
				kind = "Glow",
				at = { 17, -12, 18.9 },
				range = 13,
				brightness = 0.75,
				size = { 2.5 },
			},
			{ kind = "Glow", at = { 16, 9, 18.9 }, range = 13, brightness = 0.75, size = { 2.5 } },
		},
		signs = {
			WetFloor = {
				lines = { "CAUTION", "WET FLOOR" },
				at = { -21.952, -17.5, 1.596 },
				normal = { 0.9877, 0, 0.1564 },
				up = { -0.1564, 0, 0.9877 },
				size = { 1.3, 1.6 },
				style = "paper",
			},
			FuseBox = {
				lines = { "FUSES" },
				at = { -22, 12.5, 9.7 },
				normal = { 1, 0, 0 },
				up = { 0, 0, 1 },
				size = { 1.5, 0.42 },
				style = "paper",
			},
			Cam9 = {
				lines = { "TOMB TUNNEL" },
				at = { 20.48, 12.4, 3.32 },
				normal = { -1, 0, 0 },
				up = { 0, 0, 1 },
				size = { 1.85, 0.3 },
				style = "card",
			},
			Cam10 = {
				lines = { "LONG GALLERY" },
				at = { 20.48, 8.9, 3.32 },
				normal = { -1, 0, 0 },
				up = { 0, 0, 1 },
				size = { 1.85, 0.3 },
				style = "card",
			},
			Cam11 = {
				lines = { "STOREROOM" },
				at = { 20.48, 5.4, 3.32 },
				normal = { -1, 0, 0 },
				up = { 0, 0, 1 },
				size = { 1.85, 0.3 },
				style = "card",
			},
			Cam12 = {
				lines = { "NO SIGNAL" },
				at = { 20.48, 1.9, 3.32 },
				normal = { -1, 0, 0 },
				up = { 0, 0, 1 },
				size = { 1.85, 0.3 },
				style = "card",
			},
			Cam5 = {
				lines = { "OCEAN HALL" },
				at = { 20.48, 12.4, 6.12 },
				normal = { -1, 0, 0 },
				up = { 0, 0, 1 },
				size = { 1.85, 0.3 },
				style = "card",
			},
			Cam6 = {
				lines = { "ROMAN BATHS" },
				at = { 20.48, 8.9, 6.12 },
				normal = { -1, 0, 0 },
				up = { 0, 0, 1 },
				size = { 1.85, 0.3 },
				style = "card",
			},
			Cam7 = {
				lines = { "FOYER" },
				at = { 20.48, 5.4, 6.12 },
				normal = { -1, 0, 0 },
				up = { 0, 0, 1 },
				size = { 1.85, 0.3 },
				style = "card",
			},
			Cam8 = {
				lines = { "VIKING HALL" },
				at = { 20.48, 1.9, 6.12 },
				normal = { -1, 0, 0 },
				up = { 0, 0, 1 },
				size = { 1.85, 0.3 },
				style = "card",
			},
			Cam1 = {
				lines = { "DINO HALL" },
				at = { 20.48, 12.4, 8.92 },
				normal = { -1, 0, 0 },
				up = { 0, 0, 1 },
				size = { 1.85, 0.3 },
				style = "card",
			},
			Cam2 = {
				lines = { "EGYPT" },
				at = { 20.48, 8.9, 8.92 },
				normal = { -1, 0, 0 },
				up = { 0, 0, 1 },
				size = { 1.85, 0.3 },
				style = "card",
			},
			Cam3 = {
				lines = { "SPACE" },
				at = { 20.48, 5.4, 8.92 },
				normal = { -1, 0, 0 },
				up = { 0, 0, 1 },
				size = { 1.85, 0.3 },
				style = "card",
			},
			Cam4 = {
				lines = { "CAFÉ" },
				at = { 20.48, 1.9, 8.92 },
				normal = { -1, 0, 0 },
				up = { 0, 0, 1 },
				size = { 1.85, 0.3 },
				style = "card",
			},
			SecuritySign = {
				lines = { "SECURITY" },
				at = { 22.55, 7, 13.6 },
				normal = { -1, 0, 0 },
				up = { 0, 0, 1 },
				size = { 6, 1.1 },
				style = "brass",
			},
			AislesSign = {
				lines = { "KEEP AISLES", "CLEAR" },
				at = { 4, 21.53, 13 },
				normal = { 0, -1, 0 },
				up = { 0, 0, 1 },
				size = { 4.6, 1.8 },
				style = "paper",
			},
		},
	},
	-- THE LONG GALLERY (2026-11-25; the user: "let's do Blender" for the corridors, "something
	-- simple"): a portrait gallery, walnut dado and pilasters, green striped wallpaper, a beamed
	-- ceiling, parquet with a red runner; skeleton portraits at the ends of both views, fossil
	-- plates and silhouettes under brass picture lights; framed doorways to the Café and the
	-- Storeroom. A corridor has no box: it sits at `anchor` (plan units), world (10, 2840).
	LongGallery = {
		anchor = Vector2.new(360, 280),
		solid = { "Solid", "Ceiling" }, -- the two benches and the gallery's card
		glow = { "LampGlow" }, -- the picture lights' undersides
		-- the greybox pilasters: cased in walnut by the model (they still collide)
		hides = { "Pillar" },
		-- nine picture lights cast light (the two portraits and every third picture)
		lights = {
			{
				kind = "Glow",
				at = { -20.98, 34.8, 12.6 },
				range = 13,
				brightness = 0.75,
				size = { 2.5 },
			},
			{
				kind = "Glow",
				at = { -20.98, 14.2, 12.4 },
				range = 13,
				brightness = 0.75,
				size = { 2.5 },
			},
			{
				kind = "Glow",
				at = { -20.98, -36.5, 12.4 },
				range = 13,
				brightness = 0.75,
				size = { 2.5 },
			},
			{
				kind = "Glow",
				at = { -5.02, 29, 12.4 },
				range = 13,
				brightness = 0.75,
				size = { 2.5 },
			},
			{
				kind = "Glow",
				at = { -5.02, -11.8, 12.4 },
				range = 13,
				brightness = 0.75,
				size = { 2.5 },
			},
			{
				kind = "Glow",
				at = { -13, -40.98, 16.3 },
				range = 13,
				brightness = 0.75,
				size = { 2.5 },
			},
			{
				kind = "Glow",
				at = { 11.5, -24.02, 12.6 },
				range = 13,
				brightness = 0.75,
				size = { 2.5 },
			},
			{
				kind = "Glow",
				at = { 20.98, -32.5, 16.3 },
				range = 13,
				brightness = 0.75,
				size = { 2.5 },
			},
			{
				kind = "Glow",
				at = { 4.02, -46, 12.6 },
				range = 13,
				brightness = 0.75,
				size = { 2.5 },
			},
		},
		lightStops = {
			{ at = { -22.325, -23.225, 12 }, size = { 0.35, 37.85, 24 } },
			{ at = { -22.325, 28.9, 12 }, size = { 0.35, 41.2, 24 } },
			{ at = { -3.675, -12.9, 12 }, size = { 0.35, 19.2, 24 } },
			{ at = { -3.675, 29.4, 12 }, size = { 0.35, 40.2, 24 } },
			{ at = { 9.325, -22.675, 12 }, size = { 26.35, 0.35, 24 } },
			{ at = { -9.825, -42.325, 12 }, size = { 25.35, 0.35, 24 } },
			{ at = { 2.675, -46, 12 }, size = { 0.35, 7, 24 } },
			{ at = { 22.325, -36.175, 12 }, size = { 0.35, 26.65, 24 } },
			{ at = { -21.875, 40, 10.8 }, size = { 1.25, 2, 21.6 } },
			{ at = { -21.875, 20, 10.8 }, size = { 1.25, 2, 21.6 } },
			{ at = { -21.875, -20, 10.8 }, size = { 1.25, 2, 21.6 } },
			{ at = { -4.125, 40, 10.8 }, size = { 1.25, 2, 21.6 } },
			{ at = { -4.125, 20, 10.8 }, size = { 1.25, 2, 21.6 } },
			{ at = { -4.125, -20, 10.8 }, size = { 1.25, 2, 21.6 } },
			{ at = { -3, -23.375, 10.8 }, size = { 2, 1.75, 21.6 } },
			{ at = { -3, -41.625, 10.8 }, size = { 2, 1.75, 21.6 } },
			{ at = { -13, 3.5, 23.47 }, size = { 19, 92, 0.1 } },
			{ at = { 9.5, -32.5, 23.47 }, size = { 26, 20, 0.1 } },
			{ at = { 12.5, -46, 23.47 }, size = { 20, 7, 0.1 } },
			{ at = { -13, 3.5, 0.1 }, size = { 19, 92, 0.2 } },
			{ at = { 9.5, -32.5, 0.1 }, size = { 26, 20, 0.2 } },
			{ at = { 12.5, -46, 0.1 }, size = { 20, 7, 0.2 } },
		},
		signs = {
			CafeDoor = {
				lines = { "CAFÉ" },
				at = { -21.94, 2.0, 22.25 },
				normal = { 1.0, 0.0, 0.0 },
				up = { 0, 0, 1 },
				size = { 4.4, 0.75 },
				style = "brass",
			},
			StoreDoor = {
				lines = { "STOREROOM" },
				at = { -4.06, 3.0, 22.15 },
				normal = { -1.0, 0.0, 0.0 },
				up = { 0, 0, 1 },
				size = { 4.4, 0.75 },
				style = "brass",
			},
			StaffOnly = {
				lines = { "STAFF ONLY" },
				at = { -3.87, 11.6, 6.6 },
				normal = { -1.0, 0.0, 0.0 },
				up = { 0, 0, 1 },
				size = { 2.2, 0.7 },
				style = "brass",
			},
			GalleryCard = {
				lines = { "THE LONG GALLERY", "PORTRAITS OF THE", "MUSEUM'S FOUNDERS" },
				at = { -18.0, 45.052, 3.324 },
				normal = { 0.0, 0.5736, 0.8192 },
				up = { -0.0, -0.8192, 0.5736 },
				size = { 2.3, 1.4 },
				style = "card",
			},
		},
	},
	-- THE TOMB TUNNEL (2026-11-25): Egypt to the Café. Sandstone ashlar over a granite plinth,
	-- Egypt's block border, a painted band of glyph columns, a striped cornice, a lapis ceiling
	-- between stone beams, flagstones with drifted sand; a coffin lid on a stone block, four
	-- canopic jars on a ledge, brass museum lamps. Anchor: world (-110, 2797.5).
	TombTunnel = {
		anchor = Vector2.new(120, 195),
		solid = { "Solid", "Ceiling" }, -- the coffin and its block, the jars' ledge, the card, the lamps
		glow = { "LampGlow" },
		lights = {
			{
				kind = "Glow",
				at = { 2, 15.35, 12.75 },
				range = 13,
				brightness = 0.75,
				size = { 2.5 },
			},
			{
				kind = "Glow",
				at = { 16, 15.35, 12.75 },
				range = 13,
				brightness = 0.75,
				size = { 2.5 },
			},
			{
				kind = "Glow",
				at = { -8, 5.65, 12.75 },
				range = 13,
				brightness = 0.75,
				size = { 2.5 },
			},
			{
				kind = "Glow",
				at = { 8, -15.35, 12.75 },
				range = 13,
				brightness = 0.75,
				size = { 2.5 },
			},
			{
				kind = "Glow",
				at = { 20.85, 6, 12.75 },
				range = 13,
				brightness = 0.75,
				size = { 2.5 },
			},
			{
				kind = "Glow",
				at = { 20.85, -11, 12.75 },
				range = 13,
				brightness = 0.75,
				size = { 2.5 },
			},
		},
		lightStops = {
			{ at = { 7.85, 16.825, 12 }, size = { 29.3, 0.35, 24 } },
			{ at = { -22.325, 10.675, 12 }, size = { 0.35, 12.65, 24 } },
			{ at = { -7.325, 4.175, 12 }, size = { 30.35, 0.35, 24 } },
			{ at = { 7.675, 0, 12 }, size = { 0.35, 8, 24 } },
			{ at = { -2.325, -4.175, 12 }, size = { 20.35, 0.35, 24 } },
			{ at = { -12.325, -10.675, 12 }, size = { 0.35, 12.65, 24 } },
			{ at = { 12.7, -16.825, 12 }, size = { 19.6, 0.35, 24 } },
			{ at = { 22.325, 0, 12 }, size = { 0.35, 33.3, 24 } },
			{ at = { 0, 10.5, 23.47 }, size = { 45, 13, 0.1 } },
			{ at = { 15, -6.5, 23.47 }, size = { 15, 21, 0.1 } },
			{ at = { -2.5, -10.5, 23.47 }, size = { 20, 13, 0.1 } },
			{ at = { 0, 10.5, 0.1 }, size = { 45, 13, 0.2 } },
			{ at = { 15, -6.5, 0.1 }, size = { 15, 21, 0.2 } },
			{ at = { -2.5, -10.5, 0.1 }, size = { 20, 13, 0.2 } },
		},
		signs = {
			CoffinCard = {
				lines = { "COFFIN LID", "OF A TEMPLE SINGER" },
				at = { 17.982, -7.451, 3.324 },
				normal = { -0.1962, 0.539, 0.8192 },
				up = { 0.2802, -0.7698, 0.5736 },
				size = { 2.3, 1.4 },
				style = "card",
			},
			ToCafe = {
				lines = { "TO THE CAFÉ" },
				at = { -15.0, 4.51, 8.0 },
				normal = { 0.0, 1.0, 0.0 },
				up = { 0, 0, 1 },
				size = { 5.6, 1.0 },
				style = "card",
			},
			ToEgypt = {
				lines = { "TO ANCIENT EGYPT" },
				at = { -2.5, -4.51, 9.5 },
				normal = { 0.0, -1.0, 0.0 },
				up = { 0, 0, 1 },
				size = { 5.6, 1.0 },
				style = "card",
			},
		},
	},
} :: { [string]: ModelledRoom }

-- LIGHTING (2026-11-24, the user: "can we do it like blender renders"): inside the museum each
-- screen switches to this night look (controllers/MuseumLighting), matched in Play against the
-- Blender previews of the Foyer: dark cool ambient, no sun, muted colour; the light comes
-- from the rooms' own lamps and moonlight (Modelled[...].lights). Leaving the museum puts
-- Monster Delivery's daylight back. The Bloom/ColorCorrection values go on the Sky service's
-- effects (Sky_BloomEffect, Sky_ColorCorrectionEffect) while inside.
-- DAY AND NIGHT (the user, 2026-11-24): players vote before a round for a day map or a night
-- map. THIS look is the NIGHT map (dark, you need the torch). The DAY map is MuseumLayout.DayLighting
-- below, shown when MuseumLayout.MapMode is "Day" (controllers/MuseumLighting). The vote is
-- still to build.
MuseumLayout.Lighting = {
	ClockTime = 0,
	-- dark, not pitch black: a room's shape and big exhibits show without a torch, but you still
	-- need it to see properly ("it should be black, but maybe not so pitch dark black", then at
	-- 64,68,92 "too light, there's no need even for the torch": "a balanced middle ground", the
	-- user, 2026-11-24; at first 30,34,50 / 18,22,36; then 44,48,68 "still a bit too well...
	-- just a tiny bit more"; at 38,42,60 "a bit too dark... a nice middle ground" between the two;
	-- at that middle 41,45,64 "just a bit more brighter again"; at 43,47,66 "brighten the dark
	-- rooms just a bit more")
	-- (inside the museum the murder tour's brighter look, MuseumLayout.TourLighting below, goes
	-- over this one; this one stays for the lobby, under its day brightness)
	Brightness = 0.4,
	Ambient = Color3.fromRGB(46, 50, 70),
	OutdoorAmbient = Color3.fromRGB(29, 33, 49),
	EnvironmentDiffuseScale = 0.15,
	EnvironmentSpecularScale = 0.25,
	ExposureCompensation = 0,
	ColorShift_Top = Color3.new(0, 0, 0),
	ColorShift_Bottom = Color3.new(0, 0, 0),
}
-- THE DAY MAP's look: the night look above with only these changed (the rest, the effects and the
-- lamps stay). It is the brightened view set up in Play for screenshots of the Space room's stairs,
-- which the user picked as the day mode (2026-11-24: "how you had brightened it so I could see
-- around the staircase, that's the day mode"): eerie, but no torch needed.
MuseumLayout.DayLighting = {
	Ambient = Color3.fromRGB(170, 170, 185),
	ExposureCompensation = 0.6,
}
-- THE MAP'S PICTURE (controllers/Night/map): the whole finished museum straight down, roofs left
-- out, flat-lit; tools/blender/render_map.py renders it (Desktop/Roblox Assets/Skullduggery/
-- Museum/MuseumMap.png) and the user uploads it. Re-render and re-upload when a room changes.
MuseumLayout.MapImage = "rbxassetid://104981756910086"
MuseumLayout.MapImageSize = { 1024, 734 } -- its pixels, as rendered and uploaded

-- "Day" (DayLighting over the night look) or "Night". EVERY MAP IS AT NIGHT (the user,
-- 2026-11-25: "all maps should just be at night. I think they look way better that way"): no
-- day/night vote. "Day" stays only for walking a map through in review.
MuseumLayout.MapMode = "Night"
MuseumLayout.LightingEffects = {
	Sky_ColorCorrectionEffect = {
		Saturation = -0.2,
		Contrast = 0.08,
		Brightness = 0,
		TintColor = Color3.fromRGB(232, 238, 255),
	},
	Sky_BloomEffect = { Intensity = 0.6 },
	-- darkness that deepens with distance: close by a room is at the Ambient level above, further
	-- off it fades toward black, so what's down a corridor is hard to make out and the killer can
	-- creep up ("further away, now it lowers even a bit more. Still not pitch black, but definitely
	-- not easy to see what's beyond", the user, 2026-11-24). Black, or the haze glows grey.
	Sky_Atmosphere = {
		Density = 0.4, -- (the museum's tour look thins it: MuseumLayout.TourLightingEffects)
		Offset = 0,
		Color = Color3.new(0, 0, 0),
		Decay = Color3.new(0, 0, 0),
		Glare = 0,
		Haze = 0,
	},
	SunRays = { Enabled = false },
}

-- THE MURDER TOUR'S LOOK INSIDE THE MUSEUM (2026-12-06, third pass; the user, twice: "the rooms
-- are still too dark"): every room evenly lit with the lights on, like the user's Society of
-- Suspects screenshots, and dark only in the blackout (controllers/Night/blackout). It goes over
-- MuseumLayout.Lighting / LightingEffects inside the museum only (controllers/MuseumLighting); the
-- lobby keeps those. Measured on the same camera shots (CIE L*, the 3D part of the screen): their
-- screenshots 15 to 29; the Baths were 3.6 under the old look, and are 20.7 under this one (the
-- Dino Hall 35.3, the Cafe 17.7). Warm grey, not blue: lamplight. The haze is nearly gone and the
-- grade near neutral, so a big room's far end and the rooms' own colours read.
-- DARKER AGAIN, EERIE (the user, 2026-12-07, thirteenth pass: "make the rooms in at the museum
-- also a bit darker, like in the lobby, so they have that eerie feeling. Not like I'm blind, but
-- eerie"): less ambient and exposure, a cooler grade like the lobby's, and a dark haze back that
-- deepens a big room's far end. Was Brightness 1, Ambient 165,155,150, exposure 0.5, haze 0.03.
-- Compared in Play on one camera in the Viking Hall: 0.6 / 118,112,118 / exposure 0.2 / haze 0.2
-- left the floor near black ("not like I'm blind"); this middle keeps floor, tables and the far
-- wall readable, a clear step darker.
MuseumLayout.TourLighting = {
	Brightness = 0.8,
	-- (only just dimmer than it was, 140,132,136 at 0.3: looked at side by side, the lamp everyone
	-- carries shows as it is, and a real dimming lost the dark-floored rooms; the user, 2026-12-26:
	-- "don't make it too dark")
	Ambient = Color3.fromRGB(132, 124, 129),
	OutdoorAmbient = Color3.fromRGB(110, 112, 124),
	EnvironmentDiffuseScale = 0.5,
	EnvironmentSpecularScale = 0.35,
	ExposureCompensation = 0.28,
}
-- the tutorial's room, over it (controllers/Practice)
MuseumLayout.PracticeLighting = {
	Ambient = Color3.fromRGB(165, 156, 156),
	ExposureCompensation = 0.55, -- (it was 1.1 before everyone had a lamp: with one it burnt white)
}
MuseumLayout.TourLightingEffects = {
	Sky_ColorCorrectionEffect = {
		Saturation = -0.1,
		Contrast = 0.08,
		TintColor = Color3.fromRGB(242, 244, 255),
	},
	Sky_Atmosphere = { Density = 0.12 },
}
-- a glowing shade: Neon draws its colour much brighter, and the museum's cool colour correction
-- pushes it toward yellow, so it is set a deep amber (tuned in Play 2026-11-24)
MuseumLayout.ShadeColor = Color3.fromRGB(225, 112, 50)
-- a lit shade's halo ("Glow" lights): warm amber, candle-warm against the night
MuseumLayout.GlowColor = Color3.fromRGB(255, 168, 86)

-- THE MIRROR'S ROOM (2026-11-24): the modelled Foyer as its mirror shows it, a reflected copy
-- exported by museum_rooms.py (mirror_room) and imported into
-- ReplicatedStorage.Skullduggery.Rooms.<MirrorRoom> (the mirror is drawn by each screen, so the
-- client must be able to see it). Placed exactly like the room it reflects.
MuseumLayout.MirrorRoom = { room = "Foyer", model = "FoyerMirror" }
-- (The mirror's peeker went 2026-11-29; its model, ReplicatedStorage.Skullduggery.MirrorPeeker,
-- is the haunts' bones now: controllers/Night/haunts.)

-- THE SKULL OF THE MONTH, IN THE MIRROR (the user, 2026-11-24: "the skeleton in the case...
-- in the mirror only it spins and then looks at me with its eyes glowing red. But in normal, it
-- doesn't do that"). The reflected room has the case's skull and two eye dots as their own
-- meshes (<MirrorRoom>_CaseSkull, _CaseEyes; museum_rooms.py split_case_skull). Look into the
-- mirror and it whirls round on its cushion, stops facing you and its eyes light red; it keeps
-- watching you while you look. Look away and it's back as it was.
MuseumLayout.MirrorSkull = {
	lookSeconds = 0.6, -- looking at the mirror this long sets it off
	turns = 2, -- whole turns before it stops on you
	spinSeconds = 1.3,
	followRate = 6, -- how fast it keeps turning to follow you (per second, eased)
	eyeColor = Color3.fromRGB(255, 28, 20),
	eyeLight = 3, -- the red glow's brightness, at full
	eyeRange = 5, -- studs
	eyeFade = 0.35, -- seconds for the eyes to light, at the end of the spin
	-- one of three scares per look (controllers/Mirror): the first look always gets one, later
	-- looks this often (the user, 2026-11-25: "if it's done it once, let it be a 50% chance")
	chance = 0.5,
	-- a look ends only after looking away this long: stepping back and forth set it off "again
	-- and again" (the user, 2026-11-25)
	lookAwaySeconds = 2,
	-- the Founder's head turns about its neck: the bust's axis in the reflected room's Blender
	-- (x, y) (museum_rooms.py split_founder_bust: the bust at (-47.5, 13.5), mirrored about y -20)
	bustNeck = { -47.5, -53.5 },
	-- the three founders' portraits' eye sockets in the real Foyer's Blender (x, y, z), a little in
	-- front of the paper (museum_rooms.py portrait_eyes); the mirror lights a red dot on each
	portraitEyes = {
		{ -38.347, 18.6, 14.813 },
		{ -20.419, 18.6, 14.932 },
		{ -2.322, 18.6, 14.755 },
	},
	portraitEyeSize = 0.45, -- studs across
}

-- EYES IN THE DARK (controllers/GlowEyes): a modelled room's glowEyes light up while a torch
-- shines on them (the user, 2026-11-24: the T. rex's eyes), the same red as the mirror skull's
MuseumLayout.GlowEyes = {
	color = Color3.fromRGB(255, 28, 20),
	light = 2.5, -- the red light's brightness, lit
	range = 4, -- its reach, studs
	coneDegrees = 16, -- how far off a beam's middle an eye still counts as shone on
	reach = 70, -- studs: no further than a torch's light carries
	skullDepth = 1.2, -- the eye is this deep in the skull, so the check stops short of it
	holdSeconds = 0.25, -- stays lit this long after the beam leaves
	fadeInSeconds = 0.25,
	fadeOutSeconds = 0.8,
}

-- the Foyer mirror (2026-11-24): plan point on the south wall's line; studs for the rest.
-- Its window is the last entry in Openings; each client draws the reflection (Mirror).
MuseumLayout.Mirror = { at = Vector2.new(255, 460), width = 14, bottom = 1, top = 15 }

-- THE SECURITY DESK (the user, 2026-11-25): in the Storeroom, the one dead end. The monitors
-- (build_storeroom) glow yellow while nobody watches; press E at the desk and, on your screen,
-- each turns green and shows its room from above and how many skeletons are in it, never who
-- (services/Cctv counts, controllers/Cctv draws). Positions are Blender (x, y, z) from the
-- room's centre, like lights.
MuseumLayout.Cctv = {
	room = "Storeroom",
	-- the prompt: at standing eye height (head 6.8 over the floor) in the middle of the bank, so
	-- it shows where you look at the screens, not down on the desk (the user, 2026-11-25)
	desk = { 18.9, 7, 6.8 },
	reach = 10, -- studs from the desk past which watching stops
	every = 1, -- seconds between head counts
	-- the screens face -x; face = the x just in front of them, size = each screen across and up
	face = 20.4,
	size = { 2.8, 1.9 }, -- a little over the modelled screen, inside its black bezel
	screens = { -- at = (y, z); left to right, top row first, as labelled on the model
		{ area = "DinoHall", at = { 12.25, 10.05 } },
		{ area = "Egypt", at = { 8.75, 10.05 } },
		{ area = "Space", at = { 5.25, 10.05 } },
		{ area = "Cafe", at = { 1.75, 10.05 } },
		{ area = "OceanHall", at = { 12.25, 7.25 } },
		{ area = "Baths", at = { 8.75, 7.25 } },
		{ area = "Foyer", at = { 5.25, 7.25 } },
		{ area = "Viking", at = { 1.75, 7.25 } },
		{ area = "TombTunnel", at = { 12.25, 4.45 } },
		{ area = "LongGallery", at = { 8.75, 4.45 } },
		{ area = "Storeroom", at = { 5.25, 4.45 } },
		{ at = { 1.75, 4.45 } }, -- NO SIGNAL
	} :: { { area: string?, at: { number } } },
	-- the camera while watching: back in the room, square on to the whole bank
	eye = { 13, 7, 7.2 },
	look = { 20.4, 7, 7.2 },
	bank = { 14.8, 9.4 }, -- how much it must fit, across and up
}

return MuseumLayout
