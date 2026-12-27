--!strict
-- Practice  (client controller)  Skullduggery
--
-- THE TUTORIAL (the user, 2026-12-24: "for very new players... there should be a pop-up like... do you
-- want to play a tutorial? Yes or no... they should play through that tutorial... very high
-- quality... but keep it simple. And if someone doesn't know, they can skip").
--   * ASKED ONCE EVER, on your first visit, before you're put in any tour (controllers/Arrival); after
--     that it's on the lobby's HOW TO PLAY board. SKIP is on screen the whole way.
--   * LEARN BY DOING (Roblox's onboarding guide: teach only what's needed, get to the fun fast, show
--     where to go, keep a hint up till it's done): about a minute and a half, one thing at a time, a
--     gold trail and an arrow to it, one short line from the Curator.
--     AS THE MURDERER: press LIGHTS OUT, ten seconds of dark, stab one guest, throw at the other.
--     AS A GUEST: mend the clock (the real game), the safe unlocks, the lights go, two eyes glow:
--     shoot them (your revolver, three bullets), run while they're stunned, get in, see
--     through its slot who's out there with a knife, find what they did, report it, accuse them.
--   * SIX NUMBERED STEPS, a dot each under the Curator's card, and STEP 1 IS JOINING: ticked as you
--     arrive, so you start with one done (the user, 2026-12-24: "1 should always be marked as
--     joining tutorial, which is always done so that they don't feel like it's going to take long").
--   * THE SAFE CAN'T BE MISSED (same day: "I don't see the safe... it doesn't even give me enough time
--     to see it... maybe it should have turned me around"): the camera turns to it as it unlocks, and
--     there's no clock on the run to it.
--   * THE REAL THINGS where there are any: the LIGHTS OUT button (Night/lights), the dark
--     (Night/blackout), the clock (Night/tasks), the safe (Night/safes), the E slips (Night/prompts).
--     The others in the room are skeletons on this screen only.
-- services/Practice has the room: a private copy of the museum's Foyer. "Practising" is the middle of
-- its floor.

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Bones = require(ReplicatedStorage.Shared.util.Bones)
local Config = require(ReplicatedStorage.Shared.config.Night)
local Cosmetics = require(ReplicatedStorage.Shared.config.Cosmetics)
local Device = require(ReplicatedStorage.Shared.util.Device)
local Lamp = require(ReplicatedStorage.Shared.util.Lamp)
local Net = require(ReplicatedStorage.Shared.net)
local UiSound = require(ReplicatedStorage.Shared.util.UiSound)
local Weapons = require(ReplicatedStorage.Shared.util.Weapons)

local Night = script.Parent.Night
local AimCam = require(Night.aimcam)
local Blackout = require(Night.blackout) :: any
local Coach = require(Night.coach)
local Eyes = require(Night.eyes)
local Fight = require(Night.fight)
local G = require(Night.gallery)
local Lids = require(Night.lids)
local Lights = require(Night.lights)
local Chunky = require(Night.chunky)
local Paper = require(Night.paper)
local S = require(Night.state)
local Safes = require(Night.safes) :: any
local Tasks = require(Night.tasks) :: any
local Controls = require(script.Parent.Controls)
local Cursor = require(script.Parent.Parent.ui.Cursor)
local Focus = require(script.Parent.Parent.ui.Focus)
local Keys = require(script.Parent.Parent.ui.Keys)
local Input = require(script.Parent.Input)
local TaskMark = require(script.Parent.Night.taskmark)
local ThirdPerson = require(script.Parent.ThirdPerson)
local Windows = require(script.Parent.Parent.ui.Windows)

local Practice = {}

local player = Players.LocalPlayer
local make = Paper.make

local GOLD = Color3.fromHex("#FFC94A")
local DARK = 10 -- seconds of dark, as in a tour (config/Night.Stage.blackout)
local ANIMS = {
	idle = "rbxassetid://507766388",
	run = "rbxassetid://913376220",
}
-- the screens that stay up in it; the lobby's own are put away
local KEEP = {
	DarkView = true, -- (your revolver in the dark)
	KillerEyes = true,
	Practice = true,
	TourTask = true,
	TourPrompts = true,
	SafeSigns = true,
	InSafe = true,
	TouchGui = true,
	DebugStats = true,
	Controls = true,
	ControlsHint = true,
}

local running: {}? = nil -- the one going on (its own token), or nil
local STOPPED = "practice stopped"

-- the steps, in order (the first is done by being here)
local STEPS = {
	{ "JOIN THE TUTORIAL", Paper.GREEN },
	{ "BE THE MURDERER", Paper.BLOOD },
	{ "DO A TASK", Paper.GREEN },
	{ "HIDE IN A SAFE", Paper.GREEN },
	{ "REPORT A MURDER", Paper.GREEN },
	{ "FIND THE MURDERER", Paper.GREEN },
}

------------------------------------------------------------------------------------- the skeletons

type Actor = {
	model: Model,
	root: BasePart,
	stand: number, -- the root's height over the floor
	tracks: { [string]: AnimationTrack },
	knife: Model?,
	low: CFrame?, -- its knife arm's own place, while it's raised
	lamp: Model?, -- put down, in the dark
	name: string,
}

local function hex(name: string): Color3
	for _, c in Config.BoneColours do
		if c.name == name then
			return Color3.fromHex(c.hex)
		end
	end
	return Paper.WHITE
end

local function put(a: Actor, at: Vector3, look: Vector3)
	local flat = Vector3.new(look.X, at.Y, look.Z)
	local p = at + Vector3.new(0, a.stand, 0)
	a.model:PivotTo(
		CFrame.lookAt(p, flat + Vector3.new(0, a.stand, 0))
			* a.root.CFrame:ToObjectSpace(a.model:GetPivot())
	)
end

local function pose(a: Actor, which: string)
	for name, t in a.tracks do
		if name == which and not t.IsPlaying then
			t:Play(0.15)
		elseif name ~= which and t.IsPlaying then
			t:Stop(0.15)
		end
	end
end

local function actor(parent: Instance, colour: string, at: Vector3, look: Vector3): Actor?
	local folder = ReplicatedStorage:FindFirstChild("Characters")
	local source = folder and folder:FindFirstChild("Skeleton")
	if source == nil then
		return nil
	end
	local m = source:Clone() :: Model
	m.Name = colour
	m:SetAttribute("Practice", true) -- (controllers/ThirdPerson leaves its bones be)
	for _, d in m:GetDescendants() do
		if d:IsA("LuaSourceContainer") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.CanCollide, d.CanQuery, d.CanTouch = false, false, false
			d.Anchored = false
		end
	end
	Bones.paint(m, hex(colour))
	local h = m:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = m:FindFirstChild("HumanoidRootPart") :: BasePart
	h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	h.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	h.EvaluateStateMachine = false
	h.BreakJointsOnDeath = false
	root.Anchored = true
	local a: Actor = {
		model = m,
		root = root,
		stand = h.HipHeight + root.Size.Y / 2,
		tracks = {},
		knife = nil,
		low = nil,
		name = colour,
	}
	put(a, at, look)
	m.Parent = parent
	local animator = h:FindFirstChildOfClass("Animator") or make("Animator", {}, h)
	for name, id in ANIMS do
		local anim = make("Animation", { AnimationId = id }, m)
		local ok, t = pcall(animator.LoadAnimation, animator, anim)
		if ok then
			t.Looped = true
			a.tracks[name] = t
		end
	end
	pose(a, "idle")
	return a
end

-- a knife in its fist (services/Night/hands' own hold)
local function arm(a: Actor)
	local hand = a.model:FindFirstChild("RightHand") :: BasePart?
	if hand == nil or a.knife then
		return
	end
	-- (the murderer's lamp is only for show: put down in the dark, as in a round)
	local held = a.model:FindFirstChild("Lamp") :: Model?
	if held then
		a.lamp = held
		held.Parent = nil
	end
	local k = hand.Size.Y / 0.877 * 1.15
	local knife = Weapons.knife(k, (Cosmetics.Knife :: any)[1].model)
	local r = knife:FindFirstChild("Root") :: BasePart
	make("Weld", { Part0 = hand, Part1 = r, C0 = CFrame.new(0, -0.18 * k, 0) }, r)
	knife.Parent = a.model
	a.knife = knife
	-- held high, so it's seen over a safe's slot
	local shoulder = a.model:FindFirstChild("RightShoulder", true)
	if shoulder and shoulder:IsA("Motor6D") then
		a.low = shoulder.C0
		shoulder.C0 = shoulder.C0 * CFrame.Angles(math.rad(145), 0, 0)
	end
end

-- the lamp in its left hand, as everyone's is (services/Night/hands; burnt by Night/lamps)
local function lamp(a: Actor)
	local hand = a.model:FindFirstChild("LeftHand") :: BasePart?
	if hand == nil then
		return
	end
	local k = hand.Size.Y / 0.877
	local made = Lamp.new(k)
	local at = CFrame.new(0, -0.2 * k, 0)
	made.root.CFrame = hand.CFrame * at
	local hold =
		make("Weld", { Name = "Hold", Part0 = hand, Part1 = made.root, C0 = at }, made.root)
	hold:SetAttribute("At", at)
	made.model.Parent = a.model
	CollectionService:AddTag(made.model, "NightLamp")
end

-- and away
local function disarm(a: Actor)
	local held = a.lamp
	if held then
		a.lamp = nil
		held.Parent = a.model
	end
	if a.knife then
		a.knife:Destroy()
		a.knife = nil
	end
	local shoulder = a.model:FindFirstChild("RightShoulder", true)
	if a.low and shoulder and shoulder:IsA("Motor6D") then
		shoulder.C0 = a.low
	end
	a.low = nil
end

-- stabbed: it falls to bones where it stood, like a body in a tour; shot (`burst`): they fly
local function shatter(a: Actor, burst: boolean?)
	for _, t in a.tracks do
		t:Stop(0)
	end
	local h = a.model:FindFirstChildOfClass("Humanoid")
	if h then
		h:Destroy()
	end
	if a.knife then
		a.knife:Destroy()
		a.knife = nil
	end
	for _, d in a.model:GetDescendants() do
		if d:IsA("Motor6D") then
			d:Destroy()
		end
	end
	for _, d in a.model:GetDescendants() do
		if d:IsA("BasePart") and d ~= a.root then
			d.Anchored = false
			if Bones.isBone(d) then
				pcall(function()
					d.CollisionGroup = "Guests"
				end)
				d.CanCollide = true
				if burst then
					d.AssemblyLinearVelocity = Vector3.new(
						math.random(-18, 18),
						if d.Name == "Head" then 55 else math.random(18, 38),
						math.random(-18, 18)
					)
					d.AssemblyAngularVelocity = Vector3.new(
						math.random(-12, 12),
						math.random(-12, 12),
						math.random(-12, 12)
					)
				end
			elseif d.Name == "EyeGlow" then
				d.Transparency = 1
			end
		end
	end
	a.root:Destroy()
end

local function eyes(a: Actor, on: boolean)
	Lids.set(a.model, not on)
end

------------------------------------------------------------------------------------- asked, once

-- THE FIRST TIME EVER: "want to play the tutorial?" Returns once it's answered (and played): true if
-- they played it to its end.
function Practice.offer(): boolean
	local from = os.clock()
	while player:GetAttribute("TaughtLoaded") ~= true and os.clock() - from < 10 do
		task.wait(0.1)
	end
	local tours = player:GetAttribute("RecTours")
	if
		player:GetAttribute("TaughtLoaded") ~= true
		or player:GetAttribute("Taught_tutorial") == true
		or (type(tours) == "number" and tours > 0)
	then
		return false
	end
	Net.fire("Practice", "asked")
	local answer: boolean? = nil
	local W, H = 520, 316
	local gui = make("ScreenGui", {
		Name = "PracticeOffer",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ScreenInsets = Enum.ScreenInsets.None,
		DisplayOrder = 46,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, player:WaitForChild("PlayerGui"))
	make("TextButton", {
		Name = "Dim",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.5,
		AutoButtonColor = false,
		Text = "",
	}, gui)
	local holder, panel = Paper.window(gui, {
		Name = "Window",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 1.4),
		Size = UDim2.fromOffset(W, H),
		ZIndex = 2,
	}, W)
	G.fit(holder, W + 60, H + 110)
	-- THE QUESTION, on a gold banner, the Curator leaning in over its end
	local banner = make("Frame", {
		Name = "Banner",
		Position = UDim2.fromOffset(20, 44),
		Size = UDim2.new(1, -40, 0, 116),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ZIndex = 2,
	}, panel)
	make("UICorner", { CornerRadius = UDim.new(0, 14) }, banner)
	make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(Color3.fromHex("#FFC94A"), Color3.fromHex("#F08A24")),
	}, banner)
	make("UIStroke", { Color = Paper.INK, Thickness = 4 }, banner)
	local ask = make("TextLabel", {
		Position = UDim2.fromOffset(136, 8),
		Size = UDim2.new(1, -150, 1, -16),
		BackgroundTransparency = 1,
		FontFace = Chunky.FONT,
		TextSize = 40,
		TextWrapped = true,
		TextColor3 = Color3.new(1, 1, 1),
		Text = "PLAY THE TUTORIAL?",
		ZIndex = 3,
	}, banner)
	make("UIStroke", { Color = Paper.INK, Thickness = 3.5 }, ask)
	local head = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 64, 0.5, 0),
		Size = UDim2.fromOffset(132, 132),
		BackgroundTransparency = 1,
		ZIndex = 4,
	}, banner)
	task.spawn(function()
		ReplicatedStorage:WaitForChild("StorkAssets", 5)
		if head.Parent then
			Paper.storkHead(head)
		end
	end)
	local row = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 2),
		Size = UDim2.new(1, -40, 0, 56),
		BackgroundTransparency = 1,
		ZIndex = 6,
	}, panel)
	Paper.ransom(row, 52, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
	}).set("NEW HERE?", "bright")
	local yes = Chunky.new(panel, "Yes", "YES", "green", 46).button
	yes.Position = UDim2.new(0.5, -118, 1, -76)
	yes.Size = UDim2.fromOffset(212, 92)
	local no = Chunky.new(panel, "No", "NO", "red", 46).button
	no.Position = UDim2.new(0.5, 118, 1, -76)
	no.Size = UDim2.fromOffset(212, 92)
	yes.Activated:Connect(function()
		UiSound.play(UiSound.CLICK, 1)
		answer = true
	end)
	no.Activated:Connect(function()
		UiSound.play(UiSound.CLICK, 1)
		answer = false
	end)
	local played = false
	Focus.add({ panel }, { first = yes })
	Cursor.need("PracticeOffer", true)
	TweenService:Create(
		holder,
		TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Position = UDim2.fromScale(0.5, 0.5) }
	):Play()
	while answer == nil and player:GetAttribute("InRound") ~= true do
		task.wait(0.1)
	end
	Cursor.need("PracticeOffer", false)
	if answer then
		played = Practice.run(function()
			gui:Destroy()
		end)
	else
		Net.fire("Practice", "skip")
	end
	gui:Destroy()
	return played
end

------------------------------------------------------------------------------------------ playing it

-- Plays it (returns once you're back in the lobby: true if it was played to its end). `covered`: the
-- screen has gone black.
function Practice.run(covered: (() -> ())?): boolean
	if running or player:GetAttribute("InRound") == true then
		return false
	end
	local me = {}
	running = me
	Windows.shutAll()
	local playerGui = player:WaitForChild("PlayerGui")
	local ended = false -- (nothing more after it's stopped)
	local cleanup: { () -> () } = {}
	local actors = make("Folder", { Name = "PracticeActors" }, workspace)

	local function live(): boolean
		return running == me and not ended
	end
	-- (every wait goes through these: stopped, they end the whole thing)
	local function check()
		if not live() then
			error(STOPPED, 0)
		end
	end
	local function pause(seconds: number)
		local t = os.clock()
		while os.clock() - t < seconds do
			check()
			task.wait()
		end
		check()
	end
	-- till `done` (true), or `most` seconds are up (false)
	local function untilTrue(done: () -> boolean, most: number?): boolean
		local t = os.clock()
		while not done() do
			check()
			if most and os.clock() - t > most then
				return false
			end
			task.wait()
		end
		check()
		return true
	end

	---------------------------------------------------------------------------------------- the screen
	local gui = make("ScreenGui", {
		Name = "Practice",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ClipToDeviceSafeArea = false, -- (the black and the title's band reach a phone's edges)
		DisplayOrder = 45,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, playerGui)
	local black = make("Frame", {
		Name = "Black",
		Size = UDim2.new(1, 400, 1, 200),
		Position = UDim2.fromOffset(-200, -100),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1,
		ZIndex = 20,
	}, gui)
	local function fade(to: number, seconds: number)
		TweenService:Create(black, TweenInfo.new(seconds), { BackgroundTransparency = to }):Play()
	end

	-- the Curator's line: his face, which part this is, one sentence
	local card = Paper.sheet(gui, {
		Name = "Card",
		AnchorPoint = Vector2.new(0.5, 0),
		Size = UDim2.fromOffset(560, 98),
		Visible = false,
		ZIndex = 5,
	}, true)
	local cardScale = S.fit(card)
	local face = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 2, 0.5, 0),
		Size = UDim2.fromOffset(86, 86),
		BackgroundTransparency = 1,
		ZIndex = 7,
	}, card)
	task.spawn(function()
		ReplicatedStorage:WaitForChild("StorkAssets", 5)
		if face.Parent then
			Paper.storkHead(face)
		end
	end)
	local part, partWords = Paper.tab(card, "")
	part.Size = UDim2.fromOffset(0, 26)
	partWords.TextSize = 17
	local line = Paper.words(card, {
		Position = UDim2.fromOffset(58, 12),
		Size = UDim2.new(1, -72, 0, 70),
		FontFace = Paper.LABEL,
		TextSize = 29,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	-- how far along: a dot each on the card's bottom edge, green and ticked, gold, or dark
	local dots = make("Frame", {
		Name = "Steps",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.fromOffset(#STEPS * 38 + 10, 38),
		BackgroundColor3 = Paper.INK,
		BorderSizePixel = 0,
		ZIndex = 6,
	}, card)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, dots)
	local dot: { { face: Frame, words: TextLabel, scale: UIScale } } = {}
	for k in STEPS do
		local d = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0, 24 + (k - 1) * 38, 0.5, 0),
			Size = UDim2.fromOffset(30, 30),
			BorderSizePixel = 0,
			ZIndex = 7,
		}, dots)
		make("UICorner", { CornerRadius = UDim.new(1, 0) }, d)
		dot[k] = {
			face = d,
			words = Paper.words(d, {
				Size = UDim2.fromScale(1, 1),
				FontFace = Paper.LABEL,
				TextSize = 20,
				ZIndex = 8,
			}),
			scale = make("UIScale", {}, d),
		}
	end
	-- on to step `n`: all before it are done (one past the last: every one is)
	local function stepTo(n: number)
		for k, d in dot do
			local done, now = k < n, k == n
			d.face.BackgroundColor3 = if done
				then Paper.GREEN
				elseif now then GOLD
				else Color3.fromHex("#4A4F5C")
			d.words.Text = if done then "✓" else tostring(k)
			d.words.TextColor3 = if now then Paper.INK else Paper.WHITE
		end
		local s = STEPS[n]
		if s then
			partWords.Text = string.format("STEP %d OF %d  ·  %s", n, #STEPS, s[1] :: string)
			part.BackgroundColor3 = s[2] :: Color3
		end
		local just = dot[n - 1]
		if just then
			just.scale.Scale = 1.7
			TweenService
				:Create(just.scale, TweenInfo.new(0.45, Enum.EasingStyle.Back), { Scale = 1 })
				:Play()
			UiSound.play(UiSound.CLICK, 1.5)
		end
	end
	local pop = make("UIScale", {}, line)
	local showing = false
	local function say(text: string)
		line.Text = text
		showing = true
		pop.Scale = 0.94
		TweenService:Create(pop, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		UiSound.play(UiSound.CLICK, 1.15)
	end

	-- the dark's seconds, big under it
	local clock = make("TextLabel", {
		Name = "Clock",
		AnchorPoint = Vector2.new(0.5, 0),
		Size = UDim2.fromOffset(160, 70),
		BackgroundTransparency = 1,
		FontFace = Paper.LABEL,
		TextSize = 64,
		TextColor3 = Paper.RED_HI,
		Text = "",
		Visible = false,
		ZIndex = 5,
	}, gui)
	make("UIStroke", { Color = Paper.INK, Thickness = 4 }, clock)
	S.fit(clock)

	-- SKIP, always there
	local skipHold = make("Frame", {
		Name = "SkipHold",
		AnchorPoint = Vector2.new(1, 0),
		Size = UDim2.fromOffset(120, 54),
		BackgroundTransparency = 1,
		ZIndex = 21,
	}, gui)
	S.fit(skipHold)
	local skipper = Chunky.new(skipHold, "Skip", "SKIP", "red", 26)
	local skip = skipper.button
	skip.Position = UDim2.fromScale(0.5, 0.5)
	skip.Size = UDim2.fromScale(1, 1)
	local function skipIt()
		UiSound.play(UiSound.CLICK, 1)
		ended = true
	end
	skip.Activated:Connect(skipIt)
	table.insert(cleanup, Input.onPressed("Menu", skipIt))
	-- (while you aim the mouse has no pointer to press it with: X)
	local byKey = UserInputService.InputBegan:Connect(function(io, taken)
		if not taken and io.KeyCode == Enum.KeyCode.X and AimCam.on() then
			skipIt()
		end
	end)
	table.insert(cleanup, function()
		byKey:Disconnect()
	end)
	Keys.glyph(skip, Enum.KeyCode.DPadLeft, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 4, 1, -6),
		Size = UDim2.fromOffset(38, 38),
		ZIndex = 23,
	})

	-- the thing to press, ringed in gold
	local ring = make("Frame", {
		Name = "Ring",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 6,
	}, gui)
	local ringCorner = make("UICorner", {}, ring)
	make("UIStroke", { Color = GOLD, Thickness = 4 }, ring)
	local ringed: GuiObject? = nil

	-- THE MURDERER'S BUTTONS
	local switch = Lights.button(gui)
	switch.button.Visible = false
	local stab = Fight.button(gui, "Stab", "STAB", "CLICK", Enum.KeyCode.ButtonR2, 1)
	local throw = Fight.button(gui, "Throw", "THROW", "Q", Enum.KeyCode.ButtonL2, 1)
	-- and a guest's
	local shoot = Fight.button(gui, "Shoot", "SHOOT", "CLICK", Enum.KeyCode.ButtonR2, 1)
	local bullets = Fight.bullets(shoot.button)
	local sight = Fight.sight(gui)
	local reach = Coach.reach(gui)
	local aimAt: { Model } = {} -- who there is to hit
	local sighting = RunService.RenderStepped:Connect(function()
		sight(shoot.button.Visible or throw.button.Visible or stab.button.Visible, function()
			return aimAt
		end, 80)
	end)
	table.insert(cleanup, function()
		sighting:Disconnect()
	end)

	-- WHERE TO GO: an arrow over it, and a gold trail along the floor from your feet
	local goal: Vector3? = nil
	local pin = make("Part", {
		Name = "Pin",
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Transparency = 1,
		Size = Vector3.one * 0.2,
	}, actors)
	local arrow = make("BillboardGui", {
		Name = "Arrow",
		Adornee = pin,
		AlwaysOnTop = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling, -- (the badge's "!" over its disc)
		LightInfluence = 0,
		Size = UDim2.fromOffset(60, 60),
		Enabled = false,
	}, pin)
	local tip = make("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		FontFace = Paper.LABEL,
		TextSize = 50,
		TextColor3 = GOLD,
		Text = "▼",
	}, arrow)
	make("UIStroke", { Color = Paper.INK, Thickness = 4 }, tip)
	-- (a task's own mark and glow, the round's: Night/taskmark)
	local badge = TaskMark.badge(arrow)
	badge.AnchorPoint = Vector2.new(0.5, 0.5)
	badge.Position = UDim2.fromScale(0.5, 0.5)
	local taskGlow = TaskMark.glow(pin)
	local from = make("Attachment", {}, pin)
	local to = make("Attachment", {}, pin)
	local trail = make("Beam", {
		Attachment0 = from,
		Attachment1 = to,
		Color = ColorSequence.new(GOLD),
		LightEmission = 0.6,
		LightInfluence = 0,
		Width0 = 1.1,
		Width1 = 1.1,
		FaceCamera = false,
		Segments = 1,
		Transparency = NumberSequence.new(0.35),
		Enabled = false,
	}, pin)
	local mid = Vector3.zero

	local function rootOf(): BasePart?
		local c = player.Character
		return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
	end

	local function place()
		-- (level with Roblox's own buttons, which keep to the left)
		local top = 20 * S.scale()
		card.Position = UDim2.new(0.5, 0, 0, top)
		clock.Position = UDim2.new(0.5, 0, 0, top + 122 * S.scale())
		skipHold.Position = UDim2.new(1, -14, 0, 10)
		-- (a narrow screen: the card keeps clear of SKIP)
		local wide = gui.AbsoluteSize.X
		local most = wide - 2 * math.max(120 * S.scale() + 34, GuiService.TopbarInset.Min.X + 8)
		cardScale.Scale = math.min(S.scale(), math.max(0.5, most / 640))
		switch.place()
		stab.place()
		throw.place()
		shoot.place()
	end
	place()
	local resized = S.changed:Connect(function(what: string)
		if what == "layout" then
			place()
		end
	end)
	table.insert(cleanup, function()
		resized:Disconnect()
	end)

	-- the lobby's screens away, however often their own code brings them back
	local hidden: { [ScreenGui]: boolean } = {}
	local beat = RunService.RenderStepped:Connect(function()
		for _, g in playerGui:GetChildren() do
			if
				g:IsA("ScreenGui")
				and not KEEP[g.Name]
				and g.Name ~= "PracticeOffer"
				and g.Enabled
			then
				hidden[g] = true
				g.Enabled = false
			end
		end
		-- (a task has the screen: its own card says what to do)
		card.Visible = showing and not S.busy
		local r = ringed
		ring.Visible = r ~= nil and r.Visible
		if r then
			local at, size = r.AbsolutePosition - gui.AbsolutePosition, r.AbsoluteSize
			local more = 14 + 6 * math.sin(os.clock() * 6)
			ring.Position = UDim2.fromOffset(at.X + size.X / 2, at.Y + size.Y / 2)
			ring.Size = UDim2.fromOffset(size.X + more, size.Y + more)
			ringCorner.CornerRadius = if math.abs(size.X - size.Y) < 8
				then UDim.new(1, 0)
				else UDim.new(0, 14)
		end
		if switch.button.Visible then
			switch.draw(0)
		end
		local g, root = goal, rootOf()
		local on = g ~= nil and root ~= nil and not S.busy
		arrow.Enabled = on
		badge.Visible = taskGlow.Adornee ~= nil
		tip.Visible = not badge.Visible
		taskGlow.Enabled = on and badge.Visible
		if on and g and root then
			local here = Vector3.new(root.Position.X, mid.Y + 0.15, root.Position.Z)
			local there = Vector3.new(g.X, mid.Y + 0.15, g.Z)
			local far = (there - here).Magnitude
			pin.Position = g + Vector3.new(0, 1.2 + 0.5 * math.sin(os.clock() * 5), 0)
			trail.Enabled = far > 7
			if far > 7 then
				local way = (there - here).Unit
				-- (X along the trail, its flat turned to the floor)
				local lie = CFrame.fromMatrix(Vector3.zero, way, Vector3.yAxis)
					* CFrame.Angles(math.rad(90), 0, 0)
				from.WorldCFrame = lie + here + way * 2.5
				to.WorldCFrame = lie + there
			end
		else
			trail.Enabled = false
		end
	end)
	table.insert(cleanup, function()
		beat:Disconnect()
		for g in hidden do
			if g.Parent then
				g.Enabled = true
			end
		end
	end)

	-- WHO YOU ARE, in ransom letters, then away
	local function title(kicker: string, name: string, tone: any)
		local band = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(1, 400, 0, 210 * S.scale()),
			BackgroundColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = 0.35,
			ZIndex = 15,
		}, gui)
		local hold = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(700, 160),
			BackgroundTransparency = 1,
			ZIndex = 16,
		}, band)
		S.fit(hold)
		Paper.words(hold, {
			Size = UDim2.new(1, 0, 0, 44),
			FontFace = Paper.LABEL,
			TextSize = 32,
			TextColor3 = Paper.WHITE,
			Text = kicker,
			ZIndex = 16,
		})
		local inner = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 1),
			Size = UDim2.new(1, 0, 0, 100),
			BackgroundTransparency = 1,
			ZIndex = 16,
		}, hold)
		Paper.ransom(inner, 90, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			ZIndex = 16,
		}).set(name, tone)
		Paper.slam(inner, 1)
		pause(2.2)
		band:Destroy()
	end

	local function P(x: number, z: number, y: number?): Vector3
		return mid + Vector3.new(x, y or 0, z)
	end
	-- you, stood somewhere (your own body is this screen's to move: services/AntiCheat allows a
	-- step or two, so it's only ever close by)
	local function stand(at: CFrame)
		local c, root = player.Character, rootOf()
		local h = c and c:FindFirstChildOfClass("Humanoid")
		if c and root and h then
			root.AssemblyLinearVelocity = Vector3.zero
			c:PivotTo(
				(at + Vector3.new(0, h.HipHeight + root.Size.Y / 2, 0))
					* root.CFrame:ToObjectSpace(c:GetPivot())
			)
		end
	end
	-- the camera's to look from `at` toward `to`, then yours again
	local function view(at: Vector3, toward: Vector3)
		local cam = workspace.CurrentCamera
		cam.CameraType = Enum.CameraType.Scriptable
		cam.CFrame = CFrame.lookAt(at, toward)
		pause(0.1)
		cam.CFrame = CFrame.lookAt(at, toward)
		cam.CameraType = Enum.CameraType.Custom
	end
	-- you and the camera turned round to face `target`, where you stand
	local function turnTo(target: Vector3, seconds: number)
		local root = rootOf()
		if root == nil then
			return
		end
		local flat = (target - root.Position) * Vector3.new(1, 0, 1)
		if flat.Magnitude < 1 then
			return
		end
		local way = flat.Unit
		local cam = workspace.CurrentCamera
		local was = cam.CFrame
		local pivot = root.Position + Vector3.new(0, 2, 0)
		local at = ThirdPerson.clear(pivot, pivot - way * 10.5 + Vector3.new(0, 3, 0))
		local want = CFrame.lookAt(at, pivot + way * 8)
		root.CFrame = CFrame.lookAt(root.Position, root.Position + way)
		cam.CameraType = Enum.CameraType.Scriptable
		local t0 = os.clock()
		while true do
			local f = math.min((os.clock() - t0) / seconds, 1)
			local e = f * f * (3 - 2 * f)
			-- (round you, not through you)
			local turn = was.Rotation:Lerp(want.Rotation, e)
			local back = (was.Position - pivot).Magnitude * (1 - e)
				+ (want.Position - pivot).Magnitude * e
			local spot = pivot - turn.LookVector * back
			if f >= 1 then
				cam.CFrame = want
				break
			end
			cam.CFrame = turn + ThirdPerson.clear(pivot, spot)
			check()
			task.wait()
		end
		cam.CameraType = Enum.CameraType.Custom
	end
	-- an E slip (drawn by Night/prompts); true once it's pressed
	local function slip(
		at: Vector3,
		name: string,
		words: string,
		reach: number
	): (() -> boolean, () -> ())
		local spot = make("Part", {
			Anchored = true,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			Transparency = 1,
			Size = Vector3.one * 0.2,
			Position = at,
		}, actors)
		local pressed = false
		local q = make("ProximityPrompt", {
			Name = name,
			ActionText = words,
			Style = Enum.ProximityPromptStyle.Custom,
			RequiresLineOfSight = false,
			MaxActivationDistance = reach,
			HoldDuration = 0,
		}, spot)
		q.Triggered:Connect(function()
			pressed = true
		end)
		return function()
			return pressed
		end, function()
			pressed = false
			spot:Destroy()
		end
	end
	local function walk(a: Actor, points: { Vector3 }, speed: number)
		pose(a, "run")
		for _, p in points do
			while true do
				check()
				local dt = task.wait()
				local here = a.root.Position - Vector3.new(0, a.stand, 0)
				local gap = (p - here) * Vector3.new(1, 0, 1)
				if gap.Magnitude < 0.3 then
					break
				end
				local step = math.min(gap.Magnitude, speed * dt)
				put(a, here + gap.Unit * step, here + gap.Unit * (step + 4))
			end
		end
		pose(a, "idle")
	end
	-- the lights stutter, then go out as `eyesOf` sees it
	local function lightsOut(eyesOf: string)
		UiSound.play(UiSound.SWITCH, 1)
		Blackout.practice("flicker")
		pause(1.3)
		Blackout.practice(eyesOf)
	end
	local function lightsOn()
		clock.Visible = false
		Blackout.practice(nil)
		UiSound.play(UiSound.SWITCH, 1.1)
	end

	local function play()
		fade(0, 0.3)
		pause(0.35)
		if covered then
			covered()
		end
		Net.fire("Practice", "start")
		if
			not untilTrue(function()
				return typeof(player:GetAttribute("Practising")) == "Vector3"
			end, 20)
		then
			return
		end
		mid = player:GetAttribute("Practising") :: any
		local room = workspace:WaitForChild("Practice_" .. player.UserId, 10)
		check()
		if room == nil then
			return
		end
		local clockModel = room:WaitForChild("Clock", 10) :: Model
		local safe = room:WaitForChild("Safe", 10) :: Model
		check()
		Safes.add(safe)
		Tasks.station(clockModel)
		local gone = player:GetAttributeChangedSignal("Practising"):Connect(function()
			if player:GetAttribute("Practising") == nil then
				ended = true -- (a new body, or its time was up)
			end
		end)
		table.insert(cleanup, function()
			gone:Disconnect()
		end)

		------------------------------------------------------------------------------ 1: THE MURDERER
		stepTo(1)
		local cam = workspace.CurrentCamera
		stand(CFrame.lookAt(P(8, -8), P(-10, -8)))
		view(P(18, -8, 9), P(-6, -8, 3))
		local guests: { Actor } = {}
		for _, g in
			{
				{ "Yellow", P(-7, -11), P(-10, -3) },
				{ "Cyan", P(-28, 5), P(-7, -11) },
			}
		do
			local a = actor(actors, g[1] :: any, g[2] :: any, g[3] :: any)
			if a then
				lamp(a)
				table.insert(guests, a)
			end
		end
		pause(0.4)
		fade(1, 0.5)
		say("You're in! That's <b>step 1</b> done already.")
		pause(0.7)
		-- A CONTROLLER: what each of its buttons does, first (the user, 2026-12-25: "for our console
		-- [players]... during that tutorial they should get an instruction on patterns")
		if Device.mode() == "Pad" then
			pause(1.2)
			showing = false
			Controls.open()
			untilTrue(function()
				return not Controls.isOpen()
			end)
			say("D-pad right shows you those any time.")
			pause(1.2)
		end
		stepTo(2)
		pause(1.5)
		showing = false
		title("ONE OF YOU IS SECRETLY", "THE MURDERER", true)
		say("This time it's <b>you</b>! You choose when it goes dark.")
		pause(2.6)

		local killed = 0
		local swung = 0
		local function strike(a: Actor)
			local at = table.find(guests, a)
			if at == nil then
				return
			end
			table.remove(guests, at)
			killed += 1
			if killed == 1 then
				Net.fire("Practice", "step", "First kill")
			end
			Blackout.play("bones", a.root.Position)
			shatter(a)
		end
		local function swing()
			if not stab.button.Visible or os.clock() - swung < Config.StabCooldown then
				return
			end
			swung = os.clock()
			Net.fire("Practice", "stab")
			local root = rootOf()
			local best: Actor? = nil
			local close = Config.KillRange + 1.5
			for _, a in guests do
				local d = if root and a.root.Parent
					then (a.root.Position - root.Position).Magnitude
					else math.huge
				if d < close then
					best, close = a, d
				end
			end
			if best then
				strike(best)
			end
		end
		-- how far off the line from `from` to `at` an actor stands, and how far along it
		local function off(a: Actor, from: Vector3, at: Vector3): (number, number)
			local dir = (at - from).Unit
			local to = a.root.Position - from
			local along = math.max(to:Dot(dir), 0)
			return ((to - dir * along) * Vector3.new(1, 0.4, 1)).Magnitude, along
		end
		local function hurl()
			local root = rootOf()
			if
				root == nil
				or not throw.button.Visible
				or os.clock() - swung < Config.Throw.cooldown
			then
				return
			end
			swung = os.clock()
			local marks = {}
			for _, a in guests do
				table.insert(marks, a.model)
			end
			local at = Fight.aim(marks, 80)
			Net.fire("Practice", "throw")
			local from = AimCam.pivot() or root.Position
			local hit: Actor? = nil
			local long = math.min((at - from).Magnitude, Config.Throw.range)
			for _, a in guests do
				local d, along = off(a, from, at)
				if d < Config.Throw.radius + 0.6 and along < long + 3 then
					hit, long = a, along
				end
			end
			local stop = Fight.fly(from, (at - from).Unit, long, Fight.weapon("Knife"))
			if hit then
				local mark = hit
				task.delay(long / Config.Throw.speed, function()
					stop()
					if live() and mark.root.Parent then
						strike(mark)
					end
				end)
			end
		end
		throw.button.Activated:Connect(hurl)
		table.insert(cleanup, Input.onPressed("Throw", hurl))
		stab.button.Activated:Connect(swing)
		local clicked = UserInputService.InputBegan:Connect(function(io, taken)
			if
				(not taken and io.UserInputType == Enum.UserInputType.MouseButton1)
				or io.KeyCode == Enum.KeyCode.ButtonR2
			then
				swing()
			end
		end)
		table.insert(cleanup, function()
			clicked:Disconnect()
		end)
		local pressed = false
		local function press()
			if switch.button.Visible then
				pressed = true
			end
		end
		switch.button.Activated:Connect(press)
		table.insert(cleanup, Input.onPressed("LightsOut", press))

		while #guests > 0 do
			pressed = false
			say(
				Keys.pick(
					"Tap <b>LIGHTS OUT</b> when nobody's watching you.",
					"Press <b>%s</b> for LIGHTS OUT when nobody's watching you.",
					"F",
					Enum.KeyCode.ButtonY
				)
			)
			place() -- (a thumb or a mouse: whichever they're using now)
			switch.button.Visible = true
			ringed = switch.button
			untilTrue(function()
				return pressed
			end)
			switch.button.Visible = false
			ringed = nil
			Net.fire("Practice", "step", "Lights put out")
			say("Get ready...")
			lightsOut("Murderer")
			Net.fire("Practice", "knife")
			AimCam.want("practice", true)
			local thrown = killed > 0 -- (the throw's lesson is the second one)
			local function throwNow()
				stab.button.Visible = false
				throw.button.Visible = true
				ringed = throw.button
				say(
					Keys.pick(
						"From far away: put the <b>ring</b> on them and tap <b>THROW</b>!",
						"From far away: put the <b>ring</b> on them and press <b>%s</b> to THROW!",
						"Q",
						Enum.KeyCode.ButtonL2
					)
				)
				-- (turned nearly onto them: ten seconds is short to be hunting for them too)
				local them, me = guests[1], rootOf()
				if them and me then
					local at = them.root.Position + Vector3.new(0, 2, 0)
					local to = at - me.Position
					AimCam.turn(at + to.Unit:Cross(Vector3.yAxis) * 0.16 * to.Magnitude, 0.6)
				end
			end
			say(
				Keys.pick(
					"You've got 10 seconds. Run up and tap <b>STAB</b>!",
					"You've got 10 seconds. Run up and <b>%s</b> to STAB!",
					"LEFT CLICK",
					Enum.KeyCode.ButtonR2,
					"press "
				)
			)
			stab.button.Visible = true
			table.clear(aimAt)
			for _, a in guests do
				table.insert(aimAt, a.model)
			end
			if thrown then
				throwNow()
			end
			clock.Visible = true
			local glow: { Highlight } = {}
			for _, a in guests do
				eyes(a, false)
				table.insert(
					glow,
					make("Highlight", {
						FillTransparency = 0.85,
						FillColor = Color3.new(1, 1, 1),
						OutlineColor = Color3.new(1, 1, 1),
						OutlineTransparency = 0.2,
						DepthMode = Enum.HighlightDepthMode.Occluded,
						Adornee = a.model,
					}, actors)
				)
			end
			local t0 = os.clock()
			untilTrue(function()
				clock.Text = tostring(math.max(0, math.ceil(DARK - (os.clock() - t0))))
				local next = guests[1]
				-- (the arrow to them; in reach, what to press instead)
				local me = rootOf()
				local near = next ~= nil
					and stab.button.Visible
					and me ~= nil
					and (next.root.Position - me.Position).Magnitude < Config.KillRange + 1.5
				reach(if near and next then next.model else nil)
				goal = if next and not near
					then next.root.Position + Vector3.new(0, 4.6, 0)
					else nil
				if killed == 1 and next and not thrown then
					thrown = true
					throwNow()
					t0 = os.clock() -- (a fresh ten seconds for it)
				end
				return #guests == 0
			end, DARK)
			goal = nil
			ringed = nil
			reach(nil)
			stab.button.Visible = false
			throw.button.Visible = false
			AimCam.want("practice", false)
			for _, h in glow do
				h:Destroy()
			end
			if #guests == 0 then
				pause(1)
			end
			lightsOn()
			Net.fire("Practice", "belt")
			for _, a in guests do
				eyes(a, true)
			end
			if #guests > 0 then
				say("Time's up, the lights are back! Have another go.")
				pause(2.6)
			end
		end
		say("Now act innocent! You can do it again after 20 seconds of light.")
		pause(3.4)
		-- (the marks are up for the murderer too: the user, 2026-12-27, "as the [murderer], the tasks
		-- are fake. We [include] that in the tutorial")
		taskGlow.Adornee = clockModel
		goal = clockModel:GetPivot().Position + Vector3.new(0, 10, 0)
		say(
			"See the <b>!</b> That's a task. The murderer's tasks are <b>FAKE</b>: just pretend to do them."
		)
		turnTo(clockModel:GetPivot().Position, 0.8)
		pause(4.4)
		goal, taskGlow.Adornee = nil, nil
		say("Leave just <b>one guest</b> before the time runs out, and you win.")
		pause(3.4)
		Net.fire("Practice", "step", "Murderer part done")

		----------------------------------------------------------------------------------- 2: A GUEST
		showing = false
		fade(0, 0.3)
		pause(0.4)
		for _, m in actors:GetChildren() do
			if m:IsA("Model") then
				m:Destroy()
			end
		end
		stepTo(3)
		stand(CFrame.lookAt(P(8, -8), P(-10, -8)))
		view(P(18, -8, 9), P(-6, -8, 3))
		local places: { [string]: { Vector3 } } = {
			Red = { P(-14, -12), P(-20, 4) },
			Blue = { P(-34, -13), P(-28, 4) },
			Yellow = { P(-38, -4), P(-34, -12) },
			Lime = { P(-19, 5), P(-28, 5) },
		}
		local cast: { [string]: Actor } = {}
		for name, at in places do
			local a = actor(actors, name, at[1], at[2])
			if a then
				lamp(a)
				cast[name] = a
			end
		end
		local SUSPECTS = { "Red", "Blue", "Yellow" }
		local who = SUSPECTS[math.random(#SUSPECTS)]
		clockModel:SetAttribute("Broken", true)
		pause(0.3)
		fade(1, 0.5)
		title("MOST OF THE TIME YOU'RE", "A GUEST", "bright")

		-- a task
		local clockAt = clockModel:GetPivot()
		say("Do <b>tasks</b> to unlock the safes. Look for the yellow <b>!</b>")
		taskGlow.Adornee = clockModel
		goal = clockAt.Position + Vector3.new(0, 10, 0)
		local taskPressed, taskAway = slip(
			(clockAt * CFrame.new(0, 4.5, 2)).Position,
			"Task",
			Config.TaskWords.clock.prompt,
			11
		)
		local mended = false
		while not mended do
			untilTrue(taskPressed)
			taskAway()
			Net.fire("Practice", "step", "At the task")
			Tasks.practice(clockModel, "clock", function()
				mended = true
			end)
			untilTrue(function()
				return mended or not S.busy
			end)
			if not mended then
				taskPressed, taskAway = slip(
					(clockAt * CFrame.new(0, 4.5, 2)).Position,
					"Task",
					Config.TaskWords.clock.prompt,
					11
				)
			end
		end
		taskAway()
		clockModel:SetAttribute("Broken", nil)
		goal, taskGlow.Adornee = nil, nil
		Net.fire("Practice", "step", "Task done")

		-- the safe
		local base = safe:GetAttribute("Base") :: CFrame
		-- (the gold line ends in front of it: straight at its middle ran you in behind the open door)
		local front = (base * CFrame.new(0, 0, 6)).Position
		local safeTop = (base * CFrame.new(0, 13, 4)).Position
		safe:SetAttribute("State", "ready")
		stepTo(4)
		say("You unlocked a <b>safe</b>! There it is.")
		goal = safeTop
		turnTo(front, 0.9)
		pause(2.6)
		say("It opens when the <b>lights go out</b>. Get ready!")
		pause(2.2)
		goal = nil
		-- THE EYES (the user, 2026-12-26): every guest's revolver is out in the dark, and only the
		-- murderer's eyes show. Shoot them once, then run while they're stunned
		lightsOut("Guest")
		for _, a in cast do
			a.model.Parent = nil
		end
		local hunter = cast[who]
		aimAt = { hunter.model }
		do
			local r = rootOf()
			local here = if r then r.Position else P(-20, 0, 3)
			local spot, near = P(-20, -3), math.huge
			local look = RaycastParams.new()
			look.FilterType = Enum.RaycastFilterType.Exclude
			look.FilterDescendantsInstances = { player.Character :: Instance }
			look.RespectCanCollide = true
			for _, s in { P(-20, -3), P(-14, -12), P(-28, 5), P(-34, -12), P(8, -8), P(-8, 2) } do
				local to = s + Vector3.new(0, 4, 0) - here
				local d = math.abs(to.Magnitude - 20)
				if to.Magnitude > 9 and d < near and workspace:Raycast(here, to, look) == nil then
					spot, near = s, d
				end
			end
			put(hunter, spot, Vector3.new(here.X, mid.Y, here.Z))
			arm(hunter)
			eyes(hunter, true)
			hunter.model.Parent = actors
		end
		Eyes.practice(hunter.model)
		Net.fire("Practice", "gun")
		task.delay(0.5, function()
			-- (till it's in your hand: the weapon may be a beat behind)
			for _ = 1, 10 do
				if live() then
					Fight.showGun(true)
				end
				task.wait(0.1)
			end
		end)
		-- (a little to one side the first time: putting the ring on them is the lesson. Then right at them)
		AimCam.want("practice", true)
		local function toEyes(seconds: number, aside: number)
			local r = rootOf()
			local at = hunter.root.Position + Vector3.new(0, 2.6, 0)
			local to = if r then at - r.Position else Vector3.xAxis
			AimCam.turn(at + to.Unit:Cross(Vector3.yAxis) * aside * to.Magnitude, seconds)
			pause(seconds)
		end
		toEyes(0.6, 0.2)
		local left, fired, struck = Config.Guns.bullets, 0, false
		bullets.set(left)
		local function fire()
			if not shoot.button.Visible or struck or os.clock() - fired < Config.Guns.cooldown then
				return
			end
			fired = os.clock()
			local r = rootOf()
			if r == nil then
				return
			end
			left -= 1
			bullets.set(left)
			local at, onThem = Fight.aim({ hunter.model }, Config.Eyes.range)
			Net.fire("Practice", "shoot", at)
			Fight.shoot(at)
			local from = AimCam.pivot() or r.Position
			local dir = (at - from).Unit
			local to = hunter.root.Position - from
			local gap = (to - dir * math.max(to:Dot(dir), 0)) * Vector3.new(1, 0.4, 1)
			if onThem or gap.Magnitude < Config.Guns.radius + 1 then
				struck = true
				hunter.model:SetAttribute(
					"Stunned",
					workspace:GetServerTimeNow() + Config.Guns.stun
				)
			elseif left == 0 then
				left = Config.Guns.bullets
				bullets.set(left)
				say("Missed! Here's 3 more. In a game, <b>3 is all you get</b>.")
			else
				say("Missed! Put the <b>ring</b> on the glowing eyes. <b>Red</b> means shoot!")
			end
		end
		shoot.button.Activated:Connect(fire)
		local trigger = UserInputService.InputBegan:Connect(function(io, taken)
			if
				(not taken and io.UserInputType == Enum.UserInputType.MouseButton1)
				or io.KeyCode == Enum.KeyCode.ButtonR2
			then
				fire()
			end
		end)
		table.insert(cleanup, function()
			trigger:Disconnect()
		end)
		say(
			Keys.pick(
				"That's the <b>murderer</b>! Put the <b>ring</b> on the eyes, then tap <b>SHOOT</b>!",
				"That's the <b>murderer</b>! Put the <b>ring</b> on the eyes, then <b>%s</b>!",
				"LEFT CLICK",
				Enum.KeyCode.ButtonR2,
				"Press "
			)
		)
		shoot.button.Visible = true
		ringed = shoot.button
		while not untilTrue(function()
			return struck
		end, 9) do
			toEyes(0.5, 0)
		end
		ringed = nil
		shoot.button.Visible = false
		AimCam.want("practice", false)
		say("Hit! They're <b>stunned</b> for 3 seconds. You only get 3 bullets a game!")
		pause(2.8)
		Eyes.practice(nil)
		Fight.showGun(false)
		hunter.model.Parent = nil
		hunter.model:SetAttribute("Stunned", nil)
		Net.fire("Practice", "belt")
		Blackout.practice("Learner")
		safe:SetAttribute("State", "open")
		Net.fire("Practice", "step", "Dark, run to the safe")
		goal = safeTop
		say("Now <b>run to the safe</b>! In a game the dark lasts 10 seconds.")
		turnTo(front, 0.7)
		local getIn, away = slip((base * CFrame.new(0, 5, 2.7)).Position, "Safe", "GET IN", 11)
		-- (nobody's too slow here: wandered off, they're turned back to it; stuck beside it, they're
		-- stood at its door)
		while not untilTrue(getIn, 12) do
			local r = rootOf()
			if r and ((r.Position - front) * Vector3.new(1, 0, 1)).Magnitude < 14 then
				say(
					Keys.pick(
						"Tap <b>GET IN</b> to hide!",
						"Press <b>%s</b> to get in!",
						"E",
						Enum.KeyCode.ButtonX
					)
				)
				stand(
					CFrame.lookAt(
						front,
						front + base.Position - (base * CFrame.new(0, 0, 1)).Position
					)
				)
			else
				say("Follow the <b>gold line</b> to the safe and get in!")
			end
			turnTo(base.Position, 0.7)
		end
		away()
		goal = nil
		local root = rootOf()
		safe:SetAttribute("State", "taken")
		if root then
			root.AssemblyLinearVelocity = Vector3.zero
			root.Anchored = true
		end
		stand(base * CFrame.new(0, 0.6, -0.15) * CFrame.Angles(0, math.pi, 0))
		player:SetAttribute("InSafe", base)
		table.insert(cleanup, function()
			player:SetAttribute("InSafe", nil)
			local r = rootOf()
			if r then
				r.Anchored = false
			end
		end)
		Net.fire("Practice", "step", "In the safe")

		-- who's out there
		say("Nobody can get you in here. Look <b>who's got a knife</b>!")
		local killer = cast[who]
		put(killer, P(-20, -3), P(-34, 4))
		arm(killer)
		eyes(killer, true)
		killer.model.Parent = actors
		pause(1.2)
		walk(killer, { P(-32, 6), P(-37, 10) }, 9)
		put(killer, P(-37, 10), base.Position)
		pause(2)
		walk(killer, { P(-32, 15), P(-24, 12) }, 11)
		killer.model.Parent = nil
		pause(0.4)
		local victim = cast.Lime
		local where = P(-24, 5)
		put(victim, where, P(-30, 5))
		victim.model.Parent = actors
		S.fire("event", "scream", { at = where + Vector3.new(0, 3, 0) })
		shatter(victim)
		pause(1.6)
		lightsOn()
		safe:SetAttribute("State", "over")
		player:SetAttribute("InSafe", nil)
		stand(base * CFrame.new(0, 0.1, 4.8) * CFrame.Angles(0, math.pi, 0))
		if root then
			root.Anchored = false
		end
		disarm(killer)
		for name, a in cast do
			if name ~= "Lime" then
				put(a, places[name][1], places[name][2])
				a.model.Parent = actors
				eyes(a, true)
				pose(a, "idle")
			end
		end

		-- the body
		stepTo(5)
		say("Somebody's been murdered! <b>Report</b> the body.")
		goal = where + Vector3.new(0, 4, 0)
		local reported, reportAway = slip(where + Vector3.new(0, 2, 0), "Body", "REPORT IT", 12)
		untilTrue(reported)
		reportAway()
		goal = nil
		Net.fire("Practice", "step", "Body reported")

		-- the meeting: who did you see?
		showing = false
		fade(0, 0.25)
		pause(0.35)
		victim.model:Destroy()
		for k, name in SUSPECTS do
			put(cast[name], P(-9 + (k - 1) * 6, -11), P(-9 + (k - 1) * 6, 10))
		end
		stand(CFrame.lookAt(P(-3, 0), P(-3, -11)))
		local wasRoot = rootOf()
		if wasRoot then
			wasRoot.Anchored = true
		end
		cam.CameraType = Enum.CameraType.Scriptable
		cam.CFrame = CFrame.lookAt(P(-3, 3.5, 6.4), P(-3, -11, 5.2))
		local c = player.Character
		local function seen(on: boolean)
			for _, d in (if c then c:GetDescendants() else {}) :: { Instance } do
				if d:IsA("BasePart") then
					d.LocalTransparencyModifier = if on then 0 else 1
				end
			end
			local arms = workspace:FindFirstChild("SkeletonArms")
			local worn = arms and c and arms:FindFirstChild(c.Name)
			for _, d in (if worn then worn:GetDescendants() else {}) :: { Instance } do
				if d:IsA("BasePart") then
					d.LocalTransparencyModifier = if on then 0 else 1
				end
			end
		end
		local hiding = RunService.RenderStepped:Connect(function()
			seen(false)
		end)
		local function back()
			hiding:Disconnect()
			seen(true)
			cam.CameraType = Enum.CameraType.Custom
			local r = rootOf()
			if r then
				r.Anchored = false
			end
		end
		table.insert(cleanup, back)
		pause(0.2)
		fade(1, 0.35)
		stepTo(6)
		say("Everyone meets to talk. <b>Who did you see</b> in the dark?")
		local row = make("Frame", {
			Name = "Lineup",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -28),
			Size = UDim2.fromOffset(560, 74),
			BackgroundTransparency = 1,
			ZIndex = 6,
		}, gui)
		S.fit(row)
		make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			Padding = UDim.new(0, 16),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}, row)
		Cursor.need("Practice", true)
		table.insert(cleanup, function()
			Cursor.need("Practice", false)
		end)
		local picked: string? = nil
		local buttons: { [string]: TextButton } = {}
		for k, name in SUSPECTS do
			local b = make("TextButton", {
				Name = name,
				LayoutOrder = k,
				Size = UDim2.fromOffset(170, 66),
				BackgroundColor3 = hex(name),
				AutoButtonColor = true,
				FontFace = Paper.LABEL,
				TextSize = 28,
				TextColor3 = if name == "Yellow" then Paper.INK else Paper.WHITE,
				Text = string.upper(name),
				ZIndex = 6,
			}, row)
			make("UICorner", { CornerRadius = UDim.new(0, 10) }, b)
			make("UIStroke", {
				Color = Paper.INK,
				Thickness = 3,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}, b)
			b.Activated:Connect(function()
				picked = name
			end)
			buttons[name] = b
		end
		Focus.add({ row }, { first = buttons.Red })
		while true do
			untilTrue(function()
				return picked ~= nil
			end)
			if picked == who then
				break
			end
			local wrong = buttons[picked :: string]
			wrong.BackgroundColor3 = Color3.fromHex("#4A4F5C")
			wrong.TextColor3 = Paper.WHITE
			wrong.Active = false
			wrong.AutoButtonColor = false
			say("Not them! Think: who walked past your safe?")
			picked = nil
		end
		row:Destroy()
		Net.fire("Practice", "step", "Murderer picked")
		Blackout.play("bang")
		Blackout.play("bones")
		shatter(killer, true)
		stepTo(#STEPS + 1)
		say("<b>Got them!</b> Find the murderer and the guests win.")
		pause(3.2)

		------------------------------------------------------------------------------------- that's it
		showing = false
		local W, H = 560, 330
		local holder, panel = Paper.window(gui, {
			Name = "Done",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 1.4),
			Size = UDim2.fromOffset(W, H),
			ZIndex = 10,
		}, W)
		G.fit(holder, W + 40, H + 90)
		local head = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0, 6),
			Size = UDim2.new(1, -40, 0, 56),
			BackgroundTransparency = 1,
			ZIndex = 6,
		}, panel)
		Paper.ransom(head, 56, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
		}).set("YOU'RE READY", "bright")
		for k, l in
			{
				{ "MURDERER", Paper.BLOOD, "Your tasks are fake. Lights out, then stab!" },
				{ "GUEST", Paper.GREEN, "Do tasks. In the dark, hide or shoot." },
				{ "STUCK?", Paper.INK, "The red button calls a meeting." },
			}
		do
			local y = 54 + (k - 1) * 56
			local chip = make("Frame", {
				Position = UDim2.fromOffset(34, y),
				Size = UDim2.fromOffset(132, 40),
				BackgroundColor3 = l[2],
				BorderSizePixel = 0,
				ZIndex = 2,
			}, panel)
			make("UICorner", { CornerRadius = UDim.new(0, 6) }, chip)
			Paper.words(chip, {
				Size = UDim2.fromScale(1, 1),
				FontFace = Paper.LABEL,
				TextSize = 21,
				TextColor3 = Paper.WHITE,
				Text = l[1],
				ZIndex = 2,
			})
			Paper.words(panel, {
				Position = UDim2.fromOffset(180, y),
				Size = UDim2.new(1, -204, 0, 40),
				FontFace = Paper.LABEL,
				TextSize = 23,
				TextXAlignment = Enum.TextXAlignment.Left,
				Text = l[3],
				ZIndex = 2,
			})
		end
		local go = Chunky.new(panel, "Play", "PLAY!", "green", 40).button
		go.Position = UDim2.new(0.5, 0, 1, -62)
		go.Size = UDim2.fromOffset(230, 76)
		skipHold.Visible = false
		local done = false
		go.Activated:Connect(function()
			UiSound.play(UiSound.CLICK, 1)
			done = true
		end)
		Focus.add({ panel }, { first = go })
		TweenService:Create(
			holder,
			TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Position = UDim2.fromScale(0.5, 0.5) }
		):Play()
		untilTrue(function()
			return done
		end)
		return true
	end

	player:SetAttribute("LookZone", "practice")
	local ok, result = pcall(play)
	if not ok and result ~= STOPPED then
		warn("[Practice] " .. tostring(result))
	end
	-- (stopped half-way through a turn of the camera: it's yours again)
	workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
	-- OUT: black, everything of its own put away, then the lobby
	ended = true
	showing = false
	black.BackgroundTransparency = 0
	skipHold.Visible = false
	switch.button.Visible = false
	stab.button.Visible = false
	throw.button.Visible = false
	shoot.button.Visible = false
	Eyes.practice(nil)
	AimCam.want("practice", false)
	Fight.showGun(false)
	ringed, goal = nil, nil
	Blackout.practice(nil)
	Tasks.station(nil)
	Net.fire("Practice", if ok and result == true then "done" else "skip")
	local t = os.clock()
	while player:GetAttribute("Practising") ~= nil and os.clock() - t < 14 do
		task.wait(0.05)
	end
	player:SetAttribute("LookZone", nil)
	for k = #cleanup, 1, -1 do
		pcall(cleanup[k])
	end
	actors:Destroy()
	ProximityPromptService.Enabled = player:GetAttribute("Ghost") ~= true
	fade(1, 0.5)
	Debris:AddItem(gui, 0.6)
	for _, d in gui:GetChildren() do
		if d:IsA("GuiObject") and d ~= black then
			d.Visible = false
		end
	end
	running = nil
	return ok and result == true
end

function Practice.init() end

function Practice.start()
	-- the lobby's HOW TO PLAY board (services/Records) plays it again
	ProximityPromptService.PromptTriggered:Connect(function(q: ProximityPrompt)
		if q.Name == "Tutorial" then
			Practice.run()
		end
	end)
end

return Practice
