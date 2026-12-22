--!strict
-- Forest  (server service)  Skullduggery
--
-- OWNS: building map 2, THE NIGHT FOREST, from config/ForestLayout at server start: the ground,
--   the nine clearings, what closes each one in (huts, hedges, boulders, thickets, tents...), the
--   lanes and their shut gates, the centre pieces (the campfire, the well, the giant tree), the
--   forest round it all, and the invisible wall round every clearing.
-- FROM: the Monster Delivery jungle kit, kept in ServerStorage.Archive (its town's huts already
--   have their doors fitted; its trees and plants). Everything from the kit is repainted for the
--   night (ForestLayout.Night) and neither collides nor takes rays: the walls do the closing in,
--   so nobody snags on a roof edge and the camera never bumps on a leaf (the lobby's rule).
-- The pieces built here from parts (hedges, rocks, tents, logs, gates) are low-poly like the kit.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Layout = require(ReplicatedStorage.Shared.config.ForestLayout)
local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("Forest")

local Forest = {}

local O = Layout.Origin
local rng = Random.new(Layout.Outer.seed)

local LEAF_DARK = Color3.fromHex("#22402A")
local ROCK = { Color3.fromHex("#5C5852"), Color3.fromHex("#6A655D"), Color3.fromHex("#4E4A45") }
local WOOD = Color3.fromHex("#5A3F28")
local WOOD_DARK = Color3.fromHex("#3F2B1C")
local CANVAS = { Color3.fromHex("#A0703E"), Color3.fromHex("#66703F"), Color3.fromHex("#8C4434") }
local LANE = Color3.fromHex("#5E4730")
local GROUND = Color3.fromHex("#2F4727")

------------------------------------------------------------------------------------------ helpers

-- plan (x, y) and a height above the ground to world
local function at(x: number, y: number, h: number?): Vector3
	return O + Vector3.new(x, h or 0, y)
end

local function part(parent: Instance, props: { [string]: any }): BasePart
	local cls = props.Class or "Part"
	local p = Instance.new(cls) :: BasePart
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for k, v in props do
		if k ~= "Class" then
			(p :: any)[k] = v
		end
	end
	p.Parent = parent
	return p
end

local function night(c: Color3): Color3
	local h, s, v = c:ToHSV()
	return Color3.fromHSV(h, s * Layout.Night.saturation, v * Layout.Night.value)
end

-- a flat triangle (a, b, c world points) from two wedges, `thick` deep (the classic two-wedge
-- triangle). `down`: its top face on the triangle (the ground), else centred on it
local function tri(
	parent: Instance,
	a: Vector3,
	b: Vector3,
	c: Vector3,
	thick: number,
	props: { [string]: any },
	down: boolean?
)
	local ab, ac, bc = b - a, c - a, c - b
	local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if abd > acd and abd > bcd then
		c, a = a, c
	elseif acd > bcd and acd > abd then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b
	local right = ac:Cross(ab).Unit
	local up = bc:Cross(right).Unit
	local back = bc.Unit
	local height = math.abs(ab:Dot(up))
	local n = if right.Y >= 0 then right else -right
	local shift = if down then -n * thick / 2 else Vector3.zero
	for k, spec in
		{
			{ mid = (a + b) / 2, x = right, z = back, len = math.abs(ab:Dot(back)) },
			{ mid = (a + c) / 2, x = -right, z = -back, len = math.abs(ac:Dot(back)) },
		}
	do
		local p = table.clone(props)
		p.Class = "WedgePart"
		p.Name = (props.Name or "Tri") .. k
		p.Size = Vector3.new(thick, height, spec.len)
		p.CFrame = CFrame.fromMatrix(spec.mid + shift, spec.x, up, spec.z)
		part(parent, p)
	end
end

-- a round pole from world a to b
local function pole(
	parent: Instance,
	a: Vector3,
	b: Vector3,
	d: number,
	color: Color3,
	name: string?
)
	local dir = (b - a).Unit
	local ref = if math.abs(dir.Y) < 0.9 then Vector3.yAxis else Vector3.xAxis
	local y = (ref - dir * ref:Dot(dir)).Unit
	return part(parent, {
		Name = name or "Pole",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new((b - a).Magnitude, d, d),
		Color = color,
		CFrame = CFrame.fromMatrix((a + b) / 2, dir, y),
	})
end

-- the kit, in the archive
local archive = ServerStorage:FindFirstChild("Archive")
local md = archive and archive:FindFirstChild("MonsterDelivery")
local KIT = md and (md :: any).ServerStorage:FindFirstChild("JungleKit")
local TOWN = md and (md :: any).Workspace:FindFirstChild("JungleTown")

-- a hut with its door fitted (the town's copy), or any other kit piece
local function template(name: string): Model?
	if TOWN then
		for _, folder in { TOWN:FindFirstChild("Homes"), TOWN:FindFirstChild("Houses") } do
			if folder then
				local m = folder:FindFirstChild(name .. "_001")
				if m and m:IsA("Model") then
					return m
				end
			end
		end
	end
	local m = KIT and KIT:FindFirstChild(name)
	return if m and m:IsA("Model") then m else nil
end

-- a copy of a kit piece, scaled, its footprint's middle at plan (x, y), its front (the side the
-- town's huts have their door on: the pivot's +Z) toward `face` (a world direction, flat), or a
-- turn of `yaw` radians
local function kit(
	parent: Instance,
	name: string,
	x: number,
	y: number,
	scale: number,
	face: Vector3?,
	yaw: number?
): Model?
	local src = template(name)
	if src == nil then
		log:warn("missing kit piece", { name = name })
		return nil
	end
	local m = src:Clone()
	m:ScaleTo(m:GetScale() * scale)
	local turn = if face then CFrame.lookAt(Vector3.zero, -face) else CFrame.Angles(0, yaw or 0, 0)
	m:PivotTo(CFrame.new(at(x, y)) * turn.Rotation)
	-- the footprint's middle where it was asked for (a pivot is rarely in the middle)
	local box = m:GetBoundingBox()
	local off = box.Position - m:GetPivot().Position
	m:PivotTo(m:GetPivot() - Vector3.new(off.X, 0, off.Z))
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.CastShadow = true
			d.Color = night(d.Color)
		elseif d:IsA("Script") or d:IsA("LocalScript") then
			d:Destroy()
		end
	end
	m.Parent = parent
	return m
end

-- how big a kit piece is, flat (x across its front, z front to back), at scale 1
local sizes: { [string]: Vector3 } = {}
local function sizeOf(name: string): Vector3
	if sizes[name] == nil then
		local src = template(name)
		if src then
			local piv = src:GetPivot()
			local box, size = src:GetBoundingBox()
			-- in the piece's own frame (the town's copies are turned)
			local r = piv.Rotation:Inverse() * box.Rotation
			local e = Vector3.new(
				math.abs(r.XVector.X) * size.X
					+ math.abs(r.YVector.X) * size.Y
					+ math.abs(r.ZVector.X) * size.Z,
				size.Y,
				math.abs(r.XVector.Z) * size.X
					+ math.abs(r.YVector.Z) * size.Y
					+ math.abs(r.ZVector.Z) * size.Z
			)
			sizes[name] = e
		else
			sizes[name] = Vector3.new(20, 20, 20)
		end
	end
	return sizes[name]
end

local TREES = { "JungleTree_01", "JungleTree_02", "JungleTree_03" }
local BUSHES = { "Bush_01", "Bush_02", "Bush_03" }
local LOW = { "Fern_01", "Fern_02", "EarPlant_01", "EarPlant_02", "Banana_01", "Banana_02" }

local function pick(list: { string }): string
	return list[rng:NextInteger(1, #list)]
end

-- a low-poly rock: a few turned blocks, roughly `r` across
local function rock(parent: Instance, x: number, y: number, r: number)
	local base = rng:NextNumber(0, math.pi * 2)
	for k = 1, 3 do
		local s = r * (1 - (k - 1) * 0.22)
		part(parent, {
			Name = "Rock",
			Size = Vector3.new(s, s * rng:NextNumber(0.55, 0.8), s * rng:NextNumber(0.7, 0.95)),
			Color = ROCK[rng:NextInteger(1, #ROCK)],
			CFrame = CFrame.new(
				at(
					x + rng:NextNumber(-r, r) * 0.2,
					y + rng:NextNumber(-r, r) * 0.2,
					s * 0.22 + (k - 1) * r * 0.12
				)
			) * CFrame.Angles(
				rng:NextNumber(-0.35, 0.35),
				base + k * 0.9,
				rng:NextNumber(-0.35, 0.35)
			),
		})
	end
end

------------------------------------------------------------------------------------------ pieces

-- a slot: plan centre (x, y), `w` across, `d` deep, its front facing `face` (into the clearing),
-- `along` the direction across it
type Slot = { x: number, y: number, w: number, d: number, face: Vector3, along: Vector3 }

-- a point in a slot: `u` across (-0.5..0.5), `v` from its front (0) to its back (1)
local function inSlot(s: Slot, u: number, v: number): (number, number)
	local p = Vector3.new(s.x, 0, s.y) + s.along * (u * s.w) + s.face * (s.d * (0.5 - v))
	return p.X, p.Z
end

local function treeAt(parent: Instance, s: Slot, u: number, v: number, scale: number)
	local x, y = inSlot(s, u, v)
	kit(parent, pick(TREES), x, y, scale, nil, rng:NextNumber(0, math.pi * 2))
end

local pieces: { [string]: (Instance, Slot) -> () } = {}

pieces.hedge = function(parent, s)
	-- (a clipped box with a lumpy top read as a flat green wall: 2026-12-21. Now big kit bushes
	-- shoulder to shoulder, a taller row behind, over a low dark core so no gap shows through)
	local x, y = inSlot(s, 0, 0.32)
	local len = s.w - 2
	local turn = CFrame.lookAt(Vector3.zero, -s.face).Rotation
	part(parent, {
		Name = "HedgeCore",
		Size = Vector3.new(len - 3, 6, 5),
		Color = LEAF_DARK,
		CFrame = CFrame.new(at(x, y, 3)) * turn,
	})
	local n = math.max(2, math.floor(len / 9))
	for _, row in
		{ { v = 0.45, n = n, lo = 1.6, hi = 1.9 }, { v = 0.16, n = n + 1, lo = 1.1, hi = 1.35 } }
	do
		for k = 1, row.n do
			local u = ((k - 0.5) / row.n - 0.5) * (len / s.w) + rng:NextNumber(-0.03, 0.03)
			local bx, by = inSlot(s, u, row.v)
			kit(
				parent,
				if rng:NextNumber() < 0.6 then "Bush_03" else "Bush_02",
				bx,
				by,
				rng:NextNumber(row.lo, row.hi),
				nil,
				rng:NextNumber(0, math.pi * 2)
			)
		end
	end
	treeAt(parent, s, rng:NextNumber(-0.3, 0.3), 0.8, rng:NextNumber(0.8, 1))
end

pieces.boulders = function(parent, s)
	for _, p in
		{
			{ -0.28, 0.35, 11 },
			{ 0.22, 0.4, 13 },
			{ 0, 0.75, 15 },
			{ 0.38, 0.12, 6 },
			{ -0.4, 0.1, 5 },
		}
	do
		local x, y = inSlot(s, p[1], p[2])
		rock(parent, x, y, p[3] * rng:NextNumber(0.85, 1.15))
	end
	local fx, fy = inSlot(s, rng:NextNumber(-0.3, 0.3), 0.05)
	kit(parent, pick(LOW), fx, fy, 0.8, nil, rng:NextNumber(0, math.pi * 2))
end

pieces.thicket = function(parent, s)
	treeAt(parent, s, rng:NextNumber(-0.25, 0.25), 0.62, rng:NextNumber(0.85, 1.1))
	for _, p in { { -0.32, 0.25 }, { 0.3, 0.3 }, { 0, 0.1 } } do
		local x, y = inSlot(s, p[1], p[2])
		kit(
			parent,
			pick(BUSHES),
			x,
			y,
			rng:NextNumber(0.9, 1.2),
			nil,
			rng:NextNumber(0, math.pi * 2)
		)
	end
	for _, p in { { -0.15, 0.02 }, { 0.38, 0.05 }, { -0.42, 0.06 } } do
		local x, y = inSlot(s, p[1], p[2])
		kit(parent, pick(LOW), x, y, rng:NextNumber(0.8, 1.1), nil, rng:NextNumber(0, math.pi * 2))
	end
	local bx, by = inSlot(s, rng:NextNumber(-0.3, 0.3), 0.4)
	kit(
		parent,
		if rng:NextNumber() < 0.5 then "Banana_01" else "Banana_02",
		bx,
		by,
		1.1,
		nil,
		rng:NextNumber(0, math.pi * 2)
	)
end

pieces.woodpile = function(parent, s)
	local turn = CFrame.lookAt(Vector3.zero, -s.face).Rotation
	local x, y = inSlot(s, -0.12, 0.3)
	-- logs, end on to the clearing, stacked 3-2-1
	for row = 0, 2 do
		for k = 0, 2 - row do
			local u = (k - (2 - row) / 2) * 2.3
			local p = at(x, y, 1.1 + row * 1.95) + s.along * u
			part(parent, {
				Name = "Log",
				Class = "Part",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(9, 2.2, 2.2),
				Color = if (row + k) % 2 == 0 then WOOD else WOOD_DARK,
				CFrame = CFrame.new(p) * turn * CFrame.Angles(0, math.pi / 2, 0),
			})
		end
	end
	-- the chopping stump, an axe in it
	local sx, sy = inSlot(s, 0.3, 0.15)
	part(parent, {
		Name = "Stump",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(2.4, 3.6, 3.6),
		Color = WOOD,
		CFrame = CFrame.new(at(sx, sy, 1.2)) * CFrame.Angles(0, 0, math.pi / 2),
	})
	part(parent, {
		Name = "AxeHandle",
		Size = Vector3.new(0.4, 3.4, 0.4),
		Color = Color3.fromHex("#7A5A3A"),
		CFrame = CFrame.new(at(sx, sy, 3.6)) * CFrame.Angles(0.5, 0, 0.2),
	})
	treeAt(parent, s, -0.3, 0.75, rng:NextNumber(0.85, 1))
	treeAt(parent, s, 0.32, 0.8, rng:NextNumber(0.75, 0.9))
end

-- AN A-FRAME TENT, its door toward `face` (the first ones, wedges side by side, read as bad
-- shapes: the user, 2026-12-21): two canvas sides from the ridge to the ground, the back shut,
-- the front's two flaps tied back from a dark inside, the ridge pole out past both ends, a pole
-- at the door, guy lines to stakes
local function tent(parent: Instance, x: number, y: number, face: Vector3, canvas: Color3)
	local w, h, len = 8.5, 6.4, 10.5
	local fwd = face.Unit
	local right = fwd:Cross(Vector3.yAxis)
	local base = at(x, y)
	local function P(u: number, v: number, z: number): Vector3
		return base + right * u + fwd * v + Vector3.new(0, z, 0)
	end
	local cloth = { Name = "TentCanvas", Color = canvas }
	local shade = { Name = "TentBack", Color = canvas:Lerp(Color3.new(0, 0, 0), 0.3) }
	local fl, fr, bl, br =
		P(-w / 2, len / 2, 0), P(w / 2, len / 2, 0), P(-w / 2, -len / 2, 0), P(w / 2, -len / 2, 0)
	local rf, rb = P(0, len / 2 + 0.4, h), P(0, -len / 2 - 0.4, h)
	tri(parent, fl, rf, rb, 0.18, cloth)
	tri(parent, fl, rb, bl, 0.18, cloth)
	tri(parent, fr, rf, rb, 0.18, cloth)
	tri(parent, fr, rb, br, 0.18, cloth)
	tri(parent, bl, br, rb, 0.18, shade)
	-- the dark inside, just in from the door
	tri(
		parent,
		P(-w * 0.44, len / 2 - 0.5, 0.05),
		P(w * 0.44, len / 2 - 0.5, 0.05),
		P(0, len / 2 - 0.5, h * 0.9),
		0.1,
		{
			Name = "TentInside",
			Color = Color3.fromHex("#0B0806"),
		}
	)
	-- the flaps, tied back to each side of the door
	for _, k in { -1, 1 } do
		tri(parent, P(k * w / 2, len / 2, 0), rf, P(k * w * 0.36, len / 2 + 1.5, 0.4), 0.15, {
			Name = "TentFlap",
			Color = canvas:Lerp(Color3.new(1, 1, 1), 0.08),
		})
	end
	pole(
		parent,
		P(0, -len / 2 - 1, h + 0.1),
		P(0, len / 2 + 1, h + 0.1),
		0.35,
		WOOD_DARK,
		"TentRidge"
	)
	pole(parent, P(0, len / 2 + 0.5, 0), P(0, len / 2 + 0.5, h + 0.2), 0.3, WOOD_DARK, "TentPole")
	for _, k in { -1, 1 } do
		local stake = P(0, k * (len / 2 + 4), 0)
		pole(
			parent,
			P(0, k * (len / 2 + 0.9), h + 0.1),
			stake + Vector3.new(0, 0.4, 0),
			0.08,
			Color3.fromHex("#B8A98A"),
			"GuyLine"
		)
		part(parent, {
			Name = "Stake",
			Size = Vector3.new(0.3, 0.9, 0.3),
			Color = WOOD_DARK,
			CFrame = CFrame.new(stake + Vector3.new(0, 0.3, 0)),
		})
	end
end

pieces.tents = function(parent, s)
	for k, u in { -0.26, 0.26 } do
		local x, y = inSlot(s, u, 0.42)
		local face = (CFrame.Angles(0, rng:NextNumber(-0.3, 0.3), 0) * s.face).Unit
		tent(parent, x, y, face, CANVAS[(k + rng:NextInteger(0, 2)) % #CANVAS + 1])
	end
	-- a sitting log before them
	local lx, ly = inSlot(s, rng:NextNumber(-0.08, 0.08), 0.08)
	pole(
		parent,
		at(lx, ly, 0.7) - s.along * 2.6,
		at(lx, ly, 0.7) + s.along * 2.6,
		1.4,
		WOOD,
		"SitLog"
	)
	treeAt(parent, s, 0, 0.9, rng:NextNumber(0.8, 1))
end

pieces.fence = function(parent, s)
	local n = math.max(3, math.floor(s.w / 6))
	local turn = CFrame.lookAt(Vector3.zero, -s.face).Rotation
	for k = 0, n do
		local u = k / n - 0.5
		local x, y = inSlot(s, u * 0.96, 0.08)
		part(parent, {
			Name = "Post",
			Size = Vector3.new(0.9, 5, 0.9),
			Color = WOOD_DARK,
			CFrame = CFrame.new(at(x, y, 2.5)) * turn,
		})
	end
	local x, y = inSlot(s, 0, 0.08)
	for _, h in { 2, 4 } do
		part(parent, {
			Name = "Rail",
			Size = Vector3.new(s.w * 0.96, 0.6, 0.45),
			Color = WOOD,
			CFrame = CFrame.new(at(x, y, h))
				* turn
				* CFrame.Angles(0, 0, rng:NextNumber(-0.02, 0.02)),
		})
	end
	treeAt(parent, s, -0.25, 0.6, rng:NextNumber(0.85, 1.05))
	treeAt(parent, s, 0.28, 0.72, rng:NextNumber(0.85, 1.05))
	for _, u in { -0.4, 0.05, 0.4 } do
		local bx, by = inSlot(s, u, 0.3)
		kit(parent, pick(BUSHES), bx, by, 1, nil, rng:NextNumber(0, math.pi * 2))
	end
end

-- THE CAVE MOUTH: a rocky mound (a core with boulders heaped round it, tilted every way, smaller
-- toward the top), its black mouth facing the clearing between two jamb rocks under a lintel slab,
-- ferns at its foot and on top (the first one, a stepped block with a door in it, read as a
-- building: 2026-12-21)
pieces.cave = function(parent, s)
	local fwd, side = s.face, s.along
	local cx, cy = inSlot(s, 0, 0.7)
	local centre = at(cx, cy)
	local R, H = 17, 19
	local function boulder(p: Vector3, size: number, squash: number, name: string?)
		part(parent, {
			Name = name or "CaveRock",
			Size = Vector3.new(size, size * squash, size * rng:NextNumber(0.75, 1)),
			Color = ROCK[rng:NextInteger(1, #ROCK)],
			CFrame = CFrame.new(p)
				* CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
				* CFrame.Angles(rng:NextNumber(-0.5, 0.5), 0, rng:NextNumber(-0.5, 0.5)),
		})
	end
	-- the core, under the boulders
	part(parent, {
		Name = "CaveCore",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(H, R * 1.7, R * 1.7),
		Color = ROCK[3],
		CFrame = CFrame.new(centre + Vector3.new(0, H / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2),
	})
	-- the heap: rings of boulders round it, the low ones leaving the mouth
	for _, ring in
		{
			{ h = 3, n = 12, lo = 9, hi = 12 },
			{ h = 8.5, n = 10, lo = 8.5, hi = 11 },
			{ h = 13.5, n = 7, lo = 8, hi = 10 },
			{ h = 17.5, n = 4, lo = 7, hi = 9 },
		}
	do
		local r = R * math.sqrt(math.max(0.05, 1 - (ring.h / (H + 3)) ^ 2))
		for k = 1, ring.n do
			local ang = (k + rng:NextNumber(-0.25, 0.25)) / ring.n * math.pi * 2
			if ring.h > 12 or math.cos(ang) < 0.8 then
				local dir = fwd * math.cos(ang) + side * math.sin(ang)
				boulder(
					centre + dir * r + Vector3.new(0, ring.h, 0),
					rng:NextNumber(ring.lo, ring.hi),
					rng:NextNumber(0.7, 1)
				)
			end
		end
	end
	boulder(centre + Vector3.new(0, H + 0.5, 0), 9, 0.55)
	-- the mouth: black, just proud of the core, framed by the jambs and the lintel
	local face = centre + fwd * (R * 0.85 + 0.4)
	part(parent, {
		Name = "CaveDark",
		Size = Vector3.new(12, 12.5, 1),
		Color = Color3.fromHex("#050505"),
		CFrame = CFrame.lookAt(face + Vector3.new(0, 6.2, 0), face + Vector3.new(0, 6.2, 0) + fwd),
	})
	for _, u in { -1, 1 } do
		boulder(face + side * (u * 8) + fwd * 0.6 + Vector3.new(0, 3.6, 0), 7.5, 1.1, "CaveJamb")
		boulder(face + side * (u * 7.2) + Vector3.new(0, 9.5, 0), 6.5, 0.9, "CaveJamb")
	end
	part(parent, {
		Name = "CaveLintel",
		Size = Vector3.new(20, 4.2, 8),
		Color = ROCK[2],
		CFrame = CFrame.lookAt(face + Vector3.new(0, 14, 0), face + Vector3.new(0, 14, 0) + side)
			* CFrame.Angles(0, math.pi / 2, rng:NextNumber(-0.08, 0.08)),
	})
	-- ferns at its foot and on its top
	for _, f in { { -0.42, 0.12, 0 }, { 0.42, 0.18, 0 }, { -0.2, 0.8, 16 }, { 0.25, 0.65, 18.5 } } do
		local fx, fy = inSlot(s, f[1], f[2])
		local fern = kit(parent, pick(BUSHES), fx, fy, 0.9, nil, rng:NextNumber(0, math.pi * 2))
		if fern and f[3] > 0 then
			fern:PivotTo(fern:GetPivot() + Vector3.new(0, f[3], 0))
		end
	end
	for _, u in { -0.45, 0.45 } do
		local bx, by = inSlot(s, u, 0.15)
		rock(parent, bx, by, 7)
	end
end

local function hut(parent: Instance, name: string, s: Slot)
	local size = sizeOf(name)
	local scale = math.clamp(math.min(s.w / size.X, (s.d + 4) / size.Z), 0.72, 1)
	local x, y = inSlot(s, 0, 0.5)
	kit(parent, name, x, y, scale, s.face)
	-- bushes at its corners, so it sits in the band, not on it
	for _, u in { -0.5, 0.5 } do
		local bx, by = inSlot(s, u * 0.95, 0.15)
		kit(parent, pick(BUSHES), bx, by, 0.9, nil, rng:NextNumber(0, math.pi * 2))
	end
end

local function slotPiece(parent: Instance, name: string, s: Slot)
	local f = pieces[name]
	if f then
		f(parent, s)
	elseif name == "Market_01" or name == "Market_02" or name == "Lookout_01" then
		local size = sizeOf(name)
		local scale = math.clamp(math.min(s.w / size.X, (s.d + 4) / size.Z), 0.7, 1)
		if name == "Lookout_01" then
			scale = 1.35 -- (the Watchtower's namesake: it stands over the trees)
		end
		local x, y = inSlot(s, 0, 0.45)
		kit(parent, name, x, y, scale, s.face)
		if name == "Lookout_01" then
			treeAt(parent, s, -0.45, 0.8, 0.9)
		end
	else
		hut(parent, name, s)
	end
end

------------------------------------------------------------------------------------------ the map

local SIDES = {
	N = { out = Vector3.new(0, 0, -1), along = Vector3.new(1, 0, 0), step = { 0, -1 } },
	E = { out = Vector3.new(1, 0, 0), along = Vector3.new(0, 0, 1), step = { 1, 0 } },
	S = { out = Vector3.new(0, 0, 1), along = Vector3.new(-1, 0, 0), step = { 0, 1 } },
	W = { out = Vector3.new(-1, 0, 0), along = Vector3.new(0, 0, -1), step = { -1, 0 } },
}

-- the middle of a side of a clearing, and its length
local function side(r: any, key: string): (number, number, number)
	local b = r.box
	if key == "N" then
		return b[1] + b[3] / 2, b[2], b[3]
	elseif key == "S" then
		return b[1] + b[3] / 2, b[2] + b[4], b[3]
	elseif key == "E" then
		return b[1] + b[3], b[2] + b[4] / 2, b[4]
	end
	return b[1], b[2] + b[4] / 2, b[4]
end

local function gate(parent: Instance, x: number, y: number, out: Vector3, along: Vector3)
	local w = Layout.Lane
	local turn = CFrame.fromMatrix(Vector3.zero, along, Vector3.yAxis)
	local base = at(x, y) + out * 1.2
	for _, k in { -1, 1 } do
		part(parent, {
			Name = "GatePost",
			Size = Vector3.new(1.8, 13, 1.8),
			Color = WOOD_DARK,
			CFrame = CFrame.new(base + along * k * (w / 2 + 0.9) + Vector3.new(0, 6.5, 0)) * turn,
		})
	end
	part(parent, {
		Name = "GateBeam",
		Size = Vector3.new(w + 5.4, 1.4, 2),
		Color = WOOD,
		CFrame = CFrame.new(base + Vector3.new(0, 12.4, 0)) * turn,
	})
	-- the two leaves, shut: planks with a brace across
	for _, k in { -1, 1 } do
		local mid = base + along * k * (w / 4)
		local n = 4
		for p = 1, n do
			local u = (p - 0.5) / n - 0.5
			part(parent, {
				Name = "GatePlank",
				Size = Vector3.new(w / 2 / n - 0.25, 8.2 + (if p % 2 == 0 then 0.5 else 0), 0.5),
				Color = if p % 2 == 0 then WOOD else Color3.fromHex("#654830"),
				CFrame = CFrame.new(mid + along * u * (w / 2) + Vector3.new(0, 4.6, 0)) * turn,
			})
		end
		for _, h in { 2.4, 7 } do
			part(parent, {
				Name = "GateRail",
				Size = Vector3.new(w / 2 - 0.4, 0.7, 0.4),
				Color = WOOD_DARK,
				CFrame = CFrame.new(mid + Vector3.new(0, h, 0) + out * 0.4) * turn,
			})
		end
	end
end

local function campfire(parent: Instance, x: number, y: number)
	for k = 0, 9 do
		local a = k / 10 * math.pi * 2
		local p = at(x, y) + Vector3.new(math.cos(a) * 3.6, 0.5, math.sin(a) * 3.6)
		local stone = part(parent, {
			Name = "FireStone",
			Size = Vector3.new(1.8, 1.2, 1.4),
			Color = ROCK[k % #ROCK + 1],
			CFrame = CFrame.new(p) * CFrame.Angles(0, -a, 0),
		})
		stone.CanCollide = true
	end
	for k = 0, 3 do
		local a = k / 4 * math.pi
		part(parent, {
			Name = "FireLog",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(5.5, 1.1, 1.1),
			Color = WOOD_DARK,
			CFrame = CFrame.new(at(x, y, 0.9)) * CFrame.Angles(0, a, 0.35),
		})
	end
	-- the flames: glowing, no light source (late light pop-in: neon only, docs/skeleton)
	for _, f in
		{
			{ 0, 0, 2.2, 3.4, "#FF8A1E" },
			{ 0.5, 0.3, 1.4, 4.6, "#FFC23A" },
			{ -0.6, -0.3, 1.2, 2.6, "#FF6A14" },
		}
	do
		part(parent, {
			Name = "Flame",
			Class = "WedgePart",
			Size = Vector3.new(f[3], f[4], f[3]),
			Color = Color3.fromHex(f[5]),
			Material = Enum.Material.Neon,
			CastShadow = false,
			CFrame = CFrame.new(at(x + f[1], y + f[2], 1 + f[4] / 2))
				* CFrame.Angles(0, rng:NextNumber(0, 6), 0),
		})
	end
	-- the pit, solid and queryable (invisible): nobody walks or is put in the fire (the vote's
	-- ring placed a guest in it, 2026-12-21: services/Night's places test for queryable parts),
	-- below head height, so the ring still sees across it
	local pit = part(parent, {
		Name = "FirePit",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(2.5, 9, 9),
		Transparency = 1,
		CFrame = CFrame.new(at(x, y, 1.25)) * CFrame.Angles(0, 0, math.pi / 2),
	})
	pit.CanCollide = true
	pit.CanQuery = true
	local fire = Instance.new("Fire")
	fire.Heat, fire.Size = 6, 4
	fire.Color, fire.SecondaryColor = Color3.fromHex("#FF8A1E"), Color3.fromHex("#FFD06A")
	fire.Parent = parent:FindFirstChild("Flame")
	-- log benches round it, far enough out for the vote's ring inside them
	for k = 0, 2 do
		local a = (k / 3 + 0.08) * math.pi * 2
		local p = at(x, y) + Vector3.new(math.cos(a) * 22, 1.1, math.sin(a) * 22)
		local log_ = part(parent, {
			Name = "Bench",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(10, 2.2, 2.2),
			Color = WOOD,
			CFrame = CFrame.lookAt(p, at(x, y, 1.1)),
		})
		log_.CanCollide = true
		log_.CanQuery = true
	end
end

-- THE OLD WELL (the Stream's water was a flat blue patch: the user, 2026-12-21, "no water bodies
-- if they are fake"): a ring of stones with a coping, black inside, two posts and a little plank
-- roof, the crank across with its rope and bucket; solid, and nobody is put in it
local function well(parent: Instance, x: number, y: number)
	for k = 0, 13 do
		local a = k / 14 * math.pi * 2
		local p = at(x, y) + Vector3.new(math.cos(a) * 3.9, 1.4, math.sin(a) * 3.9)
		part(parent, {
			Name = "WellStone",
			Size = Vector3.new(1.4, 2.8, 2),
			Color = ROCK[k % #ROCK + 1],
			CFrame = CFrame.new(p) * CFrame.Angles(0, -a, 0),
		})
		part(parent, {
			Name = "WellCoping",
			Size = Vector3.new(2.1, 0.5, 2.1),
			Color = ROCK[(k + 1) % #ROCK + 1],
			CFrame = CFrame.new(
				at(x, y, 3.05) + Vector3.new(math.cos(a) * 3.9, 0, math.sin(a) * 3.9)
			) * CFrame.Angles(0, -a + rng:NextNumber(-0.1, 0.1), 0),
		})
	end
	part(parent, {
		Name = "WellDark",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.2, 7, 7),
		Color = Color3.fromHex("#030303"),
		CFrame = CFrame.new(at(x, y, 2.4)) * CFrame.Angles(0, 0, math.pi / 2),
	})
	for _, k in { -1, 1 } do
		part(parent, {
			Name = "WellPost",
			Size = Vector3.new(0.9, 9.4, 0.9),
			Color = WOOD_DARK,
			CFrame = CFrame.new(at(x + k * 4.7, y, 4.7)),
		})
		part(parent, {
			Name = "WellRoof",
			Size = Vector3.new(11.4, 0.45, 4.4),
			Color = if k < 0 then WOOD else Color3.fromHex("#654830"),
			CFrame = CFrame.new(at(x, y + k * 1.7, 9.6)) * CFrame.Angles(k * 0.55, 0, 0),
		})
	end
	pole(parent, at(x - 5.3, y, 7), at(x + 5.3, y, 7), 0.6, WOOD, "WellAxle")
	part(parent, {
		Name = "WellCrank",
		Size = Vector3.new(0.3, 1.8, 0.3),
		Color = WOOD_DARK,
		CFrame = CFrame.new(at(x + 5.5, y, 6.3)),
	})
	pole(parent, at(x, y, 6.8), at(x, y, 4.3), 0.12, Color3.fromHex("#B8A98A"), "WellRope")
	part(parent, {
		Name = "WellBucket",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1.4, 1.5, 1.5),
		Color = WOOD,
		CFrame = CFrame.new(at(x, y, 3.7)) * CFrame.Angles(0, 0, math.pi / 2),
	})
	local pit = part(parent, {
		Name = "WellSolid",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(3.4, 10, 10),
		Transparency = 1,
		CFrame = CFrame.new(at(x, y, 1.7)) * CFrame.Angles(0, 0, math.pi / 2),
	})
	pit.CanCollide, pit.CanQuery = true, true
	-- a spare bucket and stones by it
	part(parent, {
		Name = "Bucket",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1.3, 1.4, 1.4),
		Color = WOOD_DARK,
		CFrame = CFrame.new(at(x + 6.5, y + 3, 0.65)) * CFrame.Angles(0, 0, math.pi / 2),
	})
	rock(parent, x - 7, y + 4, 3)
	rock(parent, x + 5, y - 7, 2.5)
end

-- A CLEARING'S OUTLINE (the user, 2026-12-21: "the shape of the openings should not always be
-- square or rectangle"): a rounded, lumpy loop inside its box, a different one for each. A
-- superellipse (rounded corners) pushed in by two waves of lobes; full width at the middle of
-- each side, where the gates stand. Plan points, SEGMENTS of them.
local SEGMENTS = 32
local function outline(r: any): { Vector3 }
	local b = r.box
	local cx, cy = b[1] + b[3] / 2, b[2] + b[4] / 2
	local ax, ay = b[3] / 2, b[4] / 2
	local orng = Random.new(Layout.Outer.seed + r.col * 31 + r.row * 17)
	local lobes = {
		{ k = orng:NextInteger(2, 3), p = orng:NextNumber(0, 6.3), a = orng:NextNumber(0.1, 0.16) },
		{
			k = orng:NextInteger(4, 6),
			p = orng:NextNumber(0, 6.3),
			a = orng:NextNumber(0.05, 0.09),
		},
	}
	local N = 2.6
	local pts = {}
	for i = 0, SEGMENTS - 1 do
		local t = i / SEGMENTS * math.pi * 2
		local c, s = math.cos(t), math.sin(t)
		local rho = (math.abs(c) ^ N + math.abs(s) ^ N) ^ (-1 / N)
		local dent = 0
		for _, l in lobes do
			dent += l.a * (0.5 + 0.5 * math.sin(l.k * t + l.p))
		end
		local f = 1 - dent * math.sin(2 * t) ^ 2
		table.insert(pts, Vector3.new(cx + c * rho * ax * f, 0, cy + s * rho * ay * f))
	end
	return pts
end

-- a clearing's ground (its outline, filled: a fan of triangles from its middle, their tops at the
-- clearing's height, a little over the forest floor: no flicker), the invisible wall round it,
-- plants along its inside edge and bushes filling its box's corners outside it
local function clearing(parent: Instance, r: any)
	local b = r.box
	local mid = Vector3.new(b[1] + b[3] / 2, 0, b[2] + b[4] / 2)
	local pts = outline(r)
	local function w(p: Vector3, h: number?): Vector3
		return at(p.X, p.Z, h)
	end
	for i, p in pts do
		local q = pts[i % #pts + 1]
		tri(
			parent,
			w(mid),
			w(p),
			w(q),
			1,
			{ Name = "ClearingGround", Color = r.color, CanCollide = true, CanQuery = true },
			true
		)
		-- the wall: along this edge, its inside face on it
		local out = (((p + q) / 2) - mid).Unit
		local along = (q - p)
		local seg = part(parent, {
			Name = "ClearingWall",
			Size = Vector3.new(along.Magnitude + 1.5, Layout.WallHeight, 2),
			Transparency = 1,
			CastShadow = false,
			CFrame = CFrame.fromMatrix(
				w((p + q) / 2, Layout.WallHeight / 2) + out * 1,
				along.Unit,
				Vector3.yAxis
			),
		})
		seg.CanCollide = true
	end
	-- plants along the inside of the edge (they don't block: no collision)
	for _ = 1, 9 do
		local i = rng:NextInteger(1, #pts)
		local p = mid:Lerp(pts[i], rng:NextNumber(0.88, 0.95))
		kit(parent, pick(LOW), p.X, p.Z, rng:NextNumber(0.5, 0.75), nil, rng:NextNumber(0, 6.3))
	end
	-- the cave's clearing: loose stones over its bare floor
	if r.name == "Boulders" then
		for _ = 1, 7 do
			local p = mid:Lerp(pts[rng:NextInteger(1, #pts)], rng:NextNumber(0.45, 0.85))
			rock(parent, p.X, p.Z, rng:NextNumber(1.2, 2.4))
		end
	end
	-- the box's corners, outside the loop: bushes, so the edge is leaves, not bare floor
	for i, p in pts do
		local t = (i - 1) / #pts * math.pi * 2
		if math.abs(math.sin(2 * t)) > 0.45 and i % 2 == 0 then
			local o = mid:Lerp(p, rng:NextNumber(1.12, 1.28))
			kit(parent, pick(BUSHES), o.X, o.Z, rng:NextNumber(1, 1.4), nil, rng:NextNumber(0, 6.3))
		end
	end
end

function Forest.init() end

function Forest.start()
	if KIT == nil or TOWN == nil then
		log:warn("no jungle kit in ServerStorage.Archive: no forest")
		return
	end
	local t0 = os.clock()
	local model = Instance.new("Model")
	model.Name = "Forest"
	local W, H = Layout.Size.X, Layout.Size.Y
	local reach = Layout.Outer.reach

	-- THE FOREST FLOOR, past the trees on every side
	local g = part(model, {
		Name = "Ground",
		Size = Vector3.new(W + reach * 2 + 200, 2, H + reach * 2 + 200),
		Color = GROUND,
		CFrame = CFrame.new(at(W / 2, H / 2, -1.2)), -- its top 0.2 under the clearings'
	})
	-- (solid, but no rays: only a clearing's own ground is somewhere the tour puts anyone)
	g.CanCollide = true

	-- THE CLEARINGS
	local rooms = Instance.new("Folder")
	rooms.Name = "Clearings"
	rooms.Parent = model
	for _, r in Layout.Rooms do
		local f = Instance.new("Model")
		f.Name = r.name
		f.Parent = rooms
		if r.name == "Well" then
			well(f, r.box[1] + r.box[3] / 2, r.box[2] + r.box[4] / 2)
		elseif r.name == "Campfire" then
			campfire(f, r.box[1] + r.box[3] / 2, r.box[2] + r.box[4] / 2)
		end
		clearing(f, r)

		-- its four sides: the gate (inside edges), the slots' pieces (its wall: clearing())
		for key, sd in SIDES do
			local mx, my, len = side(r, key)
			local nb = Layout.at(r.col + sd.step[1], r.row + sd.step[2])
			local list = (Layout.Slots[r.name] or {})[key] or {}
			local depth = Layout.Band / 2 - 2
			local slots: { Slot } = {}
			if nb then
				gate(f, mx, my, sd.out, sd.along)
				local free = (len - Layout.Lane) / 2
				for _, k in { -1, 1 } do
					local off = Layout.Lane / 2 + free / 2
					local c = Vector3.new(mx, 0, my)
						+ sd.along * k * off
						+ sd.out * (depth / 2 + 1.5)
					table.insert(slots, {
						x = c.X,
						y = c.Z,
						w = free - 2,
						d = depth,
						face = -sd.out,
						along = sd.along,
					})
				end
			else
				for k = -1, 1 do
					local c = Vector3.new(mx, 0, my)
						+ sd.along * k * (len / 3)
						+ sd.out * (depth / 2 + 1.5)
					table.insert(slots, {
						x = c.X,
						y = c.Z,
						w = len / 3 - 2,
						d = depth,
						face = -sd.out,
						along = sd.along,
					})
				end
			end
			for k, s in slots do
				local name = list[k]
				if name then
					slotPiece(f, name, s)
				end
			end
		end
	end

	-- THE LANES: a dirt track from gate to gate
	local lanes = Instance.new("Folder")
	lanes.Name = "Lanes"
	lanes.Parent = model
	for _, d in Layout.Doors do
		local len = Layout.Band + 2
		local size = if d.axis == "x"
			then Vector3.new(len, 1, Layout.Lane)
			else Vector3.new(Layout.Lane, 1, len)
		part(lanes, {
			Name = "Lane",
			Size = size,
			Color = LANE,
			CFrame = CFrame.new(at(d.at.X, d.at.Y, -0.6)), -- its top between the floor's and a clearing's
		})
	end

	-- THE CORNERS: a big piece where the bands cross
	local corners = Instance.new("Folder")
	corners.Name = "Corners"
	corners.Parent = model
	local C, B, M = Layout.Clearing, Layout.Band, Layout.Margin
	for key, spec in Layout.Corners do
		local i, j = string.match(key, "(%d+),(%d+)")
		local ci, cj = tonumber(i) :: number, tonumber(j) :: number
		-- the middle of the crossing NW of clearing (ci, cj)
		local x = M + ci * (C.X + B) - (if ci == 0 then M / 2 else B / 2)
		local y = M + cj * (C.Y + B) - (if cj == 0 then M / 2 else B / 2)
		if ci == 3 then
			x = M + 3 * (C.X + B) - B + M / 2
		end
		if cj == 3 then
			y = M + 3 * (C.Y + B) - B + M / 2
		end
		local face: Vector3? = nil
		if spec.face then
			local r = Layout.at(spec.face[1], spec.face[2])
			if r then
				local cx, cy = r.box[1] + r.box[3] / 2, r.box[2] + r.box[4] / 2
				face = Vector3.new(cx - x, 0, cy - y).Unit
			end
		end
		local size = sizeOf(spec.piece)
		local scale = math.clamp(56 / math.max(size.X, size.Z), 0.75, 1)
		kit(corners, spec.piece, x, y, scale, face, rng:NextNumber(0, 6.3))
	end

	-- THE GIANT TREE: north of its clearing, beside the lane to the Well
	local big = Layout.at(1, 1)
	if big then
		local b = big.box
		local x = b[1] + b[3] / 2 + Layout.GiantTree.side * (Layout.Lane / 2 + 17)
		local y = b[2] - Layout.Band / 2
		kit(corners, "GiantTree", x, y, Layout.GiantTree.scale, Vector3.new(0, 0, 1))
	end

	-- THE FOREST ROUND IT ALL: trees in the margin's far half and beyond
	local outer = Instance.new("Folder")
	outer.Name = "Outer"
	outer.Parent = model
	local o = Layout.Outer
	local names = {
		"MegaTree_01",
		"MegaTree_02",
		"MegaTree_03",
		"JungleTree_01",
		"JungleTree_02",
		"Palm_02",
		"Palm_04",
	}
	local placed = 0
	local tries = 0
	while placed < o.count and tries < o.count * 20 do
		tries += 1
		local x = rng:NextNumber(-reach, W + reach)
		local y = rng:NextNumber(-reach, H + reach)
		local inside = x > -o.from and x < W + o.from and y > -o.from and y < H + o.from
		if not inside then
			placed += 1
			kit(
				outer,
				names[rng:NextInteger(1, #names)],
				x,
				y,
				rng:NextNumber(o.scale[1], o.scale[2]),
				nil,
				rng:NextNumber(0, 6.3)
			)
		end
	end

	model.Parent = workspace
	log:info(
		"forest built",
		{ seconds = math.floor((os.clock() - t0) * 10) / 10, parts = #model:GetDescendants() }
	)
end

return Forest
