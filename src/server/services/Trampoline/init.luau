--!strict
-- Trampoline  (server service)  (greybox, 2026-11-22)
--
-- OWNS: the Sky Trampoline in the back-right corner of every claimed pod, Wing Power, and the
--   Auto Stork. Get on it (E) and the client (controllers/Trampoline) bounces you: press as you
--   land, when the ring closes on the dot, to bounce higher (a streak, flips up top). Each landing
--   is sent here (TrampolineLand) and checked: near the trampoline, not faster than a bounce.
--   Wing Power is saved (data.WingPower), shown as the "WingPower" attribute and on the meter
--   sign, and with gems opens stops (RouteRun BuyStop, config/WingPower). It's never spent.
--   The Auto Stork (game pass; the "AutoStork" attribute, set by the pass or by hand in Studio)
--   bounces on your trampoline and adds Wing Power every few seconds while you're in the game.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = require(script.Parent.Data)
local Greybox = require(ReplicatedStorage.Shared.util.Greybox)
local Net = require(ReplicatedStorage.Shared.net)
local Palette = require(ReplicatedStorage.Shared.config.Palette)
local StorkRig = require(ReplicatedStorage.Shared.util.StorkRig)
local WingPower = require(ReplicatedStorage.Shared.config.WingPower)
local Station = require(script.Parent.Station) :: any

local C = Palette.Core

local SPOT = Vector3.new(15, 0, 15) -- pod-local: the back-right corner (the front is -Z)
local BED_D, BED_Y = 11, 2.6 -- the bed's width and its top above the deck

local Trampoline = {}

local built: { [Player]: Folder } = {}
local lastLand: { [Player]: number } = {}
local lastAuto: { [Player]: number } = {}

local function publish(player: Player, data: any)
	player:SetAttribute("WingPower", data.WingPower or 0)
end

local function add(player: Player, n: number)
	local data = Data.get(player)
	if data then
		data.WingPower = (data.WingPower or 0) + n
		publish(player, data)
		-- the guide's training step ends once you have enough for the next stop
		if
			(data.Tutorial.Guide == "Train" or player:GetAttribute("Guide") == "Train")
			and data.WingPower >= WingPower.Need[2]
		then
			-- next: the bandana, which the guide brings up only once you can afford it
			data.Tutorial.Guide = "Shop"
			player:SetAttribute("Guide", "Shop")
		end
	end
end

-- the Auto Stork: on the bed, a little off the middle, bounced by every client
local function stork(player: Player)
	local f = built[player]
	if f == nil then
		return
	end
	local old = f:FindFirstChild("AutoStork")
	if old then
		old:Destroy()
	end
	if player:GetAttribute("AutoStork") ~= true then
		return
	end
	local bed = f:FindFirstChild("Bed") :: BasePart?
	local ok, m = pcall(StorkRig.statue, "StorkBase", "Idle", 0, 5, Palette.Stork.Feather)
	if not ok or bed == nil then
		return
	end
	local top = bed.Position + Vector3.new(0, bed.Size.X / 2, 0) -- a cylinder lies along X
	-- the statue is built standing on the origin (as the showcase clouds place it)
	m:PivotTo(CFrame.new(top + Vector3.new(2.5, 0, 0)) * m:GetPivot())
	m.Name = "AutoStork"
	m:SetAttribute("Home", m:GetPivot())
	CollectionService:AddTag(m, "AutoBounce")
	m.Parent = f
end

local function build(player: Player)
	local pod
	for _ = 1, 100 do
		pod = Station.pod(player)
		if pod or player.Parent == nil then
			break
		end
		task.wait(0.2)
	end
	if pod == nil or player.Parent == nil then
		return
	end
	local deck = pod.Folder:FindFirstChild("Deck") :: BasePart?
	local y = if deck then pod.Frame:PointToObjectSpace(deck.Position + Vector3.new(0, deck.Size.Y / 2, 0)).Y else 0
	local f = Greybox.folder(pod.Folder, "Trampoline")
	local at = pod.Frame * CFrame.new(SPOT + Vector3.new(0, y, 0))
	local mid = pod.Frame * CFrame.new(0, y, 0)
	local face = CFrame.lookAt(at.Position, Vector3.new(mid.X, at.Y, mid.Z)) -- toward the pod's middle
	-- four legs, a walnut frame round the edge and a teal bed inside it
	for _, c in { Vector3.new(1, 0, 1), Vector3.new(-1, 0, 1), Vector3.new(1, 0, -1), Vector3.new(-1, 0, -1) } do
		local p = face * CFrame.new(c * (BED_D / 2 - 1.2) + Vector3.new(0, BED_Y / 2 - 0.2, 0))
		Greybox.part(f, "Leg", p, Vector3.new(0.8, BED_Y - 0.4, 0.8), C.InkPlum)
	end
	Greybox.disc(f, "Frame", (face * CFrame.new(0, BED_Y - 0.3, 0)).Position, BED_D + 1.4, 0.6, C.Walnut)
	local bed = Greybox.disc(f, "Bed", (face * CFrame.new(0, BED_Y - 0.1, 0)).Position, BED_D, 0.4, C.PostboxTeal)
	bed.CanCollide = true
	-- just the name over the back of the bed, white (2026-11-22: no post or Wing Power meter,
	-- your Wing Power shows on your HUD)
	local title = Greybox.sign(
		f,
		"Title",
		face * CFrame.new(0, 9, BED_D / 2 + 0.5),
		Vector2.new(11, 2),
		"SKY TRAMPOLINE",
		C.CreamPaper,
		C.InkPlum
	)
	local tl = title:FindFirstChild("Label", true) :: TextLabel?
	if tl then
		tl.Font = Enum.Font.LuckiestGuy
	end
	local prompt = Greybox.prompt(bed, "Bounce", "Sky Trampoline")
	prompt.MaxActivationDistance = 12
	prompt.Triggered:Connect(function(who)
		if who == player then
			Net.fireClient("TrampolineOpen", player)
		end
	end)
	built[player] = f
	local data = Data.get(player)
	if data then
		publish(player, data)
	end
	stork(player)
end

function Trampoline.init()
	Data.onLoaded(function(player, data)
		publish(player, data)
		task.spawn(build, player)
		player:GetAttributeChangedSignal("AutoStork"):Connect(function()
			stork(player)
		end)
	end)
	Net.listen("TrampolineLand", function(player: Player, kind: any, streak: any)
		local f = built[player]
		local bed = f and f:FindFirstChild("Bed") :: BasePart?
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if bed == nil or root == nil or type(kind) ~= "string" then
			return
		end
		local gain = (WingPower.Gain :: any)[kind] :: number?
		if gain == nil or (root.Position - bed.Position).Magnitude > WingPower.Reach then
			return
		end
		local now = os.clock()
		if kind == "Auto" then
			if now - (lastAuto[player] or 0) < WingPower.AutoEvery * 0.8 then
				return
			end
			lastAuto[player] = now
		else
			if now - (lastLand[player] or 0) < WingPower.MinGap then
				return
			end
			lastLand[player] = now
		end
		local n = gain
		if kind == "Perfect" and type(streak) == "number" then
			n += math.clamp(math.floor(streak), 0, WingPower.MaxStreak) * WingPower.StreakBonus
		end
		add(player, n)
	end)
	Players.PlayerRemoving:Connect(function(p)
		built[p], lastLand[p], lastAuto[p] = nil, nil, nil
	end)
end

function Trampoline.start()
	-- the Auto Stork's Wing Power, for everyone who has one
	task.spawn(function()
		while true do
			task.wait(WingPower.StorkEvery)
			for _, p in Players:GetPlayers() do
				if p:GetAttribute("AutoStork") == true and built[p] then
					add(p, WingPower.StorkGain)
				end
			end
		end
	end)
end

return Trampoline
