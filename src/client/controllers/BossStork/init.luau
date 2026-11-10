--!strict
-- BossStork  (client controller)
--
-- OWNS: The boss stork in his office on Floor 2 (D42). He stands behind his desk, idling.
--   First time in (tutorial on its first step, IntroStep = 1): he waits in front of the desk
--   where you spawn, greets you in speech bubbles, then walks round behind the desk; only then
--   does the tutorial banner show (sets the local attribute BossIntroDone, which
--   controllers/Tutorial waits for).
--   Local only: every client draws its own boss, so each player gets their own hello.
--   Standing, he idles and flexes: once about 5 s after you arrive, then every 12-30 s (D44).
--   His walk behind the desk follows a smooth curve that clears the desk's end.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local HqLayout = require(ReplicatedStorage.Shared.config.HqLayout)
local Palette = require(ReplicatedStorage.Shared.config.Palette)
local StorkRig = require(ReplicatedStorage.Shared.util.StorkRig)

local WALK_SPEED = 5 -- studs per second
local FIRST_FLEX = 5 -- seconds after he starts standing
local FLEX_GAP = NumberRange.new(12, 30)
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

-- Catmull-Rom through the points, sampled evenly enough for a walk.
local function curve(points: { Vector3 }): { Vector3 }
	local p = table.clone(points)
	table.insert(p, 1, p[1])
	table.insert(p, p[#p])
	local out = {}
	for i = 2, #p - 2 do
		local a, b, c, d = p[i - 1], p[i], p[i + 1], p[i + 2]
		for k = 0, 9 do
			local t = k / 10
			table.insert(
				out,
				0.5
					* (
						2 * b
						+ (c - a) * t
						+ (2 * a - 5 * b + 4 * c - d) * t * t
						+ (3 * b - a - 3 * c + d) * t * t * t
					)
			)
		end
	end
	table.insert(out, points[#points])
	return out
end

local function walk(rig: StorkRig.Rig, points: { Vector3 }, faceAfter: Vector3)
	rig:play("Walk")
	local path = curve(points)
	local flat = Vector3.new(1, 0, 1)
	local facing = (path[2] - path[1]) * flat
	for i = 2, #path do
		local from, to = path[i - 1], path[i]
		local dist = (to - from).Magnitude
		local t = 0
		while t < dist / WALK_SPEED do
			local dt = RunService.RenderStepped:Wait()
			t += dt
			local pos = from:Lerp(to, math.min(1, t * WALK_SPEED / dist))
			-- turn smoothly toward the way he is going
			local want = (to - from) * flat
			if want.Magnitude > 1e-3 then
				facing = facing.Unit:Lerp(want.Unit, math.min(1, dt * 8))
			end
			rig:moveTo(CFrame.lookAt(pos, pos + facing))
		end
	end
	local last = path[#path]
	rig:moveTo(CFrame.lookAt(last, last + (faceAfter - last) * flat))
	rig:play("Idle")
end

-- Idle, with a flex soon after he starts standing and then now and again.
local function flexNowAndThen(rig: StorkRig.Rig, busy: () -> boolean)
	if not rig:has("Flex") then
		return
	end
	task.spawn(function()
		local wait = FIRST_FLEX
		while rig.Model.Parent do
			task.wait(wait)
			if not busy() then
				rig:play("Flex")
				task.wait(StorkRig.length("Flex"))
				if not busy() then
					rig:play("Idle")
				end
			end
			wait = math.random(FLEX_GAP.Min, FLEX_GAP.Max)
		end
	end)
end

function BossStork.start()
	local player = Players.LocalPlayer
	local model = HqLayout.findModel() or workspace:WaitForChild(HqLayout.MODEL_NAME, 30) :: Model?
	if model == nil then
		player:SetAttribute("BossIntroDone", true)
		return
	end
	local pivot = model:GetPivot()
	local function at(xy: Vector2): Vector3
		return HqLayout.onFloor(pivot, 2, xy)
	end
	local spot, greet, you =
		at(HqLayout.BOSS_SPOT), at(HqLayout.BOSS_GREET), at(Vector2.new(0, -24))
	local rig = StorkRig.new("StorkBoss")
	local walking = false
	local flat = Vector3.new(1, 0, 1)
	local function stand(pos: Vector3)
		rig:moveTo(CFrame.lookAt(pos, pos + (you - pos) * flat))
		rig:play("Idle")
	end

	-- the intro, once, if the tutorial is on its first step: he waits in front of the desk
	if player:GetAttribute("IntroStep") == nil then
		player:GetAttributeChangedSignal("IntroStep"):Wait()
	end
	if player:GetAttribute("IntroStep") ~= 1 then
		stand(spot)
		flexNowAndThen(rig, function()
			return walking
		end)
		player:SetAttribute("BossIntroDone", true)
		return
	end
	stand(greet)
	if player.Character == nil then
		player.CharacterAdded:Wait()
	end
	task.wait(1.5) -- let the camera settle on the new hire
	for _, line in LINES do
		bubble(rig, line, 2.2)
	end
	player:SetAttribute("BossIntroDone", true)
	-- round the desk's left end and in behind; his wingtips keep 1.1+ studs off it (measured)
	walking = true
	local d = HqLayout.BOSS_DESK
	walk(rig, {
		greet,
		at(d + Vector2.new(-6.2, 3.6)),
		at(d + Vector2.new(-8.2, 0)),
		at(d + Vector2.new(-6.2, -4.3)),
		spot,
	}, you)
	walking = false
	flexNowAndThen(rig, function()
		return walking
	end)
end

return BossStork
