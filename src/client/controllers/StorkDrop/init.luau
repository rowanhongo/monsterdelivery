--!strict
-- StorkDrop  (client controller)  GREYBOX (D75)
--
-- OWNS: What happens after DONE at the Baby Workshop. The stars pop up first (Workshop's
--   result panel); then two storks fly in from the sky with the new baby slung between them,
--   lower it over the pod and let go: it drops the last few studs with a bounce and a puff.
--   The server sets the real baby down at the same moment (DroppedBabies/<UserId>).
--   For its owner the baby wears a bouncing "YOUR BABY!" tag, and walking up to it shows the
--   DELIVER IT! panel: that picks it up (WorkshopPickup) and goes to the Route Board (GoDeploy).
--   Everyone sees everyone's storks (within DRAW_RANGE); only the owner gets the tag and panel.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local BabyLook = require(ReplicatedStorage.Shared.util.BabyLook)
local HqLayout = require(ReplicatedStorage.Shared.config.HqLayout)
local Net = require(ReplicatedStorage.Shared.net)
local Palette = require(ReplicatedStorage.Shared.config.Palette)
local StorkRig = require(ReplicatedStorage.Shared.util.StorkRig)

local C = Palette.Core
local player = Players.LocalPlayer

local DRAW_RANGE = 400 -- studs; other players' drops further away are skipped
local SIDE = 2.8 -- each stork this far either side of the baby
local CARRY_Y = 6.2 -- storks' feet over the ground while lowering the baby
local HANG = 1.7 -- baby centre this far under the storks' feet
local NEAR = 14 -- studs from the baby to show DELIVER IT!

local StorkDrop = {}

local landedAt: Vector3? = nil
local panel: Frame
local listeners: { (Vector3?) -> () } = {}

local function smooth(a: number): number
	return a * a * (3 - 2 * a)
end

local function puff(at: Vector3)
	for i = 1, 7 do
		local p = Instance.new("Part")
		p.Shape = Enum.PartType.Ball
		p.Size = Vector3.one * 1.2
		p.Color = C.CreamPaper
		p.Material = Enum.Material.SmoothPlastic
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.CastShadow = false
		p.Position = at
		p.Parent = workspace
		local a = i / 7 * math.pi * 2
		TweenService:Create(p, TweenInfo.new(0.5, Enum.EasingStyle.Quad), {
			Position = at + Vector3.new(math.cos(a) * 3, 0.6, math.sin(a) * 3),
			Size = Vector3.one * 2.2,
			Transparency = 1,
		}):Play()
		task.delay(0.55, function()
			p:Destroy()
		end)
	end
end

local function strap(): Part
	local p = Instance.new("Part")
	p.Size = Vector3.new(0.25, 1, 0.25)
	p.Color = C.CreamPaper
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.CastShadow = false
	p.Parent = workspace
	return p
end

local function between(p: Part, a: Vector3, b: Vector3)
	p.Size = Vector3.new(0.25, (b - a).Magnitude, 0.25)
	p.CFrame = CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(math.pi / 2, 0, 0)
end

local function fly(data: any)
	if type(data) ~= "table" or typeof(data.At) ~= "Vector3" or type(data.Lands) ~= "number" then
		return
	end
	local at: Vector3 = data.At
	local root = player.Character
		and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if
		data.UserId ~= player.UserId
		and (root == nil or (root.Position - at).Magnitude > DRAW_RANGE)
	then
		return
	end
	-- come in from outside the ring, away from the HQ
	local model = HqLayout.findModel()
	local centre = if model then model:GetPivot().Position else Vector3.zero
	local out = (at - centre) * Vector3.new(1, 0, 1)
	out = if out.Magnitude > 1 then out.Unit else Vector3.new(0, 0, -1)
	local side = out:Cross(Vector3.yAxis).Unit
	local start = at + out * 140 + Vector3.new(0, 70, 0)
	local over = at + out * 6 + Vector3.new(0, 18, 0)
	local low = at + Vector3.new(0, CARRY_Y, 0)

	local storks = { StorkRig.new("StorkBase"), StorkRig.new("StorkBase") }
	for _, s in storks do
		s.Model.Name = "DropStork"
		s:play("Fly")
	end
	local baby = BabyLook.build(data.Look)
	baby.Parent = workspace
	local straps = { strap(), strap() }

	local function place(feet: Vector3, face: Vector3, babyY: number?)
		local flat = face * Vector3.new(1, 0, 1)
		flat = if flat.Magnitude > 0.01 then flat.Unit else -out
		for i, s in storks do
			local p = feet + side * (if i == 1 then -SIDE else SIDE)
			s:moveTo(CFrame.lookAt(p, p + flat))
		end
		local b = Vector3.new(feet.X, babyY or (feet.Y - HANG), feet.Z)
		-- the baby faces back toward the pod's way in, so its face shows
		baby:PivotTo(CFrame.lookAt(b, b + out * Vector3.new(1, 0, 1)))
		if straps[1].Parent then
			for i, st in straps do
				local hand = feet
					+ side * (if i == 1 then -SIDE + 0.6 else SIDE - 0.6)
					+ Vector3.new(0, 1.2, 0)
				between(st, hand, b + Vector3.new(0, 1.3, 0))
			end
		end
	end

	local total = math.max(2, data.Lands - workspace:GetServerTimeNow() - 0.5)
	local inT, downT = total * 0.72, total * 0.28
	local t = 0
	while t < inT do
		t += RunService.Heartbeat:Wait()
		local a = smooth(math.min(1, t / inT))
		place(start:Lerp(over, a), over - start)
	end
	t = 0
	while t < downT do
		t += RunService.Heartbeat:Wait()
		local a = smooth(math.min(1, t / downT))
		place(over:Lerp(low, a), -out)
	end
	-- let go: the baby drops the last few studs with a bounce
	for _, st in straps do
		st:Destroy()
	end
	local fromY, toY = low.Y - HANG, at.Y + 1.6
	t = 0
	while t < 0.35 do
		t += RunService.Heartbeat:Wait()
		local a = math.min(1, t / 0.35)
		place(low, -out, fromY + (toY - fromY) * a * a)
	end
	puff(at + Vector3.new(0, 0.5, 0))
	-- storks climb away
	task.spawn(function()
		local away = at - out * 30 + Vector3.new(0, 90, 0)
		local u = 0
		while u < 3 do
			u += RunService.Heartbeat:Wait()
			local a = smooth(math.min(1, u / 3))
			local feet = low:Lerp(away, a)
			for i, s in storks do
				local p = feet + side * (if i == 1 then -SIDE else SIDE)
				s:moveTo(CFrame.lookAt(p, p + (away - low) * Vector3.new(1, 0, 1)))
			end
		end
		for _, s in storks do
			s:destroy()
		end
	end)
	-- hand over to the server's baby once it has arrived here
	local folder = workspace:FindFirstChild("DroppedBabies")
	local key = tostring(data.UserId)
	local waited = 0
	while waited < 2 and not (folder and folder:FindFirstChild(key)) do
		waited += task.wait(0.1)
		folder = workspace:FindFirstChild("DroppedBabies")
	end
	baby:Destroy()
end

-- the owner's tag over their landed baby
local function tag(m: Model)
	local bb = Instance.new("BillboardGui")
	bb.Name = "YourBaby"
	bb.Size = UDim2.fromOffset(150, 56)
	bb.StudsOffsetWorldSpace = Vector3.new(0, 4.2, 0)
	bb.AlwaysOnTop = true
	bb.Adornee = m.PrimaryPart
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.Text = "YOUR BABY!\n▼"
	l.TextColor3 = C.Butter
	l.TextStrokeColor3 = C.InkPlum
	l.TextStrokeTransparency = 0
	l.Parent = bb
	bb.Parent = player:WaitForChild("PlayerGui")
	local t0 = os.clock()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		if m.Parent == nil then
			conn:Disconnect()
			bb:Destroy()
			return
		end
		bb.StudsOffsetWorldSpace =
			Vector3.new(0, 4.2 + math.abs(math.sin((os.clock() - t0) * 3)) * 0.8, 0)
	end)
end

local function buildPanel()
	local gui = Instance.new("ScreenGui")
	gui.Name = "StorkDrop"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 14
	gui.Parent = player:WaitForChild("PlayerGui")
	panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(0.5, 1)
	panel.Position = UDim2.new(0.5, 0, 1, -28)
	panel.Size = UDim2.fromOffset(300, 118)
	panel.BackgroundColor3 = C.CreamPaper
	panel.Visible = false
	Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 16)
	local s = Instance.new("UIStroke", panel)
	s.Color, s.Thickness = C.InkPlum, 3
	panel.Parent = gui
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position = UDim2.fromOffset(12, 8)
	l.Size = UDim2.new(1, -24, 0, 34)
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.Text = "Your baby is here!"
	l.TextColor3 = C.InkPlum
	l.Parent = panel
	local b = Instance.new("TextButton")
	b.Position = UDim2.new(0, 16, 1, -66)
	b.Size = UDim2.new(1, -32, 0, 52)
	b.BackgroundColor3 = C.StampRed
	b.Font = Enum.Font.FredokaOne
	b.TextScaled = true
	b.Text = "DELIVER IT!"
	b.TextColor3 = C.CreamPaper
	b.TextStrokeColor3 = C.InkPlum
	b.TextStrokeTransparency = 0
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 12)
	local bs = Instance.new("UIStroke", b)
	bs.Color, bs.Thickness = C.InkPlum, 3
	bs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local pad = Instance.new("UIPadding", b)
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 8), UDim.new(0, 8)
	b.Parent = panel
	b.Activated:Connect(function()
		panel.Visible = false
		Net.fire("WorkshopPickup")
		Net.fire("GoDeploy")
	end)
end

-- where the local player's landed baby is, or nil (the tutorial follows this)
function StorkDrop.landed(): Vector3?
	return landedAt
end

function StorkDrop.onLanded(fn: (Vector3?) -> ())
	table.insert(listeners, fn)
end

function StorkDrop.init()
	buildPanel()
	Net.on("StorkDrop", function(data)
		task.spawn(fly, data)
	end)
	Net.on("BabyLanded", function(at)
		landedAt = if typeof(at) == "Vector3" then at else nil
		if landedAt == nil then
			panel.Visible = false
		else
			local folder = workspace:WaitForChild("DroppedBabies", 5)
			local m = folder and folder:WaitForChild(tostring(player.UserId), 5) :: Model?
			if m then
				tag(m)
			end
		end
		for _, fn in listeners do
			task.spawn(fn, landedAt)
		end
	end)
	RunService.Heartbeat:Connect(function()
		local at = landedAt
		local root = player.Character
			and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		panel.Visible = at ~= nil and root ~= nil and (root.Position - at).Magnitude <= NEAR
	end)
end

function StorkDrop.start() end

return StorkDrop
