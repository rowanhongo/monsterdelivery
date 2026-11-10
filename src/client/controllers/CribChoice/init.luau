--!strict
-- CribChoice  (client controller)  GREYBOX (D54)
--
-- OWNS: The little panel that opens when you click a baby in your crib (CribOffer): DELIVER
--   picks it up (CribDeliver), SEND TO BABY INC pays double its delivery Tips to have it taken
--   away (CribSend), with how many sends are left this 15 minutes. The server checks everything.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.net)
local Palette = require(ReplicatedStorage.Shared.config.Palette)

local player = Players.LocalPlayer
local C = Palette.Core

local CribChoice = {}

local panel: Frame
local title: TextLabel
local sendButton: TextButton
local leftLabel: TextLabel
local current: number? = nil

local function dress(p: GuiObject, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = p
	local s = Instance.new("UIStroke")
	s.Color = C.InkPlum
	s.Thickness = 3
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = p
end

local function text(parent: Instance, cls: string, t: string, color: Color3): any
	local l = Instance.new(cls) :: any
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.Text = t
	l.TextColor3 = color
	l.Parent = parent
	return l
end

local function close()
	panel.Visible = false
	current = nil
end

local function build()
	local gui = Instance.new("ScreenGui")
	gui.Name = "CribChoice"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.Parent = player:WaitForChild("PlayerGui")
	panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.55)
	panel.Size = UDim2.fromOffset(380, 250)
	panel.BackgroundColor3 = C.CreamPaper
	panel.Visible = false
	dress(panel, 18)
	panel.Parent = gui
	title = text(panel, "TextLabel", "", C.InkPlum)
	title.BackgroundTransparency = 1
	title.Position = UDim2.fromOffset(20, 12)
	title.Size = UDim2.new(1, -80, 0, 40)
	title.TextXAlignment = Enum.TextXAlignment.Left
	local x = text(panel, "TextButton", "X", C.CreamPaper)
	x.BackgroundColor3 = C.StampRed
	x.Position = UDim2.new(1, -54, 0, 12)
	x.Size = UDim2.fromOffset(40, 40)
	dress(x, 10)
	x.Activated:Connect(close)
	local deliver = text(panel, "TextButton", "DELIVER", C.CreamPaper)
	deliver.BackgroundColor3 = C.PostboxTeal
	deliver.Position = UDim2.fromOffset(20, 64)
	deliver.Size = UDim2.new(1, -40, 0, 60)
	dress(deliver, 14)
	deliver.Activated:Connect(function()
		if current then
			Net.fire("CribDeliver", current)
		end
		close()
	end)
	sendButton = text(panel, "TextButton", "", C.InkPlum)
	sendButton.BackgroundColor3 = C.PaperShade
	sendButton.Position = UDim2.fromOffset(20, 134)
	sendButton.Size = UDim2.new(1, -40, 0, 60)
	dress(sendButton, 14)
	sendButton.Activated:Connect(function()
		if current then
			Net.fire("CribSend", current)
		end
		close()
	end)
	leftLabel = text(panel, "TextLabel", "", C.MutedPlum)
	leftLabel.BackgroundTransparency = 1
	leftLabel.Position = UDim2.new(0, 20, 1, -46)
	leftLabel.Size = UDim2.new(1, -40, 0, 26)
end

local function open(baby: any)
	if typeof(baby) ~= "table" or typeof(baby.Id) ~= "number" then
		return
	end
	current = baby.Id
	title.Text = tostring(baby.Name) .. "  ·  " .. tostring(baby.Rarity)
	sendButton.Text = if baby.Cost == 0
		then "SEND TO BABY INC  (FREE)"
		else "SEND TO BABY INC  -" .. tostring(baby.Cost) .. " Tips"
	leftLabel.Text = string.format(
		"Delivery pays %s Tips   ·   %d/%d sends left",
		tostring(baby.Tips),
		baby.SendsLeft,
		baby.SendsMax
	)
	panel.Visible = true
end

function CribChoice.init()
	build()
	Net.on("CribOffer", open)
end

function CribChoice.start() end

return CribChoice
