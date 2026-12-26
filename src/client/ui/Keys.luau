--!strict
-- ui/Keys  (client)  Skullduggery
--
-- WHICH BUTTON TO PRESS, FOR WHAT YOU'RE HOLDING (the user, 2026-12-25: "it was still saying press E
-- even though I was on a mobile emulator... making sure that for our mobile people there's no
-- problems, and for our console as well"). Every hint comes from here: a phone is never told a key,
-- and a controller gets Roblox's picture of its own button (Xbox's A, PlayStation's cross). They
-- change over by themselves when the player picks up something else (shared/util/Device `mode`).
--   Keys.cap(label, "E", pad)     a key's square: E, the button's picture, or gone on a phone
--   Keys.glyph(parent, pad, {})   the button's picture on something, on a controller only (they're
--                                 white, so on a dark chip; BackgroundTransparency = 1 for none)
--   Keys.name("E", pad)           the same in words, for a sentence
--   Keys.pick(tap, press, "E", pad)  the phone's sentence, or `press` with the name put in its %s

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Device = require(ReplicatedStorage.Shared.util.Device)

local Keys = {}

local CHIP = Color3.fromHex("#1C1713") -- (Night/paper's INK)

local XBOX = {
	ButtonL1 = "LB",
	ButtonR1 = "RB",
	ButtonL2 = "LT",
	ButtonR2 = "RT",
}
local PLAYSTATION = {
	ButtonA = "CROSS",
	ButtonB = "CIRCLE",
	ButtonX = "SQUARE",
	ButtonY = "TRIANGLE",
}

function Keys.name(keyboard: string, pad: Enum.KeyCode): string
	if Device.mode() ~= "Pad" then
		return keyboard
	end
	-- (Roblox names a PlayStation's A "ButtonCross")
	local sony = UserInputService:GetStringForKeyCode(Enum.KeyCode.ButtonA) == "ButtonCross"
	local names = if sony then PLAYSTATION else XBOX
	return names[pad.Name] or (string.gsub(pad.Name, "Button", ""))
end

function Keys.pick(
	tap: string,
	press: string,
	keyboard: string,
	pad: Enum.KeyCode,
	padFirst: string?
): string
	local mode = Device.mode()
	if mode == "Touch" then
		return tap
	end
	local name = Keys.name(keyboard, pad)
	return string.format(press, if mode == "Pad" then (padFirst or "") .. name else name)
end

-- `draw` now and at every change of device, while `o` lasts
local function follow(o: Instance, draw: () -> ())
	o.Destroying:Once(Device.onMode(draw))
	draw()
end

function Keys.glyph(parent: Instance, pad: Enum.KeyCode, props: { [string]: any }): Frame
	local g = Instance.new("Frame")
	g.Name = "PadButton"
	g.BackgroundColor3 = CHIP
	g.BorderSizePixel = 0
	for k, v in props do
		(g :: any)[k] = v
	end
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.3, 0)
	round.Parent = g
	local bare = g.BackgroundTransparency == 1
	local picture = Instance.new("ImageLabel")
	picture.Name = "Picture"
	picture.AnchorPoint = Vector2.new(0.5, 0.5)
	picture.Position = UDim2.fromScale(0.5, 0.5)
	picture.Size = if bare then UDim2.fromScale(1, 1) else UDim2.fromScale(0.86, 0.86)
	picture.BackgroundTransparency = 1
	picture.ScaleType = Enum.ScaleType.Fit
	picture.ZIndex = g.ZIndex
	picture.Parent = g
	follow(g, function()
		g.Visible = Device.mode() == "Pad"
		picture.Image = UserInputService:GetImageForKeyCode(pad)
	end)
	g.Parent = parent
	return g
end

-- `px`: how big the picture is (a little over the square's own size without it)
function Keys.cap(cap: TextLabel, keyboard: string, pad: Enum.KeyCode, px: number?)
	local back = cap.BackgroundTransparency
	Keys.glyph(cap, pad, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = if px then UDim2.fromOffset(px, px) else UDim2.fromScale(1.3, 1.3),
		ZIndex = cap.ZIndex + 1,
	})
	follow(cap, function()
		local mode = Device.mode()
		cap.Visible = mode ~= "Touch"
		cap.Text = if mode == "Pad" then "" else keyboard
		cap.BackgroundTransparency = if mode == "Pad" then 1 else back
	end)
end

return Keys
