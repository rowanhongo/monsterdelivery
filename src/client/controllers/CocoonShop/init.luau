--!strict
-- CocoonShop  (client controller)
--
-- OWNS: The Cocoon Shop screen: current stock, restock countdown, buy buttons.
--
-- STUB. Wiring shape only; no game logic yet. See docs/SPEC.md.
--   init()   wiring: connect signals, bind remotes. Must not yield.
--   start()  runs after every module's init(); may yield.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("CocoonShop")

local CocoonShop = {}

function CocoonShop.init() end

function CocoonShop.start()
	log:debug("started")
end

return CocoonShop
