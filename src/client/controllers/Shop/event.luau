--!strict
-- Shop/event  (client)  Skullduggery
--
-- THE EVENT'S OWN SHOP WINDOW (config/Event has what it sells; services/Shop/event sells it). The
-- user, 2026-12-22: "Event should not look like that. Maybe when you open shop, on the side there's
-- a button for switch to event... Can't be on the same page because how will it stand out?" So:
--   * THE BUTTON: big, on the shop window's right side, red into blue with a cane, breathing, only
--     while the event's shop is open. It swaps the shop's window for this one; BACK TO SHOP stands
--     in the same place on this one.
--   * THIS WINDOW: nothing like the shop's paper: a winter night with snow falling through it, half
--     Krampus's in red, half El Silbon's in blue, each with their knife big and their revolver and
--     hat beside it. Your canes top right, when it ends under the title, the cane packs in a row
--     along the bottom, and how canes are earned at the foot. All on one page.
--   * AN ITEM PRESSED opens the same item view as the shop's: BUY for canes, or for Robux over it.
-- What costs Robux and has no product yet isn't there for players; in Studio it says SOON.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Cosmetics = require(ReplicatedStorage.Shared.config.Cosmetics)
local Event = require(ReplicatedStorage.Shared.config.Event)
local Net = require(ReplicatedStorage.Shared.net)
local UiSound = require(ReplicatedStorage.Shared.util.UiSound)
local G = require(script.Parent.Parent.Night.gallery)
local Paper = require(script.Parent.Parent.Night.paper)
local Locker = require(script.Parent.Parent.Wardrobe.locker)
local Icons = require(script.Parent.Parent.SideMenu.icons)
local Cane = require(script.Parent.Parent.Parent.ui.Cane)
local Price = require(script.Parent.Parent.Parent.ui.Price)
local Track = require(script.Parent.Parent.Parent.ui.Track)

local EventShop = {}

local player = game:GetService("Players").LocalPlayer
local make = G.make

local W, H = 840, 620 -- (the shop window's)
local PAD = 20
local NIGHT_TOP = Color3.fromHex("#1B2740")
local NIGHT_LOW = Color3.fromHex("#090C15")
local ICE = Color3.fromHex("#CFE6F5")
local RED = Color3.fromHex(Event.Sides[1].colour)
local BLUE = Color3.fromHex(Event.Sides[2].colour)
-- the button on the side
local SIDE_W, SIDE_H, SIDE_GAP = 140, 196, 16
local FLAKES = 26

export type Window = {
	show: (boolean) -> (), -- this window, or the shop's
	showing: () -> boolean,
	redraw: () -> (),
	said: (any, any) -> (), -- services' answer to a buy ("WardrobeSaid")
	tick: (() -> ()) -> (), -- each second; calls back when the event has started or ended
}

local function canes(): number
	local n = player:GetAttribute("Canes")
	return if type(n) == "number" then n else 0
end

local function offered(product: number): boolean
	return product ~= 0 or RunService:IsStudio()
end

-- "8D 4H", and in its last day the clock
local function left(): string
	local s = math.max(0, math.floor(Event.closes() - workspace:GetServerTimeNow()))
	if s >= 86400 then
		return string.format("%dD %dH", s // 86400, (s % 86400) // 3600)
	end
	return string.format("%d:%02d:%02d", s // 3600, (s // 60) % 60, s % 60)
end

-- each player's own Robux prices, asked for ahead
function EventShop.fetch()
	for _, list in { Event.Packs :: { any }, Event.Items :: { any } } do
		for _, p in list do
			if p.product ~= 0 then
				Price.fetch(p.product)
			end
		end
	end
end

-- a big button standing on a window's right side: `top` into `low`, its picture, its words
local function sideButton(
	holder: Frame,
	name: string,
	top: Color3,
	low: Color3,
	draw: (Frame) -> (),
	press: () -> ()
): (TextButton, UIScale)
	local b = make("TextButton", {
		Name = name,
		-- (by its middle: it breathes)
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, SIDE_GAP + SIDE_W / 2, 0, 96 + SIDE_H / 2),
		Size = UDim2.fromOffset(SIDE_W, SIDE_H),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		AutoButtonColor = true,
		Text = "",
		ZIndex = 5,
	}, holder)
	G.corner(b, 12)
	make("UIGradient", { Rotation = 50, Color = ColorSequence.new(top, low) }, b)
	make("UIStroke", {
		Color = Paper.INK,
		Thickness = 3.5,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, b)
	Paper.gloss(b, 9, 0.7)
	draw(make("Frame", {
		Name = "Art",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 10),
		Size = UDim2.fromOffset(104, 104),
		BackgroundTransparency = 1,
		ZIndex = 3,
	}, b))
	b.Activated:Connect(function()
		UiSound.play(UiSound.CLICK, 1)
		press()
	end)
	return b, make("UIScale", {}, b)
end

-- Shop/event's window in the shop's `gui`, beside the shop's own (`shopHolder`)
function EventShop.build(
	gui: ScreenGui,
	shopHolder: Frame,
	owned: (string, string) -> boolean,
	close: () -> (),
	back: () -> () -- the shop's window is up again: draw it
): Window
	local on = false
	local openKey: string? = nil
	local shownPhase = Event.phase() -- when the windows were last switched (a redraw isn't one)
	local newsStamp = 0
	local redraw: () -> ()
	local show: (boolean) -> ()

	------------------------------------------------------------------------------ the window

	local holder = make("Frame", {
		Name = "EventWindow",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = shopHolder.Position,
		Size = UDim2.fromOffset(W, H),
		BackgroundTransparency = 1,
		Visible = false,
	}, gui)
	G.fit(holder, W + 40, H + 100)
	local shade = make("Frame", {
		Name = "Shadow",
		Position = UDim2.fromOffset(8, 10),
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
		ZIndex = 0,
	}, holder)
	G.corner(shade, 14)
	local panel = make("Frame", {
		Name = "Panel",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
	}, holder)
	G.corner(panel, 14)
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(NIGHT_TOP, NIGHT_LOW) }, panel)
	local rim = make("UIStroke", {
		Color = Color3.new(1, 1, 1),
		Thickness = 4,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, panel)
	make("UIGradient", { Color = ColorSequence.new(RED, BLUE) }, rim)

	-- the snow, behind everything
	local sky = make("Frame", {
		Name = "Snow",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		ZIndex = 1,
	}, panel)
	local flakes = {}
	local rng = Random.new(7)
	for _ = 1, FLAKES do
		local size = rng:NextInteger(3, 7)
		local f = make("Frame", {
			Size = UDim2.fromOffset(size, size),
			BackgroundColor3 = ICE,
			BackgroundTransparency = rng:NextNumber(0.25, 0.65),
			BorderSizePixel = 0,
		}, sky)
		G.corner(f, 4)
		table.insert(flakes, {
			f = f,
			x = rng:NextNumber(0, W),
			y = rng:NextNumber(0, H),
			v = size * rng:NextNumber(5, 8),
			p = rng:NextNumber(0, 6),
		})
	end

	-- the header
	local title = Paper.ransom(panel, 50, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, -20, 0, 12),
		ZIndex = 4,
	})
	title.set("EVENT SHOP", "bright")
	local timer = Locker.chunky(panel, {
		Name = "Timer",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, -20, 0, 66),
		Size = UDim2.fromOffset(300, 26),
		TextSize = 22,
		TextColor3 = Color3.fromHex("#FFD66B"),
		ZIndex = 4,
	})
	Paper.close(panel, { ZIndex = 7 }, close)
	local _, count = Paper.purse(panel, {
		Name = "Canes",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -PAD, 0, 22),
		Size = UDim2.fromOffset(200, 46),
		ZIndex = 7,
	}, nil, Cane.PURSE)

	-- what's drawn again each time, and the item view over all of it
	local page = make("Frame", {
		Name = "Page",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 2,
	}, panel)
	local l, shutView = Locker.viewer(panel);
	(l :: any).grid = page
	G.corner(l.view, 14)
	local function shut()
		openKey = nil
		shutView()
	end
	l.view.Activated:Connect(shut)

	-- a line along the foot, for now, in place of how canes are earned
	local ways = make("Frame", {
		Name = "Ways",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, -10),
		Size = UDim2.new(1, 0, 0, 28),
		BackgroundTransparency = 1,
		ZIndex = 4,
	}, panel)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, ways)
	local C = Event.Canes
	for k, words in
		{
			string.format("+%d CANES EVERY TOUR", C.played),
			string.format("+%d FOR A WIN", C.won),
			string.format("%d TO FIND IN EVERY ROOM", C.perRoom),
			string.format("+%d FIRST TOUR OF THE DAY", C.daily),
		}
	do
		Locker.chip(ways, { LayoutOrder = k }, Color3.fromHex("#22304C"), words, 17)
	end
	local foot = Locker.chunky(panel, {
		Name = "Foot",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, -10),
		Size = UDim2.new(1, 0, 0, 28),
		TextSize = 21,
		Text = "",
		ZIndex = 4,
	})
	local function rest()
		local over = Event.phase() == "spend"
		ways.Visible = not over
		foot.Text = if over then "THE EVENT IS OVER. SPEND YOUR CANES BEFORE THIS SHUTS!" else ""
		foot.TextColor3 = ICE
	end
	local function say(text: string, bad: boolean)
		newsStamp += 1
		local mine = newsStamp
		ways.Visible = false
		foot.Text = string.upper(text)
		foot.TextColor3 = if bad then Color3.fromHex("#FF8A7A") else Color3.fromHex("#8CE6A4")
		task.delay(5, function()
			if mine == newsStamp then
				rest()
			end
		end)
	end

	------------------------------------------------------------------------------ an item open

	local function view(it: Event.Sold, item: any)
		local colour, label = Locker.rarity(item)
		local have = owned(it.kind, it.id)
		local key = Cosmetics.key(it.kind, it.id)
		Track.once("shop:item:" .. key, "shop_item", it.kind, label)
		local act, slip = Locker.open(l, {
			kind = it.kind,
			item = item,
			kicker = label,
			colour = colour,
			name = item.name,
			line = if have
				then "Yours. Wear it or take it off in your Inventory."
				else "Only in this event. Bought, it goes on at once and it's yours for good.",
		}, shut)
		local b = G.button(act, { Size = UDim2.fromScale(1, 1) })
		if have then
			b.set("OWNED", "dark")
			return
		end
		Locker.price(b, "BUY", it.canes, "green", true)
		b.button.Activated:Connect(function()
			UiSound.play(UiSound.CLICK, 1)
			local short = it.canes - canes()
			if short > 0 then
				shut()
				say(
					string.format("You need %s more canes for %s", Locker.commas(short), item.name),
					true
				)
				return
			end
			Net.fire("EventShop", "buy", it.id, it.kind)
		end)
		if Event.phase() == "on" and offered(it.product) then
			local ready = it.product ~= 0
			local r = G.button(slip, {
				AnchorPoint = act.AnchorPoint,
				Position = act.Position - UDim2.fromOffset(0, act.Size.Y.Offset + 12),
				Size = UDim2.fromOffset(act.Size.X.Offset, 50),
			})
			r.set(
				if ready
					then "OR GET IT NOW: " .. Price.text(it.product, it.robux)
					else "ROBUX: SOON",
				if ready then "brass" else "dark"
			)
			if ready then
				Track.once("shop:EventItem", "offer_seen", "EventItem", "shop")
				r.button.Activated:Connect(function()
					UiSound.play(UiSound.CLICK, 1)
					Net.fire("EventShop", "robux", it.id, it.kind)
				end)
			end
		end
	end

	-- an item's card at `r`
	local function card(it: Event.Sold, r: Locker.Rect)
		local item = Cosmetics.find(it.kind, it.id)
		if item == nil then
			return
		end
		local have = owned(it.kind, it.id)
		local colour, label = Locker.rarity(item)
		local key = Cosmetics.key(it.kind, it.id)
		local c = Locker.card(l, r, {
			kind = it.kind,
			item = item,
			name = item.name,
			colour = colour,
			price = if have then nil else it.canes,
			canes = true,
			tag = if have then "OWNED" else nil,
			tagInk = if have then Paper.GREEN else nil,
			ribbon = label,
		})
		c.Activated:Connect(function()
			openKey = key
			UiSound.play(UiSound.CLICK, 0.7)
			redraw()
		end)
		if openKey == key then
			view(it, item)
		end
	end

	------------------------------------------------------------------------------ the page

	local TOP = 104
	local FOOT = 48
	redraw = function()
		if not on then
			return
		end
		count.Text = Locker.commas(canes())
		for _, c in page:GetChildren() do
			c:Destroy()
		end
		shutView()
		local selling = Event.phase() == "on" and offered(Event.Packs[1].product)
		local PACK_H = 118
		-- (no taller than keeps the small cards small: from 200 px a card's words grow, and SILBON
		-- SOMBRERO no longer fits its band)
		local sideH = math.min(H - TOP - FOOT - (if selling then PACK_H + 14 else 0), 460)
		local sideW = (W - PAD * 2 - 14) / 2
		-- the two sides
		for s, side in Event.Sides do
			local x = PAD + (s - 1) * (sideW + 14)
			local colour = Color3.fromHex(side.colour)
			local half = make("Frame", {
				Name = "Side" .. s,
				Position = UDim2.fromOffset(x, TOP),
				Size = UDim2.fromOffset(sideW, sideH),
				BackgroundColor3 = colour,
				BorderSizePixel = 0,
				ZIndex = 1,
			}, page)
			G.corner(half, 8)
			make(
				"UIGradient",
				{ Rotation = 90, Transparency = NumberSequence.new(0.25, 0.8) },
				half
			)
			make("UIStroke", {
				Color = colour:Lerp(Color3.new(1, 1, 1), 0.25),
				Thickness = 2.5,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}, half)
			Locker.chunky(half, {
				Position = UDim2.fromOffset(0, 5),
				Size = UDim2.new(1, 0, 0, 36),
				TextSize = 34,
				Text = side.name,
			})
			-- the knife big, the revolver over the hat beside it
			local y, h = TOP + 46, sideH - 56
			local bigW = math.floor((sideW - 30) * 0.58)
			local x2, w2 = x + 10 + bigW + 10, sideW - 30 - bigW
			local first = (s - 1) * 3
			local each = math.floor((h - 10) / 2)
			card(Event.Items[first + 1], { x = x + 10, y = y, w = bigW, h = h })
			card(Event.Items[first + 2], { x = x2, y = y, w = w2, h = each })
			card(Event.Items[first + 3], { x = x2, y = y + each + 10, w = w2, h = each })
		end
		-- the packs: how many canes, their price on a green band
		if selling then
			Track.once("shop:CanePacks", "offer_seen", "CanePacks", "shop")
			local n = #Event.Packs
			local w = math.floor((W - PAD * 2 - 10 * (n - 1)) / n)
			for k, p in Event.Packs do
				local ready = p.product ~= 0
				local b = Locker.card(l, {
					x = PAD + (k - 1) * (w + 10),
					y = TOP + sideH + 14,
					w = w,
					h = PACK_H,
				}, {
					-- (its canes, and how many in big gold numbers under them)
					draw = function(f: Frame)
						Cane.heap(k)(make("Frame", {
							Size = UDim2.new(1, 0, 1, -32),
							BackgroundTransparency = 1,
						}, f))
						Locker.chunky(f, {
							AnchorPoint = Vector2.new(0, 1),
							Position = UDim2.new(0, 0, 1, 4),
							Size = UDim2.new(1, 0, 0, 34),
							TextSize = 32,
							TextColor3 = Color3.fromHex("#FFD66B"),
							Text = "+" .. Locker.commas(p.canes),
							ZIndex = 12,
						})
					end,
					name = if ready then Price.text(p.product, p.robux) else "SOON",
					colour = if ready then Paper.GREEN else Color3.fromHex("#4A4F5C"),
				})
				if k == n then
					Locker.chip(b, {
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.fromScale(0.5, 0),
					}, Paper.BLOOD, "BEST VALUE", 15)
				end
				b.Activated:Connect(function()
					UiSound.play(UiSound.CLICK, 1)
					if ready then
						Net.fire("EventShop", "pack", p.id)
					end
				end)
			end
		end
	end

	------------------------------------------------------------------------------ the switch

	local toEvent, breathe = sideButton(shopHolder, "ToEvent", RED, BLUE, function(f)
		Cane.icon(f, { Size = UDim2.fromScale(1, 1) })
	end, function()
		Track.send("shop_tab", "EVENT")
		show(true)
	end)
	Locker.chunky(toEvent, {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, -34),
		Size = UDim2.new(1, 0, 0, 44),
		TextSize = 42,
		Text = "EVENT",
		ZIndex = 4,
	})
	local toEventTime = Locker.chunky(toEvent, {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, -10),
		Size = UDim2.new(1, 0, 0, 24),
		TextSize = 20,
		TextColor3 = Color3.fromHex("#FFD66B"),
		ZIndex = 4,
	})
	TweenService:Create(
		breathe,
		TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Scale = 1.06 }
	):Play()
	local toShop = sideButton(holder, "ToShop", Paper.PAPER, Paper.PAPER_LOW, function(f)
		local box = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.62),
			Size = UDim2.fromOffset(60, 60),
			BackgroundTransparency = 1,
		}, f)
		Icons.ICONS.SHOP(box)
	end, function()
		show(false)
		back()
	end)
	for k, words in { "BACK TO", "SHOP" } do
		Locker.chunky(toShop, {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 0, 1, if k == 1 then -46 else -8),
			Size = UDim2.new(1, 0, 0, if k == 1 then 24 else 40),
			TextSize = if k == 1 then 22 else 38,
			Text = words,
			ZIndex = 4,
		})
	end

	-- (a narrow screen, a tablet: both windows move left to leave the button room)
	local home = shopHolder.Position
	local function settle()
		local v = workspace.CurrentCamera.ViewportSize
		local scale = shopHolder:FindFirstChildOfClass("UIScale")
		local k = if scale then scale.Scale else 1
		local room = (v.X - W * k) / 2
		local need = (SIDE_GAP + SIDE_W + 14) * k
		local by = if Event.open() then math.clamp(need - room, 0, math.max(0, room - 6)) else 0
		shopHolder.Position = home - UDim2.fromOffset(by, 0)
		holder.Position = shopHolder.Position
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
		task.defer(settle)
	end)

	local function clock()
		local words = left()
		toEventTime.Text = words
		timer.Text = (if Event.phase() == "spend" then "SHUTS IN " else "ENDS IN ") .. words
	end

	show = function(want: boolean)
		shownPhase = Event.phase()
		on = want and Event.open()
		openKey = nil
		toEvent.Visible = Event.open()
		holder.Visible = on
		shopHolder.Visible = not on
		settle()
		clock()
		rest()
		redraw()
	end
	show(false)

	-- the snow falls while the window's up
	RunService.RenderStepped:Connect(function(dt)
		if not (on and gui.Enabled) then
			return
		end
		local t = os.clock()
		for _, s in flakes do
			s.y = (s.y + s.v * dt) % (H + 10)
			s.f.Position = UDim2.fromOffset(s.x + math.sin(t * 0.8 + s.p) * 10, s.y - 8)
		end
	end)

	return {
		show = show,
		showing = function()
			return on
		end,
		redraw = redraw,
		said = function(what: any, info: any)
			if what == "short" and info.canes then
				say(
					string.format("You need %s more canes", Locker.commas(tonumber(info.need) or 0)),
					true
				)
			elseif what == "done" and info.action == "buy" then
				UiSound.play(UiSound.COIN, 1)
				local item = Cosmetics.find(info.kind, info.id)
				say((if item then item.name else "It") .. " is yours and equipped!", false)
			end
		end,
		tick = function(again: () -> ())
			clock()
			-- (it started or ended with the window up)
			if Event.phase() ~= shownPhase then
				show(on)
				again()
			end
		end,
	}
end

return EventShop
