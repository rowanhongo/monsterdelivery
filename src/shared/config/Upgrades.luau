--!strict
-- config/Upgrades
--
-- Station upgrades bought with Tips (or unlocked by rebirths / passes): incubators and
-- crib slots. Units: Tips.

export type IncubatorTier = {
	Slot: number,
	CostTips: number?, -- nil = not bought with Tips
	RebirthsRequired: number?, -- nil = no rebirth requirement
}

local Upgrades = {}

-- Incubators 1-8 in order. 7 and 8 unlock at rebirth 4 and 8 (rebirths 1-4 ship at
-- launch, so slot 8 is unreachable until more rebirths ship). The +2 Incubators pass
-- adds two more on top of whatever the player has.
Upgrades.Incubators = {
	{ Slot = 1, CostTips = 0 },
	{ Slot = 2, CostTips = 150 },
	{ Slot = 3, CostTips = 10_000 },
	{ Slot = 4, CostTips = 500_000 },
	{ Slot = 5, CostTips = 10_000_000 },
	{ Slot = 6, CostTips = 100_000_000 },
	{ Slot = 7, CostTips = nil, RebirthsRequired = 4 },
	{ Slot = 8, CostTips = nil, RebirthsRequired = 8 },
} :: { IncubatorTier }
Upgrades.IncubatorPassBonus = 2

-- Crib: starts with 4 slots. Slot 5 costs 200 Tips and each next slot x2.5, up to 20.
-- The +4 Crib pass adds 4 to the current count (on top of bought slots, may exceed 20).
--
-- NOTE: exact x2.5 steps put slot 20 at 186,264,515 Tips; the spec's summary says
-- "170M". The exact curve is used here -- see DECISIONS.md open questions.
Upgrades.Crib = {
	StartCapacity = 4,
	MaxBoughtCapacity = 20,
	PassBonus = 4,
	FirstSlotCost = 200,
	CostMultiplier = 2.5,
	-- Slot number -> Tips cost, rounded down from 200 x 2.5^(slot - 5).
	SlotCosts = {
		[5] = 200,
		[6] = 500,
		[7] = 1_250,
		[8] = 3_125,
		[9] = 7_812,
		[10] = 19_531,
		[11] = 48_828,
		[12] = 122_070,
		[13] = 305_175,
		[14] = 762_939,
		[15] = 1_907_348,
		[16] = 4_768_371,
		[17] = 11_920_928,
		[18] = 29_802_322,
		[19] = 74_505_805,
		[20] = 186_264_514,
	} :: { [number]: number },
}

return Upgrades
