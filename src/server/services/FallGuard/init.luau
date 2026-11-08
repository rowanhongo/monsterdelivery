--!strict
-- FallGuard  (server service)  TEMPORARY, until the islands and the Drop flight exist.
--
-- OWNS: Getting players back into the HQ. Anyone who drops below Floor 1 (out of the Drop
--   hatch, or off a balcony) is put back on Floor 2's deck, because there is nothing down
--   there yet to climb back up with. Delete this service when the Drop leads somewhere.
--
--   init()   wiring. Must not yield.
--   start()  watches every character twice a second.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HqLayout = require(ReplicatedStorage.Shared.config.HqLayout)
local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("FallGuard")

local BELOW = 20 -- studs under Floor 1 counts as fallen out

local FallGuard = {}

function FallGuard.init() end

function FallGuard.start()
	local model = HqLayout.findModel() or workspace:WaitForChild(HqLayout.MODEL_NAME, 30) :: Model?
	if model == nil then
		return
	end
	local pivot = model:GetPivot()
	local floorY = HqLayout.world(pivot, 0, 0, HqLayout.FLOORS[1].Z).Y - BELOW
	local s = HqLayout.SPAWN
	local spawnAt = HqLayout.world(pivot, s.X, s.Y, s.Z + HqLayout.TILE_TOP + 3)
	while true do
		task.wait(0.5)
		for _, player in Players:GetPlayers() do
			local root = player.Character
				and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if
				root
				and not root.Anchored
				and not player:GetAttribute("InRun")
				and root.Position.Y < floorY
			then
				root.AssemblyLinearVelocity = Vector3.zero
				root.CFrame = CFrame.new(spawnAt)
				log:info("returned to HQ", { player = player.UserId })
			end
		end
	end
end

return FallGuard
