--!strict
-- Rewards  (client controller)  Skullduggery
--
-- OWNS: THE REWARDS WINDOW, from the side menu's REWARDS and RECORDS (both were SOON stamps until
--   2026-12-07; the user: "rewards should show the 7-day rewards and records when you achieve give
--   coins as well its basically missions"). One window of paper (Night/paper's Paper.window, the
--   result slip's look, since the fifteenth pass: "we should do it for all the rest of these as
--   well"), its name in ransom letters across its top, the shop's coloured tabs, two of them:
--     DAILY REWARDS  the week's seven days as the shop's photographs: what each pays (the item
--                    itself, or a heap of doubloons), CLAIMED ones washed out, TODAY in green.
--                    One big button: CLAIM DAY n, or the time to the next one. Day 1 is the MINI
--                    SKULL, day 7 a skin you can't buy (config/Rewards).
--     RECORDS        each of your records (services/Records) as a mission line: your number, the
--                    next step and a bar to it, the steps done as pips, and CLAIM +n once reached.
--   services/Rewards pays; everything shown is read from your player's attributes.
--   Rewards.ready() says whether anything is waiting to be claimed (the side menu's red dots).
--   And WELCOME BACK, after a week away: its own window (Rewards/welcome).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.config.Rewards)
local Cosmetics = require(ReplicatedStorage.Shared.config.Cosmetics)
local Net = require(ReplicatedStorage.Shared.net)
local UiSound = require(ReplicatedStorage.Shared.util.UiSound)
local G = require(script.Parent.Night.gallery)
local Paper = require(script.Parent.Night.paper)
local S = require(script.Parent.Night.state)
local Locker = require(script.Parent.Wardrobe.locker)
local Icons = require(script.Parent.SideMenu.icons)
local Windows = require(script.Parent.Parent.ui.Windows)
local welcome = require(script.welcome)

local Rewards = {}

local player = Players.LocalPlayer
local make = G.make

local W = 940 -- (was 760 till 2026-12-19, the user: "it's kind of small, can't really tell what's there")
local H = { DAILY = 690, RECORDS = 620 }
local TABS = { "DAILY REWARDS", "RECORDS" }
-- THE WEEK, BIGGER (2026-12-17; the user, of seven narrow cards: "I don't know what we can do to
-- make it clearer, to like make it bigger"): days 1 to 6 in two rows of three, day 7 one tall card
-- on the right, the week's prize, as most games' seven-day calendars do; each card names what it
-- pays. TILE_H is a row's height.
local TILE_H = 204
local PRIZE_W = 290 -- day 7's width
-- the two tabs' colours (the shop's inks)
local TAB_COLOUR = {
	["DAILY REWARDS"] = Locker.TAB_COLOUR.TODAY,
	RECORDS = Locker.TAB_COLOUR.KNIVES,
}
local NOTE = "Something new to wear every day. Miss a day or two and you keep your place."

local STAT_WORD = {
	Tours = "TOURS",
	Wins = "WINS",
	Caught = "MURDERERS CAUGHT",
	Kills = "MURDERS",
	Earned = "DOUBLOONS EARNED",
	Survived = "MADE IT OUT",
	LastGuest = "LAST GUEST",
	MurderWins = "MURDERER WINS",
	Calls = "VICTIMS CALLED",
	Tasks = "TASKS DONE",
	Picked = "PICKED UP",
}

local showTab: ((string) -> ())? = nil

local function owned(kind: string, id: string): boolean
	local list = player:GetAttribute("Owned")
	if type(list) ~= "string" then
		return false
	end
	for key in string.gmatch(list, "[^,]+") do
		if key == Cosmetics.key(kind, id) then
			return true
		end
	end
	return false
end

-- the steps paid per record ("Tours:1,Wins:0")
local function paid(): { [string]: number }
	local out = {}
	local s = player:GetAttribute("RewardPaid")
	if type(s) == "string" then
		for stat, n in string.gmatch(s, "(%w+):(%d+)") do
			out[stat] = tonumber(n) or 0
		end
	end
	return out
end

local function record(stat: string): number
	local n = player:GetAttribute("Rec" .. stat)
	return if type(n) == "number" then n else 0
end

-- what day `k` of the week pays now: an item (kind, id) or doubloons (in your first week, a day
-- claimed shows the item it gave you, though you own it now; later weeks it gave doubloons)
local function dayPays(k: number, claimed: boolean): (Config.Item?, number)
	local spec = Config.Week[k]
	local item: any = spec.item
	if claimed and item and (player:GetAttribute("RewardWeeks") or 0) == 0 then
		return item, 0
	end
	if spec.week7 then
		local key = player:GetAttribute("RewardWeek7")
		if type(key) == "string" and key ~= "" then
			local kind, id = string.match(key, "^([^/]+)/(.+)$")
			item = if kind and id then { kind = kind, id = id } else nil
		else
			item = nil
		end
	end
	if item and not owned(item.kind, item.id) then
		return item, 0
	end
	return nil, spec.doubloons or spec.instead or 0
end

function Rewards.dailyReady(): boolean
	return player:GetAttribute("RewardReady") == true
end

function Rewards.missionsReady(): boolean
	local done = paid()
	for _, m in Config.Missions do
		local step = m.steps[(done[m.stat] or 0) + 1]
		if step and record(m.stat) >= step.at then
			return true
		end
	end
	return false
end

local SHUT_AFTER = 1.6 -- s after you claim before it goes by itself

-- the side menu's REWARDS ("DAILY REWARDS") and RECORDS ("RECORDS")
function Rewards.open(tab: string)
	if showTab then
		showTab(tab)
	end
end

local function hms(seconds: number): string
	local s = math.max(0, math.floor(seconds))
	return string.format("%02d:%02d:%02d", s // 3600, (s // 60) % 60, s % 60)
end

function Rewards.init() end

function Rewards.start()
	welcome({
		name = "WelcomeBack",
		banner = "WELCOME BACK!",
		hello = function()
			return string.format("Hello again, %s!", player.DisplayName)
		end,
		line = "You've been away a while. Here's a bag of doubloons, just for you.",
		pile = "Pouch",
		attr = "WelcomeBack",
		claim = function()
			Net.fire("Rewards", "back")
		end,
		said = "RewardsSaid",
		saidWhat = "back",
	})
	local gui = make("ScreenGui", {
		Name = "Rewards",
		-- (children over their parents)
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 36,
		Enabled = false,
	}, player:WaitForChild("PlayerGui"))
	-- (a phone's window is drawn shorter, so it shrinks less: Gallery.tall. The week's rows are lower
	-- there, and CLAIM sits on the foot, over the typed line)
	local phone = S.phone()
	local tall = { DAILY = G.tall(H.DAILY), RECORDS = G.tall(H.RECORDS) }
	local tileH = if phone then 128 else TILE_H
	-- THE WINDOW: the result slip's paper (the fifteenth pass: "we should do it for all the rest of
	-- these as well"), its name in ransom letters across its top edge
	local holder, panel = Paper.window(gui, {
		Name = "Window",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.53),
		Size = UDim2.fromOffset(W, tall.DAILY),
	}, W)
	G.fit(holder, W + 40, math.max(tall.DAILY, tall.RECORDS) + 90)
	local titleRow = make("Frame", {
		Name = "Title",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 6),
		-- (the X and the gold bar sit lower, under its ends)
		Size = UDim2.new(1, -2 * 70, 0, 56),
		BackgroundTransparency = 1,
		ZIndex = 6,
	}, panel)
	local title = Paper.ransom(titleRow, 56, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
	})
	local titleFit = make("UIScale", {}, title.frame)
	local function fitTitle()
		local room = titleRow.AbsoluteSize.X * 0.94
		local wide = title.frame.AbsoluteSize.X / math.max(titleFit.Scale, 0.01)
		if room > 0 and wide > 0 then
			-- (only a real change: see Wardrobe/locker's ransom, the re-entrancy loop)
			local want = math.min(1, room / wide)
			if math.abs(want - titleFit.Scale) > 0.005 then
				titleFit.Scale = want
			end
		end
	end
	title.frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		task.defer(fitTitle)
	end)
	-- (a day's card pressed opens it, as the shop's do: Locker.viewer)
	local viewer, closeView = Locker.viewer(panel)
	local function shut()
		closeView()
		gui.Enabled = false
		Windows.closed("Rewards")
	end
	local x = Paper.close(panel, { ZIndex = 7 }, shut)
	local _, purseText = Paper.purse(panel, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -20, 0, 40),
		Size = UDim2.fromOffset(170, 46),
		ZIndex = 7,
	})
	-- THE TWO TABS (the shop's: a colour lit from above, its thing popping out of it)
	local tab = TABS[1]
	local redraw: () -> ()
	local tabUi: { [string]: any } = {}
	-- (up beside the gold bar since 2026-12-19, the room under them going to the cards; starting
	-- past the X, the user: "the X buttons on these pages needs to be adjusted", the first tab sat
	-- under it. The X keeps its size on the screen, so the row follows it)
	local row = make("Frame", {
		Name = "Kinds",
		Position = UDim2.fromOffset(24, 62),
		Size = UDim2.new(1, -48, 0, 60),
		BackgroundTransparency = 1,
		ZIndex = 2,
	}, panel)
	local function pastX()
		local left = math.max(24, math.ceil(x.Position.X.Offset + x.Size.X.Offset + 12))
		row.Position = UDim2.fromOffset(left, 62)
		row.Size = UDim2.new(1, -left - 24, 0, 60)
	end
	pastX()
	x:GetPropertyChangedSignal("Size"):Connect(pastX)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 12),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, row)
	local function icon(name: string): (Frame) -> ()
		return Icons.tab(name, 1.25)
	end
	local function isOpen(name: string): boolean
		return tab == name
	end
	for k, name in TABS do
		tabUi[name] = Locker.tab(
			row,
			k,
			{
				name = name,
				colour = TAB_COLOUR[name],
				draw = icon(if k == 1 then "REWARDS" else "RECORDS"),
			},
			210,
			60,
			function(picked)
				if tab ~= picked then
					tab = picked
					UiSound.play(UiSound.CLICK, 0.8)
					redraw()
				end
			end,
			isOpen
		)
	end
	local function mark()
		for name, it in tabUi do
			Locker.markTab(it, name == tab)
		end
	end
	local body = make("Frame", {
		Name = "Body",
		Position = UDim2.fromOffset(24, 140),
		Size = UDim2.new(1, -48, 1, -140 - 44),
		BackgroundTransparency = 1,
		ZIndex = 2,
	}, panel)
	local note = make("TextLabel", {
		Name = "Foot",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 26, 1, -12),
		Size = UDim2.new(1, -52, 0, 22),
		BackgroundTransparency = 1,
		FontFace = Paper.TYPE,
		TextSize = 15,
		TextColor3 = Paper.FADED,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = NOTE,
		ZIndex = 2,
	}, panel)
	local said: string? = nil -- a "you got..." line over the note for a moment
	local shown = -1 -- the second the clock last showed
	local clock: TextLabel? = nil -- the claim button's words while you wait for tomorrow

	local function clear()
		for _, c in body:GetChildren() do
			c:Destroy()
		end
		clock = nil
		shown = -1
	end

	------------------------------------------------------------------ DAILY REWARDS
	-- the week as seven photographs (the shop's listings): what each day pays on it, DAY n on its
	-- band; TODAY ringed and chipped, CLAIMED ones washed out. One big CLAIM under them.
	local function daily()
		local done = player:GetAttribute("RewardDone")
		done = if type(done) == "number" then done else 0
		local ready = Rewards.dailyReady()
		local gap = 10
		local page = make("Frame", {
			Size = UDim2.new(1, 0, 0, tileH * 2 + gap + 12),
			BackgroundTransparency = 1,
		}, body)
		local leftW = W - 48 - PRIZE_W - gap
		local tw = math.floor((leftW - gap * 2) / 3)
		for k = 1, 7 do
			local claimed = k <= done
			local item, coins = dayPays(k, claimed)
			local today = ready and k == done + 1
			local found = item and Cosmetics.find(item.kind, item.id)
			local col, row = (k - 1) % 3, (k - 1) // 3
			local b = Locker.card(
				{ grid = page } :: any,
				if k == 7
					then { x = leftW + gap, y = 6, w = PRIZE_W, h = tileH * 2 + gap }
					else {
						x = col * (tw + gap),
						y = 6 + row * (tileH + gap),
						w = tw,
						h = tileH,
					},
				{
					kind = if found and item then item.kind else nil,
					item = found,
					draw = if found then nil else Locker.pile("Handful"),
					-- (what it pays on the big band, the day on the chip: the user couldn't read the
					-- names when they were the small word)
					name = if found then string.upper(found.name) else "DOUBLOONS",
					colour = if today
						then Paper.GREEN
						elseif found then (Locker.rarity(found))
						else Locker.TAB_COLOUR.DOUBLOONS,
					priceText = if found then nil else "+" .. coins,
					tag = "DAY " .. k .. (if claimed
						then " · CLAIMED"
						elseif today then " · TODAY"
						elseif k == 7 then " · WEEK'S PRIZE"
						else ""),
					tagInk = if today
						then Paper.GREEN
						elseif k == 7 and not claimed then Paper.BLOOD
						else nil,
					dim = claimed,
					still = true,
				}
			)
			-- PRESSED, IT OPENS (as the shop's and the inventory's cards do): the day's prize big, and
			-- CLAIM on today's
			b.Active = true
			b.Activated:Connect(function()
				UiSound.play(UiSound.CLICK, 1)
				local colour, label = Locker.TAB_COLOUR.DOUBLOONS, "DOUBLOONS"
				if found then
					colour, label = Locker.rarity(found)
				end
				local strip = Locker.open(viewer, {
					kind = if found and item then item.kind else nil,
					item = found,
					draw = if found then nil else Locker.pile("Handful"),
					kicker = label,
					colour = colour,
					name = if found then found.name else coins .. " DOUBLOONS",
					line = if claimed
						then "Claimed on day " .. k .. "."
						elseif today then "Today's reward. It's yours to claim."
						elseif k == 7 then "The week's prize, on day 7."
						else "Day " .. k .. "'s reward. Come back each day.",
				}, closeView)
				local act = G.button(strip, { Size = UDim2.fromScale(1, 1), TextSize = 26 })
				if today then
					act.set("CLAIM DAY " .. k, "green")
					act.button.Activated:Connect(function()
						UiSound.play(UiSound.CLICK, 1)
						Net.fire("Rewards", "daily")
						closeView()
					end)
				else
					act.set(if claimed then "CLAIMED" else "DAY " .. k, "dark")
					act.button.AutoButtonColor = false
				end
			end)
			if today then
				local face = b:FindFirstChild("Face") :: Frame
				local ring = face:FindFirstChildOfClass("UIStroke") :: UIStroke
				ring.Thickness = 4
				ring.Color = Paper.GREEN
			end
		end
		local claim = G.button(body, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, tileH * 2 + gap + (if phone then 16 else 24)),
			Size = UDim2.fromOffset(340, 54),
			TextSize = 22,
		})
		make("UIStroke", {
			Color = Paper.INK,
			Thickness = 2.5,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}, claim.button);
		(claim.button:FindFirstChild("Words") :: TextLabel).TextSize = 22
		claim.button:SetAttribute("First", true) -- (a controller starts on it: ui/Focus)
		if ready then
			claim.set("CLAIM DAY " .. (done + 1), "green")
			claim.button.Activated:Connect(function()
				UiSound.play(UiSound.CLICK, 1)
				Net.fire("Rewards", "daily")
			end)
		else
			claim.set("", "dark")
			clock = claim.button:FindFirstChild("Words") :: TextLabel
		end
	end

	------------------------------------------------------------------ RECORDS
	-- each record a typed slip: your number big, the mission, a bar to its next step, the steps
	-- done as pips, CLAIM +n once reached
	local function records()
		local scroll = make("ScrollingFrame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 6,
			ScrollBarImageColor3 = Paper.INK,
			ScrollBarImageTransparency = 0.35,
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollingDirection = Enum.ScrollingDirection.Y,
		}, body)
		make("UIPadding", {
			PaddingTop = UDim.new(0, 2),
			PaddingLeft = UDim.new(0, 2),
			PaddingBottom = UDim.new(0, 10),
		}, scroll)
		make("UIListLayout", {
			Padding = UDim.new(0, 12),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}, scroll)
		local done = paid()
		for k, m in Config.Missions do
			local have = record(m.stat)
			local n = done[m.stat] or 0
			local step = m.steps[n + 1]
			local reached = step ~= nil and have >= step.at
			-- (the slip and its hard shadow in a holder: the list lays out holders)
			-- (the ones to claim first, the ones done last)
			local slot = make("Frame", {
				LayoutOrder = k + (if reached then 0 elseif step then 100 else 200),
				Size = UDim2.new(1, -16, 0, 80),
				BackgroundTransparency = 1,
			}, scroll)
			make("Frame", {
				Name = "Shadow",
				Position = UDim2.fromOffset(4, 5),
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = Color3.new(0, 0, 0),
				BackgroundTransparency = 0.7,
				BorderSizePixel = 0,
				ZIndex = 1,
			}, slot)
			local card = make("Frame", {
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = Paper.WHITE,
				BorderSizePixel = 0,
				ZIndex = 2,
			}, slot)
			G.corner(card, 4)
			make("UIStroke", {
				Color = if reached then Paper.GREEN else Paper.INK,
				Thickness = if reached then 3 else 2,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}, card)
			-- your number, big, its record under it
			make("TextLabel", {
				Position = UDim2.fromOffset(16, 6),
				Size = UDim2.fromOffset(130, 40),
				BackgroundTransparency = 1,
				FontFace = Paper.LABEL,
				TextSize = 34,
				TextColor3 = Paper.INK,
				TextXAlignment = Enum.TextXAlignment.Left,
				Text = Locker.commas(have),
			}, card)
			make("TextLabel", {
				Position = UDim2.fromOffset(16, 48),
				Size = UDim2.fromOffset(148, 20),
				BackgroundTransparency = 1,
				FontFace = Paper.LABEL,
				TextSize = 18,
				TextColor3 = Paper.FADED,
				TextXAlignment = Enum.TextXAlignment.Left,
				Text = STAT_WORD[m.stat] or string.upper(m.stat),
			}, card)
			-- the mission: its words, the bar to its next step, the steps done as pips
			local words = make("TextLabel", {
				Position = UDim2.fromOffset(166, 10),
				Size = UDim2.new(1, -166 - 160, 0, 22),
				BackgroundTransparency = 1,
				FontFace = Paper.TYPE,
				TextSize = 17,
				TextScaled = true,
				TextColor3 = Paper.INK,
				TextXAlignment = Enum.TextXAlignment.Left,
				Text = if step
					then string.format("%s: %s", m.title, Locker.commas(step.at))
					else m.title,
			}, card)
			make("UITextSizeConstraint", { MaxTextSize = 17 }, words)
			local well = make("Frame", {
				Position = UDim2.fromOffset(166, 40),
				Size = UDim2.fromOffset(190, 10),
				BackgroundColor3 = Color3.fromHex("#E2D6BE"),
				BorderSizePixel = 0,
			}, card)
			G.corner(well, 5)
			make("UIStroke", { Color = Paper.INK, Thickness = 1.5 }, well)
			local share = if step then math.clamp(have / step.at, 0, 1) else 1
			local fill = make("Frame", {
				Size = UDim2.fromScale(share, 1),
				BackgroundColor3 = if reached or step == nil then Paper.GREEN else Paper.MUSTARD,
				BorderSizePixel = 0,
				Visible = share > 0,
			}, well)
			G.corner(fill, 5)
			make("TextLabel", {
				Position = UDim2.fromOffset(364, 35),
				Size = UDim2.fromOffset(90, 20),
				BackgroundTransparency = 1,
				FontFace = Paper.LABEL,
				TextSize = 18,
				TextColor3 = Paper.FADED,
				TextXAlignment = Enum.TextXAlignment.Left,
				Text = if step
					then string.format(
						"%s / %s",
						Locker.commas(math.min(have, step.at)),
						Locker.commas(step.at)
					)
					else "",
			}, card)
			for s = 1, #m.steps do
				local pip = make("Frame", {
					Position = UDim2.fromOffset(166 + (s - 1) * 16, 59),
					Size = UDim2.fromOffset(10, 10),
					BackgroundColor3 = if s <= n then Paper.INK else Paper.WHITE,
					BorderSizePixel = 0,
				}, card)
				G.corner(pip, 5)
				make("UIStroke", { Color = Paper.INK, Thickness = 1.5 }, pip)
			end
			-- CLAIM +n once reached; else what it will pay; ALL DONE at the end
			local b = G.button(card, {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -14, 0.5, 0),
				Size = UDim2.fromOffset(134, 44),
			})
			make("UIStroke", {
				Color = Paper.INK,
				Thickness = 2.5,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}, b.button);
			(b.button:FindFirstChild("Words") :: TextLabel).TextSize = 21
			if step == nil then
				b.set("ALL DONE", "dark")
			elseif reached then
				b.set("CLAIM  +" .. step.pay, "green")
				local stat = m.stat
				b.button.Activated:Connect(function()
					UiSound.play(UiSound.CLICK, 1)
					Net.fire("Rewards", "mission", stat)
				end)
			else
				b.set("PAYS  +" .. step.pay, "dark")
			end
		end
	end

	redraw = function()
		mark()
		clear()
		local isDaily = tab == TABS[1]
		holder.Size = UDim2.fromOffset(W, if isDaily then tall.DAILY else tall.RECORDS)
		note.Visible = not (phone and isDaily)
		title.set(if isDaily then "DAILY REWARDS" else "RECORDS", "bright")
		task.defer(fitTitle)
		if isDaily then
			daily()
		else
			records()
		end
		purseText.Text = Locker.commas(player:GetAttribute("Doubloons") or 0)
		if said == nil then
			note.Text = if isDaily
				then NOTE
				else "Every record is a mission. Claim a step and the next one comes up."
			note.TextColor3 = Paper.FADED
		end
	end

	showTab = function(name: string)
		tab = if name == "RECORDS" then TABS[2] else TABS[1]
		-- (one window at a time: the shop's or the inventory's goes)
		Windows.opened("Rewards", function()
			gui.Enabled = false
		end, if name == "RECORDS" then "records" else "daily")
		if not gui.Enabled then
			-- (it pops up from below, never just there)
			holder.Position = UDim2.fromScale(0.5, 1.4)
			TweenService:Create(
				holder,
				TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
				{ Position = UDim2.fromScale(0.5, 0.53) }
			):Play()
		end
		gui.Enabled = true
		redraw()
		UiSound.play(UiSound.CLICK, 0.8)
	end
	-- claimed: a beat to see it stamped, then the window goes by itself
	player:GetAttributeChangedSignal("RewardReady"):Connect(function()
		if player:GetAttribute("RewardReady") == false and gui.Enabled and tab == TABS[1] then
			task.delay(SHUT_AFTER, function()
				if gui.Enabled and tab == TABS[1] then
					shut()
				end
			end)
		end
	end)

	for _, attr in
		{
			"RewardDone",
			"RewardReady",
			"RewardPaid",
			"RewardWeek7",
			"Owned",
			"Doubloons",
		}
	do
		player:GetAttributeChangedSignal(attr):Connect(function()
			if gui.Enabled then
				redraw()
			end
		end)
	end
	for _, m in Config.Missions do
		player:GetAttributeChangedSignal("Rec" .. m.stat):Connect(function()
			if gui.Enabled and tab == TABS[2] then
				redraw()
			end
		end)
	end
	-- IT OPENS BY ITSELF AFTER YOUR FIRST TOUR (the user, 2026-12-19: "maybe it should just pop
	-- up after people's first game... sometimes people join and then [a] round is starting"; it
	-- opened as you arrived till then, Rewards.greet, and a tour starting took you from it). Once
	-- you're back in the lobby and the tour's end has played out: once a visit. The side menu's red
	-- dot says it's there before that. Never on top of another window (the user, 2026-12-09: "the
	-- rewards as well, like it opening on top is super annoying"): it waits till the shop or the
	-- inventory is shut, and for your arrival (controllers/Arrival)
	local opened = false
	local toured = false -- a tour of this visit's taken you (and it's back in the lobby after)
	local function offer()
		if player:GetAttribute("InRound") == true then
			toured = true
		end
		if
			opened
			or not toured
			or not Rewards.dailyReady()
			-- (the free gun's ask has this trip back to the lobby; this one waits for the next:
			-- controllers/FreeGun)
			or player:GetAttribute("RewardAsk") == true
			or player:GetAttribute("InRound") == true
			or player:GetAttribute("Arriving") == true
		then
			return
		end
		opened = true
		task.delay(3, function()
			Windows.whenFree(function()
				local show = showTab
				if
					show
					and Rewards.dailyReady()
					and player:GetAttribute("InRound") ~= true
					and player:GetAttribute("Arriving") ~= true
					and not gui.Enabled
				then
					show(TABS[1])
				else
					opened = false
				end
			end)
		end)
	end
	player:GetAttributeChangedSignal("RewardReady"):Connect(offer)
	player:GetAttributeChangedSignal("InRound"):Connect(offer)
	player:GetAttributeChangedSignal("Arriving"):Connect(offer)

	Net.on("RewardsSaid", function(what: any, got: any)
		-- (the welcome back's gift answers its own window: Rewards/welcome)
		if type(got) ~= "table" or what == "back" then
			return
		end
		UiSound.play(UiSound.COIN, 1)
		local line
		if what == "daily" and got.id then
			local item = Cosmetics.find(got.kind, got.id)
			line = string.format(
				"Day %d: the %s is yours, and you're wearing it. Take it off in your Inventory.",
				got.day or 1,
				item and item.name or "prize"
			)
		elseif what == "daily" then
			line = string.format("Day %d: +%d doubloons.", got.day or 1, got.doubloons or 0)
		else
			line = string.format("Mission done: +%d doubloons.", got.doubloons or 0)
		end
		said = line
		note.Text = line
		note.TextColor3 = Color3.fromHex("#2E7D3E")
		task.delay(4, function()
			if said == line then
				said = nil
				if gui.Enabled then
					redraw()
				end
			end
		end)
	end)
	-- the wait to the next daily reward, ticking; off on the tour
	RunService.RenderStepped:Connect(function()
		if gui.Enabled and player:GetAttribute("InRound") == true then
			shut()
		end
		if gui.Enabled and clock then
			local _, nextDay = Cosmetics.today(workspace:GetServerTimeNow())
			local left = nextDay - workspace:GetServerTimeNow()
			local sec = math.floor(left)
			if sec ~= shown then
				shown = sec
				clock.Text = "NEXT REWARD IN  " .. hms(left)
			end
		end
	end)
end

return Rewards
