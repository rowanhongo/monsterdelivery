--!strict
-- SideMenu  (client controller)  Skullduggery
--
-- THE LOBBY'S SIDE BUTTONS, in SOCIETY OF SUSPECTS' ORDER (the user, 2026-12-07: "you see that
-- they have like AFK and stuff in the screenshots for the Society of Suspects. So we'll have that
-- to arrange them just in the same order... literally same order, but we'll do our own unique
-- icons"). Down the left edge, centred a little below the middle (the fifteenth pass, 2026-12-07:
-- "make them a bit bigger and try center them a bit lower"), your doubloons on top:
--     [ SHOP ] [ REWARDS ]
--     [ INVENTORY ] [ INVITE ]
--     [ RECORDS ] [ SIT OUT ]
-- Square case-file cards, each icon drawn from shapes (no font glyphs: a symbol font's box once
-- showed instead of a star): a paper shopping bag, a gift box with a red ribbon, a top hat, a
-- skull with a plus, a trophy cup.
--   SHOP and INVENTORY TAKE YOU THERE (the user, 2026-12-07: "if I click items, it should just take
--   me there... If I click shop, it takes me to the shop"): onto that pad in the lobby
--   (services/Lobby), which opens its folder (controllers/Shop, controllers/Wardrobe). The
--   doubloons' + takes you to the shop's DOUBLOONS tab. INVITE opens BRING A FRIEND (SideMenu/
--   invite: the milestone prizes, and its button asks Roblox to invite friends), a FREE HAT badge
--   on the card (the first milestone).
--   SIT OUT keeps you out of the next tours (P too); it was AFK until 2026-12-07 (the user: "AFK
--   has such a bad connotation"). REWARDS opens the daily rewards and RECORDS the missions
--   (controllers/Rewards; SOON stamps until 2026-12-07), each with a red dot while something there
--   waits to be claimed.
-- Shown in the lobby only (not while you're on the tour).

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Net = require(ReplicatedStorage.Shared.net)
local UiSound = require(ReplicatedStorage.Shared.util.UiSound)
local Cosmetics = require(ReplicatedStorage.Shared.config.Cosmetics)
local Paper = require(script.Parent.Night.paper)
local S = require(script.Parent.Night.state)
local Wardrobe = require(script.Parent.Wardrobe)
local Shop = require(script.Parent.Shop)
local Rewards = require(script.Parent.Rewards)
local Icons = require(script.icons)
local Invite = require(script.invite)
local Windows = require(script.Parent.Parent.ui.Windows)
local Club = require(script.Parent.Parent.ui.Club)

local SideMenu = {}

local SIZE = 100 -- a card, px at scale 1 (74 until the fifteenth pass: "make them a bit bigger";
-- 90 till 2026-12-10: "increase the size and make the text like more visible")
-- each card's label strip in its own colour, so they catch the eye (the user, 2026-12-10: "more
-- enticing for them to want to click"): its fill, and its words' colour
-- SHOP IS THE GREEN ONE (the user, 2026-12-16: "compared to the daily rewards, that green is like
-- way more like in my brain I'm thinking to press it more... We make shop green"): green reads as
-- GO, and the shop is where the money is, so it alone is green, on a green-tinted card (the
-- others are plain paper). DAILY REWARDS moved to gold (a prize). INVITE was red for a day, then
-- plain again (the user, 2026-12-16: "I think there are too many [colours]"): red is for the dots.
local STRIPS: { [string]: { Color3 } } = {
	SHOP = { Paper.GREEN, Paper.WHITE },
	REWARDS = { Paper.MUSTARD, Paper.INK },
	INVENTORY = { Color3.fromHex("#2D5FA8"), Paper.WHITE },
	RECORDS = { Paper.INK, Paper.MUSTARD },
}
-- a quiet badge: words on grey (the invite's FREE HAT; the user: "just a text with like a gray
-- background")
local GREY = Color3.fromHex("#6E6A64")
local GAP = 10
local ICON = SIZE / 74 -- the icons are drawn for a 74 px card
-- on a phone (before its shrink): a card's height, and the gold bars'
local PHONE_CARD = 86
local PHONE_BAR = 46
local STICK = 100 -- what the thumbstick takes off a phone's foot, px

local make = Paper.make

local ICONS = Icons.ICONS

function SideMenu.init() end

function SideMenu.start()
	local player = Players.LocalPlayer
	local gui = make("ScreenGui", {
		Name = "SideMenu",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 25,
	}, player:WaitForChild("PlayerGui"))
	local column = make("Frame", {
		Name = "Column",
		AnchorPoint = Vector2.new(0, 0.5),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
	}, gui)
	make(
		"UIListLayout",
		{ Padding = UDim.new(0, GAP), SortOrder = Enum.SortOrder.LayoutOrder },
		column
	)
	local scale = make("UIScale", {}, column)
	-- A PHONE (Night/state's S.phone) HAS ITS OWN ARRANGEMENT (the user, 2026-12-24, with a phone's
	-- screenshot: "that side UI can also be fixed"): the same column, small, its cards shorter and
	-- their words bigger, between Roblox's buttons and the thumbstick. (Two rows of three for an hour;
	-- the user: "really big. I think you can reduce the size and have them go down. I don't like the
	-- way they're like rows of three". Murder Mystery 2's phone lobby does it too: a few small cards
	-- up the left, the stick's corner left alone.)
	local arrange: (boolean) -> () = function() end
	local function fit()
		local vh = workspace.CurrentCamera.ViewportSize.Y
		local phone = S.phone()
		arrange(phone)
		if phone then
			local top = GuiService.TopbarInset.Max.Y + 4
			-- (the stick's ring starts about two thirds of the way down)
			local tall = PHONE_BAR * 2 + PHONE_CARD * 3 + GAP * 4
			scale.Scale = math.clamp((vh * 0.63 - top) / tall, 0.4, 0.55)
			-- in the middle of the gap between them (hung straight off Roblox's buttons it was
			-- "raised too high", the user, 2026-12-24). The stick's ring takes the bottom 100 px.
			local spare = vh - STICK - top - tall * scale.Scale
			column.AnchorPoint = Vector2.zero
			column.Position = UDim2.fromOffset(12, top + math.max(0, spare / 2))
			return
		end
		column.AnchorPoint = Vector2.new(0, 0.5)
		scale.Scale = math.clamp(vh / 900, 0.55, 1)
		-- centred down the left, a little below the middle; never up under Roblox's own buttons
		local bar = GuiService.TopbarInset
		local h = column.AbsoluteSize.Y
		column.Position = UDim2.fromOffset(14, math.max(vh * 0.5 + 30, bar.Max.Y + 12 + h / 2))
	end
	fit()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(fit)
	column:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)

	-- THE DOUBLOONS, at the top of the column: the gold bar with its shine (Night/paper's
	-- Paper.purse; the fifteenth pass, the user of MM2's: "give our currency like a bit of a
	-- shine"), its + to the shop's DOUBLOONS. (Top centre for the thirteenth pass; back here the same
	-- day, the user: "move the coins back to where they used to be")
	local purse, count = Paper.purse(column, {
		Name = "Doubloons",
		LayoutOrder = 0,
		Size = UDim2.fromOffset(SIZE * 2 + GAP, 52),
	}, function()
		UiSound.play(UiSound.CLICK, 1)
		Windows.shutAll()
		Shop.open("DOUBLOONS")
	end)
	local function money()
		local n = tostring(math.floor(player:GetAttribute("Doubloons") or 0))
		local grouped = string.reverse((string.gsub(string.reverse(n), "(%d%d%d)", "%1,")))
		count.Text = (string.gsub(grouped, "^,", ""))
	end
	player:GetAttributeChangedSignal("Doubloons"):Connect(money)
	money()

	-- THE GRID: two to a row
	local grid = make("Frame", {
		Name = "Grid",
		LayoutOrder = 1,
		Size = UDim2.fromOffset(SIZE * 2 + GAP, SIZE * 3 + GAP * 2),
		BackgroundTransparency = 1,
	}, column)
	local cells = make("UIGridLayout", {
		CellSize = UDim2.fromOffset(SIZE, SIZE),
		CellPadding = UDim2.fromOffset(GAP, GAP),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, grid)
	-- (each card's parts, for a phone's sizes)
	type Face = {
		name: string,
		box: Frame,
		icon: UIScale,
		strip: Frame,
		words: TextLabel,
		most: UITextSizeConstraint,
	}
	local faces: { Face } = {}
	-- a corner badge on a card: words on a colour, ink-edged, over the corner
	local function badge(b: GuiObject, text: string, fill: Color3, w: number): Frame
		local f = make("Frame", {
			Name = "Badge",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(1, -w / 2 + 12, 0, 6),
			Size = UDim2.fromOffset(w, 24),
			BackgroundColor3 = fill,
			BorderSizePixel = 0,
			ZIndex = 5,
		}, b)
		make("UICorner", { CornerRadius = UDim.new(0, 4) }, f)
		make("UIStroke", {
			Color = Paper.INK,
			Thickness = 2,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}, f)
		Paper.words(f, {
			Size = UDim2.fromScale(1, 1),
			FontFace = Paper.LABEL,
			TextSize = 16,
			TextColor3 = Paper.WHITE,
			Text = text,
			ZIndex = 6,
		})
		return f
	end
	-- THE SKULL CLUB (config/Club): a strip under the cards, gold on ink, to the shop's TODAY page
	-- where it's sold, with its perks; gone for members and while it's off sale. (A strip, not a
	-- seventh card: the cards are a two-by-three grid of the user's drawn icons.)
	-- (a shining gold button with the doubloon on it and a JOIN badge since 2026-12-19, the user:
	-- "it's not attractive at all. It just looks like something there... I couldn't tell it was
	-- something that was supposed to be clickable"; it was gold words on a flat ink strip)
	local club = Paper.shiny(column, {
		Name = "Club",
		LayoutOrder = 2,
		Size = UDim2.fromOffset(SIZE * 2 + GAP, 52),
	}, "SKULL CLUB", true)
	local join = badge(club, "JOIN", Paper.GREEN, 58)
	club.Activated:Connect(function()
		UiSound.play(UiSound.CLICK, 1)
		Windows.shutAll()
		Shop.open("TODAY")
	end)
	local function clubShown()
		club.Visible = Club.offered()
	end
	Club.onChange(clubShown)
	clubShown()
	local freeHat: Frame? = nil
	local arranged: boolean? = nil
	function arrange(phone: boolean)
		if arranged == phone then
			return
		end
		arranged = phone
		local wide = SIZE * 2 + GAP
		local h = if phone then PHONE_CARD else SIZE
		local bar = if phone then PHONE_BAR else 52
		cells.CellSize = UDim2.fromOffset(SIZE, h)
		grid.Size = UDim2.fromOffset(wide, h * 3 + GAP * 2)
		purse.Size = UDim2.fromOffset(wide, bar)
		club.Size = UDim2.fromOffset(wide, bar)
		-- (up clear of the club's words, which reach the lower bar's top)
		join.Position = UDim2.new(1, -17, 0, if phone then -7 else 6)
		if freeHat then
			freeHat.Visible = not phone -- (it hid the small card's skull; the window says it)
		end
		for _, c in faces do
			c.strip.Size = UDim2.new(1, -8, 0, if phone then 34 else 30)
			c.most.MaxTextSize = if phone then 29 else 21
			c.icon.Scale = if phone then ICON * 0.8 else ICON
			c.box.Position = UDim2.fromScale(0.5, if phone then 0.28 else 0.36)
			if c.name == "REWARDS" then
				-- (its two words would be too small to read)
				c.words.Text = if phone then "REWARDS" else "DAILY REWARDS"
			end
		end
	end

	local function card(k: number, name: string): (TextButton, Frame)
		-- (a cell, so the card can tilt inside the grid)
		local cell =
			make("Frame", { Name = name, LayoutOrder = k, BackgroundTransparency = 1 }, grid)
		local b = make("TextButton", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Paper.PAPER,
			BorderSizePixel = 0,
			AutoButtonColor = true,
			Text = "",
		}, cell)
		make("UICorner", { CornerRadius = UDim.new(0, 4) }, b)
		make(
			"UIStroke",
			{ Color = Paper.INK, Thickness = 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border },
			b
		)
		local box = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.36),
			Size = UDim2.fromOffset(44, 44),
			BackgroundTransparency = 1,
		}, b)
		local icon = make("UIScale", { Scale = ICON }, box)
		local colours = STRIPS[name] or { Paper.INK, Paper.PAPER }
		local strip = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -5),
			Size = UDim2.new(1, -10, 0, 30),
			BackgroundColor3 = colours[1],
			BorderSizePixel = 0,
		}, b)
		make("UIStroke", {
			Color = Paper.INK,
			Thickness = 2,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}, strip)
		-- (REWARDS says it's the daily ones: the user, 2026-12-10, "specify maybe it's daily
		-- rewards so that players know"; shrunk to fit the strip)
		local words = Paper.words(strip, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(1, -6, 1, -4),
			FontFace = Paper.LABEL,
			TextScaled = true,
			TextColor3 = colours[2],
			Text = if name == "REWARDS" then "DAILY REWARDS" else name,
		})
		local most = make("UITextSizeConstraint", { MaxTextSize = 21 }, words)
		table.insert(faces, {
			name = name,
			box = box,
			icon = icon,
			strip = strip,
			words = words,
			most = most,
		})
		return b, box
	end

	for k, name in { "SHOP", "REWARDS", "INVENTORY", "INVITE", "RECORDS" } do
		local b, box = card(k, name)
		ICONS[name](box)
		if name == "SHOP" then
			b.BackgroundColor3 = Color3.fromHex("#D6EBC8")
			-- NEW whenever the stock has changed (every hour, config/Cosmetics.Shop) since you last
			-- had the shop open (controllers/Shop sets the local "ShopSeen"): the user, 2026-12-16,
			-- "whenever it changes, it should write new on it to incentivize players to click on it"
			-- (green like the shop, not red: the user, 2026-12-16, "the new can also be green on the
			-- shop... the red dots... [not on] the shop. For everything else, just have the red dot")
			local new = badge(b, "NEW!", Paper.GREEN, 52)
			local pop = make("UIScale", {}, new)
			local function check()
				local seen = player:GetAttribute("ShopSeen")
				local now = Cosmetics.hour()
				local want = seen ~= now
				if want and not new.Visible then
					pop.Scale = 0.2
					TweenService
						:Create(pop, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 })
						:Play()
				end
				new.Visible = want
			end
			new.Visible = false
			player:GetAttributeChangedSignal("ShopSeen"):Connect(check)
			task.spawn(function()
				while true do
					check()
					task.wait(5)
				end
			end)
			b.Activated:Connect(function()
				UiSound.play(UiSound.CLICK, 1)
				Windows.shutAll()
				Shop.open()
			end)
		elseif name == "INVENTORY" then
			b.Activated:Connect(function()
				UiSound.play(UiSound.CLICK, 1)
				Windows.shutAll()
				Wardrobe.open()
			end)
		elseif name == "INVITE" then
			-- WHAT A FRIEND IS WORTH (the user, 2026-12-08: "what's the benefit of inviting
			-- someone? Maybe it doubles your murder chances and your doubloons"; config/Night.Crew,
			-- services/Night/crew). The badge said x2 until 2026-12-16 ("it should say x2 coins or
			-- something... or if you invite, I think free pet, whichever people would want more")
			-- (FREE HAT since 2026-12-18: the pets went, and the first friend's prize is the HALO)
			freeHat = badge(b, "FREE HAT", GREY, 78)
			-- (the window first, with the prizes; its one button opens Roblox's prompt)
			b.Activated:Connect(function()
				UiSound.play(UiSound.CLICK, 1)
				Windows.shutAll()
				Invite.open()
			end)
		elseif name == "REWARDS" or name == "RECORDS" then
			b.Activated:Connect(function()
				UiSound.play(UiSound.CLICK, 1)
				Rewards.open(name)
			end)
			-- a red dot while something waits to be claimed there
			local dot = make("Frame", {
				Name = "Waiting",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(1, -4, 0, 4),
				Size = UDim2.fromOffset(18, 18),
				BackgroundColor3 = Paper.BLOOD,
				BorderSizePixel = 0,
				ZIndex = 5,
				Visible = false,
			}, b)
			make("UICorner", { CornerRadius = UDim.new(1, 0) }, dot)
			make("UIStroke", { Color = Paper.PAPER, Thickness = 2 }, dot)
			local function check()
				dot.Visible = if name == "REWARDS"
					then Rewards.dailyReady()
					else Rewards.missionsReady()
			end
			player.AttributeChanged:Connect(function(attr)
				if string.sub(attr, 1, 3) == "Rec" or string.sub(attr, 1, 6) == "Reward" then
					check()
				end
			end)
			check()
		end
	end

	-- SIT OUT of the next tours (services/Rounds), OFF or ON in red; called LOBBY on screen (the
	-- user, 2026-12-20: "instead of sit out... call it lobby... that's an easier thing for them to
	-- understand"; it still only keeps you out of the next tours)
	-- (the chair from the user's icon sheet, 2026-12-11; its strip says ON or OFF, red when on)
	local afk, box = card(6, "LOBBY")
	ICONS.SITOUT(box)
	local strip: Frame? = nil
	for _, f in afk:GetChildren() do
		if f:IsA("Frame") and f ~= box then
			strip = f
		end
	end
	local state = strip and strip:FindFirstChildWhichIsA("TextLabel", true)
	local function afkShown()
		local on = player:GetAttribute("Afk") == true
		if state then
			state.Text = if on then "LOBBY: ON" else "LOBBY: OFF"
		end
		if strip then
			strip.BackgroundColor3 = if on then Paper.BLOOD else Paper.INK
		end
		afk.BackgroundColor3 = if on then Color3.fromHex("#F3D2CF") else Paper.PAPER
	end
	player:GetAttributeChangedSignal("Afk"):Connect(afkShown)
	afkShown()
	afk.Activated:Connect(function()
		if player:GetAttribute("InRound") ~= true then
			UiSound.play(UiSound.CLICK, 1)
			Net.fire("SetAfk", player:GetAttribute("Afk") ~= true)
		end
	end)

	fit() -- (every card made: a phone's sizes on them)
	-- the lobby only, once the tour's own screens have gone (Night/state's local "TourShown")
	local function show()
		gui.Enabled = player:GetAttribute("InRound") ~= true
			and player:GetAttribute("TourShown") ~= true
	end
	player:GetAttributeChangedSignal("InRound"):Connect(show)
	player:GetAttributeChangedSignal("TourShown"):Connect(show)
	show()
end

return SideMenu
