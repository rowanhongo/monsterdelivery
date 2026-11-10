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
local Upgrades = require(ReplicatedStorage.Shared.config.Upgrades)

local template: ProfileTypes.ProfileData = {
	SchemaVersion = ProfileTypes.SCHEMA_VERSION,

	-- Tips are the only currency. A new player starts with none and buys a Common cocoon
	-- after the tutorial's free cocoon delivery.
	Tips = 0,
	Rebirths = 0,
	BabyIncFreeUsed = 0,

	Cocoons = {},
	NextItemId = 1,
	Incubators = {
		Owned = 1, -- the free first incubator
		Slots = {},
	},
	Crib = {
		Capacity = Upgrades.Crib.StartCapacity,
		Babies = {},
	},
	SpeedUps = {
		Day = 0,
		FreeUsed = 0,
		Paid = 0,
	},

	Islands = { town = true },
	Houses = {},
	BigDeliveryDone = {},
	Routes = {},

	Stats = {
		Deliveries = 0,
		SCount = 0,
		SPlusCount = 0,
		TungBurped = 0,
		TungBurpsTotal = 0,
		LostCocoonsFound = 0,
		ShinyHatched = 0,
		GoldenHatched = 0,
		TwinsHatched = 0,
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

	Jobs = {
		Owned = {},
		Equipped = {},
		Deliveries = {},
	},
	Gear = {},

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

	AudioSettings = {
		Music = 1,
		Sfx = 1,
	},
	KeyBindings = {},

	PurchaseIds = {},
}

return template
