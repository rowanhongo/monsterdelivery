--!strict
-- Input/touch
--
-- Builds the on-screen buttons that the touch bindings point at, one per action with a
-- Touch entry in definitions.luau. Written fresh: Anime Nexus's touch.luau (1,875 lines)
-- is built around that game's ability bar, mech and HUD layout and was not copied.
--
-- The ScreenGui follows the GUI rules in client/ui/README.md (IgnoreGuiInset, own inset).

local Players = game:GetService("Players")

local Definitions = require(script.Parent.definitions)
local UiFont = require(game:GetService("ReplicatedStorage").Shared.util.UiFont)

local Touch = {}

export type ButtonMap = { [string]: GuiButton }

Touch.SCREEN_NAME = "TouchControls"

function Touch.build(): ButtonMap
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

	local screen = Instance.new("ScreenGui")
	screen.Name = Touch.SCREEN_NAME
	screen.IgnoreGuiInset = true
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 10

	-- IgnoreGuiInset: offsets are measured from the screen's real bottom-right corner.
	-- The top bar inset does not affect bottom-anchored buttons.
	local buttons: ButtonMap = {}
	for _, definition in Definitions.Actions do
		local touch = definition.Touch
		if touch == nil then
			continue
		end
		local button = Instance.new("TextButton")
		button.Name = definition.Name
		button.AnchorPoint = Vector2.new(0.5, 0.5)
		button.Position = UDim2.new(1, -touch.OffsetX, 1, -touch.OffsetY)
		button.Size = UDim2.fromOffset(touch.Size, touch.Size)
		button.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		button.BackgroundTransparency = 0.25
		button.FontFace = UiFont.HEAVY
		button.TextScaled = true
		button.TextColor3 = Color3.fromRGB(40, 30, 20)
		button.Text = touch.Label
		button.AutoButtonColor = true

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = button

		button.Parent = screen
		buttons[definition.Name] = button
	end

	screen.Parent = playerGui
	return buttons
end

function Touch.setVisible(visible: boolean)
	local playerGui = Players.LocalPlayer:FindFirstChild("PlayerGui")
	local screen = playerGui and playerGui:FindFirstChild(Touch.SCREEN_NAME)
	if screen ~= nil then
		(screen :: ScreenGui).Enabled = visible
	end
end

return Touch
