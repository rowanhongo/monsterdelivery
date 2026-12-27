--!strict
-- Controls  (client controller)  Skullduggery
--
-- FOR A CONTROLLER ONLY (the user, 2026-12-25: "maybe with a map or somewhere they can press only for
-- console to see the result... if it's a console specifically so that they can see the controls
-- mapped"):
--   * THE PICTURE of the pad with what each button does down its sides: D-pad right, any time, and
--     by itself at the start of the tutorial (controllers/Practice). A ghost's has a ghost's buttons.
--   * A HINT in the bottom corner that says so, always there.
--   * THE LOBBY'S BUTTONS: D-pad left lights them (shop, rewards, the map vote, WATCH, the murderer
--     chance), A presses one, B lets go (ui/Focus).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Device = require(ReplicatedStorage.Shared.util.Device)
local UiSound = require(ReplicatedStorage.Shared.util.UiSound)
local Focus = require(script.Parent.Parent.ui.Focus)
local Keys = require(script.Parent.Parent.ui.Keys)
local Windows = require(script.Parent.Parent.ui.Windows)
local Input = require(script.Parent.Input)
local Chunky = require(script.Parent.Night.chunky)
local G = require(script.Parent.Night.gallery)
local Paper = require(script.Parent.Night.paper)
local S = require(script.Parent.Night.state)

local Controls = {}

local player = Players.LocalPlayer
local make = Paper.make
local K = Enum.KeyCode

local W, H = 860, 500
local PAD_W, PAD_H = 300, 210
local ROW = 54

-- down each side, in the order the buttons sit on the pad: the button, what it does, and whose it is
type Line = { key: Enum.KeyCode, does: string, note: string?, red: boolean? }
local LEFT: { Line } = {
	{ key = K.ButtonL2, does = "THROW", note = "murderer", red = true },
	{ key = K.ButtonL1, does = "MEETING" },
	{ key = K.Thumbstick1, does = "WALK" },
	{ key = K.DPadUp, does = "MAP" },
	{ key = K.DPadDown, does = "EMOTE" },
	{ key = K.DPadLeft, does = "MENU", note = "lobby" },
	{ key = K.DPadRight, does = "CONTROLS" },
}
local RIGHT: { Line } = {
	{ key = K.ButtonR2, does = "SHOOT / STAB", note = "in the dark", red = true },
	{ key = K.ButtonY, does = "LIGHTS OUT", note = "murderer", red = true },
	{ key = K.ButtonX, does = "USE" },
	{ key = K.ButtonB, does = "BACK" },
	{ key = K.ButtonA, does = "JUMP" },
	{ key = K.Thumbstick2, does = "LOOK" },
}
local GHOST_LEFT: { Line } = {
	{ key = K.ButtonL1, does = "LAST PLAYER" },
	{ key = K.Thumbstick1, does = "FLY" },
	{ key = K.DPadUp, does = "MAP" },
	{ key = K.DPadLeft, does = "LOBBY" },
	{ key = K.DPadRight, does = "CONTROLS" },
}
local GHOST_RIGHT: { Line } = {
	{ key = K.ButtonR1, does = "NEXT PLAYER" },
	{ key = K.ButtonY, does = "PREDICT" },
	{ key = K.ButtonB, does = "FLY DOWN" },
	{ key = K.ButtonA, does = "FLY UP" },
	{ key = K.Thumbstick2, does = "LOOK" },
}

local gui: ScreenGui? = nil
local holder: Frame? = nil
local sides: Frame? = nil

-- a controller, drawn: two grips, a body, and Roblox's pictures of its buttons where they sit
local function drawPad(parent: Instance)
	local pad = make("Frame", {
		Name = "Pad",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 215),
		Size = UDim2.fromOffset(PAD_W, PAD_H),
		BackgroundTransparency = 1,
		ZIndex = 3,
	}, parent)
	local function piece(
		x: number,
		y: number,
		w: number,
		h: number,
		r: number,
		colour: Color3,
		z: number
	)
		local f = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(w, h),
			BackgroundColor3 = colour,
			BorderSizePixel = 0,
			ZIndex = z,
		}, pad)
		make("UICorner", { CornerRadius = UDim.new(0, r) }, f)
		return f
	end
	local BODY, SHADE = Color3.fromHex("#3A332C"), Color3.fromHex("#241F1A")
	-- (the ink edge is the same shapes, bigger, behind: a stroke would show where they overlap)
	for _, layer in { { 5, Paper.INK, 3 }, { 0, BODY, 5 } } do
		local more, colour, z = layer[1] :: number, layer[2] :: Color3, layer[3] :: number
		piece(62, 40, 78 + more * 2, 30 + more * 2, 14, if more > 0 then colour else SHADE, z - 1)
		piece(238, 40, 78 + more * 2, 30 + more * 2, 14, if more > 0 then colour else SHADE, z - 1)
		piece(150, 92, 270 + more * 2, 104 + more * 2, 48, colour, z)
		piece(44, 132, 82 + more * 2, 148 + more * 2, 41, colour, z)
		piece(256, 132, 82 + more * 2, 148 + more * 2, 41, colour, z)
	end
	local function at(key: Enum.KeyCode, x: number, y: number, size: number)
		Keys.glyph(pad, key, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(size, size),
			BackgroundTransparency = 1,
			ZIndex = 7,
		})
	end
	at(K.ButtonL1, 62, 32, 34)
	at(K.ButtonR2, 238, 32, 34)
	at(K.Thumbstick1, 62, 82, 50)
	at(K.DPadUp, 108, 126, 46)
	at(K.Thumbstick2, 188, 128, 50)
	at(K.ButtonY, 238, 66, 30)
	at(K.ButtonX, 214, 90, 30)
	at(K.ButtonB, 262, 90, 30)
	at(K.ButtonA, 238, 114, 30)
end

local function fill()
	local box = sides :: Frame
	box:ClearAllChildren()
	local ghost = player:GetAttribute("Ghost") == true
	for side, list in if ghost then { GHOST_LEFT, GHOST_RIGHT } else { LEFT, RIGHT } do
		local x = if side == 1 then 0 else W - 44 - 250
		local top = (6 - #list) * ROW / 2
		for k, l in list do
			local row = make("Frame", {
				Position = UDim2.fromOffset(x, top + (k - 1) * ROW),
				Size = UDim2.fromOffset(250, ROW - 8),
				BackgroundColor3 = Paper.INK,
				BorderSizePixel = 0,
				ZIndex = 3,
			}, box)
			make("UICorner", { CornerRadius = UDim.new(0, 8) }, row)
			Keys.glyph(row, l.key, {
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 6, 0.5, 0),
				Size = UDim2.fromOffset(38, 38),
				BackgroundTransparency = 1,
				ZIndex = 4,
			})
			Paper.words(row, {
				Position = UDim2.fromOffset(54, 0),
				Size = UDim2.new(1, -60, 1, 0),
				FontFace = Paper.LABEL,
				TextSize = 26,
				TextColor3 = if l.red then Paper.RED_HI else Paper.WHITE,
				TextXAlignment = Enum.TextXAlignment.Left,
				Text = l.does,
				ZIndex = 4,
			})
			if l.note then
				Paper.words(row, {
					AnchorPoint = Vector2.new(1, 0),
					Position = UDim2.new(1, -10, 0, 0),
					Size = UDim2.new(0, 100, 1, 0),
					FontFace = Paper.LABEL,
					TextSize = 20,
					TextColor3 = Paper.PAPER,
					TextTransparency = 0.25,
					TextXAlignment = Enum.TextXAlignment.Right,
					Text = l.note,
					ZIndex = 4,
				})
			end
		end
	end
end

local function shut()
	if gui then
		gui.Enabled = false
	end
	Windows.closed("Controls")
end

local function build()
	local g = make("ScreenGui", {
		Name = "Controls",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ScreenInsets = Enum.ScreenInsets.None,
		DisplayOrder = 48, -- (over the tutorial)
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Enabled = false,
	}, player:WaitForChild("PlayerGui"))
	make("Frame", {
		Name = "Dim",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.5,
		BorderSizePixel = 0,
	}, g)
	local h, panel = Paper.window(g, {
		Name = "Window",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(W, H),
		ZIndex = 2,
	}, W)
	G.fit(h, W + 60, H + 110)
	local head = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 6),
		Size = UDim2.new(1, -40, 0, 56),
		BackgroundTransparency = 1,
		ZIndex = 6,
	}, panel)
	Paper.ransom(head, 56, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
	}).set("CONTROLS", "bright")
	sides = make("Frame", {
		Name = "Sides",
		Position = UDim2.fromOffset(22, 58),
		Size = UDim2.new(1, -44, 0, ROW * 6),
		BackgroundTransparency = 1,
		ZIndex = 3,
	}, panel)
	drawPad(panel)
	local ok = Chunky.new(panel, "GotIt", "GOT IT!", "green", 36).button
	ok.Position = UDim2.new(0.5, 0, 1, -56)
	ok.Size = UDim2.fromOffset(220, 72)
	Keys.glyph(ok, K.ButtonA, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -4, 0, 6),
		Size = UDim2.fromOffset(42, 42),
		ZIndex = 6,
	})
	ok.Activated:Connect(function()
		UiSound.play(UiSound.CLICK, 1)
		shut()
	end)
	Focus.add({ panel }, { first = ok, back = shut })
	gui, holder = g, h
end

function Controls.isOpen(): boolean
	-- (put down the controller with it open: it's no use to a mouse)
	return gui ~= nil and (gui :: ScreenGui).Enabled and Device.mode() == "Pad"
end

function Controls.open()
	if gui == nil then
		build()
	end
	fill()
	Windows.opened("Controls", shut)
	local h = holder :: Frame
	(gui :: ScreenGui).Enabled = true
	h.Position = UDim2.fromScale(0.5, 1.4)
	TweenService:Create(
		h,
		TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Position = UDim2.fromScale(0.5, 0.5) }
	):Play()
	UiSound.play(UiSound.CLICK, 0.8)
end

function Controls.init() end

function Controls.start()
	local pg = player:WaitForChild("PlayerGui")
	-- the big beats have the screen to themselves
	local BUSY = { called = true, body = true, vote = true, shot = true, verdict = true }
	local function calm(): boolean
		return not S.busy
			and player:GetAttribute("InSafe") == nil
			and not (
				player:GetAttribute("InRound") == true
				and BUSY[workspace:GetAttribute("NightStage") :: any]
			)
	end
	Input.onPressed("Controls", function()
		if Device.mode() == "Pad" and calm() then
			Controls.open()
		end
	end)

	-- THE LOBBY'S BUTTONS
	local picking = false
	local side = pg:WaitForChild("SideMenu") :: ScreenGui
	local function lobby(): boolean
		return side.Enabled and player:GetAttribute("Practising") == nil
	end
	Focus.add({
		side,
		pg:WaitForChild("RoundHud"),
		pg:WaitForChild("StayInLobby"),
		pg:WaitForChild("MapVote"),
	}, {
		when = function()
			-- (a window came up over it, or the round began)
			if picking and (not lobby() or Windows.busy()) then
				picking = false
			end
			return picking
		end,
		back = function()
			picking = false
		end,
		-- (the map vote while it's up, else SHOP)
		first = function(): GuiObject?
			for _, o in pg.MapVote:GetDescendants() do
				if o:IsA("GuiButton") and o.AbsoluteSize.X > 4 and pg.MapVote.Enabled then
					return o
				end
			end
			local shop = side:FindFirstChild("SHOP", true)
			return shop and shop:FindFirstChildWhichIsA("GuiButton") :: GuiObject?
		end,
	})
	Input.onPressed("Menu", function()
		if Device.mode() == "Pad" and lobby() and not Windows.busy() then
			picking = true
			UiSound.play(UiSound.CLICK, 1.1)
		end
	end)

	-- THE HINT, by the EMOTE button
	local hint = make("ScreenGui", {
		Name = "ControlsHint",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 5,
		Enabled = false,
	}, pg)
	local bar = make("Frame", {
		Name = "Bar",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -96, 1, -28),
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 44),
		BackgroundColor3 = Paper.INK,
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
	}, hint)
	S.fit(bar)
	make("UICorner", { CornerRadius = UDim.new(0, 10) }, bar)
	make("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 14) }, bar)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, bar)
	local menu: { GuiObject } = {}
	for k, l in { { K.DPadLeft, "MENU" }, { K.DPadRight, "CONTROLS" } } do
		local glyph = Keys.glyph(bar, l[1] :: any, {
			LayoutOrder = k * 2,
			Size = UDim2.fromOffset(34, 34),
			BackgroundTransparency = 1,
		})
		local words = Paper.words(bar, {
			LayoutOrder = k * 2 + 1,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromScale(0, 1),
			FontFace = Paper.LABEL,
			TextSize = 22,
			TextColor3 = Paper.WHITE,
			Text = l[2],
		})
		if k == 1 then
			menu = { glyph, words }
		end
	end
	task.spawn(function()
		while true do
			local on = Device.mode() == "Pad" and calm() and not Focus.up()
			hint.Enabled = on
			if on then
				local here = lobby()
				for _, m in menu do
					m.Visible = here
				end
				-- (the same press starts on the map vote while it's up)
				local words = menu[2] :: TextLabel
				words.Text = if pg.MapVote.Enabled then "VOTE" else "MENU"
			end
			task.wait(0.15)
		end
	end)
end

return Controls
