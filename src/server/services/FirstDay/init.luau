--!strict
-- FirstDay  (server service)
--
-- OWNS: your pod's lock, the pod's mail chute (where orders arrive as letters),
--   and the first-day steps, kept on the player attribute FirstDay so the client can show
--   the way (arrows, glows; no walls of text):
--     Unlock  -> walk from the boss to your pod: it is boarded up with a padlock; tap it,
--                the boards fly off with confetti
--   (The day-one colour question was cut 2026-11-18: pods stay one colour; colours may come
--   back later as a reward somewhere else.)
--     Letter  -> tap the ORDERS chute: the order board opens (Orders service); take one
--     Build   -> make the baby at the Baby Workshop bench
--     Baby    -> the storks bring it; pick it up and go deliver (client walks you there)
--     (nil)   -> done after the first delivery (saved as Tutorial.Done)
--   The unlock is saved (profile Base), so a returning player skips what they did.
--
--   The chute is where every player's orders come from (the board), not only on day one;
--   a few letters sit on its tray for the look.
--
--   Studio: player:SetAttribute("DevFirstDay", true) starts the first day over.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local TweenService = game:GetService("TweenService")

local Greybox = require(ReplicatedStorage.Shared.util.Greybox)
local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Net = require(ReplicatedStorage.Shared.net)
local Palette = require(ReplicatedStorage.Shared.config.Palette)
local WorldLayout = require(ReplicatedStorage.Shared.config.WorldLayout)

local Audio = require(script.Parent.Audio) :: any
local Data = require(script.Parent.Data) :: any
local Station = require(script.Parent.Station) :: any

local log = Logger.new("FirstDay")
local C = Palette.Core
local rng = Random.new()

local ENTRY = 7 -- half-width of the pod's front opening (Station)

local FirstDay = {}

type Home = {
	Pod: any,
	Lock: Folder?,
	Padlock: BasePart?,
	Chute: BasePart,
	Tray: BasePart,
}
local homes: { [Player]: Home } = {}

local function notice(player: Player, text: string)
	Net.fireClient("Notice", player, text)
end

local function front(pod: any): CFrame
	local e = WorldLayout.Pods.Size / 2 - 1
	return pod.Frame * CFrame.new(0, 0, -e)
end

local function setStep(player: Player, step: string?)
	player:SetAttribute("FirstDay", step)
	log:info("step", { player = player.UserId, step = step or "done" })
end

-- Boards nailed across the pod's opening, a padlock in the middle, an invisible wall behind.
local function buildLock(home: Home)
	local cf = front(home.Pod)
	local f = Greybox.folder(home.Pod.Folder, "Lock")
	for i, a in { 22, -18, 4 } do
		Greybox.part(
			f,
			"Board",
			cf * CFrame.new(0, 3 + i * 2.6, -0.6) * CFrame.Angles(0, 0, math.rad(a)),
			Vector3.new(ENTRY * 2 + 2, 1.3, 0.4),
			if i % 2 == 0 then C.Walnut else C.ParcelKraft
		)
	end
	Greybox.part(f, "Wall", cf * CFrame.new(0, 6.5, 0), Vector3.new(ENTRY * 2, 13, 1), C.CreamPaper, {
		Transparency = 1,
	})
	local lock = Greybox.part(
		f,
		"Padlock",
		cf * CFrame.new(0, 5, -1.2),
		Vector3.new(2.6, 2.2, 1),
		C.Butter,
		{ Transparency = 1 }
	)
	-- the padlock model (ServerStorage.PodProps.Padlock), welded on so it wobbles with the part
	local model = (ServerStorage:WaitForChild("PodProps"):WaitForChild("Padlock") :: Model):Clone()
	model:ScaleTo(model:GetScale() * 1.1)
	model:PivotTo(lock.CFrame * CFrame.new(0, 0.4, 0))
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			-- not queryable, so it can't block the prompt's line of sight
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = false, false, false, false
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1 = lock, p
			w.Parent = p
		end
	end
	model.Parent = lock
	-- three taps open it: a bar over the lock, in three sections, says LOCKED; each tap fills a
	-- section and counts 1/3, 2/3, 3/3, and the lock jolts
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(150, 30)
	bb.StudsOffset = Vector3.new(0, 4.8, 0)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 40
	bb.Parent = lock
	local bar = Instance.new("Frame")
	bar.Size = UDim2.fromScale(1, 1)
	bar.BackgroundColor3 = C.CreamPaper
	local bc = Instance.new("UICorner")
	bc.CornerRadius = UDim.new(0.5, 0)
	bc.Parent = bar
	local bs = Instance.new("UIStroke")
	bs.Color, bs.Thickness = C.InkPlum, 3
	bs.Parent = bar
	bar.Parent = bb
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = C.Butter
	local fc = Instance.new("UICorner")
	fc.CornerRadius = UDim.new(0.5, 0)
	fc.Parent = fill
	fill.Parent = bar
	for _, x in { 1 / 3, 2 / 3 } do -- the dividers between the three sections
		local div = Instance.new("Frame")
		div.AnchorPoint = Vector2.new(0.5, 0)
		div.Position = UDim2.fromScale(x, 0)
		div.Size = UDim2.new(0, 3, 1, 0)
		div.BackgroundColor3 = C.InkPlum
		div.BorderSizePixel = 0
		div.ZIndex = 2
		div.Parent = bar
	end
	local word = Instance.new("TextLabel")
	word.BackgroundTransparency = 1
	word.Size = UDim2.fromScale(1, 1)
	word.Font = Enum.Font.LuckiestGuy
	word.TextScaled = true
	word.Text = "LOCKED"
	word.TextColor3 = C.InkPlum
	word.ZIndex = 3
	local ws = Instance.new("UIStroke")
	ws.Color, ws.Thickness = C.CreamPaper, 2
	ws.Parent = word
	local wp = Instance.new("UIPadding")
	wp.PaddingTop, wp.PaddingBottom = UDim.new(0.12, 0), UDim.new(0.08, 0)
	wp.Parent = word
	word.Parent = bar
	local taps = 0
	local kick = 0 -- the jolt of the last tap, fading into the excited wobble
	local rest = lock.CFrame
	-- after the first tap the lock never settles: it wobbles, harder with every tap
	local function wobble()
		local t = 0
		while lock.Parent and taps < 3 do
			local dt = task.wait()
			t += dt
			kick *= math.exp(-dt * 5)
			local amp = 4 * taps + kick
			lock.CFrame = rest
				* CFrame.new(0, 0.06 * taps * math.abs(math.sin(t * 14)), 0)
				* CFrame.Angles(0, 0, math.rad(math.sin(t * (14 + taps * 6)) * amp))
		end
	end
	local pr = Greybox.prompt(lock, "Unlock", "")
	pr.HoldDuration = 0
	pr.Triggered:Connect(function(player)
		if homes[player] ~= home then
			return notice(player, "This is someone else's pod")
		end
		taps += 1
		lock:SetAttribute("Taps", taps) -- the bar starts wobbling (PromptStyle)
		word.Text = tostring(taps) .. "/3"
		TweenService:Create(fill, TweenInfo.new(0.15), { Size = UDim2.fromScale(taps / 3, 1) }):Play()
		-- each tap jolts it harder than the last (its sound plays on the client: PromptStyle)
		kick = 12 + taps * 8
		if taps == 1 then
			task.spawn(wobble)
		end
		if taps >= 3 then
			FirstDay.unlock(player)
		end
	end)
	home.Lock, home.Padlock = f, lock
end

-- The mail corner, front-right (D79): the cartoon mail chute, a pedestal table with
-- googly-eyed letters on it, and a red mailbox for looks. Models: ServerStorage.PodProps.
-- "Pipe" and "Tray" are invisible anchors (the tutorial points at Tray; its prompt opens orders).
local PROPS = ServerStorage:WaitForChild("PodProps")
local LETTERS = { "LetterPink", "LetterCream", "LetterGrey", "LetterGreen" }

local function place(f: Instance, name: string, cf: CFrame, scale: number?): Model
	local m = (PROPS:FindFirstChild(name) :: Model):Clone()
	if scale then
		m:ScaleTo(m:GetScale() * scale)
	end
	m:PivotTo(cf)
	m.Parent = f
	return m
end

local function anchor(f: Instance, name: string, cf: CFrame, size: Vector3): BasePart
	local a = Greybox.part(f, name, cf, size, C.InkPlum)
	a.Transparency, a.CanCollide = 1, false
	return a
end

-- The energy stream: from the sky portal, a soft bend down into the chute's pipe, so you can
-- see where the letters come from. Two Beams (a bright core in a wide glow) on one bezier.
local function energy(f: Instance, chute: Model)
	local portal = workspace:FindFirstChild("SkyPortal") :: BasePart?
	local pipe = chute:FindFirstChild("ChutePipe", true) :: BasePart?
	if portal == nil or pipe == nil then
		return
	end
	local top = pipe.Position + Vector3.new(0, pipe.Size.Y / 2 - 0.6, 0)
	local from = portal.Position
	-- bezier handles follow each attachment's X axis: up out of the pipe, down out of the portal
	local a0 = Instance.new("Attachment")
	a0.Parent = pipe
	a0.WorldCFrame = CFrame.fromMatrix(top, Vector3.yAxis, Vector3.zAxis)
	local a1 = Instance.new("Attachment")
	a1.Parent = pipe
	a1.WorldCFrame = CFrame.fromMatrix(from, -Vector3.yAxis, Vector3.zAxis)
	local span = (from - top).Magnitude
	for _, layer in { { W = 9, T = 0.55, Tex = false }, { W = 3.5, T = 0.1, Tex = true } } do
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1 = a0, a1
		b.CurveSize0, b.CurveSize1 = span * 0.55, span * 0.2
		b.Segments = 60
		b.Width0, b.Width1 = layer.W * 0.5, layer.W
		b.FaceCamera = true
		b.LightEmission = 1
		b.Color = ColorSequence.new(Color3.fromHex("#5FE3E0"), Color3.fromHex("#8A5CFF"))
		b.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.03, layer.T),
			NumberSequenceKeypoint.new(0.97, layer.T),
			NumberSequenceKeypoint.new(1, 1),
		})
		if layer.Tex then -- sparkles flowing down the core; the outer glow stays smooth
			b.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			b.TextureMode = Enum.TextureMode.Wrap
			b.TextureLength = 3
			b.TextureSpeed = -1.5
		end
		b.Parent = pipe
	end
end

local function buildChute(pod: any): (BasePart, BasePart)
	local half = WorldLayout.Pods.Size / 2
	local base = pod.Frame * CFrame.new(half - 6, 0, -16) -- front-right corner (D79)
	local f = Greybox.folder(pod.Folder, "MailChute")
	local face = CFrame.Angles(0, math.rad(90), 0) -- slot faces into the pod
	place(f, "MailChute", base * face)
	local pipe = anchor(f, "Pipe", base * CFrame.new(0, 6, 0), Vector3.new(3.3, 12, 3.3))
	local tableAt = base * CFrame.new(-7, 0, 2)
	place(f, "PedestalTable", tableAt)
	local mailbox = place(f, "Mailbox", base * CFrame.new(-7.5, 0, -2.4) * face) -- left of the table
	-- the letters stand on the tabletop, fanned, eyes toward the room
	for i, name in LETTERS do
		local x = (i - 2.5) * 1.5
		place(
			f,
			name,
			tableAt * CFrame.new((i % 2) * 1.2 - 0.6, 3.75, x) * face * CFrame.Angles(0, math.rad((i - 2.5) * 12), 0),
			0.7
		)
	end
	-- the orders come from the red mailbox: its E floats just over the top (it bounces and
	-- glows to call you over: OrderBoard). Still named Tray: the tutorial points at it.
	local tray = anchor(f, "Tray", mailbox:GetPivot() * CFrame.new(0, 7.5, 0), Vector3.new(1.7, 1, 1.7))
	local pr = Greybox.prompt(tray, "Orders", "")
	pr.HoldDuration = 0
	pr.MaxActivationDistance = 10
	pr.Enabled = false -- on while the pod is owned (setUp)
	return pipe, tray
end

function FirstDay.unlock(player: Player)
	local home = homes[player]
	local data = Data.get(player)
	if home == nil or data == nil or data.Base.Unlocked then
		return
	end
	data.Base.Unlocked = true
	player:SetAttribute("BaseUnlocked", true) -- shows HOME and DELIVER (TopBar), lets Warp work
	local lock, pad = home.Lock, home.Padlock
	Audio.cueFor(player, "rbxassetid://2789429656", { Volume = 0.8 }) -- the base opening
	home.Lock, home.Padlock = nil, nil
	if lock then
		-- the boards fly off and the padlock pops
		-- poof: the padlock swells and bursts, then the boards fly
		if pad then
			for _, g in pad:GetChildren() do
				if g:IsA("BillboardGui") then
					g:Destroy()
				end
			end
			for _, m in pad:GetDescendants() do
				if m:IsA("BasePart") then
					TweenService:Create(m, TweenInfo.new(0.18), { Transparency = 1 }):Play()
				end
			end
		end
		for _, p in lock:GetChildren() do
			if p == pad and p:IsA("BasePart") then
				p.CanCollide = false
				TweenService:Create(p, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.In), {
					Size = p.Size * 2.2,
					Transparency = 1,
				}):Play()
			elseif p:IsA("BasePart") then
				p.CanCollide = false
				local away = p.CFrame
					* CFrame.new(rng:NextNumber(-6, 6), rng:NextNumber(4, 10), -rng:NextNumber(8, 14))
					* CFrame.Angles(rng:NextNumber(-2, 2), rng:NextNumber(-2, 2), rng:NextNumber(-2, 2))
				TweenService:Create(p, TweenInfo.new(0.7, Enum.EasingStyle.Quad), {
					CFrame = away,
					Transparency = 1,
				}):Play()
			end
		end
		task.delay(0.8, function()
			lock:Destroy()
		end)
	end
	-- a big burst: three poppers across the opening, then one more a beat later
	local at = front(home.Pod)
	for _, x in { -6, 0, 6 } do
		Net.fireAllClients("Confetti", (at * CFrame.new(x, 4, 2)).Position)
	end
	task.delay(0.35, function()
		Net.fireAllClients("Confetti", (at * CFrame.new(0, 8, 6)).Position)
	end)
	if player:GetAttribute("FirstDay") == "Unlock" then
		setStep(player, "Letter")
	end
end

local function setUp(player: Player)
	local pod
	for _ = 1, 100 do
		pod = Station.pod(player)
		if pod then
			break
		end
		task.wait(0.2)
	end
	local data = Data.get(player)
	if pod == nil or data == nil or player.Parent == nil then
		return
	end
	-- every pod has its mail corner; an owned one gets the portal stream and the ORDERS button
	local chute = pod.Folder:WaitForChild("MailChute")
	local pipe, tray = chute:FindFirstChild("Pipe") :: BasePart, chute:FindFirstChild("Tray") :: BasePart
	energy(chute, chute:FindFirstChild("MailChute") :: Model)
	tray:FindFirstChildOfClass("ProximityPrompt").Enabled = true
	local home: Home = {
		Pod = pod,
		Lock = nil,
		Padlock = nil,
		Chute = pipe,
		Tray = tray,
	}
	homes[player] = home
	player:SetAttribute("BaseUnlocked", data.Base.Unlocked or nil)
	if not data.Base.Unlocked then
		buildLock(home)
	end
	if not data.Base.Unlocked then
		setStep(player, "Unlock")
	elseif not data.Tutorial.Done then
		setStep(player, "Letter")
	end
end

local function tearDown(player: Player)
	local home = homes[player]
	homes[player] = nil
	if home == nil then
		return
	end
	if home.Lock then
		home.Lock:Destroy()
	end
	home.Tray:FindFirstChildOfClass("ProximityPrompt").Enabled = false
	local pipe = home.Pod.Folder.MailChute:FindFirstChild("ChutePipe", true)
	for _, d in pipe:GetChildren() do
		if d:IsA("Beam") or d:IsA("Attachment") then
			d:Destroy()
		end
	end
end

function FirstDay.init() end

function FirstDay.start()
	task.spawn(function()
		while #Station.all() == 0 do
			task.wait(0.1)
		end
		for _, pod in Station.all() do
			buildChute(pod)
		end
	end)
	Data.onLoaded(function(player)
		task.spawn(setUp, player)
	end)
	for _, p in Players:GetPlayers() do
		if Data.isLoaded(p) and homes[p] == nil then
			task.spawn(setUp, p)
		end
	end
	Players.PlayerRemoving:Connect(tearDown)
	local function watch(player: Player)
		player:GetAttributeChangedSignal("State"):Connect(function()
			-- the first delivery ends the first day
			if player:GetAttribute("State") == "Delivered" then
				local data = Data.get(player)
				if data and not data.Tutorial.Done and player:GetAttribute("FirstDay") ~= nil then
					data.Tutorial.Done = true
					setStep(player, nil) -- the tutorial ends here for now (no wheels guide yet)
				end
			end
		end)
		player:GetAttributeChangedSignal("DevFirstDay"):Connect(function()
			if player:GetAttribute("DevFirstDay") then
				player:SetAttribute("DevFirstDay", nil)
				local data = Data.get(player)
				if data then
					data.Base.Unlocked, data.Tutorial.Done = false, false
					player:SetAttribute("HasOrder", nil)
					tearDown(player)
					task.spawn(setUp, player)
				end
			end
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, p in Players:GetPlayers() do
		watch(p)
	end
end

return FirstDay
