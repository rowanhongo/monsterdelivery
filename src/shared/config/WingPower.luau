--!strict
-- config/WingPower  (2026-11-22)
--
-- Wing Power is trained on the Sky Trampoline in your pod (server Trampoline, client
-- Trampoline) and opens the next stop on the Route Board together with gems. It is never spent:
-- a stop needs you to HAVE that much, plus its gem price (paid).

local WingPower = {}

WingPower.Need = { 0, 300, 900, 2000, 3500 } -- Wing Power to open stop i (five on the first island)
WingPower.Gems = { 0, 200, 2300, 2700, 3200 } -- and the gems it costs: both are needed (stop 2 is cheap,
-- 2026-11-22: Wing Power is what holds you back)

-- one landing: Auto = the small bounces on their own (sent on every landing you don't boost), Good / Perfect
-- = you hit the ring as you landed. A perfect also adds your streak (capped).
WingPower.Gain = { Auto = 1, Good = 3, Perfect = 5 }
WingPower.StreakBonus = 1
WingPower.MaxStreak = 10
WingPower.AutoEvery = 0.5 -- the server takes a small bounce's Wing Power at most this often (each landing adds, 2026-11-22)
WingPower.MinGap = 0.3 -- s between landings you hit (server check: the shortest bounce is longer)
WingPower.Reach = 50 -- studs from the trampoline a landing counts (you're high up on big bounces)

-- the Auto Stork (a game pass): a stork bouncing on your trampoline, training for you
WingPower.StorkGain = 2 -- every StorkEvery s while you're in the game
WingPower.StorkEvery = 3

return WingPower
