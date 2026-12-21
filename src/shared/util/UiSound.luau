--!strict
-- UiSound  (client util)
--
-- The interface's sounds (menus, buttons) for this screen only, on the SFX bus. Each id gets one
-- Sound made at start and kept, so it is loaded before the first press (a Sound made at the
-- press was still loading and the first press was silent). play(id, volume, seconds?) plays it
-- from the start; given seconds, it fades out after that long (a long clip whose opening is the
-- part wanted).

local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local AudioBus = require(script.Parent.AudioBus)

local UiSound = {}

-- the sounds the interface uses (Roblox's Pro Sound Effects library)
UiSound.SWITCH = "rbxassetid://9119717529" -- a switch clicked on or off: the map opening or shutting
UiSound.CLICK = "rbxassetid://88442833509532" -- a plain button click: SIT OUT (P)
UiSound.COIN = "rbxassetid://80977935658780" -- a doubloon picked up (Monster Delivery's gem chime)

-- seconds of quiet lead-in skipped, so the sound lands on the press
local START: { [string]: number } = { [UiSound.COIN] = 0.1 }

local sounds: { [string]: Sound } = {}
local fades: { [string]: Tween } = {}

local function get(id: string): Sound
	local s = sounds[id]
	if s == nil then
		s = Instance.new("Sound")
		s.Name = "UiSound"
		s.SoundId = id
		AudioBus.route(s, AudioBus.SFX)
		s.Parent = SoundService
		sounds[id] = s
	end
	return s
end

for _, id in { UiSound.SWITCH, UiSound.CLICK, UiSound.COIN } do
	get(id)
end

function UiSound.play(id: string, volume: number, seconds: number?)
	local s = get(id)
	local old = fades[id]
	if old then
		old:Cancel()
		fades[id] = nil
	end
	s.Volume = volume
	s.TimePosition = START[id] or 0
	s:Play()
	if seconds then
		local fade = TweenService:Create(
			s,
			TweenInfo.new(0.2, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, seconds),
			{ Volume = 0 }
		)
		fades[id] = fade
		fade:Play()
		fade.Completed:Once(function(state)
			if state == Enum.PlaybackState.Completed and fades[id] == fade then
				s:Stop()
				fades[id] = nil
			end
		end)
	end
end

return UiSound
