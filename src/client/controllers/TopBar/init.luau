--!strict
-- TopBar  (client controller)  GREYBOX (D65, D66)
--
-- OWNS: The sign-style row across the top of the screen (Grow a Garden's SEEDS / GARDEN / SELL
--   shape, in our colours): HOME (your pod, GoHome) on the left, the countdown to the next Server
--   Delivery in the middle (D74; tap it to JOIN while it is open), DELIVER (the Route Board room, GoDeploy) on the right. Short single words, so
--   Roblox's auto-translation keeps them readable. A UIScale shrinks the row on small screens.

local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Net = require(ReplicatedStorage.Shared.net)
local Medals = require(ReplicatedStorage.Shared.config.Medals)
local Palette = require(ReplicatedStorage.Shared.config.Palette)
local Sfx = require(script.Parent.Parent.runner.Sfx) :: any
local Sounds = require(script.Parent.Parent.ui.Sounds)

local player = Players.LocalPlayer
local C = Palette.Core

local ROW_W = 438 -- HOME + ticket + DELIVER; UIScale fits it into the free top-bar space
local H = 42

local TopBar = {}

local function edge(p: GuiObject, radius: number, thickness: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = p
	local s = Instance.new("UIStroke")
	s.Color = C.InkPlum
	s.Thickness = thickness
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = p
end

local function sign(parent: Instance, text: string, colour: Color3, order: number): TextButton
	local b = Instance.new("TextButton")
	b.Name = text
	b.LayoutOrder = order
	b.Size = UDim2.fromOffset(120, H)
	b.BackgroundColor3 = colour
	b.AutoButtonColor = true
	b.Font = Enum.Font.FredokaOne
	b.TextScaled = true
	b.Text = text
	b.TextColor3 = C.CreamPaper
	b.TextStrokeColor3 = C.InkPlum
	b.TextStrokeTransparency = 0
	edge(b, 6, 3)
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 6), UDim.new(0, 6)
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 10), UDim.new(0, 10)
	pad.Parent = b
	b.Parent = parent
	b.Activated:Connect(function()
		Sounds.play("Button")
	end)
	return b
end

function TopBar.init()
	local gui = Instance.new("ScreenGui")
	gui.Name = "TopBar"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.Parent = player:WaitForChild("PlayerGui")
	local row = Instance.new("Frame")
	row.BackgroundTransparency = 1
	row.AnchorPoint = Vector2.new(0.5, 0.5)
	row.Size = UDim2.fromOffset(ROW_W, H + 6)
	row.Parent = gui
	local scale = Instance.new("UIScale")
	scale.Parent = row
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.Padding = UDim.new(0, 14)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = row

	local home = sign(row, "HOME", C.PostboxTeal, 1)
	home.Activated:Connect(function()
		Net.fire("GoHome")
	end)

	-- the next-crate countdown: a cream ticket between the two signs
	local ticket = Instance.new("TextButton")
	ticket.Text = ""
	ticket.AutoButtonColor = true
	ticket.LayoutOrder = 2
	ticket.Size = UDim2.fromOffset(170, H)
	ticket.BackgroundColor3 = C.CreamPaper
	edge(ticket, 6, 3)
	ticket.Parent = row
	local cap = Instance.new("TextLabel")
	cap.BackgroundTransparency = 1
	cap.Position = UDim2.fromOffset(0, 3)
	cap.Size = UDim2.new(1, 0, 0, 13)
	cap.Font = Enum.Font.FredokaOne
	cap.TextScaled = true
	cap.Text = "BABY WAKES IN" -- deliver before the baby wakes up (2026-11-22)
	cap.TextColor3 = C.MutedPlum
	cap.Parent = ticket
	local clock = Instance.new("TextLabel")
	clock.BackgroundTransparency = 1
	clock.Position = UDim2.fromOffset(0, 15)
	clock.Size = UDim2.new(1, 0, 1, -18)
	clock.Font = Enum.Font.FredokaOne
	clock.TextScaled = true
	clock.TextColor3 = C.InkPlum
	clock.Parent = ticket

	-- the run's progress bar, hung under the clock: you (your face) sliding along to the
	-- checkered flag at the goal (Distance / RunGoal, metres, from RouteRun)
	local track = Instance.new("Frame")
	track.AnchorPoint = Vector2.new(0.5, 0)
	track.Position = UDim2.new(0.5, 0, 1, 10)
	track.Size = UDim2.fromOffset(300, 14)
	track.BackgroundColor3 = C.InkPlum
	edge(track, 7, 2)
	track.Parent = ticket
	local fill = Instance.new("Frame")
	fill.BackgroundColor3 = C.PostboxTeal
	fill.Size = UDim2.fromScale(0, 1)
	local fc = Instance.new("UICorner")
	fc.CornerRadius = UDim.new(0, 7)
	fc.Parent = fill
	fill.Parent = track
	local flag = Instance.new("Frame") -- a drawn checkered flag on a pole at the end
	flag.AnchorPoint = Vector2.new(0, 1)
	flag.Position = UDim2.new(1, -2, 1, 4)
	flag.Size = UDim2.fromOffset(4, 36)
	flag.BackgroundColor3 = C.InkPlum
	flag.BorderSizePixel = 0
	flag.Parent = track
	local cloth = Instance.new("Frame")
	cloth.Position = UDim2.fromOffset(4, 0)
	cloth.Size = UDim2.fromOffset(24, 16)
	cloth.BackgroundColor3 = C.CreamPaper
	cloth.BorderColor3 = C.InkPlum
	cloth.BorderSizePixel = 1
	cloth.Parent = flag
	for i = 0, 5 do
		for j = 0, 3 do
			if (i + j) % 2 == 0 then
				local sq = Instance.new("Frame")
				sq.BorderSizePixel = 0
				sq.BackgroundColor3 = C.InkPlum
				sq.Position = UDim2.fromOffset(i * 4, j * 4)
				sq.Size = UDim2.fromOffset(4, 4)
				sq.Parent = cloth
			end
		end
	end
	local me = Instance.new("ImageLabel")
	me.AnchorPoint = Vector2.new(0.5, 0.5)
	me.Position = UDim2.fromScale(0, 0.5)
	me.Size = UDim2.fromOffset(30, 30)
	me.BackgroundColor3 = C.Butter
	me.ZIndex = 3
	local mc = Instance.new("UICorner")
	mc.CornerRadius = UDim.new(0.5, 0)
	mc.Parent = me
	local ms = Instance.new("UIStroke")
	ms.Color = C.InkPlum
	ms.Thickness = 2
	ms.Parent = me
	me.Parent = track
	task.spawn(function()
		local ok, img = pcall(function()
			return Players:GetUserThumbnailAsync(
				player.UserId,
				Enum.ThumbnailType.HeadShot,
				Enum.ThumbnailSize.Size48x48
			)
		end)
		if ok then
			me.Image = img
		end
	end)
	local shownFrac = 0
	RunService.RenderStepped:Connect(function(dt)
		if not ticket.Visible then
			shownFrac = 0
			return
		end
		local goal = (player:GetAttribute("RunGoal") :: number?) or 0
		local d = (player:GetAttribute("Distance") :: number?) or 0
		local f = if goal > 0 then math.clamp(d / goal, 0, 1) else 0
		shownFrac += (f - shownFrac) * math.min(1, dt * 8) -- glide, not jump, between ticks
		fill.Size = UDim2.fromScale(shownFrac, 1)
		me.Position = UDim2.fromScale(shownFrac, 0.5)
	end)

	-- The delivery clock (D78): during a run it counts DOWN from the time allowed; juice cans
	-- add time, bumps take it (RunBonus). At 0 the baby's awake (still deliverable). Ticks speed up near the end.
	local runStart, runEnd = nil :: number?, nil :: number?
	local allowed, bonus, lastTick = 0, 0, -1
	Net.on("RunStarted", function(T, _house, a)
		runStart, runEnd = os.clock(), nil
		allowed, bonus, lastTick = tonumber(a) or (tonumber(T) or 0) * 1.6, 0, -1
	end)
	Net.on("RunBonus", function(b)
		local was = bonus
		bonus = tonumber(b) or bonus
		-- time added: teal; a bump took some (RouteRun RunBump): red
		clock.TextColor3 = if bonus < was then C.StampRed else C.TealPressed
		task.delay(0.4, function()
			clock.TextColor3 = C.InkPlum
		end)
	end)
	Net.on("RunFinished", function()
		runEnd = os.clock()
	end)

	local deliver = sign(row, "DELIVER", C.StampRed, 3)
	-- HOME only once your pod is open (until then there's nowhere to warp). DELIVER first shows
	-- when a baby is waiting for you (a new player can't press it with nothing to deliver); once
	-- seen, or after your first delivery, it stays (out of runs)
	local babyWaiting = false
	local seen = false
	-- DELIVER grows in with a soft overshoot (it used to blink on), and its gap opens smoothly
	local grow = Instance.new("UIScale")
	grow.Parent = deliver
	local function unlocked()
		local on = player:GetAttribute("BaseUnlocked") == true
		-- out on a delivery the top bar is just the clock: no HOME, no DELIVER
		local busy = player:GetAttribute("InRun") == true
		-- HOME only after your first delivery: before that you're always home, and it sat
		-- under the DELIVER arrow (2026-11-22)
		home.Visible = on
			and not busy
			and ((player:GetAttribute("Deliveries") :: number?) or 0) >= 1
		seen = seen or babyWaiting or ((player:GetAttribute("Deliveries") :: number?) or 0) >= 1
		local show = on and seen and not busy
		if show and not deliver.Visible then
			deliver.Visible = true
			deliver.Size = UDim2.fromOffset(0, H)
			grow.Scale = 0.2
			TweenService:Create(deliver, TweenInfo.new(0.35, Enum.EasingStyle.Quad), {
				Size = UDim2.fromOffset(120, H),
			}):Play()
			TweenService:Create(
				grow,
				TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
				{ Scale = 1 }
			):Play()
		elseif not show then
			deliver.Visible = false
		end
	end
	player:GetAttributeChangedSignal("BaseUnlocked"):Connect(unlocked)
	player:GetAttributeChangedSignal("InRun"):Connect(unlocked)
	player:GetAttributeChangedSignal("Deliveries"):Connect(unlocked)
	unlocked()
	-- your pod's mail chute, and the portal stream's Beams on its pipe (FirstDay builds them)
	local function myChute(): (Model?, BasePart?)
		local pods = workspace:FindFirstChild("Pods")
		local pod = pods and pods:FindFirstChild("Pod" .. tostring(player:GetAttribute("Pod")))
		local chute = pod and pod:FindFirstChild("MailChute", true)
		local model = chute and chute:FindFirstChild("MailChute")
		local pipe = chute and chute:FindFirstChild("ChutePipe", true)
		return if model and model:IsA("Model") then model else nil,
			if pipe and pipe:IsA("BasePart") then pipe else nil
	end
	local shaking = false
	local function shake(deg: number)
		local model = myChute()
		if model == nil or shaking then
			return
		end
		shaking = true
		local rest = model:GetPivot()
		task.spawn(function()
			for i = 1, 8 do
				local k = 1 - i / 8
				model:PivotTo(
					rest * CFrame.Angles(0, 0, math.rad(if i % 2 == 0 then deg else -deg) * k)
				)
				task.wait(0.05)
			end
			model:PivotTo(rest)
			shaking = false
		end)
	end
	-- the last 30 s before new orders: every 5 s a bright pulse runs down the portal stream
	-- into the chute (it gives a small shake), so the reset catches your eye before it lands
	local function pulse(final: boolean)
		local _, pipe = myChute()
		local beam = pipe and pipe:FindFirstChildOfClass("Beam")
		if beam == nil or beam.Attachment0 == nil or beam.Attachment1 == nil then
			return
		end
		local a0, a1 = beam.Attachment0 :: Attachment, beam.Attachment1 :: Attachment
		local p0, p3 = a0.WorldPosition, a1.WorldPosition
		local p1 = p0 + a0.WorldAxis * beam.CurveSize0
		local p2 = p3 - a1.WorldAxis * beam.CurveSize1
		local ball = Instance.new("Part")
		ball.Shape = Enum.PartType.Ball
		ball.Size = Vector3.one * (if final then 5 else 3.5)
		ball.Material = Enum.Material.Neon
		ball.Color = Color3.fromHex("#5FE3E0") -- the stream's own colour
		ball.Anchored, ball.CanCollide, ball.CanQuery, ball.CanTouch = true, false, false, false
		ball.CastShadow = false
		local glow = Instance.new("PointLight")
		glow.Color, glow.Range, glow.Brightness = ball.Color, 14, 2
		glow.Parent = ball
		ball.Parent = workspace
		local TRAVEL = 1.1
		local t0 = os.clock()
		local conn
		conn = RunService.RenderStepped:Connect(function()
			local u = math.min(1, (os.clock() - t0) / TRAVEL)
			local t = 1 - u * u -- portal (1) down to the pipe (0), speeding up
			local m = 1 - t
			ball.Position = m * m * m * p0
				+ 3 * m * m * t * p1
				+ 3 * m * t * t * p2
				+ t * t * t * p3
			if u >= 1 then
				conn:Disconnect()
				ball:Destroy()
				if not final then
					shake(2) -- a little knock as it arrives
				end
			end
		end)
	end
	local lastPulse = -1
	RunService.Heartbeat:Connect(function()
		local left = ((workspace:GetAttribute("OrdersEnd") or 0) :: number)
			- workspace:GetServerTimeNow()
		local mark = math.ceil(left / 5) * 5 -- 30, 25 ... 5: the next mark
		if left > 0 and left <= 30.05 and math.abs(left - mark) < 0.1 and mark ~= lastPulse then
			lastPulse = mark
			pulse(false)
		elseif left > 0 and left < 1.15 and lastPulse ~= 0 then
			lastPulse = 0
			pulse(true) -- the big one lands right as the orders turn over
		end
	end)
	-- new orders on the board: no sound (2026-11-22: it went off every few minutes and grated);
	-- the mailbox's hop and glow, and the chute's shake, show it instead
	workspace:GetAttributeChangedSignal("OrdersEnd"):Connect(function()
		lastPulse = -1
		-- and your pod's mail chute gives an excited shake, with a blue flash
		shake(4)
		local _, pipe = myChute()
		if pipe then
			local flash = Instance.new("PointLight")
			flash.Color, flash.Range, flash.Brightness = Color3.fromHex("#5FE3E0"), 22, 4
			flash.Parent = pipe
			TweenService:Create(flash, TweenInfo.new(0.9), { Brightness = 0 }):Play()
			task.delay(1, function()
				flash:Destroy()
			end)
		end
	end)
	deliver.Activated:Connect(function()
		if babyWaiting then -- the storks' baby is in your pod: pick it up and go (D79)
			Net.fire("WorkshopPickup")
		end
		Net.fire("GoDeploy")
	end)
	-- your first baby only: a bouncing arrow beside DELIVER, on its left, points at it (under
	-- it, the Boss's banner hid it; like the HOME arrow)
	local arrow = Instance.new("ImageLabel")
	arrow.Name = "DeliverArrow"
	arrow.BackgroundTransparency = 1
	arrow.AnchorPoint = Vector2.new(1, 0.5)
	arrow.Size = UDim2.fromOffset(56, 56)
	-- the guide's own arrow (same picture and colour as the path arrows), turned to point up
	arrow.Image = "rbxassetid://1053551368"
	arrow.ImageColor3 = Palette.Guide.From
	arrow.Rotation = 270
	arrow.ScaleType = Enum.ScaleType.Fit
	arrow.Visible = false
	arrow.ZIndex = 10
	arrow.Parent = deliver
	Net.on("BabyLanded", function(at)
		babyWaiting = typeof(at) == "Vector3"
		arrow.Visible = babyWaiting and ((player:GetAttribute("Deliveries") :: number?) or 0) < 1
		unlocked()
	end)
	RunService.RenderStepped:Connect(function()
		if arrow.Visible then
			arrow.Position = UDim2.new(0, -6 - math.abs(math.sin(os.clock() * 5)) * 10, 0.5, 0)
		end
	end)

	-- testing readout: FPS and ping, a small plum tag after DEPLOY
	local stats = Instance.new("TextLabel")
	stats.AnchorPoint = Vector2.new(0, 0.5)
	stats.Size = UDim2.fromOffset(78, H)
	stats.BackgroundColor3 = C.InkPlum
	stats.BackgroundTransparency = 0.2
	stats.Font = Enum.Font.FredokaOne
	stats.TextScaled = true
	stats.TextColor3 = C.CreamPaper
	edge(stats, 6, 2)
	local sp = Instance.new("UIPadding")
	sp.PaddingTop, sp.PaddingBottom = UDim.new(0, 5), UDim.new(0, 5)
	sp.PaddingLeft, sp.PaddingRight = UDim.new(0, 4), UDim.new(0, 4)
	sp.Parent = stats
	-- outside the row, so the three signs themselves sit in the middle
	stats.Parent = gui

	-- centred on the SCREEN (PC players expect the middle); only on narrow screens, where the
	-- row would run into Roblox's own buttons (TopbarInset), is it shrunk and nudged right
	local function fit()
		local view = workspace.CurrentCamera.ViewportSize
		local inset = GuiService.TopbarInset
		local leftFree = if inset.Max.X - inset.Min.X >= 100 then inset.Min.X + 8 else 8
		local mid = view.X / 2
		-- widest scale whose left edge clears the Roblox buttons while staying centred
		local s = math.clamp((mid - leftFree) * 2 / ROW_W, 0.45, 1)
		local x = mid
		if s <= 0.45 + 1e-3 then
			x = math.max(mid, leftFree + ROW_W * s / 2)
		end
		scale.Scale = s
		local y = math.max(inset.Max.Y, 0) / 2
		if y < (H + 6) * s / 2 + 6 then
			y = (H + 6) * s / 2 + 8
		end
		row.Position = UDim2.fromOffset(x, y)
		stats.Size = UDim2.fromOffset(78 * s, H * s)
		stats.Position = UDim2.fromOffset(x + (ROW_W / 2 + 14) * s, y)
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(fit)
	fit()

	local frames, since = 0, os.clock()
	RunService.RenderStepped:Connect(function()
		frames += 1
		local now = os.clock()
		if now - since >= 0.5 then
			local ping = math.floor(player:GetNetworkPing() * 1000 + 0.5)
			stats.Text =
				string.format("%d FPS\n%d ms", math.floor(frames / (now - since) + 0.5), ping)
			frames, since = 0, now
		end
	end)

	-- On a delivery (and for a few seconds after) the ticket is the delivery clock.
	local shown = -1
	RunService.Heartbeat:Connect(function()
		local onRun = runStart ~= nil and (runEnd == nil or os.clock() - (runEnd :: number) < 6)
		-- off a run the ticket steps aside: the order board shows when new orders come
		-- (2026-11-22); its spot is kept for a next-goal bar
		ticket.Visible = onRun
		if not onRun then
			return
		end
		local left = allowed + bonus - ((runEnd or os.clock()) - runStart)
		local tenths = math.floor(math.max(0, left) * 10)
		cap.Text = if left > 0 then "BABY WAKES IN" else "BABY'S AWAKE!"
		if tenths ~= shown then
			shown = tenths
			clock.Text = if left > 0 then string.format("%.1f s", tenths / 10) else "0.0 s"
			clock.TextColor3 = if left > 0 and left <= Medals.TickFrom
				then C.StampRed
				else C.InkPlum
		end
		-- ticks: every second over the last TickFrom, twice a second over the last 3
		if runEnd == nil and left > 0 and left <= Medals.TickFrom then
			local beat = if left <= 3 then math.floor(left * 2) else math.floor(left)
			if beat ~= lastTick then
				lastTick = beat
				local snd = Sfx.play("Click")
				if snd then
					snd.PlaybackSpeed = if left <= 3 then 1.5 else 1.1
				end
			end
		end
	end)
end

function TopBar.start() end

return TopBar
