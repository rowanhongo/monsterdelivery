--!strict
-- LostEgg  (server service)
--
-- OWNS: Lost eggs found on Secret runs (3%, 12% with Egg Magnet) that hatch Secret species.
--
-- STUB. Wiring shape only; no game logic yet. See docs/SPEC.md.
--   init()   wiring: connect signals, bind remotes. Must not yield.
--   start()  runs after every module's init(); may yield.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("LostEgg")

local LostEgg = {}

function LostEgg.init() end

function LostEgg.start()
	log:debug("started")
end

return LostEgg
