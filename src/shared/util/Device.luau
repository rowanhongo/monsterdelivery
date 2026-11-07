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

local UserInputService = game:GetService("UserInputService")

local Device = {}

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
	-- A TOUCHSCREEN LAPTOP IS STILL A LAPTOP: PreferredInput flips to Touch the moment the screen is touched, which put the phone controls over a
	-- desktop session. A device with a keyboard or a mouse is never a touch device here; a phone has neither.
	if UserInputService.KeyboardEnabled or UserInputService.MouseEnabled then
		return false
	end
	return preferred == Enum.PreferredInput.Touch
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
	return function()
		signal:Disconnect()
	end
end

return Device
