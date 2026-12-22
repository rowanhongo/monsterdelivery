--!strict
-- config/ForestLayout  (Skullduggery: map 2, THE NIGHT FOREST)
--
-- The second tour map (the user, 2026-12-21: "build it, but make everything outside. Just you're
-- surrounded by buildings and stuff where you're working, so it feels that way. Maybe hedges, you
-- can block stuff in different ways, boulders"). docs/skeleton/forest-map.md is the plan.
--
-- NINE CLEARINGS in a 3 x 3 grid, open to the night sky. Between them, a band of huts, hedges,
-- boulders and trees closes each one in like a room: an invisible wall runs round every clearing
-- just behind its dressing, so nobody walks out. Each pair of neighbouring clearings is joined by
-- a lane through the band with a shut wooden gate at each end. The gates never open: the tour
-- moves between stops by map, like the museum's (services/Night), and nobody is out here
-- between tours. The lanes are there so it looks like a place you walk through, and so the
-- travel map's arrow has a way to follow.
--
-- Same shape of data as config/MuseumLayout where the tour reads it (Scale, Origin, Rooms, Doors),
-- so util/MuseumAreas and the tour treat a clearing like a room. PLAN UNITS ARE STUDS here
-- (Scale 1): x east, y south (y becomes world +Z), (0, 0) at Origin.
-- services/Forest builds it from the Monster Delivery jungle kit in ServerStorage.Archive.

local ForestLayout = {}

ForestLayout.Scale = 1
-- far east of the lobby, past the end of its grass field (config/LobbyLayout.Outskirts reaches
-- 3,000 studs each way from x 0), so the open sky here never shows the field's underside. Ground
-- level with the museum's floor (y 600): the tour's floor checks read Origin.Y.
ForestLayout.Origin = Vector3.new(4400, 600, 2300)
ForestLayout.Size = Vector2.new(480, 456) -- plan units: the clearings and their bands

ForestLayout.Clearing = Vector2.new(80, 72) -- every clearing, studs
ForestLayout.Band = 60 -- studs between two clearings (huts back to back, the lane between)
ForestLayout.Margin = 60 -- studs round the outside before the forest takes over
ForestLayout.Lane = 14 -- a lane's width, studs (the gate's too)
ForestLayout.WallHeight = 40 -- the invisible wall round each clearing (a jump reaches ~22)

-- columns west to east, rows north to south: each clearing's grid cell
local function cell(col: number, row: number): { number }
	local C, B, M = ForestLayout.Clearing, ForestLayout.Band, ForestLayout.Margin
	return { M + col * (C.X + B), M + row * (C.Y + B), C.X, C.Y }
end

export type Clearing = {
	name: string,
	label: string,
	box: { number }, -- x, y, w, h in plan units (studs)
	color: Color3, -- the ground under it
	ceiling: number, -- studs: how high the floor checks look down from (open sky)
	col: number,
	row: number,
}

local function c(h: string): Color3
	return Color3.fromHex(h)
end

-- (a floor stays darker than the bones, MuseumLayout.MaxFloorLuminance)
local GRASS = c("#3E5C34")
local DIRT = c("#6A5034")

ForestLayout.Rooms = {
	{ name = "Campfire", label = "CAMPFIRE", col = 1, row = 2, color = DIRT },
	{ name = "Cabins", label = "LOG CABINS", col = 0, row = 2, color = GRASS },
	{ name = "Ferns", label = "FERN HOLLOW", col = 2, row = 2, color = GRASS },
	{ name = "Gourds", label = "GOURD HUTS", col = 0, row = 1, color = GRASS },
	{ name = "BigTree", label = "GIANT TREE", col = 1, row = 1, color = GRASS },
	{ name = "Stilts", label = "STILT HUTS", col = 2, row = 1, color = DIRT },
	{ name = "Boulders", label = "CAVE MOUTH", col = 0, row = 0, color = c("#5A554C") },
	{ name = "Well", label = "OLD WELL", col = 1, row = 0, color = GRASS },
	{ name = "Tower", label = "WATCHTOWER", col = 2, row = 0, color = GRASS },
} :: { any }
for _, r in ForestLayout.Rooms do
	r.box = cell(r.col, r.row)
	r.ceiling = 40
end

-- the clearing at a grid cell
local byCell: { [string]: any } = {}
for _, r in ForestLayout.Rooms do
	byCell[r.col .. "," .. r.row] = r
end
function ForestLayout.at(col: number, row: number): any?
	return byCell[col .. "," .. row]
end

-- THE LANES: every pair of neighbouring clearings. A Door here (MuseumLayout's shape) is the
-- lane's middle, for the tour's route and the travel map; the gates themselves stand at the
-- lane's two ends (services/Forest)
ForestLayout.Doors = {}
for _, r in ForestLayout.Rooms do
	for _, step in { { 1, 0 }, { 0, 1 } } do
		local o = byCell[(r.col + step[1]) .. "," .. (r.row + step[2])]
		if o then
			local b, ob = r.box, o.box
			local at = if step[1] == 1
				then Vector2.new((b[1] + b[3] + ob[1]) / 2, b[2] + b[4] / 2)
				else Vector2.new(b[1] + b[3] / 2, (b[2] + b[4] + ob[2]) / 2)
			table.insert(ForestLayout.Doors, {
				a = r.name,
				b = o.name,
				at = at,
				axis = if step[1] == 1 then "x" else "y",
				width = ForestLayout.Lane,
			})
		end
	end
end

-- (MuseumLayout's other areas: none out here)
ForestLayout.Corridors = {}
ForestLayout.Openings = {}
ForestLayout.Insets = {}

-- THE TOUR ON THIS MAP: where it starts, and the rest in any order (services/Night goes round)
ForestLayout.FirstRoom = "Campfire"
ForestLayout.TourRooms =
	{ "Cabins", "Ferns", "Gourds", "BigTree", "Stilts", "Boulders", "Well", "Tower" }

-------------------------------------------------------------------------------------- the dressing

-- WHAT CLOSES EACH CLEARING IN. Each side of a clearing has two slots, one each side of its middle
-- (the lane's gate, or on an outside edge a third, middle slot). A slot is about 30 wide and 28
-- deep, just outside the clearing, and its piece faces into the clearing. Sides: N, E, S, W.
-- Pieces:
--   a hut from the jungle town (its name in ServerStorage.Archive...JungleTown: "Home_Cabin_1"...)
--   "hedge"    a clipped hedge wall with bushes along its foot
--   "boulders" a heap of rocks
--   "thicket"  bushes, ferns and banana plants under a tree
--   "woodpile" stacked logs by a chopping stump
--   "tents"    two canvas tents
--   "fence"    a split-rail fence with trees behind
--   "market"   a fruit stall (Market_01 / 02)
ForestLayout.Slots = {
	Campfire = {
		N = { "Market_01", "Market_02" },
		E = { "tents", "woodpile" },
		S = { "Home_Cabin_1", "fence", "tents" },
		W = { "woodpile", "tents" },
	},
	Cabins = {
		N = { "Home_Cabin_1", "Home_Stone_1" },
		E = { "woodpile", "Home_Cabin_1" },
		S = { "fence", "Home_Cabin_1", "woodpile" },
		W = { "Home_Stone_2", "hedge", "Home_Cabin_1" },
	},
	Ferns = {
		N = { "thicket", "hedge" },
		E = { "thicket", "boulders", "thicket" },
		S = { "hedge", "thicket", "boulders" },
		W = { "thicket", "hedge" },
	},
	Gourds = {
		N = { "House_08", "hedge" },
		E = { "Home_Tower_2", "thicket" },
		S = { "hedge", "House_01" },
		W = { "House_15", "boulders", "House_03" },
	},
	BigTree = {
		N = { "thicket", "thicket" },
		E = { "hedge", "boulders" },
		S = { "hedge", "thicket" },
		W = { "boulders", "hedge" },
	},
	Stilts = {
		N = { "House_10", "fence" },
		E = { "Home_Tower_1", "House_02", "thicket" },
		S = { "thicket", "House_16" },
		W = { "fence", "House_09" },
	},
	Boulders = {
		N = { "boulders", "cave", "boulders" },
		E = { "boulders", "thicket" },
		S = { "boulders", "hedge" },
		W = { "boulders", "thicket", "boulders" },
	},
	Well = {
		N = { "boulders", "thicket", "boulders" },
		E = { "fence", "thicket" },
		S = { "thicket", "hedge" },
		W = { "hedge", "boulders" },
	},
	Tower = {
		N = { "fence", "Lookout_01", "thicket" },
		E = { "Home_Tower_2", "boulders", "fence" },
		S = { "House_02", "fence" },
		W = { "thicket", "hedge" },
	},
}

-- THE CORNERS: where four bands cross (or the outside corners), each a big piece seen from every
-- clearing round it. Keyed by grid corner: "i,j" is the corner north-west of clearing (i, j), so
-- "1,1" sits between Gourds, BigTree, Boulders and Well. Kit names: a hut faces the clearing
-- `face` (its grid cell), anything else just stands there.
ForestLayout.Corners = {
	["1,1"] = { piece = "Home_Gourd_1", face = { 0, 1 } },
	["2,1"] = { piece = "Home_Stilt_1", face = { 2, 1 } },
	["1,2"] = { piece = "Home_Gourd_2", face = { 0, 1 } },
	["2,2"] = { piece = "Home_Stilt_2", face = { 2, 1 } },
	["0,0"] = { piece = "MegaTree_02" },
	["3,0"] = { piece = "MegaTree_01" },
	["0,3"] = { piece = "MegaTree_03" },
	["3,3"] = { piece = "MegaTree_02" },
	["0,1"] = { piece = "MegaTree_01" },
	["0,2"] = { piece = "MegaTree_03" },
	["3,1"] = { piece = "MegaTree_03" },
	["3,2"] = { piece = "MegaTree_01" },
	["1,0"] = { piece = "MegaTree_03" },
	["2,0"] = { piece = "MegaTree_02" },
	["1,3"] = { piece = "MegaTree_01" },
	["2,3"] = { piece = "MegaTree_03" },
}

-- THE GIANT TREE (its clearing's name): the kit's GiantTree just north of BigTree, beside the
-- lane to the Well, half in each, so both clearings look up at it
ForestLayout.GiantTree = { scale = 1.5, side = -1 } -- -1: west of the lane

-- the forest round it all: rings of the kit's trees out to here (studs past the margin)
-- (from just outside the plan: their crowns reach in over the empty outer half of the margin,
-- never over a clearing)
ForestLayout.Outer = { seed = 4111, reach = 170, count = 140, scale = { 0.9, 1.4 }, from = 12 }

-- THE LOOK (controllers/MuseumLighting): the museum's tour look, these over it out here
ForestLayout.Lighting = {
	-- moonlight on open ground: the museum's tour look left the clearings near black outdoors
	-- (tuned in Play 2026-12-21)
	OutdoorAmbient = Color3.fromRGB(150, 152, 175),
	Brightness = 1.4,
	ExposureCompensation = 0.55,
}
ForestLayout.LightingEffects = {}

-- THE COLOURS AT NIGHT: the kit is painted for a sunny day. Every piece is darkened and cooled
-- toward the lobby's night look (hue kept, saturation and value scaled)
ForestLayout.Night = { value = 0.62, saturation = 0.85 }

return ForestLayout
