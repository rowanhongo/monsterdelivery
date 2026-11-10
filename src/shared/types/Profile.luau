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

Profile.SCHEMA_VERSION = 1

-- A cocoon the player owns but has not placed. `Island` + `Rarity` decide what can hatch.
export type CocoonItem = {
	Id: string, -- unique per player, e.g. "e17"
	CocoonId: string, -- shared/config/Cocoons key, e.g. "town_rare"
	Source: string, -- "Shop" | "Locker" | "LostCocoon" | "Reward" | "Robux" | "Gift"
	AcquiredAt: number, -- unix seconds
}

-- A cocoon sitting in an incubator.
export type IncubatorSlot = {
	Cocoon: CocoonItem,
	PlacedAt: number, -- unix seconds
	ReadyAt: number, -- unix seconds; PlacedAt + warm time (halved with 2x Warm Speed)
}

-- A hatched baby waiting in the crib.
export type Baby = {
	Id: string,
	SpeciesId: string, -- shared/content/species key
	Variant: string, -- "Normal" | "Shiny" | "Golden"
	Twins: boolean,
	HatchedAt: number,
}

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

	Tips: number,
	Rebirths: number,
	BabyIncFreeUsed: number, -- free sends to Baby Inc used so far (D55, D56)

	Cocoons: { CocoonItem },
	NextItemId: number,
	Incubators: {
		Owned: number, -- how many incubator slots are bought/unlocked
		Slots: { [string]: IncubatorSlot }, -- keyed by slot index as a string
	},
	Crib: {
		Capacity: number,
		Babies: { Baby },
	},
	SpeedUps: {
		Day: number, -- UTC day the free count below belongs to
		FreeUsed: number,
		Paid: number, -- bought and not yet used
	},

	Islands: { [string]: boolean }, -- unlocked island ids
	Houses: { [string]: { [string]: boolean } }, -- island -> house index -> delivered at least once
	BigDeliveryDone: { [string]: boolean },
	Routes: { [string]: RouteRecord },

	Stats: {
		Deliveries: number,
		SCount: number,
		SPlusCount: number,
		TungBurped: number,
		TungBurpsTotal: number,
		LostCocoonsFound: number,
		ShinyHatched: number,
		GoldenHatched: number,
		TwinsHatched: number,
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

	Jobs: {
		Owned: { [string]: boolean },
		Equipped: { string },
		Deliveries: { [string]: number }, -- per job, for job levels
	},
	Gear: { [string]: number }, -- gear id -> count carried (max 2 in total)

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
	},

	AudioSettings: { Music: number, Sfx: number },
	KeyBindings: { [string]: string },

	PurchaseIds: { string },
}

-- What the client is allowed to see of its own profile.
export type ClientProfile = {
	Tips: number,
	Rebirths: number,
	Cocoons: { CocoonItem },
	Incubators: { Owned: number, Slots: { [string]: IncubatorSlot } },
	Crib: { Capacity: number, Babies: { Baby } },
	SpeedUps: { Day: number, FreeUsed: number, Paid: number },
	Islands: { [string]: boolean },
	Houses: { [string]: { [string]: boolean } },
	BigDeliveryDone: { [string]: boolean },
	Routes: { [string]: RouteRecord },
	Stats: { [string]: number },
	DaysWorked: { Count: number, LastDay: number },
	Locker: { Unlocked: number, LastUnlockDay: number, Uncollected: { number } },
	Jobs: { Owned: { [string]: boolean }, Equipped: { string }, Deliveries: { [string]: number } },
	Gear: { [string]: number },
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
