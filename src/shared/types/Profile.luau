--!strict
-- types/Profile
--
-- The SHAPE of saved player data. The defaults live server-side in
-- server/services/Data/template.luau; the client only ever sees ClientProfile, which the
-- Data service builds field by field (fail closed: a new saved field is invisible to the
-- client until deliberately added there).
--
-- Bump SCHEMA_VERSION only for a change Reconcile cannot do on its own (a rename, a moved
-- field, a changed meaning) and add a matching step to Data/migrations.luau. Adding a new
-- field with a default needs neither: Reconcile fills it in.

local Profile = {}

Profile.SCHEMA_VERSION = 2

-- Best result on one route. Keyed by "<island>:<house>:<routeIndex>".
export type RouteRecord = {
	BestTime: number?, -- seconds, any run
	BestSTime: number?, -- seconds, best time that earned S (what S+ has to beat)
	BestGrade: string?,
	Completed: boolean,
	FirstSRewarded: boolean, -- Secret routes: the one-time Legendary cocoon
	FirstSPlusRolled: boolean, -- Secret routes: the one-time 5% Shiny Legendary roll
}

export type ProfileData = {
	SchemaVersion: number,

	WingPower: number, -- trained at the Sky Trampoline; opens stops (config/WingPower)
	Tips: number,
	Doubloons: number, -- Skullduggery's coins (services/Doubloons)
	-- bought ("Hats/Bowler" = true) and worn (an id, "" for none / the free one): services/Wardrobe
	Cosmetics: {
		Owned: { [string]: boolean },
		Hat: string,
		Knife: string,
		Revolver: string,
	},
	-- Skullduggery's records for the leaderboards (services/Records)
	Records: { Kills: number, Wins: number, Earned: number, Caught: number, Tours: number },
	-- this hour's shop (services/Shop/stock): the hour rolled for, "Kind/Id,..." in it
	Shop: { Hour: number, Stock: string },
	-- the daily rewards and the missions (config/Rewards, services/Rewards): the week's day last
	-- claimed (0 never), the day number it was claimed on, weeks finished, each record's steps paid
	Rewards: { Day: number, On: number, Weeks: number, Paid: { [string]: number } },
	-- the Crew bonus (config/Night.Crew, services/Night/crew): tours left at x2, whether this
	-- player's own referred join was counted, how many friends they've brought
	Crew: { Tours: number, Counted: boolean, Brought: number, Claimed: { [string]: boolean } },
	-- each event's own money, by config/Event.Id (services/Shop/event)
	Events: { [string]: { Canes: number, Day: number } },
	KillerPity: number, -- rounds since you were last the killer: your weight in the draw is 1 + this
	KillerBoosts: number, -- murderer boosts held: x5 your draw until you're the murderer (services/Night/boost)
	MurdererTurns: number, -- sure turns as the murderer, bought and not yet had (services/Night/boost)
	MurdererStart: { Rounds: number, Had: number }, -- a new player's first turns (services/Night/odds)
	Suspicion: { Count: number, Last: number, Why: { [string]: number } }, -- (services/AntiCheat)
	WasKiller: boolean, -- the killer last round: never twice in a row
	Rebirths: number,

	NextItemId: number,

	BoxSlots: number, -- ? boxes carried per run (D81)
	EquippedItem: string?, -- the one item your next run uses (used up as the run starts)
	Boxes: { [string]: number }, -- island -> unopened boxes
	StopsUnlocked: number, -- Jungle Town stops opened on the Route Board (1 free; more bought with gems)
	Houses: { [string]: { [string]: boolean } }, -- island -> house index -> delivered at least once
	Routes: { [string]: RouteRecord },

	Stats: {
		Deliveries: number,
		SCount: number,
		SPlusCount: number,
		TungBurped: number,
		TungBurpsTotal: number,
	},

	DaysWorked: {
		Count: number,
		LastDay: number, -- UTC day number of the last login that counted
	},
	-- The 30-day locker calendar (config/LockerRewards). Progress only moves on a new UTC
	-- login day, so a missed day pauses it; it never resets.
	Locker: {
		Unlocked: number, -- total calendar days ever unlocked; next day = Unlocked % 30 + 1
		LastUnlockDay: number, -- UTC day number of the last unlock
		Uncollected: { number }, -- calendar days (1-30) unlocked but not yet collected
	},

	Vehicles: { [string]: boolean }, -- owned vehicles (bought in the shop); none at first
	EquippedVehicle: string?, -- the one parked on your pod's pad, ridden on runs

	BabyBook: { [string]: { Normal: boolean, Shiny: boolean, Golden: boolean, Twins: boolean } },
	BookPagesClaimed: { [string]: boolean },
	Patches: {
		Owned: { [string]: number }, -- patch id -> unix seconds earned
		Displayed: { string },
	},

	Timed: { [string]: number }, -- timed effects -> unix seconds they end ("DoubleTips", "DoubleWarm")
	Inventory: { [string]: number }, -- consumables: boosts, Lucky Hatch, Mystery Parcels

	Tutorial: {
		Step: number,
		Done: boolean,
		-- the guide after day one: "Shop" (buy wheels) -> "Equip" -> done; "Place" for the
		-- first souvenir; "Done" once each is through (Tutorial client controller)
		Guide: string?,
	},
	Base: { Unlocked: boolean },
	Progress: { Level: number, Xp: number },
	Babydex: { [string]: boolean },
	DexPaid: { [string]: boolean },

	AudioSettings: { Music: number, Sfx: number },
	KeyBindings: { [string]: string },

	PurchaseIds: { string },
}

-- What the client is allowed to see of its own profile.
export type ClientProfile = {
	Tips: number,
	Rebirths: number,
	Houses: { [string]: { [string]: boolean } },
	Routes: { [string]: RouteRecord },
	Stats: { [string]: number },
	DaysWorked: { Count: number, LastDay: number },
	Locker: { Unlocked: number, LastUnlockDay: number, Uncollected: { number } },
	BabyBook: { [string]: { Normal: boolean, Shiny: boolean, Golden: boolean, Twins: boolean } },
	BookPagesClaimed: { [string]: boolean },
	Patches: { Owned: { [string]: number }, Displayed: { string } },
	Timed: { [string]: number },
	Inventory: { [string]: number },
	Tutorial: { Step: number, Done: boolean },
	AudioSettings: { Music: number, Sfx: number },
	KeyBindings: { [string]: string },
}

return Profile
