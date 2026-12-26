--!strict
-- Input  (client controller)
--
-- OWNS: the Input Action System tree for this game's actions (definitions.luau), the
-- touch buttons (touch.luau), and one press/release subscription per action. Adapted
-- from Anime Nexus's InputService with its HUD-state, ability and mech coupling removed.
--
-- WHY THE INPUT ACTION SYSTEM rather than UserInputService/ContextActionService: it is
-- Roblox's current recommendation -- one action, many bindings, and the engine picks the
-- binding for the player's current device and switches live when they change device.
--
-- TOUCH: buttons are BUILT on capability and SHOWN on preference (shared/util/Device), so
-- a touchscreen laptop with a keyboard never shows phone buttons, and a hybrid device gets
-- them the moment the player touches the screen.
--
-- The client presses; the SERVER decides. An action only sends a request.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Definitions = require(script.definitions)
local Device = require(ReplicatedStorage.Shared.util.Device)
local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Focus = require(script.Parent.Parent.ui.Focus)
local Touch = require(script.touch)

local log = Logger.new("Input")

local Input = {}

local context: InputContext? = nil
local actions: { [string]: InputAction } = {}
local pressListeners: { [string]: { () -> () } } = {}
local releaseListeners: { [string]: { () -> () } } = {}
local initialised = false

local function buildBindings(
	action: InputAction,
	definition: Definitions.ActionDefinition,
	touchButton: GuiButton?
)
	if definition.Keyboard ~= nil then
		local binding = Instance.new("InputBinding")
		binding.Name = "Keyboard"
		binding.KeyCode = definition.Keyboard
		binding.Parent = action
	end
	if definition.Gamepad ~= nil then
		local binding = Instance.new("InputBinding")
		binding.Name = "Gamepad"
		binding.KeyCode = definition.Gamepad
		binding.Parent = action
	end
	if touchButton ~= nil then
		local binding = Instance.new("InputBinding")
		binding.Name = "Touch"
		binding.UIButton = touchButton
		binding.Parent = action
	end
end

local function fire(bound: { () -> () }?, actionName: string, edge: string)
	if bound == nil then
		return
	end
	for _, listener in bound do
		-- One misbehaving listener must not stop the others.
		local ok, err = pcall(listener)
		if not ok then
			log:error("action listener errored", {
				action = actionName,
				edge = edge,
				err = tostring(err),
			})
		end
	end
end

local function subscribe(
	store: { [string]: { () -> () } },
	actionName: string,
	listener: () -> ()
): () -> ()
	if actions[actionName] == nil then
		-- A typo here would otherwise be a control that silently never works.
		log:error("unknown action", { action = actionName })
	end
	local bound = store[actionName]
	if bound == nil then
		bound = {}
		store[actionName] = bound
	end
	table.insert(bound, listener)
	return function()
		local index = table.find(bound, listener)
		if index then
			table.remove(bound, index)
		end
	end
end

function Input.init()
	assert(not initialised, "[Input] init() called twice")
	initialised = true

	local touchButtons: Touch.ButtonMap = {}
	if Device.isTouchCapable() then
		touchButtons = Touch.build()
	end

	local created = Instance.new("InputContext")
	created.Name = Definitions.CONTEXT_NAME

	for _, definition in Definitions.Actions do
		local action = Instance.new("InputAction")
		action.Name = definition.Name
		action.Type = definition.Type
		action.Parent = created

		buildBindings(action, definition, touchButtons[definition.Name])
		actions[definition.Name] = action

		-- (with a window up, a controller's D-pad moves between its buttons)
		local dpad = definition.Gamepad ~= nil and definition.Gamepad.Name:sub(1, 4) == "DPad"
		action.Pressed:Connect(function()
			if dpad and Device.mode() == "Pad" and Focus.up() then
				return
			end
			fire(pressListeners[definition.Name], definition.Name, "pressed")
		end)
		action.Released:Connect(function()
			fire(releaseListeners[definition.Name], definition.Name, "released")
		end)
	end

	-- ReplicatedStorage/Inputs is the documented home for input contexts. NOT
	-- PlayerScripts: Roblox's own control scripts live there and try to interpret what they
	-- find (Anime Nexus hit "Unknown action nil" every frame doing that). Created on the
	-- client, so it stays local.
	local inputsFolder = ReplicatedStorage:FindFirstChild("Inputs")
	if inputsFolder == nil then
		inputsFolder = Instance.new("Folder")
		inputsFolder.Name = "Inputs"
		inputsFolder.Parent = ReplicatedStorage
	end
	created.Parent = inputsFolder
	created.Enabled = true
	context = created

	if Device.isTouchCapable() then
		local function applyVisibility()
			Touch.setVisible(Device.prefersTouch())
		end
		applyVisibility()
		Device.onPreferredInputChanged(applyVisibility)
	end
end

function Input.start()
	log:info("input ready", {
		actions = #Definitions.Actions,
		touchCapable = Device.isTouchCapable(),
		prefersTouch = Device.prefersTouch(),
		gamepad = UserInputService.GamepadEnabled,
		keyboard = UserInputService.KeyboardEnabled,
	})
end

-- Runs `listener` whenever the named action is pressed. Returns a disconnect function.
function Input.onPressed(actionName: string, listener: () -> ()): () -> ()
	return subscribe(pressListeners, actionName, listener)
end

-- Runs `listener` whenever the named action is released. Returns a disconnect function.
function Input.onReleased(actionName: string, listener: () -> ()): () -> ()
	return subscribe(releaseListeners, actionName, listener)
end

-- Gameplay controls off while a full-screen menu is open, without touching bindings.
function Input.setEnabled(enabled: boolean)
	if context ~= nil then
		context.Enabled = enabled
	end
	if Device.isTouchCapable() then
		Touch.setVisible(enabled and Device.prefersTouch())
	end
end

-- Which binding the player's current device would use, for on-screen prompts ("E" on a
-- keyboard, the X button on a gamepad).
function Input.getPreferredBinding(actionName: string): InputBinding?
	local action = actions[actionName]
	return if action then action.PreferredBinding else nil
end

return Input
