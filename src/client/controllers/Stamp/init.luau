--!strict
-- Stamp  (client controller)  GREYBOX (D28)
--
-- OWNS: The grade stamp and Tips shown when a delivery finishes (RunFinished). A big
--   grade letter in its colour (Palette.Grade) thumps in, with the baby, house, time and Tips.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Net = require(ReplicatedStorage.Shared.net)
local Palette = require(ReplicatedStorage.Shared.config.Palette)

local Stamp = {}

local function show(result: any)
	local sg = Instance.new("ScreenGui")
	sg.Name = "Stamp"
	sg.IgnoreGuiInset = true
	local card = Instance.new("Frame")
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.45)
	card.Size = UDim2.fromOffset(340, 300)
	card.BackgroundColor3 = Palette.Core.CreamPaper
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 18)
	local stroke = Instance.new("UIStroke", card)
	stroke.Color, stroke.Thickness = Palette.Core.InkPlum, 4
	local function text(y: number, h: number, s: string, size: number, color: Color3)
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Position, t.Size = UDim2.fromOffset(0, y), UDim2.new(1, 0, 0, h)
		t.Font, t.TextSize, t.TextColor3, t.Text = Enum.Font.FredokaOne, size, color, s
		t.Parent = card
		return t
	end
	text(14, 30, "Delivered " .. tostring(result.Baby) .. "!", 26, Palette.Core.InkPlum)
	text(44, 22, tostring(result.House or ""), 18, Palette.Core.MutedPlum)
	local grade = text(
		70,
		120,
		tostring(result.Grade),
		110,
		(Palette.Grade :: any)[result.Grade] or Palette.Core.InkPlum
	)
	local gs = Instance.new("UIStroke", grade)
	gs.Color, gs.Thickness = Palette.Core.InkPlum, 2.5
	text(
		196,
		26,
		("%.1f s   (target %.0f s)"):format(result.Seconds, result.T),
		20,
		Palette.Core.InkPlum
	)
	text(232, 44, "+" .. tostring(result.Tips) .. " Tips", 34, Palette.Core.TealPressed)
	card.Parent = sg
	sg.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local scale = Instance.new("UIScale", card)
	scale.Scale = 2.2
	TweenService:Create(
		scale,
		TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Scale = 1 }
	):Play()
	task.delay(4.5, function()
		sg:Destroy()
	end)
end

function Stamp.init()
	Net.on("RunFinished", show)
end

function Stamp.start() end

return Stamp
