--!strict
-- Lobby/outskirts  (server)  Skullduggery
--
-- THE WORLD OUTSIDE THE LOBBY'S WALLS (config/LobbyLayout.Outskirts says why): a dark grass field
-- to the horizon, a forest round the courtyard built from the lobby model's own tree meshes, and a
-- dirt path from the gate's lane off into the trees past dim lanterns. One Model, streamed whole
-- (ModelStreamingMode Persistent) so the treeline is always there, to the horizon. Nothing
-- collides or takes rays.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Layout = require(ReplicatedStorage.Shared.config.LobbyLayout)

local O = Layout.Outskirts
local C = Layout.Centre

local function at(x: number, y: number, z: number): Vector3
	return C + Vector3.new(x, z, -y)
end

local function part(props: { [string]: any }, parent: Instance): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end

-- a rectangle of field (Blender x0..x1, y0..y1), in tiles no bigger than Roblox's 2048
local function field(model: Model, x0: number, x1: number, y0: number, y1: number)
	local T = 2000
	local x = x0
	while x < x1 do
		local w = math.min(T, x1 - x)
		local y = y0
		while y < y1 do
			local d = math.min(T, y1 - y)
			part({
				Name = "Field",
				Size = Vector3.new(w, 1, d),
				Position = at(x + w / 2, y + d / 2, O.fieldTop - 0.5),
				Material = Enum.Material.Grass,
				Color = Color3.fromHex(O.fieldColour),
				CastShadow = false,
			}, model)
			y += d
		end
		x += w
	end
end

local function onPath(x: number, y: number, pad: number): boolean
	local pts = O.path.points
	for i = 1, #pts - 1 do
		local a, b = Vector2.new(pts[i][1], pts[i][2]), Vector2.new(pts[i + 1][1], pts[i + 1][2])
		local p = Vector2.new(x, y)
		local ab = b - a
		local t = math.clamp((p - a):Dot(ab) / ab:Dot(ab), 0, 1)
		if (a + ab * t - p).Magnitude < O.path.width / 2 + pad then
			return true
		end
	end
	return false
end

local function blocked(x: number, y: number): boolean
	if math.abs(x) < 34 and y < -40 and y > -114 then
		return true -- the gate's lane
	end
	return onPath(x, y, 7)
end

return function(lobbyModel: Instance?, parent: Instance)
	local model = Instance.new("Model")
	model.Name = "Outskirts"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	-- THE FIELD, all the way out (the museum is far below it)
	local R = O.reach
	field(model, -R, R, -R, R)
	-- THE PATH: a dirt strip per leg, a round joint at each bend
	local P = O.path
	local top = O.fieldTop + 0.35
	for i = 1, #P.points - 1 do
		local a, b = P.points[i], P.points[i + 1]
		local pa, pb = at(a[1], a[2], top - 0.25), at(b[1], b[2], top - 0.25)
		local len = (pb - pa).Magnitude
		part({
			Name = "Path",
			Size = Vector3.new(P.width, 0.5, len),
			CFrame = CFrame.lookAt((pa + pb) / 2, pb),
			Material = Enum.Material.Ground,
			Color = Color3.fromHex(P.colour),
			CastShadow = false,
		}, model)
		if i > 1 then
			-- (a bend's joint, its top a hair under the strips' so the two never share a face)
			part({
				Name = "PathBend",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.49, P.width, P.width),
				CFrame = CFrame.new(at(a[1], a[2], top - 0.255)) * CFrame.Angles(0, 0, math.pi / 2),
				Material = Enum.Material.Ground,
				Color = Color3.fromHex(P.colour),
				CastShadow = false,
			}, model)
		end
	end
	-- THE LANTERNS, by the path
	for _, k in P.lanterns do
		local pt = P.points[k]
		local side = if k % 2 == 0 then 1 else -1
		local base = at(pt[1] + side * (P.width / 2 + 2), pt[2], O.fieldTop)
		part({
			Name = "LanternPost",
			Size = Vector3.new(0.5, 9, 0.5),
			Position = base + Vector3.new(0, 4.5, 0),
			Material = Enum.Material.Metal,
			Color = Color3.fromHex("#1C1713"),
		}, model)
		part({
			Name = "Lantern",
			Size = Vector3.new(1.1, 1.4, 1.1),
			Position = base + Vector3.new(0, 9.6, 0),
			Material = Enum.Material.Neon,
			Color = Color3.fromHex("#FFB35C"),
			CastShadow = false,
		}, model)
	end
	-- THE FOREST: the lobby's own tree meshes
	local kinds: { MeshPart } = {}
	if lobbyModel then
		for _, d in lobbyModel:GetDescendants() do
			if d:IsA("MeshPart") and d.Name:match("^Lobby_OutsideTree%d+$") then
				table.insert(kinds, d)
			end
		end
	end
	if #kinds > 0 then
		local T = O.trees
		local rng = Random.new(T.seed)
		local function plant(x: number, y: number, scale: { number })
			if blocked(x, y) then
				return
			end
			local src = kinds[rng:NextInteger(1, #kinds)]
			local t = src:Clone()
			local k = rng:NextNumber(scale[1], scale[2])
			t.Name = "Tree"
			t.Size = src.Size * k
			t.CanCollide, t.CanQuery, t.CanTouch = false, false, false
			t.CastShadow = false
			t.Anchored = true
			-- standing on the field: the source's foot is (its middle's height - half its height)
			local foot = (src.Position.Y - C.Y) - src.Size.Y / 2
			t.CFrame = CFrame.new(at(x, y, O.fieldTop + (foot - 0.1) * k + t.Size.Y / 2))
				* CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
			for _, c in t:GetChildren() do
				c:Destroy()
			end
			t.Parent = model
		end
		-- ring by ring, evenly over each ring's area
		local from = T.inner
		for _, ring in T.rings do
			for _ = 1, ring.count do
				local a = rng:NextNumber(0, math.pi * 2)
				local r = math.sqrt(rng:NextNumber(from ^ 2, ring.to ^ 2))
				plant(math.cos(a) * r, math.sin(a) * r, ring.scale)
			end
			from = ring.to
		end
	end
	model.Parent = parent
end
