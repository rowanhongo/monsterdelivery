--!strict
-- Music  (client controller)
--
-- OWNS: the background music, on the Music bus (the user, 2026-12-05: "find scary music for the
-- lobby and museum that's appropriate"; Roblox-licensed tracks from the Creator Store):
--   * THE LOBBY: a creepy mystery track (2026-12-06: "find some creepy lobby music... something like
--     creepy mystery"; the old music box was "really bad"): "Mystery Crime Scene Creepy Horror
--     Suspense" (Creator Store, DistroKid, Roblox-licensed), 2:45, low under the courtyard.
--   * THE MUSEUM: the chase track all night (the user: "play the chase music when you're in the
--     museum"), low; while the murderer is near you in the dark ("Watched", services/Night) it
--     swells up, and settles back a few seconds after.
-- Monster Delivery's lobby, delivery, workshop and jungle tracks were removed when the place
-- became Skullduggery (the user, 2026-11-24).
--
-- No hard edges: the track fades in and out, and loops by crossfading into a second copy of
-- itself a few seconds before its end, so the seam where it restarts is never heard.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")

local AudioBus = require(ReplicatedStorage.Shared.util.AudioBus)
local Own = require(ReplicatedStorage.Shared.util.Own)

local MUSEUM_ID = "rbxassetid://80586845389169" -- "Horror Chase" (Creator Store, Roblox-licensed)
local LOBBY_ID = "rbxassetid://129035818054365" -- "Mystery Crime Scene Creepy Horror Suspense"
-- the lobby song skips its slow first 10 s, and loops back to there (the user, 2026-12-07: "takes
-- too long to build up... skipping the first 10 seconds")
local LOBBY_START = 10
local LOBBY_VOLUME = 0.45
local MUSEUM_VOLUME = 0.6 -- when it sees you; under that, QUIET of it
local QUIET = 0.4
local CHASE_HOLD = 3 -- seconds it stays loud after the murderer moves off
local SWITCH_FADE = 2.5 -- fading in and out
local LOOP_FADE = 4 -- end of a song into its own start

local player = Players.LocalPlayer

type Track = {
	Copies: { Sound },
	Active: number,
	Gain: number,
	Want: number,
	Volume: number,
	Start: number, -- seconds into the song it starts (and loops back to)
}

local Music = {}

local function newTrack(name: string, id: string, volume: number, start: number?): Track
	local copies = {}
	for i = 1, 2 do
		local s = Instance.new("Sound")
		s.Name = name .. i
		s.SoundId = id
		-- looped as a safety net: if the crossfade is ever missed (the window lost focus, the
		-- frame rate dropped), the song still wraps instead of ending in silence
		s.Looped = true
		s.Volume = 0
		AudioBus.route(s, AudioBus.MUSIC)
		s.Parent = SoundService
		copies[i] = s
	end
	return { Copies = copies, Active = 1, Gain = 0, Want = 0, Volume = volume, Start = start or 0 }
end

-- per-copy fade level inside a track (1 = full), for the loop crossfade
local level: { [Sound]: number } = {}

local function update(t: Track, dt: number)
	-- the track's own fade (in and out of the museum)
	local step = dt / SWITCH_FADE
	t.Gain = if t.Want > t.Gain
		then math.min(t.Want, t.Gain + step)
		else math.max(t.Want, t.Gain - step)
	local cur = t.Copies[t.Active]
	if t.Gain <= 0 then
		for _, s in t.Copies do
			if s.IsPlaying then
				s:Stop()
			end
			level[s] = 0
		end
		return
	end
	if not cur.IsPlaying then
		cur.TimePosition = t.Start
		cur:Play()
		level[cur] = 1
	end
	-- near the end: start the other copy from the top and crossfade into it
	local len = cur.TimeLength
	if len > LOOP_FADE * 3 and cur.TimePosition >= len - LOOP_FADE then
		local nextI = 3 - t.Active
		local nxt = t.Copies[nextI]
		nxt.TimePosition = t.Start
		nxt:Play()
		level[nxt] = 0
		t.Active = nextI
	end
	for i, s in t.Copies do
		local l = level[s] or 0
		if i == t.Active then
			l = math.min(1, l + dt / LOOP_FADE)
		else
			l = math.max(0, l - dt / LOOP_FADE)
			if l <= 0 and s.IsPlaying then
				s:Stop()
			end
		end
		level[s] = l
		s.Volume = t.Volume * t.Gain * l
	end
end

function Music.start()
	local museum = newTrack("MuseumMusic", MUSEUM_ID, MUSEUM_VOLUME)
	local lobby = newTrack("LobbyMusic", LOBBY_ID, LOBBY_VOLUME, LOBBY_START)
	local tracks = { museum, lobby }
	local chasedUntil = 0
	local function choose()
		local inLobby = player:GetAttribute("InLobby") == true
		local w = Own.get(player, "Watched")
		if type(w) == "number" and w > 0 then
			chasedUntil = os.clock() + CHASE_HOLD
		end
		museum.Want = if inLobby then 0 elseif os.clock() < chasedUntil then 1 else QUIET
		lobby.Want = if inLobby then 1 else 0
	end
	-- back from another tab or window: make sure the song is running again
	UserInputService.WindowFocused:Connect(function()
		for _, tr in tracks do
			local cur = tr.Copies[tr.Active]
			if tr.Want > 0 and not cur.IsPlaying then
				cur:Resume()
				if not cur.IsPlaying then
					cur:Play()
				end
			end
		end
	end)
	RunService.Heartbeat:Connect(function(dt)
		choose()
		for _, tr in tracks do
			update(tr, dt)
		end
	end)
end

return Music
