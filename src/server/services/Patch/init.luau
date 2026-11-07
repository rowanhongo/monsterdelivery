--!strict
-- Patch  (server service)
--
-- OWNS: Patches: earning them from milestones, which 3 (4 for Club members) are displayed on the Station board.
--
-- STUB. Wiring shape only; no game logic yet. See docs/SPEC.md.
--   init()   wiring: connect signals, bind remotes. Must not yield.
--   start()  runs after every module's init(); may yield.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("Patch")

local Patch = {}

function Patch.init() end

function Patch.start()
	log:debug("started")
end

return Patch
