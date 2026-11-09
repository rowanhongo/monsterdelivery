--!strict
-- Tutorial  (client controller)  GREYBOX (D28)
--
-- OWNS: The first-time guide: a banner at the top with the current step (config/IntroSteps,
--   player attribute IntroStep) and a dotted line from your feet to the step's target
--   (ObjectValue GuideTarget). The server decides the step; this only draws it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local IntroSteps = require(ReplicatedStorage.Shared.config.IntroSteps)
local Palette = require(ReplicatedStorage.Shared.config.Palette)

local Tutorial = {}

local label: TextLabel? = nil
local beam: Beam? = nil
local a0: Attachment? = nil
local a1: Attachment? = nil

local function refresh()
	local player = Players.LocalPlayer
	local i = player:GetAttribute("IntroStep") :: number?
	-- nothing shows until the boss stork has said hello (controllers/BossStork, D42)
	local step = i and player:GetAttribute("BossIntroDone") and IntroSteps[i]
	if label then
		label.Text = if step then step.Text else ""
		label.Parent.Visible = step ~= nil
	end
	local target = player:FindFirstChild("GuideTarget") :: ObjectValue?
	local part = target and target.Value
	local root = player.Character
		and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if beam and a0 and a1 then
		if step and part and part:IsA("BasePart") and root then
			a0.Parent = root
			a1.Parent = part
			beam.Enabled = true
		else
			beam.Enabled = false
		end
	end
end

local function build()
	local player = Players.LocalPlayer
	local sg = Instance.new("ScreenGui")
	sg.Name = "Guide"
	sg.IgnoreGuiInset = true
	sg.ResetOnSpawn = false
	local box = Instance.new("Frame")
	box.AnchorPoint = Vector2.new(0.5, 0)
	box.Position = UDim2.new(0.5, 0, 0, 64)
	box.Size = UDim2.new(0.6, 0, 0, 56)
	box.BackgroundColor3 = Palette.Core.CreamPaper
	Instance.new("UICorner", box).CornerRadius = UDim.new(0, 14)
	local stroke = Instance.new("UIStroke", box)
	stroke.Color, stroke.Thickness = Palette.Core.InkPlum, 3
	local size = Instance.new("UISizeConstraint", box)
	size.MaxSize = Vector2.new(720, 80)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.new(1, -24 - 64, 1, -8)
	t.Position = UDim2.fromOffset(12 + 64, 4)
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = Palette.Core.InkPlum
	t.Parent = box
	-- a mini portrait of the boss stork: he is the one guiding you (D42)
	local face = Instance.new("ViewportFrame")
	face.Name = "Boss"
	face.AnchorPoint = Vector2.new(0, 0.5)
	face.Position = UDim2.new(0, -14, 0.5, 0)
	face.Size = UDim2.fromOffset(78, 78)
	face.BackgroundColor3 = Palette.Core.PostboxTeal
	face.Ambient = Color3.fromRGB(200, 200, 200)
	face.LightColor = Color3.fromRGB(255, 255, 255)
	Instance.new("UICorner", face).CornerRadius = UDim.new(1, 0)
	local ring = Instance.new("UIStroke", face)
	ring.Color, ring.Thickness = Palette.Core.InkPlum, 3
	face.Parent = box
	task.spawn(function()
		local boss = workspace:WaitForChild("StorkBoss", 30) :: Model?
		if boss == nil then
			return
		end
		local copy = boss:Clone()
		for _, d in copy:GetDescendants() do
			if d:IsA("BillboardGui") then
				d:Destroy()
			end
		end
		copy.Parent = face
		local head = (boss:FindFirstChild("Head", true) :: Bone).WorldPosition
		local beak = (boss:FindFirstChild("Beak", true) :: Bone).WorldPosition
		local fwd = (beak - head) * Vector3.new(1, 0, 1)
		local cam = Instance.new("Camera")
		cam.FieldOfView = 40
		cam.CFrame = CFrame.lookAt(
			head + fwd.Unit * 4 + Vector3.new(0, 0.5, 0),
			head + Vector3.new(0, 0.3, 0)
		)
		cam.Parent = face
		face.CurrentCamera = cam
	end)
	box.Parent = sg
	sg.Parent = player:WaitForChild("PlayerGui")
	label = t
	-- the guide line
	a0 = Instance.new("Attachment")
	a1 = Instance.new("Attachment")
	local b = Instance.new("Beam")
	b.Attachment0, b.Attachment1 = a0, a1
	b.Color = ColorSequence.new(Palette.Core.Butter)
	b.Width0, b.Width1 = 0.8, 0.8
	b.FaceCamera = true
	b.LightInfluence = 0
	b.Transparency = NumberSequence.new(0.15)
	b.Enabled = false
	b.Parent = workspace.Terrain
	beam = b
end

function Tutorial.init() end

function Tutorial.start()
	local player = Players.LocalPlayer
	build()
	player:GetAttributeChangedSignal("IntroStep"):Connect(refresh)
	player:GetAttributeChangedSignal("BossIntroDone"):Connect(refresh)
	local target = player:WaitForChild("GuideTarget", 10) :: ObjectValue?
	if target then
		target.Changed:Connect(refresh)
	end
	player.CharacterAdded:Connect(function(c)
		c:WaitForChild("HumanoidRootPart", 5)
		refresh()
	end)
	refresh()
end

return Tutorial
