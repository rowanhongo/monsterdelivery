--!strict
-- TopBar  (client controller)  GREYBOX (D65, D66)
--
-- OWNS: The sign-style row across the top of the screen (Grow a Garden's SEEDS / GARDEN / SELL
--   shape, in our colours): HOME (your pod, GoHome) on the left, the countdown to the next crate
--   in the middle, DEPLOY (the Route Board room, GoDeploy) on the right. Short single words, so
--   Roblox's auto-translation keeps them readable. A UIScale shrinks the row on small screens.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CrateLineup = require(ReplicatedStorage.Shared.util.CrateLineup)
local Net = require(ReplicatedStorage.Shared.net)
local Palette = require(ReplicatedStorage.Shared.config.Palette)

local player = Players.LocalPlayer
local C = Palette.Core

local ROW_W = 470 -- design width; UIScale fits it to the screen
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
	row.AnchorPoint = Vector2.new(0.5, 0)
	row.Position = UDim2.new(0.5, 0, 0, 14)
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
	local ticket = Instance.new("Frame")
	ticket.LayoutOrder = 2
	ticket.Size = UDim2.fromOffset(190, H)
	ticket.BackgroundColor3 = C.CreamPaper
	edge(ticket, 6, 3)
	ticket.Parent = row
	local cap = Instance.new("TextLabel")
	cap.BackgroundTransparency = 1
	cap.Position = UDim2.fromOffset(0, 3)
	cap.Size = UDim2.new(1, 0, 0, 13)
	cap.Font = Enum.Font.FredokaOne
	cap.TextScaled = true
	cap.Text = "NEXT CRATE"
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

	sign(row, "DEPLOY", C.StampRed, 3).Activated:Connect(function()
		Net.fire("GoDeploy")
	end)

	local function fit()
		local view = workspace.CurrentCamera.ViewportSize
		scale.Scale = math.clamp((view.X - 24) / ROW_W, 0.6, 1)
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	fit()

	local shown = -1
	RunService.Heartbeat:Connect(function()
		local left = math.floor(CrateLineup.secondsLeft(workspace:GetServerTimeNow()))
		if left ~= shown then
			shown = left
			clock.Text = string.format("%d:%02d", left // 60, left % 60)
		end
	end)
end

function TopBar.start() end

return TopBar
