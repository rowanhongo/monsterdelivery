--!strict
-- Tips  (server service)
--
-- OWNS: The Tips currency: every credit and debit, and the full Tips formula (grade x variant x rebirth x passes x boosts).
--
-- STUB. Wiring shape only; no game logic yet. See docs/SPEC.md.
--   init()   wiring: connect signals, bind remotes. Must not yield.
--   start()  runs after every module's init(); may yield.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("Tips")

local Tips = {}

function Tips.init() end

function Tips.start()
	log:debug("started")
end

return Tips
