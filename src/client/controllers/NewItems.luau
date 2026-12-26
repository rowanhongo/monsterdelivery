--!strict
-- NewItems  (client controller)  Skullduggery
--
-- OWNS: the shop's NEW things (config/Cosmetics `new`: the Krampus & El Silbon six) on show over the
--   lobby, drawn on each screen only (the user, 2026-12-25: "have the guns go in the sky, spin
--   around, appear, and then they all fly into the shop"; 2026-12-26: "when people enter now,
--   they're floating in the sky"):
--   * FROM THE MOMENT YOU COME IN they float in a slow ring in the sky over the stall.
--   * ONCE A VISIT, the first time you're free to look (no window up, not off to a round), they fly
--     down one after another, circle in front of you, and fly back over the shop with a chime each;
--     then NEW IN THE SHOP! comes up. It takes nothing over: you can walk about all through it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local CosmeticModels = require(ReplicatedStorage.Shared.util.CosmeticModels)
local Layout = require(ReplicatedStorage.Shared.config.LobbyLayout)
local Weapons = require(ReplicatedStorage.Shared.util.Weapons)
local UiSound = require(ReplicatedStorage.Shared.util.UiSound)
local Windows = require(script.Parent.Parent.ui.Windows)
local Paper = require(script.Parent.Night.paper)
local S = require(script.Parent.Night.state)

local NewItems = {}

local player = Players.LocalPlayer

local Q_RED = Color3.fromHex("#FF6A55")
local Q_BLUE = Color3.fromHex("#8FE3FF")

-- the six in the sky, the two sides taking turns; `s` their size
local ITEMS = {
	{ kind = "revolver", id = "Revolver_Krampus", side = "red", s = 4 },
	{ kind = "revolver", id = "Revolver_Silbon", side = "blue", s = 4 },
	-- (the knives bigger: at the revolvers' size the dagger read as a line across the courtyard)
	{ kind = "knife", id = "Karambit_Krampus", side = "red", s = 5 },
	{ kind = "knife", id = "Knife_Silbon", side = "blue", s = 5 },
	{ kind = "hat", id = "Krampus", side = "red", s = 3.4 },
	{ kind = "hat", id = "Sombrero", side = "blue", s = 3.1 },
}

-- THE OPENING (Blender x, y and studs up, round the courtyard's centre)
local SKY = 9.6 -- the circle's height, studs up: over the heads, under a phone's top bar
local AHEAD = 24 -- studs in front of your camera, so you see it whichever way you're facing
local EDGE = Vector3.new(34, 0, 24) -- kept inside the walls
local TREE = Vector3.new(0, 0, -4) -- and out of the tree
local CLEAR = 17
local RADIUS = 11
-- THE RING they stay in: over the stall's roof and the pad's SHOP letters (studs from the courtyard's
-- centre), long side to the courtyard
local RING = Vector3.new(41, 21, -6)
local RING_X, RING_Z = 3, 9.5
local RING_TURN = 0.3 -- radians a second
local STAGGER = 0.35 -- seconds between one appearing, or leaving, and the next
local CIRCLE = 3.6 -- seconds they circle for once they're all there
local FLIGHT = 1.1 -- seconds from the sky to the ring
local TURN = 1.1 -- radians a second round the circle
local SPIN = 1.8 -- and each on itself
local HAT_TIP = CFrame.Angles(math.rad(-28), 0, 0) -- above head height you'd only see under a brim

type Shown = { model: Model, base: CFrame }
type Flyer = { spec: any, real: Shown, tail: Part, trail: Trail, flying: boolean }

local function make(spec: any, s: number): Model?
	if spec.kind == "hat" then
		return CosmeticModels.hat(spec.id, s)
	elseif spec.kind == "revolver" then
		return Weapons.revolver(s, spec.id)
	end
	return Weapons.knife(s, spec.id)
end

-- one of them, at `s` its own size, side on
local function real(spec: any, s: number): Shown?
	local m = make(spec, s)
	if m == nil then
		return nil
	end
	local root = m.PrimaryPart
	if root then
		root.Anchored = true
	end
	local base = Weapons.sideOn(m, spec.kind)
	m:PivotTo(base)
	return { model = m, base = base }
end

local function bare(name: string, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = Vector3.one * 0.2
	p.Parent = parent
	return p
end

-- a burst of sparkle in the side's colour and a quick flash, at `at`
local function burst(at: Vector3, red: boolean, parent: Instance, big: number?)
	local k = big or 1
	local colour = if red then Q_RED else Q_BLUE
	local p = bare("Burst", parent)
	p.Position = at
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(Color3.new(1, 1, 1), colour)
	e.LightEmission = 1
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.6 * k),
		NumberSequenceKeypoint.new(1, 0),
	})
	e.Lifetime = NumberRange.new(0.6, 1.1)
	e.Speed = NumberRange.new(6 * k, 12 * k)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Drag = 4
	e.Rate = 0
	e.Parent = p
	local flash = bare("Flash", parent)
	flash.Shape = Enum.PartType.Ball
	flash.Material = Enum.Material.Neon
	flash.Color = colour
	flash.Size = Vector3.one * 0.5
	flash.Position = at
	flash.Transparency = 0.2
	e:Emit(math.floor(45 * k))
	TweenService
		:Create(flash, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = Vector3.one * 4.5 * k,
			Transparency = 1,
		})
		:Play()
	task.delay(1.4, function()
		p:Destroy()
		flash:Destroy()
	end)
end

local function place(sh: Shown, at: Vector3, yaw: number, kind: string)
	sh.model:PivotTo(
		CFrame.new(at)
			* CFrame.Angles(0, yaw, 0)
			* (if kind == "hat" then HAT_TIP else CFrame.identity)
			* sh.base
	)
end

-- a streak of its side's colour behind `p`
local function streak(p: Part, red: boolean): Trail
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Position, b.Position = Vector3.new(0, 0.7, 0), Vector3.new(0, -0.7, 0)
	a.Parent, b.Parent = p, p
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a, b
	trail.Color = ColorSequence.new(if red then Q_RED else Q_BLUE)
	trail.LightEmission = 1
	trail.LightInfluence = 0
	trail.FaceCamera = true
	trail.Lifetime = 0.45
	trail.Transparency = NumberSequence.new(0.2, 1)
	trail.WidthScale = NumberSequence.new(1, 0)
	trail.Enabled = false
	trail.Parent = p
	return trail
end

-- NEW IN THE SHOP!, for a moment
local function banner()
	local gui = Paper.make("ScreenGui", {
		Name = "NewItems",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 12,
	}, player:WaitForChild("PlayerGui"))
	local hold = Paper.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.38),
		Size = UDim2.fromOffset(900, 100),
		BackgroundTransparency = 1,
	}, gui)
	S.fit(hold)
	local words = Paper.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
	}, hold)
	Paper.ransom(words, 60, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
	}).set("NEW IN THE SHOP!", "bright")
	Paper.slam(words, 1)
	-- (a tour or a window taking the screen has it away at once)
	local till = os.clock() + 3.2
	while os.clock() < till and player:GetAttribute("InRound") ~= true and not Windows.busy() do
		task.wait(0.1)
	end
	gui:Destroy()
end

function NewItems.init() end

function NewItems.start()
	local folder = Instance.new("Folder")
	folder.Name = "NewItems"
	folder.Parent = workspace

	-- (built once you're in the lobby: the models have come by then)
	local flyers: { Flyer } = {}
	local began: number? = nil -- when they set off to you
	local middle = Vector3.zero
	-- where the circle goes: in front of your camera, inside the courtyard, clear of the tree
	local function ahead(): Vector3
		local cam = workspace.CurrentCamera.CFrame
		local eye = (cam.Position - Layout.Centre) * Vector3.new(1, 0, 1)
		local look = cam.LookVector * Vector3.new(1, 0, 1)
		local at = eye + (if look.Magnitude > 0.01 then look.Unit else Vector3.zAxis) * AHEAD
		local gap = at - TREE
		if gap.Magnitude < CLEAR then
			local back = eye - TREE -- (this side of it)
			at = TREE + (if back.Magnitude > 0.01 then back.Unit else Vector3.zAxis) * CLEAR
		end
		return Layout.Centre
			+ Vector3.new(math.clamp(at.X, -EDGE.X, EDGE.X), SKY, math.clamp(at.Z, -EDGE.Z, EDGE.Z))
	end
	local seen = false
	local function free(): boolean
		return player:GetAttribute("Arriving") ~= true
			and player:GetAttribute("InRound") ~= true
			and player:GetAttribute("TourShown") ~= true
			and player:GetAttribute("InLobby") == true
			and player:GetAttribute("GiftNew") ~= true -- (after controllers/UpdateGift's window)
			and not Windows.busy()
	end
	local function open()
		-- (up against a wall or the stall it would be round your camera: it waits till you turn)
		local at = ahead()
		local gap = (at - workspace.CurrentCamera.CFrame.Position) * Vector3.new(1, 0, 1)
		if gap.Magnitude < RADIUS + 5 then
			return
		end
		seen, began, middle = true, os.clock(), at
	end
	-- where the `k`th of `n` floats over the stall at `now`
	local function ring(k: number, n: number, now: number): Vector3
		local a = now * RING_TURN + (k - 1) / n * math.pi * 2
		return Layout.Centre
			+ RING
			+ Vector3.new(math.cos(a) * RING_X, math.sin(now * 1.3 + k) * 0.4, math.sin(a) * RING_Z)
	end

	local function build()
		for _, spec in ITEMS do
			local r = real(spec, spec.s)
			if r then
				local tail = bare("Streak", folder)
				local trail = streak(tail, spec.side == "red")
				r.model.Parent = folder
				table.insert(
					flyers,
					{ spec = spec, real = r, tail = tail, trail = trail, flying = false }
				)
			end
		end
	end

	local lastCheck, said = 0, false
	RunService.RenderStepped:Connect(function()
		-- (nothing to draw for someone in a round: the lobby is far off)
		if player:GetAttribute("InLobby") ~= true or player:GetAttribute("InRound") == true then
			return
		end
		local now = os.clock()
		if #flyers == 0 then
			build()
		end
		if not seen and now - lastCheck > 0.5 then
			lastCheck = now
			if free() then
				open()
			end
		end
		local n = #flyers
		local t = if began then now - began else 0
		local back = n * STAGGER + FLIGHT + CIRCLE
		for k, f in flyers do
			local home = ring(k, n, now)
			-- how far from its place in the ring (0) to the circle in front of you (1)
			local u = 0
			if began then
				local late = (k - 1) * STAGGER
				u = math.clamp((t - late) / FLIGHT, 0, 1)
					- math.clamp((t - back - late) / FLIGHT, 0, 1)
			end
			local at = home
			if u > 0 then
				local a = t * TURN + (k - 1) / n * math.pi * 2
				local sky = middle
					+ Vector3.new(
						math.cos(a) * RADIUS,
						math.sin(now * 2 + k) * 0.5,
						math.sin(a) * RADIUS * 0.45
					)
				local e = u * u * (3 - 2 * u)
				local over = (home + sky) / 2 + Vector3.new(0, 7, 0)
				at = home:Lerp(over, e):Lerp(over:Lerp(sky, e), e)
			end
			f.tail.Position = at
			local flying = u > 0 and u < 1
			if flying ~= f.flying then
				f.flying = flying
				f.trail.Enabled = flying
				if not flying then
					burst(at, f.spec.side == "red", folder, 1.3)
					if u == 0 and free() then
						UiSound.play(UiSound.COIN, 0.6)
					end
				end
			end
			place(f.real, at, now * SPIN + k, f.spec.kind)
		end
		if began and not said and t > back + n * STAGGER + FLIGHT then
			said = true
			if free() then
				task.spawn(banner)
			end
		end
	end)
end

return NewItems
