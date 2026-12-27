--!strict
-- Arrival/guide  (client)  Skullduggery
--
-- THE CURATOR'S SOFT TUTORIAL, straight after the loading screen (the user, 2026-12-10: "if
-- there's a game, don't immediately throw me in. You have to first wait and tell me, like, hey,
-- there's a game going on, you can spectate or join... a soft tutorial for players if they join
-- when a round is about to begin versus if they join and the round has already begun... gray out
-- the whole screen except the button they're supposed to interact with to guide them. You can
-- have the stork's profile picture be the one to guide them as well"). One lesson for what the
-- tour is doing as you arrive:
--   on       a tour is on: you're not in it; the light on WATCH IT AS A GHOST (controllers/
--            RoundHud), or LOOK AROUND till the next one
--   soon     one is counting down: you're going in; the light on the countdown
--   waiting  too few players: the light on WAITING FOR PLAYERS
-- The screen goes grey but for that one thing, a gold ring breathing round it, and the curator
-- (his live face: Night/paper's storkHead) says what to do in his typed-out voice. Each lesson is
-- shown once ever (services/Rounds keeps them: "Taught_<lesson>"). If the tour moves on while one
-- is up (the countdown ends, the tour finishes) it gives way to the next one's lesson, if that's
-- not been shown yet.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StorkTalk = require(script.Parent.Parent.Parent.ui.StorkTalk)
local TweenService = game:GetService("TweenService")

local Net = require(ReplicatedStorage.Shared.net)
local UiSound = require(ReplicatedStorage.Shared.util.UiSound)
local Paper = require(script.Parent.Parent.Night.paper)
local G = require(script.Parent.Parent.Night.gallery)
local Focus = require(script.Parent.Parent.Parent.ui.Focus)
local Windows = require(script.Parent.Parent.Parent.ui.Windows)

local Guide = {}

local player = Players.LocalPlayer
local make = Paper.make

local GOLD = Color3.fromHex("#FFC94A")
-- SMALL AND SEE-THROUGH (the user, 2026-12-10: "not so big that it's claustrophobic... maybe a
-- bit of transparency... research what's best"): a coach mark is one or two short sentences beside
-- the thing, never over it, always dismissable (NN/g, "Mobile Instructional Overlay"; Chameleon,
-- "Coach marks"); the dim lets you "see a bit of the session behind" and a tap on it cancels
-- (GameDev.net, "Game Design UX Best Practices"). So: half-grey, a note half the old size, a
-- tap anywhere on the grey closes it. The note stays opaque: typed words over a busy night scene.
local DIM = 0.5 -- the grey's transparency (half)
local PAD = 10 -- px of clear space round the lit thing
local FACE = 64 -- the curator's face, px
local W, H = 360, 150 -- the slip, px (before it's fitted to the screen)

-- ONE DECISION AT A TIME (the user, 2026-12-10: "you'd rather have either choose to do the look
-- around or choose to do the watch as a ghost, not both... only want to shovel the user to one
-- decision at a time so that there's no like decision fatigue"): a note has ONE thing to press.
-- Where the lit thing is a button (WATCH IT AS A GHOST) the note has none; where it's only to be
-- read (the countdown) the note's GOT IT is the one. A tap on the grey still closes it, quietly.
-- (`gui`: the screen the lit thing is on, RoundHud unless said)
type Lesson = { target: string, title: string, line: string, button: string?, gui: string? }
local LESSONS: { [string]: Lesson } = {
	on = {
		target = "Watch",
		title = "A TOUR IS ON",
		line = "A tour's already on! Watch it as a ghost and guess who dies next.",
	},
	-- THE NEXT DECISION, once you're a ghost (the user, 2026-12-10: "they can tell me you can watch
	-- as well and try and predict who the murderer is, so that I understand like what I can be
	-- doing there. I'm not just bored floating around"): the light on PREDICT (controllers/Night/
	-- ghost), after the first murder you watch as a ghost, while the next call is open
	predict = {
		gui = "Ghost",
		target = "PredictButton",
		title = "PREDICT",
		line = "Think you know who's next? Call the next victim, then watch the dark!",
	},
	soon = {
		target = "State",
		title = "STARTING SOON",
		line = "Perfect timing! When this clock hits zero, you're on the tour.",
		button = "GOT IT",
	},
}

-- which lesson the tour's state calls for, or nil
-- (never over the tour's big beats: the dark, a meeting, the vote and what follows it;
-- the user, 2026-12-10, of PREDICT coming up at night: "It's just weird")
local BUSY = {
	flicker = true,
	blackout = true,
	called = true,
	body = true,
	ring = true,
	talk = true,
	vote = true,
	shot = true,
	verdict = true,
}
local function calm(): boolean
	return not BUSY[workspace:GetAttribute("NightStage") :: any]
end

local function predictShown(): boolean
	local ghost = player:FindFirstChild("PlayerGui") and player.PlayerGui:FindFirstChild("Ghost")
	local b = ghost and ghost:FindFirstChild("PredictButton", true)
	local panel = ghost and ghost:FindFirstChild("Predict", true)
	return b ~= nil and (b :: GuiObject).Visible and not (panel and (panel :: GuiObject).Visible)
end

local function lessonNow(): string?
	-- (PREDICT only once you've watched a murder as a ghost: controllers/Night/ghost sets
	-- "GhostSawKill"; the user, 2026-12-10: "only pop up the predict prompt after the first murder
	-- they see")
	if
		player:GetAttribute("Ghost") == true
		and player:GetAttribute("GhostSawKill") == true
		and predictShown()
	then
		return "predict"
	end
	local state = workspace:GetAttribute("RoundState")
	if state == "Playing" and player:GetAttribute("InRound") ~= true then
		return "on"
	elseif state == "Intermission" and player:GetAttribute("Afk") ~= true then
		return "soon"
	end
	return nil
end

local OVER = 400 -- px the grey runs past the screen's edges (under the top bar too)

-- the lit thing's rect, padded, in `gui`'s own space: a ScreenGui's top left can be off the screen
-- (RoundHud's sits 58 px above it, under the top bar: measured in Studio 2026-12-10, the ring
-- was a bar's height too high), and a child's Position counts from there
local function rectOf(target: GuiObject, gui: ScreenGui): (Vector2, Vector2)
	return target.AbsolutePosition - gui.AbsolutePosition - Vector2.new(PAD, PAD),
		target.AbsoluteSize + Vector2.new(PAD * 2, PAD * 2)
end

-- THE LIGHT ON ONE THING, and the note beside it. `find` is asked again whenever the thing goes (a
-- window redrawn); `over` says when to give way, and as what. Returns "pressed" (they pressed it, or
-- the note's button), "closed" (the grey), or what `over` said. `within`: it's part of a window that
-- must stay open.
type Light = {
	title: string,
	line: string,
	button: string?,
	find: () -> GuiObject?,
	over: () -> string?,
	within: boolean?,
}
local function light(lesson: Light): string
	local found = lesson.find()
	if found == nil then
		return "moved"
	end
	local target: GuiObject = found

	local from = target:FindFirstAncestorWhichIsA("ScreenGui") :: ScreenGui
	local gui = make("ScreenGui", {
		Name = "ArrivalGuide",
		IgnoreGuiInset = from.IgnoreGuiInset,
		ScreenInsets = from.ScreenInsets,
		ClipToDeviceSafeArea = false, -- (the dim reaches a phone's own edges)
		ResetOnSpawn = false,
		DisplayOrder = 40, -- over the lobby's menus (the lit thing shows through the hole)
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, player:WaitForChild("PlayerGui"))
	-- the grey: four sheets round the hole, swallowing presses (a tap on them closes the note)
	local sheets = {}
	for _ = 1, 4 do
		table.insert(
			sheets,
			make("TextButton", {
				BackgroundColor3 = Color3.new(0, 0, 0),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				AutoButtonColor = false,
				Text = "",
			}, gui)
		)
	end
	local ring = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
	}, gui)
	make("UICorner", { CornerRadius = UDim.new(0, 12) }, ring)
	local ringLine = make("UIStroke", { Color = GOLD, Thickness = 3, Transparency = 1 }, ring)

	-- THE CURATOR'S NOTE, on the paper of the end-of-tour slip (Night/paper's window: the user,
	-- 2026-12-10, "make the instructions look like our paper"): the lesson's name in ransom letters
	-- across its top edge, his words typed, signed in marker, his face pinned to its left edge
	local h = if lesson.button then H else H - 20 -- (no button row)
	local holder, panel = Paper.window(gui, {
		Name = "Note",
		AnchorPoint = Vector2.new(0.5, 0),
		Size = UDim2.fromOffset(W, h),
		Visible = false,
	}, W)
	G.fit(holder, W + 60, h + 100)
	local banner = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 2),
		Size = UDim2.new(1, -40, 0, 32),
		BackgroundTransparency = 1,
		ZIndex = 3,
	}, panel)
	local title = Paper.ransom(banner, 32, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
	})
	title.set(lesson.title, "bright")
	local left = FACE * 0.55 + 12 -- (clear of his face)
	local words = make("TextLabel", {
		Position = UDim2.fromOffset(left, 30),
		Size = UDim2.new(1, -left - 18, 0, h - 30 - (if lesson.button then 52 else 34)),
		BackgroundTransparency = 1,
		FontFace = Paper.TYPE,
		TextSize = 16,
		TextColor3 = Paper.INK,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Text = lesson.line,
		ZIndex = 2,
	}, panel)
	make("TextLabel", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, left, 1, -16),
		Size = UDim2.fromOffset(150, 26),
		BackgroundTransparency = 1,
		FontFace = Paper.HAND,
		TextSize = 17,
		TextColor3 = Paper.FADED,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "- The Curator",
		ZIndex = 2,
	}, panel)
	local okay: TextButton? = nil
	if lesson.button then
		local b = G.button(panel, {
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, -16, 1, -16),
			Size = UDim2.fromOffset(130, 34),
			TextSize = 15,
			ZIndex = 3,
		})
		make("UIStroke", {
			Color = Paper.INK,
			Thickness = 2.5,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}, b.button)
		b.set(lesson.button, "brass")
		okay = b.button
	end
	local face = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 2, 0.5, -4),
		Size = UDim2.fromOffset(FACE, FACE),
		BackgroundTransparency = 1,
		ZIndex = 5,
	}, holder)
	-- (his model reaches the screen a moment after you do: services/Night/curator)
	ReplicatedStorage:WaitForChild("StorkAssets", 5)
	Paper.storkHead(face)

	local result: string? = nil
	local shut = function()
		result = result or "pressed"
	end
	if not lesson.within then
		Windows.opened("Guide", shut)
	end
	-- (a controller: on GOT IT, or on the lit button itself)
	local lit: Instance = okay or target
	Focus.add({ lit }, {
		back = shut,
		when = function()
			return gui.Parent ~= nil and result == nil
		end,
	})
	if okay then
		okay.Activated:Connect(function()
			UiSound.play(UiSound.CLICK, 1)
			result = "pressed"
		end)
	end
	-- (in a window, one stray tap beside the thing only makes the ring jump; a second closes it)
	local strays = 0
	for _, sheet in sheets do
		(sheet :: TextButton).Activated:Connect(function()
			strays += 1
			if lesson.within and strays < 2 then
				ringLine.Thickness = 9
				TweenService:Create(ringLine, TweenInfo.new(0.5), { Thickness = 3 }):Play()
				return
			end
			result = result or "closed"
		end)
	end
	-- in: the grey fades up, the ring and the card come in, his words type out
	local born = os.clock()
	local drop = Instance.new("NumberValue")
	drop.Value = -16
	-- (pressed through the hole: that's the answer)
	local function answered(o: GuiObject)
		if o:IsA("GuiButton") then
			(o :: GuiButton).Activated:Once(function()
				result = result or "pressed"
			end)
		end
	end
	answered(target)
	local function place()
		if not target:IsDescendantOf(player) then
			local again = lesson.find()
			if again == nil then
				return
			end
			target = again
			answered(target)
		end
		local at, size = rectOf(target, gui)
		local whole = gui.AbsoluteSize + Vector2.new(OVER * 2, OVER * 2)
		local x0, y0, x1, y1 = at.X, at.Y, at.X + size.X, at.Y + size.Y
		-- (from OVER past the top left, so the grey covers the top bar and the screen's edges)
		sheets[1].Position, sheets[1].Size =
			UDim2.fromOffset(-OVER, -OVER), UDim2.fromOffset(whole.X, y0 + OVER)
		sheets[2].Position, sheets[2].Size =
			UDim2.fromOffset(-OVER, y1), UDim2.fromOffset(whole.X, math.max(0, whole.Y - y1))
		sheets[3].Position, sheets[3].Size =
			UDim2.fromOffset(-OVER, y0), UDim2.fromOffset(x0 + OVER, size.Y)
		sheets[4].Position, sheets[4].Size =
			UDim2.fromOffset(x1, y0), UDim2.fromOffset(math.max(0, whole.X - x1), size.Y)
		-- breathing, so the eye goes to it
		local breath = 1 + 0.06 * math.sin((os.clock() - born) * 5)
		ring.Position = UDim2.fromOffset(x0 + size.X / 2, y0 + size.Y / 2)
		ring.Size = UDim2.fromOffset(size.X * breath, size.Y * breath)
		-- the note under it (its title pokes up over its top edge), dropping in; over it when it
		-- wouldn't fit under (PREDICT is at the screen's foot), and slid along towards it, kept on
		-- the screen
		local note = holder.AbsoluteSize
		local screen = gui.AbsoluteSize
		local y = y1 + 26
		if y + note.Y > screen.Y - 8 then
			y = y0 - note.Y - 16
		end
		-- (the curator's face pokes out past its left edge)
		local lo = note.X / 2 + FACE * 0.5 + 12
		local x = math.clamp(x0 + size.X / 2, lo, math.max(lo, screen.X - note.X / 2 - 12))
		holder.Position = UDim2.fromOffset(x, y + drop.Value)
	end
	place()
	local follow = RunService.RenderStepped:Connect(place)
	for _, sheet in sheets do
		TweenService:Create(sheet, TweenInfo.new(0.35), { BackgroundTransparency = DIM }):Play()
	end
	TweenService:Create(ringLine, TweenInfo.new(0.35), { Transparency = 0 }):Play()
	task.wait(0.25)
	holder.Visible = true
	TweenService:Create(drop, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Value = 0 }):Play()
	task.spawn(function()
		-- typed out at 45 letters a second, by the clock (a frame a letter crawled at low frame
		-- rates), his voice sparingly (StorkTalk.voice)
		words.MaxVisibleGraphemes = 0
		local chars = StorkTalk.chars(words.ContentText)
		local say = StorkTalk.voice(0.8)
		local n = #chars
		local start = os.clock()
		local shown = 0
		while shown < n and result == nil do
			local now = math.min(n, math.floor((os.clock() - start) * 45))
			for i = shown + 1, now do
				say(chars[i], start + i / 45)
			end
			if now > shown then
				shown = now
				words.MaxVisibleGraphemes = shown
			end
			RunService.RenderStepped:Wait()
		end
		words.MaxVisibleGraphemes = -1
	end)

	-- till it's answered, or it's no longer the time for it
	while result == nil do
		result = lesson.over()
		if result == nil then
			task.wait(0.1)
		end
	end

	-- out
	follow:Disconnect()
	holder.Visible = false
	for _, sheet in sheets do
		TweenService:Create(sheet, TweenInfo.new(0.25), { BackgroundTransparency = 1 }):Play()
	end
	TweenService:Create(ringLine, TweenInfo.new(0.25), { Transparency = 1 }):Play()
	task.wait(0.25)
	gui:Destroy()
	if not lesson.within then
		Windows.closed("Guide")
	end
	return result :: string
end

-- One of the tour's lessons; returns when it's done: "pressed" (the player answered it) or "moved"
-- (the tour's state changed under it).
local function show(name: string): string
	local lesson = LESSONS[name]
	local hud = player:WaitForChild("PlayerGui"):WaitForChild(lesson.gui or "RoundHud", 10)
	local target = hud and hud:FindFirstChild(lesson.target, true) :: GuiObject?
	if target == nil then
		return "moved"
	end
	-- (RoundHud shows it a frame after the state changes)
	local waited = os.clock()
	while not target.Visible and os.clock() - waited < 2 do
		RunService.RenderStepped:Wait()
	end
	if not target.Visible then
		return "moved"
	end
	local result = light({
		title = lesson.title,
		line = lesson.line,
		button = lesson.button,
		find = function()
			return target
		end,
		over = function()
			-- (pressing WATCH puts you in the tour: that's an answer too)
			if name == "on" and player:GetAttribute("InRound") == true then
				return "pressed"
			elseif lessonNow() ~= name or (name == "predict" and not calm()) then
				return "moved"
			end
			return nil
		end,
	})
	-- (taught once it's answered: one the tour cut short comes back next time)
	if result ~= "moved" then
		Net.fire("Taught", name)
		return "pressed"
	end
	return result
end

-- The light on any button (Arrival/dressing): `over` ends it ("moved"). Else "pressed" or "closed".
function Guide.point(p: {
	title: string,
	line: string,
	button: string?,
	target: () -> GuiObject?,
	over: () -> boolean,
}): string
	return light({
		title = p.title,
		line = p.line,
		button = p.button,
		find = p.target,
		over = function()
			return if p.over() then "moved" else nil
		end,
		within = true,
	})
end

-- Runs the lessons the tour calls for as you arrive (yields till they're done).
function Guide.run()
	local from = os.clock()
	while player:GetAttribute("TaughtLoaded") ~= true and os.clock() - from < 10 do
		task.wait(0.1)
	end
	-- (the moment after a tour, before everyone's back: wait for what comes next)
	from = os.clock()
	while workspace:GetAttribute("RoundState") == "Ending" and os.clock() - from < 15 do
		task.wait(0.2)
	end
	for _ = 1, 3 do
		local name = lessonNow()
		if name == nil or player:GetAttribute("Taught_" .. name) == true then
			return
		end
		if show(name) == "pressed" then
			return
		end
	end
end

-- Keeps watch for the first time you float as a ghost (late or killed), and shows PREDICT once.
function Guide.watchGhost()
	task.spawn(function()
		while player:GetAttribute("Taught_predict") ~= true do
			if
				player:GetAttribute("TaughtLoaded") == true
				and player:GetAttribute("Arriving") ~= true
				and lessonNow() == "predict"
				and calm()
				and not player.PlayerGui:FindFirstChild("ArrivalGuide")
			then
				-- (a beat to see where you are first)
				task.wait(2.5)
				if lessonNow() == "predict" and calm() then
					show("predict")
				end
			end
			task.wait(0.5)
		end
	end)
end

return Guide
