--!strict
-- Hud  (client controller)
--
-- OWNS: The always-on HUD. GREYBOX (D28): the Tips balance, top left, from the player's
--   "Tips" attribute (Session). Days Worked and the screen buttons come later.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Palette = require(ReplicatedStorage.Shared.config.Palette)

local Hud = {}

function Hud.init() end

function Hud.start()
	local player = Players.LocalPlayer
	local sg = Instance.new("ScreenGui")
	sg.Name = "Hud"
	sg.IgnoreGuiInset = true
	sg.ResetOnSpawn = false
	local pill = Instance.new("Frame")
	pill.Position = UDim2.fromOffset(16, 132)
	pill.Size = UDim2.fromOffset(170, 46)
	pill.BackgroundColor3 = Palette.Core.Butter
	Instance.new("UICorner", pill).CornerRadius = UDim.new(1, 0)
	local stroke = Instance.new("UIStroke", pill)
	stroke.Color, stroke.Thickness = Palette.Core.InkPlum, 3
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Enum.Font.FredokaOne
	t.TextSize = 26
	t.TextColor3 = Palette.Core.InkPlum
	t.Parent = pill
	pill.Parent = sg
	sg.Parent = player:WaitForChild("PlayerGui")
	local function show()
		t.Text = tostring(player:GetAttribute("Tips") or 0) .. " Tips"
	end
	player:GetAttributeChangedSignal("Tips"):Connect(show)
	show()
end

return Hud
