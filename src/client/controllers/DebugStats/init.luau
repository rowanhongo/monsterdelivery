--!strict
-- DebugStats  (client controller)  Skullduggery
--
-- OWNS: a small FPS and ping readout at the top of the screen, for testing (the user,
--   2026-11-25: "at the top now for just testing, can you add like a ping and FPS numbers").
--   It sits in the top bar's free space, just right of Roblox's own buttons, so it never
--   covers the minimap (top right) or the STOP WATCHING bar (top centre).
-- FPS is frames drawn over the last half second; ping is the round trip to the server
--   (Player:GetNetworkPing), in milliseconds. Studio's own server answers in ~0 ms.
-- To take it out: drop "DebugStats" from config/GameMode.controllers.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local UiFont = require(game:GetService("ReplicatedStorage").Shared.util.UiFont)

local EVERY = 0.5 -- seconds between updates
local GAP = 8 -- px from Roblox's buttons

-- Skullduggery's UI palette (docs/skeleton/draft-v2.md decisions block)
local INK_NIGHT = Color3.fromHex("#1E1A33")
local BONE_IVORY = Color3.fromHex("#F4EBD9")
local MUSEUM_GOLD = "#FFC94A"

local DebugStats = {}

function DebugStats.init() end

function DebugStats.start()
	-- (Studio only, the user, 2026-12-19: "FPS should be studio only, so don't show it for when
	-- it's published"; shown live 2026-12-20 to compare phone against PC; Studio only again
	-- 2026-12-21, for the public launch.)
	local LIVE_TOO = false
	if not LIVE_TOO and not RunService:IsStudio() then
		return
	end
	local player = Players.LocalPlayer
	local gui = Instance.new("ScreenGui")
	gui.Name = "DebugStats"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 40

	local pill = Instance.new("TextLabel")
	pill.Name = "Readout"
	pill.AnchorPoint = Vector2.new(0, 0.5)
	pill.AutomaticSize = Enum.AutomaticSize.X
	pill.Size = UDim2.fromOffset(0, 26)
	pill.BackgroundColor3 = INK_NIGHT
	pill.BackgroundTransparency = 0.25
	pill.FontFace = UiFont.BOLD
	pill.TextSize = 13
	pill.TextColor3 = BONE_IVORY
	pill.RichText = true
	pill.Text = ""
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0, 8)
	round.Parent = pill
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 10)
	pad.PaddingRight = UDim.new(0, 10)
	pad.Parent = pill
	pill.Parent = gui

	-- in the top bar's free space, level with Roblox's buttons
	local function place()
		local bar = GuiService.TopbarInset
		if workspace.CurrentCamera.ViewportSize.Y < 500 then
			-- (a phone's bar has no room beside the lobby's countdown: along the bottom)
			pill.AnchorPoint = Vector2.new(0.5, 1)
			pill.Position = UDim2.new(0.5, 0, 1, -4)
			return
		end
		pill.AnchorPoint = Vector2.new(0, 0.5)
		pill.Position = UDim2.fromOffset(bar.Min.X + GAP, bar.Min.Y + bar.Height / 2)
	end
	place()
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(place)
	gui.Parent = player:WaitForChild("PlayerGui")

	local frames, since = 0, os.clock()
	RunService.RenderStepped:Connect(function()
		frames += 1
		local now = os.clock()
		if now - since >= EVERY then
			local fps = frames / (now - since)
			frames, since = 0, now
			local ok, ping = pcall(function()
				return player:GetNetworkPing()
			end)
			local ms = if ok then math.floor(ping * 1000 + 0.5) else 0
			pill.Text = string.format(
				'<font color="%s">FPS</font> %d   <font color="%s">PING</font> %d ms',
				MUSEUM_GOLD,
				math.floor(fps + 0.5),
				MUSEUM_GOLD,
				ms
			)
		end
	end)
end

return DebugStats
