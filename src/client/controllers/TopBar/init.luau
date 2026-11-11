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

local WorkshopConfig = require(ReplicatedStorage.Shared.config.Workshop)
local Tutorial = require(script.Parent.Tutorial) :: any
local Workshop = require(script.Parent.Workshop) :: any
local Net = require(ReplicatedStorage.Shared.net)
local Palette = require(ReplicatedStorage.Shared.config.Palette)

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

	sign(row, "HOME", C.PostboxTeal, 1).Activated:Connect(function()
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
	cap.Text = "SERVER DELIVERY"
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

	-- Tapping it while it counts down: the first time, the Boss explains it (D76)
	local explained = false
	ticket.Activated:Connect(function()
		if Workshop.phase() == "Join" then
			Workshop.join()
		elseif not explained then
			explained = true
			Tutorial.tip(
				"That's the Server Delivery! When the timer hits zero, everyone here can join. "
					.. "Tap JOIN, build a baby for the same family, vote for the best one, then race to deliver it!",
				9
			)
		end
	end)

	sign(row, "DELIVER", C.StampRed, 3).Activated:Connect(function()
		Net.fire("GoDeploy")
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

	local shown = -1
	RunService.Heartbeat:Connect(function()
		local now = workspace:GetServerTimeNow()
		local phase = Workshop.phase()
		local every = WorkshopConfig.Event.Every
		local nextAt = workspace:GetAttribute("NextServerDelivery")
		local left = if type(nextAt) == "number"
			then math.max(0, math.floor(nextAt - now))
			else math.floor(every - now % every)
		if phase == "Join" then
			clock.Text = "TAP TO JOIN!"
			shown = -1
		elseif phase ~= "Idle" then
			clock.Text = "ON NOW!"
			shown = -1
		elseif left ~= shown then
			shown = left
			clock.Text = string.format("%d:%02d", left // 60, left % 60)
		end
	end)
end

function TopBar.start() end

return TopBar
