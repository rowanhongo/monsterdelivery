--!strict
-- Night/lights  (client)  Skullduggery
--
-- LIGHTS OUT, the murderer's own switch (the user, 2026-12-24: "The [murderer] can choose to switch
-- off the lights. They have a cooldown period of 20 seconds from when they switch it off"). F, Y on a
-- pad, or the button: bottom middle on a computer, round and over the jump button on a phone, where
-- STAB takes its place in the dark. It says what to press: PRESS F, or TAP beside it on a phone (the user,
-- 2026-12-27: "I don't think it's clear for the [murderers] like what button"), and always its own name.
-- While it's not ready it fills up and counts the seconds; ready, it's red and breathes. services/Night (`lights`) checks everything; only the murderer has it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.config.Night)
local Device = require(ReplicatedStorage.Shared.util.Device)
local Net = require(ReplicatedStorage.Shared.net)
local UiSound = require(ReplicatedStorage.Shared.util.UiSound)
local Input = require(script.Parent.Parent.Input)
local Keys = require(script.Parent.Parent.Parent.ui.Keys)
local Coach = require(script.Parent.coach)
local Paper = require(script.Parent.paper)
local S = require(script.Parent.state)

local Lights = {}

local player = Players.LocalPlayer
local make = Paper.make

local EMPTY = Color3.fromHex("#2A2320")
local FILL = Color3.fromHex("#6E2A2E")

-- `button`'s face `p` (0..1) full: from the foot up when it's round, else from the left
function Lights.face(grad: UIGradient, p: number, round: boolean)
	grad.Rotation = if round then -90 else 0
	if p >= 1 then
		grad.Color = ColorSequence.new(Paper.BLOOD)
	elseif p <= 0.01 then
		grad.Color = ColorSequence.new(EMPTY)
	else
		local k = math.min(p, 0.985)
		grad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, FILL),
			ColorSequenceKeypoint.new(k, FILL),
			ColorSequenceKeypoint.new(k + 0.01, EMPTY),
			ColorSequenceKeypoint.new(1, EMPTY),
		})
	end
end

-- THE BUTTON itself (the tutorial has one too: controllers/Practice), and what draws it: `draw(wait)`,
-- the seconds till it's ready (0: now)
export type Switch = { button: TextButton, draw: (wait: number) -> (), place: () -> () }
function Lights.button(gui: ScreenGui): Switch
	local button = make("TextButton", {
		Name = "LightsOut",
		AutoButtonColor = false,
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Text = "",
	}, gui)
	local corner = make("UICorner", {}, button)
	make("UIStroke", {
		Color = Paper.WHITE,
		Thickness = 2.5,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, button)
	local grad = make("UIGradient", {}, button)
	-- PRESS [F] LIGHTS OUT, in a row
	local row = make("Frame", {
		Name = "Row",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
	}, button)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 10),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, row)
	local pressWord = Paper.words(row, {
		Name = "Press",
		LayoutOrder = 1,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromScale(0, 1),
		FontFace = Paper.LABEL,
		TextSize = 24,
		TextColor3 = Paper.WHITE,
		Text = "PRESS",
	})
	local words = Paper.words(row, {
		Name = "Words",
		LayoutOrder = 3,
		FontFace = Paper.LABEL,
		TextColor3 = Paper.WHITE,
		RichText = true,
	})
	-- a phone's: beside the round button
	local tap = make("Frame", {
		Name = "Tap",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(0, -12, 0.5, 0),
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 34),
		BackgroundColor3 = Paper.PAPER,
		BorderSizePixel = 0,
		Visible = false,
	}, button)
	make("UICorner", { CornerRadius = UDim.new(0, 8) }, tap)
	make("UIStroke", { Color = Paper.INK, Thickness = 2.5 }, tap)
	make("UIPadding", {
		PaddingLeft = UDim.new(0, 12),
		PaddingRight = UDim.new(0, 12),
	}, tap)
	Paper.words(tap, {
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromScale(0, 1),
		FontFace = Paper.LABEL,
		TextSize = 20,
		TextColor3 = Paper.BLOOD,
		Text = "TAP: LIGHTS OUT",
	})
	-- the key to press, on a computer or a pad
	local cap = make("TextLabel", {
		Name = "Key",
		LayoutOrder = 2,
		Size = UDim2.fromOffset(34, 34),
		BackgroundColor3 = Paper.PAPER,
		BorderSizePixel = 0,
		FontFace = Paper.LABEL,
		TextSize = 23,
		TextColor3 = Paper.INK,
	}, row)
	make("UICorner", { CornerRadius = UDim.new(0, 6) }, cap)
	Keys.cap(cap, "F", Enum.KeyCode.ButtonY)
	local size = make("UIScale", {}, button)

	local round = false
	local function place()
		round = Device.prefersTouch()
		if not round then
			corner.CornerRadius = UDim.new(0, 10)
			button.AnchorPoint = Vector2.new(0.5, 1)
			button.Position = UDim2.new(0.5, 0, 1, -26)
			button.Size = UDim2.fromOffset(300, 54)
			words.AutomaticSize = Enum.AutomaticSize.X
			words.Size = UDim2.fromScale(0, 1)
			words.TextSize = 24
			return
		end
		corner.CornerRadius = UDim.new(0.5, 0)
		words.AutomaticSize = Enum.AutomaticSize.None
		words.Size = UDim2.fromScale(1, 1)
		-- (over the jump button, as STAB: Night/hands)
		local touchGui = player.PlayerGui:FindFirstChild("TouchGui")
		local jump = touchGui and touchGui:FindFirstChild("JumpButton", true) :: GuiObject?
		button.AnchorPoint = Vector2.new(0.5, 1)
		button.Size = UDim2.fromOffset(74, 74)
		words.TextSize = 17
		pressWord.Visible = false
		if jump and jump.AbsoluteSize.X > 0 then
			local at = jump.AbsolutePosition - gui.AbsolutePosition
			button.Position = UDim2.fromOffset(at.X + jump.AbsoluteSize.X / 2, at.Y - 8)
		else
			button.Position = UDim2.new(1, -75, 1, -150)
		end
	end

	place()
	button.Destroying:Once(Device.onMode(place))
	local wasReady = true
	local nextAt = 0
	local function draw(wait: number)
		local ready = wait <= 0
		local big = Coach.big()
		size.Scale = S.scale()
			* (if round then 1 / 0.7 * 0.9 elseif big then 1.3 else 1)
			* (
				if ready
					then 1 + (if big and round then 0.09 else 0.04) * math.sin(os.clock() * 5)
					else 1
			)
		tap.Visible = round and ready and big
		if os.clock() < nextAt then
			return
		end
		nextAt = os.clock() + 0.1
		if ready and not wasReady then
			UiSound.play(UiSound.CLICK, 0.9)
		end
		wasReady = ready
		Lights.face(grad, 1 - math.max(wait, 0) / Config.LightsCooldown, round)
		words.Text = if round
			then (if ready
				then "LIGHTS\nOUT"
				else string.format('LIGHTS OUT\n<font size="28">%d</font>', math.ceil(wait)))
			else (if ready
				then "LIGHTS OUT"
				else string.format("LIGHTS OUT IN %d", math.ceil(wait)))
		if round then
			words.TextSize = if ready then 17 else 12
		else
			pressWord.Visible = ready
			cap.TextTransparency = if ready then 0 else 0.4
		end
	end
	draw(0) -- (its words, before it's first seen)
	return { button = button, draw = draw, place = place }
end

function Lights.start()
	local gui = make("ScreenGui", {
		Name = "TourLights",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 7,
		Enabled = false,
	}, player:WaitForChild("PlayerGui"))
	local switch = Lights.button(gui)
	local function up(): boolean
		return S.role == "Murderer"
			and not S.out
			and not S.busy
			and workspace:GetAttribute("NightPhase") == "Night"
			and workspace:GetAttribute("NightStage") == "roam"
	end
	-- (before the server has said when: a whole wait)
	local function left(): number
		local at = tonumber(workspace:GetAttribute("NightLightsAt"))
		return if at then at - S.now() else Config.LightsCooldown
	end
	local sent = 0
	local function press()
		if not up() or left() > 0 or os.clock() - sent < 1 then
			return
		end
		sent = os.clock()
		UiSound.play(UiSound.SWITCH, 1)
		Net.fire("NightLights")
	end
	switch.button.Activated:Connect(press)
	Input.onPressed("LightsOut", press)
	RunService.RenderStepped:Connect(function()
		local on = up()
		if on and not gui.Enabled then
			switch.place()
		end
		gui.Enabled = on
		if on then
			switch.draw(left())
		end
	end)
	S.changed:Connect(function(what: string)
		if what == "layout" then
			switch.place()
		end
	end)
end

return Lights
