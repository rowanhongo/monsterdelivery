--!strict
-- Tung  (server service)
--
-- OWNS: The Totally Unevil Neighbour Gang: which runs get an ambush, the BURP window, barricades broken with burps.
--
-- STUB. Wiring shape only; no game logic yet. See docs/SPEC.md.
--   init()   wiring: connect signals, bind remotes. Must not yield.
--   start()  runs after every module's init(); may yield.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("Tung")

local Tung = {}

function Tung.init() end

function Tung.start()
	log:debug("started")
end

return Tung
