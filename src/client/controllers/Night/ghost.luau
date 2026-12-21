--!strict
-- Night/ghost  (client)  Skullduggery
--
-- THE DEAD ON THIS SCREEN (services/Night/ghosts makes a dead player's body their ghost). Rebuilt
-- 2026-12-06 night (the user: "When someone is a ghost, bro, we need to work. I don't know if we
-- make a ghost model or we just float above"; the bets should look like their Society of Suspects
-- screenshots):
--   * A GHOST: glowing pale-blue bones, faded clothes, a wisp of mist under it, its name over it.
--     Ghosts are seen only by ghosts (to the living they and their mist are gone); your own is
--     fainter on your screen, so it never blocks the view.
--   * IT FLIES FREE (2026-12-06: "allow me to float high as well... up to the roof or down. Like I
--     just have free flight roaming"): it starts over the guests' heads (Config.Ghost.hover) and
--     goes where the camera looks: forward while looking up climbs, looking down sinks. Space
--     rises and Shift (or Ctrl, C) sinks on a keyboard, said under PREDICT; on a phone the jump
--     button rises and a DOWN button beside it sinks (the user, 2026-12-10: "space takes you up...
--     but you can get stuck on the roofs... an appropriate down button"). Held down sinks through
--     roofs and ceilings to the floor under them. Through walls
--     and all (the walls fade instead of the camera jumping in), never under the floor nor more
--     than Config.Ghost.ceiling over it. Held still, it bobs gently.
--   * IT LOOKS LIKE A GHOST: not standing to attention but floating, limp (same day: "ghosts
--     should look like they're floating ghosts, not just like standing straight"): head bowed a
--     little, arms hanging forward, legs trailing back, all swaying slowly. Each screen poses
--     every ghost it shows (the pose is the joints' Transform, which the mirror copies too).
--   * FOLLOW A PLAYER (bottom middle, < and >, or Q and E): watch a guest from behind them, or
--     float free.
--   * PREDICT (B, or the button): who dies next (each room, until the lights go out) and, once a
--     tour, who the murderer is. A WINDOW OF PAPER like the end-of-tour slip (Paper.window: a
--     shadow, a hairline, a torn foot, the question in ransom letters across its top edge; the
--     user, 2026-12-10: "make it the paper, like the other ones we have. Right now it's just a
--     square"): the payout on an ink well, two paper tabs, everyone still alive on a white slip
--     with their skull on their bone colour, YOUR PICK in red, how many ghosts called each one,
--     CLOSED over the lineup when it's shut.
--     HOW IT PLAYS (the user, 2026-12-10: "it opens... when it's at night. It's just weird. So
--     figure out its functionality and have it work in a way that is enjoyable"):
--       - it never opens by itself. The curator's note points at PREDICT (Arrival/guide) only
--         after the first murder you watch as a ghost, at the next calm moment (the user: "only
--         pop up the predict prompt after the first murder they see");
--       - while a call is open and you haven't made one, the button breathes;
--       - the lights go: the window gets out of the way, and your pick is outlined red, so you
--         watch the dark to see if you called it (ghosts see in the dark);
--       - the lights come on: YOU CALLED IT! in green, or MISSED! in red with who it was, at once;
--       - your record sits under the button (CALLED 2 OF 3), and the lineup shows how many ghosts
--         called each guest (services/Night/ghosts "betCrowd"), a game the ghosts play together.
--     Right calls pay doubloons at the end.
--   * You're a ghost the moment your player's "Ghost" is set, however you died: the badge says
--     GHOST and the vote's aim never opens.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.config.Night)
local Device = require(ReplicatedStorage.Shared.util.Device)
local Layout = require(ReplicatedStorage.Shared.config.MuseumLayout)
local Net = require(ReplicatedStorage.Shared.net)
local UiFont = require(ReplicatedStorage.Shared.util.UiFont)
local Gal = require(script.Parent.gallery)
local Paper = require(script.Parent.paper)
local TweenService = game:GetService("TweenService")
local S = require(script.Parent.state)
local Cursor = require(script.Parent.Parent.Parent.ui.Cursor)

local Ghost = {}

local player = Players.LocalPlayer
local G = Config.Ghost
local PALE = Color3.fromHex(G.colour)
local LABEL = Gal.BONE_DIM
local OWN_FADE = 0.55 -- your own ghost, on your screen
local OTHER_FADE = 0.2 -- another ghost, on a ghost's screen
local TILE_W, TILE_H = 84, 112
local PANEL_W = 640
-- the predict window's rows, px (its height is worked out from them: Paper.window isn't auto-sized)
local PAD_TOP, HEAD_H, TABS_H, NOTE_H, GAP = 30, 50, 40, 20, 12
local PER_ROW = (PANEL_W - 44 + 10) // (TILE_W + 10)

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

local function amGhost(): boolean
	return player:GetAttribute("Ghost") == true
end

-- the living on the tour (players and the Studio bots), in a steady order
local function living(): { Model }
	local out = {}
	for _, p in Players:GetPlayers() do
		local c = p.Character
		if c and c:GetAttribute("Ghost") ~= true and p:GetAttribute("InRound") == true then
			table.insert(out, c)
		end
	end
	local bots = workspace:FindFirstChild("NightBots")
	for _, b in (bots and bots:GetChildren() or {}) :: { Instance } do
		if b:IsA("Model") and b:GetAttribute("Ghost") ~= true then
			table.insert(out, b)
		end
	end
	table.sort(out, function(a, b)
		return a.Name < b.Name
	end)
	return out
end

local function nameOf(m: Model): string
	local p = Players:GetPlayerFromCharacter(m)
	return if p then p.DisplayName else m.Name
end

-- a plate in the museum-after-dark look (Night/gallery): a dark panel, no outline
local function plate(class: string, parent: Instance, props: { [string]: any }): any
	local f = make(class, {
		BackgroundColor3 = Gal.NIGHT,
		BackgroundTransparency = 0.04,
		BorderSizePixel = 0,
	}, parent)
	for k, v in props do
		(f :: any)[k] = v
	end
	Gal.corner(f, 8)
	return f
end

local function words(parent: Instance, props: { [string]: any }): TextLabel
	local l = make("TextLabel", {
		BackgroundTransparency = 1,
		FontFace = Gal.LABEL_BOLD,
		TextColor3 = Gal.BONE,
		TextSize = 20,
	}, parent)
	for k, v in props do
		(l :: any)[k] = v
	end
	return l
end

function Ghost.start()
	local gui = make("ScreenGui", {
		Name = "Ghost",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 9,
	}, player:WaitForChild("PlayerGui"))

	-- you're a ghost the moment the server says so, however you died
	player:GetAttributeChangedSignal("Ghost"):Connect(function()
		if amGhost() and S.role ~= nil and not S.out then
			S.out = true
			S.fire("out")
		end
	end)

	------------------------------------------------------------------ the look
	local marks: { [Model]: Highlight } = {}
	local tags: { [Model]: BillboardGui } = {}
	local watching: Model? = nil -- the guest this ghost follows (the follow bar), else nil
	local faded: { [Model]: { fade: number, at: number } } = {}
	local function look(m: Model)
		local ghost = m:GetAttribute("Ghost") == true
		local seeIt = amGhost()
		-- your own ghost is out of the way while you follow someone (it sat in front of the camera)
		local ownAway = m == player.Character and watching ~= nil
		local fade = if not ghost
			then 0
			elseif not seeIt or ownAway then 1
			elseif m == player.Character then OWN_FADE
			else OTHER_FADE
		-- (a living body is left alone unless it was faded: first person and the outlines' far
		-- check have their own say on it)
		local was = faded[m]
		local now = os.clock()
		if not ghost and (was == nil or was.fade == 0) then
			faded[m] = { fade = 0, at = now }
		elseif was == nil or was.fade ~= fade or now - was.at > 1 then
			faded[m] = { fade = fade, at = now }
			for _, d in m:GetDescendants() do
				if d:IsA("BasePart") or d:IsA("Decal") then
					if (d :: any).LocalTransparencyModifier ~= fade then
						(d :: any).LocalTransparencyModifier = fade
					end
				elseif d:IsA("ParticleEmitter") and d.Name == "GhostMist" then
					d.Enabled = ghost and seeIt and not ownAway
				end
			end
		end
		-- another ghost: a soft glow round it and its name over it
		local other = ghost and seeIt and m ~= player.Character
		local h = marks[m]
		if other and h == nil then
			marks[m] = make("Highlight", {
				FillColor = PALE,
				FillTransparency = 0.8,
				OutlineColor = PALE,
				OutlineTransparency = 0.25,
				DepthMode = Enum.HighlightDepthMode.Occluded,
				Adornee = m,
			}, gui)
		elseif not other and h then
			h:Destroy()
			marks[m] = nil
		end
		local tag = tags[m]
		if other and tag == nil then
			local b = make("BillboardGui", {
				Name = "GhostName",
				Size = UDim2.fromOffset(220, 26),
				StudsOffsetWorldSpace = Vector3.new(0, 4.2, 0),
				MaxDistance = 140,
				LightInfluence = 0,
				Adornee = m:FindFirstChild("Head") or m.PrimaryPart,
			}, gui)
			words(b, {
				Size = UDim2.fromScale(1, 1),
				FontFace = UiFont.HEAVY,
				TextSize = 16,
				TextColor3 = colourOf(m:GetAttribute("BoneColour")),
				TextStrokeColor3 = Color3.new(0, 0, 0),
				TextStrokeTransparency = 0.2,
				Text = string.upper(nameOf(m)),
			})
			tags[m] = b :: BillboardGui
		elseif not other and tag then
			tag:Destroy()
			tags[m] = nil
		end
	end

	------------------------------------------------------------------ FOLLOW A PLAYER
	-- the dock, bottom middle: the PREDICT panel over the follow bar
	local dock = make("Frame", {
		Name = "Dock",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -14),
		Size = UDim2.fromOffset(PANEL_W, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Visible = false,
	}, gui)
	make("UIListLayout", {
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, 10),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, dock)
	local dockScale = S.fit(dock)
	local follow = make("Frame", {
		Name = "Follow",
		LayoutOrder = 2,
		Size = UDim2.fromOffset(440, 54),
		BackgroundTransparency = 1,
	}, dock)
	local touch = Device.prefersTouch()
	local function arrow(x: number, label: string, key: string): TextButton
		local b = plate("TextButton", follow, {
			AnchorPoint = Vector2.new(x, 0),
			Position = UDim2.fromScale(x, 0),
			Size = UDim2.fromOffset(62, 54),
			FontFace = Gal.LABEL_BOLD,
			TextSize = 28,
			TextColor3 = Gal.BRASS,
			Text = label,
			AutoButtonColor = true,
		})
		if not touch then
			words(b, {
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 1, -2),
				Size = UDim2.fromOffset(40, 12),
				TextSize = 11,
				TextColor3 = LABEL,
				Text = key,
			})
		end
		return b
	end
	local prev = arrow(0, "<", "Q")
	local nxt = arrow(1, ">", "E")
	local followPlate = plate("Frame", follow, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.new(1, -140, 1, 0),
	})
	local followTop = words(followPlate, {
		Position = UDim2.fromOffset(0, 6),
		Size = UDim2.new(1, 0, 0, 14),
		TextSize = 12,
		TextColor3 = Gal.BRASS,
	})
	local followName = words(followPlate, {
		Position = UDim2.fromOffset(8, 21),
		Size = UDim2.new(1, -16, 0, 28),
		TextSize = 24,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})

	local function subjectOf(m: Model?): Instance?
		local c = m or player.Character
		if c == nil then
			return nil
		end
		return c:FindFirstChildOfClass("Humanoid") or c:FindFirstChild("Head")
	end
	local function setWatch(m: Model?)
		watching = m
		local cam = workspace.CurrentCamera
		local subject = subjectOf(m)
		if cam and subject then
			cam.CameraSubject = subject
		end
		if m then
			followTop.Text = "WATCHING"
			followName.Text = string.upper(nameOf(m))
			followName.TextColor3 = Gal.BONE
		else
			followTop.Text = "FOLLOW A PLAYER"
			followName.Text = "FLOATING FREE"
			followName.TextColor3 = PALE
		end
	end
	setWatch(nil)
	local function cycle(step: number)
		local list = living()
		local at = 0
		for i, m in list do
			if m == watching then
				at = i
			end
		end
		-- 0 is floating free, then each guest in turn
		local n = (at + step) % (#list + 1)
		setWatch(if n == 0 then nil else list[n])
	end
	prev.Activated:Connect(function()
		cycle(-1)
	end)
	nxt.Activated:Connect(function()
		cycle(1)
	end)

	------------------------------------------------------------------ PREDICT
	local rebuildPanel: () -> ()
	-- A LINEUP in the museum-after-dark look (Night/gallery; a tilted corkboard of polaroids until
	-- 2026-12-07, "the UI for the predictions... looks AI"): a dark window, the question in the
	-- plaque serif, the payout in a brass well, tabs, and everyone still alive in a row of lit
	-- frames, your pick lit red. Nothing in it tilts (a tilted word is a fuzzy word).
	-- (its height is set to fit the lineup: Paper.window's shadow is sized to it)
	local panel, sheet = Paper.window(dock, {
		Name = "Predict",
		LayoutOrder = 1,
		Size = UDim2.fromOffset(PANEL_W, 300),
		Visible = false,
	}, PANEL_W)
	-- the question in ransom letters across the top edge
	local banner = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 2),
		Size = UDim2.new(1, -40, 0, 40),
		BackgroundTransparency = 1,
		ZIndex = 3,
	}, sheet)
	local question = Paper.ransom(banner, 38, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
	})
	local body = make("Frame", {
		Name = "Body",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 2,
	}, sheet)
	make("UIPadding", {
		PaddingTop = UDim.new(0, PAD_TOP),
		PaddingBottom = UDim.new(0, 20),
		PaddingLeft = UDim.new(0, 22),
		PaddingRight = UDim.new(0, 22),
	}, body)
	make(
		"UIListLayout",
		{ Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder },
		body
	)
	-- the head: what the wager is on the left, the payout on the right
	local head = make("Frame", {
		LayoutOrder = 1,
		Size = UDim2.new(1, 0, 0, HEAD_H),
		BackgroundTransparency = 1,
	}, body)
	local kicker = Gal.label(head, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0, 0.3),
		Size = UDim2.fromOffset(360, 18),
		FontFace = Paper.LABEL,
		TextSize = 17,
		TextColor3 = Paper.BLOOD,
		Text = "A GHOST'S WAGER",
	})
	local record = Gal.label(head, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0, 0.72),
		Size = UDim2.fromOffset(360, 18),
		FontFace = Paper.TYPE,
		TextSize = 15,
		TextColor3 = Paper.FADED,
	})
	local well = make("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(1, 0.5),
		Size = UDim2.fromOffset(170, 50),
		BackgroundColor3 = Paper.INK,
		BorderSizePixel = 0,
	}, head)
	Gal.corner(well, 8)
	Gal.coin(well, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 10, 0.5, 0),
		Size = UDim2.fromOffset(30, 30),
	})
	local pays = Gal.label(well, {
		Position = UDim2.fromOffset(46, 4),
		Size = UDim2.new(1, -54, 0, 26),
		FontFace = Paper.LABEL,
		TextSize = 24,
		TextColor3 = Color3.fromHex("#F2C94C"),
	})
	local odds = Gal.label(well, {
		Position = UDim2.fromOffset(46, 28),
		Size = UDim2.new(1, -54, 0, 16),
		TextSize = 13,
		TextColor3 = Paper.PAPER,
	})
	local tab = "victim"
	local TAB_NAMES = { victim = "NEXT VICTIM", murderer = "THE MURDERER" }
	-- the two tabs, the shop's paper tabs: the open one filled (NEXT VICTIM red, THE MURDERER ink),
	-- the other paper with an ink edge
	local tabRow = make("Frame", {
		LayoutOrder = 2,
		Size = UDim2.new(1, 0, 0, 40),
		BackgroundTransparency = 1,
	}, body)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 10),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, tabRow)
	local tabButtons: { [string]: TextButton } = {}
	local TAB_FILL = { ["NEXT VICTIM"] = Paper.BLOOD, ["THE MURDERER"] = Paper.INK }
	for k, name in { "NEXT VICTIM", "THE MURDERER" } do
		local b = make("TextButton", {
			LayoutOrder = k,
			Size = UDim2.fromOffset(200, 40),
			BackgroundColor3 = Paper.PAPER,
			BorderSizePixel = 0,
			AutoButtonColor = true,
			FontFace = Paper.LABEL,
			TextSize = 19,
			TextColor3 = Paper.INK,
			Text = name,
		}, tabRow)
		Gal.corner(b, 6)
		make("UIStroke", {
			Color = Paper.INK,
			Thickness = 2,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}, b)
		b.Activated:Connect(function()
			local want = if name == "NEXT VICTIM" then "victim" else "murderer"
			if tab ~= want then
				tab = want
				rebuildPanel()
			end
		end)
		tabButtons[name] = b
	end
	local function markTab(open: string)
		for name, b in tabButtons do
			local on = name == open
			b.BackgroundColor3 = if on then TAB_FILL[name] else Paper.PAPER
			b.TextColor3 = if on then Paper.WHITE else Paper.INK
		end
	end
	make("Frame", {
		LayoutOrder = 3,
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = Paper.INK,
		BackgroundTransparency = 0.7,
		BorderSizePixel = 0,
	}, body)
	local note = Gal.text(body, {
		LayoutOrder = 4,
		Size = UDim2.new(1, 0, 0, 20),
		FontFace = Paper.TYPE,
		TextSize = 15,
		TextColor3 = Paper.FADED,
	})
	-- the lineup, and CLOSED over it while you can't pick
	local lineup = make("Frame", {
		LayoutOrder = 5,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
	}, body)
	local grid = make("Frame", {
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
	}, lineup)
	make("UIGridLayout", {
		CellSize = UDim2.fromOffset(TILE_W, TILE_H),
		CellPadding = UDim2.fromOffset(10, 10),
		HorizontalAlignment = Enum.HorizontalAlignment.Left,
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, grid)
	local closed = make("Frame", {
		Name = "Closed",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Paper.PAPER,
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
		ZIndex = 5,
		Visible = false,
	}, lineup)
	Gal.corner(closed, 8)
	local closedWord = Gal.label(closed, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(260, 44),
		BackgroundColor3 = Gal.BLOOD,
		BackgroundTransparency = 0,
		FontFace = Gal.LABEL_BOLD,
		TextSize = 22,
		TextColor3 = Gal.BONE,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = "CLOSED  ·  OPENS NEXT ROOM",
		ZIndex = 6,
	})
	Gal.corner(closedWord, 6)

	-- the PREDICT button: brass, bottom left on a computer, on a phone up the left side, clear of
	-- the stick
	local predict = make("TextButton", {
		Name = "PredictButton",
		AnchorPoint = if touch then Vector2.new(0, 0.5) else Vector2.new(0, 1),
		Position = if touch then UDim2.new(0, 16, 0.42, 0) else UDim2.new(0, 16, 1, -16),
		Size = UDim2.fromOffset(if touch then 150 else 190, 50),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		FontFace = Gal.LABEL_BOLD,
		TextSize = 22,
		TextColor3 = Gal.NIGHT,
		Text = if touch then "PREDICT" else "PREDICT  [B]",
		AutoButtonColor = true,
		Visible = false,
	}, gui)
	Gal.corner(predict, 8)
	local predictFill = make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(Gal.BRASS_HI, Gal.BRASS),
	}, predict)
	local predictEdge = make("UIStroke", {
		Color = Paper.INK,
		Thickness = 2.5,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, predict)
	S.fit(predict)

	local myVictim: Model? = nil
	local myMurderer: Model? = nil
	local stamped: { [string]: Model? } = {} -- the pick each tab last stamped down
	-- how many ghosts called each guest (services/Night/ghosts "betCrowd")
	local crowd: { [Model]: number } = {}
	-- your record of victim calls this tour
	local called, calls = 0, 0
	-- under the button: your record
	local tally = words(gui, {
		Name = "PredictTally",
		AnchorPoint = Vector2.new(0, 0),
		Size = UDim2.fromOffset(200, 16),
		TextSize = 14,
		TextColor3 = Color3.new(1, 1, 1),
		TextStrokeColor3 = Color3.new(0, 0, 0),
		TextStrokeTransparency = 0.3,
		TextXAlignment = Enum.TextXAlignment.Left,
		Visible = false,
	})
	local predictPulse = make("UIScale", {}, predict)
	-- your pick, outlined red while the lights are out (ghosts see in the dark)
	local pickMark = make("Highlight", {
		Name = "MyPick",
		FillColor = Paper.BLOOD,
		FillTransparency = 0.75,
		OutlineColor = Color3.fromHex("#FF4A55"),
		OutlineTransparency = 0,
		DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
		Enabled = false,
	}, gui)

	-- YOU CALLED IT! (the user, 2026-12-08: "if I guess the correct murderer, I should see like a
	-- bet won sign that slaps on in green on top of the predict... I was right on one of my
	-- predictions or both"): a green stamp slapped down over the PREDICT button, big then
	-- settling, with what it pays, then gone
	local stamp = make("Frame", {
		Name = "CalledIt",
		AnchorPoint = Vector2.new(0.5, 1),
		Size = UDim2.fromOffset(260, 76),
		BackgroundColor3 = Paper.GREEN,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 20,
	}, gui)
	Gal.corner(stamp, 6)
	make("UIStroke", {
		Color = Paper.INK,
		Thickness = 3,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, stamp)
	local stampScale = make("UIScale", {}, stamp)
	local stampWord = Gal.label(stamp, {
		Position = UDim2.fromOffset(0, 6),
		Size = UDim2.new(1, 0, 0, 38),
		FontFace = Paper.LABEL,
		TextSize = 34,
		TextColor3 = Paper.WHITE,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = "YOU CALLED IT!",
		ZIndex = 21,
	})
	make("UIStroke", { Color = Paper.INK, Thickness = 2 }, stampWord)
	local stampLine = Gal.label(stamp, {
		Position = UDim2.fromOffset(0, 44),
		Size = UDim2.new(1, 0, 0, 22),
		FontFace = Paper.LABEL,
		TextSize = 17,
		TextColor3 = Paper.WHITE,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 21,
	})
	local stampAt = 0
	local function calledIt(kind: string, name: string?, right: boolean)
		stampAt += 1
		local mine = stampAt
		local worth = if kind == "murderer" then Config.Pay.betMurderer else Config.Pay.betVictim
		stamp.BackgroundColor3 = if right then Paper.GREEN else Paper.BLOOD
		stampWord.Text = if right then "YOU CALLED IT!" else "MISSED!"
		stampLine.Text = if right
			then string.format(
				"%s  ·  +%d AT THE END",
				if kind == "murderer" then "THE MURDERER" else string.upper(name or "THE VICTIM"),
				worth
			)
			else string.format("IT WAS %s", string.upper(name or "SOMEONE ELSE"))
		-- (over the PREDICT button, wherever it sits)
		local at = predict.AbsolutePosition - gui.AbsolutePosition
		stamp.Position =
			UDim2.fromOffset(math.max(140, at.X + predict.AbsoluteSize.X / 2), at.Y - 10)
		stamp.Visible = true
		stampScale.Scale = 2.4 * S.scale()
		TweenService:Create(
			stampScale,
			TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Scale = S.scale() }
		):Play()
		local thud = Instance.new("Sound")
		thud.SoundId = "rbxassetid://134410911353980"
		thud.PlaybackSpeed = if right then 0.5 else 0.38
		thud.Volume = 1.4
		thud.Parent = gui
		thud:Play()
		game:GetService("Debris"):AddItem(thud, 2)
		task.delay(3.2, function()
			if stampAt == mine then
				stamp.Visible = false
			end
		end)
	end

	-- from WATCH YOUR BACK till the body's shown: no betting (setPanel)
	local DARK = { flicker = true, blackout = true, body = true }
	-- the dock no taller than the room under the top bar (a short window drew the panel's banner
	-- under it: seen in Studio 2026-12-10, 481 GUI units tall)
	local TOP_ROOM = 75 -- GUI units kept clear at the top (RoundHud's bar)
	local function fitDock()
		local tall = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize.Y or 864
		local need = follow.Size.Y.Offset + 14
		if panel.Visible then
			need += panel.Size.Y.Offset + 10
		end
		dockScale.Scale = math.min(S.scale(), (tall - TOP_ROOM) / need)
	end
	S.changed:Connect(function(what: string)
		if what == "layout" then
			fitDock()
		end
	end)
	rebuildPanel = function()
		for _, c in grid:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		markTab(TAB_NAMES[tab])
		local list = living()
		local stage = workspace:GetAttribute("NightStage")
		local open: boolean
		local picked: Model?
		-- (a new room's pick is stamped down again)
		if myVictim == nil then
			stamped.victim = nil
		end
		if tab == "victim" then
			open = stage == "travel" or stage == "settle" or stage == "flicker"
			picked = myVictim
			question.set("WHO DIES NEXT?", "bright")
			kicker.Text = "A GHOST'S WAGER  ·  EVERY ROOM"
			pays.Text = string.format("+%d", Config.Pay.betVictim)
			odds.Text = string.format("1 IN %d", math.max(#list - 1, 1))
			note.Text = if picked and open
				then "Picked. You can change it until the lights go out."
				elseif open then "Pick before the lights go out."
				else "Opens again in the next room."
		else
			open = myMurderer == nil
			picked = myMurderer
			question.set("WHO DID IT?", "red")
			kicker.Text = "A GHOST'S WAGER  ·  ONCE A TOUR"
			pays.Text = string.format("+%d", Config.Pay.betMurderer)
			odds.Text = string.format("1 IN %d", math.max(#list, 1))
			note.Text = if picked
				then "Your one guess is in. Paid at the end if you're right."
				else "One guess a tour. Choose carefully."
		end
		record.Text = if calls > 0
			then string.format("You've called %d of %d so far.", called, calls)
			else "Watch the dark: see if you call it."
		closed.Visible = not open and tab == "victim"
		local rows = math.max(1, math.ceil(#list / PER_ROW))
		panel.Size = UDim2.fromOffset(
			PANEL_W,
			PAD_TOP + HEAD_H + TABS_H + 1 + NOTE_H + GAP * 4 + rows * TILE_H + (rows - 1) * 10 + 20
		)
		fitDock()
		for k, m in list do
			local you = m == picked
			local lit = open or you
			local tint = colourOf(m:GetAttribute("BoneColour"))
			-- a lit frame: the face over the guest's bone colour, the name under it
			local tile = make("TextButton", {
				LayoutOrder = k,
				BackgroundColor3 = if you then Paper.BLOOD else Paper.WHITE,
				BorderSizePixel = 0,
				AutoButtonColor = open,
				Text = "",
			}, grid)
			Gal.corner(tile, 6)
			make("UIStroke", {
				Color = Paper.INK,
				Thickness = if you then 2.5 else 1.5,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}, tile)
			local shot = make("Frame", {
				Position = UDim2.fromOffset(5, 5),
				Size = UDim2.fromOffset(TILE_W - 10, TILE_W - 10),
				BackgroundColor3 = Color3.fromHex("#0F0B09"),
				BorderSizePixel = 0,
				ClipsDescendants = true,
			}, tile)
			Gal.corner(shot, 6)
			-- (their colour as the case's light, rising from the foot)
			local glow = make("Frame", {
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = tint,
				BorderSizePixel = 0,
			}, shot)
			make("UIGradient", {
				Rotation = -90,
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, if lit then 0.1 else 0.6),
					NumberSequenceKeypoint.new(1, if lit then 0.75 else 0.95),
				}),
			}, glow)
			if m:FindFirstChild("Head") then
				Paper.portrait(shot, m, lit)
			else
				words(shot, {
					Size = UDim2.fromScale(1, 1),
					FontFace = Gal.TITLE,
					TextSize = 32,
					TextColor3 = if lit then Gal.BONE else LABEL,
					Text = string.upper(string.sub(nameOf(m), 1, 1)),
					ZIndex = 2,
				})
			end
			words(tile, {
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 1, -6),
				Size = UDim2.new(1, -8, 0, 28),
				FontFace = Paper.LABEL,
				TextSize = 15,
				TextColor3 = if you then Paper.WHITE elseif lit then Paper.INK else Paper.FADED,
				TextTruncate = Enum.TextTruncate.AtEnd,
				Text = string.upper(nameOf(m)),
			})
			local many = if tab == "victim" then crowd[m] or 0 else 0
			if many > 0 then
				Gal.label(tile, {
					AnchorPoint = Vector2.new(1, 0),
					Position = UDim2.new(1, -2, 0, TILE_W - 26),
					Size = UDim2.fromOffset(0, 18),
					AutomaticSize = Enum.AutomaticSize.X,
					BackgroundColor3 = Color3.fromHex(G.edge),
					BackgroundTransparency = 0,
					FontFace = Gal.LABEL_BOLD,
					TextSize = 12,
					TextColor3 = Paper.WHITE,
					TextXAlignment = Enum.TextXAlignment.Center,
					Text = string.format(" %d GHOST%s ", many, if many == 1 then "" else "S"),
					ZIndex = 3,
				})
			end
			if you then
				-- YOUR PICK stamped slantwise across the photo (slammed down the first time)
				local mark = Paper.stamp(tile, "YOUR PICK", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromOffset(TILE_W / 2, TILE_W / 2),
					-- (big enough to run off the tile's edges)
					Size = UDim2.fromOffset(0, 34),
					Rotation = -18,
					ZIndex = 4,
				})
				mark.BackgroundColor3 = Paper.WHITE
				mark.BackgroundTransparency = 0.12
				for _, d in mark:GetDescendants() do
					if d:IsA("GuiObject") then
						d.ZIndex = 4
					end
				end
				if stamped[tab] ~= m then
					stamped[tab] = m
					Paper.slam(mark)
				end
			end
			if open then
				local kind = tab
				tile.Activated:Connect(function()
					Net.fire("NightBet", kind, m)
				end)
			end
		end
	end
	local rebuild = rebuildPanel

	local function setPanel(on: boolean)
		-- (not in the dark: from WATCH YOUR BACK till the body's shown you watch, not bet; the
		-- user, 2026-12-10, of it opening on "watch your back": "It's just weird")
		if on and DARK[workspace:GetAttribute("NightStage") :: any] then
			on = false
		end
		panel.Visible = on
		fitDock()
		-- (open: the button pressed in, a bone ring round it)
		predictEdge.Thickness = if on then 4 else 2.5
		predictFill.Color = if on
			then ColorSequence.new(Gal.BRASS, Gal.BRASS_LO)
			else ColorSequence.new(Gal.BRASS_HI, Gal.BRASS)
		Cursor.need("GhostBets", on)
		if on then
			rebuild()
		end
	end
	predict.Activated:Connect(function()
		setPanel(not panel.Visible)
	end)
	-- (not refused when "processed": Q and E are also bound to old actions that may claim them;
	-- only typing in a box, the chat, is left alone)
	UserInputService.InputBegan:Connect(function(io)
		if
			UserInputService:GetFocusedTextBox() ~= nil
			or not amGhost()
			or workspace:GetAttribute("NightPhase") ~= "Night"
		then
			return
		end
		if io.KeyCode == Enum.KeyCode.B then
			setPanel(not panel.Visible)
		elseif io.KeyCode == Enum.KeyCode.Q then
			cycle(-1)
		elseif io.KeyCode == Enum.KeyCode.E then
			cycle(1)
		end
	end)
	local function refresh()
		if panel.Visible then
			rebuild()
		end
	end
	workspace:GetAttributeChangedSignal("NightStage"):Connect(function()
		local stage = workspace:GetAttribute("NightStage")
		-- the body shot ("<NAME> IS DEAD") is for everyone, ghosts too, and in the dark you watch
		-- your pick: the panel gets out of the way of both
		if DARK[stage :: any] and panel.Visible then
			setPanel(false)
		end
		-- SHUT IN THE DARK, AND SAYS SO (2026-12-21: pressed in the dark it did nothing, and the
		-- playtest took it for broken)
		local shut = DARK[stage :: any] == true
		predict.Text = if shut
			then "AFTER THE LIGHTS"
			elseif touch then "PREDICT"
			else "PREDICT  [B]"
		predict.TextSize = if shut then 17 else 22
		-- GHOSTS FOLLOW THE RING in the vote (2026-12-21, the user agreeing to the playtest's
		-- "auto-follow the ring"): floating free when it starts, you watch a guest in it
		if stage == "vote" and watching == nil and amGhost() then
			local list = living()
			if #list > 0 then
				setWatch(list[1])
			end
		end
		refresh()
	end)
	workspace:GetAttributeChangedSignal("NightLiving"):Connect(refresh)
	S.changed:Connect(function(what: string, kind: any, data: any)
		if what == "event" and type(data) == "table" then
			if kind == "betRight" or kind == "betWrong" then
				local right = kind == "betRight"
				if data.kind == "victim" then
					calls += 1
					called += if right then 1 else 0
				end
				calledIt(tostring(data.kind), data.name, right)
				refresh()
			elseif kind == "betCrowd" then
				table.clear(crowd)
				for _, e in (if type(data.counts) == "table" then data.counts else {}) :: { any } do
					if typeof(e.who) == "Instance" and e.who:IsA("Model") then
						crowd[e.who] = tonumber(e.n) or 0
					end
				end
				refresh()
			elseif kind == "body" then
				-- THE FIRST MURDER YOU WATCH AS A GHOST: from now on the curator's note may point
				-- at PREDICT (Arrival/guide)
				-- (someone else's: not your own, the colours are one each)
				if amGhost() and S.out and data.colour ~= S.colour then
					player:SetAttribute("GhostSawKill", true)
				end
			elseif kind == "bet" then
				for _, m in living() do
					if m == data.model then
						if data.kind == "victim" then
							myVictim = m
						else
							myMurderer = m
						end
					end
				end
				refresh()
			elseif kind == "travel" then
				myVictim = nil
				refresh()
			end
		elseif what == "reset" then
			myVictim, myMurderer = nil, nil
			table.clear(crowd)
			called, calls = 0, 0
			player:SetAttribute("GhostSawKill", nil)
			setPanel(false)
		end
	end)

	------------------------------------------------------------------ flying up and down
	local upKeys = {
		[Enum.KeyCode.Space] = 1,
		[Enum.KeyCode.LeftShift] = -1,
		[Enum.KeyCode.LeftControl] = -1,
		[Enum.KeyCode.C] = -1,
	}
	local held: { [Enum.KeyCode]: boolean } = {}
	local jumpUntil = 0
	-- (the museum's roofs: a ghost stays under one, this far down from its top)
	local UNDER_ROOF = 2.5
	local roofRays = RaycastParams.new()
	roofRays.FilterType = Enum.RaycastFilterType.Include
	local lastInside: Vector3? = nil
	local downHeld = false -- the phone's DOWN button

	-- a DOWN button on a phone (by the jump button, which rises). On a computer SPACE and SHIFT, not
	-- written (the user, 2026-12-10: "Leave them there, but just remove the text")
	local downButton = plate("TextButton", gui, {
		Name = "FlyDown",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -110, 1, -24),
		Size = UDim2.fromOffset(64, 64),
		FontFace = Gal.LABEL_BOLD,
		TextSize = 16,
		TextColor3 = Gal.BRASS,
		Text = "DOWN",
		AutoButtonColor = true,
		Visible = false,
	}) :: TextButton
	Gal.corner(downButton, 32)
	downButton.InputBegan:Connect(function(io)
		if
			io.UserInputType == Enum.UserInputType.Touch
			or io.UserInputType == Enum.UserInputType.MouseButton1
		then
			downHeld = true
		end
	end)
	downButton.InputEnded:Connect(function(io)
		if
			io.UserInputType == Enum.UserInputType.Touch
			or io.UserInputType == Enum.UserInputType.MouseButton1
		then
			downHeld = false
		end
	end)
	-- (beside Roblox's jump button wherever it is on this phone)
	local function placeDown()
		local tg = player.PlayerGui:FindFirstChild("TouchGui")
		local jump = tg and tg:FindFirstChild("JumpButton", true) :: GuiObject?
		if jump and jump.AbsoluteSize.X > 0 then
			local at = jump.AbsolutePosition - gui.AbsolutePosition
			local size = math.floor(jump.AbsoluteSize.X * 0.7)
			downButton.Size = UDim2.fromOffset(size, size)
			downButton.AnchorPoint = Vector2.new(1, 0.5)
			downButton.Position = UDim2.fromOffset(at.X - 12, at.Y + jump.AbsoluteSize.Y * 0.5)
			Gal.corner(downButton, size // 2)
		end
	end
	UserInputService.InputBegan:Connect(function(io)
		if upKeys[io.KeyCode] and UserInputService:GetFocusedTextBox() == nil then
			held[io.KeyCode] = true
		end
	end)
	UserInputService.InputEnded:Connect(function(io)
		held[io.KeyCode] = nil
	end)
	-- (a phone's jump button fires this over and over while held)
	UserInputService.JumpRequest:Connect(function()
		jumpUntil = os.clock() + 0.2
	end)
	local function vertical(): number
		local v = if os.clock() < jumpUntil then 1 elseif downHeld then -1 else 0
		for k in held do
			v += upKeys[k] or 0
		end
		return math.clamp(v, -1, 1)
	end

	------------------------------------------------------------------ the floating pose
	-- each joint's turn (radians: x forward/back, z sideways), and how far it sways
	local POSE = {
		Neck = { x = -0.35, z = 0, sway = 0.08 },
		Waist = { x = -0.12, z = 0, sway = 0.05 },
		RightShoulder = { x = 0.55, z = 0.25, sway = 0.12 },
		LeftShoulder = { x = 0.55, z = -0.25, sway = 0.12 },
		RightElbow = { x = 0.45, z = 0, sway = 0.1 },
		LeftElbow = { x = 0.45, z = 0, sway = 0.1 },
		RightWrist = { x = 0.3, z = 0, sway = 0.08 },
		LeftWrist = { x = 0.3, z = 0, sway = 0.08 },
		RightHip = { x = -0.5, z = 0.06, sway = 0.1 },
		LeftHip = { x = -0.38, z = -0.06, sway = 0.1 },
		RightKnee = { x = 0.75, z = 0, sway = 0.12 },
		LeftKnee = { x = 0.6, z = 0, sway = 0.12 },
		RightAnkle = { x = -0.5, z = 0, sway = 0.08 },
		LeftAnkle = { x = -0.5, z = 0, sway = 0.08 },
	}
	local function posed(m: Model, t: number)
		local h = m:FindFirstChildOfClass("Humanoid")
		local animator = h and h:FindFirstChildOfClass("Animator")
		if animator then
			for _, track in animator:GetPlayingAnimationTracks() do
				track:Stop(0)
			end
		end
		-- each ghost sways on its own beat
		local seed = (string.len(m.Name) * 0.7) % 3
		for _, d in m:GetDescendants() do
			if d:IsA("Motor6D") then
				local p = POSE[d.Name]
				if p then
					local w = math.sin(t * 1.3 + seed + #d.Name) * p.sway
					d.Transform = CFrame.Angles(p.x + w, 0, p.z + w * 0.5)
				end
			end
		end
	end

	-- posed after the animations have run each frame (so nothing overwrites it before it's drawn)
	RunService.PreSimulation:Connect(function()
		local t = os.clock()
		for _, p in Players:GetPlayers() do
			local c = p.Character
			if c and c:GetAttribute("Ghost") == true then
				posed(c, t)
			end
		end
		local botGhosts = workspace:FindFirstChild("NightGhosts")
		for _, m in (if botGhosts then botGhosts:GetChildren() else {}) :: { Instance } do
			if m:IsA("Model") then
				posed(m, t)
			end
		end
	end)

	------------------------------------------------------------------ each frame
	local rays = RaycastParams.new()
	rays.FilterType = Enum.RaycastFilterType.Exclude
	rays.RespectCanCollide = true
	RunService.RenderStepped:Connect(function()
		local ghost = amGhost()
		local on = ghost and workspace:GetAttribute("NightPhase") == "Night"
		dock.Visible = on
		predict.Visible = on
		-- your record under the button; the button breathes while a call is open and unmade
		local stage = workspace:GetAttribute("NightStage")
		local callOpen = stage == "travel" or stage == "settle" or stage == "flicker"
		tally.Visible = on and calls > 0
		if tally.Visible then
			tally.Text = string.format("CALLED %d OF %d", called, calls)
			local at = predict.AbsolutePosition - gui.AbsolutePosition
			tally.Position = UDim2.fromOffset(at.X + 2, at.Y + predict.AbsoluteSize.Y + 4)
		end
		predictPulse.Scale = if on
				and callOpen
				and myVictim == nil
				and not panel.Visible
			then 1 + 0.05 * math.sin(os.clock() * 5)
			else 1
		local pick = myVictim
		local dark = stage == "flicker" or stage == "blackout"
		pickMark.Adornee = if pick and pick.Parent then pick else nil
		pickMark.Enabled = on and dark and pick ~= nil and pick.Parent ~= nil
		if on and touch and not downButton.Visible then
			placeDown()
		end
		downButton.Visible = on and touch
		if not downButton.Visible then
			downHeld = false
		end
		if not on and panel.Visible then
			setPanel(false)
		end
		-- (the walls fading for a ghost is the server's: Night/ghosts sets Invisicam)
		-- whoever you follow: gone or dead, you float free again
		local w = watching
		if w and (not on or w.Parent == nil or w:GetAttribute("Ghost") == true) then
			setWatch(nil)
		end
		-- everyone's look (cheap: a handful of bodies)
		for _, p in Players:GetPlayers() do
			if p.Character then
				look(p.Character)
			end
		end
		local botGhosts = workspace:FindFirstChild("NightGhosts")
		for _, m in (if botGhosts then botGhosts:GetChildren() else {}) :: { Instance } do
			if m:IsA("Model") then
				look(m)
			end
		end
		for m in faded do
			if m.Parent == nil then
				faded[m] = nil
			end
		end
		for m, h in marks do
			if m.Parent == nil then
				h:Destroy()
				marks[m] = nil
			end
		end
		for m, t in tags do
			if m.Parent == nil then
				t:Destroy()
				tags[m] = nil
			end
		end
		-- MY GHOST FLIES where you steer and look
		local c = player.Character
		if ghost and c and c:GetAttribute("Ghost") == true then
			local root = c:FindFirstChild("HumanoidRootPart") :: BasePart?
			local h = c:FindFirstChildOfClass("Humanoid")
			if root and h then
				-- the floor under it (a wall's top or a ceiling isn't one: never more than a few
				-- studs over the museum's floor level)
				local ignore: { Instance } = {}
				for _, p in Players:GetPlayers() do
					if p.Character then
						table.insert(ignore, p.Character)
					end
				end
				for _, name in { "NightBots", "NightBodies", "Curator" } do
					local f = workspace:FindFirstChild(name)
					if f then
						table.insert(ignore, f)
					end
				end
				rays.FilterDescendantsInstances = ignore
				local base = Layout.Origin.Y
				local down = workspace:Raycast(root.Position, Vector3.new(0, -400, 0), rays)
				local floorY = if down then math.min(down.Position.Y, base + 60) else base
				-- sinking: a roof or a ceiling isn't a floor, on down to the last surface under it
				-- (it rested on a roof's top and couldn't get off it)
				if vertical() < 0 and down then
					local from = down.Position
					for _ = 1, 6 do
						local next = workspace:Raycast(
							from - Vector3.new(0, 0.05, 0),
							Vector3.new(0, -400, 0),
							rays
						)
						if next == nil then
							break
						end
						from = next.Position
					end
					floorY = math.max(math.min(from.Y, floorY), base)
				end
				-- where the camera looks, in 3D: forward while looking up climbs
				local cam = workspace.CurrentCamera.CFrame
				local flatLook = cam.LookVector * Vector3.new(1, 0, 1)
				local flatRight = cam.RightVector * Vector3.new(1, 0, 1)
				local move = h.MoveDirection
				local dir = Vector3.zero
				if move.Magnitude > 0.05 and flatLook.Magnitude > 0.01 then
					dir = cam.LookVector * move:Dot(flatLook.Unit)
						+ cam.RightVector * move:Dot(flatRight.Unit)
				end
				local v = dir * G.fly + Vector3.new(0, vertical() * G.fly * 0.8, 0)
				-- never under the floor nor past the ceiling; held still, a gentle bob
				local y = root.Position.Y
				local low, high = floorY + 1.5, base + G.ceiling
				if y < low then
					v = Vector3.new(v.X, math.max(v.Y, (low - y) * 5), v.Z)
				elseif y > high then
					v = Vector3.new(v.X, math.min(v.Y, (high - y) * 5), v.Z)
				end
				-- NEVER OUTSIDE THE MUSEUM (the user, 2026-12-10: "don't let ghosts float outside
				-- the building"): inside is wherever the museum has a roof overhead. Out from under
				-- it, it's drawn back to the last spot that had one; under it, never above it
				local p = root.Position
				if #roofRays.FilterDescendantsInstances == 0 then
					local museum = workspace:FindFirstChild("Museum")
					if museum then
						roofRays.FilterDescendantsInstances = { museum }
					end
				end
				local top = workspace:Raycast(
					Vector3.new(p.X, base + 200, p.Z),
					Vector3.new(0, -260, 0),
					roofRays
				)
				if top then
					lastInside = p
					high = math.min(high, top.Position.Y - UNDER_ROOF)
				elseif lastInside then
					local back = (lastInside - p) * Vector3.new(1, 0, 1)
					v = Vector3.new(back.X * 6, v.Y, back.Z * 6)
				end
				if y > high then
					v = Vector3.new(v.X, math.min(v.Y, (high - y) * 5), v.Z)
				end
				if v.Magnitude < 0.5 then
					v = Vector3.new(0, math.cos(os.clock() * 2.2) * G.bob * 2.2, 0)
				end
				root.AssemblyLinearVelocity = v
				root.AssemblyAngularVelocity = Vector3.zero
				local ahead = workspace.CurrentCamera.CFrame.LookVector * Vector3.new(1, 0, 1)
				if ahead.Magnitude > 0.01 then
					root.CFrame = CFrame.lookAt(root.Position, root.Position + ahead)
				end
			end
		end
	end)
end

return Ghost
