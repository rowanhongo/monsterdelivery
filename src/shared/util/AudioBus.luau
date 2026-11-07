--!strict
-- AudioBus  (shared singleton)
--
-- The mixer. Every sound in the game belongs to exactly one of two buses -- MUSIC or SFX --
-- so a player can turn the music down without turning the game deaf.
--
-- WHY THIS HAS TO EXIST AT ALL. Roblox's own settings menu gives the player ONE slider, a
-- master volume, and it moves everything together. There is no engine-provided music/effects
-- split, so a game that wants one has to build it. `SoundGroup` is the mechanism the docs
-- point at: assign `Sound.SoundGroup`, then move the group's `Volume` and every sound in it
-- moves with it.
--
-- THE SHAPE:
--
--     SoundService
--       Master        (Volume 1)
--         Music       (Volume 1)   <- the opening theme, and anything else scored
--         Sfx         (Volume 1)   <- footsteps, dashes, vaults, hits, UI
--
-- Nested on purpose. Roblox added child-to-parent SoundGroup routing in 2022 and the volumes
-- MULTIPLY down the chain -- three nested groups at 0.5 give an effective 0.125. That gives a
-- master fader for free later without re-routing a single sound.
--
-- THE TRAP IN THAT SAME ANNOUNCEMENT, and the reason every group here is created at 1.0:
-- `SoundGroup.Volume` DEFAULTS TO 0.5. Leave the defaults alone and a sound in Sfx plays at a
-- quarter of its authored volume for reasons invisible at the call site. Roblox's own advice
-- is to set groups to 1.0 when starting a nested mix.
--
-- WHO OWNS WHAT:
--
--   * The SERVER creates the groups once at boot (the Audio service), so every client finds
--     the same tree by name. Sounds themselves are played by clients (the server only cues).
--   * Each CLIENT owns the VOLUMES. A volume preference is about one person's headphones, not
--     about the game state, so it is written locally on the replicated group and never sent
--     anywhere. The server sets each group's volume exactly once, at startup, and never
--     touches it again -- otherwise it would stamp on the player's choice.
--
-- The bus is BEST-EFFORT BY DESIGN. Every helper here no-ops if the groups are missing rather
-- than erroring or yielding forever: an unrouted sound plays at full volume, which is the
-- behaviour the game had before this file existed. Silence or a hang would both be worse than
-- a sound that ignores one slider.

local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local AudioBus = {}

-- Names are the contract between the two sides: the server creates these, the client finds
-- them by name. Kept here rather than typed as strings at each call site so a rename is one
-- edit and a typo is a missing global rather than a silent miss.
AudioBus.MASTER = "Master"
AudioBus.MUSIC = "Music"
AudioBus.SFX = "Sfx"

export type BusName = string

-- How long a client waits for the groups to replicate before giving up and playing unrouted.
-- Generous, because this only ever runs off the critical path; the point of the timeout is
-- that a missing group can never hang a caller, not that four seconds is meaningful.
local WAIT_TIMEOUT = 5

--------------------------------------------------------------------------------
-- server
--------------------------------------------------------------------------------

-- Creates the group tree. Idempotent, so calling it twice is a no-op rather than a second
-- set of groups that half the sounds would end up pointed at.
function AudioBus.build()
	assert(RunService:IsServer(), "[AudioBus] build() is server-only")

	local master = SoundService:FindFirstChild(AudioBus.MASTER)
	if master == nil then
		local created = Instance.new("SoundGroup")
		created.Name = AudioBus.MASTER
		-- 1.0, not the 0.5 default. See the header.
		created.Volume = 1
		created.Parent = SoundService
		master = created
	end

	for _, name in { AudioBus.MUSIC, AudioBus.SFX } do
		if master:FindFirstChild(name) == nil then
			local group = Instance.new("SoundGroup")
			group.Name = name
			group.Volume = 1
			group.Parent = master
		end
	end
end

--------------------------------------------------------------------------------
-- both sides
--------------------------------------------------------------------------------

-- The group, or nil if it never arrived. Yields on the client while it replicates, returns
-- immediately on the server where it was just built.
function AudioBus.get(name: BusName): SoundGroup?
	local master = SoundService:FindFirstChild(AudioBus.MASTER)
	if master == nil and RunService:IsClient() then
		master = SoundService:WaitForChild(AudioBus.MASTER, WAIT_TIMEOUT)
	end
	if master == nil then
		return nil
	end

	if name == AudioBus.MASTER then
		return master :: SoundGroup
	end

	local group = master:FindFirstChild(name)
	if group == nil and RunService:IsClient() then
		group = master:WaitForChild(name, WAIT_TIMEOUT)
	end
	return group :: SoundGroup?
end

-- Puts `sound` on a bus. The whole point of the module at most call sites, which is why it
-- takes the sound rather than handing back the group: one line at the point a sound is
-- created, and no local variable to forget to use.
--
-- NON-YIELDING on the server and best-effort everywhere: an unrouted sound still plays.
function AudioBus.route(sound: Sound, name: BusName)
	local group = AudioBus.get(name)
	if group ~= nil then
		sound.SoundGroup = group
	end
end

--------------------------------------------------------------------------------
-- client
--------------------------------------------------------------------------------

-- Sets one bus's volume for THIS PLAYER ONLY.
--
-- Writing to a replicated instance from the client is normally a mistake in this codebase --
-- it looks like it works and never reaches the server. It
-- is correct here for exactly that reason: the write is SUPPOSED to be local and invisible to
-- everyone else. Nothing about one player's mix belongs on the server.
function AudioBus.setVolume(name: BusName, volume: number)
	assert(RunService:IsClient(), "[AudioBus] setVolume() is client-only")

	local group = AudioBus.get(name)
	if group == nil then
		return
	end
	group.Volume = math.clamp(volume, 0, 1)
end

-- Returns 1 when the bus is missing rather than 0: a slider that reads empty because a group
-- failed to replicate would tell the player their music is off while it is playing.
function AudioBus.getVolume(name: BusName): number
	local group = AudioBus.get(name)
	if group == nil then
		return 1
	end
	return group.Volume
end

return AudioBus
