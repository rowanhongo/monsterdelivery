--!strict
-- ui/SceneView  (client)  Skullduggery
--
-- A COPY OF THE MUSEUM IN FRONT OF A LENS, for a picture where no real one can be taken: the card
-- of a haunt someone else captured (controllers/Night/haunts; their real picture, ui/Shot, is only
-- on their screen). Photos and the camera's screen use real pictures (ui/Shot): copying the room
-- into a ViewportFrame live halved the frame rate (2026-11-29).
-- HOW: the museum's visible parts that a lens at `eye` can see (in front of it, inside a wide
-- cone, within `range`), nearest first, up to `most`, are cloned into a WorldModel for a
-- ViewportFrame; the people and bots in front of it too (as they stand now). Nothing moves in it
-- after. A ViewportFrame has no lamps: it's lit evenly, like a flash photo.

local SceneView = {}

-- what a clone keeps of a part's children: its look, nothing that runs, sounds or shines
local KEEP: { [string]: boolean } = {
	SpecialMesh = true,
	SurfaceAppearance = true,
	Decal = true,
	Texture = true,
}
local cache: { BasePart } = {}
local cachedFrom: Instance? = nil

local function sources(): { BasePart }
	local museum = workspace:FindFirstChild("Museum")
	if museum ~= cachedFrom then
		table.clear(cache)
		cachedFrom = museum
		if museum then
			for _, d in museum:GetDescendants() do
				if d:IsA("BasePart") and d.Transparency < 0.98 then
					table.insert(cache, d)
				end
			end
		end
	end
	return cache
end

-- can a lens at `eye` (seeing `spread` radians either side) see something at `at`, `radius` round?
local function seen(eye: CFrame, at: Vector3, radius: number, range: number, spread: number): boolean
	local p = eye:PointToObjectSpace(at)
	local ahead = -p.Z + radius
	if ahead <= 0 or p.Magnitude - radius > range then
		return false
	end
	local edge = ahead * math.tan(spread)
	return math.abs(p.X) - radius <= edge and math.abs(p.Y) - radius <= edge
end

local function strip(copy: Instance, keep: { [string]: boolean })
	for _, d in copy:GetDescendants() do
		if d.Parent and not keep[d.ClassName] and not d:IsA("BasePart") then
			d:Destroy()
		end
	end
end

-- the museum in front of `eye` into `into`; returns how many parts went in
function SceneView.fill(into: Instance, eye: CFrame, range: number, most: number, spread: number?): number
	local wide = spread or math.rad(50)
	local list: { { part: BasePart, d: number } } = {}
	for _, p in sources() do
		if p.Parent then
			local r = p.Size.Magnitude / 2
			if seen(eye, p.Position, r, range, wide) then
				table.insert(list, { part = p, d = (p.Position - eye.Position).Magnitude - r })
			end
		end
	end
	table.sort(list, function(a, b)
		return a.d < b.d
	end)
	local n = 0
	for i = 1, math.min(most, #list) do
		local copy = list[i].part:Clone()
		strip(copy, KEEP)
		copy.Anchored = true
		copy.CanCollide = false
		copy.Parent = into
		n += 1
	end
	return n
end

-- a ViewportFrame looking through `eye` at `world` (a WorldModel already filled)
function SceneView.view(parent: Instance, world: WorldModel, eye: CFrame, fov: number): ViewportFrame
	local v = Instance.new("ViewportFrame")
	v.Name = "Scene"
	v.Size = UDim2.fromScale(1, 1)
	v.BackgroundColor3 = Color3.fromRGB(12, 12, 16)
	v.BorderSizePixel = 0
	v.Ambient = Color3.fromRGB(150, 150, 150)
	v.LightColor = Color3.fromRGB(255, 248, 235)
	v.LightDirection = eye.LookVector + Vector3.new(0, -0.4, 0)
	local cam = Instance.new("Camera")
	cam.FieldOfView = fov
	cam.CFrame = eye
	cam.Parent = v
	v.CurrentCamera = cam
	world.Parent = v
	v.Parent = parent
	return v
end

return SceneView
