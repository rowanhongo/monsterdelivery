--!strict
-- Clock
--
-- The one place the game reads the time. Everything time-keyed in the spec is keyed to
-- UTC so it is the same in every server:
--
--   * the UTC DAY NUMBER  -> Days Worked, the daily Locker, 2 free speed-ups per day,
--                            Club daily perks
--   * the RESTOCK INDEX   -> the Cocoon Shop restocks every 5 minutes on the UTC clock, and
--                            every server rolls the same 6 cocoons for the same index
--
-- SERVER: os.time() (the server's clock is authoritative; the spec says "server clock").
-- CLIENT: workspace:GetServerTimeNow(), which is the server's clock as the client best
-- knows it -- so a countdown on screen agrees with when the server actually restocks.
-- Never let a client's own os.time() decide anything: a player can set their PC clock.

local RunService = game:GetService("RunService")

local Tuning = require(script.Parent.Parent.config.Tuning)

local Clock = {}

local SECONDS_PER_DAY = 86400

-- Seconds since the Unix epoch, UTC.
function Clock.now(): number
	if RunService:IsServer() then
		return os.time()
	end
	return workspace:GetServerTimeNow()
end

-- The UTC day number: whole days since 1970-01-01 UTC. Two times on the same UTC day
-- give the same number on every server.
function Clock.utcDay(at: number?): number
	return math.floor((at or Clock.now()) / SECONDS_PER_DAY)
end

-- Which 5-minute restock window `at` falls in. Every server shares this index, which is
-- what makes the Cocoon Shop stock identical everywhere (the stock is rolled from it).
function Clock.restockIndex(at: number?): number
	return math.floor((at or Clock.now()) / Tuning.CocoonShop.RestockSeconds)
end

-- Seconds until the next restock, for the shop's countdown.
function Clock.secondsUntilRestock(at: number?): number
	local now = at or Clock.now()
	local period = Tuning.CocoonShop.RestockSeconds
	return period - (now % period)
end

-- Seconds until the next UTC midnight, for "free speed-ups refill in ...".
function Clock.secondsUntilNextDay(at: number?): number
	local now = at or Clock.now()
	return SECONDS_PER_DAY - (now % SECONDS_PER_DAY)
end

return Clock
