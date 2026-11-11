--!strict
-- Stork  (server service)  GREYBOX (D72)
--
-- OWNS: The "Flying" attribute on each player. Every player is drawn as a stork by every
--   client (controllers/StorkPlayer); flight itself is client physics, so the owner tells the
--   server (StorkFly) and this mirrors it where all clients can read it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.net)

local Stork = {}

function Stork.init()
	Net.listen("StorkFly", function(player: Player, on: any)
		player:SetAttribute("Flying", on == true)
	end)
end

function Stork.start() end

return Stork
