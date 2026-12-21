--!strict
-- config/Medals (D78): the delivery clock counts DOWN. It starts at T x StartRatio (T = the
-- route's target time); juice cans on the course add TimePickup seconds. At 0 there is no fail:
-- the package is late: just the order, no bonus. Medals are judged on time used minus time picked up,
-- against T. Wording is about the run, never the player.

local Medals = {}

Medals.StartRatio = 1.35 -- tighter for urgency, still kind to kids (was 1.6, 2026-11-21)
Medals.TimePickup = 3 -- seconds per juice can
Medals.GemPickup = 5 -- gems per gem on the course (rows of 4 every 80 studs: ~150-250 a run)
Medals.SoClose = 10 -- "so close" when within this many seconds of gold
Medals.TickFrom = 10 -- ticking speeds up over the last seconds

-- each medal adds a flat gem Bonus on top of the order (a x3 gave far too many gems, 2026-11-21)
export type Medal = { Id: string, MaxRatio: number?, Bonus: number, Line: string }

-- best first; MaxRatio nil = in time (any time left on the clock)
Medals.Order = {
	{ Id = "Gold", MaxRatio = 1.05, Bonus = 500, Line = "Super speedy delivery!" },
	{ Id = "Silver", MaxRatio = 1.2, Bonus = 300, Line = "Speedy delivery!" },
	{ Id = "Bronze", MaxRatio = nil, Bonus = 100, Line = "Delivered on time!" },
} :: { Medal }
Medals.Late = {
	Id = "Late",
	MaxRatio = nil,
	Bonus = 0,
	Line = "Delivered! A little late this time.",
} :: Medal

return Medals
