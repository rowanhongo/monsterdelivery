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
local DarkView = require(script.Parent.darkview)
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

export type Pad = { button: TextButton, words: any, place: () -> (), key: TextLabel }
-- one of the dark's buttons: round, over the jump button, on a phone (`slot` 1; 2 is beside it); a bar
-- with its key at the foot of the screen otherwise, `slot` of `of` across
function Fight.button(
	gui: ScreenGui,
	name: string,
	words: string,
	key: string,
	pad: Enum.KeyCode,
	slot: number,
	of: number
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
	local label = Paper.words(b, {
		Name = "Words",
		FontFace = Paper.LABEL,
		TextColor3 = Paper.WHITE,
		Text = words,
	})
	local cap = make("TextLabel", {
		Name = "Key",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -9, 0.5, 0),
		Size = UDim2.fromOffset(if #key > 1 then 62 else 32, 32),
		BackgroundColor3 = Paper.PAPER,
		BorderSizePixel = 0,
		FontFace = Paper.LABEL,
		TextSize = if #key > 1 then 17 else 21,
		TextColor3 = Paper.INK,
	}, b)
	make("UICorner", { CornerRadius = UDim.new(0, 6) }, cap)
	Keys.cap(cap, key, pad, 40)
	local size = make("UIScale", {}, b)
	local function place()
		if not Device.prefersTouch() then
			size.Scale = S.scale()
			corner.CornerRadius = UDim.new(0, 10)
			b.Size = UDim2.fromOffset(210, 50)
			b.Position = UDim2.new(0.5, (slot - (of + 1) / 2) * 224 * S.scale(), 1, -26)
			label.Position = UDim2.fromOffset(12, 0)
			label.Size = UDim2.new(1, if #key > 1 then -86 else -56, 1, 0)
			label.TextSize = 24
			return
		end
		size.Scale = 1
		corner.CornerRadius = UDim.new(0.5, 0)
		label.Position = UDim2.fromScale(0, 0)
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
	b:GetPropertyChangedSignal("Visible"):Connect(place)
	b.Destroying:Once(Device.onMode(place))
	return { button = b, words = label, place = place, key = cap }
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

-- the world point aimed at. `marks`: who the aim may be helped onto, within `reach` studs
function Fight.aim(marks: { Model }, reach: number): Vector3
	local cam = workspace.CurrentCamera
	local ray = nil
	local mouse = Device.mode() == "Keys"
		and UserInputService.MouseBehavior ~= Enum.MouseBehavior.LockCenter
	if mouse then
		local m = UserInputService:GetMouseLocation()
		ray = cam:ViewportPointToRay(m.X, m.Y)
	else
		ray = cam:ViewportPointToRay(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)
	end
	local skip: { Instance } = { player.Character :: Instance }
	for _, m in marks do
		table.insert(skip, m)
	end
	rays.FilterDescendantsInstances = skip
	local best, bestDot = nil, math.cos(math.rad(if mouse then 5 else 11))
	for _, m in marks do
		local r = m:FindFirstChild("UpperTorso") or m:FindFirstChild("HumanoidRootPart")
		if r and r:IsA("BasePart") then
			local to = r.Position - ray.Origin
			local dot = ray.Direction.Unit:Dot(to.Unit)
			if
				to.Magnitude <= reach + 14
				and dot > bestDot
				and workspace:Raycast(ray.Origin, to, rays) == nil
			then
				best, bestDot = r.Position, dot
			end
		end
	end
	if best then
		return best
	end
	local far = ray.Direction.Unit * 300
	local hit = workspace:Raycast(ray.Origin, far, rays)
	return if hit then hit.Position else ray.Origin + far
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

-- you turn to face where you fire or throw
function Fight.face(at: Vector3)
	local root = myRoot()
	if root then
		local flat = Vector3.new(at.X, root.Position.Y, at.Z)
		if (flat - root.Position).Magnitude > 1 then
			root.CFrame = CFrame.lookAt(root.Position, flat)
		end
	end
end

local function stunned(): boolean
	local till = player.Character and player.Character:GetAttribute("Stunned")
	return type(till) == "number" and till > workspace:GetServerTimeNow()
end

-- YOUR REVOLVER SEEN IN THE DARK (Night/darkview), while `on`: held up at the lower right of the
-- screen in your own hand, aimed at the sight. (Drawn where your skeleton holds it, it pointed straight
-- away from you: a grey smudge behind the sight. The user, 2026-12-26: "I don't understand what's
-- happening with the gun".) It comes up as the dark falls, sways as you turn and kicks as you fire.
local HELD = CFrame.new(0.95, -0.95, -2.3)
	* CFrame.Angles(0, math.rad(15), 0)
	* CFrame.Angles(math.rad(5), 0, 0)
	* CFrame.Angles(math.rad(90), 0, 0) -- (the muzzle is along the grip's -Y)
local seeing = false
local upAt, kickAt = 0, -10
local tip = CFrame.identity -- the muzzle, from the grip
local star: Frame? = nil -- the shot's flash, at that muzzle
local sway, lastLook = Vector2.zero, CFrame.identity

local function held(): CFrame
	local cam = workspace.CurrentCamera.CFrame
	local now = os.clock()
	local x, y = lastLook:ToObjectSpace(cam):ToOrientation()
	lastLook = cam
	local want = Vector2.new(math.clamp(y * 1.5, -0.12, 0.12), math.clamp(-x * 1.5, -0.12, 0.12))
	sway = sway:Lerp(want, 0.15)
	local root = myRoot()
	local pace = if root
		then math.min((root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude / 16, 1)
		else 0
	local low = (1 - math.clamp((now - upAt) / 0.35, 0, 1)) ^ 2
	local t = now - kickAt
	local kick = if t < 0.04 then t / 0.04 else math.exp(-(t - 0.04) * 9)
	local view = workspace.CurrentCamera
	local wide = -HELD.Z
		* math.tan(math.rad(view.FieldOfView / 2))
		* view.ViewportSize.X
		/ view.ViewportSize.Y
	local at = cam
		* CFrame.new(
			sway.X + math.sin(now * 7) * 0.025 * pace,
			sway.Y - low * 1.6 - math.abs(math.cos(now * 7)) * 0.04 * pace,
			kick * 0.3
		)
		-- (further over on a wide screen, clear of SHOOT)
		* CFrame.new(math.max(HELD.X, wide * 0.27), HELD.Y, HELD.Z)
		* CFrame.Angles(math.rad(26) * kick - math.rad(50) * low, 0, 0)
		* HELD.Rotation
	local s = star
	if s then
		s.Visible = t < 0.1
		if t < 0.1 then
			local size = workspace.CurrentCamera.ViewportSize
			local p = workspace.CurrentCamera:WorldToViewportPoint((at * tip).Position)
			s.Position = UDim2.fromScale(p.X / size.X, p.Y / size.Y)
		end
	end
	return at
end

-- the hand closed round the grip, in your own bone (the skeleton's own hand is one flat, open mesh)
local function fist(m: Model, root: BasePart, body: Model)
	local hand = body:FindFirstChild("RightHand")
	local arm = body:FindFirstChild("RightLowerArm")
	if hand == nil or arm == nil or not hand:IsA("BasePart") or not arm:IsA("BasePart") then
		return
	end
	local function lump(size: Vector3, at: CFrame)
		local p = Instance.new("Part")
		p.Name = "Bone"
		p.Color = hand.Color
		p.Material = hand.Material
		p.Size = size
		p.CFrame = root.CFrame * at
		local ball = Instance.new("SpecialMesh")
		ball.MeshType = Enum.MeshType.Sphere
		ball.Parent = p
		p.Parent = m
	end
	-- a run of bones: thin in the shaft, knobbly at the joints
	local function bones(wide: number, joints: { Vector3 })
		for i, a in joints do
			lump(Vector3.one * wide, CFrame.new(a))
			local b = joints[i + 1]
			if b then
				lump(
					Vector3.new(wide * 0.92, wide * 0.92, (b - a).Magnitude * 1.3),
					CFrame.lookAt((a + b) / 2, b)
				)
			end
		end
	end
	for k = 0, 3 do
		local y, z = k * 0.035 + 0.09, k * 0.115 - 0.02
		bones(0.105, {
			Vector3.new(0.06, 0.5, 0.06 + k * 0.03),
			Vector3.new(0.155, y - 0.16, z),
			Vector3.new(0.11, y - 0.35, z),
			Vector3.new(-0.1, y - 0.34, z + 0.01),
			Vector3.new(-0.145, y - 0.12, z + 0.02),
		})
	end
	bones(0.115, {
		Vector3.new(0.06, 0.46, 0.04),
		Vector3.new(-0.08, 0.2, -0.12),
		Vector3.new(-0.15, 0, -0.15),
		Vector3.new(-0.15, -0.16, -0.16),
	})
	local fore = arm:Clone()
	for _, d in fore:GetDescendants() do
		if not d:IsA("DataModelMesh") and not d:IsA("SurfaceAppearance") then
			d:Destroy()
		end
	end
	fore.CFrame = root.CFrame * CFrame.new(0.03, 0.45 + arm.Size.Y / 2, 0.12)
	fore.Parent = m
end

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
	local grip = gun and gun:FindFirstChild("Root") :: BasePart?
	local barrel = gun and gun:FindFirstChild("Barrel") :: BasePart?
	local body = player.Character
	if gun == nil or grip == nil or barrel == nil or body == nil then
		return
	end
	local m = gun:Clone()
	local root = m:FindFirstChild("Root") :: BasePart
	root.PivotOffset = CFrame.identity
	m.PrimaryPart = root
	fist(m, root, body)
	tip = grip.CFrame:ToObjectSpace(barrel.CFrame * CFrame.new(-barrel.Size.X / 2, 0, 0))
	seeing = true
	-- (drawn afresh: the screen may have changed size)
	if star then
		star:Destroy()
	end
	star = DarkView.flash(Paper.flash)
	upAt, lastLook, sway = os.clock(), workspace.CurrentCamera.CFrame, Vector2.zero
	DarkView.add("gun", m, held)
	m:Destroy()
end

-- you fire at `at`: the bang and the flash are at your skeleton's muzzle; the bullet leaves the gun you see
function Fight.shoot(at: Vector3)
	local root = myRoot()
	local muzzle = Blackout.muzzle(player.Character) or (root and root.Position)
	if muzzle == nil then
		return
	end
	local seen = if seeing then (held() * tip).Position else nil
	kickAt = os.clock()
	Blackout.shot(muzzle, at, seen)
end

-- THE SIGHT, wherever the aim is the middle of the screen (a free mouse has its pointer). Returns what
-- shows it or not, each frame; the tutorial has one too
function Fight.sight(gui: ScreenGui): (armed: boolean) -> ()
	local sight = make("Frame", {
		Name = "Sight",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(22, 22),
		BackgroundTransparency = 1,
		Visible = false,
	}, gui)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, sight)
	local ring = make("UIStroke", { Color = Paper.WHITE, Thickness = 2 }, sight)
	return function(armed: boolean)
		sight.Visible = armed
			and (
				Device.mode() ~= "Keys"
				or UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter
			)
		ring.Color = if armed and Eyes.seen() then Color3.fromHex("#FF4A4A") else Paper.WHITE
	end
end

function Fight.start()
	local gui = make("ScreenGui", {
		Name = "TourFight",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 7,
	}, player:WaitForChild("PlayerGui"))
	local stab = Fight.button(gui, "Stab", "STAB", "CLICK", Enum.KeyCode.ButtonR2, 1, 2)
	local throw = Fight.button(gui, "Throw", "THROW", "Q", Enum.KeyCode.ButtonL2, 2, 2)
	local shoot = Fight.button(gui, "Shoot", "SHOOT", "CLICK", Enum.KeyCode.ButtonR2, 1, 1)
	local left = Fight.bullets(shoot.button)
	local sight = Fight.sight(gui)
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
		local at = Fight.aim(Hands.others(), Config.MurdererSight)
		Fight.face(at)
		Net.fire("NightThrow", at)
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
		Fight.face(at)
		Net.fire("NightShoot", at)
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
		sight(killer or guest)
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
