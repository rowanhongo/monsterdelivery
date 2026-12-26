--!strict
-- Night/lamps  (client)  Skullduggery
--
-- EVERY LAMP'S FLAME (shared/util/Lamp, in every left hand: services/Night/hands): it wavers while the
-- lights are on, gutters in the flicker, and BLOWS OUT, a puff of smoke, as the dark comes; lit again with
-- the lights. The lamp hangs straight down whatever the arm's doing, with a little swing.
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

type Lit = {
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
	lean: Vector3,
	was: Vector3,
	level: number, -- 1 burning, 0 out
}
local lamps: { [Instance]: Lit } = {}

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
	lamps[m] = {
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
		hold = root:FindFirstChild("Hold") :: Weld?,
		light = nil,
		glass = glass,
		seed = math.random() * 100,
		lean = Vector3.zero,
		was = root.Position,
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
		lamps[m] = nil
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
			local near = (l.root.Position - cam).Magnitude < 90
			-- upright, leaning back from the way it's moving
			local hold = l.hold
			local hand = hold and hold.Part0
			if hold and hand and near then
				local v = (l.root.Position - l.was) / math.max(dt, 1 / 240)
				l.was = l.root.Position
				local want = Vector3.new(v.X, 0, v.Z) * -0.012
				if want.Magnitude > 0.3 then
					want = want.Unit * 0.3
				end
				l.lean += (want - l.lean) * math.min(1, dt * 7)
				local at = hand.CFrame * hold:GetAttribute("At")
				local up = (Vector3.yAxis - l.lean).Unit
				local side = hand.CFrame.RightVector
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
