--!strict
-- Tutorial  (client controller)
--
-- OWNS: First-time tutorial arrows and prompts.
--
-- STUB. Wiring shape only; no game logic yet. See docs/SPEC.md.
--   init()   wiring: connect signals, bind remotes. Must not yield.
--   start()  runs after every module's init(); may yield.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("Tutorial")

local Tutorial = {}

function Tutorial.init() end

function Tutorial.start()
	log:debug("started")
end

return Tutorial
