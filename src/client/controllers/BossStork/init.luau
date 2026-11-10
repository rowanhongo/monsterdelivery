--!strict
-- BossStork  (client controller)
--
-- OWNS: The boss stork in his office on Floor 2 (D42). He stands behind his desk, idling,
--   facing the spot where you spawn just in front of it, and greets you in speech bubbles
--   each time you arrive. Local only: every client draws its own boss.
--   Standing, he flexes: once about 5 s after you arrive, then every 12-30 s (D44).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local HqLayout = require(ReplicatedStorage.Shared.config.HqLayout)
local Palette = require(ReplicatedStorage.Shared.config.Palette)
local StorkRig = require(ReplicatedStorage.Shared.util.StorkRig)

local FIRST_FLEX = 5 -- seconds after he starts standing
local FLEX_GAP = NumberRange.new(12, 30)
-- His cloud of smoke (StorkAssets.BossSmoke), wrapped round him like a mantle: its width as a
-- share of his, its centre as a share of his height, and how fast it drifts round him.
local SMOKE_WIDTH = 0.85
local SMOKE_AT = 0.5
local SMOKE_SPIN = math.rad(15)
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

local function flexNowAndThen(rig: StorkRig.Rig)
	if not rig:has("Flex") then
		return
	end
	task.spawn(function()
		local wait = FIRST_FLEX
		while rig.Model.Parent do
			task.wait(wait)
			rig:play("Flex")
			task.wait(StorkRig.length("Flex"))
			rig:play("Idle")
			wait = math.random(FLEX_GAP.Min, FLEX_GAP.Max)
		end
	end)
end

-- Hangs the smoke round the standing boss and keeps it slowly drifting round him.
local function wearSmoke(rig: StorkRig.Rig, feet: CFrame)
	local template = ReplicatedStorage:FindFirstChild("StorkAssets")
	local smoke = template and template:FindFirstChild("BossSmoke") :: MeshPart?
	if smoke == nil then
		return
	end
	local top, width = -math.huge, 0
	for _, p in rig.Model:GetDescendants() do
		if p:IsA("MeshPart") then
			local rel = feet:PointToObjectSpace(p.Position)
			top = math.max(top, rel.Y + p.Size.Y / 2)
			width = math.max(width, math.abs(rel.X) * 2 + p.Size.X)
		end
	end
	local cloud = smoke:Clone()
	cloud.Size *= SMOKE_WIDTH * width / math.max(smoke.Size.X, smoke.Size.Z)
	cloud.Parent = rig.Model
	local centre = feet * CFrame.new(0, top * SMOKE_AT, 0)
	local angle = 0
	RunService.RenderStepped:Connect(function(dt)
		angle += SMOKE_SPIN * dt
		cloud.CFrame = centre
			* CFrame.new(0, math.sin(angle * 2) * 0.15, 0)
			* CFrame.Angles(0, angle, 0)
	end)
end

function BossStork.start()
	local player = Players.LocalPlayer
	local model = HqLayout.findModel() or workspace:WaitForChild(HqLayout.MODEL_NAME, 30) :: Model?
	if model == nil then
		return
	end
	local pivot = model:GetPivot()
	local spot = HqLayout.onFloor(pivot, 2, HqLayout.BOSS_SPOT)
	local you = HqLayout.onFloor(pivot, 2, HqLayout.FIRST_SPAWN)
	local rig = StorkRig.new("StorkBoss")
	local feet = CFrame.lookAt(spot, spot + (you - spot) * Vector3.new(1, 0, 1))
	rig:moveTo(feet)
	rig:play("Idle")
	wearSmoke(rig, feet)
	flexNowAndThen(rig)
	local function greet()
		task.wait(1.5) -- let the camera settle
		for _, line in LINES do
			bubble(rig, line, 2.2)
		end
	end
	player.CharacterAdded:Connect(greet)
	if player.Character then
		task.spawn(greet)
	end
end

return BossStork
