--!strict
-- Input/definitions
--
-- Every player action and what triggers it on each device. Gameplay code listens for
-- "Kill" and never asks whether it came from a key, a gamepad button or a thumb.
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
		Gamepad = Enum.KeyCode.ButtonL1,
	},
	-- SAY CHEESE (controllers/Night/photos): hold to look through the camera's viewfinder, let go
	-- to take the photo (the user, 2026-11-26: "the picture should be with left click instead of
	-- right click"). A phone has its SNAP button, drawn by Night/photos.
	{
		Name = "Photo",
		Type = Enum.InputActionType.Bool,
		Keyboard = Enum.KeyCode.MouseLeftButton,
		Gamepad = Enum.KeyCode.ButtonR1,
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
	-- EMERGENCY MEETING (controllers/Night/map, the button under the minimap)
	{
		Name = "Meeting",
		Type = Enum.InputActionType.Bool,
		Keyboard = Enum.KeyCode.N,
		Gamepad = Enum.KeyCode.ButtonSelect,
	},
	-- THE NIGHT (controllers/Night). Kill whoever is right next to you (the killer only; a tap
	-- on the KILL button on a phone).
	{
		Name = "Kill",
		Type = Enum.InputActionType.Bool,
		Keyboard = Enum.KeyCode.F,
		Gamepad = Enum.KeyCode.ButtonR2,
	},
	-- the killer's abilities (a tap on each one's button on a phone). On a controller (2026-11-26,
	-- "think of the console players"): the D-pad (D-pad up is the map). Only INVISIBLE is left,
	-- and it isn't drawn for now (traps and the spirit were cut, the user, 2026-11-30).
	-- the monster's climbing on or off (the user, 2026-12-05)
	{
		Name = "WallCrawl",
		Type = Enum.InputActionType.Bool,
		Keyboard = Enum.KeyCode.C,
		Gamepad = Enum.KeyCode.ButtonY,
	},
	-- the monster's scream (the user, 2026-12-01)
	{
		Name = "Scream",
		Type = Enum.InputActionType.Bool,
		Keyboard = Enum.KeyCode.Q,
		Gamepad = Enum.KeyCode.DPadLeft,
	},
	{
		Name = "Invisible",
		Type = Enum.InputActionType.Bool,
		Keyboard = Enum.KeyCode.X,
		Gamepad = Enum.KeyCode.DPadRight,
	},
	-- Open or shut Roblox's emote wheel (controllers/Emotes). On a keyboard it's Roblox's own "."
	-- (not bound here, or it would toggle twice); a phone has the EMOTES tag.
	{
		Name = "Emotes",
		Type = Enum.InputActionType.Bool,
		Gamepad = Enum.KeyCode.DPadDown,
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
