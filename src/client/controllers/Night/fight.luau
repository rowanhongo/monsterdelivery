--!strict
-- Night/fight  (client)  Skullduggery
--
-- YOUR HANDS IN THE DARK (services/Night/darkfight decides; this is the buttons, the aim and what's seen):
--   * THE MURDERER: STAB (click, R2, its button) whoever is close, and THROW (Q, L2, its button) the
--     knife straight ahead, one a second (the user, 2026-12-26: "instead of stab, there's a stab and a
--     throw button... it goes in front of them").
--   * A GUEST: SHOOT (click, R2, its button), 3 bullets for the whole round, drawn on the button. Each
--     shot lights the room for a blink. A hit stuns the murderer.
-- THE AIM: where the pointer is with a mouse, the middle of the screen otherwise, helped onto whoever is
-- close to it (more for a thumb than a mouse).

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.config.Night)
local Device = require(ReplicatedStorage.Shared.util.Device)
local Net = require(ReplicatedStorage.Shared.net)
local Own = require(ReplicatedStorage.Shared.util.Own)
local Weapons = require(ReplicatedStorage.Shared.util.Weapons)
local Input = require(script.Parent.Parent.Input)
local Keys = require(script.Parent.Parent.Parent.ui.Keys)
local Blackout = require(script.Parent.blackout) :: any
local Coach = require(script.Parent.coach)
local DarkView = require(script.Parent.darkview)
local AimCam = require(script.Parent.aimcam)
local Eyes = require(script.Parent.eyes)
local Hands = require(script.Parent.hands) :: any
local Paper = require(script.Parent.paper)
local S = require(script.Parent.state)

local Fight = {}

local player = Players.LocalPlayer
local make = Paper.make
-- THE KNIFE'S TWO SOUNDS (the user, 2026-12-06): every swing a blade's swish; the heavy
-- swoosh-and-stab only when it kills
local WHOOSH = "rbxassetid://5789211405" -- "sword_swing_fast_whoosh_blade_ring_001", 0.3 s
local STAB = "rbxassetid://102755180901852"
local EMPTY = "rbxassetid://134410911353980" -- a dry click ("clock tick")

function Fight.sound(id: string, volume: number, at: Vector3?, speed: number?)
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = volume
	s.PlaybackSpeed = speed or 1
	if at then
		local a = Instance.new("Attachment")
		a.WorldPosition = at
		a.Parent = workspace.Terrain
		s.RollOffMaxDistance = 120
		s.RollOffMinDistance = 12
		s.Parent = a
		Debris:AddItem(a, 3)
	else
		s.Parent = workspace.CurrentCamera
	end
	s:Play()
	Debris:AddItem(s, 3)
end

------------------------------------------------------------------------------- the buttons

export type Pad = { button: TextButton, words: any, place: () -> () }
-- one of the dark's buttons: round, over the jump button, on a phone (`slot` 1; 2 is beside it); a bar
-- with its key at the foot of the screen otherwise, right of your skeleton (2 is above it)
function Fight.button(
	gui: ScreenGui,
	name: string,
	words: string,
	key: string,
	pad: Enum.KeyCode,
	slot: number
): Pad
	local b = make("TextButton", {
		Name = name,
		AnchorPoint = Vector2.new(0.5, 1),
		BackgroundColor3 = Paper.BLOOD,
		BorderSizePixel = 0,
		Text = "",
		Visible = false,
	}, gui)
	local corner = make("UICorner", {}, b)
	make("UIStroke", {
		Color = Paper.WHITE,
		Thickness = 2.5,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, b)
	-- what to press, then what it does: the mouse, LEFT CLICK: STAB (the user, 2026-12-27: "how do they
	-- kill, how do they throw. You left click... they wouldn't know that"), or [Q] THROW
	local row = make("Frame", {
		Name = "Row",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
	}, b)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 10),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, row)
	local label = Paper.words(row, {
		Name = "Words",
		LayoutOrder = 2,
		FontFace = Paper.LABEL,
		TextColor3 = Paper.WHITE,
		Text = words,
	})
	local clicks = key == "CLICK"
	local cap: GuiObject
	local mouse: Frame? = nil
	if clicks then
		cap = make("Frame", {
			Name = "Key",
			LayoutOrder = 1,
			Size = UDim2.fromOffset(34, 38),
			BackgroundTransparency = 1,
		}, row)
		mouse = Coach.mouse(cap, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
		})
		Keys.glyph(cap, pad, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(40, 40),
		})
	else
		local square = make("TextLabel", {
			Name = "Key",
			LayoutOrder = 1,
			Size = UDim2.fromOffset(34, 34),
			BackgroundColor3 = Paper.PAPER,
			BorderSizePixel = 0,
			FontFace = Paper.LABEL,
			TextSize = 23,
			TextColor3 = Paper.INK,
		}, row)
		make("UICorner", { CornerRadius = UDim.new(0, 6) }, square)
		Keys.cap(square, key, pad, 40)
		cap = square
	end
	local size = make("UIScale", {}, b)
	local rest = 1
	local function place()
		local mode = Device.mode()
		label.Text = if clicks and mode == "Keys" then "LEFT CLICK: " .. words else words
		if mouse then
			mouse.Visible = mode == "Keys"
			cap.Visible = mode ~= "Touch"
		end
		if not Device.prefersTouch() then
			rest = S.scale() * (if Coach.big() then 1.25 else 1)
			size.Scale = rest
			corner.CornerRadius = UDim.new(0, 10)
			b.Size = UDim2.fromOffset(270, 54)
			-- (beside your skeleton, not over it: it stands in the middle, Night/aimcam)
			b.Position = UDim2.new(0.57, 135 * rest, 1, -26 - (slot - 1) * 66 * rest)
			label.AutomaticSize = Enum.AutomaticSize.X
			label.Size = UDim2.fromScale(0, 1)
			label.TextSize = 24
			return
		end
		rest = 1
		size.Scale = 1
		corner.CornerRadius = UDim.new(0.5, 0)
		label.AutomaticSize = Enum.AutomaticSize.None
		label.Size = UDim2.fromScale(1, 1)
		label.TextSize = 17
		b.Size = UDim2.fromOffset(70, 70)
		local touchGui = player.PlayerGui:FindFirstChild("TouchGui")
		local jump = touchGui and touchGui:FindFirstChild("JumpButton", true) :: GuiObject?
		if jump and jump.AbsoluteSize.X > 0 then
			local at = jump.AbsolutePosition - gui.AbsolutePosition
			b.Position =
				UDim2.fromOffset(at.X + jump.AbsoluteSize.X / 2 - (slot - 1) * 80, at.Y - 8)
		else
			b.Position = UDim2.new(1, -75 - (slot - 1) * 80, 1, -150)
		end
	end
	place()
	-- (it breathes while it's up, for as long as you're learning)
	local beat: RBXScriptConnection? = nil
	local function still()
		if beat then
			beat:Disconnect()
			beat = nil
		end
	end
	b:GetPropertyChangedSignal("Visible"):Connect(function()
		place()
		still()
		if b.Visible and Coach.big() then
			beat = RunService.RenderStepped:Connect(function()
				size.Scale = rest * (1 + 0.05 * math.sin(os.clock() * 6 + slot))
			end)
		end
	end)
	b.Destroying:Once(still)
	b.Destroying:Once(Device.onMode(place))
	return { button = b, words = label, place = place }
end

-- THE BULLETS LEFT: three brass rounds, beside SHOOT on a phone, over it otherwise; a spent one is
-- only its shadow
export type Bullets = { set: (n: number) -> () }
local BRASS = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromHex("#8A5A14")),
	ColorSequenceKeypoint.new(0.28, Color3.fromHex("#FFE9A6")),
	ColorSequenceKeypoint.new(0.5, Color3.fromHex("#E9AE34")),
	ColorSequenceKeypoint.new(1, Color3.fromHex("#7A4C10")),
})
local COPPER = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromHex("#7A3216")),
	ColorSequenceKeypoint.new(0.28, Color3.fromHex("#FFC49A")),
	ColorSequenceKeypoint.new(0.5, Color3.fromHex("#D0703A")),
	ColorSequenceKeypoint.new(1, Color3.fromHex("#6B2A12")),
})
function Fight.bullets(over: TextButton): Bullets
	local row = make("Frame", {
		Name = "Bullets",
		Size = UDim2.fromOffset(78, 44),
		BackgroundTransparency = 1,
	}, over)
	local function place()
		if Device.prefersTouch() then
			row.AnchorPoint = Vector2.new(1, 0.5)
			row.Position = UDim2.new(0, -16, 0.5, 0)
		else
			row.AnchorPoint = Vector2.new(0.5, 1)
			row.Position = UDim2.new(0.5, 0, 0, -16)
		end
	end
	place()
	over.Destroying:Once(Device.onMode(place))
	local all = {}
	for i = 1, Config.Guns.bullets do
		local round = make("Frame", {
			Name = "Bullet",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, (i - (Config.Guns.bullets + 1) / 2) * 27, 0.5, 0),
			Size = UDim2.fromOffset(20, 44),
			BackgroundTransparency = 1,
		}, row)
		local pieces = {}
		local function piece(
			wide: number,
			tall: number,
			foot: number,
			corner: UDim,
			metal: ColorSequence,
			z: number
		)
			local p = make("Frame", {
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 1, -foot),
				Size = UDim2.fromOffset(wide, tall),
				BackgroundColor3 = Paper.WHITE,
				BorderSizePixel = 0,
				ZIndex = z,
			}, round)
			make("UICorner", { CornerRadius = corner }, p)
			local shine = make("UIGradient", { Color = metal }, p)
			local edge = make("UIStroke", { Color = Paper.INK, Thickness = 1.5 }, p)
			table.insert(pieces, { part = p, shine = shine, edge = edge })
		end
		piece(14, 28, 15, UDim.new(0.5, 0), COPPER, 1) -- the slug
		piece(16, 23, 3, UDim.new(0, 2), BRASS, 2) -- the case
		piece(20, 5, 0, UDim.new(0, 2), BRASS, 3) -- its rim
		all[i] = { size = make("UIScale", {}, round), pieces = pieces, has = true }
	end
	return {
		set = function(n: number)
			for i, b in all do
				local has = i <= n
				if has ~= b.has then
					b.has = has
					for _, p in b.pieces do
						p.shine.Enabled = has
						p.edge.Enabled = has
						p.part.BackgroundColor3 = if has
							then Paper.WHITE
							else Color3.fromHex("#3B3336")
					end
					b.size.Scale = 1.5
					TweenService:Create(
						b.size,
						TweenInfo.new(0.25, Enum.EasingStyle.Quad),
						{ Scale = if has then 1 else 0.88 }
					):Play()
				end
			end
		end,
	}
end

------------------------------------------------------------------------------- the aim

local rays = RaycastParams.new()
rays.FilterType = Enum.RaycastFilterType.Exclude
rays.RespectCanCollide = true

-- the world point under the ring, and whether that's someone. `marks`: who the aim may be helped onto,
-- within `reach` studs (head or chest, whichever's nearer the ring: Config.Guns.assist degrees)
function Fight.aim(marks: { Model }, reach: number): (Vector3, boolean)
	local cam = workspace.CurrentCamera.CFrame
	local from, dir = AimCam.pivot() or cam.Position, cam.LookVector
	rays.FilterDescendantsInstances = AimCam.bodies()
	local best, bestDot = nil, math.cos(math.rad((Config.Guns.assist :: any)[Device.mode()] or 9))
	local deep: number? = nil
	for _, m in marks do
		for _, name in { "Head", "UpperTorso" } do
			local r = m:FindFirstChild(name)
			if r and r:IsA("BasePart") then
				local to = r.Position - from
				local dot = dir:Dot((r.Position - cam.Position).Unit)
				if to.Magnitude <= reach and workspace:Raycast(from, to, rays) == nil then
					if to:Dot(dir) > 0 then
						deep = to:Dot(dir)
					end
					if dot > bestDot then
						best, bestDot = r.Position, dot
					end
				end
			end
		end
	end
	if best then
		return best, true
	end
	local hit = workspace:Raycast(from, dir * 300, rays)
	return if hit then hit.Position else from + dir * (deep or 300), false
end

------------------------------------------------------------------------------- the flying knife

local mineFlying: (() -> ())? = nil
-- a knife end over end from `from` along `dir`, `long` studs; returns what takes it away
function Fight.fly(from: Vector3, dir: Vector3, long: number, source: Model?): () -> ()
	local knife = if source then source:Clone() else Weapons.knife(1.15)
	local root = knife:FindFirstChild("Root") :: BasePart?
	for _, d in knife:GetDescendants() do
		if d:IsA("Weld") and d.Name == "Hold" and d.Parent == root then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.CanCollide, d.CanQuery, d.CanTouch = false, false, false
		end
	end
	if root == nil then
		knife:Destroy()
		return function() end
	end
	root.Anchored = true
	-- (half as big again as in the hand, and a streak behind it: it's by in a fifth of a second)
	knife:ScaleTo(knife:GetScale() * 1.5)
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Position, b.Position = Vector3.new(0, 0, 0.35), Vector3.new(0, 0, -0.35)
	a.Parent, b.Parent = root, root
	local streak = Instance.new("Trail")
	streak.Attachment0, streak.Attachment1 = a, b
	streak.Lifetime = 0.16
	streak.FaceCamera = true
	streak.LightEmission = 0.8
	streak.LightInfluence = 0
	streak.Color = ColorSequence.new(Color3.fromHex("#FFF1D6"))
	streak.Transparency = NumberSequence.new(0.25, 1)
	streak.Parent = root
	local look = CFrame.lookAlong(from, dir)
	knife.Parent = workspace
	local t0 = os.clock()
	local now = look
	local key = {}
	local loop: RBXScriptConnection
	local over = false
	local function stop()
		if over then
			return
		end
		over = true
		loop:Disconnect()
		DarkView.drop(key)
		knife:Destroy()
	end
	loop = RunService.RenderStepped:Connect(function()
		local gone = (os.clock() - t0) * Config.Throw.speed
		local at = math.min(gone, long)
		-- (the blade points along -Y: turned to fly point first, tumbling)
		local spin = if gone < long then -(os.clock() - t0) * 26 else 0
		now = look
			* CFrame.new(0, 0, -at)
			* CFrame.Angles(spin, 0, 0)
			* CFrame.Angles(math.rad(90), 0, 0)
		root.CFrame = now
		-- (stuck in the wall a moment)
		-- (nor a moment into the light: it would point back at who threw it)
		if
			gone > long + Config.Throw.speed * 0.5
			or (
				workspace:GetAttribute("NightStage") ~= "blackout"
				and player:GetAttribute("Practising") == nil
			)
		then
			stop()
		end
	end)
	-- (a guest sees it too, over the dark, while nothing's in the way)
	if S.role ~= "Murderer" or S.out then
		DarkView.add(key, knife, function()
			local cam = workspace.CurrentCamera.CFrame.Position
			rays.FilterDescendantsInstances = { player.Character :: Instance }
			return if workspace:Raycast(cam, (now.Position - cam) * 0.97, rays) == nil
				then now
				else nil
		end)
	end
	Fight.sound(WHOOSH, 1.1, from, 0.85)
	return stop
end

------------------------------------------------------------------------------- the round

local function dark(): boolean
	return workspace:GetAttribute("NightPhase") == "Night"
		and workspace:GetAttribute("NightStage") == "blackout"
		and S.role ~= nil
		and not S.out
		-- (in hand: the dark's first and last moments have nothing drawn, and the server hears nothing)
		and player.Character ~= nil
		and player.Character:GetAttribute("Holding")
			== (if S.role == "Murderer" then "Knife" else "Revolver")
end

local function weapon(name: string): Model?
	local c = player.Character
	local ref = c and c:FindFirstChild("Arms") :: ObjectValue?
	local m = ref and ref.Value and ref.Value:FindFirstChild(name)
	return if m and m:IsA("Model") then m else nil
end

local function myRoot(): BasePart?
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end

Fight.weapon = weapon

local function stunned(): boolean
	local till = player.Character and player.Character:GetAttribute("Stunned")
	return type(till) == "number" and till > workspace:GetServerTimeNow()
end

-- YOURSELF SEEN IN THE DARK (Night/darkview), while `on`: your own skeleton from behind, dim, with your
-- revolver bright in its hand, drawn again over the dark. (Till 2026-12-27 a revolver in a hand of its own, at
-- the lower right like a first-person game, with the camera eleven studs behind it: it never pointed where
-- the shot went.) The shot's star is at its muzzle.
local seeing = false
local kickAt = -10
local star: Frame? = nil

function Fight.showGun(on: boolean)
	if on == seeing then
		return
	end
	if not on then
		seeing = false
		if star then
			star.Visible = false
		end
		DarkView.drop("gun")
		return
	end
	local gun = weapon("Revolver")
	local body = player.Character
	if gun == nil or body == nil then
		return
	end
	local m = Instance.new("Model")
	local mid = Instance.new("Part")
	mid.Name = "Mid"
	mid.Size = Vector3.one * 0.05
	mid.Transparency = 1
	mid.CFrame = CFrame.identity
	mid.Parent = m
	m.PrimaryPart = mid
	local from: { BasePart } = {}
	local function draw(d: Instance, dim: boolean)
		if
			not d:IsA("BasePart")
			or d.Transparency > 0.95
			or string.sub(d.Name, -7) == "Outline" -- (black on black)
		then
			return
		end
		local c = d:Clone()
		for _, x in c:GetChildren() do
			if not x:IsA("DataModelMesh") and not x:IsA("SurfaceAppearance") then
				x:Destroy()
			end
		end
		table.insert(from, d)
		c.Name = "P" .. #from
		c.LocalTransparencyModifier = 0
		if dim then
			c.Color = c.Color:Lerp(Color3.new(0, 0, 0), 0.45)
		else
			c.Color = c.Color:Lerp(Color3.new(1, 1, 1), 0.6)
		end
		c.Parent = m
	end
	for _, d in body:GetDescendants() do
		draw(d, true)
	end
	for _, d in gun:GetDescendants() do
		draw(d, false)
	end
	seeing = true
	-- (drawn afresh: the screen may have changed size)
	if star then
		star:Destroy()
	end
	star = DarkView.flash(Paper.flash)
	local parts: { BasePart } = {}
	local copy = DarkView.add("gun", m, function(): CFrame?
		local cam = workspace.CurrentCamera
		local s = star
		if s then
			local bang = os.clock() - kickAt < 0.1
			s.Visible = bang
			local at = bang and Blackout.muzzle(player.Character)
			if at then
				local v = cam:WorldToViewportPoint(at)
				s.Position = UDim2.fromScale(v.X / cam.ViewportSize.X, v.Y / cam.ViewportSize.Y)
			end
		end
		-- (a wall right behind you brings the camera in on your own skull: then it isn't drawn)
		local r = myRoot()
		if
			r == nil
			or (cam.CFrame.Position - r.Position - Vector3.new(0, 2.6, 0)).Magnitude < 3.2
		then
			return nil
		end
		for i, c in parts do
			c.CFrame = from[i].CFrame
		end
		return CFrame.identity
	end)
	m:Destroy()
	if copy then
		for i = 1, #from do
			parts[i] = copy:FindFirstChild("P" .. i) :: BasePart
		end
	end
end

-- you fire at `at`: the bang, the flash and the bullet, from your revolver's muzzle
function Fight.shoot(at: Vector3)
	local root = myRoot()
	local muzzle = Blackout.muzzle(player.Character) or (root and root.Position)
	if muzzle == nil then
		return
	end
	kickAt = os.clock()
	Blackout.shot(muzzle, at)
end

-- THE RING in the middle of the screen, on every device: where the shot goes. RED when it's on someone:
-- fire now and it hits. Returns what draws it each frame (`marks`: who there is to hit); the
-- tutorial has one too
function Fight.sight(gui: ScreenGui): (armed: boolean, marks: () -> { Model }, reach: number) -> ()
	local sight = make("Frame", {
		Name = "Sight",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(30, 30),
		BackgroundTransparency = 1,
		Visible = false,
	}, gui)
	local parts: { Instance } = {}
	local function ring(size: number, thick: number, colour: Color3)
		local o = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(size, size),
			BackgroundTransparency = 1,
		}, sight)
		make("UICorner", { CornerRadius = UDim.new(1, 0) }, o)
		return make("UIStroke", { Color = colour, Thickness = thick }, o)
	end
	ring(28, 5, Paper.INK)
	table.insert(parts, ring(30, 3, Paper.WHITE))
	local dot = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(5, 5),
		BackgroundColor3 = Paper.WHITE,
		BorderSizePixel = 0,
	}, sight)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, dot)
	make("UIStroke", { Color = Paper.INK, Thickness = 1.5 }, dot)
	local size = make("UIScale", {}, sight)
	local looked, hot = 0, false
	return function(armed: boolean, marks: () -> { Model }, reach: number)
		sight.Visible = armed
		if not armed then
			return
		end
		if os.clock() - looked > 0.04 then
			looked = os.clock()
			local _, onThem = Fight.aim(marks(), reach)
			if onThem ~= hot then
				hot = onThem
				local colour = if hot then Color3.fromHex("#FF3B3B") else Paper.WHITE
				for _, s in parts do
					(s :: UIStroke).Color = colour
				end
				dot.BackgroundColor3 = colour
				size.Scale = if hot then 1.25 else 1
			end
		end
	end
end

-- a thrown knife takes a moment to get there: at someone running, thrown ahead of them
function Fight.lead(at: Vector3, onThem: boolean): Vector3
	local root = myRoot()
	if not onThem or root == nil then
		return at
	end
	local best: BasePart?, gap = nil, 3
	for _, m in Hands.others() do
		local r = m:FindFirstChild("HumanoidRootPart")
		if r and r:IsA("BasePart") then
			local d = ((r.Position - at) * Vector3.new(1, 0, 1)).Magnitude
			if d < gap then
				best, gap = r, d
			end
		end
	end
	if best == nil then
		return at
	end
	local t = math.min((at - root.Position).Magnitude / Config.Throw.speed, 0.35)
	return at + best.AssemblyLinearVelocity * Vector3.new(1, 0, 1) * t
end

function Fight.start()
	AimCam.start()
	local gui = make("ScreenGui", {
		Name = "TourFight",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 7,
	}, player:WaitForChild("PlayerGui"))
	local stab = Fight.button(gui, "Stab", "STAB", "CLICK", Enum.KeyCode.ButtonR2, 1)
	local throw = Fight.button(gui, "Throw", "THROW", "Q", Enum.KeyCode.ButtonL2, 2)
	local shoot = Fight.button(gui, "Shoot", "SHOOT", "CLICK", Enum.KeyCode.ButtonR2, 1)
	local left = Fight.bullets(shoot.button)
	local sight = Fight.sight(gui)
	local reach = Coach.reach(gui)
	local reached: Model? = nil
	local reachAt = 0
	local note = Paper.words(gui, {
		Name = "Note",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.62),
		Size = UDim2.fromOffset(620, 60),
		FontFace = Paper.LABEL,
		TextSize = 40,
		TextColor3 = Paper.WHITE,
		Visible = false,
	})
	make("UIStroke", { Color = Paper.INK, Thickness = 4 }, note)
	S.fit(note)
	local noteTill = 0
	local function say(words: string, colour: Color3, seconds: number)
		note.Text = words
		note.TextColor3 = colour
		noteTill = os.clock() + seconds
	end

	local lastUse, heardAt = 0, -10
	local function swing()
		if
			not dark()
			or S.role ~= "Murderer"
			or stunned()
			or os.clock() - lastUse < Config.StabCooldown
		then
			return
		end
		lastUse = os.clock()
		Fight.sound(WHOOSH, 0.7)
		local target = Hands.nearest(Config.KillRange)
		-- THE KILL HEARD AT ONCE (the user, 2026-12-21: "I'm killing people and it's not immediately
		-- registering"): on someone in reach the stab plays now, not a round trip later
		if target then
			heardAt = os.clock()
			Fight.sound(STAB, 0.9)
		end
		Net.fire("NightStab", target)
	end
	local lastThrow = 0
	local function hurl()
		if
			not dark()
			or S.role ~= "Murderer"
			or stunned()
			or os.clock() - lastThrow < Config.Throw.cooldown
			or os.clock() - lastUse < Config.StabCooldown
		then
			return
		end
		local root = myRoot()
		if root == nil then
			return
		end
		lastThrow, lastUse = os.clock(), os.clock()
		local at = Fight.lead(Fight.aim(Hands.others(), Config.MurdererSight))
		Net.fire("NightThrow", at, workspace:GetServerTimeNow())
		local from = root.Position + Vector3.new(0, 1, 0)
		local dir = (at - from).Unit
		rays.FilterDescendantsInstances = { player.Character :: Instance }
		local hit = workspace:Raycast(from, dir * Config.Throw.range, rays)
		mineFlying =
			Fight.fly(from, dir, if hit then hit.Distance else Config.Throw.range, weapon("Knife"))
	end
	local lastShot = 0
	local firedAt = 0 -- the bullets there were at a shot the server hasn't counted yet
	local function fire()
		if not dark() or S.role ~= "Innocent" or player:GetAttribute("InSafe") ~= nil then
			return
		end
		if os.clock() - lastShot < Config.Guns.cooldown then
			return
		end
		lastShot = os.clock()
		local had = tonumber(Own.get(player, "Bullets")) or 0
		if had <= 0 then
			Fight.sound(EMPTY, 1, nil, 1.6)
			say("OUT OF BULLETS!", Paper.WHITE, 1.2)
			return
		end
		firedAt = had
		local eyes = Eyes.seen()
		local at = Fight.aim(if eyes then { eyes } else {}, Config.Eyes.range)
		Net.fire("NightShoot", at, workspace:GetServerTimeNow())
		Fight.shoot(at)
	end
	stab.button.Activated:Connect(swing)
	throw.button.Activated:Connect(hurl)
	shoot.button.Activated:Connect(fire)
	Input.onPressed("Throw", hurl)
	UserInputService.InputBegan:Connect(function(io: InputObject, processed: boolean)
		if processed or not dark() then
			return
		end
		if
			io.UserInputType == Enum.UserInputType.MouseButton1
			or io.KeyCode == Enum.KeyCode.ButtonR2
		then
			if S.role == "Murderer" then
				swing()
			else
				fire()
			end
		end
	end)
	S.changed:Connect(function(what: string, kind: any, data: any)
		if what == "layout" then
			for _, b in { stab, throw, shoot } do
				b.place()
			end
			return
		elseif what ~= "event" then
			return
		end
		if kind == "stabHit" then
			-- (the knife stops in them; not heard twice: `swing` played it as you struck)
			if mineFlying then
				mineFlying()
				mineFlying = nil
			end
			if os.clock() - heardAt > 1 then
				Fight.sound(STAB, 0.9)
			end
		elseif kind == "shotHit" then
			if type(data) == "table" and data.fresh then
				say("HIT! THEY'RE STUNNED!", Color3.fromHex("#FFD23F"), 1.8)
			else
				say("HIT, BUT STILL UP! RUN!", Paper.WHITE, 1.8)
			end
		elseif kind == "stunned" then
			say("YOU'RE SHOT! STUNNED!", Color3.fromHex("#FFD23F"), Config.Guns.stun)
		elseif type(data) == "table" and data.by ~= player.UserId then
			if
				kind == "darkShot"
				and typeof(data.from) == "Vector3"
				and typeof(data.to) == "Vector3"
			then
				Blackout.shot(data.from, data.to)
			elseif
				kind == "knife"
				and typeof(data.from) == "Vector3"
				and typeof(data.dir) == "Vector3"
			then
				Fight.fly(data.from, data.dir, tonumber(data.long) or 60)
			end
		end
	end)
	RunService.RenderStepped:Connect(function()
		local on = dark()
		local killer = on and S.role == "Murderer"
		local safe = player:GetAttribute("InSafe") ~= nil
		local guest = on and S.role == "Innocent" and not safe
		if stab.button.Visible ~= killer then
			stab.button.Visible = killer
			throw.button.Visible = killer
		end
		if shoot.button.Visible ~= guest then
			shoot.button.Visible = guest
		end
		if killer then
			local ready = os.clock() - lastThrow >= Config.Throw.cooldown
			throw.button.BackgroundColor3 = if ready then Paper.BLOOD else Color3.fromHex("#4A2A2C")
			if os.clock() >= reachAt then
				reachAt = os.clock() + 0.08
				reached = if stunned() then nil else Hands.nearest(Config.KillRange)
			end
		elseif guest then
			local n = tonumber(Own.get(player, "Bullets")) or 0
			-- (gone as you fire, not when the server's count comes back)
			if n < firedAt or os.clock() - lastShot > 1.5 then
				firedAt = 0
			end
			if firedAt > 0 then
				n = math.max(firedAt - 1, 0)
			end
			left.set(n)
			shoot.button.BackgroundColor3 = if n > 0 then Paper.BLOOD else Color3.fromHex("#3A322C")
		end
		reach(if killer then reached else nil)
		AimCam.want("round", killer or guest)
		sight(killer or guest, function()
			if killer then
				return Hands.others()
			end
			local eyes = Eyes.seen()
			return if eyes then { eyes } else {}
		end, if killer then Config.MurdererSight else Config.Eyes.range)
		note.Visible = os.clock() < noteTill and on
		if not Blackout.practising() then
			Fight.showGun(
				guest
					and player.Character ~= nil
					and player.Character:GetAttribute("Holding") == "Revolver"
			)
		end
	end)
end

return Fight
