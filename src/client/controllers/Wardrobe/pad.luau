--!strict
-- Wardrobe/pad  (client)  Skullduggery
--
-- THE LOBBY'S PADS, the inventory's and the shop's, and THEIR SIGNS. Built on each screen; nothing
-- in them collides.
--   * A PAD: a HALF disc against the counter or the wall (the twelfth pass: Illegal Soccer's team
--     pads, but half): a dark bevelled base and a GLOWING top in the pad's colour, a ring of force
--     field round the arc glowing the same colour, low and fading upward (bands running round the
--     arc, so one unbroken wall), and a few motes of its colour drifting up off it. It pulses
--     slowly. (The user, 2026-12-07, thirteenth pass: "they're not glowing and they're not
--     attracting me... the rings around them... glow the same color... Remove the images in
--     them... And the like lines in the pads as well.") It glows by Neon and Beams only: no light
--     source, which switches on seconds late and floods the courtyard (services/Museum).
--     Every layer has its own height, never two faces at one height (the coplanar-flicker rule).
--   * A SIGN over a pad (Pad.sign): its name in big floating letters in the title font, on a velvet
--     signboard or none. Readable from across the courtyard: far off it is big and high, and as you
--     come in it eases down to the pad, smaller (the user: "the people who are away can't read the
--     sign... Then when I move in, it can be closer").

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Layout = require(ReplicatedStorage.Shared.config.LobbyLayout)
local UiFont = require(ReplicatedStorage.Shared.util.UiFont)

local Pad = {}

local FLOOR = 0.1 -- the courtyard floor's top over Layout.Centre (measured in Play)
local BASE_H = 0.2 -- the dark base
local TOP_H = 0.08 -- the glowing top, on the base
local INSET = 0.45 -- the base's bevel showing round the top
local FIELD_BANDS = { 0.25, 0.45, 0.65, 0.85 } -- the field's bands, bottom up: how see-through
local BAND_H = 0.7 -- each band's height (the field 2.8 tall)
local PULSE = 2.2 -- the glow's pulse, radians a second (about 3 s a beat)
local BASE = Color3.fromHex("#1C1713")
local INK = Color3.fromHex("#1C1713")
local VELVET = Color3.fromHex("#5A1820")
local GILT = Color3.fromHex("#B08A3E")
local CREAM = Color3.fromHex("#EFE4CB")

export type Look = {
	colour: Color3, -- its glowing top, its field and its motes
}

-- a pad's look from its LobbyLayout entry (`colour` a hex)
function Pad.look(spec: { colour: string }): Look
	return { colour = Color3.fromHex(spec.colour) }
end

-- Blender (x, y, z) round the courtyard's centre -> the world
function Pad.world(x: number, y: number, z: number): Vector3
	return Layout.Centre + Vector3.new(x, z, -y)
end

local function part(props: { [string]: any }, parent: Instance): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.CastShadow = false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end

local function ui(class: string, props: { [string]: any }, parent: Instance?): any
	local g = Instance.new(class)
	for k, v in props do
		(g :: any)[k] = v
	end
	g.Parent = parent
	return g
end

local function scaled(c: Color3, f: number): Color3
	return Color3.new(math.min(c.R * f, 1), math.min(c.G * f, 1), math.min(c.B * f, 1))
end

-- every pad's pulsing parts, and every sign's distance ease (one loop for all: Pad.build/sign)
type Glow = {
	colour: Color3,
	tops: { BasePart },
	beams: { { beam: Beam, see: number } },
	phase: number,
}
local glows: { Glow } = {}
type Sign = {
	model: Model,
	pad: Vector3,
	near: Vector3,
	far: Vector3,
	facing: Vector3,
	grow: number,
	at: number, -- how far toward `far` it was last put (0..1)
}
local signs: { Sign } = {}
local running = false

-- how far toward its far look a sign is with the camera `d` studs (flat) off its pad
local NEAR_IN, FAR_OUT = 16, 34
local function farness(d: number): number
	local a = math.clamp((d - NEAR_IN) / (FAR_OUT - NEAR_IN), 0, 1)
	return a * a * (3 - 2 * a) -- smoothstep: no kink as you cross either end
end

local function placeSign(s: Sign, a: number)
	s.at = a
	local pos = s.near:Lerp(s.far, a)
	s.model:ScaleTo(1 + (s.grow - 1) * a)
	s.model:PivotTo(CFrame.lookAt(pos, pos + s.facing))
end

local function run()
	if running then
		return
	end
	running = true
	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		for _, g in glows do
			-- the glow breathes: the top brightens and the field firms up together
			local k = 0.5 + 0.5 * math.sin(t * PULSE + g.phase)
			local c = scaled(g.colour, 0.8 + 0.35 * k)
			for _, top in g.tops do
				top.Color = c
			end
			for _, b in g.beams do
				b.beam.Transparency = NumberSequence.new(math.clamp(b.see + 0.12 - 0.2 * k, 0, 1))
			end
		end
		local cam = workspace.CurrentCamera
		if cam then
			local from = cam.CFrame.Position
			for _, s in signs do
				local d = Vector3.new(from.X - s.pad.X, 0, from.Z - s.pad.Z).Magnitude
				local a = farness(d)
				if math.abs(a - s.at) > 0.002 then
					placeSign(s, a)
				end
			end
		end
	end)
end

-- A HALF PAD, its straight edge at Blender (x, y) against the stall's counter or the mirror's
-- wall, opening toward `open` (Blender x, y) (the user, 2026-12-07: "make them semicircles, like
-- half of it is popping from the shop... Even the one for the inventory side"). Returns its folder
-- and the middle of its straight edge (on the floor).
function Pad.build(
	name: string,
	at: { number },
	radius: number,
	open: { number },
	look: Look,
	whole: boolean? -- a whole disc round `at` (the free gun's), not a half
): (Folder, Vector3)
	local arc = if whole then math.pi * 2 else math.pi
	local centre = Pad.world(at[1], at[2], FLOOR)
	local o = Vector3.new(open[1], 0, -open[2]).Unit
	local side = o:Cross(Vector3.yAxis) -- along the straight edge
	local folder = Instance.new("Folder")
	folder.Name = name
	local glow: Glow = { colour = look.colour, tops = {}, beams = {}, phase = #glows * 1.7 }
	-- the way at `a` radians round from `open` (-pi/2 .. pi/2 is the half)
	local function dir(a: number): Vector3
		return o * math.cos(a) + side * math.sin(a)
	end
	-- a half disc of pie slices, each two wedges (a whole disc's back half would show on the floor
	-- between the mirror and its wall), its straight edge's middle at `mid`, from `base` up `h`
	local function halfDisc(
		pname: string,
		mid: Vector3,
		r: number,
		base: number,
		h: number,
		colour: Color3,
		material: Enum.Material
	): { BasePart }
		local made = {}
		local SLICES = if whole then 48 else 24
		local step = arc / SLICES
		for k = 0, SLICES - 1 do
			local a = -arc / 2 + (k + 0.5) * step
			local u = dir(a) -- the slice's middle line
			local ch = r * math.cos(step / 2) -- centre to the chord's middle
			local c = r * math.sin(step / 2) -- half the chord
			local m = mid + u * ch
			for _, sgn in { 1, -1 } do
				local t = dir(a + sgn * math.pi / 2) -- along the chord
				-- (a wedge's right angle is at its local (-Y/2, +Z/2): -Z runs back to the centre,
				-- +Y along the chord to the arc)
				local pos = m + t * (c / 2) - u * (ch / 2) + Vector3.new(0, base + h / 2, 0)
				local w = Instance.new("WedgePart")
				w.Anchored, w.CanCollide, w.CanQuery, w.CanTouch = true, false, false, false
				w.CastShadow = false
				w.Name = pname
				w.Size = Vector3.new(h, c + 0.01, ch)
				w.CFrame = CFrame.fromMatrix(pos, t:Cross(u), t, u)
				w.Material = material
				w.Color = colour
				w.Parent = folder
				table.insert(made, w)
			end
		end
		return made
	end
	halfDisc("Base", centre, radius, 0, BASE_H, BASE, Enum.Material.SmoothPlastic)
	-- the glowing top, inset from the bevel round its arc and off the counter
	local topMid = if whole then centre else centre + o * INSET
	local topR = radius - INSET * (if whole then 1 else 1.6)
	glow.tops = halfDisc("Top", topMid, topR, BASE_H, TOP_H, look.colour, Enum.Material.Neon)

	-- THE FORCE FIELD round the arc, glowing the pad's colour, in bands running round it (each
	-- band a ribbon of beams, chord to chord, so the wall has no gaps), fading upward
	local anchor = part({
		Name = "Field",
		Size = Vector3.one * 0.2,
		Transparency = 1,
		CFrame = CFrame.new(centre),
	}, folder)
	local tint = look.colour:Lerp(Color3.new(1, 1, 1), 0.2)
	local fieldR = radius - 0.12
	local count = math.max(24, math.floor(fieldR * 6)) * (if whole then 2 else 1)
	for band, see in FIELD_BANDS do
		local y = BASE_H + (band - 0.5) * BAND_H
		local points: { [number]: Attachment } = {}
		for i = 0, count do
			local a = -arc / 2 + i * arc / count
			local out = dir(a)
			local along = dir(a + math.pi / 2) -- round the arc
			local at = Instance.new("Attachment")
			at.Parent = anchor -- parent FIRST: an unparented WorldCFrame is taken as local
			-- (a beam runs along X; with Y out of the pad, its width stands upright)
			at.WorldCFrame =
				CFrame.fromMatrix(centre + out * fieldR + Vector3.new(0, y, 0), along, out)
			points[i] = at
		end
		for i = 0, count - 1 do
			local beam = Instance.new("Beam")
			beam.Attachment0, beam.Attachment1 = points[i], points[i + 1]
			beam.Width0, beam.Width1 = BAND_H, BAND_H
			beam.FaceCamera = false
			beam.Segments = 1
			beam.LightEmission = 1
			beam.LightInfluence = 0
			beam.Color = ColorSequence.new(tint)
			beam.Transparency = NumberSequence.new(see)
			beam.Parent = anchor
			table.insert(glow.beams, { beam = beam, see = see })
		end
	end

	-- MOTES of its colour rising slowly off it (a ParticleEmitter: no light, so nothing floods in)
	local motes = part({
		Name = "Motes",
		Size = Vector3.new(radius * 1.4, 0.2, radius * 1.4),
		CFrame = CFrame.new(
			centre + o * (if whole then 0 else radius * 0.45) + Vector3.new(0, BASE_H + 0.3, 0)
		),
		Transparency = 1,
	}, folder)
	ui("ParticleEmitter", {
		Name = "Rise",
		Color = ColorSequence.new(tint),
		LightEmission = 1,
		LightInfluence = 0,
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.2, 0.16),
			NumberSequenceKeypoint.new(1, 0),
		}),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.2, 0.2),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Lifetime = NumberRange.new(1.8, 2.8),
		Rate = 7,
		Speed = NumberRange.new(0.9, 1.6),
		EmissionDirection = Enum.NormalId.Top,
		SpreadAngle = Vector2.new(8, 8),
		Shape = Enum.ParticleEmitterShape.Box,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
	}, motes)

	folder.Parent = workspace
	table.insert(glows, glow)
	run()
	return folder, centre
end

-- is `pos` (world) on the half pad whose straight edge's middle is `centre`?
function Pad.on(centre: Vector3, radius: number, open: { number }, pos: Vector3): boolean
	local d = pos - centre
	local flat = Vector3.new(d.X, 0, d.Z)
	local o = Vector3.new(open[1], 0, -open[2]).Unit
	return flat.Magnitude <= radius and flat:Dot(o) >= -0.5 and math.abs(d.Y) < 6
end

-- STILL ON IT: once you're on a pad, its glowing edge is where it ends (the user, 2026-12-08: "you
-- can kind of overshoot the blue pad", so it reached 3.5 studs past the pad; then 2026-12-09: "it's
-- a bit too big past the zone... It should end where the zone is"): the pad itself, give or take
-- half a stud so standing on its very rim doesn't flicker it shut and open
function Pad.still(centre: Vector3, radius: number, open: { number }, pos: Vector3): boolean
	local d = pos - centre
	local flat = Vector3.new(d.X, 0, d.Z)
	local o = Vector3.new(open[1], 0, -open[2]).Unit
	return flat.Magnitude <= radius + 0.5 and flat:Dot(o) >= -1 and math.abs(d.Y) < 6
end

-- where you stand on a half pad: its middle, a little in from the straight edge (services/Lobby
-- puts you here too)
function Pad.spot(centre: Vector3, radius: number, open: { number }): Vector3
	local o = Vector3.new(open[1], 0, -open[2]).Unit
	return centre + o * radius * 0.45
end

-- OFF THE PAD, out the open side (the user, 2026-12-19: "when I close shop, it should kick me off
-- the red circle... nothing is open. So even when I try click shop again to open, it doesn't
-- work"): the window's X puts your body just past the pad's rim, facing out, so the pad lets go of
-- you and the side menu's button can take you back on. Your own body is yours to move.
function Pad.stepOff(centre: Vector3, radius: number, open: { number }, character: Model?)
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if character == nil or root == nil then
		return
	end
	local o = Vector3.new(open[1], 0, -open[2]).Unit
	local flat = Vector3.new(root.Position.X - centre.X, 0, root.Position.Z - centre.Z)
	if flat.Magnitude > radius + 1 then
		return -- (not on it)
	end
	local at = Vector3.new(centre.X, root.Position.Y, centre.Z) + o * (radius + 2.5)
	root.AssemblyLinearVelocity = Vector3.zero
	character:PivotTo(CFrame.lookAt(at, at + o) * root.CFrame:ToObjectSpace(character:GetPivot()))
	local hum = character:FindFirstChildOfClass("Humanoid")
	if hum then
		hum:Move(Vector3.zero)
	end
end

export type SignSpec = {
	text: string,
	near: { number }, -- Blender (x, y, z): its middle up close
	far: { number }, -- and from across the courtyard
	facing: { number }, -- Blender (x, y): the way its words face
	size: { number }, -- its letters' width and height up close (studs)
	grow: number, -- how much bigger it is from afar
	board: boolean?, -- on a velvet signboard (else the letters alone)
}

-- A SIGN over the pad whose straight edge's middle is `pad` (world): big floating letters in the
-- title font, cream with an ink edge, on a velvet board with a gilt edge or alone. The letters
-- float in front of the board and stand over its top and bottom edges ("a signboard, but the text
-- on top of it floats", the user, 2026-12-07).
function Pad.sign(parent: Instance, pad: Vector3, spec: SignSpec): Model
	local model = Instance.new("Model")
	model.Name = "Sign"
	local w, h = spec.size[1], spec.size[2]
	local origin = CFrame.new()
	local letters = part({
		Name = "Letters",
		Size = Vector3.new(w, h, 0.05),
		CFrame = origin,
		Transparency = 1,
	}, model)
	local gui = ui("SurfaceGui", {
		Name = "Words",
		Face = Enum.NormalId.Front,
		SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
		PixelsPerStud = 60,
		LightInfluence = 0,
		Brightness = 1.2,
	}, letters)
	local t = ui("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		TextScaled = true,
		FontFace = UiFont.TITLE,
		TextColor3 = CREAM,
		Text = spec.text,
	}, gui)
	ui("UIStroke", { Color = INK, Thickness = 6 }, t)
	if spec.board then
		-- the board behind, narrower than the words are tall: the letters overhang it above and
		-- below, floating 0.5 in front of it
		local bw, bh = w * 1.08, h * 0.72
		part({
			Name = "Board",
			Size = Vector3.new(bw, bh, 0.25),
			CFrame = origin * CFrame.new(0, -h * 0.04, 0.5 + 0.125),
			Material = Enum.Material.Fabric,
			Color = VELVET,
		}, model)
		part({
			Name = "Edge",
			Size = Vector3.new(bw + 0.3, bh + 0.3, 0.2),
			CFrame = origin * CFrame.new(0, -h * 0.04, 0.5 + 0.25 + 0.1),
			Material = Enum.Material.SmoothPlastic,
			Color = GILT,
		}, model)
	end
	model.PrimaryPart = letters
	model.Parent = parent
	local facing = Vector3.new(spec.facing[1], 0, -spec.facing[2]).Unit
	local s: Sign = {
		model = model,
		pad = pad,
		near = Pad.world(spec.near[1], spec.near[2], spec.near[3]),
		far = Pad.world(spec.far[1], spec.far[2], spec.far[3]),
		facing = facing,
		grow = spec.grow,
		at = -1,
	}
	placeSign(s, 1)
	table.insert(signs, s)
	run()
	return model
end

return Pad
