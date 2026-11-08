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
	Incubator: BasePart,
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
	-- cloud deck + puffs under it
	Greybox.part(f, "Deck", frame * CFrame.new(0, -1.5, 0), Vector3.new(S, 3, S), C.CreamPaper)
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
	-- rim walls, entrance facing the HQ
	local H = 2.5
	Greybox.part(
		f,
		"RimBack",
		frame * CFrame.new(0, H / 2, half - 0.75),
		Vector3.new(S, H, 1.5),
		C.ParcelKraft
	)
	for _, sx in { -1, 1 } do
		Greybox.part(
			f,
			"RimSide",
			frame * CFrame.new(sx * (half - 0.75), H / 2, 0),
			Vector3.new(1.5, H, S),
			C.ParcelKraft
		)
		Greybox.part(
			f,
			"RimFront",
			frame * CFrame.new(sx * (half + 7) / 2, H / 2, -half + 0.75),
			Vector3.new(half - 7, H, 1.5),
			C.ParcelKraft
		)
	end
	-- bridge from the shelf rim to the pod's near edge, with rails
	local b0, b1 = at(cfg.ShelfRim - 1), at(cfg.NearEdge + 1)
	local bf = CFrame.lookAt((b0 + b1) / 2, b1)
	local len = (b1 - b0).Magnitude
	Greybox.part(
		f,
		"Bridge",
		bf * CFrame.new(0, -1, 0),
		Vector3.new(cfg.BridgeWidth, 2, len),
		C.ParcelKraft
	)
	for _, sx in { -1, 1 } do
		Greybox.part(
			f,
			"BridgeRail",
			bf * CFrame.new(sx * (cfg.BridgeWidth / 2 - 0.5), 1.75, 0),
			Vector3.new(1, 3.5, len),
			C.Walnut
		)
	end
	-- incubator at the back: red base, glass dome
	local incCf = frame * CFrame.new(0, 0, half - 9)
	Greybox.disc(f, "IncubatorBase", (incCf * CFrame.new(0, 1, 0)).Position, 10, 2, C.StampRed)
	Greybox.ball(
		f,
		"IncubatorDome",
		(incCf * CFrame.new(0, 5, 0)).Position,
		9,
		Palette.Rarity.Cosmic,
		{
			Transparency = 0.6,
			Material = Enum.Material.Glass,
			CanCollide = false,
		}
	)
	local incubator = Greybox.part(
		f,
		"Incubator",
		incCf * CFrame.new(0, 4, 0),
		Vector3.new(6, 6, 6),
		C.CreamPaper,
		{
			Transparency = 1,
			CanCollide = false,
		}
	)
	-- crib on the left: kraft frame, teal mattress, butter rails
	local cribCf = frame * CFrame.new(-half + 9, 0, 4)
	Greybox.part(
		f,
		"CribBase",
		cribCf * CFrame.new(0, 1.5, 0),
		Vector3.new(10, 3, 14),
		C.ParcelKraft
	)
	Greybox.part(
		f,
		"CribMattress",
		cribCf * CFrame.new(0, 3.2, 0),
		Vector3.new(9, 0.6, 13),
		C.PostboxTeal
	)
	for _, sx in { -1, 1 } do
		Greybox.part(
			f,
			"CribRail",
			cribCf * CFrame.new(sx * 4.9, 4.5, 0),
			Vector3.new(0.6, 2, 14),
			C.Butter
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
	-- spawn pad + Station Board at the entrance
	local spawnCf = frame * CFrame.new(0, 0, -half + 10)
	Greybox.disc(f, "SpawnPad", (spawnCf * CFrame.new(0, 0.15, 0)).Position, 8, 0.3, C.PostboxTeal)
	local board = Greybox.sign(
		f,
		"StationBoard",
		frame * CFrame.new(half - 8, 5, -half + 4), -- faces out of the pod, toward the bridge
		Vector2.new(10, 4),
		"Free pod",
		C.CreamPaper,
		C.InkPlum
	)
	-- owner's headshot floating high over the pod, so you can spot yours from the HQ (D34)
	local mark = Greybox.part(f, "OwnerMark", spawnCf * CFrame.new(0, 26, 0), Vector3.one, C.CreamPaper, {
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
		Incubator = incubator,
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
			player.CharacterAdded:Connect(function(character)
				local root = character:WaitForChild("HumanoidRootPart", 5) :: BasePart?
				task.wait()
				if root and owners[player] == pod then
					root.CFrame = pod.Spawn
				end
			end)
			if player.Character then
				Station.sendHome(player)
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
