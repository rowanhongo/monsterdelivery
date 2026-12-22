--!strict
-- YachtSail  (client controller)  Skullduggery
--
-- OWNS: making the yacht sail on this screen (config/YachtLayout.Sail; the user, 2026-12-21: "it
--   should feel like it's a yacht sailing... maybe you see the water as it's sailing through").
--   The ship never moves: the sea goes by it. While the camera is on board (YachtLayout.Look):
--   * the water's look (the terrain's water is one setting for the whole place, so it's set here,
--     on this screen, and put back on leaving), and the wind (workspace.GlobalWind) streaming aft;
--   * the wake: foam peeling off the stem as a bow wave, washing down both sides and spreading
--     out astern, spray thrown up at the bow;
--   * the coast going by: buoys blinking red and green, rocks, islands with a lit village and a
--     lighthouse sweeping its beam, all sliding aft at the ship's speed and coming round again
--     far ahead, out in the haze.
--   Everything here is this screen's own (no server parts), made on the way on board, cleared
--   on the way off.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Layout = require(ReplicatedStorage.Shared.config.YachtLayout)
local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("YachtSail")

local YachtSail = {}

local CHECK_EVERY = 0.25
local O = Layout.Origin
local SAIL = Layout.Sail
local SEA = Layout.Sea
local WATER_Y = O.Y + SEA.top
local MID_Z = O.Z + Layout.Beam / 2
-- the coast's loop: ahead of the bow to behind the stern, both out in the haze
local AHEAD = O.X + Layout.Length + 1000
local BEHIND = O.X - 1000
local SPAN = AHEAD - BEHIND

local FOAM = "rbxasset://textures/particles/smoke_main.dds"
local SPRAY = "rbxasset://textures/particles/sparkles_main.dds"
local ROCK = Color3.fromRGB(38, 42, 46)
local LAND = Color3.fromRGB(22, 30, 30)

local function inLook(p: Vector3): boolean
	local lo, hi = Layout.Look.lo, Layout.Look.hi
	return p.X >= lo.X
		and p.X <= hi.X
		and p.Y >= lo.Y
		and p.Y <= hi.Y
		and p.Z >= lo.Z
		and p.Z <= hi.Z
end

------------------------------------------------------------------------------------ building it

local function part(parent: Instance, props: { [string]: any }): BasePart
	local p = Instance.new(props.Class or "Part") :: BasePart
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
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

-- a ball stretched to `size` (a Part's Ball shape stays round; a sphere mesh fits the box)
local function blob(
	parent: Instance,
	size: Vector3,
	colour: Color3,
	cf: CFrame,
	material: Enum.Material?
): BasePart
	local p = part(parent, { Size = size, Color = colour, CFrame = cf })
	if material then
		p.Material = material
	end
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return p
end

-- an emitter on an invisible holder at `pos`, throwing along `dir`
local function emitter(
	parent: Instance,
	pos: Vector3,
	dir: Vector3,
	props: { [string]: any }
): ParticleEmitter
	local holder = part(parent, {
		Name = "Wake",
		Size = Vector3.new(2, 2, 2),
		Transparency = 1,
		CFrame = CFrame.lookAt(pos, pos + dir),
	})
	local e = Instance.new("ParticleEmitter")
	e.EmissionDirection = Enum.NormalId.Front
	e.Texture = FOAM
	e.LightInfluence = 0.6
	e.LightEmission = 0.1
	e.Color = ColorSequence.new(Color3.fromRGB(214, 226, 232))
	e.WindAffectsDrag = false
	for k, v in props do
		(e :: any)[k] = v
	end
	e.Parent = holder
	return e
end

local function wake(folder: Instance)
	local w = Instance.new("Folder")
	w.Name = "Wake"
	w.Parent = folder
	local speed = SAIL.speed
	local y = WATER_Y + 0.4
	-- the bow wave: foam peeling off each side of the stem, out and aft
	for _, side in { -1, 1 } do
		emitter(
			w,
			Vector3.new(O.X + Layout.Stem - 2, y, MID_Z + side * 3),
			Vector3.new(-0.55, 0.05, side * 0.8),
			{
				Rate = 22,
				Lifetime = NumberRange.new(2.2, 3.2),
				Speed = NumberRange.new(speed * 0.7, speed * 0.9),
				SpreadAngle = Vector2.new(6, 6),
				Size = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 2.5),
					NumberSequenceKeypoint.new(1, 9),
				}),
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.25),
					NumberSequenceKeypoint.new(0.6, 0.55),
					NumberSequenceKeypoint.new(1, 1),
				}),
				Drag = 0.6,
				Rotation = NumberRange.new(0, 360),
				RotSpeed = NumberRange.new(-20, 20),
			}
		)
		-- spray thrown up off the stem
		emitter(
			w,
			Vector3.new(O.X + Layout.Stem, y + 1, MID_Z + side * 2),
			Vector3.new(-0.3, 0.8, side * 0.5),
			{
				Texture = SPRAY,
				Rate = 14,
				Lifetime = NumberRange.new(0.8, 1.3),
				Speed = NumberRange.new(10, 16),
				SpreadAngle = Vector2.new(14, 14),
				Acceleration = Vector3.new(-speed * 0.6, -36, 0),
				Size = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.9),
					NumberSequenceKeypoint.new(1, 0.3),
				}),
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.2),
					NumberSequenceKeypoint.new(1, 1),
				}),
				LightEmission = 0.3,
			}
		)
		-- the wash down the side: foam pressed off the hull, slipping aft
		for _, x in { 120, 230, 340 } do
			emitter(
				w,
				Vector3.new(O.X + x, y, MID_Z + side * (Layout.Beam / 2 - Layout.Tuck + 1)),
				Vector3.new(-1, 0, side * 0.12),
				{
					Rate = 7,
					Lifetime = NumberRange.new(3.5, 4.5),
					Speed = NumberRange.new(speed * 0.95, speed * 1.05),
					SpreadAngle = Vector2.new(3, 3),
					Size = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 4),
						NumberSequenceKeypoint.new(1, 8),
					}),
					Transparency = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 0.45),
						NumberSequenceKeypoint.new(1, 1),
					}),
					Rotation = NumberRange.new(0, 360),
				}
			)
		end
	end
	-- the wake astern: churned water off the propellers, spreading into a long fan
	for _, side in { -1, 0, 1 } do
		emitter(
			w,
			Vector3.new(O.X + Layout.Counter - 2, y, MID_Z + side * 18),
			Vector3.new(-1, 0, side * 0.18),
			{
				Rate = 16,
				Lifetime = NumberRange.new(5, 7),
				Speed = NumberRange.new(speed * 0.9, speed),
				SpreadAngle = Vector2.new(9, 2),
				Size = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 7),
					NumberSequenceKeypoint.new(1, 20),
				}),
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.3),
					NumberSequenceKeypoint.new(0.5, 0.6),
					NumberSequenceKeypoint.new(1, 1),
				}),
				Rotation = NumberRange.new(0, 360),
				RotSpeed = NumberRange.new(-10, 10),
			}
		)
	end
end

-- THE SEA'S TOPS, out where the windows see it (the rail hides the water close in): whitecaps
-- that rise, break and leave foam behind while the water carries them aft, and moonlight glinting
-- on the wave tops. Moved in one BulkMoveTo a frame.
-- 2026-12-22, the user: "the foam on the water can look better. Shape it better." Each whitecap was
-- one white lozenge, so the sea read as rows of dashes. Now a whitecap is built the way one looks:
-- a thin bright LIP along the crest, broken into two or three uneven pieces on a slight curve,
-- that grows out from its middle and breaks; a wide, faint FOAM patch on the wave's back that
-- spreads and thins after it; and a few loose FLECKS of foam left further back, last to go.
type Top = {
	part: BasePart,
	mesh: SpecialMesh?,
	kind: "lip" | "foam" | "fleck" | "glint",
	x: number,
	y: number,
	z: number,
	cf: CFrame,
	period: number,
	phase: number,
	weld: Weld, -- to the one anchor they all ride on (topRoot)
	shown: number, -- the transparency last set (not set again if unchanged)
	sized: Vector3?, -- the mesh scale last set (likewise)
}

-- (300 past each end: the windows look out sideways, and further fore and aft they are specks)
local TOP_BEHIND = O.X - 300
local TOP_SPAN = Layout.Length + 600
local FOAM_WHITE = Color3.fromRGB(214, 228, 240)
local FOAM_GREY = Color3.fromRGB(176, 200, 218)

local function smooth(a: number, b: number, x: number): number
	local u = math.clamp((x - a) / (b - a), 0, 1)
	return u * u * (3 - 2 * u)
end

-- they all ride on one anchored part, welded to it: moving that one part a frame moves them all
-- (measured 2026-12-22 with ~550 showing: moving each part with BulkMoveTo cost about 3 ms a
-- frame, the one anchor about 0.8). A part's weld is only re-set when it wraps round.
local topRoot: BasePart? = nil

local function ride(p: BasePart, x: number, y: number, z: number, cf: CFrame): Weld
	p.Anchored = false
	p.Massless = true
	local w = Instance.new("Weld")
	w.Part0 = topRoot
	w.Part1 = p
	w.C0 = CFrame.new(x, y, z) * cf
	w.Parent = p
	return w
end

local function seaTops(folder: Instance): { Top }
	local rng = Random.new(11)
	local f = Instance.new("Folder")
	f.Name = "SeaTops"
	local root = part(f, { Size = Vector3.one, Transparency = 1 })
	root.Name = "Anchor"
	topRoot = root
	local out: { Top } = {}
	local function cap(kind, size: Vector3, colour: Color3, x, y, z, cf, period, phase)
		local p = part(
			f,
			{ Size = size, Color = colour, Material = Enum.Material.Neon, Transparency = 1 }
		)
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
		table.insert(out, {
			part = p,
			mesh = m,
			weld = ride(p, x, y, z, cf),
			kind = kind,
			x = x,
			y = y,
			z = z,
			cf = cf,
			period = period,
			phase = phase,
			shown = 1,
		})
	end
	for _, side in { -1, 1 } do
		for _ = 1, SEA.crests do
			-- spread evenly: from a window most of the water you see is the far part, over the rail
			local d = SEA.near + (SEA.far - SEA.near) * rng:NextNumber()
			local x = TOP_BEHIND + rng:NextNumber() * TOP_SPAN
			local z = MID_Z + side * (Layout.Beam / 2 + d)
			local yaw = CFrame.Angles(0, rng:NextNumber(-0.2, 0.2), 0)
			local period = rng:NextNumber(5, 9)
			local phase = rng:NextNumber()
			-- far ones bigger (or they are specks) and plainer (the foam behind is lost out there)
			local detail = d < 200
			local len = rng:NextNumber(16, 36) * (1 + 0.8 * (d - SEA.near) / (SEA.far - SEA.near))
			local back = side -- the wave's back: away from the ship
			-- the lip: a row of overlapping lumps of white water, uneven in height (a bumpy, breaking
			-- edge, not a clean dash), bowed forward in the middle. It breaks from the middle out:
			-- each lump a little later the further it is from the middle.
			local lumps = if detail then rng:NextInteger(3, 4) else 2
			local step = len / lumps
			for i = 1, lumps do
				local mid = -len / 2 + step * (i - 0.5) + rng:NextNumber(-0.2, 0.2) * step
				local u = mid / (len / 2)
				local bow = -back * (1 - u * u) * len * 0.06 + rng:NextNumber(-0.35, 0.35)
				local l = step * rng:NextNumber(1.4, 1.9) * (1 - 0.35 * math.abs(u)) -- (thinner at the ends)
				cap(
					"lip",
					Vector3.new(
						l,
						rng:NextNumber(0.8, 1.7) * (1 - 0.4 * math.abs(u)),
						rng:NextNumber(1.6, 2.6)
					),
					FOAM_WHITE,
					x,
					WATER_Y + 0.15,
					z,
					yaw
						* CFrame.new(mid, 0, bow)
						* CFrame.Angles(0, back * u * 0.12 + rng:NextNumber(-0.1, 0.1), 0),
					period,
					phase - math.abs(u) * 0.07
				)
			end
			-- the foam on its back: a cloud of three or four flat patches, so its edge is scalloped
			local wide = rng:NextNumber(6, 10)
			for _ = 1, if detail then 2 else 0 do
				local pl = len * rng:NextNumber(0.35, 0.6)
				local pw = wide * rng:NextNumber(0.55, 0.95)
				cap(
					"foam",
					Vector3.new(pl, 0.3, pw),
					FOAM_GREY,
					x,
					WATER_Y + 0.05 + rng:NextNumber(0, 0.03), -- (never two exactly level)
					z,
					yaw
						* CFrame.new(
							rng:NextNumber(-len * 0.32, len * 0.32),
							0,
							back * (pw / 2 + 0.4 + rng:NextNumber(0, 2))
						)
						* CFrame.Angles(0, rng:NextNumber(-0.3, 0.3), 0),
					period,
					phase - rng:NextNumber(0, 0.05)
				)
			end
			-- loose flecks further back
			for _ = 1, if detail then rng:NextInteger(0, 1) else 0 do
				local fl = rng:NextNumber(2.5, 6)
				cap(
					"fleck",
					Vector3.new(fl, 0.25, fl * rng:NextNumber(0.35, 0.6)),
					FOAM_GREY,
					x,
					WATER_Y + 0.04,
					z,
					yaw
						* CFrame.new(
							rng:NextNumber(-len / 2, len / 2),
							0,
							back * rng:NextNumber(wide, wide + 6)
						)
						* CFrame.Angles(0, rng:NextNumber(-0.6, 0.6), 0),
					period,
					phase - rng:NextNumber(0, 0.08)
				)
			end
		end
		for _ = 1, SEA.glints do
			local d = SEA.near + (SEA.far - SEA.near) * rng:NextNumber()
			local p = part(f, {
				Size = Vector3.new(rng:NextNumber(3, 6), 0.5, rng:NextNumber(0.6, 1.1)),
				Color = Color3.fromRGB(228, 236, 255),
				Material = Enum.Material.Neon,
				Transparency = 1,
			})
			local gx, gz =
				TOP_BEHIND + rng:NextNumber() * TOP_SPAN, MID_Z + side * (Layout.Beam / 2 + d)
			table.insert(out, {
				part = p,
				mesh = nil,
				weld = ride(p, gx, WATER_Y + 0.45, gz, CFrame.identity),
				kind = "glint",
				x = gx,
				y = WATER_Y + 0.45,
				z = gz,
				cf = CFrame.identity,
				period = rng:NextNumber(1.2, 2.6),
				phase = rng:NextNumber(),
				shown = 1,
			})
		end
	end
	f.Parent = folder
	return out
end

local topShade = 0

-- a whitecap's life, f from 0 to 1 over its period: how see-through each part is, and its mesh's
-- scale (it grows out from the middle, and the foam spreads)
local function capLook(kind: string, f: number): (number, Vector3?)
	if kind == "lip" then
		local rise = smooth(0, 0.16, f)
		local gone = smooth(0.4, 0.62, f)
		local a = rise * (1 - gone)
		return 1 - 0.88 * a, Vector3.new(0.6 + 0.4 * rise, 0.4 + 0.6 * rise - 0.35 * gone, 1)
	elseif kind == "foam" then
		local a = smooth(0.28, 0.44, f) * (1 - smooth(0.5, 0.97, f))
		local spread = smooth(0.28, 1, f)
		return 1 - 0.68 * a, Vector3.new(0.8 + 0.25 * spread, 1, 0.45 + 0.75 * spread)
	elseif kind == "fleck" then
		local a = smooth(0.42, 0.55, f) * (1 - smooth(0.7, 1, f))
		return 1 - 0.6 * a, nil
	end
	-- a glint flashes for a moment in each period
	return if f < 0.12 then 0.1 + f * 5 else 1, nil
end

local function moveTops(tops: { Top }, t: number)
	local root = topRoot
	if root == nil then
		return
	end
	local drift = SAIL.speed * t
	root.CFrame = CFrame.new(-drift, 0, 0)
	local shade = math.floor(t * 15) ~= topShade -- the changing look, 15 times a second
	topShade = math.floor(t * 15)
	if not shade then
		return
	end
	for _, top in tops do
		-- gone past the stern end: round to the bow end (top.x is where it rides on the anchor)
		if top.x - drift < TOP_BEHIND then
			top.x += math.ceil((TOP_BEHIND - (top.x - drift)) / TOP_SPAN) * TOP_SPAN
			top.weld.C0 = CFrame.new(top.x, top.y, top.z) * top.cf
		end
		local tr, scale = capLook(top.kind, (t / top.period + top.phase) % 1)
		tr = math.floor(tr * 50 + 0.5) / 50 -- (steps of 0.02: most ticks nothing changes)
		if tr ~= top.shown then
			top.shown = tr
			top.part.Transparency = tr
		end
		if scale and top.mesh and tr < 1 then
			scale = Vector3.new(
				math.floor(scale.X * 20 + 0.5) / 20,
				math.floor(scale.Y * 20 + 0.5) / 20,
				math.floor(scale.Z * 20 + 0.5) / 20
			)
			if scale ~= top.sized then
				top.sized = scale
				top.mesh.Scale = scale
			end
		end
	end
end

-- a thing going by: its parts, where it sits when t is 0 (its x), and what blinks or turns on it
type Passing = {
	model: Model,
	x: number,
	cur: number, -- where it is now
	blink: { part: BasePart, on: Color3, off: Color3, period: number, phase: number }?,
	beam: BasePart?,
	beamAt: Vector3?,
}

local function buoy(folder: Instance, x: number, z: number, red: boolean, phase: number): Passing
	local m = Instance.new("Model")
	m.Name = "Buoy"
	local col = if red then Color3.fromRGB(150, 38, 30) else Color3.fromRGB(34, 110, 56)
	local base = Vector3.new(x, WATER_Y, z)
	local body = part(m, {
		Class = "Part",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(5, 5, 5),
		Color = col,
		CFrame = CFrame.new(base + Vector3.new(0, 1.5, 0)) * CFrame.Angles(0, 0, math.pi / 2),
	})
	body.Material = Enum.Material.Metal
	part(m, {
		Size = Vector3.new(1.2, 6, 1.2),
		Color = col,
		CFrame = CFrame.new(base + Vector3.new(0, 6, 0)),
	})
	part(m, {
		Size = Vector3.new(3.2, 0.4, 3.2),
		Color = Color3.fromRGB(30, 30, 32),
		CFrame = CFrame.new(base + Vector3.new(0, 4, 0)),
	})
	local lamp = part(m, {
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(1.4, 1.4, 1.4),
		Color = col,
		CFrame = CFrame.new(base + Vector3.new(0, 9.4, 0)),
	})
	m.PrimaryPart = body
	m.Parent = folder
	local on = if red then Color3.fromRGB(255, 70, 50) else Color3.fromRGB(70, 255, 120)
	return {
		model = m,
		x = x,
		cur = x,
		blink = { part = lamp, on = on, off = col, period = 3, phase = phase },
	}
end

local function rocks(
	folder: Instance,
	rng: Random,
	x: number,
	z: number,
	n: number,
	r: number
): Passing
	local m = Instance.new("Model")
	m.Name = "Rocks"
	for _ = 1, n do
		local s = rng:NextNumber(0.5, 1) * r
		blob(
			m,
			Vector3.new(s * 2.2, s * 1.4, s * 1.8),
			ROCK,
			CFrame.new(
				x + rng:NextNumber(-r, r) * 1.6,
				WATER_Y + s * 0.15,
				z + rng:NextNumber(-r, r)
			) * CFrame.Angles(0, rng:NextNumber(0, 6.3), rng:NextNumber(-0.3, 0.3)),
			Enum.Material.Slate
		)
	end
	m.PrimaryPart = m:FindFirstChildWhichIsA("BasePart")
	m.Parent = folder
	return { model = m, x = x, cur = x }
end

-- an island: a long low hill of overlapping mounds, dark against the haze; lit windows on its
-- shore if it has a village, a lighthouse on its point if it has one
local function island(
	folder: Instance,
	rng: Random,
	x: number,
	z: number,
	len: number,
	village: boolean,
	lighthouse: boolean
): Passing
	local m = Instance.new("Model")
	m.Name = "Island"
	local first: BasePart? = nil
	for k = 0, 6 do
		local t = k / 6
		local h = math.sin(t * math.pi) * rng:NextNumber(40, 90) + 12
		local w = len / 4 * rng:NextNumber(0.8, 1.3)
		local p = blob(
			m,
			Vector3.new(w * 2, h * 2, w * 1.4),
			LAND,
			CFrame.new(x - len / 2 + t * len, WATER_Y - h * 0.35, z + rng:NextNumber(-20, 20)),
			Enum.Material.Grass
		)
		first = first or p
	end
	-- a rocky shore along its foot
	for k = 0, 9 do
		blob(
			m,
			Vector3.new(rng:NextNumber(14, 26), rng:NextNumber(6, 10), rng:NextNumber(10, 16)),
			ROCK,
			CFrame.new(
				x - len / 2 + k / 9 * len,
				WATER_Y + 1,
				z + (if z > MID_Z then -1 else 1) * len / 5
			),
			Enum.Material.Slate
		)
	end
	local out: Passing = { model = m, x = x, cur = x }
	if village then
		-- little houses on the shore, their windows lit
		local face = if z > MID_Z then -1 else 1
		for k = 0, 5 do
			local hx = x - len * 0.3 + k * len * 0.12 + rng:NextNumber(-4, 4)
			local hz = z + face * len / 7
			local hy = WATER_Y + 6 + rng:NextNumber(0, 8)
			part(m, {
				Size = Vector3.new(12, 10, 9),
				Color = Color3.fromRGB(46, 44, 50),
				CFrame = CFrame.new(hx, hy, hz),
			})
			part(m, {
				Class = "WedgePart",
				Size = Vector3.new(12, 5, 4.5),
				Color = Color3.fromRGB(30, 26, 28),
				CFrame = CFrame.new(hx, hy + 7.5, hz - face * 2.25)
					* CFrame.Angles(0, if face > 0 then math.pi else 0, 0),
			})
			for j = -1, 1, 2 do
				if rng:NextNumber() < 0.75 then
					part(m, {
						Size = Vector3.new(2, 2.6, 0.3),
						Color = Color3.fromRGB(240, 170, 80),
						Material = Enum.Material.Neon,
						CFrame = CFrame.new(hx + j * 3, hy + 0.5, hz + face * 4.6),
					})
				end
			end
		end
	end
	if lighthouse then
		local lx, lz = x + len * 0.42, z
		local top = WATER_Y + 50
		for k = 0, 5 do
			part(m, {
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(10, 9 - k * 0.5, 9 - k * 0.5),
				Color = if k % 2 == 0
					then Color3.fromRGB(210, 206, 196)
					else Color3.fromRGB(150, 40, 34),
				CFrame = CFrame.new(lx, WATER_Y + 5 + k * 10, lz)
					* CFrame.Angles(0, 0, math.pi / 2),
			})
		end
		part(m, {
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(1, 9, 9),
			Color = Color3.fromRGB(30, 30, 32),
			CFrame = CFrame.new(lx, top + 1, lz) * CFrame.Angles(0, 0, math.pi / 2),
		})
		part(m, {
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(4.5, 4.5, 4.5),
			Color = Color3.fromRGB(255, 236, 180),
			Material = Enum.Material.Neon,
			CFrame = CFrame.new(lx, top + 4, lz),
		})
		part(m, {
			Class = "WedgePart",
			Size = Vector3.new(8, 4, 8),
			Color = Color3.fromRGB(30, 30, 32),
			CFrame = CFrame.new(lx, top + 8, lz),
		})
		-- the beam: a long pale shaft from the lamp, turning
		local beam = part(m, {
			Size = Vector3.new(3, 3, 420),
			Color = Color3.fromRGB(255, 240, 200),
			Material = Enum.Material.Neon,
			Transparency = 0.82,
			CFrame = CFrame.new(lx, top + 4, lz),
		})
		out.beam = beam
		out.beamAt = Vector3.new(len * 0.42, top + 4 - WATER_Y, lz)
	end
	m.PrimaryPart = first
	m.Parent = folder
	return out
end

local function coast(folder: Instance): { Passing }
	local rng = Random.new(7)
	local list: { Passing } = {}
	local c = Instance.new("Folder")
	c.Name = "Coast"
	c.Parent = folder
	-- a channel marked by buoys: red to port, green to starboard
	for k = 0, 5 do
		local x = BEHIND + (k + 0.5) / 6 * SPAN
		table.insert(list, buoy(c, x, MID_Z - 170 - rng:NextNumber(0, 40), true, k * 0.7))
		table.insert(
			list,
			buoy(c, x + SPAN / 12, MID_Z + 170 + rng:NextNumber(0, 40), false, k * 0.7 + 1.5)
		)
	end
	-- rocks breaking the water out past the buoys
	for k = 0, 7 do
		local side = if k % 2 == 0 then -1 else 1
		local x = BEHIND + (k + rng:NextNumber(0, 0.6)) / 8 * SPAN
		table.insert(
			list,
			rocks(
				c,
				rng,
				x,
				MID_Z + side * rng:NextNumber(260, 420),
				rng:NextInteger(2, 4),
				rng:NextNumber(5, 10)
			)
		)
	end
	-- islands far out, one with a village, one with the lighthouse
	table.insert(list, island(c, rng, BEHIND + SPAN * 0.2, MID_Z - 720, 420, true, false))
	table.insert(list, island(c, rng, BEHIND + SPAN * 0.62, MID_Z + 760, 360, false, true))
	table.insert(list, island(c, rng, BEHIND + SPAN * 0.9, MID_Z - 820, 300, false, false))
	return list
end

------------------------------------------------------------------------------------ on board

local onBoard = false
local folder: Folder? = nil
local passing: { Passing } = {}
local tops: { Top } = {}
local conn: RBXScriptConnection? = nil
local saved: { [string]: any } = {}
local sounds: { Sound } = {}

local WATER_PROPS =
	{ "WaterColor", "WaterTransparency", "WaterReflectance", "WaterWaveSize", "WaterWaveSpeed" }

local function board()
	onBoard = true
	local T = workspace.Terrain
	saved = { GlobalWind = workspace.GlobalWind }
	for _, k in WATER_PROPS do
		saved[k] = (T :: any)[k]
	end
	T.WaterColor = SEA.color
	T.WaterTransparency = SEA.transparency
	T.WaterReflectance = SEA.reflectance
	T.WaterWaveSize = SEA.waveSize
	T.WaterWaveSpeed = SEA.waveSpeed
	workspace.GlobalWind = SAIL.wind

	local f = Instance.new("Folder")
	f.Name = "YachtSail"
	folder = f
	wake(f)
	passing = coast(f)
	tops = seaTops(f)
	f.Parent = workspace

	for name, id in (SAIL.sounds or {}) :: { [string]: any } do
		local s = Instance.new("Sound")
		s.Name = "YachtSail_" .. name
		s.SoundId = id.id
		s.Volume = id.volume
		s.Looped = true
		s.Parent = SoundService
		s:Play()
		table.insert(sounds, s)
	end

	local t0 = os.clock()
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		moveTops(tops, t)
		for _, p in passing do
			local x = (p.x - SAIL.speed * t - BEHIND) % SPAN + BEHIND
			p.model:PivotTo(p.model:GetPivot() + Vector3.new(x - p.cur, 0, 0))
			p.cur = x
			local b = p.blink
			if b then
				local lit = ((t + b.phase) % b.period) < 0.5
				b.part.Color = if lit then b.on else b.off
				b.part.Material = if lit then Enum.Material.Neon else Enum.Material.SmoothPlastic
			end
			if p.beam and p.beamAt then
				local lamp = Vector3.new(x + p.beamAt.X, WATER_Y + p.beamAt.Y, p.beamAt.Z)
				local turn = CFrame.Angles(0, t * 0.9, 0)
				p.beam.CFrame = CFrame.new(lamp) * turn * CFrame.new(0, 0, -p.beam.Size.Z / 2)
			end
		end
	end)
	log:debug("on board")
end

local function ashore()
	onBoard = false
	if conn then
		conn:Disconnect()
		conn = nil
	end
	if folder then
		folder:Destroy()
		folder = nil
	end
	passing = {}
	tops = {}
	topRoot = nil
	for _, s in sounds do
		s:Destroy()
	end
	sounds = {}
	local T = workspace.Terrain
	for _, k in WATER_PROPS do
		if saved[k] ~= nil then
			(T :: any)[k] = saved[k]
		end
	end
	if saved.GlobalWind then
		workspace.GlobalWind = saved.GlobalWind
	end
	log:debug("ashore")
end

function YachtSail.start()
	task.spawn(function()
		while true do
			local cam = workspace.CurrentCamera
			local here = cam ~= nil and inLook(cam.CFrame.Position)
			if here and not onBoard then
				board()
			elseif not here and onBoard then
				ashore()
			end
			task.wait(CHECK_EVERY)
		end
	end)
end

return YachtSail
