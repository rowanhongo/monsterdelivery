--!strict
-- Audio  (client controller)
--
-- OWNS: playing sounds on this client. The server only cues (SoundCue: what and where);
-- this plays the clip, positioned on a part or a point, or flat, on the SFX bus. Also
-- applies the player's saved Music/Sfx volumes to the buses (shared/util/AudioBus).
--
-- A volume is about one person's headphones: it is written locally on the replicated
-- SoundGroup and never sent to the server except to save the preference.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local AudioBus = require(ReplicatedStorage.Shared.util.AudioBus)
local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Net = require(ReplicatedStorage.Shared.net)
local ProfileMirror = require(script.Parent.Parent.state.ProfileMirror)

local log = Logger.new("Audio")

local Audio = {}

-- Longest a one-shot is kept alive if it never reports Ended (a clip that failed to load).
local MAX_ONE_SHOT_SECONDS = 30

local function play(soundId: string, params: { [string]: any })
	local sound = Instance.new("Sound")
	sound.SoundId = soundId
	sound.Volume = if type(params.Volume) == "number" then math.clamp(params.Volume, 0, 1) else 0.5
	AudioBus.route(sound, AudioBus.SFX)

	local part = params.Part
	local position = params.Position
	if typeof(part) == "Instance" and part:IsA("BasePart") then
		sound.Parent = part
	elseif typeof(position) == "Vector3" then
		local anchor = Instance.new("Attachment")
		anchor.WorldPosition = position
		anchor.Parent = workspace.Terrain
		sound.Parent = anchor
		Debris:AddItem(anchor, MAX_ONE_SHOT_SECONDS)
	else
		sound.Parent = SoundService
	end

	sound.Ended:Once(function()
		sound:Destroy()
	end)
	Debris:AddItem(sound, MAX_ONE_SHOT_SECONDS)
	sound:Play()
end

function Audio.init()
	Net.on("SoundCue", function(soundId: any, params: any)
		if type(soundId) ~= "string" or soundId == "" then
			return
		end
		play(soundId, if type(params) == "table" then params else {})
	end)
end

function Audio.start()
	ProfileMirror.observe(function()
		local settings = ProfileMirror.getAudioSettings()
		AudioBus.setVolume(AudioBus.MUSIC, settings.Music)
		AudioBus.setVolume(AudioBus.SFX, settings.Sfx)
	end)
	log:debug("started")
end

return Audio
