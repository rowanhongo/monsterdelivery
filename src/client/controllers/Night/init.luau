--!strict
-- Night  (client controller)  Skullduggery
--
-- OWNS: the murder tour on this player's screen (services/Night decides everything; this draws and
--   asks). Its parts:
--     state     what this screen knows (its own role and bone colour only)
--     hud       the tour bar (room, clock, guests left), the Curator's words, your role's badge,
--               the vote's count, killed / shot / result cards
--     paper     the tour's look: cream case-file cards, ransom letters, the Curator's face
--     intro     the welcome: the Foyer, the rooms flashing past, the Curator explaining
--     reveal    the role card: face down, it flips to MURDERER or GUEST, then flies into the badge
--     body      the camera on the bones when the lights come back: "<NAME> IS DEAD"
--     map       the minimap in the corner, the big one (M), EMERGENCY MEETING under it
--     prompts   the round's E's: a task, a safe, a body
--     safes   the doors, padlocks and signs, and the view out of one
--     tasks     the stations misbehaving, and doing one
--     meeting   EMERGENCY MEETING, the blink into the ring, the accusation
--     hands     the knife (swing: click, tap STAB) and the revolver's aim in the vote
--     lights    the murderer's LIGHTS OUT button
--     names     the names over the heads, only while the lights are on
--     laser     the reveal's sights: a red dotted line from each muzzle, a red dot on the chest
--     targets   the reveal's TARGETED BY slips down the side: who pointed at whom
--     blackout  the lights: flicker, out, back; the murderer's sight in the dark; the scream,
--               the shot
--     watched   WATCH YOUR BACK: the heartbeat, the pulsing edge
--     finale    the end: the winners' banner, a storm of paper scraps, the winners' fanfare
--     ghost     the dead: floating, ghosts seen only by ghosts, the bets
--     admin     the Studio-only test panel

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.net)
local S = require(script.state)

local parts = {
	require(script.hud),
	require(script.intro),
	require(script.reveal),
	require(script.hands),
	require(script.lights), -- the murderer's LIGHTS OUT
	require(script.names), -- who's who, with the lights on
	require(script.laser),
	require(script.targets),
	require(script.blackout),
	require(script.watched),
	require(script.lamps), -- every lamp's flame
	require(script.eyes), -- the murderer's, in the dark
	require(script.darkview), -- what still shows in the dark
	require(script.fight), -- stab, throw, shoot
	require(script.ghost),
	require(script.admin),
	require(script.curator), -- the stork who greets the guests
	require(script.body),
	require(script.map), -- the minimap, and M
	require(script.pointers), -- the yellow marks over the tasks you're facing
	require(script.prompts), -- the round's E's
	require(script.safes),
	require(script.tasks),
	require(script.meeting),
	require(script.finale),
	require(script.verdict), -- who the shot one was, after a beat of suspense
	require(script.coins), -- your own floating doubloons
}

local Night = {}

function Night.init() end

function Night.start()
	local player = Players.LocalPlayer
	Net.on("NightRole", function(info: any)
		-- (a ghost gone back to the lobby: services/Night leave)
		if info.gone == true then
			S.reset()
			return
		end
		S.role = info.role
		S.colour = info.colour or ""
		S.spectator = info.spectator == true
		S.out = S.spectator
		player:SetAttribute("TourShown", true)
		S.fire("role")
	end)
	Net.on("NightEvent", function(kind: any, data: any)
		-- ONLY FOR THOSE ON THE TOUR (a guest, a ghost, or one watching): the tour's events go out
		-- to every screen, and someone in the lobby saw its vote counts under them (the user,
		-- 2026-12-07, thirteenth pass: "I shouldn't be seeing anything happening in the museum
		-- when I'm in the lobby")
		if S.role == nil then
			return
		end
		-- (your own death: its card comes first, alone; the ghost's screen after it, S.hushed)
		if kind == "killed" then
			S.hush(0)
		elseif kind == "shot" and type(data) == "table" and data.who == player.Character then
			S.hush(math.max((tonumber(data.fireAt) or 0) - S.now(), 0))
		end
		S.fire("event", kind, data)
		if
			kind == "killed"
			or (kind == "shot" and type(data) == "table" and data.who == player.Character)
		then
			S.out = true
			S.fire("out")
		end
	end)
	-- the tour is over, or I'm back in the lobby: my role is gone
	workspace:GetAttributeChangedSignal("NightPhase"):Connect(function()
		local phase = workspace:GetAttribute("NightPhase")
		if (phase == "Over" or phase == "Idle") and S.role ~= nil then
			-- (after the banner, the credits and the result card: Night/finale)
			task.delay(12, function()
				if workspace:GetAttribute("NightPhase") ~= "Night" then
					S.reset()
				end
			end)
		end
	end)
	for _, p in parts do
		task.spawn(p.start)
	end
end

return Night
