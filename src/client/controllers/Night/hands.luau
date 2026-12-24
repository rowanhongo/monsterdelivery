--!strict
-- Night/hands  (client)  Skullduggery
--
-- YOUR KNIFE AND YOUR REVOLVER (services/Night/hands wears them on every skeleton, draws them for
-- everyone at once and poses the arm for every screen).
--   * THE KNIFE is out only in the dark: click (R2 on a pad, the STAB button on a phone) swings it at
--     whoever is in front of you. Everyone swings the same (so swinging gives nobody away); only the
--     murderer's kills (services/Night).
--   * THE VOTE (2026-12-06), in a ring (third pass: services/Night stands everyone in a ring facing
--     in, after the body shot, Night/body): the camera goes over your right shoulder with a sight
--     in the middle, looking across the ring.
--     Turn it (mouse, thumb drag, right stick) to look round the ring; ONLY A CLICK OR A TAP VOTES
--     (the user, 2026-12-21, after the playtest: votes counting for whoever the sight happened to
--     be on "isn't good"; it was "if it hovers over that person, it will lock them in", 2026-12-08).
--     A click picks whoever is under the sight (`NightAim`), with a lock's clunk, PICKED on the
--     name, and the revolver stays on them while you look about; click someone else to change.
--     SKIP VOTE (X, the button, ButtonX) votes for nobody, and so does never picking anyone (as in
--     Among Us and Werewolf: only votes cast count). You can change your mind until the last
--     3 seconds tick down on the tour bar's clock (Night/hud; no second countdown here, the user:
--     "don't show another big 3, 2, 1"); then every choice locks at once. Everyone's
--     outline shows through the exhibits in their bone colour, so nobody is out of reach in a big
--     room; the one you point at turns red.
--   * NO MOUSE POINTER while you aim on PC, and ON A PHONE YOU TAP THE PERSON (the user, 2026-12-06:
--     "I'm seeing my mouse... if I'm on mobile, I should just be able to tap the person"): a tap
--     picks whoever is nearest it on screen and the camera turns to them; dragging still turns the
--     camera and lets the sight choose again.

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")

local Aim = require(ReplicatedStorage.Shared.util.Aim)
local Config = require(ReplicatedStorage.Shared.config.Night)
local Net = require(ReplicatedStorage.Shared.net)
local UiFont = require(ReplicatedStorage.Shared.util.UiFont)
local Paper = require(script.Parent.paper)
local S = require(script.Parent.state)
local ThirdPerson = require(script.Parent.Parent.ThirdPerson)

local Hands = {}

local player = Players.LocalPlayer
local RED = Color3.fromHex("#E8394A")
local GOLD = Color3.fromHex("#FFC94A")
-- THE KNIFE'S TWO SOUNDS (the user, 2026-12-06: "a different sound for when I did not slash someone
-- on time, and then there's a sound for when I did"): every swing is a blade's swish (2026-12-07:
-- "it should be a sword swing sound, not just a whoosh": steel through air, with its ring); the
-- heavy swoosh-and-stab is only heard when the knife kills (services/Night tells the murderer:
-- "stabHit")
local WHOOSH = "rbxassetid://5789211405" -- "sword_swing_fast_whoosh_blade_ring_001", 0.3 s
local STAB = "rbxassetid://102755180901852" -- the old swing sound, now the kill's
-- THE LAST SECONDS TICK (the user, 2026-12-07: "the timer counter for 3, 2, 1 needs a sound"): a
-- clock's single tick ("clock tick", Creator Store, 0.18 s) on 3, 2 and 1, each a little lower
-- and louder; LOCKED is the same tick slowed right down, a heavy clunk
local TICK = "rbxassetid://134410911353980"

local function knifeSound(id: string, volume: number)
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = volume
	s.Parent = workspace.CurrentCamera
	s:Play()
	game:GetService("Debris"):AddItem(s, 3)
end

-- THE AIM CAMERA: over the right shoulder, this far (studs, from the head's height)
local SHOULDER = Vector3.new(2.4, 0.8, 8)
local HEAD_UP = 3.2
local MOUSE_TURN = 0.0045 -- radians a pixel
local TOUCH_TURN = 0.006
local STICK_TURN = 2.6 -- radians a second at full tilt
local PITCH_MIN, PITCH_MAX = math.rad(-35), math.rad(30)
local TAP_REACH = 90 -- pixels (at S.scale() 1) from a tap to a skeleton's head or chest

local function make(class: string, props: { [string]: any }, parent: Instance?): any
	local o = Instance.new(class)
	for k, v in props do
		(o :: any)[k] = v
	end
	if parent then
		o.Parent = parent
	end
	return o
end

local function colourOf(name: any): Color3
	for _, c in Config.BoneColours do
		if c.name == name then
			return Color3.fromHex(c.hex)
		end
	end
	return S.BONE
end

-- every other living skeleton on the tour (players not ghosts, and the Studio bots)
local function others(): { Model }
	local out = {}
	for _, p in Players:GetPlayers() do
		local c = p.Character
		if
			p ~= player
			and c
			and c:GetAttribute("Ghost") ~= true
			and c:GetAttribute("InSafe") ~= true
			and p:GetAttribute("InRound") == true
		then
			table.insert(out, c)
		end
	end
	local bots = workspace:FindFirstChild("NightBots")
	for _, b in (bots and bots:GetChildren() or {}) :: { Instance } do
		if b:IsA("Model") and b:GetAttribute("InSafe") ~= true then
			table.insert(out, b)
		end
	end
	return out
end

local function nameOf(m: Model): string
	local p = Players:GetPlayerFromCharacter(m)
	return if p then p.DisplayName else m.Name
end

local function inTour(): boolean
	return workspace:GetAttribute("NightPhase") == "Night" and S.role ~= nil and not S.out
end

-- the skeleton nearest the middle of the screen, within the cone and range (`sight`: not behind
-- a wall; the vote doesn't ask, everyone's outline shows through)
local function aimed(cone: number, range: number, sight: boolean): Model?
	local cam = workspace.CurrentCamera
	local from = cam.CFrame.Position
	local look = cam.CFrame.LookVector
	local best, bestDot = nil, cone
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.RespectCanCollide = true
	local ignore: { Instance } = { player.Character :: Instance }
	for _, m in others() do
		table.insert(ignore, m)
	end
	params.FilterDescendantsInstances = ignore
	for _, m in others() do
		local head = m:FindFirstChild("Head") :: BasePart?
		local torso = m:FindFirstChild("UpperTorso") :: BasePart?
		for _, part in { head, torso } do
			if part then
				local to = part.Position - from
				local d = to.Magnitude
				local dot = if d > 0 then look:Dot(to / d) else 0
				if
					d <= range
					and dot > bestDot
					and (not sight or workspace:Raycast(from, to, params) == nil)
				then
					best, bestDot = m, dot
				end
			end
		end
	end
	return best
end

-- WHO THE SIGHT IS ON: the skeleton right under the crosshair if any (a ray against the guests
-- only), else the nearest to it within the cone. The cone alone could name one standing behind
-- the one under the crosshair when two overlapped (seen in the playtest, 2026-12-20)
local function under(): Model?
	local cam = workspace.CurrentCamera
	local list = others()
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = list
	local hit =
		workspace:Raycast(cam.CFrame.Position, cam.CFrame.LookVector * Config.AimRange, params)
	if hit then
		for _, m in list do
			if hit.Instance:IsDescendantOf(m) then
				return m
			end
		end
	end
	return aimed(Config.AimCone, Config.AimRange, false)
end

local lastSwing = 0
local heardKill = false -- (this dark's kill already heard on this screen)
local function swing()
	if not inTour() or workspace:GetAttribute("NightStage") ~= "blackout" then
		return
	end
	local now = os.clock()
	if now - lastSwing < Config.StabCooldown then
		return
	end
	lastSwing = now
	knifeSound(WHOOSH, 0.7)
	local target = aimed(math.cos(math.rad(40)), Config.KillRange + 3, true)
	-- THE KILL HEARD AT ONCE (the user, 2026-12-21: "I'm killing people and it's not immediately
	-- registering"): the murderer's knife on someone in reach plays the stab now, not a round trip
	-- later. The server still decides who dies; its "stabHit" then isn't played twice
	local me = player.Character
	if S.role == "Murderer" and target and me and not heardKill then
		if (target:GetPivot().Position - me:GetPivot().Position).Magnitude <= Config.KillRange then
			heardKill = true
			knifeSound(STAB, 0.9)
		end
	end
	Net.fire("NightStab", target)
end

local function myRoot(): BasePart?
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end

function Hands.start()
	local gui = make("ScreenGui", {
		Name = "TourHands",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 7,
	}, player:WaitForChild("PlayerGui"))
	-- your knife found someone
	S.changed:Connect(function(what: string, kind: any)
		if what == "event" and kind == "stabHit" then
			if not heardKill then
				knifeSound(STAB, 0.9)
			end
			heardKill = true
		end
	end)
	-- (a new dark, a new kill to hear)
	workspace:GetAttributeChangedSignal("NightStage"):Connect(function()
		if workspace:GetAttribute("NightStage") ~= "blackout" then
			heardKill = false
		end
	end)
	-- THE SIGHT in the vote, and who it's on
	local sight = make("Frame", {
		Name = "Sight",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(46, 46),
		BackgroundTransparency = 1,
		Visible = false,
	}, gui)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, sight)
	local sightStroke = make("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 3 }, sight)
	local dot = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(6, 6),
		BackgroundColor3 = RED,
	}, sight)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, dot)
	-- who you point at, on a cream tag under the sight (the case file's look, Night/paper)
	local who = Paper.sheet(gui, {
		Name = "Who",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0.5, 36),
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 32),
		Visible = false,
	}, true)
	make("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, who)
	local whoText = Paper.words(who, {
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromScale(0, 1),
		FontFace = Paper.LABEL,
		TextSize = 20,
	})
	S.fit(who)
	S.fit(sight)
	-- SKIP VOTE (the user, 2026-12-21: "Skip should be very clear"): under the sight's tag, big;
	-- X on a keyboard (the pointer is locked to the sight while you aim), ButtonX on a pad, a tap
	-- on a phone
	local skipButton = make("TextButton", {
		Name = "SkipVote",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -40),
		Size = UDim2.fromOffset(250, 62),
		BackgroundColor3 = Paper.INK,
		AutoButtonColor = false,
		FontFace = UiFont.TITLE,
		TextSize = 30,
		TextColor3 = Paper.WHITE,
		TextStrokeTransparency = 0,
		Text = "SKIP VOTE",
		Visible = false,
	}, gui)
	make("UICorner", { CornerRadius = UDim.new(0, 12) }, skipButton)
	local skipStroke = make(
		"UIStroke",
		{ Color = Paper.WHITE, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border },
		skipButton
	)
	S.fit(skipButton)
	local skipped = false
	local lastTick = -1
	-- everyone's outline in the vote (their bone colour; red on the one you point at)
	local outlineFolder = make("Folder", { Name = "VoteOutlines" }, gui)
	local outlines: { [Model]: Highlight } = {}
	local function clearOutlines()
		for _, h in outlines do
			h:Destroy()
		end
		table.clear(outlines)
	end
	-- STAB on a phone
	local stabButton = make("TextButton", {
		Name = "Stab",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -30, 1, -150),
		Size = UDim2.fromOffset(86, 86),
		BackgroundColor3 = S.INK,
		BackgroundTransparency = 0.15,
		FontFace = UiFont.TITLE,
		TextSize = 22,
		TextColor3 = S.BONE,
		Text = "STAB",
		Visible = false,
	}, gui)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, stabButton)
	make(
		"UIStroke",
		{ Color = RED, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border },
		stabButton
	)
	stabButton.Activated:Connect(swing)

	-- the aim camera's turn
	local aiming = false
	-- THE VIEW STAYS WHERE YOU AIMED once the vote locks (the user, 2026-12-07: "the camera switches
	-- to like a weird angle after it's locked. Just let the camera be at the angle I was when I was
	-- aiming"): Roblox's own camera, handed back, swung to an angle of its own. So the aim camera
	-- holds still, no longer turning, through the shots and the verdict, and lets go after.
	local held = false
	-- the close-ups while they play (shots: who, from, to in server seconds), and the aim view
	-- to come back to
	local closeUps: any = nil
	local aimView = CFrame.identity
	local startCloseUps: () -> ()
	local yaw, pitch = 0, 0
	local stick = Vector2.zero
	-- a phone's pick: the skeleton tapped (until the camera is dragged again)
	local tapped: Model? = nil
	local function onScreen(m: Model, at: Vector2): number
		local cam = workspace.CurrentCamera
		local best = math.huge
		for _, name in { "Head", "UpperTorso", "Torso" } do
			local part = m:FindFirstChild(name) :: BasePart?
			if part then
				local p, visible = cam:WorldToScreenPoint(part.Position)
				if visible then
					best = math.min(best, (Vector2.new(p.X, p.Y) - at).Magnitude)
				end
			end
		end
		return best
	end
	UserInputService.TouchTapInWorld:Connect(function(at: Vector2, processedByUI: boolean)
		if not aiming or processedByUI then
			return
		end
		local pick, pickD = nil, TAP_REACH * S.scale()
		for _, m in others() do
			local d = onScreen(m, at)
			if d < pickD then
				pick, pickD = m, d
			end
		end
		if pick == nil then
			return
		end
		tapped = pick
		skipped = false
		-- the camera turns to them (from the head, as the aim camera pivots)
		local root = myRoot()
		local chest = pick:FindFirstChild("UpperTorso") or pick:FindFirstChild("Head")
		if root and chest and chest:IsA("BasePart") then
			local d = chest.Position - (root.Position + Vector3.new(0, HEAD_UP, 0))
			if d.Magnitude > 0.1 then
				d = d.Unit
				yaw = math.atan2(-d.X, -d.Z)
				pitch = math.clamp(math.asin(d.Y), PITCH_MIN, PITCH_MAX)
			end
		end
	end)
	-- a click while you aim: locks in whoever is under the sight (or lets go, on nobody)
	local function lockIn()
		local ends = workspace:GetAttribute("NightStageEndsAt")
		local closing = if workspace:GetAttribute("NightStage") == "vote"
			then Config.CloseUps
			else 0
		if type(ends) == "number" and ends - workspace:GetServerTimeNow() <= closing + 0.05 then
			return -- everyone's locked already
		end
		local m = under()
		if m == nil or m == tapped then
			return
		end
		tapped = m
		skipped = false
		local clunk = Instance.new("Sound")
		clunk.SoundId = TICK
		clunk.Volume = if m then 1.3 else 0.6
		clunk.PlaybackSpeed = if m then 0.7 else 1.2
		clunk.Parent = SoundService
		clunk:Play()
		Debris:AddItem(clunk, 2)
	end
	-- SKIP VOTE: a vote for nobody
	local function skip()
		local ends = workspace:GetAttribute("NightStageEndsAt")
		if
			held
			or workspace:GetAttribute("NightStage") ~= "vote"
			or (
				type(ends) == "number"
				and ends - workspace:GetServerTimeNow() <= Config.CloseUps + 0.05
			)
		then
			return
		end
		tapped = nil
		if skipped then
			return
		end
		skipped = true
		local clunk = Instance.new("Sound")
		clunk.SoundId = TICK
		clunk.Volume = 1.1
		clunk.PlaybackSpeed = 0.9
		clunk.Parent = SoundService
		clunk:Play()
		Debris:AddItem(clunk, 2)
	end
	skipButton.Activated:Connect(skip)
	UserInputService.InputBegan:Connect(function(io: InputObject, processed: boolean)
		if processed then
			return
		end
		if (io.KeyCode == Enum.KeyCode.X or io.KeyCode == Enum.KeyCode.ButtonX) and aiming then
			skip()
			return
		end
		if
			io.UserInputType == Enum.UserInputType.MouseButton1
			or io.KeyCode == Enum.KeyCode.ButtonR2
		then
			if aiming and not held then
				lockIn()
			else
				swing()
			end
		end
	end)
	UserInputService.InputChanged:Connect(function(io: InputObject, processed: boolean)
		if not aiming or held then
			return
		end
		if io.UserInputType == Enum.UserInputType.MouseMovement then
			yaw -= io.Delta.X * MOUSE_TURN
			pitch = math.clamp(pitch - io.Delta.Y * MOUSE_TURN, PITCH_MIN, PITCH_MAX)
		elseif io.UserInputType == Enum.UserInputType.Touch and not processed then
			yaw -= io.Delta.X * TOUCH_TURN
			pitch = math.clamp(pitch - io.Delta.Y * TOUCH_TURN, PITCH_MIN, PITCH_MAX)
		elseif io.KeyCode == Enum.KeyCode.Thumbstick2 then
			stick = Vector2.new(io.Position.X, io.Position.Y)
		end
	end)

	local function startAim()
		aiming = true
		held = false
		local cam = workspace.CurrentCamera
		-- the way you face: across the ring (the server stood you facing its middle)
		local root = myRoot()
		local look = if root then root.CFrame.LookVector else cam.CFrame.LookVector
		yaw = math.atan2(-look.X, -look.Z)
		pitch = 0
		stick = Vector2.zero
		tapped = nil
		skipped = false
		lastTick = -1
		cam.CameraType = Enum.CameraType.Scriptable
		-- no pointer while aiming: the sight is the pointer
		UserInputService.MouseIconEnabled = false
		local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if h then
			h.AutoRotate = false
		end
	end
	local function stopAim()
		aiming = false
		held = false
		closeUps = nil
		local cam = workspace.CurrentCamera
		cam.CameraType = Enum.CameraType.Custom
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		UserInputService.MouseIconEnabled = true
		tapped = nil
		local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if h then
			h.AutoRotate = true
		end
	end

	-- the aim camera, each frame while aiming
	RunService:BindToRenderStep(
		"TourAim",
		Enum.RenderPriority.Camera.Value + 1,
		function(dt: number)
			if not aiming then
				return
			end
			local root = myRoot()
			if root == nil or held or closeUps ~= nil then
				return
			end
			UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
			UserInputService.MouseIconEnabled = false
			if stick.Magnitude > 0.15 then
				yaw -= stick.X * STICK_TURN * dt
				pitch = math.clamp(pitch + stick.Y * STICK_TURN * 0.6 * dt, PITCH_MIN, PITCH_MAX)
			end
			local turn = CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)
			local pivot = root.Position + Vector3.new(0, HEAD_UP, 0)
			local want = pivot + turn:VectorToWorldSpace(SHOULDER)
			-- never through a wall, seen or unseen: pulled in before it (controllers/ThirdPerson)
			local at = ThirdPerson.clear(pivot, want)
			workspace.CurrentCamera.CFrame = CFrame.new(at) * turn
			aimView = workspace.CurrentCamera.CFrame
			-- (your skeleton stands still, facing in: who you aim at stays secret till the reveal,
			-- when it turns to them; the user, 2026-12-10)
		end
	)

	-- THE CLOSE-UPS (config/Night.CloseUps): the vote's last seconds, every choice locked. The
	-- camera cuts face to face, each cut quicker than the last with a thud, and holds on the last,
	-- pushing in, before the shot. THE FACES GO BY AT RANDOM and the last is anyone (the user,
	-- 2026-12-10: "it shouldn't end on the person who selected. It should be going around random
	-- ... Don't spoil the reveal"): this screen never hears the count before the reveal, when
	-- every count comes out at once (controllers/Night/hud).
	local function thud(speed: number, volume: number)
		local s = Instance.new("Sound")
		s.SoundId = TICK
		s.PlaybackSpeed = speed
		s.Volume = volume
		s.Parent = SoundService
		s:Play()
		Debris:AddItem(s, 2)
	end
	function startCloseUps()
		-- everyone in the ring, you too, shuffled
		local faces: { Model } = others()
		local me = player.Character
		if me and me:FindFirstChild("Head") then
			table.insert(faces, me)
		end
		local rng = Random.new()
		for i = #faces, 2, -1 do
			local j = rng:NextInteger(1, i)
			faces[i], faces[j] = faces[j], faces[i]
		end
		-- the cuts: quicker and quicker, then a hold on the last
		local hold = 0.8
		local rest = Config.CloseUps - hold - 0.15
		local shots = {}
		local n = #faces
		local total = 0
		for k = 1, n - 1 do
			local w = 1.7 - 1.1 * (k - 1) / math.max(1, n - 2)
			shots[k] = w
			total += w
		end
		local t = workspace:GetServerTimeNow()
		for k = 1, n - 1 do
			local d = rest * shots[k] / math.max(total, 0.01)
			shots[k] = { model = faces[k], from = t, to = t + d, last = false }
			t += d
		end
		if n > 0 then
			shots[n] = { model = faces[n], from = t, to = t + hold + 0.15, last = true }
		end
		closeUps = { shots = shots, cut = 0 }
	end
	RunService:BindToRenderStep("TourCloseUps", Enum.RenderPriority.Camera.Value + 2, function()
		local c = closeUps
		if c == nil then
			return
		end
		local now = workspace:GetServerTimeNow()
		local k = c.cut
		while c.shots[k + 1] and now >= c.shots[k + 1].from do
			k += 1
		end
		if k ~= c.cut then
			c.cut = k
			local shot = c.shots[k]
			thud(if shot.last then 0.38 else 0.5 + k * 0.02, if shot.last then 1.6 else 0.9)
		end
		local shot = c.shots[math.max(k, 1)]
		local head = shot and shot.model:FindFirstChild("Head") :: BasePart?
		if head == nil then
			return
		end
		local p = math.clamp((now - shot.from) / math.max(shot.to - shot.from, 0.01), 0, 1)
		-- in front of the face, a little above, pushing in (the last, slowly and further)
		local far = if shot.last then 5 - 2.2 * p else 3.6 - 0.6 * p
		local look = head.CFrame.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)
		local front = if flat.Magnitude > 0.1 then flat.Unit else Vector3.zAxis
		local eye = head.Position + front * far + Vector3.new(0, 0.35, 0)
		workspace.CurrentCamera.CFrame = CFrame.lookAt(eye, head.Position + Vector3.new(0, 0.1, 0))
	end)

	-- EVERY REVOLVER ARM HELD ON ITS MARK on this screen, against this screen's own bodies (the
	-- server's pose, worked out from its copy, a beat behind, shook: shared/util/Aim). After the
	-- animations, before the frame's drawn: the arm straight, the shoulder turned onto the chest.
	-- LET GO CLEANLY: an arm this screen stops holding (untagged, its mark gone, the revolver put
	-- away) has its joints set straight again, once, so its animation takes it from rest. Left as
	-- they were, a joint the idle doesn't move kept the aim's turn into the next room (the user,
	-- 2026-12-16: "Yellow's hands twisted back, and they just never went back to normal after he
	-- shot").
	local heldArms: { [Model]: boolean } = {}
	local function letGo(m: Model)
		heldArms[m] = nil
		local shoulder, elbow, wrist = Aim.parts(m)
		for _, j in { shoulder, elbow, wrist } do
			if j then
				j.Transform = CFrame.identity
			end
		end
	end
	RunService.PreSimulation:Connect(function()
		local now: { [Model]: boolean } = {}
		for _, m in CollectionService:GetTagged("Aiming") do
			if m:IsA("Model") and m:GetAttribute("Holding") == "Revolver" then
				local shoulder, elbow, wrist = Aim.parts(m)
				local at = Aim.mark(m)
				if shoulder and elbow and wrist and at then
					local c0 = Aim.c0(m, shoulder.C0.Position, at)
					if c0 then
						elbow.Transform = CFrame.identity
						wrist.Transform = CFrame.identity
						shoulder.Transform = shoulder.C0:Inverse() * c0
						now[m] = true
					end
				end
			end
		end
		for m in heldArms do
			if not now[m] then
				letGo(m)
			end
		end
		heldArms = now
	end)

	local current: Model? = nil
	local sentAt = 0
	RunService.RenderStepped:Connect(function()
		local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
		local touchAim = UserInputService:GetLastInputType() == Enum.UserInputType.Touch
		local stage = workspace:GetAttribute("NightStage")
		-- (the murderer's only: an innocent's swing does nothing, so they get no button; the
		-- user, 2026-12-10, "they're getting this stab button when they're not the murderer")
		stabButton.Visible = touch
			and inTour()
			and stage == "blackout"
			and S.role == "Murderer"
			and not S.out
		local voting = inTour() and stage == "vote"
		-- (after the vote: still, through the shots and the verdict)
		local holding = aiming and inTour() and (stage == "shot" or stage == "verdict")
		if voting and not aiming then
			startAim()
		elseif holding and not held then
			held = true
			-- THE REVEAL: you turn to whoever you locked on (your arm comes up: services/Night)
			local root = myRoot()
			local pick = current
			local at = pick and pick:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root and at and stage == "shot" then
				root.CFrame = CFrame.lookAt(
					root.Position,
					Vector3.new(at.Position.X, root.Position.Y, at.Position.Z)
				)
			end
			-- the close-ups end: back over your shoulder for the shot
			if closeUps ~= nil then
				closeUps = nil
				workspace.CurrentCamera.CFrame = aimView
			end
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			UserInputService.MouseIconEnabled = true
		elseif aiming and not voting and not holding then
			stopAim()
		end
		sight.Visible = voting
		if not voting then
			current = nil
			who.Visible = false
			skipButton.Visible = false
			if next(outlines) then
				clearOutlines()
			end
			return
		end
		-- the clock: the last seconds count down, then it's locked
		local ends = workspace:GetAttribute("NightStageEndsAt")
		local left = if type(ends) == "number" then ends - workspace:GetServerTimeNow() else 99
		local toLock = left - Config.CloseUps
		local locked = toLock <= 0.05
		if locked and closeUps == nil then
			startCloseUps()
		end
		-- (the close-ups have the screen to themselves)
		if closeUps ~= nil then
			sight.Visible = false
			who.Visible = false
			skipButton.Visible = false
			if next(outlines) then
				clearOutlines()
			end
			return
		end
		-- the last seconds tick (the clock itself is the tour bar's, Night/hud)
		if toLock <= Config.LockCount then
			local n = math.max(math.ceil(toLock), 0)
			if n ~= lastTick and n > 0 then
				lastTick = n
				local tick = Instance.new("Sound")
				tick.SoundId = TICK
				tick.Volume = 0.8 + (Config.LockCount - n) * 0.15
				tick.PlaybackSpeed = 1 - (Config.LockCount - n) * 0.06
				tick.Parent = SoundService
				tick:Play()
				Debris:AddItem(tick, 2)
			end
		end
		local t = tapped
		if t and (t.Parent == nil or t:GetAttribute("Ghost") == true) then
			tapped, t = nil, nil
		end
		local hover = under()
		local m = if locked then current else t
		if not locked and (m ~= current or os.clock() - sentAt > 0.5) then
			current = m
			sentAt = os.clock()
			Net.fire("NightAim", m)
		end
		-- the outlines
		local seen: { [Model]: boolean } = {}
		for _, o in others() do
			seen[o] = true
			local h = outlines[o]
			if h == nil then
				h = make("Highlight", {
					Adornee = o,
					FillTransparency = 1,
					OutlineTransparency = 0.35,
					DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
				}, outlineFolder)
				outlines[o] = h :: Highlight
			end
			local hl = h :: Highlight
			if o == m then
				hl.OutlineColor = RED
				hl.FillColor = RED
				hl.FillTransparency = 0.7
				hl.OutlineTransparency = 0
			elseif o == hover and not locked then
				-- (who the sight is on, white: click to pick them)
				hl.OutlineColor = Color3.new(1, 1, 1)
				hl.FillTransparency = 1
				hl.OutlineTransparency = 0
			else
				hl.OutlineColor = colourOf(o:GetAttribute("BoneColour"))
				hl.FillTransparency = 1
				hl.OutlineTransparency = 0.35
			end
		end
		for o, h in outlines do
			if not seen[o] then
				h:Destroy()
				outlines[o] = nil
			end
		end
		who.Visible = true
		local function named(x: Model): string
			return string.format(
				"%s (%s)",
				string.upper(nameOf(x)),
				string.upper(tostring(x:GetAttribute("BoneColour") or ""))
			)
		end
		if m then
			whoText.Text = "PICKED: " .. named(m)
			whoText.TextColor3 = Paper.BLOOD
			sightStroke.Color = if locked then GOLD else RED
		elseif locked then
			whoText.Text = "VOTE SKIPPED"
			whoText.TextColor3 = Paper.INK
			sightStroke.Color = Color3.new(1, 1, 1)
		elseif hover and not touchAim then
			whoText.Text = named(hover) .. "  ·  CLICK TO PICK"
			whoText.TextColor3 = Paper.INK
			sightStroke.Color = Color3.new(1, 1, 1)
		else
			whoText.Text = if touchAim
				then "TAP SOMEONE TO PICK THEM"
				else "POINT AT SOMEONE TO PICK THEM"
			whoText.TextColor3 = Paper.INK
			sightStroke.Color = Color3.new(1, 1, 1)
		end
		-- SKIP VOTE: lit while it's your choice
		skipButton.Visible = not locked
		skipButton.Text = if skipped
			then "VOTE SKIPPED"
			elseif touch then "SKIP VOTE"
			else "SKIP VOTE  [X]"
		skipButton.BackgroundColor3 = if skipped then Paper.BLOOD else Paper.INK
		skipStroke.Color = if skipped then Paper.WHITE else Paper.PAPER
	end)
end

return Hands
