--!strict
-- config/Tuning
--
-- Every gameplay number that is not an item table: server shape, movement, runs, TUNG,
-- Tips formula, Team Missions, Baby Book, Wacky Panel. Item tables live in their own
-- config modules. Units are in each comment.

local Tuning = {}

Tuning.Server = {
	MaxPlayers = 12,
	Stations = 12,
	MaxPartySize = 4, -- you + up to 3 friends
}

Tuning.CocoonShop = {
	RestockSeconds = 5 * 60, -- on the UTC clock; util/Clock.restockIndex uses this
}

Tuning.Movement = {
	WalkSpeed = 42, -- studs/second (D72: doubled for the stork; D33: 18.4 still felt slow), base, before rebirth/job/VIP bonuses
	-- No stamina.
}

Tuning.Run = {
	DizzySeconds = 2, -- after a hit or fall, then back to the start of the lane
	-- Ratios in config/Grades; T multiplier in config/Generator.
}

Tuning.Tung = {
	WalkingChance = 0.5, -- 50% of Walking runs have one ambush
	SecretAmbushes = 1, -- always on Secret
	BigDeliveryAmbushes = 2,
	TeamAmbushes = 0, -- never in Team
	BurpWindowSeconds = 1.5,
	BarricadeBurps = 5, -- a missed BURP leaves a barricade broken with 5 burps
	-- "TUNG bonus" in the Tips formula is not given a number in the spec: placeholder.
	BurpBonusTips = 0,
}

Tuning.LostCocoon = {
	SecretRunChance = 0.03, -- per Secret run
	-- With Cocoon Magnet it becomes 0.12 (config/Boosts). Cocoon Hunter / gear add on top.
}

-- Tips = species Tips x grade x variant x (1 + 0.05 x rebirths) x 2x pass x Club 1.4
--        x Golden Bottle 3 + TUNG bonus; then x2 again with the 19-Robux Double Tips.
-- (Multipliers live with their owners: Grades, Cocoons.Variants, Rebirths, Products, Boosts.)
Tuning.Tips = {
	-- Timed 2x Tips (Locker reward) stacks as another x2 while active.
	TimedDoubleMultiplier = 2,
	TimedDoubleWarmMultiplier = 2, -- warm speed while 2x Warm is active
}

Tuning.TeamMission = {
	MinPlayers = 2,
	MaxPlayers = 4,
	-- The cradle moves at this fraction of walk speed, by team size.
	CradleSpeedBySize = { [2] = 0.8, [3] = 0.9, [4] = 1.0 },
	-- A jump happens only when every member presses within this many seconds.
	JumpSyncWindowSeconds = 0.5,
	-- Countdown = this x the Team route's T.
	CountdownMultiplier = 1.5,
	-- Success pays Twins Tips x (1 + this x teammates).
	TipsBonusPerTeammate = 0.1,
	RetryCostTips = 0,
}

Tuning.BabyBook = {
	SlotsPerIsland = 39, -- one per species (D10)
	-- Page reward for completing one island page in each variant.
	PageRewardsTips = {
		Normal = 50_000,
		Shiny = 500_000,
		Golden = 5_000_000,
	},
}

-- The tutorial (D10): the first hatch is always Minto (Sweet Town Common); the second cocoon
-- the tutorial gives is a Rare, so the second baby already feels special.
Tuning.Tutorial = {
	FirstSpeciesId = "town_minto",
	SecondCocoonRarity = "Rare",
}

Tuning.DaysWorked = {
	-- Days Worked counts distinct UTC days logged in, by the server clock.
	SecondsPerDay = 86400,
}

Tuning.WackyPanel = {
	-- Self-only. Where each command is allowed: "Anywhere", "HQ", "OwnStation".
	-- During a run only Cosmetic commands work.
	Commands = {
		-- tiny/giant change the body's size, which changes its hitbox on a route: treated as
		-- NOT cosmetic, so they are off during runs. Confirm (DECISIONS.md).
		tiny = { Where = "Anywhere", Cosmetic = false },
		giant = { Where = "Anywhere", Cosmetic = false },
		bighead = { Where = "Anywhere", Cosmetic = true },
		rainbow = { Where = "Anywhere", Cosmetic = true },
		babyhat = { Where = "Anywhere", Cosmetic = true },
		dance = { Where = "Anywhere", Cosmetic = true },
		spin = { Where = "Anywhere", Cosmetic = true },
		music = { Where = "Anywhere", Cosmetic = true }, -- paste an id; fallback licensed playlist
		moonjump = { Where = "HQ", Cosmetic = false },
		zoom = { Where = "HQ", Cosmetic = false },
		fly = { Where = "HQ", Cosmetic = false },
		disco = { Where = "OwnStation", Cosmetic = false },
		confetti = { Where = "OwnStation", Cosmetic = false },
		snow = { Where = "OwnStation", Cosmetic = false },
		fireworks = { Where = "OwnStation", Cosmetic = false },
	} :: { [string]: { Where: string, Cosmetic: boolean } },
}

return Tuning
