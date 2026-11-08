--!strict
-- Input/definitions
--
-- Every player action and what triggers it on each device. Gameplay code listens for
-- "Burp" and never asks whether it came from a key, a gamepad button or a thumb.
--
-- MOBILE IS FIRST-CLASS: every action declares its touch button here. Roblox does not
-- generate them -- a binding can reference a GuiButton, but we build the button
-- (touch.luau). An action without a Touch entry is unplayable on a phone, so the table
-- makes that omission obvious.
--
-- Walking and jumping are NOT here: they use Roblox's default character controls (walk
-- speed is set by the server from shared/config/Tuning).
--
-- Touch positions are placeholders until checked on a real phone.

local Definitions = {}

export type TouchConfig = {
	Label: string,
	-- Offset from the bottom-right corner, in pixels, to the button's centre.
	OffsetX: number,
	OffsetY: number,
	Size: number,
}

export type ActionDefinition = {
	Name: string,
	Type: Enum.InputActionType,
	Keyboard: Enum.KeyCode?,
	Gamepad: Enum.KeyCode?,
	Touch: TouchConfig?,
}

Definitions.CONTEXT_NAME = "Gameplay"

Definitions.Actions = {
	-- Hatch a warm cocoon, pick up a baby, use a Route Board, open a door. "Press E".
	{
		Name = "Interact",
		Type = Enum.InputActionType.Bool,
		Keyboard = Enum.KeyCode.E,
		Gamepad = Enum.KeyCode.ButtonX,
		Touch = { Label = "E", OffsetX = 170, OffsetY = 90, Size = 70 },
	},
	-- The BURP button: tap inside the 1.5 s window when TUNG ambushes; mash it at a
	-- barricade (5 burps).
	{
		Name = "Burp",
		Type = Enum.InputActionType.Bool,
		Keyboard = Enum.KeyCode.Q,
		Gamepad = Enum.KeyCode.ButtonY,
		Touch = { Label = "BURP", OffsetX = 120, OffsetY = 190, Size = 80 },
	},
	-- Job gear: two carried items, single use.
	{
		Name = "UseGear1",
		Type = Enum.InputActionType.Bool,
		Keyboard = Enum.KeyCode.One,
		Gamepad = Enum.KeyCode.DPadLeft,
		Touch = { Label = "1", OffsetX = 250, OffsetY = 170, Size = 56 },
	},
	{
		Name = "UseGear2",
		Type = Enum.InputActionType.Bool,
		Keyboard = Enum.KeyCode.Two,
		Gamepad = Enum.KeyCode.DPadRight,
		Touch = { Label = "2", OffsetX = 250, OffsetY = 240, Size = 56 },
	},
} :: { ActionDefinition }

return Definitions
