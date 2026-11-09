--!strict
-- AnimPreview  (client controller, Studio only)
--
-- OWNS: A side-by-side preview of the boss and his sister on Floor 2 for judging the stork
--   clips. Keys 1-4 switch both to Idle / Walk / Fly / Flex (a rig without Flex idles).
--   Never runs outside Studio. Delete once the clips are signed off.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local HqLayout = require(ReplicatedStorage.Shared.config.HqLayout)
local StorkRig = require(ReplicatedStorage.Shared.util.StorkRig)

local CLIPS = { "Idle", "Walk", "Fly", "Flex" }
local SPOTS = { StorkBoss = Vector2.new(-9, -20), StorkSis = Vector2.new(9, -20) }

local AnimPreview = {}

function AnimPreview.init() end

function AnimPreview.start()
	if not RunService:IsStudio() then
		return
	end
	local model = HqLayout.findModel() or workspace:WaitForChild(HqLayout.MODEL_NAME, 30) :: Model?
	if model == nil then
		return
	end
	local pivot = model:GetPivot()
	local face = HqLayout.onFloor(pivot, 2, Vector2.new(0, -4))
	local rigs = {}
	for kind, xy in SPOTS do
		local rig = StorkRig.new(kind)
		local at = HqLayout.onFloor(pivot, 2, xy)
		rig:moveTo(CFrame.lookAt(at, at + (face - at) * Vector3.new(1, 0, 1)))
		table.insert(rigs, rig)
	end
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		local clip = CLIPS[input.KeyCode.Value - Enum.KeyCode.One.Value + 1]
		if clip == nil then
			return
		end
		for _, rig in rigs do
			rig:play(if rig:has(clip) then clip else "Idle")
		end
	end)
end

return AnimPreview
