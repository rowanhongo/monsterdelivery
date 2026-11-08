--!strict
-- util/Greybox
--
-- Tiny part builders for greybox systems (D28). Greybox keeps the FINAL colours (the bible,
-- config/Palette) and SmoothPlastic, so it already reads like the game. Everything anchored,
-- no shadows (rooms read as bright as outside, D27 lighting rule).

local Greybox = {}

export type Props = { [string]: any }

function Greybox.part(
	parent: Instance,
	name: string,
	cf: CFrame,
	size: Vector3,
	color: Color3,
	props: Props?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Size = size
	p.CFrame = cf
	p.Color = color
	if props then
		for k, v in props do
			(p :: any)[k] = v
		end
	end
	p.Parent = parent
	return p
end

function Greybox.ball(
	parent: Instance,
	name: string,
	pos: Vector3,
	d: number,
	color: Color3,
	props: Props?
): Part
	local p = Greybox.part(parent, name, CFrame.new(pos), Vector3.new(d, d, d), color, props)
	p.Shape = Enum.PartType.Ball
	return p
end

-- A cylinder standing upright (Roblox cylinders lie along X).
function Greybox.disc(
	parent: Instance,
	name: string,
	pos: Vector3,
	d: number,
	h: number,
	color: Color3,
	props: Props?
): Part
	local p = Greybox.part(
		parent,
		name,
		CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)),
		Vector3.new(h, d, d),
		color,
		props
	)
	p.Shape = Enum.PartType.Cylinder
	return p
end

function Greybox.folder(parent: Instance, name: string): Folder
	local f = parent:FindFirstChild(name)
	if f then
		f:Destroy()
	end
	local nf = Instance.new("Folder")
	nf.Name = name
	nf.Parent = parent
	return nf
end

-- A floating sign: a board with a SurfaceGui label on the -Z face (turn the CFrame to aim it).
function Greybox.sign(
	parent: Instance,
	name: string,
	cf: CFrame,
	size: Vector2,
	text: string,
	bg: Color3,
	fg: Color3
): Part
	local p = Greybox.part(parent, name, cf, Vector3.new(size.X, size.Y, 0.6), bg)
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.CanvasSize = Vector2.new(size.X * 40, size.Y * 40)
	g.LightInfluence = 0
	local t = Instance.new("TextLabel")
	t.Name = "Label"
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = fg
	t.Text = text
	t.Parent = g
	g.Parent = p
	return p
end

function Greybox.prompt(
	parent: Instance,
	action: string,
	object: string,
	key: Enum.KeyCode?
): ProximityPrompt
	local pr = Instance.new("ProximityPrompt")
	pr.ActionText = action
	pr.ObjectText = object
	pr.HoldDuration = 0
	pr.MaxActivationDistance = 12
	pr.RequiresLineOfSight = false
	if key then
		pr.KeyboardKeyCode = key
	end
	pr.Parent = parent
	return pr
end

return Greybox
