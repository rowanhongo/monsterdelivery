--!strict
-- Grade  (server service)
--
-- OWNS: Turning a finished run's time into a grade stamp (S+ to D) against the route's target time T.
--
-- STUB. Wiring shape only; no game logic yet. See docs/SPEC.md.
--   init()   wiring: connect signals, bind remotes. Must not yield.
--   start()  runs after every module's init(); may yield.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("Grade")

local Grade = {}

function Grade.init() end

function Grade.start()
	log:debug("started")
end

return Grade
