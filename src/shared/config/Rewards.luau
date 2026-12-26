--!strict
-- config/Rewards  (shared)  Skullduggery
--
-- THE DAILY REWARDS and THE MISSIONS (the user, 2026-12-07: "for your first day reward, everyone
-- should get their sculpet for free... And then there's like rewards every 7 days you log in with
-- different ones"; "rewards should show the 7-day rewards and records when you achieve give coins
-- as well, its basically missions"). services/Rewards pays; controllers/Rewards shows them (the side
-- menu's REWARDS and RECORDS).
--   * DAILY: one reward a day, claimed by pressing it. Each claim walks the week (1 to 7, then
--     round again). A day is a UTC day (Cosmetics.today).
--     SOMETHING TO WEAR EVERY DAY (the user, 2026-12-08: "It can't just be coins. It has to be
--     something cool every day. So maybe the first day a pet, second day a knife, third day a hat,
--     fourth day a pistol. Fifth day another knife... the 6th day we can do the doubloons... the
--     7th day now, the best prize"): every item is reward-only (never sold), so a week of logging
--     in is the only way to wear them; each becomes doubloons (`instead`) once you have it. Day 7
--     is the best, a LEGENDARY knife.
--     THE FIRST THING YOU SEE (the user, 2026-12-10: "if someone joins... they should get the daily
--     reward pop up... we give time so we don't force them to go spectate immediately... Once
--     they're done with the daily reward, now we get them to click watch"): claimable from the
--     moment you're in, its window opens as the loading screen goes, before the Curator's guide
--     (controllers/Arrival). A tour about to start goes first; the window opens after it. (Till
--     then it waited for your first tour: "many people won't stay though, so it should be the
--     first round"; but with tours back to back it never came up.)
--     A MISSED DAY KEEPS YOUR PLACE (research, docs/skeleton/murder-tour.md, sixteenth pass:
--     starting over reads as a punishment, and players quit): away `grace` days or fewer, you go
--     on from where you were; longer, the week starts over.
--   * MISSIONS: every record (services/Records) has steps; reach one and its doubloons wait to be
--     claimed in RECORDS. Spending never lowers a record, so a step once reached stays reached.

export type Item = { kind: string, id: string }
export type Day = { doubloons: number?, item: Item?, week7: boolean?, instead: number? }
export type Mission = { stat: string, title: string, steps: { { at: number, pay: number } } }

local Rewards = {}

-- (all doubled on 2026-12-10, with the shop's new prices: config/Cosmetics)
-- REARRANGED 2026-12-16 (the user: "add another pet day, rearrange the daily rewards"; the
-- karambit and the butterfly "can only be got from daily rewards"): two pets, a knife, a hat, a
-- revolver, the karambit, and the butterfly as the first week's best.
-- THE PETS' DAYS PAY DOUBLOONS (2026-12-18; the user, the pets gone: "those rewards with pets replace
-- with 50 and 100 coin rewards"): the first and the fourth.
Rewards.Week = {
	{ doubloons = 50 },
	{ item = { kind = "Knife", id = "Camo" }, instead = 250 },
	{ item = { kind = "Hats", id = "Candle" }, instead = 300 },
	{ doubloons = 100 },
	{ item = { kind = "Revolver", id = "Jungle" }, instead = 400 },
	{ item = { kind = "Knife", id = "Karambit" }, instead = 500 },
	{ week7 = true, instead = 2000 },
} :: { Day }

-- the seventh day's prize, by week round (the first week the first one); all won: doubloons
Rewards.Week7 = {
	{ kind = "Knife", id = "Butterfly" },
} :: { Item }

-- THE FREE GUN (the user, 2026-12-25: "someone likes and favorites the game, they get... the glacier
-- gun... It's only available to like favorite and follow the group if we should make the group"):
-- for favoriting the game, joining the group once there is one, and a like. A LIKE can't be seen by a
-- game (Roblox has no call for it), so that step takes the player's word (the user, the same day:
-- "they should definitely have to like and favorite to get it").
-- `group`: the Roblox group's id; 0 while there's none, and that step isn't shown
-- `asks`: how many times it may come up by itself, after a round and once a day at most ("we don't
-- spam them... we ask them after they've done one round")
Rewards.Free = { kind = "Revolver", id = "Glacier", group = 0, asks = 3 }

-- the game's Roblox badges (services/Badges)
Rewards.Badges = { welcome = 153976286046218 }

-- days since your last claim that still go on from your place (more: the week starts over)
Rewards.Grace = 3

-- THE RECORDS' MISSIONS: one line per record, its steps rising (the record's number to reach, the
-- doubloons it pays). One step shows at a time; claim it and the next comes up (the user,
-- 2026-12-19: "come up with really good records that make sense. About maybe 50 of them, varying
-- variety, so that they take us for a while... do 1 tour, [claim], do 5 tours"). 53 steps over 11
-- records: playing, winning, staying alive, the murderer's side, the ghosts' calls, the coins.
-- (A record's paid count is kept per record, services/Rewards: steps added at the end are safe;
-- changing an earlier step's number moves no one's place.)
Rewards.Missions = {
	{
		stat = "Tours",
		title = "Go on tours",
		steps = {
			{ at = 1, pay = 20 },
			{ at = 5, pay = 60 },
			{ at = 15, pay = 150 },
			{ at = 40, pay = 300 },
			{ at = 100, pay = 600 },
			{ at = 250, pay = 1200 },
		},
	},
	{
		stat = "Wins",
		title = "Win tours",
		steps = {
			{ at = 1, pay = 50 },
			{ at = 5, pay = 120 },
			{ at = 15, pay = 250 },
			{ at = 40, pay = 500 },
			{ at = 100, pay = 1000 },
		},
	},
	{
		stat = "Survived",
		title = "Make it out alive",
		steps = {
			{ at = 1, pay = 40 },
			{ at = 5, pay = 100 },
			{ at = 15, pay = 220 },
			{ at = 40, pay = 450 },
			{ at = 100, pay = 900 },
		},
	},
	{
		stat = "LastGuest",
		title = "Be the last guest standing",
		steps = {
			{ at = 1, pay = 80 },
			{ at = 3, pay = 160 },
			{ at = 10, pay = 400 },
			{ at = 25, pay = 900 },
		},
	},
	{
		stat = "Caught",
		title = "Vote out the murderer",
		steps = {
			{ at = 1, pay = 50 },
			{ at = 3, pay = 100 },
			{ at = 10, pay = 250 },
			{ at = 25, pay = 500 },
			{ at = 60, pay = 1100 },
		},
	},
	{
		stat = "Kills",
		title = "Murder as the murderer",
		steps = {
			{ at = 1, pay = 50 },
			{ at = 5, pay = 120 },
			{ at = 15, pay = 250 },
			{ at = 40, pay = 500 },
			{ at = 100, pay = 1100 },
		},
	},
	{
		stat = "MurderWins",
		title = "Win as the murderer",
		steps = {
			{ at = 1, pay = 100 },
			{ at = 3, pay = 200 },
			{ at = 10, pay = 450 },
			{ at = 25, pay = 900 },
			{ at = 50, pay = 1600 },
		},
	},
	{
		stat = "Calls",
		title = "As a ghost, call the victim",
		steps = {
			{ at = 1, pay = 40 },
			{ at = 5, pay = 120 },
			{ at = 15, pay = 300 },
			{ at = 40, pay = 700 },
		},
	},
	{
		stat = "Tasks",
		title = "Do the tasks",
		steps = {
			{ at = 3, pay = 40 },
			{ at = 20, pay = 120 },
			{ at = 75, pay = 300 },
			{ at = 250, pay = 700 },
		},
	},
	{
		stat = "Picked",
		title = "Pick up doubloons on tours",
		steps = {
			{ at = 50, pay = 30 },
			{ at = 250, pay = 80 },
			{ at = 1000, pay = 200 },
			{ at = 3000, pay = 450 },
			{ at = 10000, pay = 1000 },
		},
	},
	{
		stat = "Earned",
		title = "Earn doubloons",
		steps = {
			{ at = 250, pay = 50 },
			{ at = 1000, pay = 150 },
			{ at = 5000, pay = 500 },
			{ at = 20000, pay = 1200 },
			{ at = 50000, pay = 2500 },
		},
	},
} :: { Mission }

-- WELCOME BACK (the user, 2026-12-07, thirteenth pass: "if a player is away for more than 7 days
-- add a welcome back"; the reference: "Welcome back, NAME! Here's a free ... just for you! Claim"):
-- back after `away` seconds or more since you were last in, a gift of doubloons waits to be
-- claimed (services/Rewards; controllers/Rewards shows it in the lobby).
Rewards.WelcomeBack = { away = 7 * 24 * 3600, doubloons = 400 }

-- the day of the week (1-7) you'd claim on `today`, after claiming day `last` on day number `on`
function Rewards.next(last: number, on: number, today: number): number
	if on >= 0 and today - on <= Rewards.Grace then
		return (last % 7) + 1
	end
	return 1
end

return Rewards
