--!strict
-- Crate  (server service)  GREYBOX (D50, D51)
--
-- OWNS: The Crank Crate at each pod. Stand in your pod's red zone and whistle (prompt) -> the
--   stork brings the current crate (CrateIncoming: the owner's client draws the stork out of the
--   portal; everyone sees the crate fall in front of the player) -> TAP to
--   wind (CrateTap) -> the timer runs out (or it bursts) -> a baby to the crib (Crib.add).
--   The baby is the rarity band the luck marker is in; too-fast tapping strains the crate and
--   full strain bursts it early, still giving the band you reached (D61). Rules: config/Crate.
--   The server owns luck, strain and the timer; the client only sends taps.
--
--   Owner attributes: CrateState ("incoming" | "ready" | nil), CrateLuck, CrateStrain,
--   CrateEndsAt (server time; absent until the first tap).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.config.Crate)
local CrateLineup = require(ReplicatedStorage.Shared.util.CrateLineup)
local Greybox = require(ReplicatedStorage.Shared.util.Greybox)
local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Net = require(ReplicatedStorage.Shared.net)
local Palette = require(ReplicatedStorage.Shared.config.Palette)
local Variants = require(ReplicatedStorage.Shared.config.Cocoons).Variants
local WorldLayout = require(ReplicatedStorage.Shared.config.WorldLayout)

local Crib = require(script.Parent.Crib) :: any
local Session = require(script.Parent.Session) :: any
local Station = require(script.Parent.Station) :: any

local log = Logger.new("Crate")

local SIZE = 5
local CRACK_STAGES = 3
local BULGE = 0.22 -- the jack-in-the-box swells by this share at full luck (D66)
local LIDS = { Palette.Core.StampRed, Palette.Core.PostboxTeal, Palette.Core.Butter }

type Box = {
	Pod: any,
	Crate: CrateLineup.Crate,
	Model: Model?,
	Body: Part?,
	Handle: Part?,
	Cracks: { { BasePart } },
	Home: CFrame,
	Luck: number,
	Strain: number,
	Peak: number, -- highest strain so far; easing off keeps StrainKeep of it
	Taps: { number },
	Rate: number, -- smoothed taps per second
	EndsAt: number?,
	Ready: boolean,
	Spin: number,
	Scale: number,
}

local Crate = {}

local boxes: { [Player]: Box } = {}
local cooldown: { [Player]: number } = {}
local rng = Random.new()

local function weld(a: BasePart, b: BasePart)
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = a, b
	w.Parent = b
end

-- in front of the player, kept inside the pod, handle side facing them
local function landing(player: Player, pod: any): CFrame
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local frame: CFrame = pod.Frame
	local limit = WorldLayout.Pods.Size / 2 - SIZE
	local at = if root
		then root.Position + (root.CFrame.LookVector * Vector3.new(1, 0, 1)).Unit * Config.LandAhead
		else pod.CrateSpot.Position
	local rel = frame:PointToObjectSpace(at)
	local pos = frame
		* Vector3.new(math.clamp(rel.X, -limit, limit), SIZE / 2, math.clamp(rel.Z, -limit, limit))
	local face = if root
		then Vector3.new(root.Position.X, pos.Y, root.Position.Z)
		else frame.Position
	if (face - pos).Magnitude < 0.1 then
		face = pos + frame.LookVector
	end
	return CFrame.lookAt(pos, Vector3.new(face.X, pos.Y, face.Z))
end

-- crack strips on the front and both sides, hidden until their stage
local function addCracks(body: Part, m: Model): { { BasePart } }
	local stages = {}
	local faces = {
		CFrame.new(0, 0, -SIZE / 2 - 0.08),
		CFrame.new(-SIZE / 2 - 0.08, 0, 0) * CFrame.Angles(0, math.pi / 2, 0),
		CFrame.new(SIZE / 2 + 0.08, 0, 0) * CFrame.Angles(0, -math.pi / 2, 0),
	}
	for s = 1, CRACK_STAGES do
		local parts = {}
		for f, face in faces do
			for k = 1, 2 do
				local seed = s * 10 + f * 3 + k
				local x = (seed * 37 % 100) / 100 * 3 - 1.5
				local y = (seed * 53 % 100) / 100 * 3 - 1.5
				local a = math.rad((seed * 71 % 120) - 60)
				local len = 1.2 + s * 0.6
				local p = Greybox.part(
					m,
					"Crack",
					body.CFrame * face * CFrame.new(x, y, 0) * CFrame.Angles(0, 0, a),
					Vector3.new(0.14, len, 0.1),
					Palette.Core.InkPlum,
					{ Anchored = false, CanCollide = false, CanQuery = false, Transparency = 1 }
				)
				weld(body, p)
				table.insert(parts, p)
			end
		end
		stages[s] = parts
	end
	return stages
end

local function build(b: Box, from: CFrame, lid: Color3)
	local m = Instance.new("Model")
	m.Name = "Crate"
	local body = Greybox.part(m, "Body", from, Vector3.one * SIZE, Palette.Core.ParcelKraft)
	for _, y in { -1.6, 1.6 } do
		local s = Greybox.part(
			m,
			"Slat",
			from * CFrame.new(0, y, 0),
			Vector3.new(SIZE + 0.2, 0.5, SIZE + 0.2),
			Palette.Core.Walnut,
			{ Anchored = false, CanCollide = false }
		)
		weld(body, s)
	end
	local top = Greybox.part(
		m,
		"Lid",
		from * CFrame.new(0, SIZE / 2 + 0.2, 0),
		Vector3.new(SIZE + 0.4, 0.4, SIZE + 0.4),
		lid,
		{ Anchored = false, CanCollide = false }
	)
	weld(body, top)
	b.Handle = Greybox.part(
		m,
		"Handle",
		from * CFrame.new(0, 0, -SIZE / 2 - 0.4),
		Vector3.new(0.5, 3, 0.5),
		Palette.Core.Butter,
		{ CanCollide = false }
	)
	b.Cracks = addCracks(body, m)
	m.PrimaryPart = body
	m.Parent = b.Pod.Folder
	b.Model, b.Body = m, body
end

local function clear(player: Player)
	player:SetAttribute("CrateState", nil)
	player:SetAttribute("CrateLuck", nil)
	player:SetAttribute("CrateStrain", nil)
	player:SetAttribute("CrateEndsAt", nil)
end

local function finish(player: Player, burst: boolean)
	local b = boxes[player]
	if b == nil or not b.Ready then
		return
	end
	boxes[player] = nil
	cooldown[player] = os.clock() + Config.CooldownSeconds
	clear(player)
	local species = CrateLineup.pick(b.Crate, Config.zoneAt(b.Luck, b.Crate.Zones), rng)
	local variant = nil
	local roll = rng:NextNumber()
	if roll < Variants.GoldenChance then
		variant = "Golden"
	elseif roll < Variants.GoldenChance + Variants.ShinyChance then
		variant = "Shiny"
	end
	local at = if b.Body then b.Body.Position else b.Home.Position
	if b.Model then
		b.Model:Destroy()
	end
	Crib.add(player, b.Pod, species)
	Net.fireAllClients("Confetti", at + Vector3.new(0, 3, 0))
	-- jack-in-the-box: everyone sees the baby spring out of the lid (D66)
	Net.fireAllClients("CratePopped", at + Vector3.new(0, SIZE / 2 * b.Scale, 0), species.Rarity)
	Net.fireClient("CrateOpened", player, {
		Burst = burst,
		Rarity = species.Rarity,
		Name = species.Name,
		Variant = variant,
	})
	log:info("crate", {
		player = player.UserId,
		crate = b.Crate.Name,
		rarity = species.Rarity,
		burst = burst,
		luck = math.floor(b.Luck * 100),
		species = species.Id,
		variant = variant,
	})
end

local function inZone(player: Player, pod: any): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root == nil then
		return false
	end
	local rel = pod.RedZone.CFrame:PointToObjectSpace(root.Position)
	local half = pod.RedZone.Size / 2
	return math.abs(rel.X) <= half.X + 1 and math.abs(rel.Z) <= half.Z + 1 and math.abs(rel.Y) < 8
end

-- why the player can't whistle now ("" = silently busy), or nil when they can
local function blocked(player: Player, pod: any): string?
	local mine = Station.pod(player)
	local s = Session.get(player)
	if mine == nil or mine.Index ~= pod.Index or s == nil then
		return "This is not your pod"
	elseif boxes[player] or (cooldown[player] or 0) > os.clock() then
		return ""
	elseif #s.Crib >= Crib.SLOTS then
		return "Crib is full! Deliver a baby first"
	elseif not inZone(player, pod) then
		return "Stand in the red zone"
	end
	return nil
end

local function order(player: Player, pod: any)
	local crate = CrateLineup.get(CrateLineup.window(os.time()))
	local home = landing(player, pod)
	local b: Box = {
		Pod = pod,
		Crate = crate,
		Cracks = {},
		Home = home,
		Luck = 0,
		Strain = 0,
		Peak = 0,
		Taps = {},
		Rate = 0,
		Ready = false,
		Spin = 0,
		Scale = 1,
	}
	boxes[player] = b
	player:SetAttribute("CrateState", "incoming")
	local lid = LIDS[crate.Window % #LIDS + 1]
	local drop = home + Vector3.new(0, Config.FallHeight, 0)
	Net.fireClient("CrateIncoming", player, drop.Position, lid, Config.ArriveSeconds)
	task.delay(Config.ArriveSeconds, function()
		if boxes[player] ~= b then
			return
		end
		build(b, drop, lid)
		local tw = TweenService:Create(
			b.Body :: Part,
			TweenInfo.new(Config.FallSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ CFrame = home }
		)
		tw:Play()
		tw.Completed:Connect(function()
			if boxes[player] == b then
				b.Ready = true
				player:SetAttribute("CrateState", "ready")
				player:SetAttribute("CrateLuck", 0)
				player:SetAttribute("CrateStrain", 0)
			end
		end)
	end)
end

local function tap(player: Player)
	local b = boxes[player]
	if b == nil or not b.Ready then
		return
	end
	local now = os.clock()
	while #b.Taps > 0 and now - b.Taps[1] > 1 do
		table.remove(b.Taps, 1)
	end
	if #b.Taps >= Config.MaxTapsPerSecond then
		return
	end
	table.insert(b.Taps, now)
	b.Rate += 1 / Config.TapSmoothing
	if b.EndsAt == nil then
		b.EndsAt = now + Config.TimerSeconds
		player:SetAttribute("CrateEndsAt", workspace:GetServerTimeNow() + Config.TimerSeconds)
	end
end

local function step(dt: number)
	local now = os.clock()
	for player, b in boxes do
		local body = b.Body
		if not b.Ready or body == nil then
			continue
		end
		local speed = 0
		local endsAt = b.EndsAt
		if endsAt then
			-- each tap adds 1/TapSmoothing and the rate decays continuously: a steady pace of
			-- N taps a second settles at N, with no steps between taps
			b.Rate *= math.exp(-dt / Config.TapSmoothing)
			speed = b.Rate
			if speed >= Config.Cruise then
				b.Luck += (speed - Config.Cruise) * Config.LuckGain * dt * (1 - Config.LuckTaper * b.Luck)
			else
				b.Luck -= (Config.Cruise - speed) * Config.LuckDrain * dt
			end
			b.Luck = math.clamp(b.Luck, 0, 1)
			if speed > Config.Safe then
				b.Strain += (speed - Config.Safe) * Config.StrainGain * dt
				b.Peak = math.max(b.Peak, b.Strain)
			else
				b.Strain = math.max(b.Peak * Config.StrainKeep, b.Strain - Config.StrainEase * dt)
			end
			if b.Strain >= 1 then
				finish(player, true)
				continue
			end
			if now >= endsAt then
				finish(player, false)
				continue
			end
			player:SetAttribute("CrateLuck", b.Luck)
			player:SetAttribute("CrateStrain", b.Strain)
		end
		-- cracks show the strain; the crate shudders harder the closer it is to bursting
		local stage = math.floor(b.Strain * (CRACK_STAGES + 1))
		for s, parts in b.Cracks do
			for _, p in parts do
				p.Transparency = if s <= stage then 0 else 1
			end
		end
		-- the crate swells with luck, like a jack-in-the-box wound tight
		local want = 1 + BULGE * b.Luck
		local model = b.Model
		if model and math.abs(want - b.Scale) > 0.01 then
			model:ScaleTo(model:GetScale() * want / b.Scale)
			b.Scale = want
		end
		local a = b.Strain * b.Strain * 0.15
		body.CFrame = b.Home
			* CFrame.new(0, (b.Scale - 1) * SIZE / 2, 0)
			* CFrame.new(rng:NextNumber(-a, a), 0, rng:NextNumber(-a, a))
			* CFrame.Angles(rng:NextNumber(-a, a) * 0.5, 0, rng:NextNumber(-a, a) * 0.5)
		b.Spin += dt * speed * 1.6
		local handle = b.Handle
		if handle then
			handle.CFrame = body.CFrame
				* CFrame.new(0, 0, (-SIZE / 2 - 0.4) * b.Scale)
				* CFrame.Angles(0, 0, -b.Spin)
				* CFrame.new(0, 1.2 * b.Scale, 0)
		end
	end
end

function Crate.init()
	Net.listen("CrateTap", tap)
	Players.PlayerRemoving:Connect(function(player)
		local b = boxes[player]
		if b and b.Model then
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
			Greybox.prompt(pod.RedZone, "Whistle for a crate", "Stork Drop", Enum.KeyCode.E)
		prompt.MaxActivationDistance = 10
		prompt.Triggered:Connect(function(player)
			local why = blocked(player, pod)
			if why == nil then
				order(player, pod)
			elseif why ~= "" then
				Net.fireClient("CrateOpened", player, { Message = why })
			end
		end)
	end
	RunService.Heartbeat:Connect(step)
end

return Crate
