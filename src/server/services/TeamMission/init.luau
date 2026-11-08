--!strict
-- TeamMission  (server service)
--
-- OWNS: Team Missions for 2-4 players: Team Cocoon, the shared cradle, synced jumps, Twins rewards.
--
-- STUB. Wiring shape only; no game logic yet. See docs/SPEC.md.
--   init()   wiring: connect signals, bind remotes. Must not yield.
--   start()  runs after every module's init(); may yield.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("TeamMission")

local TeamMission = {}

function TeamMission.init() end

function TeamMission.start()
	log:debug("started")
end

return TeamMission
