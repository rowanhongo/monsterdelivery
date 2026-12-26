--!strict
-- EventDisplay  (client controller)  Skullduggery
--
-- OWNS: the El Silbon & Krampus event's items on show in the lobby, drawn on each screen only
--   (config/Event.live says which state):
--   * BEFORE THE EVENT, THE TEASER AT THE GATE (the user, 2026-12-22: "have them floating in front
--     of the gate, and then it's one, and then it cycles through all the item shapes... with the
--     question mark just in front of it"): one black silhouette floating under the event board,
--     rimmed in its side's colour (Krampus red, El Silbon blue), flipping like a card to the next
--     item's shape every few seconds, a big "?" in front of it in the same colour.
--   * ONCE IT'S ON, A LIGHT OPENING (the user, 2026-12-25: "nothing crazy... have the guns go in the
--     sky, spin around, appear, and then they all fly into the shop, and now they're available for
--     purchase"): the teaser bursts and goes, the six appear one by one in the sky over the
--     courtyard, circle and spin, then fly into the stall one after another with a chime each, and
--     NEW IN THE SHOP! comes up. Each player sees it once a visit, the first time they're stood in
--     the lobby with the event on: at the start itself, back from a tour, or joining later. It takes
--     nothing over: you can walk about, or go into a tour, all through it. Then it's gone.
--   In Studio, workspace attribute "EventLive" overrides the clock (config/Event.phase).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local CosmeticModels = require(ReplicatedStorage.Shared.util.CosmeticModels)
local Event = require(ReplicatedStorage.Shared.config.Event)
local Layout = require(ReplicatedStorage.Shared.config.LobbyLayout)
local Weapons = require(ReplicatedStorage.Shared.util.Weapons)
local UiSound = require(ReplicatedStorage.Shared.util.UiSound)
local Windows = require(script.Parent.Parent.ui.Windows)
local Paper = require(script.Parent.Night.paper)
local S = require(script.Parent.Night.state)

local EventDisplay = {}

local player = Players.LocalPlayer

local RED = Color3.fromHex("#FF3A1E")
local BLUE = Color3.fromHex("#22A8FF")
local Q_RED = Color3.fromHex("#FF6A55")
local Q_BLUE = Color3.fromHex("#8FE3FF")

-- the six, in the order the teaser shows them and in the sky, the two sides taking turns; `s` their
-- size in the sky, `g` at the gate (each about 4 studs tall there, so the "?" over it clears the
-- countdown)
local ITEMS = {
	{ kind = "revolver", id = "Revolver_Krampus", side = "red", s = 4, g = 2.9 },
	{ kind = "revolver", id = "Revolver_Silbon", side = "blue", s = 4, g = 2.9 },
	-- (the knives bigger: at the revolvers' size the dagger read as a line across the courtyard)
	{ kind = "knife", id = "Karambit_Krampus", side = "red", s = 5, g = 2.4 },
	{ kind = "knife", id = "Knife_Silbon", side = "blue", s = 5, g = 1.9 },
	{ kind = "hat", id = "Krampus", side = "red", s = 3.4, g = 2.2 },
	{ kind = "hat", id = "Sombrero", side = "blue", s = 3.1, g = 2 },
}

-- THE TEASER: under the board, in front of the bars (the piers' fronts at Blender y -39), its middle
-- low enough that the "?" over it sits under the countdown (whose lower edge is 8 studs up)
-- close in to the bars so nobody stands in it (the user: "move it closer to the gate"): the
-- widest, the sombrero, still clears them mid-flip
local GATE = { 0, -38.2 }
local GATE_HEIGHT = 2.9
local SHOW = 2.6 -- seconds each shape shows before the next flip
-- the "?" floats this far over the shape's top, and a little toward you so it's never behind it
-- (the user: "right now it's like just behind the item, doesn't look that good")
local MARK_UP, MARK_OUT = 1, 0.6
local MARK_SIZE = 2 -- (2.4 covered the countdown's minutes)
local AWAY = CFrame.new(0, -500, 0) -- where the teaser's other shapes wait
-- THE OPENING (Blender x, y and studs up, round the courtyard's centre)
local SKY = 9.6 -- the circle's height, studs up: over the heads, under a phone's top bar
local AHEAD = 24 -- studs in front of your camera, so you see it whichever way you're facing
local EDGE = Vector3.new(34, 0, 24) -- kept inside the walls
local TREE = Vector3.new(0, 0, -4) -- and out of the tree
local CLEAR = 17
local RADIUS = 11
local STALL = Vector3.new(43, 7, -6) -- over the shop's counter, under its awning
local STAGGER = 0.35 -- seconds between one appearing, or leaving, and the next
local CIRCLE = 3.6 -- seconds they circle for once they're all there
local FLIGHT = 0.9 -- seconds from the sky to the stall
local TURN = 1.1 -- radians a second round the circle
local SPIN = 3.4 -- and each on itself
-- both
local BOB = 0.25 -- studs
local FACE_RATE = 4 -- how quickly each turns to your camera
local FLIP = 0.8 -- seconds a card flip takes
local HAT_TIP = CFrame.Angles(math.rad(-28), 0, 0) -- above head height you'd only see under a brim

type Shown = { model: Model, base: CFrame, top: number } -- top: half its height, side-on
type Flyer = { spec: any, real: Shown, at: Vector3, stage: number, trail: Part }

local function make(spec: any, s: number): Model?
	if spec.kind == "hat" then
		return CosmeticModels.hat(spec.id, s)
	elseif spec.kind == "revolver" then
		return Weapons.revolver(s, spec.id)
	end
	return Weapons.knife(s, spec.id)
end

-- half its height as it stands (world up), from its parts' corners
local function halfHeight(m: Model): number
	local lo, hi = math.huge, -math.huge
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 1 then
			local h = p.Size / 2
			for _, c in
				{
					Vector3.new(h.X, h.Y, h.Z),
					Vector3.new(-h.X, h.Y, h.Z),
					Vector3.new(h.X, -h.Y, h.Z),
					Vector3.new(h.X, h.Y, -h.Z),
				}
			do
				for _, s in { 1, -1 } do
					local y = (p.CFrame * (c * s)).Y
					lo, hi = math.min(lo, y), math.max(hi, y)
				end
			end
		end
	end
	return if hi > lo then (hi - lo) / 2 else 1
end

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
	return { model = m, base = base, top = halfHeight(m) }
end

-- the teaser look: black all over (painted black too, so it's never seen in colour while the
-- highlight catches up), a rim of its side's colour, nothing emitted
local function shadow(spec: any, s: number): Shown?
	local sh = real(spec, s)
	if sh == nil then
		return nil
	end
	for _, d in sh.model:GetDescendants() do
		if d:IsA("ParticleEmitter") then
			d:Destroy()
		elseif d:IsA("SpecialMesh") then
			d.TextureId = ""
			d.VertexColor = Vector3.zero
		elseif d:IsA("MeshPart") then
			d.TextureID = ""
		end
		if d:IsA("BasePart") then
			d.Color = Color3.new(0, 0, 0)
			d.Material = Enum.Material.SmoothPlastic
		end
	end
	local h = Instance.new("Highlight")
	h.FillColor = Color3.new(0, 0, 0)
	h.FillTransparency = 0
	h.OutlineColor = if spec.side == "red" then RED else BLUE
	h.OutlineTransparency = 0
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Parent = sh.model
	return sh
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

-- the yaw that turns -Z from `at` toward `eye` (level), eased from `yaw`
local function face(yaw: number, at: Vector3, eye: Vector3, dt: number): number
	local to = Vector3.new(eye.X - at.X, 0, eye.Z - at.Z)
	if to.Magnitude < 0.01 then
		return yaw
	end
	local want = math.atan2(-to.X, -to.Z)
	local d = (want - yaw + math.pi) % (math.pi * 2) - math.pi
	return yaw + d * math.min(1, dt * FACE_RATE)
end

local function place(sh: Shown, at: Vector3, yaw: number, kind: string)
	sh.model:PivotTo(
		CFrame.new(at)
			* CFrame.Angles(0, yaw, 0)
			* (if kind == "hat" then HAT_TIP else CFrame.identity)
			* sh.base
	)
end

-- a card flip's extra turn at time `t` of FLIP (eased: fast then settling), 0 to a full turn
local function flipTurn(t: number): number
	return (1 - (1 - math.clamp(t, 0, 1)) ^ 3) * math.pi * 2
end

-- a streak of its side's colour behind `p`
local function streak(p: Part, at: Vector3, red: boolean)
	p.Position = at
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
	trail.Parent = p
end

-- NEW IN THE SHOP!, for a moment
local function banner()
	local gui = Paper.make("ScreenGui", {
		Name = "EventNews",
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

function EventDisplay.init() end

function EventDisplay.start()
	if Event.Fallback == nil then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "EventDisplay"
	folder.Parent = workspace

	-- THE TEASER
	local gateAt = Layout.Centre + Vector3.new(GATE[1], GATE_HEIGHT, -GATE[2])
	local teaser: { Shown } = {}
	local tIndex, tYaw, tNext, tFlip = 1, math.pi, os.clock() + SHOW, nil :: number?
	local swapped = false -- this flip has changed the shape
	local mark: Part? = nil
	local markText: TextLabel? = nil
	local function setMark(spec: any)
		if markText then
			markText.TextColor3 = if spec.side == "red" then Q_RED else Q_BLUE
		end
	end
	local function buildTeaser()
		for _, spec in ITEMS do
			local sh = shadow(spec, spec.g)
			if sh then
				table.insert(teaser, sh)
			end
		end
		if #teaser == 0 then
			return
		end
		-- all of them in the world from the start (a highlight takes a moment to catch a model that
		-- has just arrived), the ones not showing far below
		for _, sh in teaser do
			sh.model:PivotTo(AWAY)
			sh.model.Parent = folder
		end
		local m = bare("Mark", folder)
		local b = Instance.new("BillboardGui")
		b.Name = "Mystery"
		b.Size = UDim2.fromScale(MARK_SIZE, MARK_SIZE)
		b.LightInfluence = 0
		b.MaxDistance = 160
		b.Adornee = m
		local q = Instance.new("TextLabel")
		q.BackgroundTransparency = 1
		q.Size = UDim2.fromScale(1, 1)
		q.FontFace = Font.fromEnum(Enum.Font.LuckiestGuy)
		q.TextScaled = true
		q.Text = "?"
		local st = Instance.new("UIStroke")
		st.Thickness = 5
		st.Color = Color3.new(0, 0, 0)
		st.Parent = q
		q.Parent = b
		b.Parent = m
		mark, markText = m, q
		setMark(ITEMS[1])
	end
	local function tearTeaser()
		for _, sh in teaser do
			sh.model:Destroy()
		end
		teaser = {}
		if mark then
			mark:Destroy()
			mark = nil
		end
	end

	-- THE OPENING
	local flyers: { Flyer } = {}
	local began: number? = nil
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
		for _, spec in ITEMS do
			local r = real(spec, spec.s)
			if r then
				local t = bare("Streak", folder)
				table.insert(
					flyers,
					{ spec = spec, real = r, at = Vector3.zero, stage = 0, trail = t }
				)
			end
		end
	end
	local function finish()
		for _, f in flyers do
			f.real.model:Destroy()
			f.trail:Destroy()
		end
		table.clear(flyers)
		began = nil
	end

	if not Event.live() then
		buildTeaser()
	end

	local lastCheck = 0
	RunService.RenderStepped:Connect(function(dt)
		local now = os.clock()
		if now - lastCheck > 0.5 then
			lastCheck = now
			if #teaser > 0 and Event.live() then
				local spec = ITEMS[tIndex]
				burst(gateAt, spec.side == "red", folder, 1.4)
				tearTeaser()
			end
			if not seen and Event.phase() == "on" and free() then
				open()
			end
		end
		local cam = workspace.CurrentCamera
		local eye = if cam then cam.CFrame.Position else gateAt

		-- the teaser: bob, face you, flip to the next shape every SHOW seconds
		if #teaser > 0 then
			local at = gateAt + Vector3.new(0, math.sin(now * 1.3) * BOB, 0)
			tYaw = face(tYaw, at, eye, dt)
			local spin = 0
			if tFlip == nil and now >= tNext then
				tFlip = now
			end
			if tFlip then
				local t = (now - tFlip) / FLIP
				spin = flipTurn(t)
				-- edge-on: the next shape
				if spin >= math.pi / 2 and not swapped then
					swapped = true
					teaser[tIndex].model:PivotTo(AWAY)
					tIndex = tIndex % #teaser + 1
					setMark(ITEMS[tIndex])
				end
				if t >= 1 then
					tFlip = nil
					swapped = false
					spin = 0
					tNext = now + SHOW
				end
			end
			local cur = teaser[tIndex]
			place(cur, at, tYaw + spin, ITEMS[tIndex].kind)
			if mark then
				local to = Vector3.new(eye.X - at.X, 0, eye.Z - at.Z)
				local out = if to.Magnitude > 0.01 then to.Unit * MARK_OUT else Vector3.zero
				mark.Position = at + Vector3.new(0, cur.top + MARK_UP, 0) + out
			end
		end

		-- the opening
		local t = if began then now - began else 0
		local n = #flyers
		if began and n > 0 then
			local leave = 0.4 + n * STAGGER + CIRCLE
			local gone = 0
			for k, f in flyers do
				local red = f.spec.side == "red"
				local a = t * TURN + (k - 1) / n * math.pi * 2
				local sky = middle
					+ Vector3.new(
						math.cos(a) * RADIUS,
						math.sin(now * 2 + k) * 0.5,
						math.sin(a) * RADIUS * 0.45
					)
				local out = t - leave - (k - 1) * STAGGER
				if f.stage == 0 and t >= 0.4 + (k - 1) * STAGGER then
					f.stage = 1
					f.real.model.Parent = folder
					burst(sky, red, folder, 1.3)
				end
				if f.stage == 1 and out < 0 then
					f.at = sky
				elseif f.stage == 1 then
					-- (up a little, then down into the stall)
					f.stage = 2
					streak(f.trail, sky, red)
				end
				if f.stage == 2 then
					local u = math.clamp(out / FLIGHT, 0, 1)
					u *= u
					local stall = Layout.Centre + STALL
					local over = (f.at + stall) / 2 + Vector3.new(0, 7, 0)
					local at = f.at:Lerp(over, u):Lerp(over:Lerp(stall, u), u)
					f.trail.Position = at
					place(f.real, at, now * SPIN * 2, f.spec.kind)
					if u >= 1 then
						f.stage = 3
						f.real.model.Parent = nil
						burst(stall, red, folder)
						if free() then
							UiSound.play(UiSound.COIN, 0.6)
						end
					end
				elseif f.stage == 1 then
					place(f.real, sky, now * SPIN + k, f.spec.kind)
				elseif f.stage == 3 then
					gone += 1
				end
			end
			if gone == n then
				finish()
				if free() then
					task.spawn(banner)
				end
			end
		end
	end)
end

return EventDisplay
