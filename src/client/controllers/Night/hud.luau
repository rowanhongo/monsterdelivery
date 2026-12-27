--!strict
-- Night/hud  (client)  Skullduggery
--
-- THE TOUR'S WORDS ON SCREEN (services/Night says what happens). Laid out in the third pass
-- (2026-12-06, the user: "brush up everything, UI placement, text size"; the checklist and its
-- sources: docs/skeleton/murder-tour.md):
--   * THE TOUR BAR, top middle: the room you're in and what's happening | the clock | guests left;
--     THE JOB under it: the tasks done, the safes locked, unlocked or open. Level with
--     Roblox's buttons when there's room beside them, else just under them. The clock is the round's
--     while the lights are on, and the stage's own in the dark and at a meeting.
--   * THE CURATOR speaks in a dialogue box, as in the user's western detective reference: a cream
--     card under a dark "THE CURATOR" tab, his live face beside it (the user, 2026-12-06: "with the
--     stork's face as he speaks... so that they know who's speaking"), his words typed out with
--     his talk beep. Under the bar; at the bottom during the intro (Night/intro, "say").
--   * THE LOOK is the case file's (Night/paper, 2026-12-06): cream cards with ink outlines, the
--     big words in ransom letters.
--   * YOUR ROLE, top left under Roblox's buttons: GUEST or MURDERER (the murderer's reminder used
--     to sit bottom left, where a phone's thumbstick is). It appears when the role card
--     (Night/reveal) has flown into it. No bone colour on it (the user, 2026-12-08: "people are
--     asking, okay, what does purple now allow me to do?"); the role card says it. PRESS IT and
--     the role card's words open under it on a slip; press again and they fold away (the user:
--     "they wanted to click it to reread the information").
--   * MURDERED / SHOT cards, the RESULT with your doubloons
--   * the VOTE: how many revolvers point at each skeleton, over their skull
-- Everything is drawn at S.scale() (bigger on a big screen, never under 0.85 on a phone).

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StorkTalk = require(script.Parent.Parent.Parent.ui.StorkTalk)
local TweenService = game:GetService("TweenService")
local TextChatService = game:GetService("TextChatService")

local Areas = require(ReplicatedStorage.Shared.util.MuseumAreas)
local Maps = require(ReplicatedStorage.Shared.config.Maps)
local NightConfig = require(ReplicatedStorage.Shared.config.Night)
local UiFont = require(ReplicatedStorage.Shared.util.UiFont)
local Coach = require(script.Parent.coach)
local Paper = require(script.Parent.paper)
local S = require(script.Parent.state)
local Finale = require(script.Parent.finale)
local Result = require(script.Parent.result)
local UiSound = require(ReplicatedStorage.Shared.util.UiSound)

local Hud = {}

local player = Players.LocalPlayer
local INK = Paper.INK
local RED = Paper.BLOOD
local RESULT_SECONDS = 5 -- the result card (8 until 2026-12-07: "far too long")
local CARD_W = 440 -- the big card (px at scale 1; the result is wider, Night/result)
local GREEN = Color3.fromHex("#2F7D46") -- a win, on paper

-- the bar's cards (px at scale 1)
local BAR_H = 62
local STAGE_W, CLOCK_W, LEFT_W = 250, 96, 128
local STAGE_W_PHONE = 190
local BAR_GAP = 8
local CURATOR_MAX = 560 -- the Curator's box at its widest (px at scale 1)
local FACE = 64 -- the Curator's face

local STAGE_WORDS = {
	welcome = "WELCOME",
	roles = "YOUR ROLE",
	roam = "LIGHTS ON",
	flicker = "LIGHTS...",
	blackout = "LIGHTS OUT",
	body = "A BODY!",
	called = "MEETING!",
	ring = "MEETING!",
	talk = "TALK!",
	vote = "POINT!",
	shot = "BANG!",
	verdict = "VERDICT",
}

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

local function roomLabel(name: any): string
	return if type(name) == "string" then string.upper(Maps.label(name)) else ""
end

local function text(parent: Instance, props: { [string]: any }): TextLabel
	return Paper.words(parent, props)
end

local function clock(seconds: number): string
	local s = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", s // 60, s % 60)
end

function Hud.start()
	local gui = make("ScreenGui", {
		Name = "TourHud",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 8,
	}, player:WaitForChild("PlayerGui"))

	-- THE TOUR BAR: three cards in a row, square (never tilted: a tilted word is a fuzzy one; room + what's happening | the
	-- clock, in ink | guests left)
	local bar = make("Frame", {
		Name = "Bar",
		AnchorPoint = Vector2.new(0.5, 0),
		Size = UDim2.fromOffset(STAGE_W + CLOCK_W + LEFT_W + 2 * BAR_GAP, BAR_H),
		BackgroundTransparency = 1,
		Visible = false,
	}, gui)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, BAR_GAP),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, bar)
	local barScale = S.fit(bar)
	local stagePlate = Paper.sheet(bar, {
		Name = "Stage",
		LayoutOrder = 1,
		Size = UDim2.fromOffset(STAGE_W, BAR_H),
	})
	local roomText = text(stagePlate, {
		Name = "Room",
		Position = UDim2.fromOffset(10, 5),
		Size = UDim2.new(1, -20, 0, 14),
		FontFace = Paper.LABEL,
		TextSize = 13,
		TextColor3 = Paper.FADED,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	-- WHAT'S HAPPENING, IN PLAIN BOLD LETTERS (2026-12-21, the user: instructions in a plain bold
	-- font, ransom letters only for the big moments; the playtest's new player found the ransom
	-- letters hard to read). The card grows to fit the word: see the bar, each frame.
	local stageWords = make("TextLabel", {
		Name = "Doing",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 20),
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 32),
		BackgroundTransparency = 1,
		FontFace = UiFont.TITLE,
		TextSize = 30,
		TextColor3 = Paper.INK,
	}, stagePlate)
	local clockPlate = Paper.board(bar, {
		Name = "Clock",
		LayoutOrder = 2,
		Size = UDim2.fromOffset(CLOCK_W, BAR_H),
	})
	local clockText = text(clockPlate, {
		Name = "Time",
		Size = UDim2.fromScale(1, 1),
		FontFace = Paper.LABEL,
		TextSize = 34,
		TextColor3 = Paper.PAPER,
	})
	local clockPop = make("UIScale", {}, clockText)
	local leftPlate = Paper.sheet(bar, {
		Name = "Left",
		LayoutOrder = 3,
		Size = UDim2.fromOffset(LEFT_W, BAR_H),
	})
	local leftLabel = text(leftPlate, {
		Name = "Label",
		Position = UDim2.fromOffset(10, 5),
		Size = UDim2.new(1, -20, 0, 14),
		FontFace = Paper.LABEL,
		TextSize = 13,
		TextColor3 = Paper.FADED,
		Text = "GUESTS LEFT",
	})
	local leftText = text(leftPlate, {
		Name = "Count",
		Position = UDim2.fromOffset(6, 19),
		Size = UDim2.new(1, -12, 0, 34),
		FontFace = Paper.LABEL,
		TextSize = 30,
	})

	-- THE CURATOR: his face, and his words on a cream card under his name tab, typed out. On a
	-- layer of his own over everything else on the tour
	local curGui = make("ScreenGui", {
		Name = "TourCurator",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 61,
	}, player:WaitForChild("PlayerGui"))
	local cur = make("Frame", {
		Name = "Curator",
		AnchorPoint = Vector2.new(0.5, 0),
		AutomaticSize = Enum.AutomaticSize.XY,
		Size = UDim2.fromOffset(0, 0),
		BackgroundTransparency = 1,
		Visible = false,
	}, curGui)
	local curScale = S.fit(cur)
	make("UIPadding", { PaddingLeft = UDim.new(0, FACE * 0.62), PaddingTop = UDim.new(0, 11) }, cur)
	local box = Paper.sheet(cur, {
		Name = "Box",
		AutomaticSize = Enum.AutomaticSize.XY,
		Size = UDim2.fromOffset(0, FACE * 0.8),
	}, true)
	make("UIPadding", {
		PaddingLeft = UDim.new(0, FACE * 0.5),
		PaddingRight = UDim.new(0, 16),
		PaddingTop = UDim.new(0, 14),
		PaddingBottom = UDim.new(0, 10),
	}, box)
	-- (on the box's top edge: its padding moves children down 14)
	local curTab = Paper.tab(box, "THE CURATOR")
	curTab.Position = UDim2.new(0.5, 0, 0, -14)
	-- (his words in a plain heavy sans since 2026-12-21: instructions read at a glance)
	local curText = text(box, {
		Name = "Line",
		AutomaticSize = Enum.AutomaticSize.XY,
		Size = UDim2.fromOffset(0, 0),
		FontFace = UiFont.HEAVY,
		TextSize = 20,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local curWidth = make("UISizeConstraint", { MaxSize = Vector2.new(CURATOR_MAX, 200) }, curText)
	local face = make("Frame", {
		Name = "Face",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, -FACE * 0.62, 0.5, 5),
		Size = UDim2.fromOffset(FACE, FACE),
		BackgroundTransparency = 1,
		ZIndex = 4,
	}, cur)
	Paper.storkHead(face)
	local curStamp = 0
	local curWhere = "top"
	local function curator(line: string, kind: string?, seconds: number?, where: string?)
		curStamp += 1
		local stamp = curStamp
		curWhere = where or "top"
		curText.Text = line
		curText.TextColor3 = if kind == "caught"
			then GREEN
			elseif kind == "body" or kind == "wrong" then RED
			else INK
		cur.Visible = true
		local size = S.scale()
		curScale.Scale = size * 0.85
		TweenService:Create(curScale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = size })
			:Play()
		-- typed out at 45 letters a second by the clock, with his voice sparingly (StorkTalk.voice:
		-- the user, 2026-12-19, "on larger FPS it's just very annoying to hear that sound
		-- consistently... it can beep every other time": it typed a letter a frame-bound wait, its
		-- beep every third letter, so a fast PC typed and beeped faster)
		curText.MaxVisibleGraphemes = 0
		task.spawn(function()
			local chars = StorkTalk.chars(curText.ContentText)
			local say = StorkTalk.voice(0.8)
			local start = os.clock()
			local shown = 0
			while shown < #chars do
				if stamp ~= curStamp then
					return
				end
				local now = math.min(#chars, math.floor((os.clock() - start) * 45))
				for i = shown + 1, now do
					say(chars[i], start + i / 45)
				end
				if now > shown then
					shown = now
					curText.MaxVisibleGraphemes = shown
				end
				RunService.RenderStepped:Wait()
			end
			curText.MaxVisibleGraphemes = -1
		end)
		-- held as long as it takes to read: about 15 characters a second (the children's subtitle
		-- rate, the Netflix English style guide), a second more, never under 3 or over 7
		task.delay(seconds or math.clamp(#line / 15 + 1, 3, 7), function()
			if stamp == curStamp then
				cur.Visible = false
			end
		end)
	end

	-- YOUR ROLE, top left: a cream card, the role in ransom letters, a ? to press
	local role = Paper.sheet(gui, {
		Name = "Role",
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 56),
		Visible = false,
	}, true)
	make("UIPadding", {
		PaddingLeft = UDim.new(0, 10),
		PaddingRight = UDim.new(0, 12),
	}, role)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, role)
	local roleScale = S.fit(role)
	S.badge = role
	local roleWords = make("Frame", {
		LayoutOrder = 2,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 48),
		BackgroundTransparency = 1,
	}, role)
	make("UIListLayout", {
		HorizontalAlignment = Enum.HorizontalAlignment.Left,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, roleWords)
	local roleName = Paper.ransom(roleWords, 30, { LayoutOrder = 1 })
	-- the ? that says it can be pressed
	local ask = make("Frame", {
		LayoutOrder = 3,
		Size = UDim2.fromOffset(24, 24),
		BackgroundColor3 = INK,
	}, role)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, ask)
	text(ask, {
		Size = UDim2.fromScale(1, 1),
		FontFace = Paper.LABEL,
		TextSize = 17,
		TextColor3 = Paper.PAPER,
		Text = "?",
	})
	-- THE SLIP the badge opens: what your role does (the role card's own line)
	local info = Paper.sheet(gui, {
		Name = "RoleInfo",
		Size = UDim2.fromOffset(300, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Visible = false,
	})
	make("UIPadding", {
		PaddingTop = UDim.new(0, 10),
		PaddingBottom = UDim.new(0, 12),
		PaddingLeft = UDim.new(0, 12),
		PaddingRight = UDim.new(0, 12),
	}, info)
	local infoScale = S.fit(info)
	local infoText = Paper.words(info, {
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		TextSize = 17,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	-- (pressed through a button laid over the badge: the badge's own row lays out its children)
	local hit = make("TextButton", {
		Name = "RoleHit",
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		Visible = false,
		ZIndex = 50,
	}, gui)
	local function follow()
		local inset = gui.AbsolutePosition
		hit.Position =
			UDim2.fromOffset(role.AbsolutePosition.X - inset.X, role.AbsolutePosition.Y - inset.Y)
		hit.Size = UDim2.fromOffset(role.AbsoluteSize.X, role.AbsoluteSize.Y)
		info.Position = UDim2.fromOffset(
			role.AbsolutePosition.X - inset.X,
			role.AbsolutePosition.Y - inset.Y + role.AbsoluteSize.Y + 8
		)
		infoScale.Scale = roleScale.Scale
	end
	role:GetPropertyChangedSignal("AbsolutePosition"):Connect(follow)
	role:GetPropertyChangedSignal("AbsoluteSize"):Connect(follow)
	role:GetPropertyChangedSignal("Visible"):Connect(function()
		hit.Visible = role.Visible
		if not role.Visible then
			info.Visible = false
		end
	end)
	hit.Activated:Connect(function()
		info.Visible = not info.Visible
		follow()
		UiSound.play(UiSound.CLICK, 0.8)
	end)
	-- shown once the role card has flown into it (Night/reveal), or once you're a ghost
	local revealed = false
	local showRole: () -> ()
	workspace:GetAttributeChangedSignal("NightPhase"):Connect(function()
		showRole()
	end)
	function showRole()
		local on = S.role ~= nil
		-- (you've just died: the card has the screen)
		-- (gone for the end: the winners' banner has the screen's top)
		role.Visible = on
			and (revealed or S.out)
			and not S.hushed()
			and workspace:GetAttribute("NightPhase") ~= "Over"
		if not on then
			return
		end
		if S.spectator then
			roleName.set("WATCHING")
			infoText.Text = "You're <b>watching</b> this tour. You'll be dealt in on the next one."
		elseif S.out then
			roleName.set("GHOST")
			infoText.Text =
				"You're a <b>ghost</b>. Fly about and PREDICT who dies next, for doubloons."
		elseif S.role == "Murderer" then
			roleName.set("MURDERER", true)
			infoText.Text = string.format(
				"You're <b>the murderer</b>. Your tasks are fake: pretend to do them. Switch the LIGHTS OUT, then stab or throw your knife for %d seconds. You see everyone on the map. If the time runs out, you lose!",
				NightConfig.Stage.blackout
			)
		else
			roleName.set("GUEST")
			infoText.Text =
				"You're <b>a guest</b>. Last till the time runs out, or work out who the murderer is. Do the tasks to unlock the safes. In the dark, hide in one or shoot the glowing eyes: 3 bullets a round, and a hit stuns them. Find a body? Report it!"
		end
	end

	-- THE BIG CARD in the middle (murdered, shot, result; the role card is Night/reveal's). Since
	-- 2026-12-07 (the user: "the you win prompt so shit looks ai"; a dark gallery panel with a
	-- plain serif "You win." until then) it's the tour's own look, as the winners' banner over it:
	--   * the title in RANSOM LETTERS (YOU WIN! / YOU LOSE / TOUR OVER / MURDERED! / SHOT!), red and
	--     black ones for a loss, standing on their own over the world;
	--   * under it a TYPED SLIP torn off a roll: cream paper, a coloured tab on its top edge saying who
	--     you are (a ghost, a watcher), a short line, or on the result Night/result's
	--     pictures and pay, and a jagged torn foot. Never tilted.
	local card = make("Frame", {
		Name = "Card",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.3),
		Size = UDim2.fromOffset(CARD_W, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Visible = false,
	}, gui)
	make("UIListLayout", {
		Padding = UDim.new(0, 18),
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, card)
	-- (its size on this screen and its pop share one UIScale)
	local cardScale = make("UIScale", { Scale = S.scale() }, card)
	local cardPop = make("NumberValue", { Name = "Pop", Value = 1 }, card)
	local cardTitle = Paper.ransom(card, 62, { LayoutOrder = 1 })
	local SLIP = Paper.PAPER
	local slip = make("Frame", {
		Name = "Slip",
		LayoutOrder = 2,
		-- (its height follows its words, below: sized by AutomaticSize it grew over its own torn
		-- foot, which then never showed)
		Size = UDim2.fromScale(1, 0),
		BackgroundColor3 = SLIP,
		BorderSizePixel = 0,
	}, card)
	-- a hard shadow under it, as a slip of paper on the screen
	local slipShadow = make("Frame", {
		Name = "Shadow",
		Position = UDim2.fromOffset(6, 7),
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
		ZIndex = 0,
	}, slip)
	-- the torn foot: cream teeth hanging under it (squares turned on their corners; no words on
	-- them, so turning them blurs nothing)
	local TOOTH = 14
	local teeth = make("Frame", {
		Name = "Torn",
		AnchorPoint = Vector2.new(0, 0),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, TOOTH * 0.72),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
	}, slip)
	for k = 0, math.ceil(Result.WIDTH / TOOTH) do
		make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(k * TOOTH + TOOTH / 2, 0),
			Size = UDim2.fromOffset(TOOTH, TOOTH),
			Rotation = 45,
			BackgroundColor3 = SLIP,
			BorderSizePixel = 0,
		}, teeth)
	end
	slipShadow.Size = UDim2.new(1, 0, 1, TOOTH * 0.5)
	local cardTab, cardKicker = Paper.tab(slip, "")
	cardTab.Size = UDim2.fromOffset(0, 26)
	cardKicker.TextSize = 16
	local cardBox = make("Frame", {
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
	}, slip)
	make("UIPadding", {
		PaddingTop = UDim.new(0, 24),
		PaddingBottom = UDim.new(0, 12),
		PaddingLeft = UDim.new(0, 22),
		PaddingRight = UDim.new(0, 22),
	}, cardBox)
	make("UIListLayout", {
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, cardBox)
	-- the slip as tall as its words (in its own units: the card's UIScale scales both)
	cardBox:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		local a = cardBox.AbsoluteSize
		if a.X > 0 then
			slip.Size = UDim2.new(1, 0, 0, math.ceil(a.Y * card.Size.X.Offset / a.X))
		end
	end)
	local cardBody = text(cardBox, {
		LayoutOrder = 1,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		FontFace = Paper.BODY,
		TextSize = 24,
		TextColor3 = INK,
		TextWrapped = true,
	})
	-- (what the result shows in it, the murderer, their knife and your pay: Night/result)
	local result = Result.build(cardBox)
	-- THE DEATH MOMENT (the Doors kit's death screen, in our look): the screen drops to black the
	-- moment you're killed or shot, then eases back to half-dark while the card tells you what now,
	-- and clears as you start to float. Under the tour's words, over the world.
	-- (its own screen, edge to edge on a phone too: ScreenInsets None)
	local veilGui = make("ScreenGui", {
		Name = "TourDeath",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ScreenInsets = Enum.ScreenInsets.None,
		DisplayOrder = 7,
	}, player:WaitForChild("PlayerGui"))
	local veil = make("Frame", {
		Name = "DeathVeil",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromHex("#0A0605"),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	}, veilGui)
	local veilStamp = 0
	local function dying()
		veilStamp += 1
		local mine = veilStamp
		veil.BackgroundTransparency = 0
		TweenService:Create(veil, TweenInfo.new(0.9, Enum.EasingStyle.Quad), {
			BackgroundTransparency = 0.45,
		}):Play()
		task.delay(3.6, function()
			if mine == veilStamp then
				TweenService:Create(veil, TweenInfo.new(1.2), { BackgroundTransparency = 1 }):Play()
			end
		end)
	end
	local cardStamp = 0
	local function showCard(
		kicker: string,
		title: string,
		colour: Color3,
		body: string,
		seconds: number,
		ending: any? -- the tour's result, for Night/result
	)
		cardStamp += 1
		-- (the result is wider: pictures beside the numbers)
		card.Size = UDim2.fromOffset(if ending then Result.WIDTH else CARD_W, 0)
		if ending then
			result.show(ending)
		else
			result.hide()
		end
		local stamp = cardStamp
		cardKicker.Text = kicker
		cardTab.BackgroundColor3 = colour
		-- (a loss, a death: the ransom letters' red and black scraps)
		cardTitle.set(title, colour == RED)
		cardTab.Visible = kicker ~= ""
		cardBody.Text = body
		cardBody.Visible = body ~= ""
		card.Visible = true
		cardPop.Value = 0.8
		TweenService:Create(cardPop, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Value = 1 })
			:Play()
		task.delay(seconds, function()
			if stamp == cardStamp then
				card.Visible = false
			end
		end)
	end

	-- THE COUNT OVER EACH SKULL, only once the vote is over and the close-ups have gone round
	-- (the user, 2026-12-10: "you only see like where you're pointing at... there's no numbers up
	-- top... it spins around... and then now it shows the number and then that person is shot").
	-- Each pops in: ink on paper, the doomed one's bigger and red (no pulse: "it's already red").
	local counts: { [Model]: BillboardGui } = {}
	local function clearCounts()
		for _, b in counts do
			b:Destroy()
		end
		table.clear(counts)
	end
	local function showCounts(list: { any }, doomed: Instance?)
		local seen: { [Model]: boolean } = {}
		for _, e in list do
			local m = e.who
			if typeof(m) == "Instance" and m:IsA("Model") and m.Parent then
				seen[m] = true
				local b = counts[m]
				if b == nil then
					b = make("BillboardGui", {
						Name = "VoteCount",
						Size = UDim2.fromOffset(42, 42),
						StudsOffsetWorldSpace = Vector3.new(0, 3.4, 0),
						AlwaysOnTop = true,
						LightInfluence = 0,
						Adornee = m:FindFirstChild("Head"),
					}, gui)
					local disc = make("Frame", {
						Name = "Disc",
						Size = UDim2.fromScale(1, 1),
						BackgroundColor3 = Paper.PAPER,
					}, b)
					make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, disc)
					make("UIStroke", { Color = INK, Thickness = 2.5 }, disc)
					text(disc, {
						Name = "N",
						Size = UDim2.fromScale(1, 1),
						FontFace = Paper.LABEL,
						TextSize = 26,
						TextColor3 = RED,
					})
					counts[m] = b :: BillboardGui
				end
				local disc = (b :: any).Disc :: Frame
				local mark = (disc :: any).N :: TextLabel
				mark.Text = tostring(e.n)
				local doom = m == doomed
				disc.BackgroundColor3 = if doom then RED else Paper.PAPER
				mark.TextColor3 = if doom then Paper.PAPER else INK
				local size = if doom then 64 else 42
				mark.TextSize = if doom then 40 else 26
				b.Size = UDim2.fromOffset(4, 4)
				TweenService:Create(
					b,
					TweenInfo.new(0.3, Enum.EasingStyle.Back),
					{ Size = UDim2.fromOffset(size, size) }
				):Play()
			end
		end
		for m, b in counts do
			if not seen[m] then
				b:Destroy()
				counts[m] = nil
			end
		end
	end

	-- WHERE IT ALL GOES on this screen (and again when it changes size)
	-- THE JOB, under the bar: how the safes stand (the tasks left, unlocked, open), the one thing
	-- to think about while the lights are on and as they go
	local job = Paper.board(gui, {
		Name = "Job",
		AnchorPoint = Vector2.new(0.5, 0),
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 34),
		Visible = false,
	}, true)
	make("UIPadding", {
		PaddingLeft = UDim.new(0, 14),
		PaddingRight = UDim.new(0, 14),
	}, job)
	S.fit(job)
	local jobWords = text(job, {
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromScale(0, 1),
		FontFace = Paper.LABEL,
		TextSize = 20,
		TextColor3 = Paper.PAPER,
	})
	local jobRoom = 0
	local place: () -> ()
	-- A PHONE (S.phone): the bar in the row of Roblox's own buttons, between them and the corner map,
	-- as big as fits there; the job and the Curator's words under it, clear of the map; the badge
	-- under Roblox's buttons
	local function placeOnPhone(inset: Rect, screen: Vector2)
		local scale = S.scale()
		local from = inset.Min.X + 8
		local to = screen.X - 12 - S.mapWide() * scale - 10
		local whole = bar.Size.X.Offset
		barScale.Scale = math.clamp((to - from) / whole, 0.5, scale)
		local w, h = whole * barScale.Scale, BAR_H * barScale.Scale
		local mid = math.max(math.min(screen.X / 2, to - w / 2), from + w / 2)
		local y = math.max(4, inset.Min.Y + (inset.Height - h) / 2)
		bar.Position = UDim2.fromOffset(mid, y)
		job.Position = UDim2.fromOffset(mid, y + h + 6)
		local under = y + h + 8
		if curWhere == "bottom" then
			cur.AnchorPoint = Vector2.new(0.5, 1)
			cur.Position = UDim2.new(0.5, 0, 1, -screen.Y * 0.04)
		else
			cur.AnchorPoint = Vector2.new(0.5, 0)
			cur.Position = UDim2.fromOffset(mid, under)
		end
		-- (his face takes some of the room too)
		local room = 2 * math.min(to - mid, mid - 12) / scale - FACE * 1.2 - 20
		curWidth.MaxSize = Vector2.new(math.clamp(room, 220, CURATOR_MAX), 200)
		role.Position = UDim2.fromOffset(12, inset.Max.Y + 6)
		card.Size = UDim2.fromOffset(math.min(460, screen.X * 0.9 / scale), 0)
		S.below = under + 90 * scale
	end
	local function whereAmI(): string?
		local c = player.Character
		local r = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
		return if r then Areas.at(r.Position) else nil
	end
	local function anyOpen(): boolean
		local folder = workspace:FindFirstChild("NightSafes")
		for _, m in (if folder then folder:GetChildren() else {}) :: { Instance } do
			if m:GetAttribute("State") == "open" then
				return true
			end
		end
		return false
	end
	local function showJob(stage: any)
		local words, colour = "", Paper.PAPER
		local safes = workspace:GetAttribute("NightSafes")
		if stage == "roam" and safes == "locked" then
			local all = tonumber(workspace:GetAttribute("NightTasks")) or 0
			local undone = tonumber(workspace:GetAttribute("NightTasksLeft")) or 0
			words = string.format("TASKS DONE  %d / %d   ·   SAFES LOCKED", all - undone, all)
		elseif stage == "roam" and safes == "ready" then
			words, colour = "SAFES UNLOCKED!  STAY CLOSE TO ONE", Color3.fromHex("#8FE0A0")
		elseif stage == "roam" and safes == nil then
			words, colour = "NO SAFES LEFT", Color3.fromHex("#FF8A8F")
		elseif stage == "flicker" or stage == "blackout" then
			if safes == "open" and player:GetAttribute("InSafe") == nil then
				if anyOpen() then
					words, colour = "SAFES OPEN!  GET IN ONE", Color3.fromHex("#8FE0A0")
				else
					words, colour = "SAFES TAKEN!  SHOOT THE EYES", Color3.fromHex("#FF8A8F")
				end
			elseif safes == "locked" then
				words, colour = "SAFES LOCKED!  SHOOT THE EYES", Color3.fromHex("#FF8A8F")
			elseif safes == nil then
				words, colour = "SHOOT THE EYES!", Color3.fromHex("#FF8A8F")
			end
		end
		if S.role == "Murderer" and not S.out then
			local own = Coach.strip(stage, safes)
			if own then
				words = own
				colour = if stage == "roam" then Paper.PAPER else Color3.fromHex("#FF8A8F")
			end
		end
		-- (a ghost has nothing to do about it)
		if S.out then
			words = ""
		end
		-- (on a phone the Curator's words take its place while he talks: S.phone)
		job.Visible = words ~= "" and not (S.phone() and cur.Visible and curWhere == "top")
		jobWords.Text = words
		jobWords.TextColor3 = colour
		local room = if words ~= "" then 34 * S.scale() + 8 else 0
		if room ~= jobRoom then
			jobRoom = room
			place()
		end
	end
	function place()
		local inset = GuiService.TopbarInset
		local screen = gui.AbsoluteSize
		local phone = S.phone()
		for _, l in { roomText, leftLabel } do
			l.TextSize = if phone then 17 else 13
			l.Position = UDim2.fromOffset(6, if phone then 3 else 5)
			l.Size = UDim2.new(1, -12, 0, if phone then 17 else 14)
		end
		if phone then
			placeOnPhone(inset, screen)
			return
		end
		local scale = S.scale()
		barScale.Scale = scale
		local w = bar.Size.X.Offset * scale
		local h = BAR_H * scale
		local leftFree = inset.Min.X + 8
		local rightFree = screen.X - inset.Max.X + 8
		local fits = screen.X / 2 - w / 2 >= leftFree
			and screen.X / 2 + w / 2 <= screen.X - rightFree
		local y = if fits
			then math.max(4, inset.Min.Y + (inset.Height - h) / 2)
			else inset.Max.Y + 6
		bar.Position = UDim2.new(0.5, 0, 0, y)
		if curWhere == "bottom" then
			cur.AnchorPoint = Vector2.new(0.5, 1)
			cur.Position = UDim2.new(0.5, 0, 1, -screen.Y * 0.04)
		else
			cur.AnchorPoint = Vector2.new(0.5, 0)
			cur.Position = UDim2.new(0.5, 0, 0, y + h + 10 + jobRoom)
		end
		curWidth.MaxSize = Vector2.new(math.min(CURATOR_MAX, screen.X * 0.62 / scale), 200)
		role.Position = UDim2.fromOffset(12, inset.Max.Y + 8)
		card.Size = UDim2.fromOffset(math.min(460, screen.X * 0.9 / scale), 0)
		-- what sits under the Curator's line (the eye: Night/watched) starts here
		S.below = y + h + 10 + 90 * scale + jobRoom
		job.Position = UDim2.new(0.5, 0, 0, y + h + 8)
	end
	place()
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(place)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)

	S.changed:Connect(function(what: string, kind: any, data: any, ...: any)
		if what == "layout" then
			place()
		elseif what == "say" then
			-- the intro's lines (Night/intro): kind, then how long, then where
			curator(tostring(kind or ""), nil, data, select(1, ...))
			place()
		elseif what == "role" then
			-- the role card (Night/reveal) flips, then flies here; should it not arrive, the badge
			-- shows anyway
			revealed = S.spectator
			showRole()
			task.delay(8, function()
				if not revealed and S.role ~= nil then
					revealed = true
					showRole()
				end
			end)
		elseif what == "revealed" then
			revealed = true
			showRole()
			local size = S.scale()
			roleScale.Scale = size * 1.35
			TweenService
				:Create(roleScale, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = size })
				:Play()
		elseif what == "out" or what == "hushOver" then
			showRole()
		elseif what == "reset" then
			revealed = false
			showRole()
			clearCounts()
		elseif what == "event" then
			data = data or {}
			if kind == "curator" then
				-- (only for those on the tour: the living and its ghosts)
				if S.role ~= nil and not S.hushed() then
					-- (what's about the tasks and safes is put another way to the murderer)
					local own = if S.role == "Murderer"
							and not S.out
							and data.job
						then Coach.line(data.job)
						else nil
					curator(own or data.text or "", if own then nil else data.kind)
					place()
				end
			elseif kind == "killed" then
				dying()
				showCard("", "MURDERED!", RED, "You're a ghost now. Float about and watch!", S.HUSH)
			elseif kind == "shot" then
				clearCounts()
				showCounts(if type(data.counts) == "table" then data.counts else {}, data.who)
				if data.who == player.Character then
					-- (as the bullets land, not as the arms come up)
					local stamp = cardStamp
					task.delay(math.max((tonumber(data.fireAt) or 0) - S.now(), 0), function()
						if stamp == cardStamp and S.out then
							dying()
							showCard(
								"",
								"SHOT!",
								RED,
								"They pointed at you! You're a ghost now.",
								S.HUSH
							)
						end
					end)
				end
			elseif kind == "botSay" then
				-- A BOT SAYS WHY it points (services/Night botSays; rare): a bubble over its head and
				-- its line in the chat
				local m = data.model
				local head = typeof(m) == "Instance" and m:FindFirstChild("Head")
				local line = tostring(data.text or "")
				if head and head:IsA("BasePart") then
					pcall(function()
						TextChatService:DisplayBubble(head, line)
					end)
				end
				local channels = TextChatService:FindFirstChild("TextChannels")
				local general = channels and channels:FindFirstChild("RBXGeneral") :: TextChannel?
				if general then
					pcall(function()
						general:DisplaySystemMessage(
							string.format("<b>%s:</b> %s", tostring(data.name or "?"), line)
						)
					end)
				end
			elseif kind == "suspense" then
				clearCounts()
			elseif kind == "result" then
				clearCounts()
				-- (who won is the finale's big banner, Night/finale; this card says how it went for
				-- you, briefly: the user, 2026-12-07, "the YOU WIN part of the screen appears for far
				-- too long"; and someone who joined to watch neither won nor lost: "if I join as a
				-- ghost to watch, it shouldn't tell me you win")
				local watcher = data.spectator == true
				local won = not watcher and (data.winner == "Murderer") == (data.you == "Murderer")
				local kicker = if watcher then "YOU WATCHED" else ""
				-- THE LAST GUEST, the murderer winning: they lost the tour but lived through it, so
				-- the card says both (2026-12-21: "YOU LOSE" over "survived the tour" and LAST GUEST
				-- STANDING read as a contradiction in the playtest)
				local lastGuest = not watcher and not won and data.youSurvived == true
				local title = if watcher
					then "TOUR OVER"
					elseif won then "YOU WIN!"
					elseif lastGuest then "YOU SURVIVED!"
					else "YOU LOSE"
				local colour = if watcher then INK elseif won or lastGuest then GREEN else RED
				-- (after the banner's credits roll: Night/finale)
				local stamp = cardStamp
				task.delay(Finale.cardDelay(data), function()
					if stamp == cardStamp then
						showCard(kicker, title, colour, "", RESULT_SECONDS, data)
					end
				end)
			end
		end
	end)

	-- the bar, each frame
	local lastVoteTick = -1
	RunService.RenderStepped:Connect(function(dt)
		-- the card: in the middle of the screen, but never over the Curator's line (a phone is
		-- short: a two-line line and the card met)
		if card.Visible then
			local screen = gui.AbsoluteSize.Y
			local middle = (screen - card.AbsoluteSize.Y) / 2 - screen * 0.04
			-- (AbsolutePosition is measured from under Roblox's top bar; this screen's offsets from
			-- its very top: `top` turns one into the other. Mixed up until 2026-12-07, the card sat a
			-- top bar's height too high, over the finale's strip)
			local top = -gui.AbsolutePosition.Y
			local under = if cur.Visible and curWhere == "top"
				then cur.AbsolutePosition.Y + cur.AbsoluteSize.Y + 10 + top
				else 0
			-- (nor over the finale's banner, Night/finale)
			local finale = player.PlayerGui:FindFirstChild("TourFinale") :: ScreenGui?
			local strip = finale and finale.Enabled and finale:FindFirstChild("Strip") :: GuiObject?
			if strip and strip.Visible then
				under = math.max(under, strip.AbsolutePosition.Y + strip.AbsoluteSize.Y + 14 + top)
			end
			-- (the card's own UIScale sizes it, but leaves its position alone: measured 2026-12-07)
			-- ALL OF IT ON THE SCREEN: smaller when what's under the banner is too short for it (its
			-- foot, the doubloons, ran off a phone's bottom edge: 2026-12-23)
			local whole = card.AbsoluteSize.Y / math.max(cardScale.Scale, 0.01)
			local room = screen - math.max(under, 8) - 14
			local size = if whole > 0 then math.min(S.scale(), room / whole) else S.scale()
			cardScale.Scale = math.max(size, 0.4) * cardPop.Value
			card.Position = UDim2.new(0.5, 0, 0, math.max(middle, under))
		end
		local on = workspace:GetAttribute("NightPhase") == "Night" and S.role ~= nil
		bar.Visible = on
		if not on then
			job.Visible = false
			return
		end
		local stage = workspace:GetAttribute("NightStage")
		local ends = workspace:GetAttribute("NightStageEndsAt")
		local left = if type(ends) == "number"
			then math.max(0, ends - workspace:GetServerTimeNow())
			else 0
		-- THE VOTE'S ONE COUNTDOWN (the user, 2026-12-21: "if there's a countdown clock up there,
		-- don't show another big 3, 2, 1. Just make that one more highlighted"): the vote ends for
		-- you at the lock, before the close-ups (config/Night.CloseUps), so the clock counts to it,
		-- and on its last 3 seconds it pops on each (with Night/hands' ticks)
		local voteTick = false
		if stage == "vote" then
			left = math.max(0, left - NightConfig.CloseUps)
			local n = math.ceil(left)
			if n <= NightConfig.LockCount and n > 0 and n ~= lastVoteTick then
				voteTick = true
			end
			lastVoteTick = n
		end
		roomText.Text = roomLabel(whereAmI())
		showJob(stage)
		local alarm = stage == "blackout" or stage == "vote" or stage == "body"
		stageWords.Text = STAGE_WORDS[stage :: any] or ""
		stageWords.TextColor3 = if alarm then Paper.BLOOD else Paper.INK
		-- the word never spills off its card: the card (and the bar) grow to fit it
		local wide = stageWords.AbsoluteSize.X / math.max(barScale.Scale, 0.01)
		local stageW = math.max(if S.phone() then STAGE_W_PHONE else STAGE_W, math.ceil(wide) + 24)
		if stagePlate.Size.X.Offset ~= stageW then
			stagePlate.Size = UDim2.fromOffset(stageW, BAR_H)
			bar.Size = UDim2.fromOffset(stageW + CLOCK_W + LEFT_W + 2 * BAR_GAP, BAR_H)
			place()
		end
		clockText.Text = clock(left)
		clockText.TextColor3 = if stage == "blackout"
				or left <= (if stage == "roam" then 30 else 5)
			then Color3.fromHex("#FF5A5F")
			else Paper.PAPER
		leftText.Text = tostring(workspace:GetAttribute("NightLiving") or 0)
		if voteTick then
			clockPop.Scale = 1.9
		end
		clockPop.Scale += (1 - clockPop.Scale) * math.min(1, dt * 8)
	end)
end

return Hud
