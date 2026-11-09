--!strict
-- BossDesk  (server service)
--
-- OWNS: Placing the boss stork's desk (the user's "Old Fashioned Desk" model in Workspace) on
--   Floor 2, just ahead of the first spawn, so the new hire spawns in front of it and the boss
--   stands behind it (D42). The boss himself is drawn by each client (controllers/BossStork).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HqLayout = require(ReplicatedStorage.Shared.config.HqLayout)
local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("BossDesk")

local DESK_NAME = "Old Fashioned Desk"
local FRONT_TURN = CFrame.Angles(0, math.pi, 0) -- the model's front is its -LookVector

local BossDesk = {}

function BossDesk.init() end

function BossDesk.start()
	local desk = workspace:FindFirstChild(DESK_NAME) :: Model?
	local model = HqLayout.findModel()
	if desk == nil or model == nil then
		log:warn("desk or HQ missing", { desk = desk ~= nil })
		return
	end
	local pivot = model:GetPivot()
	local at = HqLayout.onFloor(pivot, 2, HqLayout.BOSS_DESK)
	local you = HqLayout.onFloor(pivot, 2, Vector2.new(0, -24))
	for _, p in desk:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = true
		end
	end
	-- turn it to face the spawn, then sit its bottom on the floor
	local cf, size = desk:GetBoundingBox()
	local offset = desk:GetPivot():ToObjectSpace(cf)
	local want = CFrame.lookAt(at, Vector3.new(you.X, at.Y, you.Z)) * FRONT_TURN
	desk:PivotTo((want + Vector3.new(0, size.Y / 2, 0)) * offset:Inverse())
	log:info("placed")
end

return BossDesk
