--!strict
-- BossStork  (client controller)
--
-- OWNS: The boss stork in his office on Floor 2 (D42). He stands behind his desk, idling.
--   First time in (tutorial on its first step, IntroStep = 1): he waits in front of the desk
--   where you spawn, greets you in speech bubbles, then walks round behind the desk; only then
--   does the tutorial banner show (sets the local attribute BossIntroDone, which
--   controllers/Tutorial waits for).
--   Local only: every client draws its own boss, so each player gets their own hello.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local HqLayout = require(ReplicatedStorage.Shared.config.HqLayout)
local Palette = require(ReplicatedStorage.Shared.config.Palette)
local StorkRig = require(ReplicatedStorage.Shared.util.StorkRig)

local WALK_SPEED = 5 -- studs per second
local LINES = {
	"Oh good, another one is here!",
	"Welcome to Monster Delivery Inc! I'm the Boss, as you can tell by my stylish moustache.",
}

local BossStork = {}

local function bubble(rig: StorkRig.Rig, text: string, seconds: number)
	local head = rig.Model:FindFirstChild("Head", true) :: Bone
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(300, 90)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 4, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 80
	local box = Instance.new("TextLabel")
	box.Size = UDim2.fromScale(1, 1)
	box.BackgroundColor3 = Palette.Core.CreamPaper
	box.TextColor3 = Palette.Core.InkPlum
	box.Font = Enum.Font.FredokaOne
	box.TextScaled = true
	box.TextWrapped = true
	box.Text = ""
	Instance.new("UICorner", box).CornerRadius = UDim.new(0, 16)
	local stroke = Instance.new("UIStroke", box)
	stroke.Color, stroke.Thickness = Palette.Core.InkPlum, 3
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local pad = Instance.new("UIPadding", box)
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 10), UDim.new(0, 10)
	box.Parent = gui
	gui.Adornee = head.Parent :: BasePart
	gui.Parent = rig.Model
	-- typewriter
	for i = 1, #text do
		box.Text = string.sub(text, 1, i)
		task.wait(0.025)
	end
	task.wait(seconds)
	gui:Destroy()
end

local function walk(rig: StorkRig.Rig, from: Vector3, to: Vector3, faceAfter: Vector3)
	rig:play("Walk")
	local dist = (to - from).Magnitude
	local t = 0
	while t < dist / WALK_SPEED do
		t += RunService.RenderStepped:Wait()
		local p = from:Lerp(to, math.min(1, t * WALK_SPEED / dist))
		rig:moveTo(CFrame.lookAt(p, p + (to - from) * Vector3.new(1, 0, 1)))
	end
	rig:moveTo(CFrame.lookAt(to, to + (faceAfter - to) * Vector3.new(1, 0, 1)))
	rig:play(if rig:has("Flex") then "Flex" else "Idle")
end

function BossStork.start()
	local player = Players.LocalPlayer
	local model = HqLayout.findModel() or workspace:WaitForChild(HqLayout.MODEL_NAME, 30) :: Model?
	if model == nil then
		player:SetAttribute("BossIntroDone", true)
		return
	end
	local pivot = model:GetPivot()
	local spot = HqLayout.onFloor(pivot, 2, HqLayout.BOSS_SPOT)
	local greet = HqLayout.onFloor(pivot, 2, HqLayout.BOSS_GREET)
	local you = HqLayout.onFloor(pivot, 2, Vector2.new(0, -24))
	local rig = StorkRig.new("StorkBoss")
	local flat = Vector3.new(1, 0, 1)
	local function stand(at: Vector3)
		rig:moveTo(CFrame.lookAt(at, at + (you - at) * flat))
		rig:play(if rig:has("Flex") then "Flex" else "Idle")
	end

	-- the intro, once, if the tutorial is on its first step: he waits in front of the desk
	if player:GetAttribute("IntroStep") == nil then
		player:GetAttributeChangedSignal("IntroStep"):Wait()
	end
	if player:GetAttribute("IntroStep") ~= 1 then
		stand(spot)
		player:SetAttribute("BossIntroDone", true)
		return
	end
	stand(greet)
	if player.Character == nil then
		player.CharacterAdded:Wait()
	end
	task.wait(1.5) -- let the camera settle on the new hire
	local side = HqLayout.onFloor(pivot, 2, HqLayout.BOSS_DESK + Vector2.new(-6, 0))
	for _, line in LINES do
		bubble(rig, line, 2.2)
	end
	player:SetAttribute("BossIntroDone", true)
	-- back behind the desk
	walk(rig, greet, side, spot)
	walk(rig, side, spot, you)
end

return BossStork
