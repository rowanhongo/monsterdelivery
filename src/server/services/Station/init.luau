--!strict
-- Station  (server service)  GREYBOX (D28)
--
-- OWNS: The 12 Cloud Pods docked around Floor 2 and who owns which. A pod is a cloud deck
--   with a bridge to the HQ shelf, the Baby Workshop bench on the left (D74), a spawn pad
--   by the entrance and a Station Board with the owner's name. Players spawn in their pod and
--   the stork brings them home to it (Station.sendHome). A free pod is boarded up with a
--   padlock until a player claims it.
--   Built from parts in the final colours; the real pods replace the builder, not the API.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Greybox = require(ReplicatedStorage.Shared.util.Greybox)
local HqLayout = require(ReplicatedStorage.Shared.config.HqLayout)
local MuseumLayout = require(ReplicatedStorage.Shared.config.MuseumLayout)
local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Palette = require(ReplicatedStorage.Shared.config.Palette)
local WorldLayout = require(ReplicatedStorage.Shared.config.WorldLayout)

local log = Logger.new("Station")

local C = Palette.Core
local DECK_Z = 227 -- Blender height of Floor 2's deck surface

export type Pod = {
	Index: number,
	Folder: Folder,
	Frame: CFrame, -- pod centre on the deck surface, -Z looking at the HQ
	Spawn: CFrame,
	Bench: BasePart, -- the Baby Workshop counter (D74)
	Board: BasePart,
	Bridge: Model, -- in the world only while someone owns the pod
	Plug: BasePart, -- the invisible wall across the bridge gap while it's free
	Pad: BasePart?, -- the delivery nest's blanket: babies are set down on it
}

local Station = {}

local pods: { Pod } = {}
local owners: { [Player]: Pod } = {}

local function boardLabel(pod: Pod): TextLabel
	return (pod.Board:FindFirstChildOfClass("SurfaceGui") :: SurfaceGui):FindFirstChild(
			"Label"
		) :: TextLabel
end

local ENTRY = 7 -- half-width of the pod's front opening
-- every pod's accent: all pods look the same until rebirth changes yours (D46, D48)
local ACCENT = C.Butter

-- A balustrade from a to b (both on the walking surface): kickboard, posts with ball
-- finials every ~4 studs, walnut handrail. Posts are wider than rail and board, so no two
-- faces share a plane. `inside` is a point on the walking side: an invisible guard stands
-- just past the rail's outer face, from the rail top up, so you can stand on the rail but
-- never fall past it. Fully transparent, so the camera passes through it (Popper skips
-- see-through parts) and it never hides the view.
local function fence(parent: Instance, a: CFrame, b: CFrame, inside: Vector3)
	local pa, pb = a.Position, b.Position
	local len = (pb - pa).Magnitude
	if len < 0.5 then
		return
	end
	local cf = CFrame.lookAt((pa + pb) / 2, pb, a.UpVector)
	local out = if cf.RightVector:Dot(cf.Position - inside) >= 0 then 1 else -1
	Greybox.part(
		parent,
		"RailGuard",
		cf * CFrame.new(out * 1.4, 3.6 + 15, 0),
		Vector3.new(0.6, 30, len + 1.5),
		C.CreamPaper,
		{ Transparency = 1, CanTouch = false }
	)
	Greybox.part(
		parent,
		"Kick",
		cf * CFrame.new(0, 0.5, 0),
		Vector3.new(0.7, 1, len),
		C.ParcelKraft
	)
	Greybox.part(
		parent,
		"Handrail",
		cf * CFrame.new(0, 3.3, 0),
		Vector3.new(0.8, 0.5, len),
		C.Walnut
	)
	local n = math.max(1, math.floor(len / 4))
	for i = 0, n do
		local z = -len / 2 + i * len / n
		Greybox.part(
			parent,
			"Post",
			cf * CFrame.new(0, 1.8, z),
			Vector3.new(1.2, 3.6, 1.2),
			C.CreamPaper
		)
		Greybox.part(
			parent,
			"PostCap",
			cf * CFrame.new(0, 3.85, z),
			Vector3.new(1.5, 0.5, 1.5),
			C.Walnut
		)
	end
	-- spindles between posts
	for i = 0, n - 1 do
		local z = -len / 2 + (i + 0.5) * len / n
		Greybox.part(
			parent,
			"Spindle",
			cf * CFrame.new(0, 2.05, z),
			Vector3.new(0.4, 2.1, 0.4),
			C.CreamPaper
		)
	end
end

-- The delivery nest in the middle of the rug, where the storks set the baby down. A Blender
-- model (Roblox Assets\monster-delivery\DeliveryPad.fbx) in ServerStorage.PodProps; the FBX
-- import drops materials, so it is coloured here by part name.
local PAD_SIZE = 16 -- studs across
local PAD_COLOUR: { [string]: Color3 } = {
	Plinth = C.InkPlum,
	Top = C.CreamPaper,
	Band = C.Butter,
	Nest = C.Walnut,
	Cushion = Palette.Workshop.Blanket,
	Tuft = C.CreamPaper,
	Pillow = C.CreamPaper,
	Heart = C.StampRed,
	Feather = Palette.Stork.Feather,
	Quill = C.CreamPaper,
}
local function deliveryPad(f: Instance, at: CFrame): BasePart?
	local props = ServerStorage:FindFirstChild("PodProps")
	local template = props and props:FindFirstChild("DeliveryPad")
	if template == nil then
		log:warn("no ServerStorage.PodProps.DeliveryPad: babies land on the rug")
		return nil
	end
	local m = (template :: Model):Clone()
	for _, q in m:GetDescendants() do -- the heart came off: the blanket reads better plain
		if string.match(q.Name, "^Heart") then
			q:Destroy()
		end
	end
	local strand = 0
	for _, q in m:GetDescendants() do
		if q:IsA("BasePart") then
			local name = string.gsub(q.Name, "%.%d+$", "")
			q.Anchored, q.CanTouch = true, false
			q.CanCollide = name == "Plinth" or name == "Top" or name == "Cushion"
			q.Material = Enum.Material.SmoothPlastic
			if name == "Strand" then
				strand += 1
				q.Color = if strand % 2 == 0 then C.ParcelKraft else C.Walnut
			else
				q.Color = PAD_COLOUR[name] or q.Color
			end
		end
	end
	local _, size = m:GetBoundingBox()
	m:ScaleTo(m:GetScale() * PAD_SIZE / math.max(size.X, size.Z))
	local cf, s = m:GetBoundingBox()
	m:PivotTo(m:GetPivot() + (at.Position + Vector3.new(0, s.Y / 2, 0) - cf.Position))
	m.Name = "DeliveryPad"
	m.Parent = f
	for _, q in m:GetDescendants() do
		if q:IsA("BasePart") and string.match(q.Name, "^Cushion") then
			local Nap = require(script.Parent.Nap) :: any
			Nap.addNest(q)
			return q
		end
	end
	return nil
end

local function buildPod(root: Folder, k: number, pivot: CFrame): Pod
	local cfg = WorldLayout.Pods
	local a = math.rad(cfg.FirstDeg + (k - 1) * 360 / cfg.Count)
	local S = cfg.Size
	local half = S / 2
	local function at(rr: number): Vector3
		return HqLayout.world(pivot, rr * math.cos(a), rr * math.sin(a), DECK_Z)
	end
	local centre, hq = at(cfg.NearEdge + half), at(0)
	local frame = CFrame.lookAt(centre, Vector3.new(hq.X, centre.Y, hq.Z))
	local f = Instance.new("Folder")
	f.Name = "Pod" .. k
	local accent = ACCENT
	-- cloud deck + puffs under it
	Greybox.part(f, "Deck", frame * CFrame.new(0, -1.5, 0), Vector3.new(S, 3, S), C.CreamPaper)
	-- a shade rug ON the deck (raised top, never coplanar)
	Greybox.part(
		f,
		"Rug",
		frame * CFrame.new(0, 0.1, 2),
		Vector3.new(S - 10, 0.2, S - 14),
		C.PaperShade
	)
	-- puffs hang under the deck: every top stays below it
	for i = 0, 7 do
		local t = i / 8 * math.pi * 2
		local d = 20 + (i % 3) * 4
		local p = (frame * CFrame.new(math.cos(t) * 18, -2 - d / 2, math.sin(t) * 18)).Position
		Greybox.ball(f, "Puff", p, d, C.CreamPaper, { CanCollide = false })
	end
	Greybox.ball(
		f,
		"PuffMid",
		(frame * CFrame.new(0, -2 - 17, 0)).Position,
		34,
		C.CreamPaper,
		{ CanCollide = false }
	)
	-- balustrade round the deck, open at the front for the bridge (D35)
	local e = half - 1
	fence(f, frame * CFrame.new(-e, 0, e), frame * CFrame.new(e, 0, e), frame.Position)
	fence(f, frame * CFrame.new(-e, 0, -e), frame * CFrame.new(-e, 0, e), frame.Position)
	fence(f, frame * CFrame.new(e, 0, -e), frame * CFrame.new(e, 0, e), frame.Position)
	fence(f, frame * CFrame.new(-e, 0, -e), frame * CFrame.new(-ENTRY, 0, -e), frame.Position)
	fence(f, frame * CFrame.new(ENTRY, 0, -e), frame * CFrame.new(e, 0, -e), frame.Position)
	-- corner towers
	for _, c in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
		local cf = frame * CFrame.new(c[1] * e, 0, c[2] * e)
		Greybox.part(
			f,
			"Tower",
			cf * CFrame.new(0, 2.75, 0),
			Vector3.new(2.6, 5.5, 2.6),
			C.CreamPaper
		)
		Greybox.part(
			f,
			"TowerCap",
			cf * CFrame.new(0, 5.75, 0),
			Vector3.new(3.2, 0.5, 3.2),
			C.Walnut
		)
		Greybox.part(f, "TowerTop", cf * CFrame.new(0, 6.3, 0), Vector3.new(2.2, 0.6, 2.2), accent)
	end
	-- entrance arch over the gap, the Station Board hangs under its beam facing the bridge
	for _, sx in { -1, 1 } do
		local cf = frame * CFrame.new(sx * (ENTRY + 1), 0, -e)
		Greybox.part(f, "ArchPillar", cf * CFrame.new(0, 6.5, 0), Vector3.new(2, 13, 2), accent)
		Greybox.part(
			f,
			"ArchFoot",
			cf * CFrame.new(0, 0.6, 0),
			Vector3.new(2.8, 1.2, 2.8),
			C.Walnut
		)
	end
	Greybox.part(
		f,
		"ArchBeam",
		frame * CFrame.new(0, 13.4, -e),
		Vector3.new(ENTRY * 2 + 5, 1.6, 2.4),
		C.Walnut
	)
	-- bridge from the shelf rim to the pod: a plank deck raised 0.3 over both ends so its
	-- top never meets either floor in one plane (the old flat bridge flickered, D35)
	-- the bridge is one Model, streamed whole (Atomic) and shown or hidden whole on each
	-- client (PodLod), so it never appears a plank at a time
	local bridge = Instance.new("Model")
	bridge.Name = "Bridge"
	bridge.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local b0, b1 = at(cfg.ShelfRim - 2.5), at(cfg.NearEdge + 2.5)
	local bf = CFrame.lookAt((b0 + b1) / 2, b1)
	local len = (b1 - b0).Magnitude
	local W = cfg.BridgeWidth
	local n = math.floor(len / 2)
	local step = len / n
	for i = 0, n - 1 do
		local z = -len / 2 + (i + 0.5) * step
		Greybox.part(
			bridge,
			"Plank",
			bf * CFrame.new(0, 0, z),
			Vector3.new(W, 0.6, step - 0.25),
			if i % 2 == 0 then C.ParcelKraft else C.PaperShade
		)
	end
	for _, sx in { -1, 1 } do
		Greybox.part(
			bridge,
			"Stringer",
			bf * CFrame.new(sx * (W / 2 - 1.5), -1.1, 0),
			Vector3.new(1.2, 1.4, len),
			C.Walnut
		)
		local a0 = bf * CFrame.new(sx * (W / 2 - 0.6), 0.3, -len / 2)
		local a1 = bf * CFrame.new(sx * (W / 2 - 0.6), 0.3, len / 2)
		fence(bridge, a0, a1, bf.Position)
	end
	-- a soft arch under the bridge so it reads as built, not a plank in the air
	for i = 1, 5 do
		local t = i / 6
		local z = -len / 2 + t * len
		local drop = math.sin(t * math.pi) * 5
		Greybox.part(
			bridge,
			"ArchRib",
			bf * CFrame.new(0, -2.2 - drop / 2, z),
			Vector3.new(W - 4, drop + 0.6, 1),
			C.CreamPaper,
			{ CanCollide = false }
		)
	end
	bridge.Parent = f
	-- while the pod is free there's no bridge: this wall closes the gap at the shelf rim
	local plug = Greybox.part(
		f,
		"BridgePlug",
		CFrame.lookAt(b0, b1) * CFrame.new(0, 15, -3.1),
		Vector3.new(W + 2, 30, 0.6),
		C.CreamPaper,
		{ Transparency = 1, CanTouch = false }
	)
	-- the Baby Workshop bench (D74): a walnut counter with a cream top, a sign above it and
	-- the "Build a baby" prompt. Babies go straight from here into your arms.
	-- front-left corner by the entrance (D79); the order chute is in the front-right one
	local benchCf = frame * CFrame.new(-half + 9, 0, -14) * CFrame.Angles(0, math.rad(-90), 0)
	-- the modelled bench (tools/blender/workshop_props.py); its "Bench" worktop takes the prompt
	local benchModel = ServerStorage:WaitForChild("PodProps"):WaitForChild("WorkshopBench"):Clone()
	benchModel:ScaleTo(benchModel:GetScale() * 1.25) -- a grander station
	benchModel:PivotTo(benchCf)
	benchModel.Parent = f
	local bench = benchModel:FindFirstChild("Bench", true) :: BasePart
	local signGui = Instance.new("SurfaceGui")
	signGui.Face, signGui.LightInfluence = Enum.NormalId.Front, 0
	signGui.CanvasSize = Vector2.new(280, 48)
	local signText = Instance.new("TextLabel")
	signText.Name, signText.BackgroundTransparency = "Label", 1
	signText.Size, signText.Font, signText.TextScaled =
		UDim2.fromScale(1, 1), Enum.Font.LuckiestGuy, true
	signText.TextColor3, signText.Text = C.InkPlum, "WORKSHOP"
	signText.Parent = signGui
	signGui.Parent = benchModel:FindFirstChild("SignFace", true)
	-- Station Board at the entrance
	local spawnCf = frame * CFrame.new(0, 0, -half + 10)
	-- the name board: cream face in a walnut frame with a butter trim, hung under the beam
	local boardCf = frame * CFrame.new(0, 11, -e - 1.25)
	Greybox.part(
		f,
		"StationBoardFrame",
		boardCf * CFrame.new(0, 0, 0.25),
		Vector3.new(13, 3.6, 0.5),
		C.Walnut
	)
	Greybox.part(
		f,
		"StationBoardTrim",
		boardCf * CFrame.new(0, 1.62, -0.05),
		Vector3.new(12.4, 0.3, 0.55),
		C.Butter
	)
	local board = Greybox.sign(
		f,
		"StationBoard",
		boardCf,
		Vector2.new(12, 2.8),
		"Free pod",
		C.CreamPaper,
		C.InkPlum
	)
	local label = (board:FindFirstChildOfClass("SurfaceGui") :: SurfaceGui):FindFirstChild(
			"Label"
		) :: TextLabel
	label.Size = UDim2.fromScale(0.92, 0.72)
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.55)
	label.Font = Enum.Font.LuckiestGuy -- lettered like the WORKSHOP sign
	-- owner's headshot floating high over the pod, so you can spot yours from the HQ (D34)
	local mark =
		Greybox.part(f, "OwnerMark", spawnCf * CFrame.new(0, 26, 0), Vector3.one, C.CreamPaper, {
			Transparency = 1,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
		})
	local bb = Instance.new("BillboardGui")
	bb.Name = "OwnerIcon"
	bb.Size = UDim2.fromScale(12, 12) -- studs, so it shrinks with distance like the world
	bb.LightInfluence = 0
	bb.Enabled = false
	local img = Instance.new("ImageLabel")
	img.Name = "Headshot"
	img.Size = UDim2.fromScale(1, 1)
	img.BackgroundColor3 = C.Butter
	Instance.new("UICorner", img).CornerRadius = UDim.new(1, 0)
	local stroke = Instance.new("UIStroke", img)
	stroke.Color, stroke.Thickness = C.InkPlum, 4
	img.Parent = bb
	bb.Parent = mark
	f.Parent = root
	return {
		Index = k,
		Folder = f,
		Frame = frame,
		Spawn = spawnCf * CFrame.new(0, 3.5, 0), -- facing the HQ
		Bench = bench,
		Board = board,
		Bridge = bridge,
		Plug = plug,
		Pad = deliveryPad(f, frame * CFrame.new(0, 0.2, 2)), -- on the rug's middle
	}
end

function Station.all(): { Pod }
	return pods
end

function Station.pod(player: Player): Pod?
	return owners[player]
end

function Station.sendHome(player: Player)
	local pod = owners[player]
	local root = player.Character
		and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if pod and root then
		root.AssemblyLinearVelocity = Vector3.zero
		root.CFrame = pod.Spawn
	end
end

local function setIcon(pod: Pod, player: Player?)
	local bb = pod.Folder:FindFirstChild("OwnerIcon", true) :: BillboardGui?
	if bb == nil then
		return
	end
	bb.Enabled = player ~= nil
	local img = bb:FindFirstChild("Headshot") :: ImageLabel
	img.Image = if player
		then "rbxthumb://type=AvatarHeadShot&id=" .. player.UserId .. "&w=150&h=150"
		else ""
end

-- A free pod is boarded up with a padlock (no one can walk in) until someone claims it; a
-- claimed pod gets its vehicle pad and mail chute (VehiclePad, FirstDay).
local function freeLock(pod: Pod)
	if pod.Folder:FindFirstChild("FreeLock") then
		return
	end
	local e = WorldLayout.Pods.Size / 2 - 1
	local cf = pod.Frame * CFrame.new(0, 0, -e)
	-- no bridge to a free pod (nobody streams or draws it); the plug stops you at the rim
	pod.Bridge.Parent = ServerStorage
	pod.Plug.Parent = pod.Folder
	local f = Greybox.folder(pod.Folder, "FreeLock")
	for i, a in { 22, -18, 4 } do
		Greybox.part(
			f,
			"Board",
			cf * CFrame.new(0, 3 + i * 2.6, -0.6) * CFrame.Angles(0, 0, math.rad(a)),
			Vector3.new(ENTRY * 2 + 2, 1.3, 0.4),
			if i % 2 == 0 then C.Walnut else C.ParcelKraft
		)
	end
	Greybox.part(
		f,
		"Wall",
		cf * CFrame.new(0, 6.5, 0),
		Vector3.new(ENTRY * 2, 13, 1),
		C.CreamPaper,
		{
			Transparency = 1,
		}
	)
	local padlock = (ServerStorage:WaitForChild("PodProps"):WaitForChild("Padlock") :: Model):Clone()
	padlock:ScaleTo(padlock:GetScale() * 1.1)
	padlock:PivotTo(cf * CFrame.new(0, 5.4, -1.2))
	padlock.Parent = f
end

-- Floor 2, just in front of the boss's desk, facing him.
local function hqSpawn(): CFrame
	local model = HqLayout.findModel()
	if model == nil then
		return CFrame.new(0, 0, 0)
	end
	local pivot = model:GetPivot()
	local at = HqLayout.world(pivot, HqLayout.FIRST_SPAWN.X, HqLayout.FIRST_SPAWN.Y, DECK_Z)
		+ Vector3.new(0, 3.5, 0)
	local toward = HqLayout.world(pivot, 0, -40, DECK_Z) + Vector3.new(0, 3.5, 0)
	return CFrame.lookAt(at, toward)
end

-- An invisible wall round Floor 2's shelf rim between the bridges, so you can't jump off the
-- edge between two pods (the HQ model's low rail alone doesn't stop a jump).
local function shelfGuard(root: Instance, pivot: CFrame)
	local cfg = WorldLayout.Pods
	local r = cfg.ShelfRim + 0.6
	local gapHalf = (cfg.BridgeWidth / 2 + 0.5) / r -- the bridge's half-width, in radians
	local step = math.rad(360 / cfg.Count)
	local f = Greybox.folder(root, "ShelfGuard")
	for k = 1, cfg.Count do
		local a0 = math.rad(cfg.FirstDeg) + (k - 1) * step + gapHalf
		local a1 = a0 + step - gapHalf * 2
		local n = 6
		for i = 0, n - 1 do
			local t0, t1 = a0 + (a1 - a0) * i / n, a0 + (a1 - a0) * (i + 1) / n
			local p0 = HqLayout.world(pivot, r * math.cos(t0), r * math.sin(t0), DECK_Z)
			local p1 = HqLayout.world(pivot, r * math.cos(t1), r * math.sin(t1), DECK_Z)
			local len = (p1 - p0).Magnitude
			Greybox.part(
				f,
				"Guard",
				CFrame.lookAt((p0 + p1) / 2, p1) * CFrame.new(0, 15, 0),
				Vector3.new(0.6, 30, len + 0.4),
				C.CreamPaper,
				{ Transparency = 1, CanTouch = false }
			)
		end
	end
end

local function claim(player: Player)
	local used: { [Pod]: boolean } = {}
	for _, p in owners do
		used[p] = true
	end
	for _, pod in pods do
		if not used[pod] then
			owners[player] = pod
			local lock = pod.Folder:FindFirstChild("FreeLock")
			if lock then
				lock:Destroy()
			end
			pod.Bridge.Parent = pod.Folder
			pod.Plug.Parent = nil
			boardLabel(pod).Text = player.DisplayName .. "'s pod"
			setIcon(pod, player)
			player:SetAttribute("Pod", pod.Index)
			-- First spawn of the visit is in the HQ's blue core ring, a few steps from the
			-- cocoon counter (D35); every later spawn is at your pod.
			local first = true
			local function place(character: Model)
				local root = character:WaitForChild("HumanoidRootPart", 5) :: BasePart?
				task.wait()
				-- Skullduggery spawns everyone in the museum Foyer (services/Museum)
				if root == nil or owners[player] ~= pod or MuseumLayout.SpawnHere then
					return
				end
				root.AssemblyLinearVelocity = Vector3.zero
				root.CFrame = if first then hqSpawn() else pod.Spawn
				first = false
			end
			player.CharacterAdded:Connect(place)
			if player.Character then
				task.spawn(place, player.Character)
			end
			log:info("pod claimed", { player = player.UserId, pod = pod.Index })
			return
		end
	end
	log:warn("no free pod", { player = player.UserId })
end

function Station.init() end

function Station.start()
	local model = HqLayout.findModel() or workspace:WaitForChild(HqLayout.MODEL_NAME, 30) :: Model?
	if model == nil then
		return
	end
	-- the HQ's pale blue floor ring takes the pods' arch yellow (D48); the mesh keeps its
	-- imported name, which records the colour it was exported with
	local ring = model:FindFirstChild("HQ_#BFEFFF_1.0", true) :: BasePart?
	if ring then
		ring.Color = ACCENT
	end
	local root = Greybox.folder(workspace, "Pods")
	for k = 1, WorldLayout.Pods.Count do
		local pod = buildPod(root, k, model:GetPivot())
		table.insert(pods, pod)
		freeLock(pod)
	end
	shelfGuard(root, model:GetPivot())
	Players.PlayerAdded:Connect(claim)
	for _, p in Players:GetPlayers() do
		claim(p)
	end
	Players.PlayerRemoving:Connect(function(player)
		local pod = owners[player]
		if pod then
			boardLabel(pod).Text = "Free pod"
			setIcon(pod, nil)
			freeLock(pod)
		end
		owners[player] = nil
	end)
end

return Station
