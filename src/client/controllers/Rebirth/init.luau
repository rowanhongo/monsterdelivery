--!strict
-- Rebirth  (client controller)
--
-- OWNS: The Rebirth screen: cost, what resets, the bonus.
--
-- STUB. Wiring shape only; no game logic yet. See docs/SPEC.md.
--   init()   wiring: connect signals, bind remotes. Must not yield.
--   start()  runs after every module's init(); may yield.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("Rebirth")

local Rebirth = {}

function Rebirth.init() end

function Rebirth.start()
	log:debug("started")
end

return Rebirth
