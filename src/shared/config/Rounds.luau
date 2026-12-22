--!strict
-- config/Rounds
--
-- THE ROUND LOOP (2026-11-25). The whole server plays each round: everyone waits in the lobby,
-- an intermission counts down, and when it ends every player who is not sitting out is taken to
-- the map together; when the round ends they all come back. This is how the big round-based
-- Roblox games run a match on one server (Murder Mystery 2: a round starts once a public server
-- has more than one player, roles drawn from everyone; Flee the Facility the same), and it suits
-- a social deduction game, where more players make a better game. Pads or elevators that queue a
-- group (Doors) are for sending parties to their own servers or modes, which this game doesn't
-- do. Sitting out (AFK) is a button in the lobby, so nobody idle is pulled into a round.
--
-- The round itself has no roles, jobs or win yet: until it does, a round simply lasts
-- RoundSeconds and everyone is brought back (services/Rounds).

local Rounds = {}

-- how many players (not sitting out) a round needs before the countdown starts: 5 (the user,
-- 2026-11-26: "rounds require a minimum of 5 people to start, so that we don't have 3 games in
-- one"). In Studio the test bots count toward it (services/Rounds), so testing alone still works.
Rounds.MinPlayers = 4 -- the murder tour (the user, 2026-12-05: "Four players minimum")

-- 45 s between rounds (the user, 2026-11-25: rounds started "way too fast" at 30): time to come
-- back from a round, talk, and get ready. Developer forum examples run 10-30 s for short games;
-- an 8-minute round can afford a longer breather.
-- 20 s since 2026-12-06 (the user: "the lobby loading time needs to be reduced, maybe between 15
-- and 20 seconds"): the murder tour is short and starts with its own welcome in the Foyer.
-- 16 s since 2026-12-07 (the user: "The next round timer should also just be 16 seconds").
-- 12 s since 2026-12-21 (the user: "maybe reduce the lobby time by a bit"; the whole wait to
-- your first move now 28 s: lobby 12, intro 10, role card 6)
Rounds.IntermissionSeconds = 12
-- the map vote shows this long after you're back in the lobby (the user, 2026-12-22: "give them
-- a few seconds... to get their bearings... and then now pop up the maps. Then they vote just as
-- they're about to get in"): 5 of the 12, so about 7 to vote
Rounds.VoteAfter = 5
-- the round's length is the night's (config/Night.Seconds: a fixed 8 minutes, the user
-- 2026-11-26); services/Night ends it, this is only the clock shown before the night publishes
Rounds.RoundSeconds = 360
-- a moment on the map after the round ends, before everyone is brought back
Rounds.EndSeconds = 6

-- where players stand when a round starts: a grid round the museum's arrival point, this far
-- apart (studs), and round the lobby's spawn when they come back
Rounds.Spacing = 4

return Rounds
