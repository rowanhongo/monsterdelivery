--!strict
-- Warp  (server service)  GREYBOX (D65)
--
-- OWNS: Top-bar travel: GoHome puts you at your pod's entrance (Station spawn); GoDeploy puts you
--   in front of the Route Board on Floor 1 (D66). Server-side so a client can only ask; one warp
--   per COOLDOWN seconds, never during a route run.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HqLayout = require(ReplicatedStorage.Shared.config.HqLayout)
local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Net = require(ReplicatedStorage.Shared.net)

local Station = require(script.Parent.Station) :: any

local log = Logger.new("Warp")

local COOLDOWN = 0.3 -- just enough to stop double taps
-- in front of the Route Board (RouteRun puts the table at x -38, y 8 on Floor 1), facing it
local DEPLOY_SPOT = Vector2.new(-30, 8)
local BOARD = Vector2.new(-38, 8)

local Warp = {}

local last: { [Player]: number } = {}

function Warp.init()
	local function ready(player: Player): Model?
		local character = player.Character
		if
			character == nil
			or player:GetAttribute("InRun")
			or not player:GetAttribute("BaseUnlocked") -- nowhere to warp until the pod is open
			or (last[player] or 0) + COOLDOWN > os.clock()
		then
			return nil
		end
		last[player] = os.clock()
		return character
	end
	Net.listen("GoHome", function(player)
		local pod = Station.pod(player)
		local character = pod and ready(player)
		if character then
			pcall(player.RequestStreamAroundAsync, player, pod.Spawn.Position, 2)
			character:PivotTo(pod.Spawn)
			log:debug("home", { player = player.UserId, pod = pod.Index })
		end
	end)
	Net.listen("GoDeploy", function(player)
		local model = HqLayout.findModel()
		local character = model and ready(player)
		if model and character then
			local pivot = model:GetPivot()
			local at = HqLayout.onFloor(pivot, 1, DEPLOY_SPOT) + Vector3.new(0, 3, 0)
			local look = HqLayout.onFloor(pivot, 1, BOARD) + Vector3.new(0, 3, 0)
			pcall(player.RequestStreamAroundAsync, player, at, 2)
			character:PivotTo(CFrame.lookAt(at, look))
			-- and the map is already open: tap a stop and go (fewer presses, 2026-11-21)
			Net.fireClient("OpenRouteMap", player)
			log:debug("deploy", { player = player.UserId })
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		last[player] = nil
	end)
end

function Warp.start() end

return Warp
