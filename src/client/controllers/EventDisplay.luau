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
--   * AT THE START, if you're here: the teaser bursts and goes, and round the courtyard tree the six
--     flip in one by one, silhouette to real item, each with a burst of sparkle and a flash.
--   * DURING THE EVENT, THE RING ROUND THE TREE (the user: "when the event launches, they float
--     around maybe the tree"): the real items, with their own chains, notes, glow and swinging
--     pieces (util/Weapons, util/CosmeticModels, controllers/CosmeticMotion), in a slow ring above
--     head height and below the leaves (inside the lamp posts, clear of the conga ring), Krampus and
--     El Silbon taking turns. Joining after the start, they're simply there.
--   Every item bobs and turns to show its side to your camera; the hats tip their tops toward you.
--     At the tree, EVENT SHOP (a prompt) opens the event's shop. All of it goes when the
--     event's shop shuts (config/Event.open).
--   In Studio, workspace attribute "EventLive" overrides the clock (config/Event.phase).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local CosmeticModels = require(ReplicatedStorage.Shared.util.CosmeticModels)
local Event = require(ReplicatedStorage.Shared.config.Event)
local Layout = require(ReplicatedStorage.Shared.config.LobbyLayout)
local Weapons = require(ReplicatedStorage.Shared.util.Weapons)
local Shop = require(script.Parent.Shop)

local EventDisplay = {}

local RED = Color3.fromHex("#FF3A1E")
local BLUE = Color3.fromHex("#22A8FF")
local Q_RED = Color3.fromHex("#FF6A55")
local Q_BLUE = Color3.fromHex("#8FE3FF")

-- the six, in the order the teaser shows them and round the ring, the two sides taking turns;
-- `s` their size in the ring, `g` at the gate (each about 4 studs tall there, so the "?" over it
-- clears the countdown)
local ITEMS = {
	{ kind = "revolver", id = "Revolver_Krampus", side = "red", s = 2.6, g = 2.9 },
	{ kind = "revolver", id = "Revolver_Silbon", side = "blue", s = 2.6, g = 2.9 },
	-- (the knives bigger: at the revolvers' size the dagger read as a line across the courtyard)
	{ kind = "knife", id = "Karambit_Krampus", side = "red", s = 3.4, g = 2.4 },
	{ kind = "knife", id = "Knife_Silbon", side = "blue", s = 3.6, g = 1.9 },
	{ kind = "hat", id = "Krampus", side = "red", s = 1.9, g = 2.2 },
	{ kind = "hat", id = "Sombrero", side = "blue", s = 1.8, g = 2 },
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
-- THE RING
local TREE = { 0, 4 } -- the tree's middle (Blender x, y: LobbyLayout.Cylinders' trunk)
local RADIUS = 9.5 -- studs from the trunk's middle
local HEIGHT = 8.5 -- studs above the floor (a skeleton is about 5 tall; the leaves start near 16)
local LAP = 70 -- seconds a lap
-- both
local BOB = 0.25 -- studs
local FACE_RATE = 4 -- how quickly each turns to your camera
local FLIP = 0.8 -- seconds a card flip takes
local STAGGER = 0.45 -- seconds between one ring item's flip and the next at the start
local HAT_TIP = CFrame.Angles(math.rad(-28), 0, 0) -- above head height you'd only see under a brim

type Shown = { model: Model, base: CFrame, top: number } -- top: half its height, side-on
type Slot = {
	spec: any,
	shadow: Shown?,
	real: Shown?,
	yaw: number,
	flip: number?, -- when this one's flip began
	flipped: boolean,
}

local function make(spec: any, s: number): Model?
	if spec.kind == "hat" then
		return CosmeticModels.hat(spec.id, s)
	elseif spec.kind == "revolver" then
		return Weapons.revolver(s, spec.id)
	end
	return Weapons.knife(s, spec.id)
end

-- turned to show its side (to -Z), knives point up; the offset from its middle
local function sideOn(m: Model, kind: string): CFrame
	local key = (
		m:FindFirstChild("Body")
		or m:FindFirstChild("Handle")
		or m:FindFirstChild("Blade")
	) :: BasePart?
	local turn = CFrame.identity
	if kind ~= "hat" and key then
		turn = CFrame.Angles(0, -math.pi / 2, 0)
		if kind == "knife" then
			turn *= CFrame.Angles(math.pi, 0, 0)
		end
		turn *= key.CFrame:ToObjectSpace(m:GetPivot())
	end
	m:PivotTo(turn)
	local box = m:GetBoundingBox()
	return CFrame.new(-box.Position) * turn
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
	local base = sideOn(m, spec.kind)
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

	-- THE RING
	local ringAt = Layout.Centre + Vector3.new(TREE[1], HEIGHT, -TREE[2])
	local slots: { Slot } = {}
	local function buildRing(withFlip: boolean)
		local now = os.clock()
		for k, spec in ITEMS do
			local r = real(spec, spec.s)
			if r == nil then
				continue
			end
			local slot: Slot = { spec = spec, real = r, yaw = 0, flipped = not withFlip }
			if withFlip then
				slot.shadow = shadow(spec, spec.s)
				slot.flip = now + 0.6 + (k - 1) * STAGGER
				if slot.shadow then
					slot.shadow.model.Parent = folder
				end
			else
				r.model.Parent = folder
			end
			table.insert(slots, slot)
		end
	end

	-- the way in to the event's shop, at the tree
	local post = Instance.new("Part")
	post.Name = "EventShop"
	post.Anchored, post.CanCollide, post.CanQuery, post.CanTouch = true, false, false, false
	post.Size = Vector3.one
	post.Transparency = 1
	post.Position = Layout.Centre + Vector3.new(TREE[1], 3.5, -TREE[2])
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Open"
	prompt.ObjectText = "Event Shop"
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Enabled = false
	prompt.Triggered:Connect(function()
		Shop.open("EVENT")
	end)
	prompt.Parent = post
	post.Parent = folder

	local wasLive = Event.live()
	if Event.open() then
		buildRing(false)
	elseif not wasLive then
		buildTeaser()
	end
	prompt.Enabled = Event.open()

	local started = os.clock()
	local lastCheck = 0
	RunService.RenderStepped:Connect(function(dt)
		local now = os.clock()
		-- the start, seen happen
		if now - lastCheck > 0.5 then
			lastCheck = now
			local open = Event.open()
			prompt.Enabled = open
			-- (its shop shut: the ring goes)
			if wasLive and not open and #slots > 0 then
				for _, slot in slots do
					for _, sh in { slot.real or false, slot.shadow or false } do
						if sh then
							sh.model:Destroy()
						end
					end
				end
				table.clear(slots)
			end
			if not wasLive and open then
				wasLive = true
				local spec = ITEMS[tIndex]
				burst(gateAt, spec and spec.side == "red", folder, 1.4)
				tearTeaser()
				buildRing(true)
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

		-- the ring
		local n = #slots
		local turn = (now - started) / LAP * math.pi * 2
		for k, slot in slots do
			local a = turn + (k - 1) / n * math.pi * 2
			local at = ringAt
				+ Vector3.new(
					math.cos(a) * RADIUS,
					math.sin(now * 1.3 + k) * BOB,
					math.sin(a) * RADIUS
				)
			slot.yaw = face(slot.yaw, at, eye, dt)
			local spin = 0
			if slot.flip and now >= slot.flip then
				local t = (now - slot.flip) / FLIP
				spin = flipTurn(t)
				if not slot.flipped and spin >= math.pi / 2 then
					slot.flipped = true
					if slot.shadow then
						slot.shadow.model:Destroy()
						slot.shadow = nil
					end
					if slot.real then
						slot.real.model.Parent = folder
					end
					burst(at, slot.spec.side == "red", folder)
				end
				if t >= 1 then
					slot.flip = nil
					spin = 0
				end
			end
			local sh = if slot.flipped then slot.real else slot.shadow
			if sh then
				place(sh, at, slot.yaw + spin, slot.spec.kind)
			end
		end
	end)
end

return EventDisplay
