--!strict
-- Locker  (client controller)
--
-- OWNS: The daily Locker screen and its reveal.
--
-- STUB. Wiring shape only; no game logic yet. See docs/SPEC.md.
--   init()   wiring: connect signals, bind remotes. Must not yield.
--   start()  runs after every module's init(); may yield.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("Locker")

local Locker = {}

function Locker.init() end

function Locker.start()
	log:debug("started")
end

return Locker
