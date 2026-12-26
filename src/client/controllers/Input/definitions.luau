--!strict
-- Input/definitions
--
-- Every player action and what triggers it on each device. Gameplay code listens for
-- "Map" and never asks whether it came from a key, a gamepad button or a thumb.
--
-- MOBILE IS FIRST-CLASS: every action declares its touch button here. Roblox does not
-- generate them -- a binding can reference a GuiButton, but we build the button
-- (touch.luau). An action without a Touch entry is unplayable on a phone, so the table
-- makes that omission obvious.
--
-- Walking and jumping are NOT here: they use Roblox's default character controls (walk
-- speed is set by the server from shared/config/Tuning).
--
-- No on-screen buttons for now (D68): phones get only context buttons that appear when
-- usable (Roblox prompts). Burp and gear return with a touch layout.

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
	-- Take the torch out or put it away (controllers/TorchSlot; Roblox's own hotbar is hidden,
	-- so its number keys are gone). A tap on the torch slot does it on a phone.
	{
		Name = "Torch",
		Type = Enum.InputActionType.Bool,
		Keyboard = Enum.KeyCode.One,
	},
	-- In first person, HOLD to free the mouse (to click Roblox's top bar: menu, chat, mic);
	-- let go and it locks again (controllers/FirstPerson). Nothing to press on a phone or pad.
	{
		Name = "FreeMouse",
		Type = Enum.InputActionType.Bool,
		Keyboard = Enum.KeyCode.LeftAlt,
	},
	-- Open or close the full map (controllers/Night/map). A tap on the corner map does it
	-- on a phone.
	{
		Name = "Map",
		Type = Enum.InputActionType.Bool,
		Keyboard = Enum.KeyCode.M,
		Gamepad = Enum.KeyCode.DPadUp,
	},
	-- EMERGENCY MEETING (controllers/Night/map, the button under the minimap). Not a controller's
	-- View button: Roblox starts its own menu picking with that one.
	{
		Name = "Meeting",
		Type = Enum.InputActionType.Bool,
		Keyboard = Enum.KeyCode.N,
		Gamepad = Enum.KeyCode.ButtonL1,
	},
	-- LIGHTS OUT, the murderer's (controllers/Night/lights; its button on a phone)
	{
		Name = "LightsOut",
		Type = Enum.InputActionType.Bool,
		Keyboard = Enum.KeyCode.F,
		Gamepad = Enum.KeyCode.ButtonY,
	},
	-- THROW THE KNIFE, the murderer's in the dark (controllers/Night/fight; its button on a phone)
	{
		Name = "Throw",
		Type = Enum.InputActionType.Bool,
		Keyboard = Enum.KeyCode.Q,
		Gamepad = Enum.KeyCode.ButtonL2,
	},
	-- A CONTROLLER'S OWN (controllers/Controls): the lobby's buttons to pick from (a ghost: back to the
	-- lobby; in the tutorial: skip it), and the picture of what every button does.
	{
		Name = "Menu",
		Type = Enum.InputActionType.Bool,
		Gamepad = Enum.KeyCode.DPadLeft,
	},
	{
		Name = "Controls",
		Type = Enum.InputActionType.Bool,
		Gamepad = Enum.KeyCode.DPadRight,
	},
	-- Open or shut Roblox's emote wheel (controllers/Emotes). On a keyboard it's Roblox's own "."
	-- (not bound here, or it would toggle twice); the EMOTE button does it too.
	{
		Name = "Emotes",
		Type = Enum.InputActionType.Bool,
		Gamepad = Enum.KeyCode.DPadDown,
	},
} :: { ActionDefinition }

return Definitions
