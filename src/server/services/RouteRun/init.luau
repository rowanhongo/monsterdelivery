--!strict
-- RouteRun  (server service)
--
-- OWNS: A delivery run from start to door: route seed, lane state, hits and dizzy resets, checkpoints, timing, finish.
--
-- STUB. Wiring shape only; no game logic yet. See docs/SPEC.md.
--   init()   wiring: connect signals, bind remotes. Must not yield.
--   start()  runs after every module's init(); may yield.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("RouteRun")

local RouteRun = {}

function RouteRun.init() end

function RouteRun.start()
	log:debug("started")
end

return RouteRun
