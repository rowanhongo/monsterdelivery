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
-- No on-screen buttons for now (user, D68): phones get only context buttons that appear when
-- usable (the crate TAP button, Roblox prompts). Burp and gear return with a touch layout.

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
	},
	-- The BURP button: tap inside the 1.5 s window when TUNG ambushes; mash it at a
	-- barricade (5 burps).
	{
		Name = "Burp",
		Type = Enum.InputActionType.Bool,
		Keyboard = Enum.KeyCode.Q,
		Gamepad = Enum.KeyCode.ButtonY,
	},
	-- Job gear: two carried items, single use.
	{
		Name = "UseGear1",
		Type = Enum.InputActionType.Bool,
		Keyboard = Enum.KeyCode.One,
		Gamepad = Enum.KeyCode.DPadLeft,
	},
	{
		Name = "UseGear2",
		Type = Enum.InputActionType.Bool,
		Keyboard = Enum.KeyCode.Two,
		Gamepad = Enum.KeyCode.DPadRight,
	},
} :: { ActionDefinition }

return Definitions
