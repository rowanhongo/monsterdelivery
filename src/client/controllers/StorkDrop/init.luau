--!strict
-- StorkDrop  (client controller)  GREYBOX (D75)
--
-- OWNS: What happens after DONE at the Baby Workshop. The stars pop up first (Workshop's
--   result panel); then two storks fly in from the sky with the new baby slung between them,
--   lower it over the pod and let go: it drops the last few studs with a bounce and a puff.
--   The server sets the real baby down at the same moment (DroppedBabies/<UserId>).
--   The owner then presses the top bar's DELIVER (an arrow points at it): that picks it up
--   (WorkshopPickup) and goes to the Route Board (GoDeploy). Everyone sees everyone's storks
--   (within DRAW_RANGE).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local BabyLook = require(ReplicatedStorage.Shared.util.BabyLook)
local HqLayout = require(ReplicatedStorage.Shared.config.HqLayout)
local Net = require(ReplicatedStorage.Shared.net)
local Palette = require(ReplicatedStorage.Shared.config.Palette)
local StorkRig = require(ReplicatedStorage.Shared.util.StorkRig)
local Sounds = require(script.Parent.Parent.ui.Sounds)

local C = Palette.Core
local player = Players.LocalPlayer

local DRAW_RANGE = 400 -- studs; other players' drops further away are skipped
local SIDE = 2.8 -- each stork this far either side of the baby
local CARRY_Y = 6.2 -- storks' feet over the ground while lowering the baby
local HANG = 1.7 -- baby centre this far under the storks' feet

local StorkDrop = {}

local landedAt: Vector3? = nil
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

-- your own baby lands in a column of golden light, with a choir (2026-11-21)
local function glory(at: Vector3, hold: number)
	local beam = Instance.new("Part")
	beam.Shape = Enum.PartType.Cylinder
	beam.Size = Vector3.new(40, 7, 7)
	beam.CFrame = CFrame.new(at + Vector3.new(0, 20, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	beam.Color = C.Butter
	beam.Material = Enum.Material.Neon
	beam.Transparency = 0.55
	beam.Anchored, beam.CanCollide, beam.CanQuery, beam.CanTouch = true, false, false, false
	beam.CastShadow = false
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range = C.Butter, 4, 18
	light.Parent = beam
	beam.Parent = workspace
	local ti = TweenInfo.new(2.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.wait(hold)
	TweenService:Create(beam, ti, { Transparency = 1, Size = Vector3.new(40, 2, 2) }):Play()
	TweenService:Create(light, ti, { Brightness = 0 }):Play()
	task.delay(2.3, function()
		beam:Destroy()
	end)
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
	-- the choir and the golden light as they lower it, not once it's down (2026-11-21)
	if data.UserId == player.UserId then
		Sounds.play("Angel")
		task.spawn(glory, at, downT + 0.6)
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
-- where the local player's landed baby is, or nil (the tutorial follows this)
function StorkDrop.landed(): Vector3?
	return landedAt
end

function StorkDrop.onLanded(fn: (Vector3?) -> ())
	table.insert(listeners, fn)
end

-- your own baby is coming: once you're out of the workshop, turn you and the camera to where
-- it lands, so you watch the storks bring it (2026-11-22: it came down behind you)
local function faceDrop(at: Vector3)
	local waited = 0
	while player:GetAttribute("InWorkshop") and waited < 15 do
		waited += task.wait(0.1)
	end
	task.wait(0.15) -- the workshop hands the camera back first
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root == nil then
		return
	end
	local flat = Vector3.new(at.X, root.Position.Y, at.Z)
	if (flat - root.Position).Magnitude < 2 then
		return
	end
	local dir = (flat - root.Position).Unit
	root.CFrame = CFrame.lookAt(root.Position, flat)
	local cam = workspace.CurrentCamera
	local goal = CFrame.lookAt(root.Position - dir * 14 + Vector3.new(0, 7, 0), at)
	for _ = 1, 3 do -- a few frames, so the camera module takes the new angle
		cam.CFrame = goal
		task.wait()
	end
end

function StorkDrop.init()
	Net.on("StorkDrop", function(data)
		task.spawn(fly, data)
		if data.UserId == player.UserId and typeof(data.At) == "Vector3" then
			task.spawn(faceDrop, data.At)
		end
	end)
	Net.on("BabyLanded", function(at)
		landedAt = if typeof(at) == "Vector3" then at else nil
		if landedAt ~= nil then
			local folder = workspace:WaitForChild("DroppedBabies", 5)
			local m = folder and folder:WaitForChild(tostring(player.UserId), 5) :: Model?
			-- (no "YOUR BABY!" tag or DELIVER IT! panel any more: the top DELIVER button
			-- picks it up and an arrow points at it, D79)
			local _ = m
		end
		for _, fn in listeners do
			task.spawn(fn, landedAt)
		end
	end)
end

function StorkDrop.start() end

return StorkDrop
