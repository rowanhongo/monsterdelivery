--!strict
-- config/Night  (shared)  Skullduggery
--
-- THE MURDER TOUR (the user, 2026-12-05; the whole agreed design: docs/skeleton/murder-tour.md).
-- A skeleton party is shut in the museum at night, and one of them is the murderer. THE ROUND (rebuilt
-- 2026-12-24 with the user after the playtests: "no way they could avoid the murder and nothing to
-- do during the game"): everyone walks the whole map. The lights are on, then out, over and over.
--   * LIGHTS ON (Stage.roam): find the few broken things and mend them (tasksFor); all mended, the
--     safes unlock (safesFor). Find a body: E reports it. Or press EMERGENCY MEETING.
--   * LIGHTS OUT (Stage.blackout): the murderer may kill one person. A safe is the only safe place.
--   * A MEETING: a ring, `talk` seconds to argue (the caller may ACCUSE someone), then everyone
--     points a revolver and the most pointed-at is shot.
-- The guests win by shooting the murderer, or if the murderer misses QuietBlackouts blackouts in a
-- row. The murderer wins when one guest is left. services/Night runs it; controllers/Night draws it.

local Night = {}

-- where the tour starts, and where every meeting is held
Night.FirstRoom = "Foyer"
-- TONIGHT'S PLACE, by name (the user, 2026-12-07: "the museum will be one of many maps. So don't
-- just say like museum map... in a way that shows there can be other places you're touring"): the
-- intro's "TONIGHT: THE MUSEUM", the case folder's subject. A new map brings its own.
Night.Tonight = { place = "the museum" }

-- THE OPENING, in the Foyer (2026-12-06; the user: "a welcome. Your role is blah blah blah, so people
-- see what their role is before the game starts, and then now they mingle"). Research and sources:
-- docs/skeleton/murder-tour.md, "Second pass".
Night.Opening = {
	-- THE INTRO (2026-12-06: "welcome to the tour of the museum, and then you see the rooms
	-- flashing one by one... so there's context before every game. Just a short intro"): the
	-- Curator welcomes everyone over the Foyer, the rooms flash past, back to the guests
	-- (controllers/Night/intro times its shots to this)
	-- 10 s since 2026-12-21 (was 14; the user: "maybe like 10 seconds... Doesn't have to have all
	-- that chat. But I like the shot with all the rooms"): two lines, the rooms shot kept
	welcome = 10,
	roles = 6, -- (7 till 2026-12-21; Night/reveal's beats take 5.45 s) -- every role card at the same moment, the same length for every role
	-- the cards turn face up this long into "roles" (controllers/Night/reveal: RISE + SHIVER), and
	-- every skeleton takes its colour at that moment (services/Bodies)
	flipAt = 1.55,
}

-- seconds of each stage
Night.Stage = {
	-- LIGHTS ON: time to cross the museum (about 12 s at a run), mend something and get to a safe
	-- (35 for a day; the user, 2026-12-24: "the time for the task is too small. I think it should be
	-- 45 seconds")
	roam = 45,
	flicker = 2.5, -- the lights stutter: the warning. The safes open now, if the tasks are done
	-- LIGHTS OUT ("off for 10")
	blackout = 10,
	-- the moment someone is killed the blackout's clock drops to this: the murderer's time to slip
	-- away (the user, 2026-12-06: "give the killer 3 seconds instead of 2.5")
	afterKill = 3,
	called = 2.8, -- an emergency meeting: who called it, before the ring
	body = 3.5, -- a body reported: everyone frozen, every camera on the bones: "<NAME> IS DEAD"
	ring = 0.6, -- a blink, and everyone stands in the ring
	talk = 15, -- arguing; the caller may ACCUSE someone (the user: "15 seconds to talk, 8 to pick")
	vote = 11, -- pointing the revolver, 8 s, then the CLOSE-UPS (Night.CloseUps), choices locked
	shot = 7.2, -- the count comes out, every revolver that pointed fires, and the bones fly
	-- the Curator draws it out before saying who they were (the user, 2026-12-07: "a bit of
	-- suspense"), then the verdict's stamp: green, the murderer; red, an innocent
	suspense = 2.2,
	verdict = 3.2, -- who they were
}
-- THE KNIVES COME OUT ONLY ONCE IT IS DARK (the user, 2026-12-07: "I hope it doesn't happen even a
-- bit before the lights go off"): this many seconds after the lights go, and back on the belt
-- this long before they come on
Night.KnifeDelay = 0.35
-- the vote's last seconds count down out loud; every choice locks at once at the end
Night.LockCount = 3
-- THE CLOSE-UPS (the user, 2026-12-08: "during the voting, when it's about to wind down, it does
-- like a close up of everyone, almost like a cutscene, like boom boom boom, to raise the angst"):
-- the vote's last this-many seconds, every choice locked, the camera cuts face to face round the
-- ring, quicker and quicker, a thud on each cut, and holds on the most pointed-at (research,
-- docs/skeleton/murder-tour.md, sixteenth pass: cuts shorten as tension builds; a beat of quiet
-- before the shot). controllers/Night/hands.
Night.CloseUps = 3

-- THE SAFES (services/Night/safes), the only safe places in the dark: how many stand open, by how
-- many are left, the murderer counted (the user, 2026-12-24: 3 "until it's 5 people, then it's 2.
-- When it shrinks to 1... obviously 3, then 0 safe zones")
function Night.safesFor(left: number): number
	return if left >= 6 then 3 elseif left == 5 then 2 elseif left == 4 then 1 else 0
end

-- THE TASKS (services/Night/tasks) that must all be done while the lights are on for the safes to
-- open: how many break, by how many are left. About 6 s each; none when there's no safe to open.
function Night.tasksFor(left: number): number
	return if left >= 8 then 4 elseif left >= 5 then 3 elseif left == 4 then 2 else 0
end
Night.TaskLeast = 2.5 -- the server takes no task as done sooner than this after it was started
-- each task's words: on its E, its name over the game, and what to do
Night.TaskWords = {
	toaster = { prompt = "CATCH THE TOAST", how = "Press when the toast is over the plate!" },
	bath = { prompt = "UNBLOCK THE BATH", how = "Plunge! Keep pressing!" },
	mummy = { prompt = "WRAP THE MUMMY", how = "Wrap! Keep pressing!" },
	dino = { prompt = "FIX THE DINOSAUR", how = "Hold to lift. Let go in the green!" },
	rocket = { prompt = "FUEL THE ROCKET", how = "Hold to pump. Let go in the green!" },
	puffer = { prompt = "PUMP THE PUFFERFISH", how = "Pump! Keep pressing!" },
	crate = { prompt = "SHUT THE CRATE", how = "Slam the lid! Keep pressing!" },
	clock = { prompt = "START THE CLOCK", how = "Push when the pendulum is in the middle!" },
	-- (the yacht's own)
	flamingo = { prompt = "PUMP UP THE FLAMINGO", how = "Pump! Keep pressing!" },
	lobster = { prompt = "CATCH THE LOBSTERS", how = "Press when one's under the lid!" },
	cork = { prompt = "POP THE CORK", how = "Hold to shake. Let go in the green!" },
	horn = { prompt = "SOUND THE HORN", how = "Hold for steam. Let go in the green!" },
	anchor = { prompt = "HAUL UP THE ANCHOR", how = "Pull! Keep pressing!" },
	shield = { prompt = "NAIL UP THE SHIELD", how = "Hit when the hammer is over the nail!" },
} :: { [string]: { prompt: string, how: string } }

-- EMERGENCY MEETINGS (the button on everyone's screen, under the minimap; lights on only): this many a round for
-- everyone together, and one each. A reported body isn't counted.
Night.Meetings = { total = 2 }

-- THE CREW BONUS, for bringing a friend (2026-12-08, the user: "what's the benefit of inviting
-- someone? Maybe it doubles your murder chances and your doubloons you get as well"). Researched
-- (Roblox's Friend Referral System, create.roblox.com/docs/production/promotion/referral-system;
-- the Rules of Conduct): reward a friend who really JOINED from your invite
-- (Player:GetJoinData().ReferredByPlayerId), never the act of sending one (spam); once per friend.
-- Both of you get `tours` tours with x`doubloons` tour pay; the one who invited also gets `gift`
-- doubloons. At most `maxBrought` friends ever pay the inviter (alts). (x2 murderer tickets too,
-- till 2026-12-16: "x2 chance is harder... it doesn't feel like a rewarding gift. And it
-- shouldn't be for every invite. It should only be for those invite milestones": a milestone's
-- sure turn replaced it, till 2026-12-19: "remove that sure turn as the murderer".)
Night.Crew = {
	tours = 3,
	doubloons = 2,
	gift = 300,
	maxBrought = 25,
	-- MILESTONES (the user, 2026-12-16: "every invite free something. There should be like rewards
	-- for the number of invites... they can see like the rewards by each number of invites";
	-- "free pet or something, whichever people would want more"): at this many friends who really
	-- joined (Crew.Brought, never invites sent: Roblox's referral rules), the item is yours, worn
	-- at once. Shown in the INVITE window
	-- (controllers/SideMenu/invite).
	-- (the pets' milestones went with the pets, 2026-12-18.) Since 2026-12-19 (the user: "invite
	-- one friend, get the halo. Invite three friends, maybe get some coins. 5 friends, get the
	-- crown... you invite 15 people and they join, you get the times something chance as well. And
	-- it can only activate once... each one is claimed only once"): a hat (`kind`/`id`), doubloons
	-- (`doubloons`) or murderer boosts (`boost`: Night/boost's x5 till you're drawn), each paid
	-- once ever (services/Night/crew, Crew.Claimed). The sure turn as the murderer that came with
	-- every milestone (2026-12-16) is gone.
	milestones = {
		{ friends = 1, kind = "Hats", id = "Halo" },
		{ friends = 3, doubloons = 1500 },
		{ friends = 5, kind = "Hats", id = "Crown" },
		{ friends = 15, boost = 1 },
	},
}

-- THE FIRING SQUAD (the shot): every revolver held on its target this long, then all fire
-- together, within `spread` seconds of each other (a volley)
-- The coin: unsaid since 2026-12-10, the counts show it (was said by the Curator, 2.4 s; a tossed
-- coin on screen was tried on 2026-12-07 and cut the same day).
-- `aim` is also the COUNT'S REVEAL: the votes come out over every skull only now, the doomed one's
-- red (the user, 2026-12-10: "you only see like where you're pointing at... no numbers up top...
-- it spins around... and then now it shows the number and then that person is shot"), so 2 s to
-- read them, not 0.8 (the shot stage grew by the same). 3.5 since the same night: the sights' red
-- lines go up, then who TARGETED whom slips in down the side (controllers/Night/targets; the user:
-- "there should be a few seconds where it shows you like targeted by so and so... so that people can
-- now know and prepare their game plan against them")
Night.Squad = { aim = 3.5, spread = 0.05 }
-- blackouts in a row without a kill: the guests win (the user, 2026-12-24: "three of those intervals,
-- they've lost")
Night.QuietBlackouts = 3
-- ...and the Curator says so this long before the result card shows
Night.QuietWinPause = 2.5
-- seconds from the result to the round's end (then services/Rounds' own Ending): the banner, the
-- credits rolling up and the result card all fit in it (controllers/Night/finale)
Night.EndHold = 7

-- WHO IS THE MURDERER (services/Night/odds): tickets = (tours since you last were + 1) ^ power;
-- whoever has waited cap x the tour's size is drawn for sure. Your chance shows in the lobby.
Night.Odds = { power = 2, cap = 1.5 }

-- THE KNIFE: everyone carries one, only the murderer's kills, and only in the dark, up close
Night.KillRange = 6
Night.KillLeeway = 4 -- extra the server allows for the lag between a screen and its view
Night.StabCooldown = 0.6 -- seconds between swings (anyone's)

-- THE VOTE IN A RING (2026-12-06, third pass: shooting where people stood was "confusing when
-- they clump up"). Everyone on a ring on the open floor nearest the room's middle, facing in, about
-- `spacing` studs apart; tighter (`tight`) when a room is cramped; where they stand only if no ring
-- fits. Seen from the ring, neighbours are 180/n degrees apart, so the sight never has to choose
-- between overlapping bodies (docs/skeleton/murder-tour.md, third pass).
Night.Ring = { spacing = 6, tight = 4.6, least = 7, curatorOut = 5 }
-- the aim: whoever is nearest the middle of the sight, this near it, as far off as a room is long
Night.AimCone = math.cos(math.rad(9))
Night.AimRange = 180

-- THE CURATOR, a stork who greets the guests and stands by at the meetings (services/Night/curator)
Night.Curator = {
	standOff = 10, -- it stands this far in front of the guests, facing them
}

-- THE MURDERER IS WATCHING YOU (controllers/Night/watched): in the dark, the murderer this near
-- you starts your eye and heartbeat. Never says who or which way (the user: "not exposing").
Night.WatchRange = 22
-- the murderer sees the others in the dark this far (a faint outline: controllers/Night/blackout)
Night.MurdererSight = 45

-- GHOSTS (2026-12-06 night, the user: "make a ghost model or we just float above"): they start
-- over the guests' heads and fly free, up to the roof and down (controllers/Night/ghost)
Night.Ghost = {
	hover = 8, -- studs from the floor to a ghost's middle (a standing skeleton's is about 4.4)
	ceiling = 60, -- the highest a ghost flies, studs over the museum's floor level
	bob = 0.35, -- studs up and down, slowly
	fly = 22, -- studs a second
	colour = "#BFE8FF", -- its bones: pale blue, glowing
	edge = "#6F9CC8", -- its outlines
}

-- THE FLOATING COINS (2026-12-07: "everyone sees their own. No like bag or limits... One coin is just
-- one coin"; services/Night/coins, controllers/Night/coins): this many each every time the lights come
-- on, spread over the whole map, floating this high, picked up this near (the server allows
-- `reach`, a little more than the screen's own `touch`)
Night.Coins = { each = 18, height = 4, touch = 3.4, reach = 7.5 }

-- DOUBLOONS at the end of a tour (the user, 2026-12-05). Cut on 2026-12-09 (the user: "Just 50 for
-- participating, even as like a ghost, bro. It's like crazy. Person should probably be earning
-- 30"): a guest on the winning side, alive or a ghost, now gets 5 + 25 = 30 (was 10 + 40 = 50);
-- the rest cut about as much. The floating coins stay 9 a room (the user's own number).
Night.Pay = {
	played = 5, -- everyone who took part (was 10)
	survivor = 15, -- the last innocent standing when the murderer wins (was 25)
	innocentsWin = 25, -- every innocent, when the murderer is shot (was 40)
	murdererWins = 40, -- the murderer, when they win (they lasted the whole tour; was 60)
	betVictim = 3, -- a ghost who called the next victim (was 5)
}

-- EVERY SKELETON ITS OWN BONE COLOUR, no two alike in a server (the user, 2026-12-05: "make sure
-- that with the customization, people stand out for sure"). Bare bones, no clothes (2026-12-06,
-- like Among Us's crewmates): the colour is how you tell them apart. TWELVE (a full server), each
-- far from the others, with names anyone says across a room (2026-12-06: "magenta is too hard...
-- use colors that are not similar to each other... the rainbow colors... have no white skeleton").
-- Said as just the name ("BLUE"), never "blue bones". No Black (2026-12-07: "let's not do color
-- black": a black skeleton with black outlines read muddy): Teal, a deep blue-green, darker than
-- Cyan the way Green is darker than Lime.
Night.BoneColours = {
	{ name = "Red", hex = "#E8303F" },
	{ name = "Orange", hex = "#FF8A1F" },
	{ name = "Yellow", hex = "#FFD92E" },
	{ name = "Lime", hex = "#9BEA3A" },
	{ name = "Green", hex = "#1E9E4A" },
	{ name = "Cyan", hex = "#3FE0E8" },
	{ name = "Blue", hex = "#2F5BFF" },
	{ name = "Purple", hex = "#8E4BFF" },
	{ name = "Pink", hex = "#FF7BC6" },
	{ name = "Brown", hex = "#7A4A24" },
	{ name = "Teal", hex = "#0E8088" },
	{ name = "Gray", hex = "#A3A3AE" },
}

-- THE LOBBY'S BONES: everyone plain bone white until a tour deals the colours (services/Bodies)
Night.LobbyBone = "#EFE7D6"

-- STUDIO TESTING: walking test skeletons fill the round (services/Night/bots). 9 + the tester =
-- a full 10-player server (Tuning.MaxPlayers; 12 until 2026-12-07), the user: "so I can see what
-- happens with the maximum number". workspace attribute "NightBots" overrides it for a smaller test.
Night.BotsInStudio = 9

-- LIVE (2026-12-10, the user: "an empty lobby, people will just leave again"): bots fill a tour up
-- to `fill` guests when there aren't that many players, and up to `lobby` of them walk about the
-- lobby between tours (fewer as players come; none once `fill` players are in). Night/bots.
-- (`lobby` a range: now this many, now that, as they come and go; the user, 2026-12-10, "sometimes 3
-- sometimes 6")
Night.Bots = { fill = 8, lobby = { 3, 6 } }

-- HOW OFTEN THE BOTS SEE THROUGH THE MURDERER, by the tour's vote: the 1st, 2nd, 3rd and on. Rolled
-- once a vote for all of them; when they don't, they all suspect someone else who stood by the
-- body (the user, 2026-12-17: "The bot also usually gets the murderer like in the first round so
-- fast... It should at least be on the second or the third... I'm not saying it shouldn't happen.
-- I'm just saying like not as often as it does"). Players' own votes are their own.
Night.BotRead = { 0.05, 0.35, 0.6 }

-- the Studio test panel (controllers/Night/admin; never in the live game): off from 2026-12-11,
-- back on 2026-12-23 for filming (pick your role and colour); false takes it away
Night.TestPanel = true

-- THE MURDERER BOOST (services/Night/boost): a developer product, x`times` your tickets in the
-- murderer draw until you're the murderer. `product` 0 until it's made in the Creator Hub (the
-- button says SOON and nothing is prompted).
Night.Boost = { product = 3747770611, robux = 99, times = 5 }

-- 2X DOUBLOONS (the user, 2026-12-21: "premium players get X2 doubloons... and then we also make
-- a game pass for it"; then "Premium players can get 1.5x... That's too much. So when they stack,
-- it's only 3x"): the 2X DOUBLOONS pass adds one more lot of the tour's pay and Roblox Premium
-- half a lot (`premium`), on top of each other and of the Skull Club, the whole never past `most`
-- times the pay. Everything stacks (the user, 2026-12-22: "if premium players also buy the double
-- pass and the Skull Club... They should benefit from all the benefits"; it was capped at x3, so
-- Premium added nothing to Club + pass): Club x2 + pass + Premium half = x3.5. `pass`: the game
-- pass id, `robux` the price to show till Roblox says this player's own.
Night.Double = { pass = 2129470545, robux = 999, premium = 0.5, most = 3.5 }

return Night
