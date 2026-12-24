--!strict
-- Emotes  (client controller)  Skullduggery
--
-- ROBLOX'S OWN EMOTE WHEEL, the one every game has (the user, 2026-12-17: "build emote wheel and
-- put on a common key like other roblox games"); services/Emotes fills it with your emotes.
--   * Keyboard: "." opens it, Roblox's own key, as everywhere else.
--   * Controller: D-pad down (the other three are taken: the map, the scream, invisible).
--   * Phone: an EMOTES tag at the top right (Roblox's own button sits in its menu, out of sight).
-- SHUT WHILE REVOLVERS ARE OUT: in the vote, the shot and the verdict the arm is held on its mark
-- (controllers/Night/hands), so the wheel closes and can't be opened until the verdict is over.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Input = require(script.Parent.Input)
local Paper = require(script.Parent.Night.paper)
local UiSound = require(ReplicatedStorage.Shared.util.UiSound)

local Emotes = {}

local player = Players.LocalPlayer

-- the stages with the revolvers out, and the ring before them
local HELD = { vote = true, shot = true, verdict = true }
local MAP_UP = { roam = true, flicker = true, blackout = true }

local function blocked(): boolean
	return player:GetAttribute("InRound") == true
		and HELD[workspace:GetAttribute("NightStage")] == true
end

local function make(class: string, props: { [string]: any }, parent: Instance?): any
	local i = Instance.new(class)
	for k, v in props do
		(i :: any)[k] = v
	end
	if parent then
		i.Parent = parent
	end
	return i
end

local function toggle()
	if blocked() then
		return
	end
	GuiService:SetEmotesMenuOpen(not GuiService:GetEmotesMenuOpen())
end

function Emotes.init()
	Input.onPressed("Emotes", toggle)
end

function Emotes.start()
	local gui = make("ScreenGui", {
		Name = "Emotes",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
		DisplayOrder = 5,
	}, player:WaitForChild("PlayerGui"))
	local tag = make("TextButton", {
		Name = "EmotesButton",
		AnchorPoint = Vector2.new(1, 0),
		Size = UDim2.fromOffset(104, 40),
		BackgroundColor3 = Paper.PAPER,
		AutoButtonColor = false,
		FontFace = Paper.LABEL,
		Text = "EMOTES",
		TextColor3 = Paper.INK,
		TextSize = 22,
		Visible = false,
	}, gui)
	make("UICorner", { CornerRadius = UDim.new(0, 8) }, tag)
	make("UIStroke", {
		Color = Paper.INK,
		Thickness = 3,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, tag)
	tag.Activated:Connect(function()
		UiSound.play(UiSound.CLICK, 1)
		toggle()
	end)

	local function place()
		tag.Position = UDim2.new(1, -14, 0, GuiService.TopbarInset.Height + 12)
	end
	local function refresh()
		local shut = blocked()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.EmotesMenu, not shut)
		if shut and GuiService:GetEmotesMenuOpen() then
			GuiService:SetEmotesMenuOpen(false)
		end
		-- (while the minimap has that corner, Night/map, there's no room for it)
		tag.Visible = not shut
			and UserInputService.PreferredInput == Enum.PreferredInput.Touch
			and not (
				player:GetAttribute("InRound") == true
				and MAP_UP[workspace:GetAttribute("NightStage")] == true
			)
	end
	place()
	refresh()
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(place)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refresh)
	workspace:GetAttributeChangedSignal("NightStage"):Connect(refresh)
	player:GetAttributeChangedSignal("InRound"):Connect(refresh)
end

return Emotes
