--!strict
-- Yacht  (server service)  Skullduggery
--
-- OWNS: map 2, THE YACHT (the S.Y. NOCTURNE, config/YachtLayout), at server start:
--   * THE COLLISION, all invisible boxes: each room's deck, its walls (a gap at every doorway;
--     services/Doors hangs the doors, their leaves modelled with the ship) and its ceiling; round the two open decks a wall standing on the rail, high
--     over any jump; a box for each big piece of furniture (config/YachtBlocks, written by
--     tools/blender/yacht.py with the model, from the same plan numbers).
--   * THE SHIP: the model the user imports into ServerStorage.Skullduggery.Yacht (Yacht.fbx), put
--     in place by its two anchors. Nothing in it collides or takes rays; its glass is see-through
--     and its lamps glow (Neon), lighting nothing (the museum's rule: no late light pop-in).
--     Until it's imported the collision shows instead (a greybox), so the tour still runs.
--   * THE SEA: Roblox terrain water round the hull, out past the haze, and the sun deck's pool.
--     controllers/YachtSail makes it sail on each screen (the water's look, the wake, the coast).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Layout = require(ReplicatedStorage.Shared.config.YachtLayout)
local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("Yacht")

local Yacht = {}

local O = Layout.Origin
local BEAM, LENGTH = Layout.Beam, Layout.Length
local WALL = 1 -- the collision walls' thickness, centred on a room's wall line
local OPEN_DECK_X = { SunDeck = { 0, 88 }, Bow = { 452, LENGTH + 2 } } -- the rail's stretch for each

-- the lamps' colours (a glowing mesh is named <name>_Glow<swatch>: Saloon_GlowLamp)
local GLOW = {
	Lamp = Color3.fromRGB(226, 170, 96),
	LampRed = Color3.fromRGB(214, 52, 40),
	LampGreen = Color3.fromRGB(52, 178, 86),
	Window = Color3.fromRGB(214, 150, 74),
}
-- the doorways' gap in the collision: over the lintel, so a jump through one never catches your head
local GAP_HEIGHT = 23
local GLASS_SEE_THROUGH = 0.72

-- plan (x, y) and a height over the deck, to world
local function at(x: number, y: number, h: number?): Vector3
	return O + Vector3.new(x, h or 0, y)
end

local function box(parent: Instance, name: string, c: Vector3, size: Vector3, colour: Color3?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = true
	p.CanQuery = true
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Size = size
	p.CFrame = CFrame.new(c)
	p.Color = colour or Color3.fromHex("#D6CBB0")
	p.Transparency = 1
	p.Parent = parent
	return p
end

-- a box between two plan corners, z0..z1 over the deck
local function span(
	parent: Instance,
	name: string,
	x0: number,
	y0: number,
	x1: number,
	y1: number,
	z0: number,
	z1: number,
	colour: Color3?
): Part
	local a, b =
		at(math.min(x0, x1), math.min(y0, y1), z0), at(math.max(x0, x1), math.max(y0, y1), z1)
	return box(parent, name, (a + b) / 2, b - a, colour)
end

------------------------------------------------------------------------------------ the collision

-- a wall between two plan points (along x or y), open at every doorway on its line
local function wall(
	parent: Instance,
	x0: number,
	y0: number,
	x1: number,
	y1: number,
	h: number,
	shown: { BasePart }
)
	local alongX = y0 == y1
	local line = if alongX then y0 else x0
	local from, to = if alongX then x0 else y0, if alongX then x1 else y1
	local function piece(a: number, b: number, z0: number)
		if b - a < 0.05 then
			return
		end
		local w = if alongX
			then span(parent, "Wall", a, line - WALL / 2, b, line + WALL / 2, z0, h)
			else span(parent, "Wall", line - WALL / 2, a, line + WALL / 2, b, z0, h)
		table.insert(shown, w)
	end
	local gaps: { number } = {}
	for _, d in Layout.Doors do
		local on = if alongX then d.at.Y else d.at.X
		local mid = if alongX then d.at.X else d.at.Y
		if (d.axis == "y") == alongX and on == line and mid > from and mid < to then
			table.insert(gaps, mid - d.width / 2)
		end
	end
	table.sort(gaps)
	local width = Layout.Doors[1].width
	local at0 = from
	for _, g in gaps do
		piece(at0, g, 0)
		piece(g, g + width, GAP_HEIGHT)
		at0 = g + width
	end
	piece(at0, to, 0)
end

local function buildCollision(folder: Instance): { BasePart }
	local shown: { BasePart } = {} -- what the greybox shows when there's no model
	local seen: { [string]: boolean } = {}
	for _, r in Layout.Rooms do
		local b = r.box
		local x0, y0, x1, y1 = b[1], b[2], b[1] + b[3], b[2] + b[4]
		local room = Instance.new("Folder")
		room.Name = r.name
		room.Parent = folder
		local deck = OPEN_DECK_X[r.name]
		-- THE DECK under it (an open deck's reaches the rail all round), its top the tour's floor
		local floor = if deck
			then span(room, "Deck", deck[1], 0, deck[2], BEAM, -2, 0, r.color)
			else span(room, "Deck", x0, y0, x1, y1, -2, 0, r.color)
		table.insert(shown, floor)
		if not r.open then
			span(room, "Ceiling", x0, y0, x1, y1, r.ceiling, r.ceiling + 1)
		end
		-- ITS WALLS on its box's edges (a shared edge once): an open deck's only where it meets
		-- a deckhouse; across the whole beam, so the side decks are shut off too
		local edges = {
			{ x0, y0, x1, y0 },
			{ x0, y1, x1, y1 },
			{ x0, y0, x0, y1 },
			{ x1, y0, x1, y1 },
		}
		for _, e in edges do
			local key = table.concat(e, ",")
			if seen[key] then
				continue
			end
			local alongX = e[2] == e[4]
			local h = r.ceiling
			if deck then
				-- only the edge against a deckhouse: the sun deck's forward one, the bow's aft one
				local x = e[1]
				local against = not alongX
					and ((r.name == "SunDeck" and x == x1) or (r.name == "Bow" and x == x0))
				if not against then
					continue
				end
				seen[key] = true
				wall(room, x, 0, x, BEAM, Layout.WallHeight, shown)
				continue
			end
			seen[key] = true
			wall(room, e[1], e[2], e[3], e[4], h, shown)
		end
		-- THE FURNITURE: a solid box per piece
		for _, k in (Layout.Blocks :: any)[r.name] or {} do
			span(
				room,
				"Furniture",
				k[1],
				k[2],
				k[1] + k[3],
				k[2] + k[4],
				k[5],
				k[6],
				Color3.fromHex("#6B4E33")
			)
		end
	end
	-- THE RAIL round the open decks: a wall on the deck edge, high over any jump; the camera passes
	-- (no rays), so it can swing out over the water
	local rail = Instance.new("Folder")
	rail.Name = "Rail"
	rail.Parent = folder
	for name, xs in OPEN_DECK_X do
		local pts = Layout.outline(1.8, 4)
		for i, p in pts do
			local q = pts[i % #pts + 1]
			local mx = (p.X + q.X) / 2
			if mx < xs[1] - 1 or mx > xs[2] + 1 then
				continue
			end
			local d = q - p
			if d.Magnitude < 0.05 then
				continue
			end
			local mid = Vector2.new(mx, (p.Y + q.Y) / 2)
			local out = Vector2.new(d.Y, -d.X).Unit
			if
				(mid + out - Vector2.new(math.clamp(mid.X, 60, 470), BEAM / 2)).Magnitude
				< (mid - Vector2.new(math.clamp(mid.X, 60, 470), BEAM / 2)).Magnitude
			then
				out = -out
			end
			local c = mid + out * 1
			local w = box(
				rail,
				name .. "Rail",
				at(c.X, c.Y, Layout.WallHeight / 2),
				Vector3.new(d.Magnitude + 1.2, Layout.WallHeight, 2)
			)
			w.CFrame = CFrame.fromMatrix(w.Position, Vector3.new(d.X, 0, d.Y).Unit, Vector3.yAxis)
			w.CanQuery = false
		end
	end
	-- THE POOL: nobody is placed in it (rays see this; it doesn't collide: you can wade in)
	local pb = Layout.Pool.box
	local pool = span(folder, "PoolVolume", pb[1], pb[2], pb[1] + pb[3], pb[2] + pb[4], 0, 4)
	pool.CanCollide = false
	-- (and no bot's path goes through it: Night/bots)
	local keepOut = Instance.new("PathfindingModifier")
	keepOut.Label = "Pool"
	keepOut.Parent = pool
	return shown
end

------------------------------------------------------------------------------------ the sea

local function fillSea()
	local s = Layout.Sea
	local T = workspace.Terrain
	-- on the terrain's 4-stud grid, so the edges are clean
	local function g(v: number): number
		return math.floor(v / 4 + 0.5) * 4
	end
	local x0, x1 = g(O.X - s.reach), g(O.X + LENGTH + s.reach)
	local z0, z1 = g(O.Z - s.reach), g(O.Z + BEAM + s.reach)
	local top = O.Y + s.top
	local size = Vector3.new(x1 - x0, s.depth, z1 - z0)
	T:FillBlock(
		CFrame.new((x0 + x1) / 2, top - s.depth / 2, (z0 + z1) / 2),
		size,
		Enum.Material.Water
	)
	-- the pool: its basin is on the grid; the water stands to Pool.top over the deck
	local pb = Layout.Pool.box
	local a, b = at(pb[1], pb[2]), at(pb[1] + pb[3], pb[2] + pb[4])
	T:FillBlock(
		CFrame.new((a.X + b.X) / 2, O.Y + Layout.Pool.top / 2, (a.Z + b.Z) / 2),
		Vector3.new(b.X - a.X, Layout.Pool.top, b.Z - a.Z),
		Enum.Material.Water
	)
end

------------------------------------------------------------------------------------ the ship

-- the imported ship, turned and moved so its anchor sits on the plan's origin, its bow along +X
local function placeShip(model: Model): boolean
	local a = model:FindFirstChild("Yacht_Anchor", true) :: BasePart?
	local bow = model:FindFirstChild("Yacht_AnchorBow", true) :: BasePart?
	if a == nil or bow == nil then
		log:warn("the yacht model has no anchors: not placed")
		return false
	end
	-- a wrong size on import (its unit scale): put it right by the anchors' 100 studs
	local d = bow.Position - a.Position
	local flat = Vector3.new(d.X, 0, d.Z)
	if math.abs(flat.Magnitude - 100) > 0.5 then
		model:ScaleTo(model:GetScale() * 100 / flat.Magnitude)
		d = bow.Position - a.Position
		flat = Vector3.new(d.X, 0, d.Z)
	end
	local turn = CFrame.Angles(0, math.atan2(flat.Z, flat.X), 0)
	model:PivotTo(CFrame.new(O) * turn * CFrame.new(-a.Position) * model:GetPivot())
	-- starboard must come out on +Z (a mirrored import would put it on -Z)
	local green = model:FindFirstChild("Yacht_Glow3LampGreen", true) :: BasePart?
	if green and green.Position.Z < O.Z + BEAM / 2 then
		log:warn("the yacht model came in mirrored: starboard is on the wrong side")
	end
	for _, d2 in model:GetDescendants() do
		if d2:IsA("BasePart") then
			d2.Anchored = true
			d2.CanCollide = false
			d2.CanQuery = false
			d2.CanTouch = false
			local name = d2.Name
			if name == "Yacht_Anchor" or name == "Yacht_AnchorBow" then
				d2.Transparency = 1
			elseif string.find(name, "_Glass", 1, true) then
				d2.Transparency = GLASS_SEE_THROUGH
				d2.CastShadow = false
			else
				local swatch = string.match(name, "_Glow%d?(%a+)$")
				local colour = swatch and GLOW[swatch]
				if colour then
					if d2:IsA("MeshPart") then
						d2.TextureID = "" -- Neon draws the part's own colour, not the texture
					end
					d2.Material = Enum.Material.Neon
					d2.Color = colour
					d2.CastShadow = false
				end
			end
		end
	end
	return true
end

-- THE DOORS' LEAVES, modelled with the ship (tools/blender/yacht.py door_leaves) off its port side,
-- and taken out of it here for services/Doors to hang copies of. Each one's pivot is its hinge, on
-- the floor, the leaf reaching along the pivot's X.
local LEAVES = { Inside = -40, Deck = -50 } -- plan y; their hinges at plan x 100
local leaves: { [string]: Model } = {}
local function takeLeaves(ship: Model)
	for kind, y in LEAVES do
		local leaf = Instance.new("Model")
		leaf.Name = "Leaf" .. kind
		for _, name in { "Yacht_Leaf" .. kind, "Yacht_Leaf" .. kind .. "_Glass" } do
			local p = ship:FindFirstChild(name, true)
			if p then
				p.Parent = leaf
			end
		end
		if #leaf:GetChildren() == 0 then
			log:warn("the ship has no door leaves: import Yacht.fbx again", { kind = kind })
			continue
		end
		leaf.WorldPivot = CFrame.new(at(100, y))
		leaves[kind] = leaf
	end
end

-- a door leaf to copy ("Inside" or "Deck"); nil without the model
function Yacht.leaf(kind: string): Model?
	return leaves[kind]
end

function Yacht.init() end

function Yacht.start()
	local t0 = os.clock()
	local model = Instance.new("Model")
	model.Name = "Yacht"
	local collision = Instance.new("Folder")
	collision.Name = "Collision"
	collision.Parent = model
	local shown = buildCollision(collision)

	local store = ServerStorage:FindFirstChild("Skullduggery")
	local src = store and store:FindFirstChild("Yacht")
	if src and src:IsA("Model") then
		local ship = src:Clone()
		ship.Name = "Ship"
		if placeShip(ship) then
			takeLeaves(ship)
			ship.Parent = model
		else
			ship:Destroy()
			src = nil
		end
	else
		src = nil
	end
	if src == nil then
		-- THE GREYBOX: no model yet, so the collision shows
		log:warn("no ServerStorage.Skullduggery.Yacht: the greybox stands in")
		for _, p in shown do
			p.Transparency = 0
		end
		for _, p in model:GetDescendants() do
			if p:IsA("BasePart") and p.Name == "Furniture" then
				p.Transparency = 0
			end
		end
	end
	fillSea()
	model.Parent = workspace
	log:info("yacht built", {
		seconds = math.floor((os.clock() - t0) * 10) / 10,
		modelled = src ~= nil,
		parts = #model:GetDescendants(),
	})
end

return Yacht
