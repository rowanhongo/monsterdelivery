--!strict
-- Crate  (server service)  GREYBOX (D50)
--
-- OWNS: The Crank Crate at each pod. Whistle (prompt at your pod) -> a crate drops from the sky
--   -> hold Wind to fill the meter -> Pop for a baby of the meter's zone, or wind past the
--   crate's hidden burst point and it bursts: a Common. The baby goes to the crib (Crib.add).
--   Rules and numbers: config/Crate. The server owns the meter; the client only says
--   "winding on/off" and "pop".
--
--   Owner attributes for the client meter: CrateState ("drop" | "ready" | nil), CrateFill,
--   CrateStrain (0..1 shudder).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.config.Crate)
local Greybox = require(ReplicatedStorage.Shared.util.Greybox)
local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Net = require(ReplicatedStorage.Shared.net)
local Palette = require(ReplicatedStorage.Shared.config.Palette)
local TownSpecies = require(ReplicatedStorage.Shared.content.species.town) :: any
local WorldLayout = require(ReplicatedStorage.Shared.config.WorldLayout)
local Variants = require(ReplicatedStorage.Shared.config.Cocoons).Variants

local Crib = require(script.Parent.Crib) :: any
local Session = require(script.Parent.Session) :: any
local Station = require(script.Parent.Station) :: any

local log = Logger.new("Crate")

local SIZE = 5
local DROP_HEIGHT = 90

type Box = {
	Pod: any,
	Model: Model,
	Body: Part,
	Handle: Part,
	Home: CFrame,
	Fill: number,
	Burst: number,
	Winding: boolean,
	Ready: boolean,
	Strain: number,
	Spin: number,
}

local Crate = {}

local boxes: { [Player]: Box } = {}
local cooldown: { [Player]: number } = {}
local rng = Random.new()

local function pick(rarity: string): any
	local pool = {}
	for _, sp in TownSpecies do
		if sp.Rarity == rarity then
			table.insert(pool, sp)
		end
	end
	return pool[rng:NextInteger(1, #pool)]
end

local function build(pod: any): (Model, Part, Part, CFrame)
	local m = Instance.new("Model")
	m.Name = "Crate"
	local home = CFrame.new(pod.CrateSpot.Position - Vector3.new(0, 4 - SIZE / 2, 0))
		* pod.CrateSpot.CFrame.Rotation
	local body = Greybox.part(m, "Body", home, Vector3.one * SIZE, Palette.Core.ParcelKraft)
	-- slats and a lid band so it reads as a wooden crate
	for _, y in { -1.6, 1.6 } do
		local s = Greybox.part(
			m,
			"Slat",
			home * CFrame.new(0, y, 0),
			Vector3.new(SIZE + 0.2, 0.5, SIZE + 0.2),
			Palette.Core.Walnut,
			{ Anchored = false, CanCollide = false }
		)
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1, w.Parent = body, s, s
	end
	local lid = Greybox.part(
		m,
		"Lid",
		home * CFrame.new(0, SIZE / 2 + 0.2, 0),
		Vector3.new(SIZE + 0.4, 0.4, SIZE + 0.4),
		Palette.Core.StampRed,
		{ Anchored = false, CanCollide = false }
	)
	local lw = Instance.new("WeldConstraint")
	lw.Part0, lw.Parent, lw.Part1 = body, lid, lid
	-- the crank: an arm on the front face, turned by Heartbeat while winding
	local handle = Greybox.part(
		m,
		"Handle",
		home * CFrame.new(0, 0, -SIZE / 2 - 0.4),
		Vector3.new(0.5, 3, 0.5),
		Palette.Core.Butter,
		{ CanCollide = false }
	)
	m.PrimaryPart = body
	m.Parent = pod.Folder
	return m, body, handle, home
end

local function finish(player: Player, burst: boolean)
	local b = boxes[player]
	if b == nil then
		return
	end
	boxes[player] = nil
	cooldown[player] = os.clock() + Config.CooldownSeconds
	player:SetAttribute("CrateState", nil)
	player:SetAttribute("CrateStrain", 0)
	local rarity = if burst then "Common" else Config.zoneAt(b.Fill)
	local species = pick(rarity)
	local variant = nil
	local roll = rng:NextNumber()
	if roll < Variants.GoldenChance then
		variant = "Golden"
	elseif roll < Variants.GoldenChance + Variants.ShinyChance then
		variant = "Shiny"
	end
	local at = b.Body.Position
	b.Model:Destroy()
	Crib.add(player, b.Pod, species)
	Net.fireAllClients("Confetti", at + Vector3.new(0, 3, 0))
	Net.fireClient("CrateOpened", player, {
		Burst = burst,
		Rarity = rarity,
		Name = species.Name,
		Variant = variant,
		Fill = b.Fill,
	})
	log:info("crate", {
		player = player.UserId,
		burst = burst,
		fill = math.floor(b.Fill * 100),
		at = math.floor(math.min(b.Burst, 1) * 100),
		species = species.Id,
		variant = variant,
	})
end

local function whistle(player: Player, pod: any)
	local mine = Station.pod(player)
	local s = Session.get(player)
	if mine == nil or mine.Index ~= pod.Index or s == nil or boxes[player] then
		return
	end
	if (cooldown[player] or 0) > os.clock() then
		return
	end
	if #s.Crib >= Crib.SLOTS then
		Net.fireClient("CrateOpened", player, { Full = true })
		return
	end
	local m, body, handle, home = build(pod)
	local b: Box = {
		Pod = pod,
		Model = m,
		Body = body,
		Handle = handle,
		Home = home,
		Fill = 0,
		Burst = Config.burstFrom(rng:NextNumber()),
		Winding = false,
		Ready = false,
		Strain = 0,
		Spin = 0,
	}
	boxes[player] = b
	player:SetAttribute("CrateState", "drop")
	player:SetAttribute("CrateFill", 0)
	-- the drop: anchored body tweens down, the handle follows on Heartbeat
	body.CFrame = home + Vector3.new(0, DROP_HEIGHT, 0)
	local tw = TweenService:Create(
		body,
		TweenInfo.new(Config.DropSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{ CFrame = home }
	)
	tw:Play()
	tw.Completed:Connect(function()
		if boxes[player] == b then
			b.Ready = true
			player:SetAttribute("CrateState", "ready")
		end
	end)
end

local function step(dt: number)
	for player, b in boxes do
		if b.Ready and b.Winding then
			b.Fill = math.min(1, b.Fill + Config.WindPerSecond * dt)
			b.Spin += dt * 9
			player:SetAttribute("CrateFill", b.Fill)
			if b.Fill >= b.Burst then
				finish(player, true)
				continue
			end
			-- honest shudder near the burst point, plus fake creaks past the safe zone
			local near = math.clamp(1 - (b.Burst - b.Fill) / Config.WarnSpan, 0, 1)
			local fake = 0
			if b.Fill > Config.SafeFill and rng:NextNumber() < Config.FakeCreakChance * dt then
				fake = 0.6
			end
			b.Strain = math.max(near, fake, b.Strain - dt * 3)
		else
			b.Strain = math.max(0, b.Strain - dt * 3)
		end
		if b.Ready then
			local a = b.Strain * 0.12
			b.Body.CFrame = b.Home
				* CFrame.new(rng:NextNumber(-a, a), 0, rng:NextNumber(-a, a))
				* CFrame.Angles(rng:NextNumber(-a, a) * 0.5, 0, rng:NextNumber(-a, a) * 0.5)
			player:SetAttribute("CrateStrain", b.Strain)
		end
		b.Handle.CFrame = b.Body.CFrame
			* CFrame.new(0, 0, -SIZE / 2 - 0.4)
			* CFrame.Angles(0, 0, b.Spin)
			* CFrame.new(0, 1.2, 0)
	end
end

function Crate.init()
	Net.listen("CrateWind", function(player, on)
		local b = boxes[player]
		if b and Net.isBoolean(on) then
			b.Winding = on
		end
	end)
	Net.listen("CratePop", function(player)
		local b = boxes[player]
		if b and b.Ready then
			finish(player, false)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		local b = boxes[player]
		if b then
			b.Model:Destroy()
		end
		boxes[player] = nil
		cooldown[player] = nil
	end)
end

function Crate.start()
	local folder = workspace:WaitForChild("Pods", 30)
	if folder == nil then
		return
	end
	while #folder:GetChildren() < WorldLayout.Pods.Count do
		task.wait(0.2)
	end
	for _, pod in Station.all() do
		local prompt =
			Greybox.prompt(pod.CrateSpot, "Whistle for a crate", "Stork Drop", Enum.KeyCode.E)
		prompt.Triggered:Connect(function(player)
			whistle(player, pod)
		end)
	end
	RunService.Heartbeat:Connect(step)
end

return Crate
