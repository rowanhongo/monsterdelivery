--!strict
-- StorkForm  (client controller)  (2026-11-22)
--
-- OWNS: players turned into storks for their run. RouteRun sets the player's "StorkForm"
--   attribute as the launch arc passes up through the clouds, and clears it on the stork
--   ride home as you rise through them again. Every client draws it: a glow and a burst at
--   the change, the body hidden (LocalTransparencyModifier), and an animated stork (StorkRig
--   "StorkBase") on the body: gliding low in Fly on the course, standing (Idle) on a
--   skateboard, beak along the way you're going.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Palette = require(ReplicatedStorage.Shared.config.Palette)
local StorkRig = require(ReplicatedStorage.Shared.util.StorkRig)
local Bandana = require(ReplicatedStorage.Shared.util.Bandana)
local Runner = require(script.Parent.Parent.runner.Runner) :: any

local C = Palette.Core
local NECK_Y, NECK_Z = 5.4, -0.5 -- the bandana: up from the feet, forward
local GLIDE = 4 -- studs over the street while flying: room to dive down to it

local StorkForm = {}

local rigs: { [Player]: any } = {}
local worn: { [Player]: BasePart } = {} -- the skin on the stork (the Stork Shop's bandana)
local tilt: { [Player]: number } = {} -- the pitch now (eased): up on a jump, nose down on a dive

-- the change: a bright glow over whatever's showing and a ring of sparkles
local function flash(target: Instance?, at: Vector3)
	if target then
		local h = Instance.new("Highlight")
		h.FillColor = C.Butter
		h.OutlineColor = C.CreamPaper
		h.FillTransparency = 0
		h.OutlineTransparency = 0
		h.DepthMode = Enum.HighlightDepthMode.Occluded
		h.Parent = target
		TweenService
			:Create(h, TweenInfo.new(0.9), { FillTransparency = 1, OutlineTransparency = 1 })
			:Play()
		Debris:AddItem(h, 1)
	end
	local a = Instance.new("Attachment")
	a.WorldPosition = at
	a.Parent = workspace.Terrain
	local p = Instance.new("ParticleEmitter")
	p.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	p.Color = ColorSequence.new(C.Butter, C.CreamPaper)
	p.Size = NumberSequence.new(1.2, 0)
	p.Lifetime = NumberRange.new(0.5, 0.9)
	p.Speed = NumberRange.new(14, 24)
	p.SpreadAngle = Vector2.new(180, 180)
	p.LightEmission = 1
	p.Rate = 0
	p.Parent = a
	p:Emit(40)
	Debris:AddItem(a, 1.2)
end

-- the baby sack as a stork (2026-11-22, the game icon): a local copy of the carried sack hangs
-- under your belly on its strap, tipped back toward the camera so you see the baby in it (the real
-- one, held at your chest, is hidden with the body)
local sacks: { [Player]: Model } = {}
local sackOf: { [Player]: Instance } = {} -- the carried sack each copy was made from
local SACK_SCALE = 0.6 -- smaller than in your arms: the stork carries it, not hides behind it
local SACK_AT = CFrame.new(0, 0.6, -1.4) * CFrame.Angles(math.rad(12), 0, 0) -- under the belly, from the stork's feet

local function dropSack(p: Player)
	if sacks[p] then
		sacks[p]:Destroy()
		sacks[p] = nil
	end
end

local function sackFor(p: Player, char: Model, rig: any): Model?
	local held = char:FindFirstChild("Carried_Baby") :: Model?
	local s = sacks[p]
	if held == nil then
		if s then
			dropSack(p)
		end
		return nil
	end
	if s and sackOf[p] == held then
		return s
	end
	dropSack(p)
	held.Archivable = true
	local c = held:Clone()
	sackOf[p] = held
	for _, d in c:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.LocalTransparencyModifier = 0
		elseif d:IsA("WeldConstraint") or d:IsA("Weld") then
			d:Destroy()
		end
	end
	c:ScaleTo(c:GetScale() * SACK_SCALE)
	c.Parent = rig.Model
	sacks[p] = c
	return c
end

local function hide(char: Model, on: boolean)
	for _, d in char:GetDescendants() do
		if (d:IsA("BasePart") or d:IsA("Decal")) and d.Name ~= "RunBoard" then -- the board stays
			local v = if on then 1 else 0
			if d.LocalTransparencyModifier ~= v then -- a write every frame re-renders the body
				d.LocalTransparencyModifier = v
			end
		end
	end
end

local function set(p: Player)
	local on = p:GetAttribute("StorkForm") == true
	local char = p.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if on and not rigs[p] then
		local rig = StorkRig.new("StorkBase")
		rigs[p] = rig
		if root then
			flash(rig.Model, root.Position)
		end
	elseif not on and rigs[p] then
		rigs[p]:destroy()
		rigs[p] = nil
		if worn[p] then
			worn[p]:Destroy()
			worn[p] = nil
		end
		dropSack(p)
		if char then
			hide(char, false)
			if root then
				flash(char, root.Position)
			end
		end
	end
end

local function watch(p: Player)
	p:GetAttributeChangedSignal("StorkForm"):Connect(function()
		set(p)
	end)
	p.CharacterAdded:Connect(function()
		set(p)
	end)
	set(p)
end

function StorkForm.init() end

function StorkForm.start()
	Players.PlayerAdded:Connect(watch)
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	Players.PlayerRemoving:Connect(function(p)
		if rigs[p] then
			rigs[p]:destroy()
			rigs[p] = nil
		end
		if worn[p] then
			worn[p]:Destroy()
			worn[p] = nil
		end
		dropSack(p)
	end)
	RunService.RenderStepped:Connect(function(dt)
		for p, rig in rigs do
			local char = p.Character
			local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if root == nil or hum == nil or char == nil then
				continue
			end
			hide(char, true) -- every frame: the camera's own fading resets it
			-- the way you're going, level: the launch flies you head first (look = up)
			local fwd = if root.Anchored then root.CFrame.UpVector else root.CFrame.LookVector
			fwd = Vector3.new(fwd.X, 0, fwd.Z)
			if fwd.Magnitude < 0.05 then
				fwd = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
			end
			local hip = if hum.RigType == Enum.HumanoidRigType.R15 then hum.HipHeight else 2
			local feet = root.Position - Vector3.new(0, root.Size.Y / 2 + hip, 0)
			local skating = p:GetAttribute("Skating") == true
			local flying = root.Anchored or not skating
			local clip = if skating then "Idle" elseif rig:has("Fly") then "Fly" else "Walk"
			rig:play(clip)
			local lift = if flying and not root.Anchored then GLIDE elseif skating then 0.6 else 0
			-- jump: nose up and climbing; dive (slide): nose down, skimming the street
			local st = hum:GetState()
			local up = st == Enum.HumanoidStateType.Jumping or st == Enum.HumanoidStateType.Freefall
			local diving = p == Players.LocalPlayer and Runner.isSliding()
			local want = if root.Anchored then 0 elseif diving then -0.45 elseif up then 0.4 else 0
			tilt[p] = (tilt[p] or 0) + (want - (tilt[p] or 0)) * math.min(1, dt * 12)
			if diving then
				lift = 1.6 -- down to skim the road (nose down), not through it
			end
			local at = feet + Vector3.new(0, lift, 0)
			local body = CFrame.lookAt(at, at + fwd.Unit) * CFrame.Angles(tilt[p], 0, 0)
			rig:moveTo(body)
			-- the skin you bought (the "Vehicle" attribute), round the base of the neck
			local skin = p:GetAttribute("Vehicle") == "Bandana"
			if skin and not worn[p] then
				worn[p] = Bandana.build(0.9)
				worn[p].Parent = rig.Model
			elseif not skin and worn[p] then
				worn[p]:Destroy()
				worn[p] = nil
			end
			if worn[p] then -- (the bones' world positions don't follow the upright pose: a fixed spot)
				worn[p].CFrame = body * CFrame.new(0, NECK_Y, NECK_Z)
			end
			local sack = sackFor(p, char, rig)
			if sack then
				sack:PivotTo(body * SACK_AT)
			end
			-- no fake disc under you: the stork casts its own shadow (2026-11-22)
		end
	end)
end

return StorkForm
