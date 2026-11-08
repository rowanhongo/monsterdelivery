--!strict
-- config/Grades
--
-- The grade stamp for a finished run, best first. MaxRatio is the run time divided by the
-- route's target time T; the first grade whose rule passes is awarded.
--
-- S+ is special: the run must beat your OWN best S time on this route, with no assist
-- boost used (Delivery Copter, TUNG Repellent, Dizzy Shield). An assisted run can still
-- earn S, but never S+.

export type Grade = {
	Id: string,
	Multiplier: number, -- applied to species Tips
	MaxRatio: number?, -- time / T must be <= this; nil = no time limit
	BeatOwnS: boolean, -- S+ only
	NoAssist: boolean, -- S+ only
}

local Grades = {}

Grades.Order = {
	{ Id = "S+", Multiplier = 4, MaxRatio = 1.1, BeatOwnS = true, NoAssist = true },
	{ Id = "S", Multiplier = 3, MaxRatio = 1.1, BeatOwnS = false, NoAssist = false },
	{ Id = "A", Multiplier = 2, MaxRatio = 1.25, BeatOwnS = false, NoAssist = false },
	{ Id = "B", Multiplier = 1.5, MaxRatio = 1.5, BeatOwnS = false, NoAssist = false },
	{ Id = "C", Multiplier = 1.2, MaxRatio = 2, BeatOwnS = false, NoAssist = false },
	{ Id = "D", Multiplier = 1, MaxRatio = nil, BeatOwnS = false, NoAssist = false },
} :: { Grade }

-- One-time route rewards.
Grades.Rewards = {
	-- First S on each Secret route: one Legendary cocoon (of that island), once.
	FirstSecretS = { Rarity = "Legendary" },
	-- First S+ on each SECRET route: one 5% roll for a Shiny Legendary cocoon, once per
	-- Secret route. Walking routes get no roll (D7).
	FirstSecretSPlusShinyLegendaryChance = 0.05,
}

return Grades
