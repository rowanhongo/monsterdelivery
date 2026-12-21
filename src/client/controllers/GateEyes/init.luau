--!strict
-- GateEyes  (client controller)  Skullduggery
--
-- OWNS: the yellow eyes in the dark past the lobby's gate (config/LobbyLayout.GateEyes says the
--   rules and why). Drawn on this screen only: two small neon almonds a pair, each with a black
--   slit, turned to your camera. Come up to the gate and, one visit in two, something is out there:
--   stand looking out and a pair opens beside a tree trunk, then another, and one out on the path;
--   at `snap` they all shut at once. Walk away and they close slowly.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Layout = require(ReplicatedStorage.Shared.config.LobbyLayout)

local G = Layout.GateEyes

local GateEyes = {}

type Eye = { white: Part, slit: Part, offset: number }
type Pair = {
	at: Vector3,
	due: number, -- seconds of staring before it opens
	eyes: { Eye },
	open: number,
	blinkAt: number,
	blinkUntil: number,
	hidden: boolean, -- the wall or a gate pillar between it and the camera just now
}

-- Blender (x, y, z) from the courtyard's centre -> the world
local function world(x: number, y: number, z: number): Vector3
	return Layout.Centre + Vector3.new(x, z, -y)
end

local function part(name: string, colour: Color3, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = colour
	p.Size = Vector3.one
	p.Transparency = 1
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	p.Parent = parent
	return p
end

function GateEyes.init() end

function GateEyes.start()
	local player = Players.LocalPlayer
	local folder = Instance.new("Folder")
	folder.Name = "GateEyes"
	folder.Parent = workspace
	local rng = Random.new()
	local yellow = Color3.fromHex(G.colour)
	local black = Color3.fromHex("#0B0806")

	local gateMid = world(0, -41, 0)
	local outward = (world(0, -42, 0) - gateMid).Unit -- straight out through the gate
	local list: { Pair } = {}

	-- CAN THE CAMERA SEE IT? (2026-12-16, the user: "the eyes outside the gate, I'm also not seeing
	-- them": every pair had been put behind the courtyard wall or a gate pillar, 40 degrees either
	-- side being far wider than the gap seen through the gate). The forest and the bodies don't
	-- count: half behind a trunk is how eyes should look.
	local sight = RaycastParams.new()
	sight.FilterType = Enum.RaycastFilterType.Exclude
	local function seen(at: Vector3): boolean
		local lobby = workspace:FindFirstChild("Lobby")
		local skip: { Instance } = { folder }
		for _, x in
			{
				player.Character,
				workspace:FindFirstChild("LobbyBots"),
				lobby and lobby:FindFirstChild("Outskirts"),
			} :: { Instance? }
		do
			if x then
				table.insert(skip, x)
			end
		end
		local from = workspace.CurrentCamera.CFrame.Position
		-- (through what can't be seen: the gate's invisible keep-in wall, Lobby's Box14)
		for _ = 1, 6 do
			sight.FilterDescendantsInstances = skip
			local hit = workspace:Raycast(from, at - from, sight)
			if hit == nil then
				return true
			elseif hit.Instance.Transparency < 0.95 then
				return false
			end
			table.insert(skip, hit.Instance)
		end
		return false
	end

	local function clear()
		folder:ClearAllChildren()
		table.clear(list)
	end

	-- is `p` out past the gate, inside the cone and the reach?
	local function inView(p: Vector3): (boolean, number)
		local d = p - gateMid
		local flat = Vector3.new(d.X, 0, d.Z)
		local dist = flat.Magnitude
		if dist < G.reach[1] or dist > G.reach[2] then
			return false, dist
		end
		local cos = flat.Unit:Dot(outward)
		return cos >= math.cos(math.rad(G.cone)), dist
	end

	local function addPair(at: Vector3, due: number)
		local eyes = {}
		for _, side in { -1, 1 } do
			table.insert(eyes, {
				white = part("Eye", yellow, folder),
				slit = part("Slit", black, folder),
				offset = side * G.gap / 2,
			})
		end
		table.insert(list, {
			at = at,
			due = due,
			eyes = eyes,
			open = 0,
			blinkAt = rng:NextNumber(2, 5),
			blinkUntil = 0,
			hidden = false,
		})
	end

	-- THIS VISIT'S EYES: round the trunks of trees beside the lane, and one out on the path
	local function plan()
		clear()
		local outskirts = workspace:FindFirstChild("Lobby")
		outskirts = outskirts and outskirts:FindFirstChild("Outskirts")
		if outskirts == nil then
			return
		end
		local trees: { BasePart } = {}
		local paths: { BasePart } = {}
		for _, c in outskirts:GetChildren() do
			if c:IsA("BasePart") and (c.Name == "Tree" or c.Name == "Path") then
				local ok = inView(c.Position)
				if ok then
					table.insert(if c.Name == "Tree" then trees else paths, c)
				end
			end
		end
		local cam = workspace.CurrentCamera.CFrame.Position
		local spots: { Vector3 } = {}
		-- (a pair each side first, so they're not all on one side)
		local left, right = {}, {}
		for _, t in trees do
			local side = (t.Position - gateMid):Dot(outward:Cross(Vector3.yAxis))
			table.insert(if side < 0 then left else right, t)
		end
		local order: { BasePart } = {}
		while #left + #right > 0 and #order < G.sides * 4 do
			local from = if (#order % 2 == 0 and #left > 0) or #right == 0 then left else right
			table.insert(order, table.remove(from, rng:NextInteger(1, #from)) :: BasePart)
		end
		for _, t in order do
			if #spots >= G.sides then
				break
			end
			-- peering round the trunk's edge, the side toward the lane
			local toCam = Vector3.new(cam.X - t.Position.X, 0, cam.Z - t.Position.Z).Unit
			local across = toCam:Cross(Vector3.yAxis)
			local towardLane = if across:Dot(gateMid - t.Position) > 0 then 1 else -1
			local ground = t.Position.Y - t.Size.Y / 2
			local at = Vector3.new(t.Position.X, ground, t.Position.Z)
				+ across * towardLane * 2.4
				+ toCam * 0.6
				+ Vector3.new(0, rng:NextNumber(G.height[1], G.height[2]), 0)
			if seen(at) then
				table.insert(spots, at)
			end
		end
		-- (too few trees in sight through the gate: crouched in the field, straight through it)
		local field = RaycastParams.new()
		field.FilterType = Enum.RaycastFilterType.Include
		field.FilterDescendantsInstances = { outskirts }
		local tries = 0
		while #spots < 2 and tries < 24 do
			tries += 1
			local side = outward:Cross(Vector3.yAxis)
			local through = gateMid + side * rng:NextNumber(-5, 5)
			local way = Vector3.new(through.X - cam.X, 0, through.Z - cam.Z).Unit
			local guess = through + way * rng:NextNumber(G.reach[1], G.reach[2] * 0.8)
			local ground =
				workspace:Raycast(guess + Vector3.new(0, 60, 0), Vector3.new(0, -120, 0), field)
			local at = (if ground then ground.Position else guess)
				+ Vector3.new(0, rng:NextNumber(G.height[1], G.height[2]), 0)
			if inView(at) and seen(at) then
				table.insert(spots, at)
			end
		end
		-- one standing out on the path, last of all
		if #paths > 0 then
			local p = paths[rng:NextInteger(1, #paths)]
			local along = p.CFrame.LookVector * rng:NextNumber(-0.4, 0.4) * p.Size.Z
			local at = p.Position + along
			local up = at + Vector3.new(0, rng:NextNumber(3.5, 5), 0)
			if inView(at) and seen(up) then
				table.insert(spots, up)
			end
		end
		local due = G.first
		for _, at in spots do
			addPair(at, due)
			due += rng:NextNumber(G.every[1], G.every[2])
		end
	end

	local stare = 0
	local shutUntil = 0
	local clock = 0
	local here = false -- by the gate this visit
	local leftAt = -math.huge -- when you last walked away from it
	local lucky = false -- this visit shows them
	local recheckAt = 0 -- (when each pair's sight is next checked)

	local function place(p: Pair, cam: CFrame)
		local look = CFrame.lookAt(p.at, cam.Position)
		local open = p.open
		if clock < p.blinkUntil then
			open = 0
		end
		local w = G.size
		local h = w * 0.7 * open
		for _, e in p.eyes do
			local c = look * CFrame.new(e.offset, 0, 0)
			if h < 0.02 then
				e.white.Transparency, e.slit.Transparency = 1, 1
			else
				e.white.Transparency, e.slit.Transparency = 0, 0
				e.white.Size = Vector3.new(w, h, 0.06)
				e.white.CFrame = c
				e.slit.Size = Vector3.new(w * 0.22, h * 0.9, 0.03)
				e.slit.CFrame = c * CFrame.new(0, 0, -0.05)
			end
		end
	end

	RunService.RenderStepped:Connect(function(dt: number)
		clock += dt
		local cam = workspace.CurrentCamera
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		-- by the gate?
		local near = false
		local watched = false
		if root and player:GetAttribute("InRound") ~= true then
			local off = root.Position - Layout.Centre
			local bx, by = off.X, -off.Z
			local Z = G.zone
			near = bx >= Z.x[1]
				and bx <= Z.x[2]
				and by >= Z.y[1]
				and by <= Z.y[2]
				and math.abs(off.Y) < 20
		end
		-- A NEW VISIT: after a while away, half the time something is out there
		if near and not here then
			here = true
			if clock - leftAt >= G.away then
				lucky = rng:NextNumber() < G.chance
				stare = 0
				if lucky then
					plan()
				else
					clear()
				end
			end
		elseif not near and here then
			here = false
			leftAt = clock
		end
		if near and lucky and root then
			-- looking out, and standing about (not walking off backwards still looking)
			local v = root.AssemblyLinearVelocity
			local slow = Vector3.new(v.X, 0, v.Z).Magnitude < G.still
			local out = (gateMid - cam.CFrame.Position)
			local flat = Vector3.new(out.X, 0, out.Z)
			local look = cam.CFrame.LookVector
			local lookFlat = Vector3.new(look.X, 0, look.Z)
			if slow and flat.Magnitude > 0.1 and lookFlat.Magnitude > 0.1 then
				watched = flat.Unit:Dot(lookFlat.Unit) > G.lookOut
			end
		end
		if clock < shutUntil then
			stare = 0
		elseif watched then
			stare += dt
			if stare >= G.snap then
				-- THEY ALL SHUT AT ONCE, and that's it for this visit
				shutUntil = clock + 1
				stare = 0
				lucky = false
				for _, p in list do
					p.open = 0
				end
			end
		elseif not near then
			stare = math.max(stare - dt * 2, 0)
		end
		local snapped = clock < shutUntil or not lucky
		if clock >= recheckAt and not snapped then
			recheckAt = clock + 0.3
			for _, p in list do
				p.hidden = not seen(p.at)
			end
		end
		for _, p in list do
			local want = 0
			if not snapped and not p.hidden and stare > p.due then
				-- opening slowly, a little wider still the longer the stare goes on
				want = math.clamp((stare - p.due) / G.opening, 0, 1)
					* (0.75 + 0.25 * stare / G.snap)
			end
			local rate = if want > p.open then 0.45 else 0.9
			if snapped then
				p.open = 0
			else
				p.open += (want - p.open) * math.min(dt * rate * 3, 1)
			end
			if p.open > 0.2 and clock > p.blinkAt then
				p.blinkUntil = clock + 0.13
				p.blinkAt = clock + rng:NextNumber(2.5, 6)
			end
			place(p, cam.CFrame)
		end
	end)
end

return GateEyes
