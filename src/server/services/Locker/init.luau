--!strict
-- Locker  (server service)
--
-- OWNS: the 30-day locker calendar (config/LockerRewards). On each new UTC login day
-- (util/Clock.utcDay) the next calendar day unlocks and its reward waits in the locker
-- until collected. A missed day pauses the calendar, never resets it; after Day 30 it
-- loops to Day 1. A Mystery Parcel day gives RestrictedParcelTips instead to a player
-- Policy restricts from paid random items. Days Worked (its own service) still counts
-- every distinct UTC day.
--
-- STUB. Wiring shape only; no game logic yet. See docs/SPEC.md.
--   init()   wiring: connect signals, bind remotes. Must not yield.
--   start()  runs after every module's init(); may yield.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("Locker")

local Locker = {}

function Locker.init() end

function Locker.start()
	log:debug("started")
end

return Locker
