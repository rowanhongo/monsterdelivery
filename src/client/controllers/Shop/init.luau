--!strict
-- Shop  (client controller)  Skullduggery
--
-- OWNS: THE SHOP on this screen (the user, 2026-12-07: "when I go to the shop, that's where I can
--   buy doubloon packs... the shop resets, like Rivals"). services/Shop says what's in it.
--   * THE PAD (Wardrobe/pad): a red half pad, glowing, before the stall's counter, SHOP floating
--     big over it. Stand on it, or press the side menu's SHOP (which brings you here:
--     services/Lobby), and the window opens; step off (or the X) and it closes.
--   * THE SHOP (Wardrobe/locker): Murder Mystery 2's shop on the result slip's paper (the fifteenth
--     pass, 2026-12-07). The tabs across the top: TODAY, DOUBLOONS, one per kind. Your doubloons
--     top right, on the gold bar with its shine; its + opens DOUBLOONS.
--   * TODAY IS THE SHOP FRONT: FOR SALE NOW, the hour's rarest thing big, the rest stacked beside
--     it, and when the stock turns in a pill (a new stock every hour). The doubloon packs were
--     under it till 2026-12-19 ("doubloons has its own page. Doesn't make sense to have them
--     squeeze").
--   * A KIND'S TAB (HATS, KNIVES, REVOLVERS: "for the hats and pets as well... not just in a
--     straight line"): that kind's stock laid out the same way, the rarest big (Locker.bento).
--   * DOUBLOONS: the TREASURY big on the left, the other four stacked on the right, each one's
--     doubloons in big gold numbers.
--   * A LISTING PRESSED opens it with BUY (price); a press asks BUY FOR (price) in red, a second
--     buys, and it's worn at once ("auto equip it for me, and then tell me"); one press since
--     2026-12-19. A pack pressed opens Roblox's prompt at once (SOON while its product isn't made). The foot counts down to the new
--     stock, or says what just happened. Rarer things turn up less often.
--   * NEW THINGS (config/Cosmetics `new`; the user, 2026-12-26: "you can just add them to the shop...
--     these ones you can just buy directly with doubloons"): always for sale, first on TODAY, and
--     among their kind's tab. (They were an event's, with a window and candy canes of its own, for
--     its first hour.)
--   Buying is services/Wardrobe's "buy" (checks the stock and your doubloons).

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Cosmetics = require(ReplicatedStorage.Shared.config.Cosmetics)
local Layout = require(ReplicatedStorage.Shared.config.LobbyLayout)
local Net = require(ReplicatedStorage.Shared.net)
local UiSound = require(ReplicatedStorage.Shared.util.UiSound)
local G = require(script.Parent.Night.gallery)
local Paper = require(script.Parent.Night.paper)
local Pad = require(script.Parent.Wardrobe.pad)
local Locker = require(script.Parent.Wardrobe.locker)
local Icons = require(script.Parent.SideMenu.icons)
local FreeGun = require(script.Parent.FreeGun)
local Windows = require(script.Parent.Parent.ui.Windows)
local Price = require(script.Parent.Parent.ui.Price)
local Club = require(script.Parent.Parent.ui.Club)
local ClubConfig = require(ReplicatedStorage.Shared.config.Club)
local NightConfig = require(ReplicatedStorage.Shared.config.Night)
local Track = require(script.Parent.Parent.ui.Track)

local Shop = {}

local player = Players.LocalPlayer
local make = G.make
local PAD = Layout.ShopPad

local wantTab: string? = nil -- the tab to open on next (the purse's + asks for DOUBLOONS)
local wantFrom: string? = nil -- (for the analytics: opened from the side menu or the purse's +)

local function owned(kind: string, id: string): boolean
	local item = Cosmetics.find(kind, id)
	if item == nil then
		return false
	end
	if Cosmetics.free(item) then
		return true
	end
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

-- the rarest first, then the dearest
local function rank(item: any): number
	return Cosmetics.Rarities[item.rarity or "Common"].rank
end

type Stocked = { kind: string, id: string, item: any }

-- your stock this hour, as services/Shop published it on you ("ShopStock")
local function stock(): { Stocked }
	local out = {}
	local s = player:GetAttribute("ShopStock")
	if type(s) == "string" then
		for key in string.gmatch(s, "[^,]+") do
			local kind, id = string.match(key, "^([^/]+)/(.+)$")
			local item = kind and id and Cosmetics.find(kind, id)
			if kind and id and item then
				table.insert(out, { kind = kind, id = id, item = item })
			end
		end
	end
	table.sort(out, function(a, b)
		local ra, rb = rank(a.item), rank(b.item)
		if ra ~= rb then
			return ra > rb
		end
		return a.item.price > b.item.price
	end)
	return out
end

-- the new things, always for sale (config/Cosmetics): of one kind, or all of them
local function fresh(kind: string?): { Stocked }
	local out = {}
	for _, k in Cosmetics.Kinds do
		if kind == nil or k.kind == kind then
			for _, item in (Cosmetics :: any)[k.kind] do
				if item.new then
					table.insert(out, { kind = k.kind, id = item.id, item = item })
				end
			end
		end
	end
	return out
end

local function hms(seconds: number): string
	local s = math.max(0, math.floor(seconds))
	if s < 3600 then
		return string.format("%d:%02d", s // 60, s % 60)
	end
	return string.format("%d:%02d:%02d", s // 3600, (s // 60) % 60, s % 60)
end

local TODAY = "TODAY"
local DOUBLOONS = "DOUBLOONS"

-- THE PACKS' LOOK: each one's heap is its own picture (config/ItemIcons.Piles, by its id), and the
-- ribbons on the bestsellers
local RIBBON = { Vault = "MOST POPULAR", Treasury = "BEST VALUE" }

local function packOf(id: string): (any, number)
	for k, p in Cosmetics.Packs do
		if p.id == id then
			return p, k
		end
	end
	error("no pack " .. id)
end

local TAB_COLOUR = Locker.TAB_COLOUR

-- Shop/buildPanel: the window (Wardrobe/locker), its redraw (on a tab: TODAY, a kind's label or
-- DOUBLOONS), and where the clock goes
local function buildPanel(close: () -> ()): (ScreenGui, (string?) -> (), (string, string) -> ())
	local gui = make("ScreenGui", {
		Name = "Shop",
		-- (children over their parents: the item view's slip over its dim, Wardrobe/locker)
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 35,
		Enabled = false,
	}, player:WaitForChild("PlayerGui"))
	-- the tabs: TODAY (the shop front), one per kind, and the packs
	-- (DOUBLOONS straight after TODAY, before the kinds: the user, 2026-12-08, "doubloons shouldn't
	-- be at the end of the shop, should be before the hats, pets, knives, and revolvers")
	local tabs: { Locker.Tab } = {
		{ name = TODAY, colour = TAB_COLOUR.TODAY, draw = Icons.tab("TODAY") },
		{ name = DOUBLOONS, colour = TAB_COLOUR.DOUBLOONS, draw = Icons.tab("DOUBLOONS") },
	}
	local kindOf: { [string]: string } = {}
	for _, spec in Cosmetics.Kinds do
		table.insert(tabs, {
			name = spec.label,
			colour = TAB_COLOUR[spec.label] or G.NIGHT_3,
			draw = Icons.tab(spec.label),
		})
		kindOf[spec.label] = spec.kind
	end
	local tab = TODAY
	local openKey: string? = nil -- the item open in the item view
	local news: string? = nil -- a message along the foot, for now
	local newsBad = false
	local clockText: { [string]: string } = {} -- "day" and "hour": when each stock turns
	local redraw: () -> ()
	local function pick(t: string)
		if tab ~= t then
			tab = t
			openKey = nil
			Track.send("shop_tab", t)
			UiSound.play(UiSound.CLICK, 0.8)
			redraw()
		end
	end
	local l = Locker.build(gui, {
		title = "Shop",
		tabs = tabs,
		column = false,
		purse = true,
		plus = function()
			UiSound.play(UiSound.CLICK, 1)
			pick(DOUBLOONS)
		end,
		wearing = false,
		w = 840,
		h = 620,
		right = false,
		pick = pick,
		close = close,
	})
	local function shut()
		openKey = nil
		Locker.shut(l)
	end
	l.view.Activated:Connect(shut)
	local function foot()
		l.foot.Text = news
			or string.format("Your shop gets a new stock in %s.", clockText.hour or "-")
		l.foot.TextColor3 = if news == nil
			then Color3.fromHex("#6B5E4E")
			elseif newsBad then G.BLOOD
			else Color3.fromHex("#2E7D3E")
	end

	-- an item of the day's stock, open in the item view, with BUY
	local function view(kind: string, id: string)
		local item = Cosmetics.find(kind, id)
		if item == nil then
			return
		end
		local colour, label = Locker.rarity(item)
		local have = owned(kind, id)
		Track.once("shop:item:" .. kind .. ":" .. id, "shop_item", kind, label)
		local act = Locker.open(l, {
			kind = kind,
			item = item,
			kicker = label,
			colour = colour,
			name = item.name,
			line = if have
				then "Yours. Wear it or take it off in your Inventory."
				elseif item.new then "New in the shop. Bought, it goes on at once."
				else "In today's stock. Bought, it goes on at once.",
		}, shut)
		-- ONE PRESS BUYS (the user, 2026-12-19: the button "doesn't focus on the buy for 1,400"):
		-- green, BUY and the price big on it; opening the item was the thinking (was BUY in brass,
		-- then BUY FOR in red, a second press to buy)
		local b = G.button(act, { Size = UDim2.fromScale(1, 1) })
		if have then
			b.set("OWNED", "dark")
		else
			Locker.price(b, "BUY", item.price, "green")
		end
		b.button.Activated:Connect(function()
			if have then
				return
			end
			-- NOT ENOUGH: straight to the doubloons (the user, 2026-12-17: "if I don't have enough
			-- coins, it should now take me to the shop so that I can buy")
			local purse = player:GetAttribute("Doubloons")
			local short = item.price - (if type(purse) == "number" then purse else 0)
			if short > 0 then
				shut()
				pick(DOUBLOONS)
				local said = string.format(
					"You need %s more doubloons for %s.",
					Locker.commas(short),
					item.name
				)
				news, newsBad = said, true
				foot()
				task.delay(5, function()
					if news == said then
						news = nil
						foot()
					end
				end)
				return
			end
			UiSound.play(UiSound.CLICK, 1)
			Net.fire("Wardrobe", "buy", kind, id)
		end)
	end

	-- one pack's listing at `r` (`banner`: the big one). ONE PRESS, ROBLOX'S PROMPT (the user,
	-- 2026-12-19: "it opens now again an extra page, which is increasing friction. As soon as
	-- they've clicked... have it now do the Roblox pop up... immediately"): a press anywhere on the
	-- pack asks services/Shop to prompt the purchase (it was an item view first, then its button)
	local function pack(r: Locker.Rect, id: string, banner: boolean)
		local p = packOf(id)
		local ready = p.product ~= 0
		local b = Locker.pack(l, r, {
			name = p.name,
			doubloons = p.doubloons,
			price = if ready then Price.text(p.product, p.robux) else "SOON",
			ready = ready,
			ribbon = RIBBON[p.id],
			pile = p.id,
		}, banner)
		b.Activated:Connect(function()
			UiSound.play(UiSound.CLICK, 1)
			if ready then
				Net.fire("ShopPack", p.id)
			end
		end)
	end

	-- one thing for sale at `r`; pressed, it opens with BUY
	local function listing(e: Stocked, r: Locker.Rect)
		local key = Cosmetics.key(e.kind, e.id)
		local have = owned(e.kind, e.id)
		local colour, label = Locker.rarity(e.item)
		local card = Locker.card(l, r, {
			kind = e.kind,
			item = e.item,
			name = e.item.name,
			colour = colour,
			word = Locker.KIND_WORD[e.kind],
			price = if have then nil else e.item.price,
			tag = if have then "OWNED" else nil,
			ribbon = label,
			dim = have,
		})
		card.Activated:Connect(function()
			openKey = key
			UiSound.play(UiSound.CLICK, 0.7)
			redraw()
		end)
		if openKey == key then
			view(e.kind, e.id)
		end
	end

	-- the hour's stock, or one kind's with its new things, the rarest big, from `y`. Returns the y
	-- under it.
	local function stockOf(y: number, kind: string?): number
		local list = if kind then fresh(kind) else {}
		for _, e in stock() do
			if kind == nil or e.kind == kind then
				table.insert(list, e)
			end
		end
		table.sort(list, function(a, b)
			if rank(a.item) ~= rank(b.item) then
				return rank(a.item) > rank(b.item)
			end
			return a.item.price > b.item.price
		end)
		if #list == 0 then
			return Locker.empty(
				l,
				y,
				"None of these in your stock this hour. A new stock every hour."
			)
		end
		return Locker.bento(l, y, #list, function(k, r)
			listing(list[k], r)
		end)
	end

	-- THE NEW THINGS, a column a kind, a row a set
	local NEW_H = 176
	local function newOnes(y: number): number
		local w = math.floor((l.width - Locker.GAP * (#Cosmetics.Kinds - 1)) / #Cosmetics.Kinds)
		local rows = 0
		for c, k in Cosmetics.Kinds do
			for row, e in fresh(k.kind) do
				rows = math.max(rows, row)
				listing(e, {
					x = (c - 1) * (w + Locker.GAP),
					y = y + (row - 1) * (NEW_H + Locker.GAP),
					w = w,
					h = NEW_H,
				})
			end
		end
		return y + rows * (NEW_H + Locker.GAP)
	end

	-- EVERYTHING THERE IS OF A KIND, under its stock, like a case's "you could get" (the user,
	-- 2026-12-17: "They can see what's on sale today, but they can check what all the other items
	-- that are available. Like you know how in a case you can see what you're going to get"):
	-- every item of the kind, commonest first: IN STOCK (bought from here), OWNED, or stamped NO
	-- STOCK with its price for when it turns up; the daily rewards' own at the end. No odds (the
	-- user, 2026-12-17: "make sure like people can't see the rates or what's coming next"): those
	-- are the server's (services/Shop/stock), and so is each player's stock.
	local function sellable(item: any): boolean
		return item.price > 0 and not item.reward and not item.invite
	end

	-- one not in stock (or yours, or a reward), open in the item view
	local function viewAbsent(kind: string, item: any)
		local colour, label = Locker.rarity(item)
		local have = owned(kind, item.id)
		local act = Locker.open(l, {
			kind = kind,
			item = item,
			kicker = label,
			colour = colour,
			name = item.name,
			line = if have
				then "Yours. Wear it or take it off in your Inventory."
				elseif item.fan then "Never sold: free for liking and favoriting the game."
				elseif item.reward then "Never sold: won from the daily rewards."
				else "Not in your shop right now. "
					.. Locker.commas(item.price)
					.. " doubloons when it turns up: the stock turns every hour.",
		}, shut)
		local free = item.fan and not have
		local b =
			G.button(act, { Size = UDim2.fromScale(1, 1), TextSize = if free then 34 else nil })
		if free then
			b.set("GET IT FREE", "green")
			b.button.Activated:Connect(function()
				UiSound.play(UiSound.CLICK, 1)
				Windows.shutAll()
				FreeGun.open("shop")
			end)
			return
		end
		b.set(
			if have then "OWNED" elseif item.reward then "DAILY REWARD" else "NOT IN STOCK",
			"dark"
		)
	end

	-- THE ODDS, a chip a tier: each of the hour's picks' chance of each (services/Shop publishes
	-- them on workspace "ShopOdds"). Not owed (Roblox's paid random items policy covers paying for
	-- a random outcome; here you see exactly what you buy), but players like knowing (the user,
	-- 2026-12-17: "we can show the rate because people sometimes really like that").
	local function odds(y: number): number
		local s = workspace:GetAttribute("ShopOdds")
		if type(s) ~= "string" then
			return y
		end
		-- (just the chips: the user, "remove that every each of your four picks... just leave the
		-- rates there")
		local row = make("Frame", {
			Name = "Odds",
			Position = UDim2.fromOffset(0, y),
			Size = UDim2.fromOffset(l.width, 26),
			BackgroundTransparency = 1,
		}, l.grid)
		make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}, row)
		for t, p in string.gmatch(s, "(%a+)=([%d%.]+)") do
			local r = Cosmetics.Rarities[t]
			if r then
				Locker.chip(
					row,
					{ LayoutOrder = r.rank },
					Color3.fromHex(r.colour),
					r.label .. " " .. p .. "%",
					14
				)
			end
		end
		return y + 26 + 14
	end

	local function catalogue(y: number, kind: string, label: string): number
		y = Locker.heading(l, y + 14, "ALL " .. label)
		y = odds(y)
		-- every item, commonest first and the rarest last, rewards in among their own tier (the
		-- user, 2026-12-17: "People always think the rarer ones should be at the end")
		local list = {}
		for _, item in (Cosmetics :: any)[kind] :: { any } do
			if sellable(item) or item.reward or item.fan or Cosmetics.free(item) then
				table.insert(list, item)
			end
		end
		table.sort(list, function(a, b)
			if rank(a) ~= rank(b) then
				return rank(a) < rank(b)
			end
			if a.price ~= b.price then
				return a.price < b.price
			end
			return a.name < b.name
		end)
		local stocked: { [string]: boolean } = {}
		for _, e in stock() do
			stocked[Cosmetics.key(e.kind, e.id)] = true
		end
		for _, e in fresh(kind) do
			stocked[Cosmetics.key(e.kind, e.id)] = true
		end
		return Locker.rows(l, y, #list, Locker.CARD, function(k, r)
			local item = list[k]
			local key = Cosmetics.key(kind, item.id)
			local have = owned(kind, item.id)
			local colour = Locker.rarity(item)
			local buyable = stocked[key] and not have
			local card = Locker.card(l, r, {
				kind = kind,
				item = item,
				name = item.name,
				colour = colour,
				price = if have or item.reward or item.fan then nil else item.price,
				tag = if buyable then "IN STOCK" elseif item.fan and not have then "FREE" else nil,
				tagInk = if item.fan and not have then Paper.GREEN else nil,
				ring = if buyable or (item.fan and not have) then Paper.GREEN else nil,
				stamp = if have
					then "OWNED"
					elseif item.reward then "REWARD"
					elseif item.fan then nil
					elseif not buyable then "NO STOCK"
					else nil,
				stampInk = if have
					then Paper.GREEN
					elseif item.reward then Color3.fromHex("#C99A22")
					else nil,
				faded = not buyable and not (item.fan and not have),
			})
			card.Activated:Connect(function()
				openKey = "all:" .. key
				UiSound.play(UiSound.CLICK, 0.7)
				redraw()
			end)
			if openKey == "all:" .. key then
				if stocked[key] and not have then
					view(kind, item.id)
				else
					viewAbsent(kind, item)
				end
			end
		end)
	end

	local GAP = Locker.GAP
	local BLOCK = 300 -- the shop front's blocks' height

	-- a section's heading with when it turns in an ink pill beside it (`which`: "day" or "hour")
	local clocks: { [string]: TextLabel } = {}
	local function stockHeading(y: number, text: string, which: string): number
		local under = Locker.heading(l, y, text)
		local pill = make("Frame", {
			Name = "Turns",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromOffset(l.width, y + 1),
			Size = UDim2.fromOffset(190, 32),
			BackgroundColor3 = if which == "hour" then Paper.BLOOD else Paper.INK,
			BorderSizePixel = 0,
			ZIndex = 3,
		}, l.grid)
		G.corner(pill, 16)
		clocks[which] = make("TextLabel", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			FontFace = Paper.LABEL,
			TextSize = 17,
			TextColor3 = if which == "hour" then Paper.WHITE else Color3.fromHex("#F2C94C"),
			Text = "NEW IN " .. (clockText[which] or ""),
			ZIndex = 4,
		}, pill)
		return under
	end

	-- TODAY: this hour's stock
	local function front()
		-- (plain words since 2026-12-17, the user: "your stock... I don't know if kids will
		-- understand that", and the coins' part "should be direct")
		-- YOUR STOCK first, new every hour (in a red pill: worth a look between tours), and the odds;
		-- the doubloons under it (2026-12-18, the user: "people should see the for sale now first...
		-- because doubloons also has its own tab")
		-- THE SKULL CLUB first (config/Club; the subscription the first offer in the shop, the way
		-- Bloxburg and Slap Battles sell theirs): a press opens Roblox's subscribe prompt; MEMBER
		-- once you are; not there while it's off sale
		-- (the new things before it: what the sky over the stall sent you in for)
		local y = newOnes(Locker.heading(l, 0, "NEW IN THE SHOP")) + 14
		if Club.offered() and not Club.member() then
			Track.once("shop:SkullClub", "offer_seen", "SkullClub", "shop")
		end
		if Club.offered() or Club.member() then
			local card = Locker.club(l, { x = 0, y = y, w = l.width, h = 170 }, {
				price = Club.price(),
				member = Club.member(),
				perks = {
					string.format("+%s DOUBLOONS EVERY MONTH", Locker.commas(ClubConfig.monthly)),
					string.format("x%d DOUBLOONS FROM EVERY TOUR", ClubConfig.pay),
					string.format("[%s] TAG IN CHAT", ClubConfig.tag),
				},
			})
			card.Activated:Connect(function()
				UiSound.play(UiSound.CLICK, 1)
				if not Club.member() then
					Club.prompt()
				end
			end)
			y += 170 + 18
		end
		y = stockHeading(y, "FOR SALE NOW", "hour")
		y = odds(y)
		-- (no doubloons under it since 2026-12-19, the user: "just remove that doubloons part...
		-- doubloons has its own page. Doesn't make sense to have them squeeze")
		y = stockOf(y, nil) + 14
		Locker.finish(l, y)
	end

	-- THE 2X DOUBLOONS PASS (config/Night.Double; the user, 2026-12-21: "premium players get X2
	-- doubloons... we also make a game pass for it"): across the top of DOUBLOONS, the Skull Club's
	-- card (Locker.club) with the coin chest; a press opens Roblox's pass prompt, OWNED once yours.
	-- Not there till the pass exists (in Studio it shows SOON, to look at). Returns its height.
	local PASS_H = 150
	local function passCard(): number
		local D = NightConfig.Double
		local ready = D.pass ~= 0
		if not ready and not RunService:IsStudio() then
			return 0
		end
		local have = player:GetAttribute("DoublePass") == true
		local card = Locker.club(l, { x = 0, y = 0, w = l.width, h = PASS_H }, {
			title = "2X DOUBLOONS",
			pile = "Chest",
			price = if ready then Price.text(D.pass, D.robux, Enum.InfoType.GamePass) else "SOON",
			member = have,
			have = "OWNED",
			note = "BUY ONCE. YOURS FOREVER.",
			perks = { "x2 DOUBLOONS FROM EVERY TOUR", "STACKS WITH THE SKULL CLUB" },
		})
		if ready and not have then
			Track.once("shop:DoublePass", "offer_seen", "DoublePass", "shop")
		end
		card.Activated:Connect(function()
			UiSound.play(UiSound.CLICK, 1)
			if ready and player:GetAttribute("DoublePass") ~= true then
				Track.send("offer_click", "DoublePass", "shop")
				pcall(function()
					MarketplaceService:PromptGamePassPurchase(player, D.pass)
				end)
			end
		end)
		return PASS_H + GAP
	end

	-- DOUBLOONS: the treasury big on the left, the rest stacked on the right
	local function packs()
		Track.once("shop:Packs", "offer_seen", "Packs", "shop")
		-- (the 2x pass across the top first)
		local top = passCard()
		-- (wider since 2026-12-19: the bigger Robux buttons and the big amounts need the room)
		local rightW = math.floor((l.width - GAP) * 0.56)
		local leftW = l.width - rightW - GAP
		-- (as tall as the page)
		local tall = math.max(BLOCK, l.height - 24)
		pack({ x = 0, y = top, w = leftW, h = tall }, "Treasury", true)
		local rowH = math.floor((tall - GAP * 3) / 4)
		for k, id in { "Pouch", "Chest", "Hoard", "Vault" } do
			pack(
				{ x = leftW + GAP, y = top + (k - 1) * (rowH + GAP), w = rightW, h = rowH },
				id,
				false
			)
		end
		Locker.finish(l, top + tall + GAP)
	end

	redraw = function()
		l.mark(tab)
		Locker.clear(l)
		Locker.shut(l)
		if tab == DOUBLOONS then
			packs()
		elseif tab == TODAY then
			front()
		else
			local y = Locker.heading(l, 0, "FOR SALE NOW")
			y = stockOf(y, kindOf[tab])
			Locker.finish(l, catalogue(y, kindOf[tab], tab))
		end
		if l.purse then
			l.purse.Text = Locker.commas(player:GetAttribute("Doubloons") or 0)
		end
		foot()
	end

	for _, attr in { "Owned", "Doubloons", "DoublePass" } do
		player:GetAttributeChangedSignal(attr):Connect(function()
			if gui.Enabled then
				redraw()
			end
		end)
	end
	local function restocked()
		openKey = nil
		if gui.Enabled then
			redraw()
		end
	end
	player:GetAttributeChangedSignal("ShopStock"):Connect(restocked)
	local function say(text: string, bad: boolean)
		news, newsBad = text, bad
		foot()
		task.delay(4, function()
			if news == text then
				news = nil
				foot()
			end
		end)
	end
	Net.on("WardrobeSaid", function(what: any, info: any)
		if type(info) ~= "table" then
			return
		end
		if what == "short" then
			say(
				string.format(
					"You're %d doubloons short. Pick more up on the tour.",
					info.need or 0
				),
				true
			)
		elseif what == "gone" then
			say("That one's gone: the stock just changed.", true)
		elseif what == "done" and info.action == "buy" then
			UiSound.play(UiSound.COIN, 1)
			local item = Cosmetics.find(info.kind, info.id)
			-- (bought means worn: services/Wardrobe)
			say(
				string.format(
					"%s is yours and equipped. Take it off in your Inventory.",
					item and item.name or "It"
				),
				false
			)
		end
	end)
	return gui,
		function(t: string?)
			if t == DOUBLOONS then
				tab = DOUBLOONS
			elseif t ~= nil and tab == DOUBLOONS then
				tab = TODAY
			end
			openKey = nil
			redraw()
		end,
		function(day: string, hour: string)
			clockText.day, clockText.hour = day, hour
			foot()
			for which, label in clocks do
				if label.Parent then
					label.Text = "NEW IN " .. clockText[which]
				end
			end
		end
end

function Shop.init() end

-- the side menu: to the shop's pad (services/Lobby moves you; the pad opens it), on `tab`
local reopen: (() -> boolean)? = nil -- (Shop.start's: opens it if you're on the pad already)
function Shop.open(tab: string?)
	wantTab = tab
	wantFrom = if tab == "DOUBLOONS" then "plus" else "menu"
	if reopen and reopen() then
		return
	end
	Net.fire("LobbyGo", "Shop")
end

function Shop.start()
	local folder, centre = Pad.build("ShopPad", PAD.at, PAD.radius, PAD.open, Pad.look(PAD.look))
	Pad.sign(folder, centre, PAD.sign)
	local onPad = false
	local gui: ScreenGui, redraw: (string?) -> (), clock: (string, string) -> ()
	gui, redraw, clock = buildPanel(function()
		gui.Enabled = false
		Windows.closed("Shop")
		Pad.stepOff(centre, PAD.radius, PAD.open, player.Character)
	end)
	-- (each player's own Robux prices, asked for now so the shop opens with them: ui/Price)
	for _, p in Cosmetics.Packs do
		Price.fetch(p.product)
	end
	Price.onKnown(function()
		if gui.Enabled then
			redraw()
		end
	end)
	Club.onChange(function()
		if gui.Enabled then
			redraw()
		end
	end)
	local function show(on: boolean)
		gui.Enabled = on
		if not on then
			Windows.closed("Shop")
		end
		if on then
			-- (one window at a time: the rewards' or records' goes)
			Track.forget("shop:")
			Windows.opened("Shop", function()
				gui.Enabled = false
			end, wantFrom or "pad")
			wantFrom = nil
			redraw(wantTab or "TODAY")
			wantTab = nil
			-- (this hour's stock seen: the side menu's NEW goes, controllers/SideMenu)
			player:SetAttribute("ShopSeen", (Cosmetics.hour()))
			UiSound.play(UiSound.CLICK, 0.8)
		end
	end
	-- (on the pad with the window shut, as when another window took over: the button opens it)
	reopen = function(): boolean
		if not onPad then
			return false
		end
		if gui.Enabled then
			-- (open already: to the tab asked for, as the purse's + asks for DOUBLOONS)
			if wantTab then
				redraw(wantTab)
				wantTab = nil
			end
		else
			show(true)
		end
		return true
	end
	local shownSecond = -1
	RunService.RenderStepped:Connect(function()
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		local inLobby = player:GetAttribute("InRound") ~= true
		local near = false
		if root and inLobby then
			near = Pad.on(centre, PAD.radius, PAD.open, root.Position)
		end
		if near ~= onPad then
			onPad = near
			show(near)
		end
		if gui.Enabled then
			local now = workspace:GetServerTimeNow()
			local sec = math.floor(now)
			if sec ~= shownSecond then
				shownSecond = sec
				local _, dayEnds = Cosmetics.today(now)
				local _, hourEnds = Cosmetics.hour(now)
				clock(hms(dayEnds - now), hms(hourEnds - now))
			end
		end
	end)
end

return Shop
