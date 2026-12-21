--!strict
-- RouteBoard  (client controller)  PREVIEW (D80)
--
-- OWNS: The Route Board's island map. "Open map" (F) on the Route Board sign opens it: the
--   island with a winding chain of 12 numbered stops (stop 1 is your first delivery; done ones
--   gold with a star, the next one bouncing, the one after it unlockable with gems, the rest
--   padlocked), "Jungle Town · N% done" on top, and ISLANDS, which zooms out to the three islands.
--   Pressing the next stop PICKS it (PickStop): the map shuts and a "Stop N" tag stays on screen
--   until you LAUNCH! from the tube. The map is the only place a stop is picked.
--
-- STILL SAMPLE: gem prices and the Unlock button (it only pops); only stops 1-3 have houses.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Net = require(ReplicatedStorage.Shared.net)
local Palette = require(ReplicatedStorage.Shared.config.Palette)
local Menu = require(script.Parent.Parent.ui.Menu)
local Sounds = require(script.Parent.Parent.ui.Sounds)

local C = Palette.Core
local POP = TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

local HOUSES = 3 -- stops with a house built (RouteRun's BOARD_HOUSES)
local WingPower = require(ReplicatedStorage.Shared.config.WingPower)
-- where each stop sits on the island (0..1), a path snaking from the beach up to the hill
local STOPS = { -- five, from the beach up to the hill
	Vector2.new(0.16, 0.80),
	Vector2.new(0.42, 0.82),
	Vector2.new(0.74, 0.70),
	Vector2.new(0.56, 0.46),
	Vector2.new(0.32, 0.28),
}
local ISLANDS = {
	{ Name = "Jungle Town", Colour = Palette.Island.town.Ground, Done = "", Open = true },
	{ Name = "River", Colour = Palette.Island.river.Ground, Done = "Locked", Open = false },
	{ Name = "Lava", Colour = Palette.Feedback.Warn, Done = "Locked", Open = false },
}

local RouteBoard = {}

local function edge(p: GuiObject, radius: UDim, thickness: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = radius
	c.Parent = p
	local s = Instance.new("UIStroke")
	s.Color = C.InkPlum
	s.Thickness = thickness
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = p
end

local function label(parent: Instance, t: string, colour: Color3, outline: boolean?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.Text = t
	l.TextColor3 = colour
	if outline then
		local s = Instance.new("UIStroke")
		s.Color, s.Thickness = C.InkPlum, 3
		s.Parent = l
	end
	l.Parent = parent
	return l
end

local function pop(g: GuiObject)
	local u = g:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	u.Scale = 0.8
	u.Parent = g
	TweenService:Create(u, POP, { Scale = 1 }):Play()
end

-- one island blob: a rounded green shape with a sandy rim and a darker hill
local function blob(parent: Instance, colour: Color3): Frame
	local sand = Instance.new("Frame")
	sand.BackgroundColor3 = C.ParcelKraft
	edge(sand, UDim.new(0.45, 0), 4)
	sand.Parent = parent
	local grass = Instance.new("Frame")
	grass.AnchorPoint = Vector2.new(0.5, 0.5)
	grass.Position = UDim2.fromScale(0.5, 0.47)
	grass.Size = UDim2.fromScale(0.9, 0.84)
	grass.BackgroundColor3 = colour
	local gc = Instance.new("UICorner")
	gc.CornerRadius = UDim.new(0.45, 0)
	gc.Parent = grass
	grass.Parent = sand
	local hill = Instance.new("Frame")
	hill.AnchorPoint = Vector2.new(0.5, 0.5)
	hill.Position = UDim2.fromScale(0.5, 0.3)
	hill.Size = UDim2.fromScale(0.42, 0.3)
	hill.BackgroundColor3 = colour:Lerp(C.InkPlum, 0.18)
	local hc = Instance.new("UICorner")
	hc.CornerRadius = UDim.new(0.5, 0)
	hc.Parent = hill
	hill.Parent = grass
	return sand
end

-- the "on to the next stop" trip plays once per stop delivered (not on every open)
local tripShownFor = 0

local function build(gui: ScreenGui, pick: (number) -> ()): () -> ()
	local player = Players.LocalPlayer
	local DONE = math.min((player:GetAttribute("Deliveries") or 0) :: number, #STOPS)
	-- stops open in order with Wing Power (never spent) and gems (server: BuyStop; saved as StopsUnlocked)
	local OPEN = math.min((player:GetAttribute("StopsUnlocked") or 1) :: number, HOUSES)
	local NEXT = OPEN
	local chosen = player:GetAttribute("Stop")
	local pct = math.floor(DONE / #STOPS * 100 + 0.5)
	local shade = Instance.new("TextButton") -- dims the world; tapping it closes the map
	shade.Name = "Shade"
	shade.Text = ""
	shade.AutoButtonColor = false
	shade.Size = UDim2.fromScale(1, 1)
	shade.BackgroundColor3 = C.InkPlum
	shade.BackgroundTransparency = 0.35
	shade.Parent = gui

	local panel = Instance.new("Frame")
	Menu.mark(panel)
	panel.Name = "Map"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.45) -- room under it for the next stop's needs
	panel.Size = UDim2.fromScale(0.8, 0.78)
	panel.BackgroundColor3 = C.PostboxTeal:Lerp(C.InkPlum, 0.35) -- the hologram's sea
	edge(panel, UDim.new(0, 24), 4)
	local ar = Instance.new("UIAspectRatioConstraint")
	ar.AspectRatio = 1.6
	ar.Parent = panel
	panel.Parent = gui
	pop(panel)

	local title = label(panel, "", C.CreamPaper, true)
	title.Position = UDim2.fromScale(0.05, 0.03)
	title.Size = UDim2.fromScale(0.6, 0.1)
	title.TextXAlignment = Enum.TextXAlignment.Left

	local close = Instance.new("TextButton")
	close.Name = "Close"
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -12, 0, 12)
	close.Size = UDim2.fromScale(0.07, 0.11)
	close.BackgroundColor3 = C.StampRed
	close.Font = Enum.Font.FredokaOne
	close.TextScaled = true
	close.Text = "X"
	close.TextColor3 = C.CreamPaper
	edge(close, UDim.new(0.3, 0), 3)
	close.Parent = panel

	local zoom = Instance.new("TextButton")
	zoom.AnchorPoint = Vector2.new(1, 0)
	zoom.Position = UDim2.new(0.92, -12, 0, 12)
	zoom.Size = UDim2.fromScale(0.18, 0.11)
	zoom.BackgroundColor3 = C.Butter
	zoom.Font = Enum.Font.FredokaOne
	zoom.TextScaled = true
	zoom.TextColor3 = C.InkPlum
	edge(zoom, UDim.new(0.3, 0), 3)
	local zp = Instance.new("UIPadding")
	zp.PaddingTop, zp.PaddingBottom = UDim.new(0, 6), UDim.new(0, 6)
	zp.Parent = zoom
	zoom.Parent = panel

	-- the island view, tipped back like a hologram on the table
	local islandView = Instance.new("Frame")
	islandView.BackgroundTransparency = 1
	islandView.Position = UDim2.fromScale(0.06, 0.16)
	islandView.Size = UDim2.fromScale(0.88, 0.8)
	islandView.Parent = panel
	local land = blob(islandView, Palette.Island.town.Ground)
	land.Size = UDim2.fromScale(1, 1)

	-- the trail between stops: little cream dots, gold up to the next stop
	for i = 1, #STOPS - 1 do
		local a, b = STOPS[i], STOPS[i + 1]
		for k = 1, 4 do
			local t = k / 5
			local p = a:Lerp(b, t)
			local d = Instance.new("Frame")
			d.AnchorPoint = Vector2.new(0.5, 0.5)
			d.Position = UDim2.fromScale(p.X, p.Y)
			d.Size = UDim2.fromScale(0.014, 0.022)
			d.BackgroundColor3 = if i < NEXT then C.Butter else C.CreamPaper
			d.BackgroundTransparency = if i < NEXT then 0 else 0.3
			local dc = Instance.new("UICorner")
			dc.CornerRadius = UDim.new(0.5, 0)
			dc.Parent = d
			d.Parent = land
		end
	end

	-- you on the map: your headshot stands on the stop you've picked (it pops there when you
	-- pick one, and walks to the next stop after a delivery)
	local me = Instance.new("ImageLabel")
	me.AnchorPoint = Vector2.new(0.5, 1)
	me.Size = UDim2.fromScale(0.07, 0.11)
	me.BackgroundColor3 = C.Butter
	me.Image = "rbxthumb://type=AvatarHeadShot&id=" .. player.UserId .. "&w=150&h=150"
	me.ZIndex = 6
	me.Visible = false
	edge(me, UDim.new(0.5, 0), 3)
	me.Parent = land
	local function standOn(i: number)
		local at = STOPS[i]
		me.Position = UDim2.fromScale(at.X, at.Y - 0.06)
		me.Visible = true
		pop(me)
	end
	if type(chosen) == "number" and STOPS[chosen] then
		standOn(chosen)
	end
	local bouncing: GuiObject? = nil
	local buys: { [number]: TextButton } = {}
	for i, at in STOPS do
		local done, isNext, buyable = i < OPEN, i == NEXT, i == OPEN + 1 and i <= HOUSES
		local stop = Instance.new("TextButton")
		stop.AnchorPoint = Vector2.new(0.5, 0.5)
		stop.Position = UDim2.fromScale(at.X, at.Y)
		stop.Size = UDim2.fromScale(0.075, 0.12)
		stop.BackgroundColor3 = if done then C.Butter elseif isNext then C.StampRed else C.PaperShade
		stop.Font = Enum.Font.FredokaOne
		stop.TextScaled = true
		stop.Text = if done or isNext then tostring(i) else "🔒"
		stop.TextColor3 = if isNext then C.CreamPaper else C.InkPlum
		stop.ZIndex = 3
		edge(stop, UDim.new(0.5, 0), 3)
		local sp = Instance.new("UIPadding")
		sp.PaddingTop, sp.PaddingBottom = UDim.new(0.18, 0), UDim.new(0.18, 0)
		sp.Parent = stop
		stop.Parent = land
		if done then -- a gold star on stops you've done
			local star = label(stop, "★", C.Butter, true)
			star.AnchorPoint = Vector2.new(0.5, 1)
			star.Position = UDim2.fromScale(0.5, -0.1)
			star.Size = UDim2.fromScale(0.9, 0.7)
			star.ZIndex = 4
		end
		if isNext then
			bouncing = stop
			-- a tag over it: tap to pick it, or that it's the one you've picked
			local tag = label(stop, if chosen == i then "PICKED" else "TAP", C.Butter, true)
			tag.AnchorPoint = Vector2.new(0.5, 1)
			tag.Position = UDim2.fromScale(0.5, -0.15)
			tag.Size = UDim2.fromScale(1.8, 0.6)
			tag.ZIndex = 4
		end
		local buy: TextButton? = nil
		if buyable then -- what it needs, written under it (no tap to find out, 2026-11-22)
			-- what it needs: a bar under the map panel, off the map (a card over the stop hid the
			-- map, 2026-11-22). "STOP 2 NEEDS  WING 0/300  💎 0/200", each green once met.
			local wpHave = (player:GetAttribute("WingPower") or 0) :: number
			local gemHave = (player:GetAttribute("Tips") or 0) :: number
			local wpOk, gemOk = wpHave >= WingPower.Need[i], gemHave >= WingPower.Gems[i]
			local ready = wpOk and gemOk
			buy = Instance.new("TextButton")
			buy.Visible = true
			buy.Text = ""
			buy.AnchorPoint = Vector2.new(0.5, 0)
			buy.Position = UDim2.new(0.5, 0, 1, 10)
			buy.Size = UDim2.fromOffset(560, 50)
			buy.BackgroundColor3 = if ready then Palette.Feedback.Good else C.CreamPaper
			buy.ZIndex = 4
			edge(buy, UDim.new(0, 14), 3)
			local function part(x: number, w: number, txt: string, colour: Color3, outline: boolean)
				local l = label(buy, txt, colour, outline)
				l.Position = UDim2.fromOffset(x, 8)
				l.Size = UDim2.fromOffset(w, 34)
				l.ZIndex = 5
				return l
			end
			local title = part(
				12,
				190,
				if ready then "UNLOCK! TAP" else ("STOP %d NEEDS"):format(i),
				if ready then C.CreamPaper else C.StampRed,
				true
			)
			local good, need = Palette.Feedback.Good, C.InkPlum
			part(
				214,
				160,
				("WING %d/%d"):format(math.min(wpHave, WingPower.Need[i]), WingPower.Need[i]),
				if wpOk and not ready then good else if ready then C.CreamPaper else need,
				false
			)
			part(
				386,
				160,
				("💎 %d/%d"):format(math.min(gemHave, WingPower.Gems[i]), WingPower.Gems[i]),
				if gemOk and not ready then good else if ready then C.CreamPaper else need,
				false
			)
			buy.Parent = panel
			local msg = title
			buys[i] = buy
			buy.Activated:Connect(function()
				Sounds.play("Button")
				pop(buy)
				if ((player:GetAttribute("StopsDone") or 0) :: number) < i - 1 then
					msg.Text = "DELIVER STOP " .. (i - 1) .. " FIRST"
					return
				end
				if ((player:GetAttribute("WingPower") or 0) :: number) < WingPower.Need[i] then
					msg.Text = "TRAIN WING POWER!"
					return
				end
				if ((player:GetAttribute("Tips") or 0) :: number) < WingPower.Gems[i] then
					msg.Text = "NEED MORE 💎"
					return
				end
				Net.fire("BuyStop", i) -- the map redraws when StopsUnlocked changes
			end)
		end
		stop.Activated:Connect(function()
			Sounds.play("Button")
			pop(stop)
			if i <= OPEN then
				standOn(i)
				pick(i)
			elseif buy then
				buy.Visible = true
			end
		end)
	end

	-- just delivered your newest stop and can afford the next: your face hops along the trail
	-- to it, then its unlock price pops up (2026-11-21)
	local doneTo = (player:GetAttribute("StopsDone") or 0) :: number
	local nextBuy = buys[OPEN + 1]
	-- only once you can pay for it: otherwise your face stays on the stop you're at (2026-11-22)
	local canPay = ((player:GetAttribute("WingPower") or 0) :: number)
			>= (WingPower.Need[OPEN + 1] or math.huge)
		and (player:GetAttribute("Tips") or 0) :: number
			>= (WingPower.Gems[OPEN + 1] or math.huge)
	if nextBuy and doneTo >= OPEN and tripShownFor < doneTo and canPay then
		tripShownFor = doneTo
		local a, b = STOPS[OPEN], STOPS[OPEN + 1]
		me.Visible = true
		task.spawn(function()
			local t0 = os.clock()
			local TRIP = 1.6
			while me.Parent do
				local u = math.min(1, (os.clock() - t0) / TRIP)
				local e = u * u * (3 - 2 * u) -- ease in and out
				local p = a:Lerp(b, e)
				local hop = math.abs(math.sin(u * math.pi * 4)) * 0.04 -- four little hops
				me.Position = UDim2.fromScale(p.X, p.Y - 0.06 - hop)
				if u >= 1 then
					break
				end
				RunService.RenderStepped:Wait()
			end
			if nextBuy.Parent then
				Sounds.play("Ui")
				nextBuy.Visible = true
				pop(nextBuy)
			end
		end)
	end

	-- the zoomed-out view: the three islands floating side by side
	local worldView = Instance.new("Frame")
	worldView.BackgroundTransparency = 1
	worldView.Position = UDim2.fromScale(0.04, 0.2)
	worldView.Size = UDim2.fromScale(0.92, 0.74)
	worldView.Visible = false
	worldView.Parent = panel
	local isleButtons: { GuiObject } = {}
	for i, isl in ISLANDS do
		local b = Instance.new("TextButton")
		b.Text = ""
		b.BackgroundTransparency = 1
		b.Position = UDim2.fromScale((i - 1) / 3 + 0.02, if i == 2 then 0.02 else 0.12)
		b.Size = UDim2.fromScale(0.29, 0.7)
		b.Parent = worldView
		local isle = blob(b, if isl.Open then isl.Colour else isl.Colour:Lerp(C.MutedPlum, 0.6))
		isle.Size = UDim2.fromScale(1, 0.75)
		local name = label(b, isl.Name, C.CreamPaper, true)
		name.Position = UDim2.fromScale(0, 0.78)
		name.Size = UDim2.fromScale(1, 0.13)
		local sub =
			label(b, if isl.Open then pct .. "% done" else "🔒 " .. isl.Done, C.Butter, true)
		sub.Position = UDim2.fromScale(0.15, 0.91)
		sub.Size = UDim2.fromScale(0.7, 0.09)
		table.insert(isleButtons, b)
		b.Activated:Connect(function()
			Sounds.play("Button")
			pop(b)
			if isl.Open then
				task.delay(0.15, function()
					zoom.Text = "ISLANDS"
					worldView.Visible, islandView.Visible = false, true
					title.Text = "Jungle Town  ·  " .. pct .. "% done"
					pop(islandView)
				end)
			end
		end)
	end

	local function showIsland(on: boolean)
		islandView.Visible, worldView.Visible = on, not on
		zoom.Text = if on then "ISLANDS" else "BACK"
		title.Text = if on then "Jungle Town  ·  " .. pct .. "% done" else "Pick an island"
		pop(if on then islandView else worldView)
	end
	showIsland(true)
	zoom.Activated:Connect(function()
		Sounds.play("Button")
		showIsland(not islandView.Visible)
	end)

	local t0 = os.clock()
	local beat = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		if bouncing then -- the next stop hops, calling you
			local at = STOPS[NEXT]
			bouncing.Position = UDim2.fromScale(at.X, at.Y - math.abs(math.sin(t * 4)) * 0.025)
		end
		for i, b in isleButtons do -- islands bob, out of step with each other
			b.Rotation = math.sin(t * 1.2 + i) * 1.5
		end
	end)
	local function shut()
		beat:Disconnect()
		shade:Destroy()
		panel:Destroy()
	end
	return shut
end

function RouteBoard.init() end

function RouteBoard.start()
	local player = Players.LocalPlayer
	local gui = Instance.new("ScreenGui")
	gui.Name = "RouteMap"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 20
	gui.Parent = player:WaitForChild("PlayerGui")

	-- the stop you picked, under the top bar until you launch
	local tag = label(gui, "", C.CreamPaper, true)
	tag.AnchorPoint = Vector2.new(0.5, 0)
	tag.Position = UDim2.new(0.5, 0, 0, 70)
	tag.Size = UDim2.fromOffset(420, 34)
	tag.BackgroundColor3 = C.StampRed
	tag.BackgroundTransparency = 0
	edge(tag, UDim.new(0, 10), 3)
	local tp = Instance.new("UIPadding")
	tp.PaddingTop, tp.PaddingBottom = UDim.new(0, 4), UDim.new(0, 4)
	tp.Parent = tag
	local function showTag()
		local stop = player:GetAttribute("Stop")
		tag.Visible = stop ~= nil and player:GetAttribute("InRun") ~= true
		if tag.Visible then
			tag.Text = "Stop " .. tostring(stop) .. " picked!  Walk to the launch tube"
			pop(tag)
		end
	end
	player:GetAttributeChangedSignal("Stop"):Connect(showTag)
	player:GetAttributeChangedSignal("InRun"):Connect(showTag)
	showTag()

	local shut: (() -> ())? = nil
	local function pick(stop: number)
		Net.fire("PickStop", stop)
		task.delay(0.3, function()
			if shut then
				shut()
			end
			if player:GetAttribute("Stop") ~= stop then -- the server said no: no baby in hand
				tag.Visible = true
				tag.Text = "Pick up your baby first!"
				pop(tag)
				task.delay(2, showTag)
			end
		end)
	end
	local function open()
		if shut then
			return
		end
		Sounds.play("Ui")
		local close = build(gui, pick)
		shut = function()
			close()
			shut = nil
		end
		local panel = gui:FindFirstChild("Map") :: Frame
		local x = panel:FindFirstChild("Close") :: TextButton
		x.Activated:Connect(function()
			Sounds.play("Button")
			if shut then
				shut()
			end
		end);
		(gui:FindFirstChild("Shade") :: TextButton).Activated:Connect(function()
			if shut then
				shut()
			end
		end)
	end

	-- DELIVER put you at the board: the map opens on its own
	Net.on("OpenRouteMap", function()
		task.wait(0.3) -- after the warp lands
		open()
	end)

	-- a stop bought: redraw the open map so it shows as open
	player:GetAttributeChangedSignal("StopsUnlocked"):Connect(function()
		if shut then
			shut()
			Sounds.play("Restock")
			open()
		end
	end)

	-- the map's own prompt on the ROUTE BOARD sign (made here: it only opens your screen)
	task.spawn(function()
		local sign: Instance? = nil
		while sign == nil do
			for _, d in workspace:GetDescendants() do
				if d.Name == "RouteBoard" and d:IsA("BasePart") then
					sign = d
					break
				end
			end
			if sign == nil then
				task.wait(2)
			end
		end
		local pr = Instance.new("ProximityPrompt")
		pr.ActionText = "Open map"
		pr.ObjectText = ""
		pr.MaxActivationDistance = 14
		pr.RequiresLineOfSight = false
		-- always shown, or the house pads' prompts beside it hide it (E like every prompt)
		pr.Exclusivity = Enum.ProximityPromptExclusivity.AlwaysShow
		pr.Parent = sign
		pr.Triggered:Connect(open)
	end)
end

return RouteBoard
