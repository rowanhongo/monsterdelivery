--!strict
-- config/Patches
--
-- Patches: badges a player earns and shows on their Station board. 3 are displayed (4 for
-- Delivery Club members). 15 launch milestone patches, plus Founding Courier (pack),
-- Wacky (pass), Club (subscription), and the Locker patch (locker calendar Day 30).
--
-- Stat + Threshold say what earns it; Source says where non-milestone patches come from.
--
-- SPECIES PATCHES (D10): the first delivery of each species earns a patch SHAPED LIKE THAT
-- MONSTER. They are generated from content/species, not listed here. Some special patches
-- (Mythic, Cosmic, Secret and event ones) get extra-cool designs.

export type Patch = {
	Id: string,
	Name: string,
	Stat: string?, -- the counter it watches (Data profile Stats/DaysWorked/... field)
	Threshold: number?,
	Source: string?, -- "Pack" | "Pass" | "Subscription" | "Locker" for bought/granted patches
	Description: string,
}

local Patches = {}

Patches.DisplaySlots = 3
Patches.ClubDisplaySlots = 4

Patches.ById = {
	FirstDelivery = {
		Id = "FirstDelivery",
		Name = "First Delivery",
		Stat = "Deliveries",
		Threshold = 1,
		Description = "Deliver your first baby.",
	},
	TownCourier = {
		Id = "TownCourier",
		Name = "Town Courier",
		Stat = "BigDelivery:town",
		Threshold = 1,
		Description = "Finish Town's Big Delivery.",
	},
	RiverCourier = {
		Id = "RiverCourier",
		Name = "River Courier",
		Stat = "BigDelivery:river",
		Threshold = 1,
		Description = "Finish River's Big Delivery.",
	},
	LavaCourier = {
		Id = "LavaCourier",
		Name = "Lava Courier",
		Stat = "BigDelivery:lava",
		Threshold = 1,
		Description = "Finish Lava's Big Delivery.",
	},
	SpecialAgentOzo = {
		Id = "SpecialAgentOzo",
		Name = "Special Agent Ozo",
		Stat = "TungBurped",
		Threshold = 100,
		Description = "Burp away 100 TUNG ambushes.",
	},
	BurpMaster = {
		Id = "BurpMaster",
		Name = "Burp Master",
		Stat = "TungBurpsTotal",
		Threshold = 500,
		Description = "Burp 500 times.",
	},
	SCollector = {
		Id = "SCollector",
		Name = "S Collector",
		Stat = "SCount",
		Threshold = 25,
		Description = "Earn 25 S grades.",
	},
	SPlusLegend = {
		Id = "SPlusLegend",
		Name = "S+ Legend",
		Stat = "SPlusCount",
		Threshold = 25,
		Description = "Earn 25 S+ grades.",
	},
	ShinyHunter = {
		Id = "ShinyHunter",
		Name = "Shiny Hunter",
		Stat = "ShinyHatched",
		Threshold = 1,
		Description = "Hatch a Shiny baby.",
	},
	GoldenTouch = {
		Id = "GoldenTouch",
		Name = "Golden Touch",
		Stat = "GoldenHatched",
		Threshold = 1,
		Description = "Hatch a Golden baby.",
	},
	SecretKeeper = {
		Id = "SecretKeeper",
		Name = "Secret Keeper",
		Stat = "LostCocoonsFound",
		Threshold = 1,
		Description = "Find a lost cocoon.",
	},
	Twins = {
		Id = "Twins",
		Name = "Twins",
		Stat = "TwinsHatched",
		Threshold = 1,
		Description = "Hatch Twins in a Team Mission.",
	},
	Reborn = {
		Id = "Reborn",
		Name = "Reborn",
		Stat = "Rebirths",
		Threshold = 1,
		Description = "Rebirth once.",
	},
	WeekWorker = {
		Id = "WeekWorker",
		Name = "Week Worker",
		Stat = "DaysWorked",
		Threshold = 7,
		Description = "Work 7 different days.",
	},
	MonthWorker = {
		Id = "MonthWorker",
		Name = "Month Worker",
		Stat = "DaysWorked",
		Threshold = 30,
		Description = "Work 30 different days.",
	},

	FoundingCourier = {
		Id = "FoundingCourier",
		Name = "Founding Courier",
		Source = "Pack",
		Description = "From the Founding Courier pack.",
	},
	Wacky = {
		Id = "Wacky",
		Name = "Wacky",
		Source = "Pass",
		Description = "Owns the Wacky Panel.",
	},
	Club = {
		Id = "Club",
		Name = "Club",
		Source = "Subscription",
		Description = "Delivery Club member.",
	},
	Locker = {
		Id = "Locker",
		Name = "Locker Luck",
		Source = "Locker",
		Description = "Day 30 of the locker calendar.",
	},
} :: { [string]: Patch }

return Patches
