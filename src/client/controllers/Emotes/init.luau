--!strict
-- Emotes  (client controller)  Skullduggery
--
-- ROBLOX'S OWN EMOTE WHEEL, the one every game has (the user, 2026-12-17: "build emote wheel and
-- put on a common key like other roblox games"); services/Emotes fills it with your emotes.
--   * Keyboard: "." opens it, Roblox's own key, as everywhere else.
--   * Controller: D-pad down.
--   * A BUTTON THAT'S ALWAYS THERE (the user, 2026-12-24: "there does need to be a permanent emote
--     button so that people can easily access it"): a round one with a dancing figure, lobby and
--     round alike. On a phone it sits left of the jump button, where Roblox's own guide puts a
--     button used often (create.roblox.com/docs/ui/position-and-size, "Thumb zones"; Murder Mystery
--     2 keeps its Emotes on the bottom edge too); elsewhere in the bottom right corner, with its key.
--     It was a tag at the top right, on phones only, gone whenever the map was up.
-- SHUT WHILE REVOLVERS ARE OUT: in the vote, the shot and the verdict the arm is held on its mark
-- (controllers/Night/hands), so the wheel closes and can't be opened until the verdict is over.
-- Gone too in a task, in a safe, and for a ghost (it floats in a pose of its own, and its DOWN
-- button has that place: Night/ghost).

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local Device = require(ReplicatedStorage.Shared.util.Device)
local Input = require(script.Parent.Input)
local Keys = require(script.Parent.Parent.ui.Keys)
local Paper = require(script.Parent.Night.paper)
local S = require(script.Parent.Night.state)
local UiSound = require(ReplicatedStorage.Shared.util.UiSound)

local Emotes = {}

local player = Players.LocalPlayer
local make = Paper.make

-- the stages with the revolvers out
local HELD = { vote = true, shot = true, verdict = true }
local SIZE = 64 -- px across; on a phone it goes by the jump button's
local BY_JUMP = 0.78 -- of the jump button's size

local function blocked(): boolean
	return player:GetAttribute("InRound") == true
		and HELD[workspace:GetAttribute("NightStage")] == true
end

local function toggle()
	if blocked() then
		return
	end
	GuiService:SetEmotesMenuOpen(not GuiService:GetEmotesMenuOpen())
end

-- a figure mid-dance, in a square 40 units across: a head, and limbs as rounded bars
local function dancer(parent: GuiObject): Frame
	local f = make("Frame", {
		Name = "Dancer",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.38),
		Size = UDim2.fromScale(0.62, 0.62),
		BackgroundTransparency = 1,
	}, parent)
	local function limb(x0: number, y0: number, x1: number, y1: number, thick: number)
		local d = Vector2.new(x1 - x0, y1 - y0)
		local b = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale((x0 + x1) / 80, (y0 + y1) / 80),
			Size = UDim2.fromScale((d.Magnitude + thick) / 40, thick / 40),
			Rotation = math.deg(math.atan2(d.Y, d.X)),
			BackgroundColor3 = Paper.PAPER,
			BorderSizePixel = 0,
		}, f)
		make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, b)
	end
	local head = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.17),
		Size = UDim2.fromScale(0.26, 0.26),
		BackgroundColor3 = Paper.PAPER,
		BorderSizePixel = 0,
	}, f)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, head)
	limb(20, 16, 21, 24, 7) -- the body
	limb(18, 15, 9, 11, 4) -- one arm flung up
	limb(9, 11, 6, 3, 4)
	limb(22, 15, 31, 18, 4) -- the other on its way down
	limb(31, 18, 36, 12, 4)
	limb(20, 25, 13, 31, 4.5) -- a kick
	limb(13, 31, 6, 29, 4.5)
	limb(22, 25, 26, 32, 4.5)
	limb(26, 32, 24, 39, 4.5)
	return f
end

function Emotes.init()
	Input.onPressed("Emotes", toggle)
end

function Emotes.start()
	local gui = make("ScreenGui", {
		Name = "Emotes",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 5,
	}, player:WaitForChild("PlayerGui"))
	local button = make("TextButton", {
		Name = "EmotesButton",
		AnchorPoint = Vector2.new(1, 1),
		Size = UDim2.fromOffset(SIZE, SIZE),
		BackgroundColor3 = Paper.INK,
		BackgroundTransparency = 0.2,
		AutoButtonColor = true,
		Text = "",
		Visible = false,
	}, gui)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, button)
	make("UIStroke", {
		Color = Paper.PAPER,
		Thickness = 2.5,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, button)
	dancer(button)
	Paper.words(button, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.79),
		Size = UDim2.fromScale(0.8, 0.24),
		FontFace = Paper.LABEL,
		TextScaled = true,
		TextColor3 = Paper.PAPER,
		Text = "EMOTE",
	})
	-- the key that does the same
	local key = Paper.words(button, {
		Name = "Key",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.88, 0.12),
		Size = UDim2.fromOffset(22, 22),
		BackgroundTransparency = 0,
		BackgroundColor3 = Paper.PAPER,
		FontFace = Paper.LABEL,
		TextSize = 22,
		TextColor3 = Paper.INK,
		Text = ".",
	})
	make("UICorner", { CornerRadius = UDim.new(0, 4) }, key)
	Keys.cap(key, ".", Enum.KeyCode.DPadDown, 34)
	button.Activated:Connect(function()
		UiSound.play(UiSound.CLICK, 1)
		toggle()
	end)

	-- left of the jump button wherever it is on this screen, else the corner
	local function place()
		local touchGui = player.PlayerGui:FindFirstChild("TouchGui")
		local jump = touchGui and touchGui:FindFirstChild("JumpButton", true) :: GuiObject?
		if Device.mode() == "Touch" and jump and jump.AbsoluteSize.X > 0 then
			local at = jump.AbsolutePosition - gui.AbsolutePosition
			local size = math.max(math.floor(jump.AbsoluteSize.X * BY_JUMP), 44)
			button.Size = UDim2.fromOffset(size, size)
			button.AnchorPoint = Vector2.new(1, 1)
			button.Position = UDim2.fromOffset(at.X - 14, at.Y + jump.AbsoluteSize.Y)
		else
			button.Size = UDim2.fromOffset(SIZE, SIZE)
			button.AnchorPoint = Vector2.new(1, 1)
			button.Position = UDim2.new(1, -18, 1, -18)
		end
	end
	local function refresh()
		local shut = blocked()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.EmotesMenu, not shut)
		if shut and GuiService:GetEmotesMenuOpen() then
			GuiService:SetEmotesMenuOpen(false)
		end
		button.Visible = not shut
			and not S.busy
			and player:GetAttribute("InSafe") == nil
			and player:GetAttribute("Ghost") ~= true
			-- (a phone's result card reaches it; back with the lobby, though the phase is still Over)
			and not (
				S.phone()
				and player:GetAttribute("TourShown") == true
				and workspace:GetAttribute("NightPhase") == "Over"
			)
	end
	place()
	refresh()
	S.changed:Connect(function(what: string)
		if what == "busy" or what == "reset" then
			refresh()
		end
	end)
	Device.onMode(place)
	workspace:GetAttributeChangedSignal("NightStage"):Connect(refresh)
	workspace:GetAttributeChangedSignal("NightPhase"):Connect(refresh)
	for _, a in { "InRound", "InSafe", "Ghost", "TourShown" } do
		player:GetAttributeChangedSignal(a):Connect(refresh)
	end
	-- (Roblox makes its jump button late, and again with each new body or a turned phone)
	task.spawn(function()
		while true do
			place()
			task.wait(1)
		end
	end)
end

return Emotes
