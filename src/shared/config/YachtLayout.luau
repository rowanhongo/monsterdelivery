--!strict
-- config/YachtLayout  (Skullduggery: map 2, THE YACHT)
--
-- The second tour map (the user, 2026-12-21: the forest "didn't feel like a murder mystery type
-- game... make it a yacht map instead... It should feel like it's a yacht sailing... upper deck,
-- maybe you see the water as it's sailing through... just the parts that are visible"). A classic
-- 1930s motor yacht, the S.Y. NOCTURNE, steaming through the night: teak decks, mahogany, brass,
-- a navy hull, a buff funnel. docs/skeleton/yacht-map.md is the plan.
--
-- ONE WALKABLE DECK. Every tour room is on the main deck, 28 studs above the sea (the tour's floor
-- checks read Origin.Y, one level per map). Over it the upper deck, the funnel and the mast, and
-- under it the hull and its portholes, are scenery to look at, never walked. The two open decks,
-- the SUN DECK at the stern and the BOW, look down over the rail at the water going by.
-- Every door opens (2026-12-24, free roam): services/Doors hangs them, they swing for whoever comes.
--
-- Same shape of data as config/MuseumLayout where the tour reads it (Scale, Origin, Rooms, Doors).
-- PLAN UNITS ARE STUDS (Scale 1): x toward the bow (world +X, east), y toward starboard (world +Z),
-- (0, 0) at Origin, the stern's port corner. The ship heads east; port is north.
-- services/Yacht builds the collision and places the modelled ship (tools/blender/yacht.py,
-- the same plan numbers); controllers/YachtSail makes it sail (wake, spray, the coast going by).

local YachtLayout = {}

YachtLayout.Scale = 1
-- far east of the lobby and well clear of everything else, so the open sea round it is empty
YachtLayout.Origin = Vector3.new(4400, 600, -1500)
YachtLayout.Size = Vector2.new(540, 130) -- plan units: the hull, stern to bow tip, and its beam

YachtLayout.Beam = 130
YachtLayout.Length = 540
YachtLayout.Freeboard = 28 -- the main deck above the water
-- the hull at the waterline (tools/blender/yacht.py hull_pt): the clipper stem rakes back to meet the
-- water this far along, the counter stern overhangs it to here, and the sides tuck in this much
YachtLayout.Stem = 501
YachtLayout.Counter = 24
YachtLayout.Tuck = 5
YachtLayout.Ceiling = 26 -- the rooms' ceilings (a jump reaches ~22, MuseumLayout.Clearance 24)
YachtLayout.WallHeight = 40 -- the open decks' invisible wall over the rail
YachtLayout.Rail = 4 -- the rail's height (the wall stands on its line)

-- THE HULL'S OUTLINE in plan: half its beam at x. Parallel from the stern's quarters to x 380,
-- then a fine bow drawn to a point at x 540; the stern's corners rounded off.
function YachtLayout.halfBeam(x: number): number
	local h = YachtLayout.Beam / 2
	if x < 0 or x > YachtLayout.Length then
		return 0
	elseif x < 18 then
		-- the rounded stern: a quarter circle into the transom
		local t = (18 - x) / 18
		return h - 18 * (1 - math.sqrt(1 - t * t))
	elseif x <= 380 then
		return h
	end
	local t = (x - 380) / (YachtLayout.Length - 380)
	return h * (1 - t * t)
end

-- the deck's walkable edge (the rail's line): the hull, `inset` studs in
function YachtLayout.outline(inset: number, step: number?): { Vector2 }
	local mid = YachtLayout.Beam / 2
	local pts: { Vector2 } = {}
	local s = step or 6
	local x = inset
	local side: { Vector2 } = {}
	while x < YachtLayout.Length - inset do
		local h = YachtLayout.halfBeam(x) - inset
		if h <= 0.5 then
			break
		end
		table.insert(side, Vector2.new(x, h))
		x += s
	end
	for _, p in side do
		table.insert(pts, Vector2.new(p.X, mid - p.Y))
	end
	local tip = side[#side]
	table.insert(pts, Vector2.new(tip.X + 2, mid))
	for k = #side, 1, -1 do
		table.insert(pts, Vector2.new(side[k].X, mid + side[k].Y))
	end
	return pts
end

export type Room = {
	name: string,
	label: string,
	box: { number }, -- x, y, w, h in plan units (studs)
	color: Color3, -- its floor (the travel map's patch)
	ceiling: number,
	open: boolean?, -- an open deck: sky overhead, the rail its outside wall
}

local function c(h: string): Color3
	return Color3.fromHex(h)
end

-- (a floor stays darker than the bones, MuseumLayout.MaxFloorLuminance)
local TEAK = c("#5A4330")
YachtLayout.Rooms = {
	{ name = "SunDeck", label = "SUN DECK", box = { 6, 6, 82, 118 }, color = TEAK, open = true },
	{ name = "Saloon", label = "GRAND SALOON", box = { 88, 6, 92, 118 }, color = c("#4A2A2E") },
	{ name = "Dining", label = "DINING ROOM", box = { 180, 6, 72, 59 }, color = c("#3A2A22") },
	{ name = "Bar", label = "COCKTAIL BAR", box = { 180, 65, 72, 59 }, color = c("#2E2A3A") },
	{ name = "Library", label = "LIBRARY", box = { 252, 6, 72, 59 }, color = c("#2E3A2E") },
	{ name = "Galley", label = "GALLEY", box = { 252, 65, 72, 59 }, color = c("#3A3E40") },
	{ name = "Suite", label = "MASTER SUITE", box = { 324, 6, 80, 118 }, color = c("#3A2A3A") },
	{ name = "Bridge", label = "THE BRIDGE", box = { 404, 16, 48, 98 }, color = c("#2E3440") },
	{ name = "Bow", label = "BOW", box = { 452, 20, 76, 90 }, color = TEAK, open = true },
} :: { any }
for _, r in YachtLayout.Rooms do
	r.ceiling = if r.open then YachtLayout.WallHeight else YachtLayout.Ceiling
end

-- THE DOORS between rooms (MuseumLayout's shape: a = b, the middle of the doorway in plan, the
-- axis it's walked along, its clear width between the linings). `deck`: out onto an open deck, so
-- its leaves are glazed teak; the rest are mahogany with a round light (services/Doors).
local function door(a: string, b: string, x: number, y: number, axis: string, deck: boolean?)
	return { a = a, b = b, at = Vector2.new(x, y), axis = axis, width = 11, deck = deck }
end
YachtLayout.DoorHeight = 19.5 -- the doorways' clear height (tools/blender/yacht.py DOOR_TOP)
YachtLayout.Doors = {
	door("SunDeck", "Saloon", 88, 65, "x", true),
	door("Saloon", "Dining", 180, 35, "x"),
	door("Saloon", "Bar", 180, 95, "x"),
	door("Dining", "Bar", 216, 65, "y"),
	door("Dining", "Library", 252, 35, "x"),
	door("Bar", "Galley", 252, 112, "x"),
	door("Library", "Galley", 288, 65, "y"),
	door("Library", "Suite", 324, 35, "x"),
	door("Galley", "Suite", 324, 95, "x"),
	door("Suite", "Bridge", 404, 30, "x"),
	door("Bridge", "Bow", 452, 100, "x", true),
}

-- THE FURNITURE'S COLLISION: boxes per room, written by tools/blender/yacht.py with the model
-- (config/YachtBlocks: { x, y, w, h, z0, z1 } in plan studs above the deck)
YachtLayout.Blocks =
	require(script.Parent:WaitForChild("YachtBlocks")) :: { [string]: { { number } } }

-- THE POOL on the sun deck: terrain water in a tiled basin (services/Yacht fills it; nobody is
-- placed in it, the tour's spots skip it)
YachtLayout.Pool = { box = { 28, 56, 24, 16 }, top = 2.4 }

-- (MuseumLayout's other areas: none on board)
YachtLayout.Corridors = {}
YachtLayout.Openings = {}
YachtLayout.Insets = {}

-- THE TOUR ON THIS MAP: where it starts, and the rest in any order (services/Night goes round)
YachtLayout.FirstRoom = "SunDeck"
-- the trip map's and clue card's picture: every room shot straight down, ceilings cut away, put
-- together on config/Maps' frame (tools/blender/yacht.py -- minimap, then tools/blender/yacht_map.py)
YachtLayout.MapImage = "rbxassetid://98245940130162"
YachtLayout.MapImageSize = { 1024, 231 } -- its pixels, as rendered and uploaded
-- where the tour comes aboard: forward on the sun deck, by the saloon's doors (its middle is the pool)
YachtLayout.Arrive = Vector2.new(72, 65)

-- THE SEA (services/Yacht): Roblox terrain water round the ship out past the fog, its top the
-- waterline. Tinted and waved for the night (controllers/YachtSail sets the terrain's water look
-- on each screen while it's here).
YachtLayout.Sea = {
	top = -28, -- studs from the deck (the waterline)
	depth = 32,
	reach = 1200, -- studs past the hull every way (out into the haze: no edge in sight)
	color = Color3.fromRGB(22, 58, 78), -- lifted from (14, 38, 52): it read black through the windows
	transparency = 0.35,
	reflectance = 0.4,
	waveSize = 0.45,
	waveSpeed = 18,
	-- what the big windows see (the user, 2026-12-21: "big windows that see the water... see the
	-- water forming"): the rail hides the water within ~100 studs of the side, so the life is out
	-- there. Whitecaps (a lumpy lip, a cloud of foam behind it, loose flecks: about 10 parts each) form,
	-- break and stream aft at the ship's speed; moonlight glints twinkle on the wave tops. Per side,
	-- between `near` and `far` studs out from the hull.
	-- (about 6 parts each within 200 studs, 2 beyond: ~600 in all. Measured 2026-12-22: the cost
	-- goes with the number of parts, about 5 ms a frame at 1,000 in Studio)
	crests = 80,
	glints = 30,
	near = 45, -- the bulwark hides the water closer in than this, from a window
	far = 480,
}

-- SAILING (controllers/YachtSail): the ship stands still and the world goes by: the wake and bow
-- waves scroll along the hull, spray at the stem, and buoys, rocks, islands and a lighthouse pass
-- down the sides at the ship's speed and come round again.
YachtLayout.Sail = {
	speed = 26, -- studs a second
	wind = Vector3.new(-26, 0, 2), -- workspace.GlobalWind while here: clouds and spray stream aft
	-- looped while on board: a big ship's wash, thick water moving past the hull, no engine, horns or
	-- gulls (Pro Sound Effects "Ship Stern Wash 2"; the fishing boat's bow wash before it "sounds so
	-- bad", the user 2026-12-21)
	sounds = {
		wash = { id = "rbxassetid://9112871350", volume = 0.3 },
	},
}

-- THE TRAVEL MAP's colours when it's drawn from the plan (ui/TourMapArt): night sea round the
-- rooms, teak for the ways between them
YachtLayout.MapGround = Color3.fromHex("#12202C")
YachtLayout.MapLane = Color3.fromHex("#5A4330")

-- THE LOOK (controllers/MuseumLighting): the museum's tour look, these over it on board.
-- Moonlight on open water; the haze closes the sea's edge off.
YachtLayout.Lighting = {
	OutdoorAmbient = Color3.fromRGB(128, 136, 168),
	Brightness = 1.3,
	ExposureCompensation = 0.45,
}
YachtLayout.LightingEffects = {
	Sky_Atmosphere = {
		Density = 0.34,
		Offset = 0.1,
		Color = Color3.fromRGB(28, 36, 58),
		Decay = Color3.fromRGB(10, 14, 26),
		Glare = 0,
		Haze = 1.6,
	},
}
-- the camera is "on board" (this look, the sailing) inside this box
YachtLayout.Look = {
	lo = YachtLayout.Origin + Vector3.new(-200, -60, -200),
	hi = YachtLayout.Origin + Vector3.new(540 + 200, 160, 130 + 200),
}

return YachtLayout
