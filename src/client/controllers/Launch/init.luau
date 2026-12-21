--!strict
-- Launch  (client controller)
--
-- OWNS: what everyone sees when a player presses LAUNCH! at the launch tube (RouteRun fires
--   LaunchFx to all clients; the server only moves the body):
--   * "Charge": a power-up aura builds round the body while the course finishes loading.
--     Dio's aura from Anime Nexus on every limb (rising wisps and a glow cloud), in gold; a
--     gold body glow and a light.
--   * "Kick": a giant stork leg swings down from behind and kicks you out of the window.
--   * "Fire": a cannon boom and a burst; the aura stays on through the flight.
--   * "Land": the aura goes out and a dust ring.
--   * "Stop": the launch was called off; the aura goes out.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Net = require(ReplicatedStorage.Shared.net)
local Palette = require(ReplicatedStorage.Shared.config.Palette)
local Sounds = require(script.Parent.Parent.ui.Sounds)

local PARTS = { -- R6 and R15 names: whichever the body has
	"Torso",
	"Head",
	"Left Arm",
	"Right Arm",
	"Left Leg",
	"Right Leg",
	"UpperTorso",
	"LowerTorso",
	"LeftUpperArm",
	"RightUpperArm",
	"LeftLowerArm",
	"RightLowerArm",
	"LeftUpperLeg",
	"RightUpperLeg",
	"LeftLowerLeg",
	"RightLowerLeg",
}
local ORANGE = Color3.new(1, 0.415686, 0) -- the Workspace emitter's own colour
local GOLD = Palette.Core.Butter

local Launch = {}

type Aura = { emitters: { ParticleEmitter }, extras: { Instance } }
local auras: { [Player]: Aura } = {}

-- Dio's aura from Anime Nexus (the Muda King: the two "Fire" emitters on each of his limbs,
-- with their own numbers): rising wisps, and a soft glow cloud behind them. Gold here.
local WISP_TEXTURE = "rbxassetid://7323760145"
local CLOUD_TEXTURE = "rbxassetid://214269134"

local function emitter(part: BasePart, weight: number): (ParticleEmitter, ParticleEmitter)
	local wisp = Instance.new("ParticleEmitter")
	wisp.Name = "LaunchWisp"
	wisp.Texture = WISP_TEXTURE
	wisp.Color = ColorSequence.new(GOLD:Lerp(Color3.new(1, 1, 1), 0.25))
	wisp.LightEmission = 0.55
	wisp.LightInfluence = 0
	wisp.Lifetime = NumberRange.new(1)
	wisp.Speed = NumberRange.new(1.3)
	wisp.SpreadAngle = Vector2.new(360, 360)
	wisp.Acceleration = Vector3.new(0, 1, 0)
	wisp.Rotation = NumberRange.new(-180, 180)
	wisp.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.915),
		NumberSequenceKeypoint.new(1, 0),
	})
	wisp.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.196, 0.4875),
		NumberSequenceKeypoint.new(1, 0.625),
	})
	wisp.FlipbookMode = Enum.ParticleFlipbookMode.Loop
	wisp.Shape = Enum.ParticleEmitterShape.Box
	wisp.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	wisp.EmissionDirection = Enum.NormalId.Top
	wisp.LockedToPart = true -- it stays wrapped round you in flight
	wisp.ZOffset = 1
	wisp.Rate = 34 * weight
	wisp.Parent = part
	local cloud = Instance.new("ParticleEmitter")
	cloud.Name = "LaunchCloud"
	cloud.Texture = CLOUD_TEXTURE
	cloud.Color = ColorSequence.new(ORANGE:Lerp(GOLD, 0.5))
	cloud.LightEmission = 1
	cloud.LightInfluence = 0
	cloud.Lifetime = NumberRange.new(2.2)
	cloud.Speed = NumberRange.new(0)
	cloud.SpreadAngle = Vector2.new(360, 360)
	cloud.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.7),
		NumberSequenceKeypoint.new(1, 0.6),
	})
	cloud.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.25, 0.8),
		NumberSequenceKeypoint.new(1, 1),
	})
	cloud.FlipbookMode = Enum.ParticleFlipbookMode.Loop
	cloud.Shape = Enum.ParticleEmitterShape.Box
	cloud.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	cloud.EmissionDirection = Enum.NormalId.Top
	cloud.LockedToPart = true
	cloud.ZOffset = -1
	cloud.Rate = 22 * weight
	cloud.Parent = part
	return wisp, cloud
end

local function stop(player: Player)
	local a = auras[player]
	if a == nil then
		return
	end
	auras[player] = nil
	for _, e in a.emitters do
		e.Enabled = false
		Debris:AddItem(e, 1)
	end
	for _, x in a.extras do
		x:Destroy()
	end
end

local function charge(player: Player)
	stop(player)
	local c = player.Character
	if c == nil then
		return
	end
	local a: Aura = { emitters = {}, extras = {} }
	auras[player] = a
	for _, name in PARTS do
		local part = c:FindFirstChild(name)
		if part and part:IsA("BasePart") then
			local big = name == "Torso" or name == "UpperTorso"
			local g, f = emitter(part, if big then 1.4 else 0.5) -- R15 has 15 parts: lighter each
			table.insert(a.emitters, g)
			table.insert(a.emitters, f)
		end
	end
	local hl = Instance.new("Highlight")
	hl.FillColor = GOLD
	hl.OutlineColor = ORANGE
	hl.FillTransparency = 1
	hl.OutlineTransparency = 1
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Parent = c
	TweenService:Create(hl, TweenInfo.new(1), { FillTransparency = 0.6, OutlineTransparency = 0.2 })
		:Play()
	table.insert(a.extras, hl)
	local root = c:FindFirstChild("HumanoidRootPart")
	if root then
		local light = Instance.new("PointLight")
		light.Color = GOLD
		light.Range = 14
		light.Brightness = 0
		light.Parent = root
		TweenService:Create(light, TweenInfo.new(1), { Brightness = 3 }):Play()
		table.insert(a.extras, light)
	end
end

local function fire(player: Player)
	if player == Players.LocalPlayer then
		Sounds.play("Cannon")
	end
	local a = auras[player]
	if a then
		for _, e in a.emitters do
			e:Emit(6) -- the blast
		end
	end
end

-- A giant stork leg swings down from behind you in an arc and kicks you out of
-- the window, toward the island. The server waits KICK_SECONDS (RouteRun) for it to connect.
local WIND, STRIKE, HOLD = 0.35, 0.18, 0.12 -- cock back, swing, freeze on contact
local LEG = 14
local function kick(player: Player, toward: any)
	local c = player.Character
	local root = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root == nil or typeof(toward) ~= "Vector3" then
		return
	end
	local flat = Vector3.new(toward.X - root.Position.X, 0, toward.Z - root.Position.Z)
	local fwd = if flat.Magnitude > 0.1 then flat.Unit else root.CFrame.LookVector
	local hingeAt = root.Position + Vector3.new(0, LEG - 1, 0) - fwd * 3
	local hinge = CFrame.lookAt(hingeAt, hingeAt + fwd)
	local rig = Instance.new("Model")
	rig.Name = "KickLeg"
	local function block(name: string, size: Vector3, colour: Color3): BasePart
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Color = colour
		p.Material = Enum.Material.SmoothPlastic
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.Parent = rig
		return p
	end
	-- a stork's leg: a feathered thigh, a long thin orange leg with a knobbly knee, and three
	-- splayed toes that do the kicking (the boot was a placeholder, 2026-11-21)
	local S = Palette.Stork
	local parts: { { p: BasePart, at: CFrame } } = {}
	local function add(
		name: string,
		shape: Enum.PartType,
		size: Vector3,
		colour: Color3,
		at: CFrame
	)
		local p = block(name, size, colour)
		p.Shape = shape
		table.insert(parts, { p = p, at = at })
	end
	add("Thigh", Enum.PartType.Ball, Vector3.one * 4.5, S.Feather, CFrame.new(0, -0.5, 0))
	add(
		"Leg",
		Enum.PartType.Cylinder,
		Vector3.new(LEG - 1, 1, 1),
		S.Leg,
		CFrame.new(0, -LEG / 2, 0) * CFrame.Angles(0, 0, math.pi / 2)
	)
	add("Knee", Enum.PartType.Ball, Vector3.one * 1.8, S.Leg, CFrame.new(0, -LEG * 0.45, 0))
	for i, yaw in { -0.45, 0, 0.45 } do -- toes fan forward from the ankle
		add(
			"Toe" .. i,
			Enum.PartType.Block,
			Vector3.new(0.8, 0.6, 4.2),
			S.Leg,
			CFrame.new(0, -LEG + 0.4, 0) * CFrame.Angles(0, yaw, 0) * CFrame.new(0, 0, -2)
		)
	end
	add(
		"BackToe",
		Enum.PartType.Block,
		Vector3.new(0.7, 0.5, 2),
		S.Leg,
		CFrame.new(0, -LEG + 0.4, 1.1)
	)
	rig.Parent = workspace
	local function pose(angle: number)
		local swing = hinge * CFrame.Angles(angle, 0, 0)
		for _, q in parts do
			q.p.CFrame = swing * q.at
		end
	end
	-- you see every beat (the contact frame was lost before: the swing ran straight into the
	-- server's throw, 2026-11-21): the leg comes into view and cocks back, swings, and HOLDS
	-- on contact for a moment, then you're thrown and it follows through
	local ready, back, hit, through = -1.2, -1.9, 0.25, 1.1
	pose(ready)
	-- the leg cocks back above and behind you, right where the follow camera sits, so you only
	-- ever saw it land (2026-11-21): for your own kick the camera steps out to the side
	-- and watches the whole swing in profile, then hands back
	local cam = workspace.CurrentCamera
	local mine = player == Players.LocalPlayer and cam ~= nil
	if mine then
		local right = fwd:Cross(Vector3.yAxis).Unit
		local look = root.Position + Vector3.new(0, 5, 0) - fwd * 2
		-- whichever side the tube (or a wall) doesn't block; if both are, come in to the wall
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Exclude
		rp.FilterDescendantsInstances = { rig, player.Character :: Instance }
		local best, bestLen = nil, -1
		for _, s in { 1, -1, 0.6, -0.6 } do
			local off = right * 26 * s
				+ Vector3.new(0, 3, 0)
				- fwd * (if math.abs(s) < 1 then 14 else 4)
			local hit = workspace:Raycast(look, off, rp)
			local len = if hit then (hit.Position - look).Magnitude - 1 else off.Magnitude
			if len > bestLen then
				best, bestLen = look + off.Unit * len, len
			end
			if hit == nil then
				break
			end
		end
		cam.CameraType = Enum.CameraType.Scriptable
		cam.CFrame = CFrame.lookAt(best :: Vector3, look)
	end
	task.spawn(function()
		local function phase(secs: number, f: (number) -> ())
			local t0 = os.clock()
			while true do
				local u = math.min(1, (os.clock() - t0) / secs)
				f(u)
				if u >= 1 then
					break
				end
				RunService.RenderStepped:Wait()
			end
		end
		phase(WIND, function(u)
			local e = 1 - (1 - u) ^ 2
			pose(ready + (back - ready) * e)
		end)
		phase(STRIKE, function(u)
			pose(back + (hit - back) * u * u)
		end)
		task.wait(HOLD)
		if mine then
			cam.CameraType = Enum.CameraType.Custom
		end
		local t1 = os.clock()
		while os.clock() - t1 < 0.35 do -- the follow-through
			local u = (os.clock() - t1) / 0.35
			pose(hit + (through - hit) * u)
			RunService.RenderStepped:Wait()
		end
		rig:Destroy()
	end)
end

local function land(player: Player)
	stop(player)
	local c = player.Character
	local root = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then -- a ring of dust where you touched down
		local ring = Instance.new("Part")
		ring.Shape = Enum.PartType.Cylinder
		ring.Anchored, ring.CanCollide, ring.CanQuery, ring.CanTouch = true, false, false, false
		ring.Material = Enum.Material.SmoothPlastic
		ring.Color = Palette.Core.CreamPaper
		ring.Transparency = 0.3
		ring.Size = Vector3.new(0.3, 3, 3)
		ring.CFrame = CFrame.new(root.Position - Vector3.new(0, 2.9, 0))
			* CFrame.Angles(0, 0, math.pi / 2)
		ring.Parent = workspace
		TweenService:Create(ring, TweenInfo.new(0.5, Enum.EasingStyle.Quad), {
			Size = Vector3.new(0.3, 16, 16),
			Transparency = 1,
		}):Play()
		Debris:AddItem(ring, 0.6)
	end
end

function Launch.init() end

function Launch.start()
	Net.on("LaunchFx", function(player: any, phase: any, toward: any)
		if typeof(player) ~= "Instance" or not player:IsA("Player") then
			return
		end
		if phase == "Charge" then
			charge(player)
		elseif phase == "Kick" then
			kick(player, toward)
		elseif phase == "Fire" then
			fire(player)
		elseif phase == "Land" then
			land(player)
		else
			stop(player)
		end
	end)
	Players.PlayerRemoving:Connect(stop)
end

return Launch
