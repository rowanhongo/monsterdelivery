--!strict
-- config/LockerRewards
--
-- The Locker is a 30-DAY CALENDAR (D7), not a random pick. The UI shows all 30 rewards as
-- Day 1-30. Each new UTC day the player logs in unlocks the next day's reward, which waits
-- in the locker until collected. A missed day PAUSES the calendar; it never resets. After
-- Day 30 the calendar loops back to Day 1.
--
-- Ordered small to big. The big rewards are on days 7, 14, 21 and 30. Day 30 gives two
-- things (the Cosmic cocoon and the locker patch), which freed one slot; it holds a second
-- Tips 1,000 (Day 12).
--
-- A Mystery Parcel is a paid random item. A player Policy restricts from those gets
-- RestrictedParcelTips instead (placeholder amount).

export type Reward = {
	Kind: string, -- "Tips" | "Boost" | "Product" | "Timed" | "Patch" | "Parcel"
	Amount: number, -- Tips amount, cocoon count, item count or minutes (per Kind)
	Item: string?, -- rarity, gear/boost/product key, timed effect, or patch id
}

export type CalendarDay = {
	Day: number,
	Big: boolean, -- days 7, 14, 21, 30: drawn larger in the UI
	Rewards: { Reward },
}

local LockerRewards = {}

LockerRewards.CalendarLength = 30

-- PLACEHOLDER: Tips given instead of a Mystery Parcel to a policy-restricted player.
LockerRewards.RestrictedParcelTips = 2_500

LockerRewards.Days = {
	{ Day = 1, Big = false, Rewards = { { Kind = "Tips", Amount = 100 } } },
	{ Day = 2, Big = false, Rewards = { { Kind = "Tips", Amount = 500 } } },
	{ Day = 3, Big = false, Rewards = { { Kind = "Tips", Amount = 250 } } },
	{ Day = 4, Big = false, Rewards = { { Kind = "Tips", Amount = 500 } } },
	{ Day = 5, Big = false, Rewards = { { Kind = "Tips", Amount = 500 } } },
	{ Day = 6, Big = false, Rewards = { { Kind = "Tips", Amount = 1_000 } } },
	{ Day = 7, Big = true, Rewards = { { Kind = "Tips", Amount = 4_000 } } },
	{ Day = 8, Big = false, Rewards = { { Kind = "Tips", Amount = 1_000 } } },
	{ Day = 9, Big = false, Rewards = { { Kind = "Boost", Item = "GoldenBottle", Amount = 1 } } },
	{ Day = 10, Big = false, Rewards = { { Kind = "Tips", Amount = 1_500 } } },
	{ Day = 11, Big = false, Rewards = { { Kind = "Boost", Item = "TungRepellent", Amount = 1 } } },
	{ Day = 12, Big = false, Rewards = { { Kind = "Tips", Amount = 1_000 } } },
	{ Day = 13, Big = false, Rewards = { { Kind = "Tips", Amount = 1_000 } } },
	{ Day = 14, Big = true, Rewards = { { Kind = "Tips", Amount = 8_000 } } },
	{ Day = 15, Big = false, Rewards = { { Kind = "Tips", Amount = 2_500 } } },
	{ Day = 16, Big = false, Rewards = { { Kind = "Tips", Amount = 1_500 } } },
	{
		Day = 17,
		Big = false,
		Rewards = { { Kind = "Boost", Item = "DeliveryCopter", Amount = 1 } },
	},
	{ Day = 18, Big = false, Rewards = { { Kind = "Timed", Item = "DoubleTips", Amount = 15 } } },
	{
		Day = 19,
		Big = false,
		Rewards = {
			{ Kind = "Tips", Amount = 1_000 },
			{ Kind = "Tips", Amount = 1_000 },
		},
	},
	{ Day = 20, Big = false, Rewards = { { Kind = "Tips", Amount = 5_000 } } },
	{ Day = 21, Big = true, Rewards = { { Kind = "Tips", Amount = 15_000 } } },
	{ Day = 22, Big = false, Rewards = { { Kind = "Tips", Amount = 1_000 } } },
	{ Day = 23, Big = false, Rewards = { { Kind = "Tips", Amount = 3_000 } } },
	{ Day = 24, Big = false, Rewards = { { Kind = "Timed", Item = "DoubleTips", Amount = 30 } } },
	{ Day = 25, Big = false, Rewards = { { Kind = "Tips", Amount = 10_000 } } },
	{ Day = 26, Big = false, Rewards = { { Kind = "Tips", Amount = 3_000 } } },
	{ Day = 27, Big = false, Rewards = { { Kind = "Timed", Item = "DoubleTips", Amount = 30 } } },
	{
		Day = 28,
		Big = false,
		Rewards = { { Kind = "Parcel", Item = "MysteryParcelSmall", Amount = 1 } },
	},
	{ Day = 29, Big = false, Rewards = { { Kind = "Tips", Amount = 25_000 } } },
	{
		Day = 30,
		Big = true,
		Rewards = {
			{ Kind = "Tips", Amount = 25_000 },
			{ Kind = "Patch", Item = "Locker", Amount = 1 },
		},
	},
} :: { CalendarDay }

return LockerRewards
