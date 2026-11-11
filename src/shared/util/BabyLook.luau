--!strict
-- util/BabyLook  GREYBOX (D74)
--
-- Builds a baby from a Workshop look (body, face, colour, accessory) out of plain parts.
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

local function add(
	m: Model,
	name: string,
	shape: Enum.PartType,
	size: Vector3,
	cf: CFrame,
	col: Color3
): Part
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
	local col = (Workshop.Colours :: any)[look.Colour] or Workshop.Colours.Teal
	-- body; `top` is the head height, `front` how far forward the face sits
	local body: Part
	local top, front, faceY = 1.5, 1.5, 0.3
	if look.Body == "Tall" then
		body =
			add(m, "Body", CYL, Vector3.new(3.6, 2.4, 2.4), CFrame.Angles(0, 0, math.pi / 2), col)
		top, front, faceY = 1.8, 1.2, 0.7
	elseif look.Body == "Boxy" then
		body = add(m, "Body", BLOCK, Vector3.new(2.8, 2.8, 2.8), CFrame.new(), col)
		top, front, faceY = 1.4, 1.4, 0.3
	elseif look.Body == "Bean" then
		body = add(m, "Body", BALL, Vector3.one * 2.8, CFrame.new(0, -0.5, 0), col)
		add(m, "Head", BALL, Vector3.one * 2.1, CFrame.new(0, 1.0, 0), col)
		top, front, faceY = 2.05, 1.0, 1.0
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
	elseif look.Face == "ThreeEyes" then
		eye(-0.6, faceY - 0.1, 0.6)
		eye(0.6, faceY - 0.1, 0.6)
		eye(0, faceY + 0.55, 0.6)
	else
		eye(-0.45, faceY, 0.65)
		eye(0.45, faceY, 0.65)
	end
	if look.Face == "Snout" then
		add(
			m,
			"Snout",
			BLOCK,
			Vector3.new(0.9, 0.6, 0.6),
			CFrame.new(0, faceY - 0.6, -front - 0.1),
			WHITE
		)
		add(
			m,
			"Nostril",
			BALL,
			Vector3.one * 0.18,
			CFrame.new(-0.2, faceY - 0.55, -front - 0.42),
			INK
		)
		add(
			m,
			"Nostril",
			BALL,
			Vector3.one * 0.18,
			CFrame.new(0.2, faceY - 0.55, -front - 0.42),
			INK
		)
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
		add(
			m,
			"DummyRing",
			BALL,
			Vector3.one * 0.35,
			CFrame.new(0, faceY - 0.75, -front - 0.3),
			BUTTER
		)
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
