--!strict
-- Island  (server service)
--
-- OWNS: Island unlocks (Town, River, Lava), houses delivered to, and the Big Delivery unlock after 10 different houses.
--
-- STUB. Wiring shape only; no game logic yet. See docs/SPEC.md.
--   init()   wiring: connect signals, bind remotes. Must not yield.
--   start()  runs after every module's init(); may yield.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("Island")

local Island = {}

function Island.init() end

function Island.start()
	log:debug("started")
end

return Island
