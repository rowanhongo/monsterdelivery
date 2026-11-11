--!strict
-- Warp  (server service)  GREYBOX (D65)
--
-- OWNS: Top-bar travel: GoHome puts you at your pod's entrance (Station spawn). Server-side so a
--   client can only ask; one warp per COOLDOWN seconds.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Net = require(ReplicatedStorage.Shared.net)

local Station = require(script.Parent.Station) :: any

local log = Logger.new("Warp")

local COOLDOWN = 2

local Warp = {}

local last: { [Player]: number } = {}

function Warp.init()
	Net.listen("GoHome", function(player)
		if (last[player] or 0) + COOLDOWN > os.clock() then
			return
		end
		local pod = Station.pod(player)
		local character = player.Character
		if pod == nil or character == nil or player:GetAttribute("InRun") then
			return
		end
		last[player] = os.clock()
		character:PivotTo(pod.Spawn)
		log:debug("home", { player = player.UserId, pod = pod.Index })
	end)
	Players.PlayerRemoving:Connect(function(player)
		last[player] = nil
	end)
end

function Warp.start() end

return Warp
