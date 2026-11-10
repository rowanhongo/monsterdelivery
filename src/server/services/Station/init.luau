--!strict
-- Station  (server service)  GREYBOX (D28)
--
-- OWNS: The 12 Cloud Pods docked around Floor 2 and who owns which. A pod is a cloud deck
--   with a bridge to the HQ shelf, an incubator at the back, a crib on the left, a spawn pad
--   by the entrance and a Station Board with the owner's name. Players spawn in their pod and
--   the stork brings them home to it (Station.sendHome).
--   Built from parts in the final colours; the real pods replace the builder, not the API.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Greybox = require(ReplicatedStorage.Shared.util.Greybox)
local HqLayout = require(ReplicatedStorage.Shared.config.HqLayout)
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
	CrateSpot: BasePart, -- where the stork drops the crate (D50)
	RedZone: BasePart, -- stand here to whistle for a crate (D51)
	Crib: BasePart,
	Board: BasePart,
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
local RED_ZONE = Color3.fromRGB(196, 30, 36) -- deeper than StampRed, which reads pink on the cream deck

-- A balustrade from a to b (both on the walking surface): kickboard, posts with ball
-- finials every ~4 studs, walnut handrail. Posts are wider than rail and board, so no two
-- faces share a plane.
local function fence(parent: Instance, a: CFrame, b: CFrame)
	local pa, pb = a.Position, b.Position
	local len = (pb - pa).Magnitude
	if len < 0.5 then
		return
	end
	local cf = CFrame.lookAt((pa + pb) / 2, pb, a.UpVector)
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
	fence(f, frame * CFrame.new(-e, 0, e), frame * CFrame.new(e, 0, e))
	fence(f, frame * CFrame.new(-e, 0, -e), frame * CFrame.new(-e, 0, e))
	fence(f, frame * CFrame.new(e, 0, -e), frame * CFrame.new(e, 0, e))
	fence(f, frame * CFrame.new(-e, 0, -e), frame * CFrame.new(-ENTRY, 0, -e))
	fence(f, frame * CFrame.new(ENTRY, 0, -e), frame * CFrame.new(e, 0, -e))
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
	local b0, b1 = at(cfg.ShelfRim - 2.5), at(cfg.NearEdge + 2.5)
	local bf = CFrame.lookAt((b0 + b1) / 2, b1)
	local len = (b1 - b0).Magnitude
	local W = cfg.BridgeWidth
	local n = math.floor(len / 2)
	local step = len / n
	for i = 0, n - 1 do
		local z = -len / 2 + (i + 0.5) * step
		Greybox.part(
			f,
			"Plank",
			bf * CFrame.new(0, 0, z),
			Vector3.new(W, 0.6, step - 0.25),
			if i % 2 == 0 then C.ParcelKraft else C.PaperShade
		)
	end
	for _, sx in { -1, 1 } do
		Greybox.part(
			f,
			"Stringer",
			bf * CFrame.new(sx * (W / 2 - 1.5), -1.1, 0),
			Vector3.new(1.2, 1.4, len),
			C.Walnut
		)
		local a0 = bf * CFrame.new(sx * (W / 2 - 0.6), 0.3, -len / 2)
		local a1 = bf * CFrame.new(sx * (W / 2 - 0.6), 0.3, len / 2)
		fence(f, a0, a1)
	end
	-- a soft arch under the bridge so it reads as built, not a plank in the air
	for i = 1, 5 do
		local t = i / 6
		local z = -len / 2 + t * len
		local drop = math.sin(t * math.pi) * 5
		Greybox.part(
			f,
			"ArchRib",
			bf * CFrame.new(0, -2.2 - drop / 2, z),
			Vector3.new(W - 4, drop + 0.6, 1),
			C.CreamPaper,
			{ CanCollide = false }
		)
	end
	-- crate spot (invisible), the red whistle zone in front of it, and the crib (D50, D51)
	local incCf = frame * CFrame.new(0, 0, half - 9)
	local crateSpot = Greybox.part(
		f,
		"CrateSpot",
		incCf * CFrame.new(0, 4, 0),
		Vector3.new(6, 6, 6),
		C.CreamPaper,
		{
			Transparency = 1,
			CanCollide = false,
		}
	)
	local redZone = Greybox.part(
		f,
		"RedZone",
		frame * CFrame.new(0, 0.28, half - 18),
		Vector3.new(12, 0.16, 8),
		RED_ZONE,
		{ CanCollide = false }
	)
	local cribCf = frame * CFrame.new(-half + 9, 0, 4)
	-- a simple crib: walnut frame on four legs, cream mattress, rails round the top
	Greybox.part(f, "CribBase", cribCf * CFrame.new(0, 2.3, 0), Vector3.new(8, 0.6, 12), C.Walnut)
	Greybox.part(
		f,
		"CribMattress",
		cribCf * CFrame.new(0, 3.1, 0),
		Vector3.new(7.2, 1, 11.2),
		C.CreamPaper
	)
	for _, x in { -3.7, 3.7 } do
		for _, z in { -5.7, 5.7 } do
			Greybox.part(
				f,
				"CribPost",
				cribCf * CFrame.new(x, 3.1, z),
				Vector3.new(0.6, 6, 0.6),
				C.Walnut
			)
		end
		Greybox.part(
			f,
			"CribRail",
			cribCf * CFrame.new(x, 5.6, 0),
			Vector3.new(0.4, 0.4, 10.8),
			ACCENT
		)
	end
	for _, z in { -5.7, 5.7 } do
		Greybox.part(
			f,
			"CribRail",
			cribCf * CFrame.new(0, 5.6, z),
			Vector3.new(6.8, 0.4, 0.4),
			ACCENT
		)
	end
	local crib = Greybox.part(
		f,
		"Crib",
		cribCf * CFrame.new(0, 4.5, 0),
		Vector3.new(8, 2, 12),
		C.CreamPaper,
		{
			Transparency = 1,
			CanCollide = false,
		}
	)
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
	local stroke = Instance.new("UIStroke")
	stroke.Color, stroke.Thickness = C.Butter, 3
	stroke.Parent = label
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
		CrateSpot = crateSpot,
		RedZone = redZone,
		Crib = crib,
		Board = board,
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

local function claim(player: Player)
	local used: { [Pod]: boolean } = {}
	for _, p in owners do
		used[p] = true
	end
	for _, pod in pods do
		if not used[pod] then
			owners[player] = pod
			boardLabel(pod).Text = player.DisplayName .. "'s pod"
			setIcon(pod, player)
			player:SetAttribute("Pod", pod.Index)
			-- First spawn of the visit is in the HQ's blue core ring, a few steps from the
			-- cocoon counter (D35); every later spawn is at your pod.
			local first = true
			local function place(character: Model)
				local root = character:WaitForChild("HumanoidRootPart", 5) :: BasePart?
				task.wait()
				if root == nil or owners[player] ~= pod then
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
		table.insert(pods, buildPod(root, k, model:GetPivot()))
	end
	Players.PlayerAdded:Connect(claim)
	for _, p in Players:GetPlayers() do
		claim(p)
	end
	Players.PlayerRemoving:Connect(function(player)
		local pod = owners[player]
		if pod then
			boardLabel(pod).Text = "Free pod"
			setIcon(pod, nil)
		end
		owners[player] = nil
	end)
end

return Station
