--!strict
-- LoadingScreen  (ReplicatedFirst; RunContext = Client)
--
-- OWNS: the first thing a player sees while the place loads. Runs before anything else
-- replicates, so it may only use what exists already: no requires from ReplicatedStorage.
--
-- LIGHTS OUT AND A SKELETON RUNNING AT YOU (2026-12-19; the user: "can you just have it say lights
-- out? And then it like dims in and out. Then a skeleton runs across the screen while it's loading...
-- remove the switch going off and stuff like that just to make it simple"; then "use our real
-- skeleton model... running from further across, like the meme... smaller size as it runs, it gets
-- bigger until it runs across to the other end"): the dark, LIGHTS OUT dimming and coming back,
-- LOADING ticking under it, and the game's own skeleton (ReplicatedFirst.LoadingSkeleton, put
-- there by services/Bodies at server start so a joining client has it first) sprinting out of the
-- distance at the far left of the screen, toward you and out past the right, huge as it passes
-- ("it should be from left, far left of the screen to right"), then back from the right ("make it
-- run also in the opposite order"), its bones rattling louder as it nears ("the skeleton sound...
-- for its bones when it's rattling. I think that would be funny too"). (Till then: a knife
-- switch pulled and a sign dropping in on chains, 2026-12-18; before that a graveyard, 2026-12-09.)
-- It runs on frames drawn, not the wall clock (each counted at most 1/10 s): a joining client draws
-- few or no frames for its first seconds, and on the wall clock the whole opening went by unseen
-- (the user, 2026-12-09: "it's not playing").

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

if script.Parent ~= ReplicatedFirst then
	return
end

ReplicatedFirst:RemoveDefaultLoadingScreen()

-- FAST (the user, 2026-11-27: "why does the loading screen take so long... they should be super
-- fast"). Every join sat at the old 45 s limit on the user's PC: the last step wanted 10 frames in
-- a row faster than 1/20 s, which a PC drawing 15-22 FPS never does. Each wait below now has its
-- own short cap, and the steadiness is judged against this device's own frame time.
local MOST = 20 -- seconds: never held longer than this, whatever is missing
local SETTLE = 0.8 -- seconds after it's all in: the night look's fade (0.6 s) finishing
local STEADY_FRAMES = 10 -- frames in a row that must draw at this device's usual pace
local STEADY_SLACK = 1.6 -- a frame up to this much slower than the recent average still counts
local STEADY_MOST = 2 -- seconds: the hitch behind the cover, but never longer than this
-- frames drawn since joining before the room's light is in: Roblox's lighting builds up over
-- the first frames after you join (measured 2026-11-24: the Foyer stayed black, its lamps
-- already there, until about 255 frames, whatever the Lighting settings, shadows, sky or
-- mirror; then it snapped on). Counted in frames, not seconds, because that work is done a
-- little each frame, so a slow device waits longer by itself.
local LIGHT_FRAMES = 320
local LIGHT_MOST = 3 -- seconds: or this long, whichever comes first (a slow PC's 320 frames took 20 s)
local DOWNLOAD_MOST = 4 -- seconds for the lobby's own meshes and textures
-- measured 2026-11-27 (Studio, the user's PC): loaded 1.6, spawned 0.2, lamps 4.7, downloads 8.0
-- (it waited for every download in the game, the museum's too), light 5.6: 20 s in all

local screen = Instance.new("ScreenGui")
screen.Name = "LoadingScreen"
screen.IgnoreGuiInset = true
screen.ScreenInsets = Enum.ScreenInsets.None
screen.DisplayOrder = 1000
screen.ResetOnSpawn = false

local cover = Instance.new("Frame")
cover.Size = UDim2.fromScale(1, 1)
cover.BackgroundColor3 = Color3.fromHex("#1E1A33") -- Ink Night, the museum at night
cover.BorderSizePixel = 0
cover.Parent = screen

------------------------------------------------------------------------------ THE OPENING
local LIT = Color3.fromHex("#FFE2A0") -- the words with the light on them
local DIM = Color3.fromHex("#4A3F35") -- ...and dimmed
local LIGHT = Color3.fromHex("#F2EAD8")
local PULSE = 1.6 -- seconds for the words to dim and come back up
local RUN = 2.8 -- seconds from the far distance to past you
local FAR, NEAR = 70, 5 -- studs from the camera at the start and the end of a run
local REST = 0.5 -- seconds gone before it comes again
local RUN_SPEED = 1.5 -- the run animation sped up: a frantic sprint
local RUN_ANIM = "rbxassetid://913376220" -- the skeleton's own run (its Animate's)
local RATTLE = "rbxassetid://109913671094159" -- the skeletons' own bones (controllers/BoneSounds)
local RATTLE_FAR, RATTLE_NEAR = 0.15, 1.2 -- its volume far off and passing you
local SIGN_HOLD = 3.75 -- seconds the screen stays up, at least
local signUpAt = os.clock() -- (when it went up)

cover.BackgroundColor3 = Color3.fromHex("#0D0B16") -- the dark, the lights out
local stage = Instance.new("Frame")
stage.Name = "Stage"
stage.Size = UDim2.fromScale(1, 1)
stage.BackgroundTransparency = 1
stage.Parent = cover

-- THE NAME up top, LIGHTS OUT dimming and coming back, AND MURDER under it in red staying lit (the
-- game's name since 2026-12-19, the user: "name the game lights out and murder"); LOADING under it
local title = Instance.new("TextLabel")
title.Name = "Title"
title.AnchorPoint = Vector2.new(0.5, 0.5)
title.Position = UDim2.fromScale(0.5, 0.22)
title.Size = UDim2.fromScale(0.62, 0.28)
title.BackgroundTransparency = 1
title.Font = Enum.Font.LuckiestGuy -- the game's title font (ReplicatedStorage may not be here yet)
title.TextScaled = true
title.TextColor3 = LIT
title.RichText = true -- (AND MURDER's own colour: the pulse tints only LIGHTS OUT)
title.LineHeight = 0.95
title.Text = 'LIGHTS OUT\n<font color="#B3242F">AND MURDER</font>'
title.ZIndex = 2
title.Parent = stage
local titleSize = Instance.new("UITextSizeConstraint")
titleSize.MaxTextSize = 150
titleSize.Parent = title
local titleEdge = Instance.new("UIStroke")
titleEdge.Color = Color3.new(0, 0, 0)
titleEdge.Thickness = 4
titleEdge.Parent = title
local loadingLabel = Instance.new("TextLabel")
loadingLabel.Name = "Loading"
loadingLabel.AnchorPoint = Vector2.new(0.5, 0.5)
loadingLabel.Position = UDim2.fromScale(0.5, 0.4)
loadingLabel.Size = UDim2.fromOffset(300, 30)
loadingLabel.BackgroundTransparency = 1
loadingLabel.Font = Enum.Font.Oswald
loadingLabel.TextSize = 26
loadingLabel.TextColor3 = LIGHT
loadingLabel.Text = "LOADING"
loadingLabel.ZIndex = 2
loadingLabel.Parent = stage

-- THE SKELETON, in a ViewportFrame over the words (it runs past in front of them): a camera at
-- about its chest height, tipped up a little so the far distance sits under LOADING
local vp = Instance.new("ViewportFrame")
vp.Name = "Run"
vp.Size = UDim2.fromScale(1, 1)
vp.BackgroundTransparency = 1
vp.Ambient = Color3.fromRGB(150, 140, 170)
vp.LightColor = Color3.fromRGB(255, 236, 200)
vp.LightDirection = Vector3.new(-0.4, -0.7, -0.6)
vp.ZIndex = 3
vp.Parent = stage
local world = Instance.new("WorldModel")
world.Parent = vp
local cam = Instance.new("Camera")
cam.FieldOfView = 60
cam.CFrame = CFrame.new(0, 3.9, 0) * CFrame.Angles(math.rad(7), 0, 0)
cam.Parent = vp
vp.CurrentCamera = cam
local rattle = Instance.new("Sound")
rattle.Name = "Rattle"
rattle.SoundId = RATTLE
rattle.Looped = true
rattle.Volume = 0
rattle.Parent = screen
local runner: Model? = nil
local hipHeight = 0
task.spawn(function()
	local template = ReplicatedFirst:WaitForChild("LoadingSkeleton", 10)
	if template == nil or not template:IsA("Model") then
		return
	end
	-- (its bones' meshes in first, or it ran in as nothing)
	pcall(function()
		ContentProvider:PreloadAsync({ template })
	end)
	local m = template:Clone()
	local humanoid = m:FindFirstChildOfClass("Humanoid")
	local root = m.PrimaryPart
	if humanoid == nil or root == nil then
		return
	end
	hipHeight = humanoid.HipHeight + root.Size.Y / 2
	m:PivotTo(CFrame.new(0, -1000, 0))
	m.Parent = world
	local animator = Instance.new("Animator")
	animator.Parent = humanoid
	local anim = Instance.new("Animation")
	anim.AnimationId = RUN_ANIM
	local track = animator:LoadAnimation(anim)
	track.Looped = true
	track:Play(0)
	track:AdjustSpeed(RUN_SPEED)
	rattle:Play()
	runner = m
end)

-- THE TIMELINE: each frame counted at most 1/10 s (a joining client's first frames stall; on the
-- wall clock the run jumped across)
local t = 0 -- the words' clock
local ran = 0 -- the run's clock, from when the skeleton is in
local opening = RunService.RenderStepped:Connect(function(raw: number)
	local dt = math.min(raw, 1 / 10)
	t += dt
	local b = 0.5 + 0.5 * math.cos(t / PULSE * 2 * math.pi)
	title.TextColor3 = DIM:Lerp(LIT, b)
	local m = runner
	if m == nil then
		return
	end
	ran += dt
	-- out of the far distance near one edge of the screen, across it and out past the other,
	-- closing in all the way: across the screen at a steady pace (a straight line at you stayed at
	-- the edge till the very end), nearer faster at first so it's big as it crosses the middle;
	-- RIGHT TO LEFT ONLY, on its old turns (the user, 2026-12-19: "remove the skeleton that runs
	-- from the left to the right, keep the one that runs from right to left, but just have it keep
	-- its timing"): the left-to-right lap is still counted, the skeleton out of sight and silent
	local lap = RUN + REST
	local k = math.clamp((ran % lap) / RUN, 0, 1)
	local way = if math.floor(ran / lap) % 2 == 0 then 1 else -1
	if way == 1 then
		m:PivotTo(CFrame.new(0, -1000, 0))
		rattle.Volume = 0
		return
	end
	local view = vp.AbsoluteSize
	local wide = math.tan(math.rad(cam.FieldOfView / 2)) * view.X / math.max(view.Y, 1)
	local function spot(q: number): Vector3
		local depth = FAR * (NEAR / FAR) ^ (q ^ 0.75)
		local across = (-0.9 + 2.2 * q) * way -- (the screen's left edge -1, its right edge 1)
		return Vector3.new(across * depth * wide, hipHeight, -depth)
	end
	local at, ahead = spot(k), spot(k + 0.02)
	m:PivotTo(CFrame.lookAt(at, Vector3.new(ahead.X, at.Y, ahead.Z)))
	-- the rattle louder as it nears, quiet while it's gone
	local near = (FAR - -at.Z) / (FAR - NEAR)
	rattle.Volume = if k >= 1 then 0 else RATTLE_FAR + (RATTLE_NEAR - RATTLE_FAR) * near * near
end)
-- LOADING, its dots ticking, until it's all in
task.spawn(function()
	local n = 0
	while loadingLabel.Parent do
		n = n % 3 + 1
		loadingLabel.Text = "LOADING" .. string.rep(".", n)
		task.wait(0.4)
	end
end)

screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
-- the title's font in before it's wanted (drawn in Roblox's fallback font first, the title jumped
-- to the title font: the user, 2026-11-26)
task.spawn(function()
	pcall(function()
		ContentProvider:PreloadAsync({ title, loadingLabel, rattle })
	end)
end)

-- held until the room you start in looks right on THIS device (the user, 2026-11-24: "when I
-- load into the Foyer it's still dark, then the lights come on a bit later... have the loading
-- screen last until... the lights are on"). The Foyer's lamps are small parts that stream in
-- one by one after the room itself, so waiting for the room wasn't enough. Every step below is
-- checked on this screen, so a slow PC or phone simply waits longer:
--   1. the game loaded and your character in;
--   2. the lobby here with every one of its lamps (the server writes the count on the room);
--   3. its meshes and textures downloaded (ContentProvider);
--   4. the museum's night look applied (controllers/MuseumLighting sets InMuseum) and faded in;
--   5. enough frames drawn for Roblox's lighting to light the room (LIGHT_FRAMES);
--   6. the picture drawing smoothly, so the first frames' hitch is behind the cover.
local player = Players.LocalPlayer
local t0 = os.clock()
local drawn = 0
local counting = RunService.RenderStepped:Connect(function()
	drawn += 1
end)
local function late(): boolean
	return os.clock() - t0 >= MOST
end
-- how long each step took, printed at the end (to see what a slow join waited for)
local steps: { string } = {}
local lastMark = t0
local function mark(name: string)
	table.insert(steps, string.format("%s %.1f", name, os.clock() - lastMark))
	lastMark = os.clock()
end

-- where everyone starts: the lobby courtyard (services/Lobby). It was the museum's Foyer until
-- the lobby moved out (2026-11-25); waiting for the Foyer, which isn't streamed in from the
-- lobby, held every join to the 45 s limit.
local function room(): Instance?
	local lobby = workspace:FindFirstChild("Lobby")
	return lobby and lobby:FindFirstChild("LobbyModel")
end

-- every lamp in, or no new one for LAMPS_STILL seconds: the lobby is wider than what streams
-- in round the spawn, so its far lamps never arrive there (2026-12-09: 34 of its 40 came, and
-- every join sat at the 20 s limit)
local LAMPS_STILL = 1.5
local lampsSeen, lampsSince = -1, os.clock()
local function lampsIn(r: Instance): boolean
	local want = r:GetAttribute("Lamps")
	if type(want) ~= "number" then
		return false
	end
	local have = 0
	-- each lamp is a small part named Light_<kind>; its light and halo stream in with it
	for _, d in r:GetChildren() do
		if d:IsA("BasePart") and string.find(d.Name, "^Light_") then
			have += 1
		end
	end
	if have ~= lampsSeen then
		lampsSeen, lampsSince = have, os.clock()
	end
	return have >= want or (have > 0 and os.clock() - lampsSince >= LAMPS_STILL)
end

-- the first step in three, so a slow join shows which part it waited on
local loaded, spawned, lit = false, false, false
while not late() do
	local character = player.Character
	local r = room()
	if not loaded and game:IsLoaded() then
		loaded = true
		mark("loaded")
	end
	if loaded and not spawned and character and character:FindFirstChild("HumanoidRootPart") then
		spawned = true
		mark("spawned")
	end
	if spawned and not lit and r and lampsIn(r) then
		lit = true
		mark("lamps")
	end
	if loaded and spawned and lit then
		break
	end
	task.wait(0.1)
end

local r = room()
if r and not late() then
	-- the room's meshes and textures on this device; PreloadAsync waits for them to download
	-- only the lobby's own: the queue as a whole also held everything else in the game
	local done = false
	task.spawn(function()
		pcall(function()
			ContentProvider:PreloadAsync(r:GetDescendants())
		end)
		done = true
	end)
	local from = os.clock()
	while not done and os.clock() - from < DOWNLOAD_MOST and not late() do
		task.wait(0.1)
	end
end
mark("downloads")

-- the look of where you are (the lobby, where everyone spawns, or the museum) is on
while
	player:GetAttribute("InMuseum") ~= true
	and player:GetAttribute("InLobby") ~= true
	and not late()
do
	task.wait(0.1)
end
mark("look")
task.wait(SETTLE)
local lightFrom = os.clock()
while drawn < LIGHT_FRAMES and os.clock() - lightFrom < LIGHT_MOST and not late() do
	RunService.RenderStepped:Wait()
end
counting:Disconnect()
mark("light")

local steady = 0
local average = 0
local steadyFrom = os.clock()
while steady < STEADY_FRAMES and os.clock() - steadyFrom < STEADY_MOST and not late() do
	local dt = RunService.RenderStepped:Wait()
	if average == 0 then
		average = dt
	end
	steady = if dt <= average * STEADY_SLACK then steady + 1 else 0
	average += (dt - average) * 0.2
end
mark("steady")

print(
	string.format(
		"[LoadingScreen] ready in %.1f s, %d frames (%s)",
		os.clock() - t0,
		drawn,
		table.concat(steps, ", ")
	)
)
-- LOADING stays up long enough to feel like loading (the user, 2026-12-10: "it's too short.
-- So the player should feel like it's actually loading... maybe 3.5 to 4 seconds")
while os.clock() - signUpAt < SIGN_HOLD do
	task.wait(0.05)
end
-- THE ARRIVAL takes over (controllers/Arrival): it's told the loading is over, says it's ready,
-- and the sign fades off you, standing in the lobby
player:SetAttribute("LoadingOver", true)
local handOver = os.clock()
while player:GetAttribute("ArrivalShot") ~= true and os.clock() - handOver < 3 do
	task.wait(0.05)
end
local fade = TweenInfo.new(0.4)
TweenService:Create(cover, fade, { BackgroundTransparency = 1 }):Play()
TweenService:Create(vp, fade, { ImageTransparency = 1 }):Play()
TweenService:Create(rattle, fade, { Volume = 0 }):Play()
for _, d in stage:GetDescendants() do
	if d:IsA("TextLabel") then
		TweenService:Create(d, fade, { TextTransparency = 1 }):Play()
	elseif d:IsA("Frame") and d.BackgroundTransparency < 1 then
		TweenService:Create(d, fade, { BackgroundTransparency = 1 }):Play()
	elseif d:IsA("UIStroke") then
		TweenService:Create(d, fade, { Transparency = 1 }):Play()
	end
end
task.wait(0.4)
opening:Disconnect()
screen:Destroy()
