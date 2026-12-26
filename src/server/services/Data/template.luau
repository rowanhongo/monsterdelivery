--!strict
-- Data/template  (server-only)
--
-- The DEFAULT profile every new player starts with, and the shape ProfileStore's
-- Reconcile() fills gaps from. The type lives in shared/types/Profile.luau.
--
-- Adding a field here gives existing players that default on their next load (no
-- migration needed). Removing a field does NOT delete it from existing profiles --
-- Reconcile only fills, never prunes; a removal needs a step in migrations.luau.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ProfileTypes = require(ReplicatedStorage.Shared.types.Profile)

local template: ProfileTypes.ProfileData = {
	SchemaVersion = ProfileTypes.SCHEMA_VERSION,

	-- Tips are the gems (the run's currency); stars are in Progress
	Tips = 0,
	Doubloons = 0, -- Skullduggery's coins, picked up in rounds (services/Doubloons)
	-- what you've bought and what you wear (config/Cosmetics, services/Wardrobe); "" = the free one
	Cosmetics = {
		Owned = {},
		Hat = "",
		Knife = "",
		Revolver = "",
	},
	-- Skullduggery's records, for the lobby's leaderboards (services/Records)
	Records = {
		Kills = 0,
		Wins = 0,
		Earned = 0,
		Caught = 0,
		Tours = 0,
		Survived = 0,
		LastGuest = 0,
		MurderWins = 0,
		Calls = 0,
		Tasks = 0,
		Picked = 0,
	},
	-- this hour's shop (services/Shop/stock): the hour it was rolled for, and what's in it
	Shop = { Hour = 0, Stock = "" },
	-- the daily rewards and the missions (services/Rewards); it adds Seen (os.time, last in) and
	-- Back (a welcome back gift's doubloons, waiting) as they come, and the free gun's Favorite,
	-- Group, Asks (times it asked by itself) and AskedOn (the day it last did)
	Rewards = { Day = 0, On = -1, Weeks = 0, Paid = {} },
	-- the arrival guide's lessons already shown, once ever each: on (a tour is on), soon (one is
	-- about to start), waiting (too few players) (controllers/Arrival/guide, services/Rounds)
	Taught = {},
	-- the Crew bonus for bringing a friend (services/Night/crew)
	-- (Claimed: the milestones paid, by their friend count as a string, config/Night.Crew)
	Crew = { Tours = 0, Counted = false, Brought = 0, Claimed = {} },
	-- each event's own money, by its id (config/Event.Id): { Canes, Day = the last day its first
	-- tour's bonus was paid } (services/Shop/event)
	Events = {},
	-- the SKULL CLUB subscription (services/Club): the months paid out (by their start, os time as
	-- a string) and the doubloons waiting to be claimed
	Club = { Cycles = {}, Waiting = 0 },
	KillerPity = 0, -- rounds since last the killer (services/Night/roles)
	KillerBoosts = 0, -- murderer boosts held, used one per turn as the murderer (services/Night/boost)
	MurdererTurns = 0, -- sure turns as the murderer, bought and not yet had (services/Night/boost)
	-- a new player's first turns as the murderer (services/Night/odds): rounds they've been dealt
	-- into, and how many of the two they've had
	MurdererStart = { Rounds = 0, Had = 0 },
	WasKiller = false,
	WingPower = 0, -- trained at the Sky Trampoline, opens stops (never spent)
	Rebirths = 0,

	NextItemId = 1,

	BoxSlots = 1, -- ? boxes you can carry on a run (more bought with stars, capped by rebirth)
	Boxes = {}, -- island -> unopened boxes waiting at your Unboxer
	StopsUnlocked = 1,
	StopsDone = 0, -- the furthest stop delivered to: the next stop opens only after it
	Houses = {},
	Routes = {},

	Stats = {
		Deliveries = 0,
		SCount = 0,
		SPlusCount = 0,
		TungBurped = 0,
		TungBurpsTotal = 0,
	},

	DaysWorked = {
		Count = 0,
		LastDay = 0,
	},
	Locker = {
		Unlocked = 0,
		LastUnlockDay = 0,
		Uncollected = {},
	},

	Vehicles = {}, -- the first one bought is the skateboard

	BabyBook = {},
	BookPagesClaimed = {},
	Patches = {
		Owned = {},
		Displayed = {},
	},

	Timed = {},
	Inventory = {},

	Tutorial = {
		Step = 0,
		Done = false,
	},
	-- your pod: whether you've unlocked it on day one
	Base = {
		Unlocked = false,
	},
	-- level (unlocks islands), XP toward the next level, stars (a reward to spend)
	Progress = {
		Level = 1,
		Xp = 0,
	},

	-- the Babydex (special combos built, by id) and which milestones have paid
	Babydex = {},
	DexPaid = {},

	-- odd moves written down by services/AntiCheat (nothing is done about them: a name to watch)
	Suspicion = { Count = 0, Last = 0, Why = {} },

	AudioSettings = {
		Music = 1,
		Sfx = 1,
	},
	KeyBindings = {},

	PurchaseIds = {},
}

return template
