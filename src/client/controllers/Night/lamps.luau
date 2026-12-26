--!strict
-- Night/lamps  (client)  Skullduggery
--
-- EVERY LAMP'S FLAME (shared/util/Lamp, in every left hand: services/Night/hands): it wavers while the
-- lights are on, gutters in the flicker, and BLOWS OUT, a puff of smoke, as the dark comes; lit again with
-- the lights.
-- HOW IT'S HELD (the user, 2026-12-26: "improve the holding animation for the lamps", of a stiff straight
-- arm with the lamp down by the shin): every screen bends that arm itself, over whatever it's playing:
-- the elbow bent, the fist up and out ahead at the side (HOLD), with a little of the step left in it. The
-- lamp hangs from the fist as a weight on a string: it lags as you set off, trails as you run and
-- swings on when you stop or turn.
-- YOUR OWN GIVES REAL LIGHT; the others' flames only glow (ten real lights cost a phone its frame rate).

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.config.Night)
local Blackout = require(script.Parent.blackout) :: any

local Lamps = {}

local player = Players.LocalPlayer
local TAG = "NightLamp"
local L = Config.Lamp
-- (Neon burns yellower than its colour: this orange shows as the thumbnail's amber)
local WARM, COLD = Color3.fromHex("#FF7A1E"), Color3.fromHex("#4A4C50")

-- the arm, in degrees: the upper arm ahead and out to the side, the elbow, the wrist; and how much of
-- the arm's own animation is left in it
local HOLD = { ahead = 36, out = 38, elbow = 84, wrist = -48, step = 0.14 }
-- the swing: how hard it's pulled down, what the air and the handle take off it, how far it goes
local PULL, AIR, GRIP = 80, 0.7, 1.6
local FURTHEST = math.rad(38)
local NEAR = 90 -- studs from the camera

type Lit = {
	arm: { Motor6D }?, -- the left shoulder, elbow and wrist
	model: Model,
	root: BasePart,
	flame: BasePart,
	core: BasePart,
	flameAt: Weld,
	coreAt: Weld,
	size: Vector3,
	coreSize: Vector3,
	c0: CFrame,
	coreC0: CFrame,
	hold: Weld?,
	light: PointLight?,
	glass: BasePart, -- the globe: aglow with the flame, clear and dead without it
	seed: number,
	long: number, -- from the fist to the lamp's weight
	was: Vector3, -- the fist a frame ago
	bob: Vector3, -- the weight, and how fast it's going
	speed: Vector3,
	level: number, -- 1 burning, 0 out
}
local lamps: { [Instance]: Lit } = {}

-- the left arm's joints, of the body whose `hand` it is
local function armOf(hand: Instance?): { Motor6D }?
	local body = hand and hand.Parent
	if body == nil then
		return nil
	end
	local arm = {}
	for _, j in
		{
			{ "LeftUpperArm", "LeftShoulder" },
			{ "LeftLowerArm", "LeftElbow" },
			{ "LeftHand", "LeftWrist" },
		}
	do
		local part = body:FindFirstChild(j[1])
		local m = part and part:FindFirstChild(j[2])
		if m == nil or not m:IsA("Motor6D") then
			return nil
		end
		table.insert(arm, m)
	end
	return arm
end

local UPPER = CFrame.Angles(0, 0, math.rad(-HOLD.out)) * CFrame.Angles(math.rad(HOLD.ahead), 0, 0)
local ELBOW = CFrame.Angles(math.rad(HOLD.elbow), 0, 0)
local WRIST = CFrame.Angles(math.rad(HOLD.wrist), 0, 0)

-- over what it's playing (PreSimulation: the animations have just been put on the joints)
local function bend(arm: { Motor6D })
	for i, pose in { UPPER, ELBOW, WRIST } do
		arm[i].Transform = pose:Lerp(arm[i].Transform, HOLD.step)
	end
end

-- the lamp's weight, `dt` on, its fist now at `fist`
local function swing(l: Lit, fist: Vector3, dt: number)
	local moved = fist - l.was
	if moved.Magnitude > 8 then
		-- (set down somewhere else)
		l.was, l.bob, l.speed = fist, fist - Vector3.new(0, l.long, 0), Vector3.zero
		return
	end
	local n = math.clamp(math.ceil(dt * 60), 1, 8)
	local h = math.max(dt, 1e-3) / n
	local pace = moved / (h * n)
	for i = 1, n do
		local at = l.was + moved * (i / n)
		local v = l.speed
		v += (Vector3.new(0, -PULL, 0) - v * AIR - (v - pace) * GRIP) * h
		local d = l.bob + v * h - at
		-- (on its string, and never up past FURTHEST)
		local flat = Vector3.new(d.X, 0, d.Z)
		local a = math.min(math.atan2(flat.Magnitude, -d.Y), FURTHEST)
		local side = if flat.Magnitude > 1e-4 then flat.Unit else Vector3.zero
		local bob = at + (side * math.sin(a) - Vector3.yAxis * math.cos(a)) * l.long
		l.speed = (bob - l.bob) / h
		l.bob = bob
	end
	l.was = fist
end

local function add(m: Instance)
	if lamps[m] or not m:IsDescendantOf(workspace) then
		return
	end
	local root = m:WaitForChild("Root", 5) :: BasePart?
	local flame = m:WaitForChild("Flame", 5) :: BasePart?
	local core = m:WaitForChild("Core", 5) :: BasePart?
	local glass = m:WaitForChild("Glass", 5) :: BasePart?
	local a = flame and flame:FindFirstChildOfClass("Weld")
	local b = core and core:FindFirstChildOfClass("Weld")
	if
		root == nil
		or flame == nil
		or core == nil
		or glass == nil
		or a == nil
		or b == nil
		or m.Parent == nil
	then
		return
	end
	local hold = root:FindFirstChild("Hold") :: Weld?
	local at = glass:FindFirstChildOfClass("Weld")
	local long = if at then at.C0.Position.Magnitude else 1.3
	lamps[m] = {
		arm = armOf(hold and hold.Part0),
		model = m :: Model,
		root = root,
		flame = flame,
		core = core,
		flameAt = a,
		coreAt = b,
		size = flame.Size,
		coreSize = core.Size,
		c0 = a.C0,
		coreC0 = b.C0,
		hold = hold,
		light = nil,
		glass = glass,
		seed = math.random() * 100,
		long = long,
		was = root.Position,
		bob = root.Position - Vector3.new(0, long, 0),
		speed = Vector3.zero,
		level = 0,
	}
end

local function puff(at: Vector3)
	for i = 1, 3 do
		local p = Instance.new("Part")
		p.Shape = Enum.PartType.Ball
		p.Anchored = true
		p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		p.CastShadow = false
		p.Material = Enum.Material.SmoothPlastic
		p.Color = Color3.fromRGB(190, 186, 180)
		p.Transparency = 0.45
		p.Size = Vector3.one * 0.18
		p.Position = at + Vector3.new(0, i * 0.12, 0)
		p.Parent = workspace
		TweenService
			:Create(
				p,
				TweenInfo.new(0.5 + i * 0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{
					Size = Vector3.one * (0.5 + i * 0.16),
					Position = p.Position
						+ Vector3.new(math.random() - 0.5, 0.9 + i * 0.35, math.random() - 0.5),
					Transparency = 1,
				}
			)
			:Play()
		Debris:AddItem(p, 1.1)
	end
end

function Lamps.start()
	for _, m in CollectionService:GetTagged(TAG) do
		task.spawn(add, m)
	end
	CollectionService:GetInstanceAddedSignal(TAG):Connect(function(m)
		add(m)
	end)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(m)
		-- (put down: the arm goes back to what it was playing)
		local l = lamps[m]
		for _, j in l and l.arm or {} do
			j.Transform = CFrame.identity
		end
		lamps[m] = nil
	end)
	RunService.PreSimulation:Connect(function()
		local eye = workspace.CurrentCamera.CFrame.Position
		for _, l in lamps do
			if l.arm and (l.root.Position - eye).Magnitude < NEAR then
				bend(l.arm)
			end
		end
	end)
	local blown = false
	RunService.RenderStepped:Connect(function(dt)
		if next(lamps) == nil then
			return
		end
		local now = os.clock()
		local cam = workspace.CurrentCamera.CFrame.Position
		-- "lit", "flicker" (and how long till the dark), "dark"
		local state, left = Blackout.lights()
		local out = state == "dark" or (state == "flicker" and left < L.blowOut)
		if out and not blown then
			blown = true
			for _, l in lamps do
				if l.level > 0.2 and (l.root.Position - cam).Magnitude < 70 then
					puff(l.flame.Position)
				end
			end
		elseif not out then
			blown = false
		end
		local mine = player.Character
		local ref = mine and mine:FindFirstChild("Arms") :: ObjectValue?
		local holder = ref and ref.Value
		for _, l in lamps do
			local own = holder ~= nil and l.model.Parent == holder
			local near = (l.root.Position - cam).Magnitude < NEAR
			-- hanging from the fist, square to the body
			local hold = l.hold
			local hand = hold and hold.Part0
			if hold and hand and near then
				local at = hand.CFrame * hold:GetAttribute("At")
				swing(l, at.Position, dt)
				local up = (at.Position - l.bob).Unit
				local torso = if l.arm then l.arm[1].Part0 else nil
				local side = (torso or hand).CFrame.RightVector
				local right = (side - up * side:Dot(up))
				right = if right.Magnitude > 0.05 then right.Unit else Vector3.xAxis
				hold.C0 = hand.CFrame:Inverse() * CFrame.fromMatrix(at.Position, right, up)
			end
			local target = if out then 0 else 1
			l.level += (target - l.level) * math.min(1, dt * (if out then 14 else 6))
			if out and l.level < 0.02 then
				l.level = 0
			end
			local n = math.noise(now * 5, l.seed)
			local n2 = math.noise(l.seed, now * 9)
			local burn = l.level * (1 + 0.28 * n)
			if state == "flicker" and not out then
				burn *= 0.45 + 0.6 * math.abs(math.noise(now * 11, l.seed * 2)) * 2
			end
			if near then
				local k = math.max(burn, 0.001)
				-- (blown sideways as it goes)
				local tilt = if out then (1 - l.level) * 1.1 else n2 * 0.22
				local size = l.size * Vector3.new(1 - 0.12 * n, k, 1 - 0.12 * n)
				if l.level == 0 then
					size = Vector3.one * 0.001
				end
				if (l.flame.Size - size).Magnitude > 0.002 then
					l.flame.Size = size
					l.core.Size = if l.level == 0 then size else l.coreSize * Vector3.new(1, k, 1)
				end
				local foot = l.size.Y / 2
				l.flameAt.C0 = l.c0
					* CFrame.new(0, -foot, 0)
					* CFrame.Angles(0, 0, tilt)
					* CFrame.new(0, foot * k, 0)
				l.coreAt.C0 = l.coreC0 * CFrame.new(0, -l.coreSize.Y / 2 * (1 - math.min(k, 1)), 0)
				l.glass.Color = COLD:Lerp(WARM, l.level)
				l.glass.Transparency = 0.86 - 0.2 * l.level * (1 + 0.35 * n)
			end
			if own then
				local light = l.light
				if light == nil then
					light = Instance.new("PointLight")
					light.Color = L.colour
					light.Range = L.range
					light.Shadows = false
					light.Parent = l.root
					l.light = light
				end
				light.Brightness = L.bright * math.max(burn, 0)
			end
		end
	end)
end

return Lamps
