--!strict
-- Audio  (server service)
--
-- OWNS: the sound bus tree (shared/util/AudioBus) and the server's one way to ask for a
-- sound. Adapted from Anime Nexus's Audio service, without its VFX-pipeline dependency.
--
-- SOUNDS ARE PLAYED BY CLIENTS. The server never creates a Sound; it fires a SoundCue
-- (what, and where) and each client plays the clip on its own SFX bus
-- (client/controllers/Audio). A server-made Sound reaches clients late, can play before
-- the clip has loaded there, and costs an instance per sound.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AudioBus = require(ReplicatedStorage.Shared.util.AudioBus)
local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Net = require(ReplicatedStorage.Shared.net)

local log = Logger.new("Audio")

local Audio = {}

export type CueParams = {
	Position: Vector3?, -- world point; nil plays flat (UI-style)
	Part: BasePart?, -- follow this part instead of a fixed point
	Volume: number?, -- 0..1, default 0.5
}

function Audio.init()
	-- Built at init so the groups exist before any client looks for them by name.
	AudioBus.build()
end

function Audio.start()
	log:debug("started")
end

-- Plays `soundId` for one player (a stamp, a purchase chime). Empty id is a silent no-op,
-- so a stubbed sound entry never becomes an error at the call site.
function Audio.cueFor(player: Player, soundId: string?, params: CueParams?)
	if soundId == nil or soundId == "" then
		return
	end
	Net.fireClient("SoundCue", player, soundId, params or {})
end

-- Plays `soundId` for everyone (a TUNG ambush others can hear, a hatch at a station).
function Audio.cueAll(soundId: string?, params: CueParams?)
	if soundId == nil or soundId == "" then
		return
	end
	Net.fireAllClients("SoundCue", soundId, params or {})
end

return Audio
