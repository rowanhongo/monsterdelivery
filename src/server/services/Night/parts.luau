--!strict
-- Night/parts  (server)  Skullduggery
--
-- The little kit the safes and the task stations are built from: plain parts
-- set in a place's own frame (config/TourPlaces: the wall behind at -Z, the front at +Z, the floor
-- at Y 0). Everything is decor (nothing collides, nothing is hit); each thing gets one solid box.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Maps = require(ReplicatedStorage.Shared.config.Maps)
local TourPlaces = require(ReplicatedStorage.Shared.config.TourPlaces)

local Parts = {}

-- the place's frame, set down on the floor that's really there
function Parts.ground(map: Maps.Map, at: { number }): CFrame
	local cf = TourPlaces.frame(map.layout, at)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace:FindFirstChild(map.model) :: Instance }
	params.RespectCanCollide = true
	local hit =
		workspace:Raycast(cf.Position + Vector3.new(0, 9, 0), Vector3.new(0, -14, 0), params)
	return if hit then cf + Vector3.new(0, hit.Position.Y - cf.Position.Y, 0) else cf
end

local function dress(p: BasePart, parent: Instance, colour: string, material: Enum.Material?)
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Color = Color3.fromHex(colour)
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
end

export type Kit = {
	base: CFrame,
	box: (
		parent: Instance,
		name: string,
		size: { number },
		at: CFrame | Vector3,
		colour: string,
		material: Enum.Material?
	) -> Part,
	rod: (
		parent: Instance,
		name: string,
		length: number,
		wide: number,
		at: CFrame | Vector3,
		colour: string,
		material: Enum.Material?
	) -> Part,
	ball: (
		parent: Instance,
		name: string,
		wide: number,
		at: CFrame | Vector3,
		colour: string,
		material: Enum.Material?
	) -> Part,
	tri: (
		parent: Instance,
		name: string,
		corner: Vector3,
		u: Vector3,
		v: Vector3,
		thick: number,
		colour: string,
		material: Enum.Material?
	) -> WedgePart,
	egg: (
		parent: Instance,
		name: string,
		size: { number },
		at: CFrame | Vector3,
		colour: string,
		material: Enum.Material?
	) -> Part,
	beam: (
		parent: Instance,
		name: string,
		a: Vector3,
		b: Vector3,
		wide: { number },
		colour: string,
		material: Enum.Material?
	) -> Part,
	tube: (
		parent: Instance,
		name: string,
		points: { Vector3 },
		wide: number,
		colour: string,
		material: Enum.Material?
	) -> (),
	ring: (
		parent: Instance,
		name: string,
		at: Vector3,
		radius: number,
		wide: number,
		n: number,
		colour: string,
		material: Enum.Material?
	) -> (),
	plaque: (
		parent: Instance,
		words: string,
		size: { number },
		at: Vector3,
		colour: string,
		ink: string
	) -> (),
	group: (parent: Instance, name: string, pivot: CFrame | Vector3) -> Model,
	solid: (parent: Instance, size: { number }, at: Vector3) -> Part,
}

function Parts.kit(base: CFrame): Kit
	local function world(at: CFrame | Vector3): CFrame
		return base * (if typeof(at) == "Vector3" then CFrame.new(at) else at :: CFrame)
	end
	local kit = { base = base } :: any
	function kit.box(parent, name, size, at, colour, material)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = Vector3.new(size[1], size[2], size[3])
		p.CFrame = world(at)
		dress(p, parent, colour, material)
		return p
	end
	-- a round bar, standing along its frame's Y
	function kit.rod(parent, name, length, wide, at, colour, material)
		local p = Instance.new("Part")
		p.Name = name
		p.Shape = Enum.PartType.Cylinder
		p.Size = Vector3.new(length, wide, wide)
		p.CFrame = world(at) * CFrame.Angles(0, 0, math.rad(90))
		dress(p, parent, colour, material)
		return p
	end
	function kit.ball(parent, name, wide, at, colour, material)
		local p = Instance.new("Part")
		p.Name = name
		p.Shape = Enum.PartType.Ball
		p.Size = Vector3.one * wide
		p.CFrame = world(at)
		dress(p, parent, colour, material)
		return p
	end
	-- a right-angled triangle: its square corner, and the two edges from it
	function kit.tri(parent, name, corner, u, v, thick, colour, material)
		local y, z = u.Unit, -v.Unit
		local p = Instance.new("WedgePart")
		p.Name = name
		p.Size = Vector3.new(thick, u.Magnitude, v.Magnitude)
		p.CFrame = base * CFrame.fromMatrix(corner + u / 2 + v / 2, y:Cross(z), y, z)
		dress(p, parent, colour, material)
		return p
	end
	-- a soft shape: a ball of any width, height and depth
	function kit.egg(parent, name, size, at, colour, material)
		local p = kit.box(parent, name, size, at, colour, material)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
		return p
	end
	-- a bar from `a` to `b`, `wide` = { width, depth }
	local function along(a: Vector3, b: Vector3): CFrame
		local up = (b - a).Unit
		local side = if math.abs(up.Z) < 0.95
			then up:Cross(Vector3.zAxis)
			else up:Cross(Vector3.xAxis)
		return CFrame.fromMatrix((a + b) / 2, side.Unit, up)
	end
	function kit.beam(parent, name, a, b, wide, colour, material)
		return kit.box(
			parent,
			name,
			{ wide[1], (b - a).Magnitude, wide[2] },
			along(a, b),
			colour,
			material
		)
	end
	-- a bent pipe through these points, its corners round
	function kit.tube(parent, name, points, wide, colour, material)
		for k, at in points do
			local next = points[k + 1]
			if next then
				kit.rod(
					parent,
					name,
					(next - at).Magnitude,
					wide,
					along(at, next),
					colour,
					material
				)
			end
			kit.ball(parent, name, wide, at, colour, material)
		end
	end
	-- a hoop facing the front, `n` pieces round
	function kit.ring(parent, name, at, radius, wide, n, colour, material)
		local long = 2 * radius * math.tan(math.pi / n) + wide * 0.12
		for k = 1, n do
			local a = 2 * math.pi * k / n
			kit.rod(
				parent,
				name,
				long,
				wide,
				CFrame.new(at) * CFrame.Angles(0, 0, a) * CFrame.new(radius, 0, 0),
				colour,
				material
			)
		end
	end
	-- a little sign with words on it
	function kit.plaque(parent, words, size, at, colour, ink)
		local p = kit.box(parent, "Plaque", { size[1], size[2], 0.1 }, at, colour)
		local g = Instance.new("SurfaceGui")
		g.Face = Enum.NormalId.Back
		g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		g.PixelsPerStud = 60
		g.LightInfluence = 1
		g.MaxDistance = 60
		local l = Instance.new("TextLabel")
		l.AnchorPoint = Vector2.new(0.5, 0.5)
		l.Position = UDim2.fromScale(0.5, 0.5)
		l.Size = UDim2.fromScale(0.9, 0.86)
		l.BackgroundTransparency = 1
		l.FontFace = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold)
		l.TextScaled = true
		l.TextColor3 = Color3.fromHex(ink)
		l.Text = words
		l.Parent = g
		g.Parent = p
	end
	-- a piece that moves as one, about `pivot`
	function kit.group(parent, name, pivot)
		local m = Instance.new("Model")
		m.Name = name
		m.WorldPivot = world(pivot)
		m.Parent = parent
		return m
	end
	-- the thing's one solid box, unseen
	function kit.solid(parent, size, at)
		local p = kit.box(parent, "Solid", size, at, "#000000")
		p.Transparency = 1
		p.CanCollide = true
		p.CastShadow = false
		return p
	end
	return kit :: Kit
end

-- an E on `part`, drawn by controllers/Night/prompts
function Parts.prompt(part: BasePart, name: string, words: string, reach: number): ProximityPrompt
	local q = Instance.new("ProximityPrompt")
	q.Name = name
	q.ActionText = words
	q.Style = Enum.ProximityPromptStyle.Custom
	q.RequiresLineOfSight = false
	q.MaxActivationDistance = reach
	q.HoldDuration = 0
	q.Enabled = false
	q.Parent = part
	return q
end

return Parts
