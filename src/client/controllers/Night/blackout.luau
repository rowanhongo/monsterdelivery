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
local S = require(script.Parent.state)

local Blackout = {}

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

-- whose eyes this screen has in the dark: "Guest" (the dark: guests and ghosts) or "Murderer" (sees)
local function eyesOf(): string
	if S.out or player:GetAttribute("Ghost") == true then
		return "Guest"
	end
	return if S.role == "Murderer" then "Murderer" else "Guest"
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
	for _, m in skeletons() do
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") and d.Name == "EyeGlow" then
				d.LocalTransparencyModifier = if on then 0 else 1
			end
		end
	end
end

local function flash(at: Vector3)
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.one * 1.4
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
	TweenService:Create(p, TweenInfo.new(0.15), { Size = Vector3.one * 0.2, Transparency = 1 })
		:Play()
	Debris:AddItem(p, 0.3)
end

-- A BULLET: a bright slug flies from the muzzle to `to`, leaving a streak that fades, and a puff
-- where it lands
local BULLET_SPEED = 180 -- studs a second (slow enough to see, a pistol is far faster)
local function bullet(from: Vector3, to: Vector3)
	local span = to - from
	local length = span.Magnitude
	if length < 0.5 then
		return
	end
	local streak = Instance.new("Part")
	streak.Name = "Streak"
	streak.Anchored = true
	streak.CanCollide = false
	streak.CanQuery = false
	streak.CanTouch = false
	streak.CastShadow = false
	streak.Material = Enum.Material.Neon
	streak.Color = Color3.fromHex("#FFE3A0")
	streak.Transparency = 0.2
	streak.Size = Vector3.new(0.16, 0.16, 0.05)
	streak.Parent = workspace
	local slug = streak:Clone()
	slug.Name = "Slug"
	slug.Size = Vector3.new(0.35, 0.35, 1.8)
	slug.Color = Color3.fromHex("#FFC94A")
	slug.Transparency = 0
	slug.Parent = workspace
	local t0 = os.clock()
	local flight = length / BULLET_SPEED
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		local f = math.min((os.clock() - t0) / flight, 1)
		local head = from + span * f
		slug.CFrame = CFrame.lookAt(head, to)
		streak.Size = Vector3.new(0.16, 0.16, math.max(length * f, 0.05))
		streak.CFrame = CFrame.lookAt(from:Lerp(head, 0.5), to)
		if f >= 1 then
			conn:Disconnect()
			slug:Destroy()
			TweenService:Create(streak, TweenInfo.new(0.6), { Transparency = 1 }):Play()
			Debris:AddItem(streak, 0.65)
			-- the puff of bone dust where it lands
			local puff = Instance.new("Part")
			puff.Shape = Enum.PartType.Ball
			puff.Anchored = true
			puff.CanCollide = false
			puff.CanQuery = false
			puff.CanTouch = false
			puff.CastShadow = false
			puff.Material = Enum.Material.SmoothPlastic
			puff.Color = Color3.fromHex("#F4EBD9")
			puff.Size = Vector3.one * 0.4
			puff.Position = to
			puff.Parent = workspace
			TweenService
				:Create(puff, TweenInfo.new(0.3), { Size = Vector3.one * 2.2, Transparency = 1 })
				:Play()
			Debris:AddItem(puff, 0.35)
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
