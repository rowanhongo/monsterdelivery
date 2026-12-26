--!strict
-- Device  (client-only in practice)
--
-- Answers "should this player see touch controls?".
--
-- WHY NOT `UserInputService.TouchEnabled`. That reports a CAPABILITY -- whether the
-- hardware can receive touch at all -- and it is true on any touchscreen laptop. Using it
-- to choose a control scheme put a phone HUD, thumbstick and jump button on a laptop with
-- a keyboard and mouse, which is exactly what happened in testing.
--
-- `UserInputService.PreferredInput` answers the question we actually meant. The docs
-- describe `Touch` as "player is on touch-enabled device with no other input types
-- available/connected", and it updates automatically as the player switches device -- so a
-- laptop that has a touchscreen but also a keyboard reports `KeyboardAndMouse`.
--
-- CAPABILITY AND PREFERENCE ARE DIFFERENT QUESTIONS, and both matter:
--
--   isTouchCapable()  can this device produce touch input at all?  -> should we BUILD the
--                     touch buttons, so they exist if the player picks up the screen
--   prefersTouch()    is touch the primary input right now?        -> should we SHOW them
--
-- Building on capability and showing on preference is what makes a hybrid device work
-- properly: the buttons exist from the start, and appear the moment the player touches the
-- screen rather than needing a rebuild.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Device = {}

-- STUDIO'S PHONE EMULATOR starts as a phone (touch, no keyboard) and then owns up to the computer's
-- keyboard the moment a real key is pressed, so its hints turned to E and F (the user, 2026-12-25:
-- "it was still saying press E even though I was on a mobile emulator"). Started as one, it stays one.
local EMULATED_PHONE = RunService:IsStudio()
	and UserInputService.TouchEnabled
	and not UserInputService.KeyboardEnabled
	and not UserInputService.MouseEnabled

-- A PHONE'S CONTROLLER COUNTS ONCE IT'S PRESSED. Roblox prefers a gamepad as soon as one is connected,
-- and a phone (or Studio, after its Controller Emulator) can list one nobody is holding.
local padUsed = false
local padFirst = Instance.new("BindableEvent") -- (it was: onMode and onPreferredInputChanged)
if RunService:IsClient() then
	local function used(io: InputObject)
		if padUsed or io.UserInputType.Name:sub(1, 7) ~= "Gamepad" then
			return
		elseif io.UserInputState == Enum.UserInputState.Change and io.Position.Magnitude < 0.4 then
			return -- (a stick at rest)
		end
		padUsed = true
		padFirst:Fire()
	end
	UserInputService.InputBegan:Connect(used)
	UserInputService.InputChanged:Connect(used)
end

-- which controls to show and name: a phone's, a controller's, or a keyboard's
export type Mode = "Touch" | "Pad" | "Keys"

-- Whether the hardware can produce touch input at all. Use this to decide what to BUILD.
function Device.isTouchCapable(): boolean
	return UserInputService.TouchEnabled
end

-- Whether touch is the player's primary input right now. Use this to decide what to SHOW.
--
-- Guarded: `PreferredInput` is newer than `TouchEnabled`, and if it is unavailable falling
-- back to the capability check restores the old behaviour rather than leaving a phone with
-- no controls at all -- the worse of the two failure modes.
function Device.prefersTouch(): boolean
	local ok, preferred = pcall(function()
		return UserInputService.PreferredInput
	end)
	if not ok then
		return UserInputService.TouchEnabled
	end
	local pad = preferred == Enum.PreferredInput.Gamepad and padUsed
	if EMULATED_PHONE then
		return not pad
	end
	-- A TOUCHSCREEN LAPTOP IS STILL A LAPTOP: PreferredInput flips to Touch the moment the screen is touched, which put the phone controls over a
	-- desktop session. A device with a keyboard or a mouse is never a touch device here; a phone has neither.
	if UserInputService.KeyboardEnabled or UserInputService.MouseEnabled then
		return false
	end
	return UserInputService.TouchEnabled
		and not pad
		and preferred ~= Enum.PreferredInput.KeyboardAndMouse
end

-- What every hint on screen goes by (ui/Keys). In Studio the test panel's CONSOLE BUTTONS (the local
-- "TestPad") shows a controller's without one plugged in.
function Device.mode(): Mode
	local me = Players.LocalPlayer
	-- (a console, whatever's plugged into it: Studio's Xbox and PS5 say "keyboard" too)
	if GuiService:IsTenFootInterface() or (me and me:GetAttribute("TestPad") == true) then
		return "Pad"
	elseif Device.prefersTouch() then
		return "Touch"
	end
	return if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then "Pad" else "Keys"
end

-- Runs `listener` whenever Device.mode() may have changed. Returns a disconnect function.
function Device.onMode(listener: () -> ()): () -> ()
	local a = UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(listener)
	local b = Players.LocalPlayer:GetAttributeChangedSignal("TestPad"):Connect(listener)
	local c = padFirst.Event:Connect(listener)
	return function()
		a:Disconnect()
		b:Disconnect()
		c:Disconnect()
	end
end

-- Runs `listener` whenever the primary input changes, e.g. a laptop user putting down the
-- keyboard and touching the screen. Returns a disconnect function.
function Device.onPreferredInputChanged(listener: () -> ()): () -> ()
	local ok, connection = pcall(function()
		return UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(listener)
	end)
	if not ok or connection == nil then
		return function() end
	end
	local signal = connection :: RBXScriptConnection
	local first = padFirst.Event:Connect(listener)
	return function()
		signal:Disconnect()
		first:Disconnect()
	end
end

return Device
