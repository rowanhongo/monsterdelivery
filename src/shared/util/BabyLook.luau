--!strict
-- util/BabyLook  GREYBOX (D74)
--
-- Builds a baby from a Workshop look (body, face, colour, pattern, outfit, accessory) out of
-- plain parts.
-- build(look) returns an anchored Model, PrimaryPart "Body", centred on the body, facing -Z,
-- about 3 studs tall. The workshop preview, the carried baby and the vote cards all use it.

local Workshop = require(script.Parent.Parent.config.Workshop)

local BabyLook = {}

local INK = Color3.fromRGB(59, 42, 74)
local WHITE = Color3.fromRGB(255, 244, 224)
local WOOD = Color3.fromRGB(168, 105, 63)
local BUTTER = Color3.fromRGB(255, 212, 92)
local RED = Color3.fromRGB(232, 80, 91)
local TEAL = Color3.fromRGB(43, 179, 163)

local function add(m: Model, name: string, shape: Enum.PartType, size: Vector3, cf: CFrame, col: Color3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape
	p.Size = size
	p.CFrame = cf
	p.Color = col
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = true, false, false, false, true
	p.CastShadow = false
	p.Parent = m
	return p
end

local BALL, BLOCK, CYL = Enum.PartType.Ball, Enum.PartType.Block, Enum.PartType.Cylinder

function BabyLook.build(look: any): Model
	local m = Instance.new("Model")
	m.Name = "Baby"
	-- no colour yet (the workshop's paint vat hasn't been used): bare, unpainted
	local col = (Workshop.Colours :: any)[look.Colour] or Color3.fromRGB(222, 214, 204)
	-- body; `top` is the head height, `front` how far forward the face sits
	local body: Part
	local top, front, faceY = 1.5, 1.5, 0.3
	if look.Body == "Tall" then
		body = add(m, "Body", CYL, Vector3.new(3.6, 2.4, 2.4), CFrame.Angles(0, 0, math.pi / 2), col)
		top, front, faceY = 1.8, 1.2, 0.7
	elseif look.Body == "Boxy" then
		body = add(m, "Body", BLOCK, Vector3.new(2.8, 2.8, 2.8), CFrame.new(), col)
		top, front, faceY = 1.4, 1.4, 0.3
	elseif look.Body == "Bean" then
		body = add(m, "Body", BALL, Vector3.one * 2.8, CFrame.new(0, -0.5, 0), col)
		add(m, "Head", BALL, Vector3.one * 2.1, CFrame.new(0, 1.0, 0), col)
		top, front, faceY = 2.05, 1.0, 1.0
	elseif look.Body == "Tower" then
		body = add(m, "Body", BLOCK, Vector3.new(2.8, 2.2, 2.8), CFrame.new(0, -0.5, 0), col)
		add(m, "Head", BLOCK, Vector3.new(2.2, 1.9, 2.2), CFrame.new(0, 1.5, 0), col)
		top, front, faceY = 2.45, 1.1, 1.5
	elseif look.Body == "Puff" then
		body = add(m, "Body", BALL, Vector3.one * 3, CFrame.new(), col)
		for _, x in { -1.35, 1.35 } do
			add(m, "Puff", BALL, Vector3.one * 1.9, CFrame.new(x, -0.45, 0.2), col)
		end
		add(m, "Puff", BALL, Vector3.one * 1.6, CFrame.new(0, 1.2, 0.5), col)
	else
		body = add(m, "Body", BALL, Vector3.one * 3, CFrame.new(), col)
	end
	m.PrimaryPart = body

	-- face on the -Z side
	local function eye(x: number, y: number, d: number)
		add(m, "Eye", BALL, Vector3.one * d, CFrame.new(x, y, -front + 0.05), WHITE)
		add(m, "Pupil", BALL, Vector3.one * d * 0.5, CFrame.new(x, y, -front - d * 0.32), INK)
	end
	if look.Face == "OneEye" then
		eye(0, faceY, 1.1)
	elseif look.Face == "BigEyes" then
		eye(-0.55, faceY, 0.95)
		eye(0.55, faceY, 0.95)
	elseif look.Face == "Sleepy" then
		eye(-0.45, faceY, 0.65)
		eye(0.45, faceY, 0.65)
		for _, x in { -0.45, 0.45 } do -- heavy lids in the body colour
			add(m, "Lid", BLOCK, Vector3.new(0.8, 0.36, 0.5), CFrame.new(x, faceY + 0.2, -front - 0.12), col)
		end
	elseif look.Face == "ThreeEyes" then
		eye(-0.6, faceY - 0.1, 0.6)
		eye(0.6, faceY - 0.1, 0.6)
		eye(0, faceY + 0.55, 0.6)
	elseif look.Face == "Googly" then -- big, with the pupils rolled off in odd directions
		for _, e in { { -0.55, 0.3, -0.2 }, { 0.55, -0.25, 0.25 } } do
			local x = e[1]
			add(m, "Eye", BALL, Vector3.one * 1.1, CFrame.new(x, faceY, -front + 0.1), WHITE)
			add(m, "Pupil", BALL, Vector3.one * 0.4, CFrame.new(x + e[2], faceY + e[3], -front - 0.38), INK)
		end
	elseif look.Face == "Lips" then -- no eyes: just enormous lips
		add(m, "LipTop", BALL, Vector3.new(1.9, 0.6, 0.6), CFrame.new(0, faceY + 0.18, -front - 0.1), RED)
		add(m, "LipBottom", BALL, Vector3.new(1.7, 0.7, 0.6), CFrame.new(0, faceY - 0.3, -front - 0.1), RED)
	elseif look.Face then -- no face yet: none
		eye(-0.45, faceY, 0.65)
		eye(0.45, faceY, 0.65)
	end
	-- nose, under the eyes
	local noseAt = CFrame.new(0, faceY - 0.55, -front - 0.1)
	if look.Nose == "Button" then
		add(m, "Nose", BALL, Vector3.one * 0.32, noseAt * CFrame.new(0, 0, -0.05), INK)
	elseif look.Nose == "Beak" then
		add(m, "Nose", BLOCK, Vector3.new(0.6, 0.35, 0.7), noseAt * CFrame.new(0, 0, -0.3), BUTTER)
	elseif look.Nose == "Mustache" then
		add(m, "Nose", BALL, Vector3.one * 0.95, noseAt * CFrame.new(0, 0.1, -0.35), Color3.fromRGB(240, 176, 150))
		for _, sx in { -1, 1 } do
			add(
				m,
				"Mustache",
				BLOCK,
				Vector3.new(0.9, 0.25, 0.2),
				noseAt * CFrame.new(sx * 0.5, -0.45, -0.55) * CFrame.Angles(0, 0, sx * -0.3),
				WOOD
			)
		end
	elseif look.Nose == "Potato" then
		add(m, "Nose", BALL, Vector3.new(1.1, 0.8, 0.8), noseAt * CFrame.new(0, 0, -0.3), WOOD)
		add(m, "Lump", BALL, Vector3.one * 0.35, noseAt * CFrame.new(0.35, 0.25, -0.55), WOOD)
		add(m, "Lump", BALL, Vector3.one * 0.25, noseAt * CFrame.new(-0.4, -0.2, -0.55), WOOD)
	elseif look.Nose == "Clown" then
		add(m, "Nose", BALL, Vector3.one * 0.8, noseAt * CFrame.new(0, 0, -0.3), RED)
	elseif look.Nose == "Pickle" then
		add(
			m,
			"Nose",
			CYL,
			Vector3.new(1.3, 0.45, 0.45),
			noseAt * CFrame.new(0, -0.3, -0.35) * CFrame.Angles(0, 0, math.pi / 2),
			Color3.fromRGB(108, 203, 95)
		)
	end
	if look.Nose == "Snout" then
		add(m, "Snout", BLOCK, Vector3.new(0.9, 0.6, 0.6), CFrame.new(0, faceY - 0.6, -front - 0.1), WHITE)
		add(m, "Nostril", BALL, Vector3.one * 0.18, CFrame.new(-0.2, faceY - 0.55, -front - 0.42), INK)
		add(m, "Nostril", BALL, Vector3.one * 0.18, CFrame.new(0.2, faceY - 0.55, -front - 0.42), INK)
	end

	-- accessory
	if look.Extra == "Bow" then
		local at = CFrame.new(0.5, top - 0.05, 0)
		add(
			m,
			"BowL",
			BLOCK,
			Vector3.new(0.6, 0.45, 0.25),
			at * CFrame.new(-0.32, 0, 0) * CFrame.Angles(0, 0, 0.35),
			RED
		)
		add(
			m,
			"BowR",
			BLOCK,
			Vector3.new(0.6, 0.45, 0.25),
			at * CFrame.new(0.32, 0, 0) * CFrame.Angles(0, 0, -0.35),
			RED
		)
		add(m, "BowKnot", BALL, Vector3.one * 0.32, at, RED)
	elseif look.Extra == "Hat" then
		add(
			m,
			"HatBrim",
			CYL,
			Vector3.new(0.2, 2.2, 2.2),
			CFrame.new(0, top - 0.05, 0) * CFrame.Angles(0, 0, math.pi / 2),
			WOOD
		)
		add(
			m,
			"HatTop",
			CYL,
			Vector3.new(1.1, 1.4, 1.4),
			CFrame.new(0, top + 0.5, 0) * CFrame.Angles(0, 0, math.pi / 2),
			WOOD
		)
		add(
			m,
			"HatBand",
			CYL,
			Vector3.new(0.25, 1.45, 1.45),
			CFrame.new(0, top + 0.12, 0) * CFrame.Angles(0, 0, math.pi / 2),
			BUTTER
		)
	elseif look.Extra == "Bib" then
		add(
			m,
			"Bib",
			BLOCK,
			Vector3.new(1.4, 1.0, 0.12),
			CFrame.new(0, faceY - 1.2, -front + 0.3) * CFrame.Angles(-0.35, 0, 0),
			WHITE
		)
	elseif look.Extra == "Dummy" then
		add(
			m,
			"DummyGuard",
			CYL,
			Vector3.new(0.15, 0.9, 0.9),
			CFrame.new(0, faceY - 0.75, -front - 0.05) * CFrame.Angles(0, math.pi / 2, 0),
			TEAL
		)
		add(m, "DummyRing", BALL, Vector3.one * 0.35, CFrame.new(0, faceY - 0.75, -front - 0.3), BUTTER)
	end
	if look.Extra == "Crown" then
		add(
			m,
			"CrownBand",
			CYL,
			Vector3.new(0.5, 1.5, 1.5),
			CFrame.new(0, top + 0.15, 0) * CFrame.Angles(0, 0, math.pi / 2),
			BUTTER
		)
		for k = 0, 4 do
			local a = k / 5 * math.pi * 2
			add(
				m,
				"CrownTip",
				BALL,
				Vector3.one * 0.32,
				CFrame.new(math.cos(a) * 0.62, top + 0.5, math.sin(a) * 0.62),
				BUTTER
			)
		end
		add(m, "CrownGem", BALL, Vector3.one * 0.3, CFrame.new(0, top + 0.15, -0.72), RED)
	elseif look.Extra == "Horns" then
		for _, sx in { -1, 1 } do
			add(m, "Horn", BALL, Vector3.one * 0.55, CFrame.new(sx * 0.7, top - 0.05, 0), WHITE)
			add(m, "HornTip", BALL, Vector3.one * 0.34, CFrame.new(sx * 0.85, top + 0.3, 0), WHITE)
		end
	elseif look.Extra == "Antenna" then
		add(
			m,
			"AntennaStalk",
			CYL,
			Vector3.new(1.0, 0.15, 0.15),
			CFrame.new(0, top + 0.45, 0) * CFrame.Angles(0, 0, math.pi / 2),
			INK
		)
		add(m, "AntennaBall", BALL, Vector3.one * 0.45, CFrame.new(0, top + 1.0, 0), RED)
	elseif look.Extra == "Scarf" then
		add(
			m,
			"Scarf",
			CYL,
			Vector3.new(0.45, front * 2 + 0.2, front * 2 + 0.2),
			CFrame.new(0, faceY - 0.95, 0) * CFrame.Angles(0, 0, math.pi / 2),
			RED
		)
		add(m, "ScarfTail", BLOCK, Vector3.new(0.4, 0.9, 0.15), CFrame.new(0.5, faceY - 1.5, -front - 0.05), RED)
	elseif look.Extra == "Fish" then -- a whole fish, flopped across the head
		add(m, "Fish", BALL, Vector3.new(1.8, 0.7, 0.6), CFrame.new(0, top + 0.2, 0), Color3.fromRGB(90, 169, 255))
		add(
			m,
			"FishTail",
			BLOCK,
			Vector3.new(0.2, 0.7, 0.6),
			CFrame.new(1.0, top + 0.2, 0) * CFrame.Angles(0, 0, 0.5),
			Color3.fromRGB(90, 169, 255)
		)
		add(m, "FishEye", BALL, Vector3.one * 0.18, CFrame.new(-0.6, top + 0.3, -0.28), INK)
	elseif look.Extra == "Plunger" then -- stuck on top
		add(m, "PlungerCup", BALL, Vector3.new(1.2, 0.6, 1.2), CFrame.new(0, top + 0.05, 0), RED)
		add(
			m,
			"PlungerStick",
			CYL,
			Vector3.new(1.6, 0.22, 0.22),
			CFrame.new(0, top + 1.0, 0) * CFrame.Angles(0, 0, math.pi / 2),
			WOOD
		)
	end
	-- pattern and outfit sit on the body part's surface
	local c = body.Position
	local function surf(dir: Vector3): Vector3
		local d = dir.Unit
		if body.Shape == BALL then
			return c + d * body.Size.X / 2
		elseif body.Shape == BLOCK then
			local h = body.Size / 2
			local t = math.min(
				h.X / math.max(math.abs(d.X), 1e-3),
				h.Y / math.max(math.abs(d.Y), 1e-3),
				h.Z / math.max(math.abs(d.Z), 1e-3)
			)
			return c + d * t
		end
		-- Tall: a cylinder on its side (radius Size.Y/2, half height Size.X/2)
		local horiz = Vector2.new(d.X, d.Z).Magnitude
		local t = math.min(body.Size.Y / 2 / math.max(horiz, 1e-3), body.Size.X / 2 / math.max(math.abs(d.Y), 1e-3))
		return c + d * t
	end
	local function disc(name: string, dir: Vector3, d: number, colour: Color3)
		local at = surf(dir)
		add(
			m,
			name,
			CYL,
			Vector3.new(0.08, d, d),
			CFrame.lookAt(at, at + dir) * CFrame.Angles(0, math.pi / 2, 0),
			colour
		)
	end
	-- the body's half height and its half width at height y (from the centre)
	local hy = if body.Shape == CYL then body.Size.X / 2 else body.Size.Y / 2
	local function halfWidth(y: number): number
		if body.Shape == BALL then
			local r = body.Size.X / 2
			return math.sqrt(math.max(0, r * r - y * y))
		elseif body.Shape == BLOCK then
			return body.Size.X / 2
		end
		return body.Size.Y / 2
	end
	local dark, light = col:Lerp(INK, 0.3), col:Lerp(WHITE, 0.55)
	-- yaw 0 = the face (-Z)
	local function around(yaw: number, pitch: number): Vector3
		return Vector3.new(math.sin(yaw) * math.cos(pitch), math.sin(pitch), -math.cos(yaw) * math.cos(pitch))
	end
	if look.Pattern == "Spots" then
		for k, yaw in { 1.0, 1.9, 3.14, 4.4, 5.3 } do
			disc("Spot", around(yaw, if k % 2 == 0 then 0.45 else -0.25), 0.7, dark)
		end
	elseif look.Pattern == "Stripes" then
		for _, f in { -0.55, -0.1, 0.35 } do
			local y = f * hy
			local w = halfWidth(y) * 2 + 0.08
			if body.Shape == BLOCK then
				add(
					m,
					"Stripe",
					BLOCK,
					Vector3.new(w, 0.22, body.Size.Z + 0.08),
					CFrame.new(c + Vector3.new(0, y, 0)),
					dark
				)
			else
				add(
					m,
					"Stripe",
					CYL,
					Vector3.new(0.22, w, w),
					CFrame.new(c + Vector3.new(0, y, 0)) * CFrame.Angles(0, 0, math.pi / 2),
					dark
				)
			end
		end
	elseif look.Pattern == "Belly" then
		disc("Belly", Vector3.new(0, -0.45, -1), 1.6, light)
	elseif look.Pattern == "Sparkle" then
		for k = 0, 9 do
			local at = surf(around(0.7 + k * 0.52, math.sin(k * 2.1) * 0.6))
			add(m, "Sparkle", BALL, Vector3.one * 0.22, CFrame.new(at), WHITE)
		end
	end

	if look.Outfit == "Overalls" then
		local denim = Color3.fromRGB(70, 110, 170)
		local y = -0.4 * hy
		local w = halfWidth(y) * 2 + 0.1
		if body.Shape == BLOCK then
			add(
				m,
				"Overalls",
				BLOCK,
				Vector3.new(w, hy * 0.75, body.Size.Z + 0.1),
				CFrame.new(c + Vector3.new(0, y - hy * 0.25, 0)),
				denim
			)
		else
			add(
				m,
				"Overalls",
				CYL,
				Vector3.new(hy * 0.75, w, w),
				CFrame.new(c + Vector3.new(0, y - hy * 0.25, 0)) * CFrame.Angles(0, 0, math.pi / 2),
				denim
			)
		end
		local chest = surf(Vector3.new(0, -0.15, -1))
		add(m, "OverallsBib", BLOCK, Vector3.new(1.1, 0.8, 0.14), CFrame.new(chest), denim)
		for _, x in { -0.4, 0.4 } do
			local at = surf(Vector3.new(x, 0.35, -1))
			add(m, "Strap", BLOCK, Vector3.new(0.2, 0.9, 0.12), CFrame.new(at), denim)
		end
		add(m, "Button", BALL, Vector3.one * 0.2, CFrame.new(chest + Vector3.new(0, 0.2, -0.1)), BUTTER)
	elseif look.Outfit == "Tutu" then
		local y = -0.35 * hy
		local w = halfWidth(y) * 2 + 1.1
		local frill = Color3.fromRGB(255, 236, 246)
		add(
			m,
			"Tutu",
			CYL,
			Vector3.new(0.3, w, w),
			CFrame.new(c + Vector3.new(0, y, 0)) * CFrame.Angles(0, 0, math.pi / 2),
			frill
		)
		add(
			m,
			"Tutu",
			CYL,
			Vector3.new(0.22, w - 0.4, w - 0.4),
			CFrame.new(c + Vector3.new(0, y - 0.25, 0)) * CFrame.Angles(0, 0, math.pi / 2),
			WHITE
		)
	elseif look.Outfit == "Cape" then
		local at = surf(Vector3.new(0, 0, 1))
		add(
			m,
			"Cape",
			BLOCK,
			Vector3.new(2.2, hy * 2, 0.12),
			CFrame.new(at + Vector3.new(0, -0.15, 0.12)) * CFrame.Angles(-0.12, 0, 0),
			RED
		)
		add(m, "CapeClasp", BALL, Vector3.one * 0.35, CFrame.new(surf(Vector3.new(0, 0.35, -1))), BUTTER)
	elseif look.Outfit == "Wings" then
		for _, sx in { -1, 1 } do
			local at = surf(Vector3.new(sx * 0.6, 0.25, 1))
			add(
				m,
				"Wing",
				BLOCK,
				Vector3.new(1.5, 1.0, 0.12),
				CFrame.new(at + Vector3.new(sx * 0.55, 0.2, 0.15)) * CFrame.Angles(0, sx * -0.5, sx * 0.4),
				WHITE
			)
		end
	end
	if look.Sparkle then -- a sparkle baby (Workshop.SparkleChance) glitters
		local sp = Instance.new("Sparkles")
		sp.SparkleColor = BUTTER
		sp.Parent = body
	end
	-- pivot upright at the body's centre, whatever way the body part itself is turned (the
	-- Tall body is a cylinder on its side), so PivotTo never tips the baby over (D77)
	body.PivotOffset = body.CFrame:Inverse() * CFrame.new(body.Position)
	return m
end

-- Unanchors the model and welds every part to its Body, so it can be carried.
function BabyLook.weld(m: Model)
	local body = m.PrimaryPart :: BasePart
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") and p ~= body then
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1 = body, p
			w.Parent = p
		end
	end
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = false
		end
	end
end

return BabyLook
