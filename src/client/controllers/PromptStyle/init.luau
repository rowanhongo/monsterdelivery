--!strict
-- PromptStyle  (client controller)
--
-- OWNS: how every ProximityPrompt looks, in the game's own colours instead of Roblox's grey
--   box: a see-through grey pill with white words, a butter key circle with a big white E (a
--   tap hand on phones, the button glyph on a gamepad), all in Fredoka. Every prompt is E. It pops in, and the key chip
--   fills while a hold prompt is held. Phones and mouse can tap the pill itself.
--
-- Each prompt is switched to Style = Custom on this client only (the server never sees it).

local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")

local Palette = require(ReplicatedStorage.Shared.config.Palette)
local Sounds = require(script.Parent.Parent.ui.Sounds)

local C = Palette.Core
local POP = TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

local PromptStyle = {}

local function keyText(prompt: ProximityPrompt, input: Enum.ProximityPromptInputType): string
	if input == Enum.ProximityPromptInputType.Touch then
		return "TAP"
	elseif input == Enum.ProximityPromptInputType.Gamepad then
		local s = UserInputService:GetStringForKeyCode(prompt.GamepadKeyCode)
		return if s ~= "" then s else "A"
	end
	local s = UserInputService:GetStringForKeyCode(prompt.KeyboardKeyCode)
	return if s ~= "" then s else prompt.KeyboardKeyCode.Name
end

local function stroke(p: GuiObject, thickness: number)
	local s = Instance.new("UIStroke")
	s.Color = C.InkPlum
	s.Thickness = thickness
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = p
end

local function corner(p: GuiObject, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = p
end

local function build(prompt: ProximityPrompt, input: Enum.ProximityPromptInputType, gui: ScreenGui)
	-- talking to storks: just the yellow key, no pill or words (2026-11-17)
	-- (and the nest's wordless nap E)
	-- (and the padlock: its bar says LOCKED and counts the taps, FirstDay)
	local keyOnly = prompt.ActionText == "Talk"
		or prompt.Name == "NapPrompt"
		or prompt.ActionText == "Unlock"
	local bb = Instance.new("BillboardGui")
	bb.Name = "Prompt"
	bb.AlwaysOnTop = true
	bb.Size = UDim2.fromOffset(190, 52)
	-- UIOffset is screen pixels (negative Y = up); SizeOffset is billboard sizes (positive Y = up)
	bb.SizeOffset = Vector2.new(prompt.UIOffset.X / 190, -prompt.UIOffset.Y / 52)
	bb.Active = true
	bb.Adornee = prompt.Parent
	bb.Parent = gui

	local pill = Instance.new("TextButton")
	pill.AutoButtonColor = false
	pill.Text = ""
	pill.AnchorPoint = Vector2.new(0.5, 0.5)
	pill.Position = UDim2.fromScale(0.5, 0.5)
	pill.Size = UDim2.fromScale(1, 1)
	pill.BackgroundColor3 = Palette.Prompt.Back
	pill.BackgroundTransparency = 0.35
	corner(pill, 26)
	pill.Parent = bb
	if keyOnly then
		bb.Size = UDim2.fromOffset(52, 52)
		pill.BackgroundTransparency = 1
	end
	-- the mailbox's Orders sign is small, so it sits over the mailbox without covering it;
	-- a stork's G is small too, so it doesn't jump out at you as one walks by
	local full = if prompt.ActionText == "Orders" or prompt.ActionText == "Talk" then 0.6 else 1
	local scale = Instance.new("UIScale")
	scale.Scale = 0.4 * full
	scale.Parent = pill

	local key = Instance.new("Frame")
	key.Position = UDim2.fromOffset(6, 6)
	key.Size = UDim2.fromOffset(40, 40)
	key.BackgroundColor3 = C.Butter
	key.ClipsDescendants = true
	corner(key, 12)
	stroke(key, 2)
	key.Parent = pill
	if not keyOnly then
		-- in a pill the key fills its round left end: a circle the pill's height, so its left
		-- half follows the pill's curve and its right half curves round toward the word
		key.Position = UDim2.fromOffset(0, 0)
		key.Size = UDim2.fromOffset(52, 52);
		(key:FindFirstChildOfClass("UICorner") :: UICorner).CornerRadius = UDim.new(0.5, 0)
	end
	local fill = Instance.new("Frame") -- hold progress
	fill.AnchorPoint = Vector2.new(0, 1)
	fill.Position = UDim2.fromScale(0, 1)
	fill.Size = UDim2.fromScale(1, 0)
	fill.BorderSizePixel = 0
	fill.BackgroundColor3 = C.PostboxTeal
	fill.Parent = key
	if not keyOnly then -- ClipsDescendants clips square, so the fill rounds itself
		corner(fill, 26)
	end
	local keyLabel = Instance.new("TextLabel")
	keyLabel.BackgroundTransparency = 1
	keyLabel.Size = UDim2.fromScale(1, 1)
	keyLabel.Font = Enum.Font.FredokaOne
	keyLabel.TextScaled = true
	keyLabel.TextColor3 = Palette.Prompt.Text
	keyLabel.TextStrokeColor3 = C.InkPlum
	keyLabel.TextStrokeTransparency = 0
	keyLabel.Text = keyText(prompt, input)
	keyLabel.ZIndex = 2
	keyLabel.Parent = key
	local kp = Instance.new("UIPadding")
	-- in a pill the letter is sized to match the word beside it
	local pad = if keyOnly then 5 else 7
	kp.PaddingTop, kp.PaddingBottom = UDim.new(0, pad), UDim.new(0, pad)
	kp.PaddingLeft, kp.PaddingRight = UDim.new(0, pad - 3), UDim.new(0, pad - 3)
	kp.Parent = keyLabel

	local action = Instance.new("TextLabel")
	action.BackgroundTransparency = 1
	action.Position = UDim2.fromOffset(60, 8)
	action.Size = UDim2.new(1, -72, 1, -16)
	action.Font = Enum.Font.FredokaOne
	action.TextScaled = true
	action.TextXAlignment = Enum.TextXAlignment.Left
	action.TextColor3 = Palette.Prompt.Text
	action.Parent = pill
	action.Visible = not keyOnly

	local function refresh()
		action.Text = if prompt.ObjectText ~= ""
			then prompt.ActionText .. "  ·  " .. prompt.ObjectText
			else prompt.ActionText
	end
	refresh()
	local conns = {
		prompt:GetPropertyChangedSignal("ActionText"):Connect(refresh),
		prompt:GetPropertyChangedSignal("ObjectText"):Connect(refresh),
	}

	local holdTween: Tween? = nil
	table.insert(
		conns,
		prompt.PromptButtonHoldBegan:Connect(function()
			if prompt.HoldDuration > 0 then
				holdTween = TweenService:Create(fill, TweenInfo.new(prompt.HoldDuration), {
					Size = UDim2.fromScale(1, 1),
				});
				(holdTween :: Tween):Play()
			end
		end)
	)
	table.insert(
		conns,
		prompt.PromptButtonHoldEnded:Connect(function()
			if holdTween then
				holdTween:Cancel()
			end
			fill.Size = UDim2.fromScale(1, 0)
		end)
	)
	table.insert(
		conns,
		prompt.Triggered:Connect(function()
			scale.Scale = 0.85 * full
			TweenService:Create(scale, POP, { Scale = full }):Play()
		end)
	)

	-- tapping or clicking the pill works the prompt too
	if input == Enum.ProximityPromptInputType.Touch or prompt.ClickablePrompt then
		pill.InputBegan:Connect(function(io)
			if
				io.UserInputType == Enum.UserInputType.Touch
				or io.UserInputType == Enum.UserInputType.MouseButton1
			then
				prompt:InputHoldBegin()
			end
		end)
		pill.InputEnded:Connect(function(io)
			if
				io.UserInputType == Enum.UserInputType.Touch
				or io.UserInputType == Enum.UserInputType.MouseButton1
			then
				prompt:InputHoldEnd()
			end
		end)
	end

	TweenService:Create(scale, POP, { Scale = full }):Play()
	-- a padlock's E wobbles side to side, asking to be pressed
	-- and so does the tap bar floating over the lock (FirstDay), harder
	if prompt.ActionText == "Unlock" then
		local t0 = os.clock()
		local lockBar = prompt.Parent and prompt.Parent:FindFirstChildOfClass("BillboardGui")
		local tapBar = lockBar and lockBar:FindFirstChildOfClass("Frame")
		table.insert(
			conns,
			RunService.RenderStepped:Connect(function()
				local t = (os.clock() - t0) % 1.6
				local w = if t < 0.5 then math.sin(t / 0.5 * math.pi * 3) * (1 - t / 0.5) else 0
				key.Rotation = w * 12
				-- the bar only comes alive once you've started tapping
				if tapBar and (prompt.Parent :: Instance):GetAttribute("Taps") then
					tapBar.Rotation = w * 16
					tapBar.Position = UDim2.fromOffset(0, math.sin(os.clock() * 5) * 8)
				end
			end)
		)
	end
	return function()
		for _, c in conns do
			c:Disconnect()
		end
		bb:Destroy()
	end
end

local function adopt(d: Instance)
	if d:IsA("ProximityPrompt") then
		d.Style = Enum.ProximityPromptStyle.Custom
	end
end

function PromptStyle.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Prompts"
	gui.ResetOnSpawn = false
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	for _, d in workspace:GetDescendants() do
		adopt(d)
	end
	workspace.DescendantAdded:Connect(adopt)
	-- the padlock's taps are heard here, on the press, not after a trip to the server; each
	-- one a step higher (one Sound per tap, so fast taps all play). Listened for once, not per
	-- popup, so a popup being rebuilt mid-tapping can't drop one.
	local taps: { [ProximityPrompt]: number } = {}
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		if prompt.ActionText == "Unlock" then
			if taps[prompt] == nil then
				prompt.Destroying:Once(function()
					taps[prompt] = nil
				end)
			end
			taps[prompt] = (taps[prompt] or 0) + 1
			Sounds.play("Tap", 0.8 + math.min(taps[prompt] :: number, 3) * 0.25)
		end
	end)
	ProximityPromptService.PromptShown:Connect(function(prompt, input)
		if prompt.Style ~= Enum.ProximityPromptStyle.Custom then
			return
		end
		local cleanup = build(prompt, input, gui)
		prompt.PromptHidden:Once(cleanup)
	end)
end

return PromptStyle
