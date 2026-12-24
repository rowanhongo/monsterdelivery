--!strict
-- Night/taskProps  (server)  Skullduggery
--
-- WHAT EACH TASK LOOKS LIKE, built in its place's frame (Night/parts: the wall behind at -Z, the
-- front at +Z, the floor at Y 0). The pieces that move are named groups (Model, turned about its
-- pivot): controllers/Night/tasks moves them on every screen, broken while the task waits,
-- answering each press while you do it, and mended when it's done.
-- Rebuilt 2026-12-24 (the user: "you can definitely make them look better. Like the mummy can look
-- better"; they were plain boxes): soft shapes (Parts' egg, tube and ring), each with one joke in it.

local Parts = require(script.Parent.parts)

local Props = {}

type Kit = Parts.Kit
local M = Enum.Material
local V = Vector3.new

local function turned(x: number, y: number, z: number, rx: number, ry: number, rz: number): CFrame
	return CFrame.new(x, y, z) * CFrame.Angles(math.rad(rx), math.rad(ry), math.rad(rz))
end

local GOLD, INK, WHITE, CREAM = "#D9A93A", "#1B1B20", "#FFFFFF", "#EFE4CB"

local build: { [string]: (Kit, Model) -> () } = {}

-- a goggle eye looking out along +Z
local function eye(kit: Kit, parent: Instance, at: Vector3, wide: number, look: Vector3?)
	local to = look or Vector3.zero
	kit.egg(parent, "Eye", { wide, wide * 1.1, wide * 0.6 }, at, WHITE)
	kit.egg(
		parent,
		"Pupil",
		{ wide * 0.46, wide * 0.5, wide * 0.3 },
		at + V(to.X * wide, to.Y * wide, wide * 0.2),
		INK
	)
end

-- THE TOASTER, in a temper: catch the toast on the plate
function build.toaster(kit, m)
	local RED, DEEP = "#C2453B", "#8E2C26"
	kit.box(m, "Counter", { 5.6, 2.8, 2.7 }, V(0, 1.6, 0), RED)
	kit.box(m, "Kick", { 5.2, 0.4, 2.5 }, V(0, 0.2, 0), "#3A2A22")
	kit.box(m, "Top", { 6, 0.3, 3 }, V(0, 3.15, 0), "#F6EEDC")
	kit.rod(m, "Edge", 6, 0.3, turned(0, 3.15, 1.5, 0, 0, 90), "#F6EEDC")
	for _, x in { -1.38, 1.38 } do
		kit.box(m, "Door", { 2.45, 2.2, 0.14 }, V(x, 1.6, 1.4), DEEP)
		kit.box(m, "Panel", { 2.05, 1.8, 0.14 }, V(x, 1.6, 1.46), RED)
		local s = if x > 0 then -1 else 1
		kit.rod(m, "Handle", 0.7, 0.16, V(x + s * 0.8, 1.9, 1.7), GOLD, M.Metal)
	end
	local t = kit.group(m, "Toaster", V(-1.2, 3.33, 0))
	local MINT, CHROME = "#79CDBE", "#DDE3EA"
	kit.box(t, "Body", { 2.1, 1.15, 1.5 }, V(-1.2, 4.05, 0), MINT)
	kit.box(t, "Fill", { 2.1, 0.7, 0.9 }, V(-1.2, 4.68, 0), MINT)
	for _, z in { -0.4, 0.4 } do
		kit.rod(t, "Round", 2.1, 0.7, turned(-1.2, 4.62, z, 0, 0, 90), MINT)
	end
	for _, x in { -2.25, -0.15 } do
		kit.egg(t, "End", { 0.5, 1.6, 1.55 }, V(x, 4.25, 0), CHROME, M.Metal)
	end
	kit.box(t, "Skirt", { 2.3, 0.18, 1.6 }, V(-1.2, 3.52, 0), CHROME, M.Metal)
	for _, x in { -2, -0.4 } do
		for _, z in { -0.55, 0.55 } do
			kit.ball(t, "Foot", 0.3, V(x, 3.42, z), INK)
		end
	end
	for _, z in { -0.32, 0.32 } do
		kit.box(t, "Slot", { 1.6, 0.08, 0.34 }, V(-1.2, 5.02, z), INK)
	end
	kit.box(t, "Lever", { 0.32, 0.2, 0.55 }, V(0.18, 4.6, 0), INK)
	-- (its face)
	for _, s in { -1, 1 } do
		eye(kit, t, V(-1.2 + s * 0.36, 4.4, 0.76), 0.5, V(-s * 0.1, -0.05, 0))
		kit.beam(
			t,
			"Brow",
			V(-1.2 + s * 0.66, 4.86, 0.92),
			V(-1.2 + s * 0.12, 4.62, 0.95),
			{ 0.15, 0.14 },
			INK
		)
	end
	kit.tube(
		t,
		"Mouth",
		{ V(-1.6, 3.8, 0.78), V(-1.4, 3.96, 0.78), V(-1, 3.96, 0.78), V(-0.8, 3.8, 0.78) },
		0.13,
		INK
	)
	for k, z in { -0.32, 0.32 } do
		local s = kit.group(m, "Toast" .. k, V(-1.2, 4.9, z))
		for _, l in
			{
				{ 1, 0.24, "#B8752F" },
				{ 0.8, 0.28, "#F2CF93" },
			}
		do
			local w, thick, c = l[1] :: number, l[2] :: number, l[3] :: string
			kit.box(s, "Bread", { 1.1 * w, 0.85 * w, thick }, V(-1.2, 4.75, z), c)
			for _, x in { -0.27, 0.27 } do
				kit.rod(
					s,
					"Lobe",
					thick,
					0.66 * w,
					turned(-1.2 + x * w, 4.72 + 0.46 * w, z, 90, 0, 0),
					c
				)
			end
		end
	end
	kit.rod(m, "Plate", 0.12, 2.1, V(1.55, 3.37, 0.1), WHITE)
	kit.rod(m, "PlateRing", 0.14, 1.75, V(1.55, 3.37, 0.1), "#5AA9C9")
	kit.rod(m, "PlateMiddle", 0.16, 1.55, V(1.55, 3.37, 0.1), WHITE)
end

-- THE BLOCKED BATH: plunge it
function build.bath(kit, m)
	local TUB = "#F7F4EC"
	local function stadium(
		parent: Instance,
		name: string,
		y: number,
		tall: number,
		wide: number,
		c: string
	)
		kit.box(parent, name, { 2.6, tall, wide }, V(0, y, 0), c)
		for _, x in { -1.3, 1.3 } do
			kit.rod(parent, name, tall, wide, V(x, y, 0), c)
		end
	end
	stadium(m, "Tub", 1.9, 1.8, 3.2, TUB)
	kit.egg(m, "Belly", { 5.5, 1.9, 3 }, V(0, 1.15, 0), TUB)
	kit.box(m, "Stripe", { 2.6, 0.16, 3.24 }, V(0, 2.2, 0), "#5AA9C9")
	for _, x in { -1.3, 1.3 } do
		kit.rod(m, "Stripe", 0.16, 3.24, V(x, 2.2, 0), "#5AA9C9")
	end
	-- the rolled rim
	local rim = {}
	for k = 0, 6 do
		local a = math.rad(-90 + k * 30)
		table.insert(rim, V(1.3 + math.cos(a) * 1.6, 2.95, math.sin(a) * 1.6))
	end
	for k = 0, 6 do
		local a = math.rad(90 + k * 30)
		table.insert(rim, V(-1.3 + math.cos(a) * 1.6, 2.95, math.sin(a) * 1.6))
	end
	table.insert(rim, rim[1])
	kit.tube(m, "Rim", rim, 0.46, WHITE)
	-- the lion feet
	for _, x in { -1.9, 1.9 } do
		for _, z in { 1.05, -1.05 } do
			kit.egg(m, "Leg", { 0.6, 1.1, 0.6 }, V(x, 0.65, z), GOLD, M.Metal)
			kit.egg(m, "Paw", { 0.75, 0.42, 0.9 }, V(x, 0.21, z + 0.12), GOLD, M.Metal)
		end
	end
	-- the taps
	kit.tube(m, "Pipe", {
		V(-1.9, 2.6, -1.75),
		V(-1.9, 4.5, -1.75),
		V(-1.9, 4.85, -1.5),
		V(-1.9, 4.75, -1),
		V(-1.9, 4.45, -0.85),
	}, 0.3, GOLD, M.Metal)
	for _, s in { -1, 1 } do
		kit.beam(
			m,
			"Tap",
			V(-1.9, 3.9, -1.75),
			V(-1.9 + s * 0.65, 3.9, -1.75),
			{ 0.18, 0.18 },
			GOLD,
			M.Metal
		)
		kit.ball(
			m,
			"Knob",
			0.4,
			V(-1.9 + s * 0.7, 3.9, -1.75),
			if s < 0 then "#D3263A" else "#3C7FD0"
		)
	end
	local w = kit.group(m, "Water", V(0, 2.8, 0))
	stadium(w, "Wet", 2.8, 0.1, 2.9, "#6E7B3A")
	local g = kit.group(m, "Gunk", V(0, 2.8, 0))
	for k, b in
		{
			{ -2.2, 0.6, 0.8 },
			{ -1.3, -0.8, 0.6 },
			{ 0.6, 0.9, 0.7 },
			{ 2.3, -0.4, 0.75 },
			{ 0.7, -0.9, 0.5 },
		}
	do
		kit.egg(
			g,
			"Blob",
			{ b[3], b[3] * 0.7, b[3] },
			V(b[1], 2.88, b[2]),
			if k % 2 == 0 then "#4F5B24" else "#8B9A3F"
		)
	end
	local suds = kit.group(m, "Suds", V(0, 2.8, 0))
	for _, b in
		{
			{ -2.3, 0.5, 0.9 },
			{ -1.8, -0.3, 0.7 },
			{ -2.5, -0.4, 0.6 },
			{ 2.4, 0.5, 0.7 },
			{ 2.2, -0.5, 0.9 },
			{ 0.3, -1, 0.6 },
		}
	do
		kit.ball(suds, "Bubble", b[3], V(b[1], 2.95, b[2]), WHITE)
	end
	local d = kit.group(m, "Duck", V(1.4, 2.85, 0.3))
	local DUCK = "#FFD92E"
	kit.egg(d, "Body", { 1.05, 0.85, 1.4 }, V(1.4, 3.15, 0.25), DUCK)
	kit.egg(d, "Tail", { 0.5, 0.6, 0.6 }, turned(1.4, 3.45, -0.4, -35, 0, 0), DUCK)
	for _, s in { -1, 1 } do
		kit.egg(d, "Wing", { 0.24, 0.5, 0.8 }, V(1.4 + s * 0.5, 3.2, 0.15), "#F2B91C")
	end
	kit.ball(d, "Head", 0.85, V(1.4, 3.85, 0.6), DUCK)
	kit.egg(d, "Beak", { 0.5, 0.18, 0.42 }, V(1.4, 3.74, 1.05), "#FF7A1F")
	for _, s in { -1, 1 } do
		eye(kit, d, V(1.4 + s * 0.2, 4, 0.94), 0.22)
	end
	local p = kit.group(m, "Plunger", V(-0.6, 2.8, 0.2))
	kit.rod(p, "Stick", 3.2, 0.26, V(-0.6, 5, 0.2), "#B07A45", M.Wood)
	kit.ball(p, "End", 0.38, V(-0.6, 6.6, 0.2), "#8A5A30")
	kit.egg(p, "Dome", { 1.35, 1.3, 1.35 }, V(-0.6, 3.2, 0.2), "#C9302F")
	kit.rod(p, "Lip", 0.16, 1.5, V(-0.6, 2.95, 0.2), "#9E1F22")
end

-- THE MUMMY has come undone, down to its shorts: wrap it up again
function build.mummy(kit, m)
	local LAPIS, SKIN, SKIN_LOW = "#22509A", "#A98E62", "#8A7148"
	-- the case, shaped as one: narrow at the feet, wide at the shoulders
	kit.box(m, "Inside", { 2.7, 8.9, 0.3 }, V(0, 4.85, -1.5), LAPIS)
	for _, s in { -1, 1 } do
		kit.tri(m, "Inside", V(s * 1.35, 6.6, -1.5), V(0, -6.2, 0), V(s, 0, 0), 0.3, LAPIS)
		kit.tri(m, "Inside", V(s * 1.35, 6.6, -1.5), V(0, 2.7, 0), V(s, 0, 0), 0.3, LAPIS)
		local foot, shoulder, top =
			V(s * 1.4, 0.3, -0.75), V(s * 2.4, 6.6, -0.75), V(s * 1.45, 9.3, -0.75)
		kit.beam(m, "Wall", foot, shoulder, { 0.4, 1.8 }, GOLD)
		kit.beam(m, "Wall", shoulder, top, { 0.4, 1.8 }, GOLD)
		for k = 0, 4 do
			local a = foot:Lerp(shoulder, 0.1 + k * 0.19)
			kit.beam(
				m,
				"Band",
				a,
				a:Lerp(shoulder, 0.1),
				{ 0.46, 1.86 },
				if k % 2 == 0 then LAPIS else "#B3242F"
			)
		end
		-- (the winged sun over it)
		for k = 0, 2 do
			kit.egg(
				m,
				"Feather",
				{ 1.5 - k * 0.28, 0.32, 0.2 },
				turned(s * (0.95 - k * 0.12), 9.95 - k * 0.25, 0.25, 0, 0, s * (14 - k * 6)),
				if k == 1 then LAPIS else GOLD
			)
		end
	end
	kit.box(m, "Lintel", { 3.3, 0.45, 1.9 }, V(0, 9.4, -0.75), GOLD)
	kit.ball(m, "Sun", 0.85, V(0, 9.85, 0.2), "#E0483A")
	kit.box(m, "Step", { 4.4, 0.35, 2.7 }, V(0, 0.17, -0.45), "#C99A5B", M.Sandstone)
	for k, y in { 2.2, 4.6, 6.4, 8.4 } do
		for _, s in { -1, 1 } do
			kit.ball(m, "Star", 0.2, V(s * (1.05 + (k % 2) * 0.25), y, -1.34), "#F2CF6A")
		end
	end
	local b = kit.group(m, "Mummy", V(0, 0.4, -0.3))
	for _, s in { -1, 1 } do
		kit.egg(b, "Leg", { 0.7, 2.7, 0.7 }, V(s * 0.45, 1.9, -0.3), SKIN)
		kit.ball(b, "Knee", 0.62, V(s * 0.45, 1.95, -0.12), SKIN_LOW)
		kit.egg(b, "Foot", { 0.72, 0.5, 1.2 }, V(s * 0.48, 0.62, 0.02), SKIN)
		-- the arms out in front, as mummies do
		kit.tube(
			b,
			"Arm",
			{ V(s * 0.95, 5.45, -0.25), V(s * 1.2, 5, 0.35), V(s * 1.05, 5.1, 1.15) },
			0.42,
			SKIN
		)
		kit.egg(b, "Hand", { 0.5, 0.36, 0.6 }, turned(s * 1.02, 5.05, 1.45, 25, 0, 0), SKIN)
		-- the shorts
		kit.egg(b, "ShortsLeg", { 0.95, 1.1, 0.95 }, V(s * 0.48, 2.85, -0.3), WHITE)
	end
	kit.egg(b, "Chest", { 1.75, 2.7, 1.15 }, V(0, 4.75, -0.3), SKIN)
	for k = 0, 2 do
		kit.egg(b, "Rib", { 1.35 - k * 0.1, 0.14, 0.3 }, V(0, 5.15 - k * 0.38, 0.16), SKIN_LOW)
	end
	kit.egg(b, "Shorts", { 1.9, 1.2, 1.3 }, V(0, 3.35, -0.3), WHITE)
	for _, h in { { -0.5, 3.4 }, { 0.15, 3.15 }, { 0.6, 3.5 }, { -0.5, 2.75 }, { 0.5, 2.7 } } do
		kit.ball(b, "Spot", 0.24, V(h[1], h[2], 0.28 - math.abs(h[1]) * 0.18), "#E0483A")
	end
	kit.rod(b, "Neck", 0.7, 0.5, V(0, 6.1, -0.3), SKIN_LOW)
	kit.egg(b, "Head", { 1.65, 1.95, 1.55 }, V(0, 7.1, -0.3), SKIN)
	for _, s in { -1, 1 } do
		eye(kit, b, V(s * 0.36, 7.25, 0.4), 0.62, V(-s * 0.12, 0.05, 0))
		kit.egg(b, "Ear", { 0.24, 0.5, 0.4 }, V(s * 0.84, 7.1, -0.3), SKIN_LOW)
	end
	kit.egg(b, "Mouth", { 0.62, 0.34, 0.24 }, V(0, 6.62, 0.32), "#4A2620")
	for _, x in { -0.11, 0.11 } do
		kit.box(b, "Tooth", { 0.17, 0.19, 0.08 }, V(x, 6.7, 0.44), WHITE)
	end
	-- the bandages, put on one by one from the feet up: fat soft rolls, each a little askew
	local both = { -1, 1 }
	local function roll(k: number, list: { { number } })
		local g = kit.group(b, "Wrap" .. k, V(0, list[1][2], -0.3))
		for i, r in list do
			local tilt = if (k + i) % 2 == 0 then 7 else -7
			local p = kit.egg(
				g,
				"Roll",
				{ r[4], r[5], r[6] },
				turned(r[1], r[2], r[3], 0, 0, tilt),
				if (k + i) % 2 == 0 then "#F1E7D0" else "#DCCBA6",
				M.Fabric
			)
			p.Transparency = 1
		end
	end
	local function legs(y: number, w: number, tall: number, deep: number, z: number): { { number } }
		local out = {}
		for _, s in both do
			table.insert(out, { s * 0.46, y, z, w, tall, deep })
		end
		return out
	end
	local function join(...: { { number } }): { { number } }
		local out = {}
		for _, l in { ... } do
			for _, r in l do
				table.insert(out, r)
			end
		end
		return out
	end
	roll(1, join(legs(0.68, 0.9, 0.68, 1.38, 0.02), legs(1.12, 0.92, 0.62, 0.95, -0.25)))
	roll(2, join(legs(1.55, 0.94, 0.66, 0.96, -0.28), legs(2, 0.98, 0.66, 1, -0.24)))
	roll(3, join(legs(2.45, 1.06, 0.72, 1.08, -0.3), legs(2.9, 1.14, 0.72, 1.16, -0.3)))
	roll(4, { { 0, 3.35, -0.3, 2.15, 0.85, 1.55 }, { 0, 3.85, -0.3, 2.05, 0.8, 1.5 } })
	roll(5, { { 0, 4.35, -0.3, 2, 0.8, 1.46 }, { 0, 4.82, -0.3, 2.05, 0.8, 1.48 } })
	roll(6, { { 0, 5.3, -0.3, 2.15, 0.82, 1.48 }, { 0, 5.75, -0.3, 1.95, 0.75, 1.36 } })
	local arms = {}
	for _, s in both do
		table.insert(arms, { s * 1.06, 5.25, 0, 0.74, 0.8, 0.62 })
		table.insert(arms, { s * 1.2, 5.02, 0.38, 0.72, 0.78, 0.6 })
		table.insert(arms, { s * 1.13, 5.06, 0.78, 0.7, 0.74, 0.58 })
		table.insert(arms, { s * 1.06, 5.1, 1.12, 0.66, 0.7, 0.5 })
	end
	roll(7, arms)
	roll(8, { { 0, 6.18, -0.3, 1.35, 0.6, 1.25 }, { 0, 6.5, -0.32, 1.78, 0.5, 1.62 } })
	roll(9, { { 0, 7.75, -0.3, 1.85, 0.6, 1.72 }, { 0, 8.08, -0.3, 1.5, 0.5, 1.4 } })
	-- the loose bandage in a heap, one end trailing
	kit.rod(m, "Roll", 0.62, 1.05, turned(1.35, 0.88, 0.65, 0, 25, 90), "#F1E7D0", M.Fabric)
	kit.rod(m, "RollEnd", 0.66, 0.4, turned(1.35, 0.88, 0.65, 0, 25, 90), "#BFA97C")
	kit.beam(m, "Trail", V(1.2, 0.4, 0.8), V(-0.5, 0.4, 0.85), { 0.05, 0.5 }, "#F1E7D0", M.Fabric)
end

-- THE HEADLESS DINOSAUR: lift its jaw, then its skull, back on
function build.dino(kit, m)
	local BONE, LOW = CREAM, "#D3C39C"
	kit.box(m, "Plinth", { 6, 1.1, 3.4 }, V(0, 0.55, 0), "#4A2C18", M.Wood)
	kit.box(m, "Foot", { 6.2, 0.3, 3.6 }, V(0, 0.15, 0), "#2F1B0E", M.Wood)
	kit.box(m, "Trim", { 6.2, 0.18, 3.6 }, V(0, 1.17, 0), GOLD, M.Metal)
	kit.box(m, "Sand", { 5.6, 0.1, 3 }, V(0, 1.27, 0), "#D9BE8C", M.Sand)
	kit.plaque(m, "T. REX  (NO HEAD)", { 3, 0.62 }, V(0, 0.62, 1.72), GOLD, INK)
	kit.rod(m, "Post", 2.6, 0.16, V(-0.4, 2.6, 0), INK, M.Metal)
	for _, z in { -0.55, 0.55 } do
		kit.tube(
			m,
			"Leg",
			{ V(-0.55, 4.1, z * 0.8), V(-0.15, 3.05, z), V(-0.85, 2.1, z), V(-0.45, 1.5, z) },
			0.34,
			BONE
		)
		kit.ball(m, "Knee", 0.52, V(-0.15, 3.05, z), LOW)
		for k = -1, 1 do
			kit.egg(
				m,
				"Toe",
				{ 0.75, 0.24, 0.24 },
				turned(0, 1.42, z + k * 0.2, 0, -k * 22, 0),
				BONE
			)
		end
		kit.tube(
			m,
			"Arm",
			{ V(1.1, 4.35, z * 0.75), V(1.35, 3.9, z * 0.9), V(1.75, 4, z * 0.8) },
			0.2,
			BONE
		)
	end
	kit.egg(m, "Hip", { 1, 0.95, 1 }, V(-0.55, 4.15, 0), LOW)
	-- the backbone, tail tip to neck, knuckle by knuckle
	local spine = {
		{ -3, 4.75, 0.2 },
		{ -2.7, 4.5, 0.26 },
		{ -2.35, 4.32, 0.32 },
		{ -1.95, 4.2, 0.38 },
		{ -1.5, 4.15, 0.44 },
		{ -1.05, 4.2, 0.5 },
		{ 0, 4.45, 0.52 },
		{ 0.42, 4.62, 0.52 },
		{ 0.84, 4.82, 0.5 },
		{ 1.22, 5.08, 0.48 },
		{ 1.52, 5.42, 0.46 },
		{ 1.75, 5.82, 0.44 },
		{ 1.95, 6.2, 0.44 },
	}
	for _, s in spine do
		kit.ball(m, "Knuckle", s[3], V(s[1], s[2], 0), BONE)
		kit.egg(m, "Spur", { s[3] * 0.35, s[3] * 0.9, 0.1 }, V(s[1], s[2] + s[3] * 0.55, 0), LOW)
	end
	for k = 0, 3 do
		local x, y, r = k * 0.36, 4.45 + k * 0.17, 0.82 - math.abs(k - 1.5) * 0.1
		local hoop = {}
		for j = 0, 6 do
			local a = math.rad(70 - j * 53.3)
			table.insert(hoop, V(x + 0.1, y - r + math.sin(a) * r, math.cos(a) * r * 0.85))
		end
		kit.tube(m, "Rib", hoop, 0.16, BONE)
	end
	-- (each is built where it belongs; every screen lays it on the plinth till it's lifted)
	local jaw = kit.group(m, "Jaw", V(2.1, 6.3, 0))
	kit.egg(jaw, "Bone", { 2.1, 0.42, 0.86 }, turned(2.85, 6, 0, 0, 0, -14), BONE)
	kit.egg(jaw, "Hinge", { 0.5, 0.7, 0.9 }, V(2.05, 6.3, 0), LOW)
	for k = 0, 4 do
		for _, z in { -0.28, 0.28 } do
			kit.egg(
				jaw,
				"Tooth",
				{ 0.17, 0.42, 0.17 },
				V(2.6 + k * 0.25, 6.28 - k * 0.07, z),
				WHITE
			)
		end
	end
	local skull = kit.group(m, "Skull", V(2.1, 6.7, 0))
	kit.egg(skull, "Back", { 1.5, 1.45, 1.3 }, V(2.2, 7.1, 0), BONE)
	kit.egg(skull, "Snout", { 2.2, 0.95, 1 }, V(3, 6.85, 0), BONE)
	kit.egg(skull, "Nose", { 0.5, 0.5, 0.8 }, V(3.75, 7.05, 0), LOW)
	for _, z in { -1, 1 } do
		kit.egg(skull, "Socket", { 0.52, 0.56, 0.24 }, V(2.4, 7.2, z * 0.56), INK)
		kit.egg(skull, "Hole", { 0.6, 0.32, 0.2 }, V(3.05, 6.95, z * 0.43), "#4A3B2A")
		kit.egg(skull, "Brow", { 0.8, 0.26, 0.3 }, turned(2.45, 7.55, z * 0.5, 0, 0, -14), LOW)
		for k = 0, 4 do
			kit.egg(skull, "Tooth", { 0.18, 0.5, 0.18 }, V(2.62 + k * 0.27, 6.42, z * 0.33), WHITE)
		end
	end
end

-- THE ROCKET has run dry: pump it full
function build.rocket(kit, m)
	local RED, HULL = "#E0383F", "#F4F1EA"
	kit.rod(m, "Pad", 0.35, 4, V(-1, 0.17, 0), "#3F4450", M.Metal)
	kit.rod(m, "PadRing", 0.38, 3.5, V(-1, 0.17, 0), "#FFC94A")
	kit.rod(m, "PadMiddle", 0.41, 3, V(-1, 0.17, 0), "#3F4450", M.Metal)
	local r = kit.group(m, "Rocket", V(-1, 0.4, 0))
	kit.egg(r, "Nose", { 1.9, 4.6, 1.9 }, V(-1, 5.6, 0), RED)
	kit.rod(r, "Body", 4, 1.96, V(-1, 3.6, 0), HULL)
	kit.egg(r, "Base", { 1.96, 1.5, 1.96 }, V(-1, 1.6, 0), HULL)
	kit.rod(r, "Collar", 0.22, 2.06, V(-1, 5.6, 0), GOLD, M.Metal)
	kit.rod(r, "Band", 0.5, 2, V(-1, 2.15, 0), RED)
	kit.rod(r, "Aerial", 0.8, 0.08, V(-1, 8.1, 0), "#C9CCD3", M.Metal)
	kit.ball(r, "Tip", 0.26, V(-1, 8.5, 0), "#FFD92E", M.Neon)
	-- somebody's still in it
	kit.rod(r, "Window", 0.24, 1.3, turned(-1, 4.3, 0.95, 90, 0, 0), GOLD, M.Metal)
	kit.rod(r, "Glass", 0.28, 1, turned(-1, 4.3, 0.96, 90, 0, 0), "#6FD0F2")
	kit.egg(r, "Skull", { 0.66, 0.62, 0.2 }, V(-1, 4.3, 1.1), WHITE)
	kit.box(r, "Teeth", { 0.34, 0.2, 0.12 }, V(-1, 4, 1.1), WHITE)
	for _, s in { -1, 1 } do
		kit.egg(r, "Socket", { 0.2, 0.23, 0.12 }, V(-1 + s * 0.15, 4.32, 1.18), INK)
		kit.ball(r, "Rivet", 0.13, V(-1 + s * 0.58, 4.3, 1.02), HULL)
		kit.ball(r, "Rivet", 0.13, V(-1, 4.3 + s * 0.58, 1.02), HULL)
	end
	kit.rod(r, "Nozzle", 0.5, 1.15, V(-1, 0.85, 0), "#3A3F4B", M.Metal)
	kit.rod(r, "Bell", 0.25, 1.4, V(-1, 0.6, 0), "#5A606C", M.Metal)
	for k = 0, 2 do
		local a = math.rad(90 + k * 120)
		local out = V(math.cos(a), 0, math.sin(a))
		local at = V(-1, 1, 0)
		kit.tri(r, "Fin", at + out * 0.85, V(0, 2, 0), out * 1, 0.24, RED)
		kit.tube(
			r,
			"FinEdge",
			{ at + out * 0.9 + V(0, 2, 0), at + out * 1.85, at + out * 1.85 - V(0, 0.45, 0) },
			0.28,
			RED
		)
	end
	local f = kit.group(m, "Flame", V(-1, 0.7, 0))
	for k, c in { "#FF8A1F", "#FFD92E" } do
		local p = kit.egg(
			f,
			"Fire",
			{ 1.5 - k * 0.4, 1.7 - k * 0.4, 1.5 - k * 0.4 },
			V(-1, 0.55, 0),
			c,
			M.Neon
		)
		p.Transparency = 1
	end
	-- the pump
	local BLUE = "#2F6DB0"
	kit.box(m, "PumpFoot", { 1.7, 0.25, 1.5 }, V(2.1, 0.12, 0.2), INK)
	kit.box(m, "Pump", { 1.4, 2.1, 1.2 }, V(2.1, 1.25, 0.2), BLUE)
	kit.rod(m, "PumpTop", 1.2, 1.4, turned(2.1, 2.3, 0.2, 90, 0, 0), BLUE)
	kit.plaque(m, "FUEL", { 1.1, 0.46 }, V(2.1, 0.85, 0.84), CREAM, "#B3242F")
	kit.rod(m, "DialRim", 0.14, 1.16, turned(2.1, 1.9, 0.82, 90, 0, 0), GOLD, M.Metal)
	kit.rod(m, "Dial", 0.18, 0.98, turned(2.1, 1.9, 0.84, 90, 0, 0), HULL)
	for k = 0, 4 do
		local a = math.rad(-125 + k * 62.5)
		kit.box(
			m,
			"Tick",
			{ 0.07, 0.14, 0.04 },
			CFrame.new(2.1 + math.sin(a) * 0.38, 1.9 + math.cos(a) * 0.38, 0.94)
				* CFrame.Angles(0, 0, -a),
			if k == 0 then RED else INK
		)
	end
	local n = kit.group(m, "Needle", V(2.1, 1.9, 0.97))
	kit.box(n, "Hand", { 0.08, 0.38, 0.05 }, V(2.1, 2.05, 0.97), RED)
	kit.ball(n, "Pin", 0.14, V(2.1, 1.9, 0.97), INK)
	local h = kit.group(m, "Handle", V(2.1, 2.6, 0.2))
	kit.rod(h, "Bar", 1.3, 0.2, V(2.1, 3.3, 0.2), "#C9CCD3", M.Metal)
	kit.rod(h, "Grip", 1.3, 0.32, turned(2.1, 4, 0.2, 0, 0, 90), INK)
	for _, s in { -1, 1 } do
		kit.ball(h, "GripEnd", 0.42, V(2.1 + s * 0.65, 4, 0.2), RED)
	end
	kit.tube(m, "Hose", {
		V(1.45, 1.4, 0.4),
		V(1.05, 1.1, 0.8),
		V(0.6, 0.55, 0.95),
		V(0.1, 0.6, 0.75),
		V(-0.25, 1.15, 0.45),
	}, 0.24, INK)
end

-- THE FLAT PUFFERFISH: pump it up
function build.puffer(kit, m)
	kit.rod(m, "Stand", 1.3, 3.2, V(-0.8, 0.65, 0), "#1F4E6B")
	kit.rod(m, "Foot", 0.3, 3.5, V(-0.8, 0.15, 0), "#163A50")
	kit.rod(m, "Shelf", 0.22, 3.5, V(-0.8, 1.4, 0), GOLD, M.Metal)
	kit.plaque(m, "DO NOT POP", { 2, 0.56 }, V(-0.8, 0.75, 1.62), CREAM, INK)
	-- (built round and full; every screen lets the air out)
	local f = kit.group(m, "Fish", V(-0.8, 1.55, 0))
	local SKIN, FIN = "#FFC23A", "#FF8A1F"
	kit.egg(f, "Body", { 3.7, 3.5, 3.5 }, V(-0.8, 3.4, 0), SKIN)
	kit.egg(f, "Belly", { 3.35, 3, 3.3 }, V(-0.8, 3.12, 0.2), "#FFF3D6")
	for _, s in { -1, 1 } do
		eye(kit, f, V(-0.8 + s * 0.72, 4.15, 1.42), 0.95, V(-s * 0.12, -0.05, 0))
		kit.egg(
			f,
			"Lid",
			{ 1, 0.42, 0.6 },
			turned(-0.8 + s * 0.72, 4.62, 1.32, 0, 0, s * 12),
			"#E8A62A"
		)
		kit.egg(f, "Cheek", { 0.55, 0.36, 0.2 }, V(-0.8 + s * 1.12, 3.4, 1.36), "#FF9C8A")
		kit.egg(
			f,
			"Fin",
			{ 0.95, 0.75, 0.22 },
			turned(-0.8 + s * 2.05, 3.3, 0.2, 0, s * -25, s * 24),
			FIN
		)
		kit.egg(
			f,
			"FinTip",
			{ 0.8, 0.4, 0.2 },
			turned(-0.8 + s * 2.1, 3, 0.2, 0, s * -25, s * -8),
			FIN
		)
	end
	kit.egg(f, "Lip", { 0.78, 0.3, 0.4 }, V(-0.8, 3.5, 1.72), "#F0705A")
	kit.egg(f, "Lip", { 0.68, 0.28, 0.4 }, V(-0.8, 3.26, 1.7), "#D9553F")
	kit.egg(f, "TopFin", { 0.26, 0.8, 1.1 }, turned(-0.8, 5.2, -0.3, -20, 0, 0), FIN)
	local golden = math.pi * (3 - math.sqrt(5))
	for k = 0, 25 do
		local y = 1 - (k / 25) * 1.75
		local r = math.sqrt(math.max(0, 1 - y * y))
		local a = k * golden
		local dir = V(math.cos(a) * r, y, math.sin(a) * r)
		if dir.Z < 0.7 then
			local at = V(-0.8, 3.4, 0) + dir * 1.85
			local up = CFrame.fromMatrix(at, dir:Cross(V(0.3, 0.2, 0.9)).Unit, dir)
			kit.egg(f, "Spike", { 0.24, 0.85, 0.24 }, up, "#E88A1A")
		end
	end
	kit.rod(m, "PumpFoot", 0.2, 1.4, V(2.2, 0.1, 0.5), INK)
	kit.rod(m, "PumpTube", 2.3, 0.62, V(2.2, 1.3, 0.5), "#E0383F")
	for _, y in { 0.35, 2.4 } do
		kit.rod(m, "PumpBand", 0.24, 0.74, V(2.2, y, 0.5), GOLD, M.Metal)
	end
	local h = kit.group(m, "Handle", V(2.2, 2.6, 0.5))
	kit.rod(h, "Bar", 1.6, 0.18, V(2.2, 3.1, 0.5), "#C9CCD3", M.Metal)
	kit.rod(h, "Grip", 1.3, 0.32, turned(2.2, 3.95, 0.5, 0, 0, 90), INK)
	for _, s in { -1, 1 } do
		kit.ball(h, "GripEnd", 0.4, V(2.2 + s * 0.65, 3.95, 0.5), "#E0383F")
	end
	kit.tube(
		m,
		"Hose",
		{ V(1.95, 0.45, 0.7), V(1.45, 0.3, 1.2), V(0.95, 0.9, 1.1), V(0.85, 1.7, 0.7) },
		0.2,
		INK
	)
end

-- THE CRATE that won't stay shut: slam the lid on what's in it
function build.crate(kit, m)
	local WOOD, LIGHT, DARK = "#A9743F", "#BC8850", "#7B4F28"
	kit.box(m, "Box", { 4.6, 2.9, 3 }, V(0, 1.5, 0), DARK, M.Wood)
	for k = 0, 3 do
		kit.box(
			m,
			"Plank",
			{ 4.7, 0.64, 3.14 },
			V(0, 0.42 + k * 0.72, 0),
			if k % 2 == 0 then WOOD else LIGHT,
			M.Wood
		)
	end
	for _, x in { -2.2, 2.2 } do
		kit.box(m, "Post", { 0.55, 3, 3.34 }, V(x, 1.5, 0), DARK, M.Wood)
		for _, y in { 0.35, 2.65 } do
			kit.ball(m, "Nail", 0.2, V(x, y, 1.68), "#C9CCD3", M.Metal)
		end
	end
	kit.plaque(m, "DO NOT\nOPEN", { 2.4, 1.4 }, V(0, 1.45, 1.6), CREAM, "#B3242F")
	local SKIN, LOW = "#8A52C4", "#C79AE8"
	local t = kit.group(m, "Thing", V(0, 2.6, 0))
	kit.egg(t, "Head", { 2.2, 1.7, 1.5 }, V(0, 3.05, 0.1), SKIN)
	for _, s in { -1, 1 } do
		eye(kit, t, V(s * 0.48, 3.35, 0.78), 0.8, V(-s * 0.1, 0.08, 0))
		kit.egg(
			t,
			"Lid",
			{ 0.86, 0.34, 0.5 },
			turned(s * 0.48, 3.78, 0.68, 0, 0, s * -10),
			"#6E3CA6"
		)
		kit.tube(t, "Arm", {
			V(s * 1.5, 2.3, 0.7),
			V(s * 1.6, 3.2, 1),
			V(s * 1.75, 3.45, 1.5),
			V(s * 1.6, 3.1, 1.95),
			V(s * 1.45, 2.55, 2),
		}, 0.5, SKIN)
		kit.ball(t, "Sucker", 0.3, V(s * 1.62, 3.05, 2.12), LOW)
		kit.ball(t, "Sucker", 0.24, V(s * 1.46, 2.6, 2.18), LOW)
	end
	local l = kit.group(m, "Lid", V(0, 3, -1.6))
	for k = -1, 1 do
		kit.box(
			l,
			"Plank",
			{ 5, 0.32, 1.1 },
			V(0, 3.2, k * 1.14),
			if k == 0 then LIGHT else WOOD,
			M.Wood
		)
	end
	for _, x in { -1.7, 1.7 } do
		kit.box(l, "Batten", { 0.55, 0.2, 3.5 }, V(x, 3.44, 0), DARK, M.Wood)
		for _, z in { -1.3, 1.3 } do
			kit.ball(l, "Nail", 0.2, V(x, 3.54, z), "#C9CCD3", M.Metal)
		end
	end
	kit.box(l, "Hasp", { 0.6, 0.75, 0.14 }, V(0, 3, 1.8), GOLD, M.Metal)
	kit.ball(l, "Stud", 0.24, V(0, 2.85, 1.88), INK)
end

-- THE STOPPED CLOCK: push the pendulum in time
function build.clock(kit, m)
	local W, D = "#7A4A2A", "#4A2C18"
	kit.box(m, "Foot", { 3.9, 0.45, 2.5 }, V(0, 0.22, -0.3), D, M.Wood)
	kit.box(m, "Foot", { 3.5, 0.6, 2.2 }, V(0, 0.7, -0.3), W, M.Wood)
	kit.box(m, "Back", { 3, 5.6, 0.3 }, V(0, 3.7, -1.2), "#2B1A10", M.Wood)
	for _, s in { -1, 1 } do
		kit.box(m, "Side", { 0.4, 5.6, 1.8 }, V(s * 1.35, 3.7, -0.3), W, M.Wood)
		kit.rod(m, "Column", 5.2, 0.34, V(s * 1.42, 3.7, 0.68), D, M.Wood)
		for _, y in { 1.2, 6.2 } do
			kit.ball(m, "ColumnEnd", 0.48, V(s * 1.42, y, 0.68), GOLD, M.Metal)
		end
		kit.rod(m, "Finial", 0.5, 0.2, V(s * 1.7, 9, 0.3), GOLD, M.Metal)
		kit.ball(m, "FinialBall", 0.46, V(s * 1.7, 9.4, 0.3), GOLD, M.Metal)
	end
	-- the head: a square with a round top
	kit.box(m, "Shelf", { 4, 0.3, 2.5 }, V(0, 6.55, -0.3), D, M.Wood)
	kit.box(m, "Head", { 3.7, 2, 2.2 }, V(0, 7.6, -0.3), W, M.Wood)
	kit.rod(m, "HeadRound", 2.2, 3.7, turned(0, 8.4, -0.3, 90, 0, 0), W, M.Wood)
	kit.rod(m, "Rim", 0.24, 2.8, turned(0, 8.2, 0.82, 90, 0, 0), GOLD, M.Metal)
	kit.rod(m, "Face", 0.28, 2.45, turned(0, 8.2, 0.83, 90, 0, 0), "#FBF7EE")
	for k = 0, 11 do
		local a = math.rad(k * 30)
		local big = k % 3 == 0
		kit.box(
			m,
			"Hour",
			{ if big then 0.13 else 0.07, if big then 0.32 else 0.2, 0.05 },
			CFrame.new(math.sin(a) * 1, 8.2 + math.cos(a) * 1, 0.99) * CFrame.Angles(0, 0, -a),
			"#1C1713"
		)
	end
	local short = kit.group(m, "Hourhand", V(0, 8.2, 1.02))
	kit.box(short, "Hand", { 0.16, 0.6, 0.05 }, V(0, 8.45, 1.02), "#1C1713")
	local long = kit.group(m, "Minute", V(0, 8.2, 1.06))
	kit.box(long, "Hand", { 0.11, 0.95, 0.05 }, V(0, 8.6, 1.06), "#B3242F")
	kit.ball(long, "Pin", 0.26, V(0, 8.2, 1.08), GOLD, M.Metal)
	local p = kit.group(m, "Pendulum", V(0, 6.2, -0.2))
	kit.rod(p, "Rod", 3.4, 0.14, V(0, 4.5, -0.2), GOLD, M.Metal)
	kit.rod(p, "Bob", 0.22, 1.35, turned(0, 2.7, -0.2, 90, 0, 0), GOLD, M.Metal)
	kit.egg(p, "BobShine", { 1, 1, 0.34 }, V(0, 2.7, -0.12), "#FFD873", M.Metal)
	-- a mouse has moved in
	kit.egg(m, "Mouse", { 0.6, 0.5, 0.75 }, V(0.85, 1.22, -0.1), "#8C8790")
	for _, s in { -1, 1 } do
		kit.egg(m, "MouseEar", { 0.3, 0.32, 0.1 }, V(0.85 + s * 0.2, 1.52, 0), "#E6A6A6")
		kit.ball(m, "MouseEye", 0.1, V(0.85 + s * 0.12, 1.3, 0.24), INK)
	end
	kit.ball(m, "MouseNose", 0.12, V(0.85, 1.18, 0.3), "#E06A7A")
end

-- THE LOOSE SHIELD: hammer its nails in
function build.shield(kit, m)
	local W, D = "#6B4326", "#4A2C18"
	kit.box(m, "Rack", { 5.4, 0.5, 1.3 }, V(0, 0.25, -1), D, M.Wood)
	for _, x in { -2.2, 2.2 } do
		kit.box(m, "Post", { 0.6, 8, 0.6 }, V(x, 4, -1.2), W, M.Wood)
		kit.ball(m, "PostEnd", 0.85, V(x, 8.2, -1.2), GOLD, M.Metal)
	end
	kit.box(m, "Beam", { 5.4, 0.7, 0.6 }, V(0, 7.6, -1.2), D, M.Wood)
	kit.box(m, "Beam", { 5.4, 0.7, 0.6 }, V(0, 2.2, -1.2), D, M.Wood)
	local s = kit.group(m, "Shield", V(0, 7.2, -0.7))
	kit.rod(s, "Wood", 0.4, 4.7, turned(0, 4.9, -0.65, 90, 0, 0), "#B3242F", M.Wood)
	kit.ring(s, "Rim", V(0, 4.9, -0.55), 2.4, 0.34, 20, "#C9CCD3", M.Metal)
	for k = 0, 7 do
		local a = math.rad(k * 45)
		kit.ball(
			s,
			"Rivet",
			0.26,
			V(math.cos(a) * 2.4, 4.9 + math.sin(a) * 2.4, -0.36),
			GOLD,
			M.Metal
		)
	end
	-- (its arms curl round, as a Viking's do)
	for k = 0, 3 do
		local arm = {}
		for j = 0, 4 do
			local a = math.rad(k * 90 + j * 17)
			local r = 0.7 + j * 0.36
			table.insert(arm, V(math.cos(a) * r, 4.9 + math.sin(a) * r, -0.42))
		end
		kit.tube(s, "Swirl", arm, 0.36, CREAM)
	end
	kit.ring(s, "BossRim", V(0, 4.9, -0.42), 0.72, 0.2, 12, GOLD, M.Metal)
	kit.egg(s, "Boss", { 1.35, 1.35, 1 }, V(0, 4.9, -0.45), "#C9CCD3", M.Metal)
	for k, a in { 150, 30, 270 } do
		local x, y = math.cos(math.rad(a)) * 1.75, 4.9 + math.sin(math.rad(a)) * 1.75
		local n = kit.group(m, "Nail" .. k, V(x, y, -0.4))
		kit.rod(n, "Pin", 0.8, 0.17, turned(x, y, 0, 90, 0, 0), "#D7DAE0", M.Metal)
		kit.rod(n, "Top", 0.14, 0.52, turned(x, y, 0.42, 90, 0, 0), "#D7DAE0", M.Metal)
	end
	local h = kit.group(m, "Hammer", V(2.9, 3.6, 2.2))
	kit.rod(h, "Shaft", 2.5, 0.28, V(2.9, 4.6, 2.2), "#B07A45", M.Wood)
	kit.rod(h, "Wrap", 0.8, 0.34, V(2.9, 3.75, 2.2), "#7A2A22", M.Fabric)
	kit.box(h, "Iron", { 0.8, 0.8, 1 }, V(2.9, 5.9, 2.1), "#5A606C", M.Metal)
	for _, z in { 1.55, 2.65 } do
		kit.rod(h, "Head", 0.24, 1, turned(2.9, 5.9, z, 90, 0, 0), "#7C838F", M.Metal)
	end
end

-- THE FLAT FLAMINGO, the yacht's pool float: pump it up
function build.flamingo(kit, m)
	local PINK, DEEP, PALE = "#FF7FA8", "#E8557F", "#FFC2D4"
	-- (built full; every screen lets the air out: the float shrinks, the neck flops over it)
	local f = kit.group(m, "Float", V(-0.7, 0, 0))
	for k = 0, 11 do
		local round = CFrame.new(-0.7, 0.95, 0) * CFrame.Angles(0, math.rad(k * 30), 0)
		local at = round * CFrame.new(1.45, 0, 0)
		kit.ball(f, "Ring", 1.36, round * CFrame.new(1.5, 0, 0), PINK)
		kit.rod(
			f,
			"Ring",
			0.85,
			1.36,
			at * CFrame.Angles(math.rad(90), 0, 0),
			if k % 3 == 0 then PALE else PINK
		)
	end
	kit.egg(f, "Tail", { 1.1, 1.3, 1 }, turned(1.1, 1.75, 0, 0, 0, -35), DEEP)
	kit.egg(f, "Tail", { 0.8, 1, 0.7 }, turned(1.35, 2.25, 0, 0, 0, -50), PALE)
	for _, s in { -1, 1 } do
		kit.egg(f, "Wing", { 2, 0.95, 0.5 }, turned(-0.5, 1.5, s * 1.75, s * 12, 0, 12), DEEP)
		kit.egg(f, "WingTip", { 1.2, 0.6, 0.5 }, turned(0.35, 1.7, s * 1.8, s * 12, 0, 22), PALE)
	end
	local n = kit.group(m, "Neck", V(-2, 1.2, 0.2))
	kit.tube(n, "Neck", {
		V(-2, 1.2, 0.2),
		V(-2.35, 2.1, 0.25),
		V(-2.4, 3, 0.3),
		V(-2.05, 3.9, 0.35),
		V(-1.55, 4.6, 0.4),
		V(-1.4, 5.3, 0.4),
	}, 0.78, PINK)
	kit.egg(n, "Head", { 1.6, 1.35, 1.25 }, V(-1.15, 5.75, 0.4), PINK)
	kit.egg(n, "Beak", { 1, 0.6, 0.6 }, turned(-0.25, 5.6, 0.4, 0, 0, -18), "#FFF3E6")
	kit.egg(n, "BeakTip", { 0.5, 0.75, 0.5 }, turned(0.22, 5.28, 0.4, 0, 0, 18), INK)
	eye(kit, n, V(-1, 5.95, 0.98), 0.55, V(0.1, 0, 0))
	kit.egg(n, "Lid", { 0.62, 0.26, 0.4 }, turned(-1, 6.2, 0.94, 0, 0, -12), DEEP)
	for k = -1, 1 do
		kit.egg(
			n,
			"Tuft",
			{ 0.18, 0.6, 0.18 },
			turned(-1.3 + k * 0.16, 6.55, 0.4, 0, 0, -k * 24),
			DEEP
		)
	end
	kit.rod(m, "PumpFoot", 0.2, 1.4, V(2.3, 0.1, 0.6), INK)
	kit.rod(m, "PumpTube", 2.3, 0.62, V(2.3, 1.3, 0.6), "#F3EAD6")
	for _, y in { 0.35, 1.35, 2.4 } do
		kit.rod(m, "PumpBand", 0.24, 0.74, V(2.3, y, 0.6), "#1F6E8C")
	end
	local h = kit.group(m, "Handle", V(2.3, 2.6, 0.6))
	kit.rod(h, "Bar", 1.6, 0.18, V(2.3, 3.1, 0.6), "#C9CCD3", M.Metal)
	kit.rod(h, "Grip", 1.3, 0.32, turned(2.3, 3.95, 0.6, 0, 0, 90), "#1F6E8C")
	kit.tube(
		m,
		"Hose",
		{ V(2.05, 0.4, 0.9), V(1.6, 0.25, 1.4), V(1, 0.3, 1.5), V(0.4, 0.55, 1.35) },
		0.2,
		INK
	)
end

-- THE LOBSTERS that won't be dinner: a gloved hand and a silver lid, slammed as each runs under it
function build.lobster(kit, m)
	local CLOTH, FOLD, SILVER = "#F2ECDF", "#D9D0BC", "#D5DAE0"
	kit.box(m, "Table", { 6, 2.9, 2.9 }, V(0, 1.55, 0), CLOTH, M.Fabric)
	kit.box(m, "Hem", { 6.12, 0.3, 3.02 }, V(0, 0.45, 0), FOLD, M.Fabric)
	for k = -4, 4 do
		kit.rod(
			m,
			"Fold",
			2.7,
			0.3,
			V(k * 0.68, 1.5, 1.42),
			if k % 2 == 0 then CLOTH else FOLD,
			M.Fabric
		)
	end
	kit.box(m, "Top", { 6.2, 0.16, 3.1 }, V(0, 3.05, 0), CLOTH, M.Fabric)
	-- the platter at the back, where the caught ones lie
	kit.egg(m, "Platter", { 5.7, 0.4, 1.5 }, V(0, 3.45, -0.85), SILVER, M.Metal)
	kit.box(m, "PlatterFoot", { 3, 0.3, 0.7 }, V(0, 3.2, -0.85), SILVER, M.Metal)
	for k = -2, 2 do
		kit.egg(
			m,
			"Lettuce",
			{ 1.2, 0.25, 0.9 },
			turned(k * 1.02, 3.62, -0.9, 0, k * 40, 0),
			"#6FA544"
		)
	end
	for _, x in { -0.85, 0.85 } do
		kit.egg(m, "Lemon", { 0.6, 0.42, 0.42 }, V(x, 3.84, -0.55), "#FFD93A")
	end
	local RED, DARK = "#E2402F", "#A92A20"
	for k = 1, 3 do
		local at = V(0, 3.13, 0.45)
		local l = kit.group(m, "Lobster" .. k, at)
		kit.egg(l, "Body", { 0.85, 0.7, 1 }, at + V(0, 0.45, 0), RED)
		for j = 1, 3 do
			kit.egg(
				l,
				"Tail",
				{ 0.72 - j * 0.1, 0.5 - j * 0.05, 0.4 },
				at + V(0, 0.42, -0.35 - j * 0.24),
				if j % 2 == 0 then RED else DARK
			)
		end
		for _, s in { -1, 1 } do
			kit.beam(
				l,
				"Stalk",
				at + V(s * 0.18, 0.65, 0.3),
				at + V(s * 0.24, 1.05, 0.4),
				{ 0.09, 0.09 },
				DARK
			)
			kit.ball(l, "Eye", 0.3, at + V(s * 0.24, 1.12, 0.42), WHITE)
			kit.ball(l, "Pupil", 0.15, at + V(s * 0.22, 1.12, 0.53), INK)
			kit.tube(l, "Arm", {
				at + V(s * 0.35, 0.5, 0.25),
				at + V(s * 0.75, 0.6, 0.45),
				at + V(s * 0.85, 0.95, 0.5),
			}, 0.17, DARK)
			kit.egg(l, "Claw", { 0.42, 0.7, 0.32 }, at + V(s * 0.76, 1.25, 0.5), RED)
			kit.egg(l, "Pincer", { 0.2, 0.5, 0.24 }, at + V(s * 1.03, 1.25, 0.52), DARK)
			for j = 0, 2 do
				kit.beam(
					l,
					"Leg",
					at + V(s * 0.3, 0.35, 0.15 - j * 0.25),
					at + V(s * 0.62, 0.02, 0.2 - j * 0.32),
					{ 0.08, 0.08 },
					DARK
				)
			end
		end
	end
	-- the lid, and whose hand it's in
	local d = kit.group(m, "Lid", V(0, 3.13, 0.45))
	kit.rod(d, "Rim", 0.16, 2.1, V(0, 3.24, 0.45), SILVER, M.Metal)
	kit.rod(d, "Dome", 0.7, 1.9, V(0, 3.6, 0.45), SILVER, M.Metal)
	kit.egg(d, "Dome", { 1.9, 1.4, 1.9 }, V(0, 3.93, 0.45), SILVER, M.Metal)
	kit.ball(d, "Knob", 0.4, V(0, 4.7, 0.45), GOLD, M.Metal)
	kit.egg(d, "Glove", { 0.95, 0.65, 0.85 }, V(0.1, 4.95, 0.45), WHITE)
	for j = -1, 1 do
		kit.egg(d, "Finger", { 0.24, 0.6, 0.26 }, V(-0.32, 4.72, 0.45 + j * 0.27), WHITE)
	end
	kit.rod(d, "Cuff", 0.35, 0.72, turned(0.62, 5.15, 0.65, 0, 0, 65), WHITE)
	kit.rod(d, "Sleeve", 0.8, 0.85, turned(1.12, 5.4, 0.65, 0, 0, 65), INK, M.Fabric)
end

-- THE CORK that's holding on: shake the bottle
function build.cork(kit, m)
	local SILVER, GLASS = "#CDD3DA", "#1F5A38"
	kit.rod(m, "Stand", 0.35, 3.1, V(0, 0.17, 0), "#5A3420", M.Wood)
	kit.rod(m, "Bucket", 1.2, 2.9, V(0, 0.95, 0), SILVER, M.Metal)
	kit.rod(m, "Bucket", 1.5, 3.2, V(0, 2.2, 0), SILVER, M.Metal)
	kit.rod(m, "Band", 0.2, 3.36, V(0, 2.95, 0), GOLD, M.Metal)
	kit.rod(m, "Band", 0.16, 3.02, V(0, 1.55, 0), GOLD, M.Metal)
	for _, s in { -1, 1 } do
		kit.ball(m, "Lug", 0.5, V(s * 1.65, 2.35, 0), GOLD, M.Metal)
	end
	kit.plaque(m, "DO NOT SHAKE", { 1.9, 0.5 }, V(0, 2.25, 1.62), CREAM, "#B3242F")
	for k = 0, 9 do
		local a = math.rad(k * 36)
		kit.box(
			m,
			"Ice",
			{ 0.62, 0.62, 0.62 },
			turned(math.cos(a) * 1.22, 3.05, math.sin(a) * 1.22, k * 31, k * 47, k * 13),
			if k % 2 == 0 then "#DDF3FA" else "#BFE3F0",
			M.Glass
		)
	end
	local b = kit.group(m, "Bottle", V(0, 1.4, 0))
	kit.rod(b, "Glass", 3.6, 1.8, V(0, 3.2, 0), GLASS)
	kit.egg(b, "Shoulder", { 1.8, 2.2, 1.8 }, V(0, 5, 0), GLASS)
	kit.rod(b, "Foil", 1.7, 0.82, V(0, 6.4, 0), GOLD, M.Foil)
	kit.rod(b, "Collar", 0.3, 1, V(0, 5.75, 0), GOLD, M.Metal)
	kit.rod(b, "Lip", 0.2, 0.95, V(0, 7.25, 0), GLASS)
	kit.box(b, "Label", { 1.3, 1.1, 0.1 }, V(0, 4.2, 0.88), CREAM)
	kit.plaque(b, "1931", { 1.1, 0.5 }, V(0, 4.35, 0.95), CREAM, INK)
	kit.box(b, "Stripe", { 1.1, 0.12, 0.05 }, V(0, 3.95, 0.95), "#B3242F")
	-- the cork itself, and it isn't keen
	local c = kit.group(m, "Cork", V(0, 7.35, 0))
	kit.rod(c, "Stem", 0.9, 0.66, V(0, 7.2, 0), "#C79A63")
	kit.egg(c, "Cap", { 1.25, 1.1, 1.25 }, V(0, 7.95, 0), "#D9AE78")
	for _, s in { -1, 1 } do
		eye(kit, c, V(s * 0.27, 8.1, 0.5), 0.42, V(0, -0.12, 0))
		kit.box(
			c,
			"Brow",
			{ 0.42, 0.1, 0.12 },
			turned(s * 0.27, 8.42, 0.56, 0, 0, s * 20),
			"#6E4A25"
		)
		kit.tube(
			c,
			"Arm",
			{ V(s * 0.6, 7.8, 0.1), V(s * 0.75, 7.4, 0.25), V(s * 0.46, 7.05, 0.35) },
			0.15,
			"#C79A63"
		)
	end
	kit.egg(c, "Mouth", { 0.3, 0.14, 0.1 }, V(0, 7.72, 0.6), INK)
	-- the fizz, let go with the cork
	local f = kit.group(m, "Foam", V(0, 7.3, 0))
	for k = 0, 8 do
		local a = math.rad(k * 40)
		local low = k % 3
		kit.ball(
			f,
			"Fizz",
			0.75 - low * 0.1,
			V(
				math.cos(a) * (0.42 + low * 0.08),
				7.35 - low * 0.42,
				math.sin(a) * (0.42 + low * 0.08)
			),
			if k % 2 == 0 then WHITE else "#FFF6DC"
		)
	end
	kit.ball(f, "Fizz", 0.95, V(0, 7.65, 0), WHITE)
	kit.ball(f, "Fizz", 0.6, V(0.15, 8.15, 0.05), "#FFF6DC")
end

-- THE FOGHORN with somebody asleep in it: get up steam
function build.horn(kit, m)
	local RED, STEEL = "#B3242F", "#5A606C"
	kit.box(m, "Foot", { 5.6, 0.35, 2.6 }, V(0, 0.17, 0), "#5A3420", M.Wood)
	kit.box(m, "FootTop", { 5.2, 0.15, 2.2 }, V(0, 0.42, 0), "#8A5A34", M.Wood)
	-- the boiler
	kit.rod(m, "Boiler", 2.6, 2.1, turned(-1.2, 1.75, 0, 0, 0, 90), RED, M.Metal)
	for _, x in { -2.5, 0.1 } do
		kit.egg(m, "End", { 0.8, 2.05, 2.05 }, V(x, 1.75, 0), RED, M.Metal)
	end
	for _, x in { -2.2, -1.2, -0.2 } do
		kit.rod(m, "Hoop", 0.16, 2.2, turned(x, 1.75, 0, 0, 0, 90), GOLD, M.Metal)
	end
	kit.rod(m, "DialRim", 0.16, 1.36, turned(-1.2, 1.85, 1.08, 90, 0, 0), GOLD, M.Metal)
	kit.rod(m, "Dial", 0.2, 1.14, turned(-1.2, 1.85, 1.1, 90, 0, 0), WHITE)
	for k = 0, 4 do
		local a = math.rad(-125 + k * 62.5)
		kit.box(
			m,
			"Tick",
			{ 0.08, 0.16, 0.04 },
			CFrame.new(-1.2 + math.sin(a) * 0.42, 1.85 + math.cos(a) * 0.42, 1.21)
				* CFrame.Angles(0, 0, -a),
			if k == 3 then "#2E9E4E" elseif k == 4 then RED else INK
		)
	end
	local n = kit.group(m, "Needle", V(-1.2, 1.85, 1.24))
	kit.box(n, "Hand", { 0.09, 0.44, 0.05 }, V(-1.2, 2.02, 1.24), RED)
	kit.ball(n, "Pin", 0.17, V(-1.2, 1.85, 1.24), INK)
	kit.plaque(m, "SHH! NAPPING", { 1.7, 0.5 }, V(1.75, 1.15, 0.86), CREAM, INK)
	kit.box(m, "SignPost", { 0.18, 0.9, 0.18 }, V(1.75, 0.85, 0.7), STEEL, M.Metal)
	-- the horn
	local h = kit.group(m, "Horn", V(-1.7, 2.7, 0))
	kit.rod(h, "Neck", 0.9, 0.55, V(-1.7, 3, 0), GOLD, M.Metal)
	local from, dir = V(-1.7, 3.35, 0), V(0.8, 0.6, 0)
	local lean = math.deg(math.atan2(-0.8, 0.6))
	kit.ball(h, "Bend", 0.7, from, GOLD, M.Metal)
	for k, w in { 0.62, 0.72, 0.88, 1.1, 1.42, 1.85, 2.4 } do
		local at = from + dir * (k * 0.5 - 0.1)
		kit.rod(h, "Bell", 0.52, w, turned(at.X, at.Y, 0, 0, 0, lean), GOLD, M.Metal)
	end
	local mouth = from + dir * 3.72
	kit.rod(h, "Lip", 0.2, 2.75, turned(mouth.X, mouth.Y, 0, 0, 0, lean), "#F0CB6A", M.Metal)
	kit.rod(h, "Dark", 0.06, 2.2, turned(mouth.X + 0.1, mouth.Y + 0.07, 0, 0, 0, lean), INK)
	-- the gull
	local at = mouth + dir * 0.35
	local g = kit.group(m, "Gull", at)
	kit.egg(g, "Body", { 1.9, 1.45, 1.55 }, at, WHITE)
	kit.egg(g, "Chest", { 1.2, 1.25, 1.3 }, at + V(0.25, 0.25, 0.1), WHITE)
	for _, s in { -1, 1 } do
		kit.egg(
			g,
			"Wing",
			{ 1.7, 0.85, 0.3 },
			CFrame.new(at + V(-0.2, 0.1, s * 0.76)) * CFrame.Angles(0, 0, math.rad(28)),
			"#9AA6B2"
		)
		kit.egg(
			g,
			"WingTip",
			{ 0.8, 0.4, 0.24 },
			CFrame.new(at + V(-0.95, -0.28, s * 0.74)) * CFrame.Angles(0, 0, math.rad(28)),
			INK
		)
	end
	local head = at + V(0.35, 1.05, 0.25)
	kit.ball(g, "Head", 1.1, head, WHITE)
	for _, s in { -1, 1 } do
		eye(kit, g, head + V(s * 0.24, 0.14, 0.42), 0.34)
		kit.egg(g, "Lid", { 0.42, 0.26, 0.3 }, head + V(s * 0.24, 0.27, 0.46), "#D7DEE5")
	end
	kit.egg(g, "Beak", { 0.34, 0.3, 0.9 }, head + V(0, -0.1, 0.75), "#FFB52E")
	kit.ball(g, "BeakSpot", 0.17, head + V(0, -0.2, 1.02), RED)
	-- the lanyard
	local p = kit.group(m, "Handle", V(-2.55, 5.2, 0.5))
	kit.rod(p, "Cord", 1.5, 0.08, V(-2.55, 4.5, 0.5), INK)
	kit.ring(p, "Loop", V(-2.55, 3.45, 0.5), 0.3, 0.13, 10, RED)
	kit.tube(
		m,
		"Bracket",
		{ V(-2.55, 2.6, -0.3), V(-2.55, 5.3, -0.3), V(-2.55, 5.3, 0.5) },
		0.16,
		GOLD,
		M.Metal
	)
end

-- THE ANCHOR, and what's on the other end of it
function build.anchor(kit, m)
	local IRON, NAVY, SKIN = "#3F4652", "#22395C", "#6E90AA"
	-- the well it comes up through
	kit.rod(m, "Well", 1.5, 4.1, V(-0.5, 0.75, 0), NAVY, M.Metal)
	kit.rod(m, "WellRim", 0.3, 4.4, V(-0.5, 1.5, 0), GOLD, M.Metal)
	kit.rod(m, "Water", 0.06, 3.7, V(-0.5, 1.67, 0), "#2F86B0", M.Glass)
	for k = 0, 7 do
		local a = math.rad(k * 45 + 22)
		kit.ball(
			m,
			"Rivet",
			0.24,
			V(-0.5 + math.cos(a) * 2.05, 0.75, math.sin(a) * 2.05),
			GOLD,
			M.Metal
		)
	end
	-- the davit, and its winch
	kit.tube(m, "Davit", {
		V(2.6, 0.2, -0.9),
		V(2.6, 7.6, -0.9),
		V(2.2, 8.6, -0.7),
		V(1.2, 9.1, -0.35),
		V(-0.5, 9.1, 0),
	}, 0.5, "#EDE7DA", M.Metal)
	kit.rod(m, "Sheave", 0.3, 0.8, turned(-0.5, 8.75, 0, 90, 0, 0), GOLD, M.Metal)
	kit.box(m, "Winch", { 1, 1.1, 1 }, V(2.6, 2.7, -0.5), NAVY, M.Metal)
	kit.rod(m, "Drum", 1.1, 0.75, turned(2.6, 2.7, 0.3, 90, 0, 0), "#A8946A", M.Fabric)
	local c = kit.group(m, "Crank", V(2.6, 2.7, 0.95))
	kit.rod(c, "Hub", 0.3, 0.5, turned(2.6, 2.7, 0.95, 90, 0, 0), GOLD, M.Metal)
	kit.beam(c, "Arm", V(2.6, 2.7, 1.05), V(2.6, 3.9, 1.05), { 0.22, 0.18 }, IRON, M.Metal)
	kit.rod(c, "Grip", 0.75, 0.32, turned(2.6, 3.85, 1.45, 90, 0, 0), "#B3242F")
	kit.rod(m, "Rope", 1, 0.2, V(-0.5, 8, 0), "#C8B48A", M.Fabric)
	-- (built hauled right up; every screen lets it down the well)
	local a = kit.group(m, "Anchor", V(-0.5, 7.3, 0))
	kit.ring(a, "Eye", V(-0.5, 7.3, 0), 0.4, 0.18, 12, IRON, M.Metal)
	kit.rod(a, "Shank", 2.9, 0.42, V(-0.5, 5.6, 0), IRON, M.Metal)
	kit.rod(a, "Stock", 2.4, 0.3, turned(-0.5, 6.5, 0, 0, 0, 90), IRON, M.Metal)
	for _, s in { -1, 1 } do
		kit.ball(a, "StockEnd", 0.46, V(-0.5 + s * 1.2, 6.5, 0), IRON, M.Metal)
		kit.tube(
			a,
			"Fluke",
			{ V(-0.5, 4.15, 0), V(-0.5 + s * 0.8, 4.4, 0), V(-0.5 + s * 1.35, 5.05, 0) },
			0.42,
			IRON,
			M.Metal
		)
		kit.tri(
			a,
			"Point",
			V(-0.5 + s * 1.38, 5, 0),
			V(0, 0.75, 0),
			V(-s * 0.7, 0, 0),
			0.36,
			IRON,
			M.Metal
		)
	end
	-- the shark
	local k = kit.group(m, "Shark", V(-0.5, 3.9, 0))
	kit.egg(k, "Body", { 2.2, 5.4, 2 }, V(-0.5, 1.75, 0), SKIN)
	kit.egg(k, "Belly", { 1.7, 4.4, 1 }, V(-0.5, 1.5, 0.62), "#F1F4F6")
	kit.egg(k, "Gums", { 1.25, 0.7, 1.2 }, V(-0.5, 4.15, 0.2), "#B3242F")
	for j = 0, 9 do
		local r = math.rad(j * 36)
		kit.egg(
			k,
			"Tooth",
			{ 0.2, 0.42, 0.2 },
			V(-0.5 + math.cos(r) * 0.52, 4.5, 0.2 + math.sin(r) * 0.5),
			WHITE
		)
	end
	for _, s in { -1, 1 } do
		eye(kit, k, V(-0.5 + s * 0.5, 3.5, 0.72), 0.6, V(0, 0.16, 0))
		kit.egg(
			k,
			"Lid",
			{ 0.68, 0.3, 0.42 },
			turned(-0.5 + s * 0.5, 3.76, 0.68, 0, 0, s * 18),
			"#54748D"
		)
		kit.egg(
			k,
			"Fin",
			{ 1.3, 0.5, 0.3 },
			turned(-0.5 + s * 1.35, 2.35, 0.1, 0, 0, s * -32),
			"#54748D"
		)
	end
end

-- a station of this id (the part its E sits on comes back too)
function Props.station(id: string, base: CFrame, parent: Instance): (Model?, BasePart?)
	local make = build[id]
	if make == nil then
		return nil, nil
	end
	local kit = Parts.kit(base)
	local m = Instance.new("Model")
	m.Name = "Task_" .. id
	m.WorldPivot = base
	make(kit, m)
	kit.solid(m, { 5.4, 6, 3 }, V(0, 3, -0.2))
	local grip = kit.box(m, "Grip", { 0.2, 0.2, 0.2 }, V(0, 5, 1.8), "#000000")
	grip.Transparency = 1
	m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	m.Parent = parent
	return m, grip
end

return Props
