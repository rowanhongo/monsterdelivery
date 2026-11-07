--!strict
-- Party  (client controller)
--
-- OWNS: Party invites and the party list.
--
-- STUB. Wiring shape only; no game logic yet. See docs/SPEC.md.
--   init()   wiring: connect signals, bind remotes. Must not yield.
--   start()  runs after every module's init(); may yield.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("Party")

local Party = {}

function Party.init() end

function Party.start()
	log:debug("started")
end

return Party
