--!strict
-- Jobs  (client controller)
--
-- OWNS: The Jobs and gear screen.
--
-- STUB. Wiring shape only; no game logic yet. See docs/SPEC.md.
--   init()   wiring: connect signals, bind remotes. Must not yield.
--   start()  runs after every module's init(); may yield.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("Jobs")

local Jobs = {}

function Jobs.init() end

function Jobs.start()
	log:debug("started")
end

return Jobs
