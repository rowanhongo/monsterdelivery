--!strict
-- Night/blackout  (client)  Skullduggery
--
-- THE LIGHTS on this screen (services/Night says when: workspace "Flicker", "Blackout"):
--   * they STUTTER first (the warning), then go OUT: the whole picture near black, the skeletons'
--     glowing eyes off (or they'd give everyone away). The power-down plays over the flicker's last
--     second and is cut as the lights go; the dark is silent but for the heartbeat (Night/watched).
--   * THE MURDERER SEES IN THE DARK (the user, 2026-12-06 night: "murder cant see in lights out
--     why... I should keep on seeing so I can make my kill"; in Among Us the impostor's vision is
--     unaffected when the lights go out): their screen stays lit, tinted red so they know it's
--     their night sight, and the others within Config.MurdererSight are outlined.
--   * GHOSTS ARE IN THE DARK WITH THE GUESTS (2026-12-06: "if I'm the ghost and I just spectate
--     people, I can see who the murderer is. So that's not good"): a ghost who could see in the
--     dark watched the kill, which spoils its own bet on the murderer and lets it tell a living
--     friend. (They saw in the dark from the fourth pass, as Among Us's do; that went.) They hear
--     the scream like everyone.
--   * Only the murderer sees.
--   * the SCREAM and the bones breaking where someone is killed; THE SHOT: every revolver that
--     pointed at them flashes and bangs.

local ContentProvider = game:GetService("ContentProvider")
local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.config.Night)
local Lids = require(script.Parent.lids)
local DarkView = require(script.Parent.darkview)
local S = require(script.Parent.state)

local Blackout = {}

-- THE TUTORIAL'S OWN LIGHTS (controllers/Practice), whatever the tour's doing: "flicker", or dark
-- as "Murderer" or "Learner" sees it; nil: lit
local practising: string? = nil
function Blackout.practice(what: string?)
	practising = what
end

-- what the lights are doing on this screen: "lit", "flicker" (and the seconds left of it) or "dark"
local lights, darkAt = "lit", 0
function Blackout.lights(): (string, number)
	return lights, darkAt - os.clock()
end
function Blackout.practising(): boolean
	return practising ~= nil
end

local player = Players.LocalPlayer

local SOUND = {
	off = { id = "rbxassetid://135847326073354", volume = 1.4 }, -- "electricity_power_down_01"
	scream = { id = "rbxassetid://9125652432", volume = 1.6 }, -- Pro Sound Effects: a short scream
	bones = { id = "rbxassetid://126181727887260", volume = 1.5 }, -- "skeleton_break"
	bang = { id = "rbxassetid://120771468205926", volume = 1.3 }, -- "Revolver Gunshot" (Creator Store)
}
local SCREAM_CUT = 0.5 -- seconds of the scream before it's cut dead

-- seconds before the lights go that the power-down starts (it is cut as they go)
local POWER_DOWN_LEAD = 1

-- (2026-12-06: the rooms' lights are 2.6x brighter now, so the dark is that much deeper to look
-- the same: it was 16,16,26 / 70,60,80 / 120,125,150)
local DARK = Color3.fromRGB(7, 7, 12)

-- the murderer's and the ghosts' sight in the dark: the lit room, graded (over the bright look)
local SIGHT = {
	Murderer = { tint = Color3.fromRGB(255, 196, 196), saturation = -0.45, contrast = 0.12 },
	-- (through a safe's slot: moonlight, enough to tell whose bones go by. That's the clue you get
	-- for doing the tasks; 2026-12-24, it was as black in there as out in the room)
	Safe = { tint = Color3.fromRGB(150, 166, 205), saturation = -0.15, contrast = 0.05 },
	-- (the tutorial's guest: dim, or its gold line and the safe went black with the rest and nobody
	-- could find it; the user, 2026-12-24)
	Learner = { tint = Color3.fromRGB(112, 124, 172), saturation = -0.25, contrast = 0.05 },
	Ghost = { tint = Color3.fromRGB(200, 222, 255), saturation = -0.55, contrast = 0.05 },
}

-- THE DARK LOOK (third pass, 2026-12-06): with the lights on, the rooms use the bright tour look
-- (MuseumLayout.TourLighting). The tints above were tuned (and the murderer's outlines checked)
-- under the dimmer look the rooms had before it, so while the lights are out the screen goes back
-- to that look (the rooms' lamps give no light since 2026-12-07: services/Museum). A simple darker
-- tint over the bright look blacked out the murderer's outlines too (tried in Play).
local DARK_LOOK = {
	Brightness = 0.4,
	Ambient = Color3.fromRGB(72, 76, 98),
	OutdoorAmbient = Color3.fromRGB(29, 33, 49),
	EnvironmentDiffuseScale = 0.15,
	EnvironmentSpecularScale = 0.25,
	ExposureCompensation = 0,
}
local DARK_EFFECTS = {
	Sky_ColorCorrectionEffect = {
		Saturation = -0.2,
		Contrast = 0.08,
		TintColor = Color3.fromRGB(232, 238, 255),
	},
	Sky_Atmosphere = { Density = 0.25 },
}

-- whose eyes this screen has in the dark: "Guest" (the dark: guests and ghosts), "Safe" (a
-- guest at a safe's slot) or "Murderer" (sees)
local function eyesOf(): string
	if practising then
		return if player:GetAttribute("InSafe") ~= nil then "Safe" else practising
	end
	if S.out or player:GetAttribute("Ghost") == true then
		return "Guest"
	end
	if S.role == "Murderer" then
		return "Murderer"
	end
	return if player:GetAttribute("InSafe") ~= nil then "Safe" else "Guest"
end

-- swap the dark look in (returns what to put back)
local function darkLook(): { [Instance]: { [string]: any } }
	local back: { [Instance]: { [string]: any } } = {}
	local function set(inst: Instance?, props: { [string]: any })
		if inst == nil then
			return
		end
		back[inst] = back[inst] or {}
		for k, v in props do
			back[inst][k] = (inst :: any)[k];
			(inst :: any)[k] = v
		end
	end
	set(Lighting, DARK_LOOK)
	for name, props in DARK_EFFECTS do
		set(Lighting:FindFirstChild(name), props)
	end
	return back
end
local function play(which: string, at: Vector3?): Sound
	local spec = SOUND[which]
	local s = Instance.new("Sound")
	s.SoundId = spec.id
	s.Volume = spec.volume
	if at then
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Transparency = 1
		p.Size = Vector3.one
		p.Position = at
		p.Parent = workspace
		s.RollOffMaxDistance = 220
		s.RollOffMinDistance = 20
		s.Parent = p
		Debris:AddItem(p, 6)
	else
		s.Parent = workspace.CurrentCamera
		Debris:AddItem(s, 6)
	end
	s:Play()
	return s
end

Blackout.play = play

-- every skeleton on the tour (players and the Studio bots)
local function skeletons(): { Model }
	local out = {}
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(out, p.Character)
		end
	end
	local bots = workspace:FindFirstChild("NightBots")
	for _, b in (bots and bots:GetChildren() or {}) :: { Instance } do
		if b:IsA("Model") then
			table.insert(out, b)
		end
	end
	return out
end

-- the glowing eyes off in the dark (or anyone could follow them), back on after
local function eyes(on: boolean)
	if on then
		Lids.clear()
		return
	end
	for _, m in skeletons() do
		Lids.set(m, true)
	end
end

-- A SHOT LIGHTS THE DARK (the user, 2026-12-26: "every time you shoot, it like does a spark, and then you
-- can see a bit"): when the last one near you was, and how strongly
local flashAt, flashK = -10, 0
local FLASH = Color3.fromRGB(255, 226, 178)
local FLASH_FOR = 0.55
local function flash(at: Vector3)
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.one * 0.8
	p.Material = Enum.Material.Neon
	p.Color = Color3.fromHex("#FFD36B")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Position = at
	p.Parent = workspace
	local l = Instance.new("PointLight")
	l.Color = p.Color
	l.Range = 16
	l.Brightness = 4
	l.Parent = p
	-- (in the dark it lights the room for a blink: `lit`, below)
	local far = (workspace.CurrentCamera.CFrame.Position - at).Magnitude
	if far < Config.Guns.flash then
		flashAt = os.clock()
		flashK = 1 - 0.7 * far / Config.Guns.flash
	end
	TweenService:Create(p, TweenInfo.new(0.15), { Size = Vector3.one * 0.2, Transparency = 1 })
		:Play()
	Debris:AddItem(p, 0.3)
end

-- A BULLET: a thin streak, white hot at its head and fading to orange behind, from the muzzle to `to`,
-- with sparks and a breath of dust where it lands
local BULLET_SPEED = 220 -- studs a second (slow enough to see, a pistol is far faster)
local TAIL = 16 -- studs of streak behind it
local function burst(at: Vector3, back: Vector3)
	local a = Instance.new("Attachment")
	a.CFrame = CFrame.lookAlong(at, back)
	a.Parent = workspace.Terrain
	local function emit(props: { [string]: any }, n: number)
		local e = Instance.new("ParticleEmitter")
		e.Enabled = false
		e.EmissionDirection = Enum.NormalId.Front
		for k, v in props do
			(e :: any)[k] = v
		end
		e.Parent = a
		e:Emit(n)
	end
	emit({
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(Color3.fromHex("#FFF3C4"), Color3.fromHex("#FF8A2E")),
		LightEmission = 1,
		LightInfluence = 0,
		Size = NumberSequence.new(0.35, 0),
		Lifetime = NumberRange.new(0.2, 0.45),
		Speed = NumberRange.new(9, 22),
		SpreadAngle = Vector2.new(55, 55),
		Acceleration = Vector3.new(0, -40, 0),
	}, 14)
	emit({
		Texture = "rbxasset://textures/particles/smoke_main.dds",
		Color = ColorSequence.new(Color3.fromHex("#E9DEC8")),
		LightInfluence = 0.4,
		Size = NumberSequence.new(0.4, 1.6),
		Transparency = NumberSequence.new(0.55, 1),
		Lifetime = NumberRange.new(0.35, 0.6),
		Speed = NumberRange.new(2, 4),
		SpreadAngle = Vector2.new(40, 40),
	}, 4)
	Debris:AddItem(a, 1)
end
-- the same over the dark (Night/darkview), which would grey a streak in the room to a thread: three
-- slivers, orange outside and white hot within, while nothing's in the way
local HOT = {
	{ colour = "#FF6A14", wide = 0.22, long = 1, faint = 0.5 },
	{ colour = "#FFB42E", wide = 0.15, long = 0.7, faint = 0.25 },
	{ colour = "#FFFBE6", wide = 0.1, long = 0.35, faint = 0 },
}
local clear = RaycastParams.new()
clear.FilterType = Enum.RaycastFilterType.Exclude
clear.RespectCanCollide = true
local function darkBullet(from: Vector3, to: Vector3)
	local way, length = (to - from).Unit, (to - from).Magnitude
	local m = Instance.new("Model")
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.one * 0.05
	root.Transparency = 1
	root.CFrame = CFrame.identity
	root.Parent = m
	m.PrimaryPart = root
	for i, h in HOT do
		local p = Instance.new("Part")
		p.Name = "Hot" .. i
		p.Color = Color3.fromHex(h.colour)
		p.Size = Vector3.one * h.wide
		p.Transparency = h.faint
		p.CFrame = CFrame.identity
		local ball = Instance.new("SpecialMesh")
		ball.MeshType = Enum.MeshType.Sphere
		ball.Parent = p
		p.Parent = m
	end
	local key = {}
	local t0 = os.clock()
	local landed = false
	local copy: Model? = nil
	copy = DarkView.add(key, m, function()
		local gone = (os.clock() - t0) * BULLET_SPEED
		local head, tail = math.min(gone, length), math.clamp(gone - TAIL, 0, length)
		if gone >= length and not landed then
			landed = true
			burst(to, -way)
		end
		if gone >= length + TAIL or not (copy and copy.PrimaryPart) then
			DarkView.drop(key)
			return nil
		end
		local at = CFrame.lookAlong(from + way * head, way)
		local long = math.max(head - tail, 0.2)
		for i, h in HOT do
			local p = copy:FindFirstChild("Hot" .. i)
			if p and p:IsA("BasePart") then
				p.Size = Vector3.new(h.wide, h.wide, long * h.long)
				p.CFrame = copy.PrimaryPart.CFrame * CFrame.new(0, 0, long * h.long / 2)
			end
		end
		local eye = workspace.CurrentCamera.CFrame.Position
		clear.FilterDescendantsInstances = { player.Character :: Instance }
		return if workspace:Raycast(eye, (at.Position - eye) * 0.95, clear) == nil then at else nil
	end)
	m:Destroy()
end

local function bullet(from: Vector3, to: Vector3)
	local span = to - from
	local length = span.Magnitude
	if length < 0.5 then
		return
	end
	if lights == "dark" then
		darkBullet(from, to)
		return
	end
	local tail, head = Instance.new("Attachment"), Instance.new("Attachment")
	tail.Position, head.Position = from, from
	tail.Parent, head.Parent = workspace.Terrain, workspace.Terrain
	local streak = Instance.new("Beam")
	streak.Name = "Bullet"
	streak.Attachment0, streak.Attachment1 = tail, head
	streak.FaceCamera = true
	streak.Segments = 1
	streak.Width0, streak.Width1 = 0.03, 0.2
	streak.LightEmission = 1
	streak.LightInfluence = 0
	streak.Brightness = 1.3
	streak.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHex("#FF6A1E")),
		ColorSequenceKeypoint.new(0.7, Color3.fromHex("#FFA22E")),
		ColorSequenceKeypoint.new(1, Color3.fromHex("#FFE9B0")),
	})
	streak.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.6, 0.35),
		NumberSequenceKeypoint.new(1, 0),
	})
	streak.Parent = head
	local way = span.Unit
	local t0 = os.clock()
	local landed = false
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		local gone = (os.clock() - t0) * BULLET_SPEED
		head.Position = from + way * math.min(gone, length)
		tail.Position = from + way * math.clamp(gone - TAIL, 0, length)
		if gone >= length and not landed then
			landed = true
			burst(to, -way)
		end
		if gone >= length + TAIL then
			conn:Disconnect()
			tail:Destroy()
			head:Destroy()
		end
	end)
end

-- the end of a model's revolver barrel
local function muzzle(m: Model): Vector3?
	-- (the weapons live outside the body, services/Night/hands: "Arms" points at them)
	local ref = m:FindFirstChild("Arms")
	local hands = if ref and ref:IsA("ObjectValue") then ref.Value else nil
	local gun = hands and hands:FindFirstChild("Revolver")
	local barrel = gun and gun:FindFirstChild("Barrel") :: BasePart?
	if barrel == nil then
		local head = m:FindFirstChild("Head") :: BasePart?
		return head and head.Position
	end
	return (barrel.CFrame * CFrame.new(-barrel.Size.X / 2, 0, 0)).Position
end

Blackout.muzzle = function(m: Model?): Vector3?
	return if m then muzzle(m) else nil
end
-- a shot in the dark: the bang, the flash that lights the room, the bullet (from `seen`, if it's your own:
-- the muzzle on your screen)
function Blackout.shot(from: Vector3, to: Vector3, seen: Vector3?)
	play("bang", from)
	flash(from)
	bullet(seen or from, to)
end

function Blackout.start()
	-- LOADED BEFORE THEY'RE NEEDED: a fresh Sound downloads first (the scream took 1.24 s in
	-- Studio), so the scream, cut 0.5 s after the call, was stopped before it made a sound (the
	-- user, 2026-12-16: "I'm no longer hearing the scream")
	task.spawn(function()
		local list = {}
		for _, spec in SOUND do
			local pre = Instance.new("Sound")
			pre.SoundId = spec.id
			table.insert(list, pre)
		end
		ContentProvider:PreloadAsync(list)
	end)
	local grade = Instance.new("ColorCorrectionEffect")
	grade.Name = "TourBlackout"
	grade.Enabled = false
	grade.Parent = Lighting

	local out = false
	local seeing = "" -- whose eyes the dark is drawn for (eyesOf)
	local restore: { [Instance]: { [string]: any } }? = nil
	local function lightsBack()
		if restore then
			for inst, props in restore :: { [Instance]: { [string]: any } } do
				for k, v in props do
					(inst :: any)[k] = v
				end
			end
			restore = nil
		end
	end
	-- the dark as these eyes see it (again when they change: a guest killed in the dark sees as a
	-- ghost at once)
	local function drawDark()
		seeing = eyesOf()
		local sight = SIGHT[seeing]
		if sight then
			lightsBack()
			grade.TintColor = sight.tint
			grade.Saturation = sight.saturation
			grade.Contrast = sight.contrast
			grade.Brightness = 0
		else
			if restore == nil then
				restore = darkLook()
			end
			grade.TintColor = DARK
			grade.Saturation = -0.5
			grade.Contrast = 0
			grade.Brightness = -0.05
		end
	end
	local function setOut(on: boolean)
		if on == out then
			return
		end
		out = on
		if on then
			drawDark()
		else
			lightsBack()
			grade.Brightness = 0
			grade.Saturation = 0
			grade.Contrast = 0
		end
		grade.Enabled = on
		eyes(not on)
	end

	-- THE MURDERER'S SIGHT: the others faintly outlined in the dark, near enough
	local sightFolder = Instance.new("Folder")
	sightFolder.Name = "MurdererSight"
	sightFolder.Parent = player:WaitForChild("PlayerGui")
	local outlines: { [Model]: Highlight } = {}
	local function clearSight()
		for _, h in outlines do
			h:Destroy()
		end
		table.clear(outlines)
	end

	-- THE POWER-DOWN plays over the flicker's LAST second and is cut the moment the lights go (the
	-- user, 2026-12-07: "let it play towards the end of the lights flickering... till it goes off.
	-- And then from there, don't play that sound. Just play the heartbeat"): the dark itself is
	-- silent but for the heartbeat (Night/watched)
	local flickerSince: number? = nil
	local powerDown: Sound? = nil
	RunService.RenderStepped:Connect(function()
		local inNight = workspace:GetAttribute("NightPhase") == "Night" and S.role ~= nil
		local black = inNight and workspace:GetAttribute("Blackout") == true
		local flicker = inNight and workspace:GetAttribute("Flicker") == true
		if practising then
			flicker = practising == "flicker"
			black = not flicker
		end
		if flicker and not black then
			flickerSince = flickerSince or os.clock()
			local at = Config.Stage.flicker - POWER_DOWN_LEAD
			if powerDown == nil and os.clock() - (flickerSince :: number) >= at then
				powerDown = play("off")
			end
		else
			flickerSince = nil
			if powerDown then
				local s = powerDown :: Sound
				powerDown = nil
				TweenService:Create(s, TweenInfo.new(0.12), { Volume = 0 }):Play()
				task.delay(0.15, function()
					s:Stop()
				end)
			end
		end
		if black then
			lights = "dark"
		elseif flicker then
			if lights ~= "flicker" then
				lights = "flicker"
				local ends = workspace:GetAttribute("NightStageEndsAt")
				darkAt = os.clock()
					+ (
						if practising or type(ends) ~= "number"
							then 1.3
							else ends - workspace:GetServerTimeNow()
					)
			end
		else
			lights = "lit"
		end
		if flicker and not black then
			-- the lights stutter: short random drops into the dark
			local dip = math.random() < 0.35
			grade.Enabled = dip
			grade.TintColor = DARK
			grade.Brightness = -0.05
			grade.Saturation = -0.5
			grade.Contrast = 0
			out = false
		else
			setOut(black)
			if out and eyesOf() ~= seeing then
				drawDark() -- (dying mid-blackout opens a ghost's eyes)
			end
			if out and SIGHT[seeing] == nil then
				-- (held bright a moment, then gone)
				local f = math.clamp((os.clock() - flashAt) / FLASH_FOR, 0, 1)
				local k = flashK * (1 - f * f)
				grade.TintColor = DARK:Lerp(FLASH, k)
				grade.Brightness = -0.05 * (1 - k)
				grade.Saturation = -0.5 + 0.4 * k
			end
		end
		-- the murderer's outlines
		local mine = black and S.role == "Murderer" and not S.out
		if mine then
			local me = player.Character
				and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local seen: { [Model]: boolean } = {}
			for _, m in skeletons() do
				local r = m:FindFirstChild("HumanoidRootPart") :: BasePart?
				-- (nobody may tell who is in a safe)
				if
					m ~= player.Character
					and r
					and me
					and m:GetAttribute("Ghost") ~= true
					and m:GetAttribute("InSafe") ~= true
				then
					if (r.Position - me.Position).Magnitude <= Config.MurdererSight then
						seen[m] = true
						if outlines[m] == nil then
							local h = Instance.new("Highlight")
							h.FillTransparency = 0.85
							h.FillColor = Color3.new(1, 1, 1)
							h.OutlineColor = Color3.new(1, 1, 1)
							h.OutlineTransparency = 0.2
							h.DepthMode = Enum.HighlightDepthMode.Occluded
							h.Adornee = m
							h.Parent = sightFolder
							outlines[m] = h
						end
					end
				end
			end
			for m, h in outlines do
				if not seen[m] then
					h:Destroy()
					outlines[m] = nil
				end
			end
		elseif next(outlines) then
			clearSight()
		end
	end)

	S.changed:Connect(function(what: string, kind: any, data: any)
		if what ~= "event" or type(data) ~= "table" then
			return
		end
		if kind == "scream" and typeof(data.at) == "Vector3" then
			-- the scream CUT OFF short, dead, as the bones break (the user, 2026-12-11: "it should
			-- just cut off suddenly"): it ran its whole 1.1 s
			-- (timed from when it's heard, not from the call: it may still be loading)
			local s = play("scream", data.at)
			task.spawn(function()
				while s.Parent and s.TimePosition < SCREAM_CUT do
					task.wait()
				end
				s:Stop()
			end)
			play("bones", data.at)
		elseif kind == "shot" then
			-- THE FIRING SQUAD: every revolver that pointed at them fires AT ONCE (2026-12-06: "if
			-- there are four people pointing at the same person, they should all shoot at the same
			-- time"), a bullet streak each, from its muzzle to them. A few milliseconds apart, so
			-- the bangs land as one volley rather than one doubled sound; only the first few bang
			-- (a dozen at once was just loud)
			local victim = data.who
			local chest = typeof(victim) == "Instance"
				and victim:FindFirstChild("UpperTorso") :: BasePart?
			local target = if chest then chest.Position else nil
			local fireAt = if type(data.fireAt) == "number"
				then data.fireAt
				else workspace:GetServerTimeNow()
			for k, m in data.shooters or {} do
				if typeof(m) == "Instance" and m:IsA("Model") and target then
					local wait = fireAt
						+ math.random() * Config.Squad.spread
						- workspace:GetServerTimeNow()
					task.delay(math.max(wait, 0), function()
						local from = muzzle(m)
						if from then
							flash(from)
							if k <= 4 then
								play("bang", from)
							end
							-- a little scatter: the later ones hit a cloud of flying bones
							local spread = Vector3.new(
								math.random() - 0.5,
								math.random() - 0.5,
								math.random() - 0.5
							)
							bullet(from, (target :: Vector3) + spread * (if k == 1 then 0 else 1.2))
						end
					end)
				end
			end
			if target then
				task.delay(math.max(fireAt - workspace:GetServerTimeNow(), 0) + 0.05, function()
					play("bones", target)
				end)
			end
		end
	end)
end

return Blackout
