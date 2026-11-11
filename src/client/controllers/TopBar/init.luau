--!strict
-- TopBar  (client controller)  GREYBOX (D65)
--
-- OWNS: The big sign-style buttons across the top of the screen (Grow a Garden's SEEDS / GARDEN
--   / SELL shape, in our colours): HOME takes you straight to your pod (GoHome). More buttons
--   (e.g. the mission room) join this row. Short single words, so they stay readable when Roblox
--   auto-translates them.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.net)
local Palette = require(ReplicatedStorage.Shared.config.Palette)

local player = Players.LocalPlayer
local C = Palette.Core

local TopBar = {}

local function sign(parent: Instance, text: string, colour: Color3, order: number): TextButton
	local b = Instance.new("TextButton")
	b.Name = text
	b.LayoutOrder = order
	b.Size = UDim2.fromOffset(170, 56)
	b.BackgroundColor3 = colour
	b.AutoButtonColor = true
	b.Font = Enum.Font.FredokaOne
	b.TextScaled = true
	b.Text = text
	b.TextColor3 = C.CreamPaper
	b.TextStrokeColor3 = C.InkPlum
	b.TextStrokeTransparency = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = b
	local edge = Instance.new("UIStroke")
	edge.Color = C.InkPlum
	edge.Thickness = 4
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Parent = b
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 8), UDim.new(0, 8)
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 12), UDim.new(0, 12)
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
	row.Position = UDim2.new(0.5, 0, 0, 16)
	row.Size = UDim2.fromOffset(600, 60)
	row.Parent = gui
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.Padding = UDim.new(0, 18)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = row
	sign(row, "HOME", C.PostboxTeal, 1).Activated:Connect(function()
		Net.fire("GoHome")
	end)
end

function TopBar.start() end

return TopBar
