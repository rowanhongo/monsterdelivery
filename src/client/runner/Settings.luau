--!strict
-- The runner's settings (ported from Jungle Juice, where they were saved in the profile).
-- Monster Delivery has no settings menu yet, so these are the Jungle Juice defaults, and
-- sounds go on Monster Delivery's own SFX bus.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AudioBus = require(ReplicatedStorage.Shared.util.AudioBus)

local DEFAULTS: { [string]: any } = {
	Steer = 3, -- how far one tap of an arrow moves you (1..5)
	SpeedZoom = true, -- the camera widens with speed
}

local Settings = {}

function Settings.get(id: string): any
	return DEFAULTS[id]
end

function Settings.asSfx(s: Sound)
	AudioBus.route(s, AudioBus.SFX)
end

return Settings
