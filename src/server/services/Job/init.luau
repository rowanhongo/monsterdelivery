--!strict
-- Job  (server service)
--
-- OWNS: Jobs (Runner, Bodyguard, Cocoon Hunter, Lucky Charmer): buying, equipping, job levels from delivery counts.
--
-- STUB. Wiring shape only; no game logic yet. See docs/SPEC.md.
--   init()   wiring: connect signals, bind remotes. Must not yield.
--   start()  runs after every module's init(); may yield.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("Job")

local Job = {}

function Job.init() end

function Job.start()
	log:debug("started")
end

return Job
