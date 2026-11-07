--!strict
-- Station  (server service)
--
-- OWNS: Station assignment: which of the server's 12 stations each player (and their party) owns, and teleporting players back to it after a run.
--
-- STUB. Wiring shape only; no game logic yet. See docs/SPEC.md.
--   init()   wiring: connect signals, bind remotes. Must not yield.
--   start()  runs after every module's init(); may yield.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("Station")

local Station = {}

function Station.init() end

function Station.start()
	log:debug("started")
end

return Station
