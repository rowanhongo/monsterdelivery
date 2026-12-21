--!strict
-- Bag  (client controller)  (D81, docs/PROGRESSION_LOOP.md)
--
-- OWNS:
--   * the bag tile, bottom centre: your ? boxes and box slots ("0/1"); hidden on a run and in
--     the workshop;
--   * the Inventory screen (HUD INVENTORY, or the bag tile): tabs ITEMS / VEHICLES / COSMETICS,
--     a grid of tiles; tap one to see it and EQUIP it. One item goes on each run, used up as
--     the run starts (server RouteRun). Box slots (+1 for stars) sit at the top;
--   * the Unboxer screen (E at your pod's Unboxer cloud): your boxes and OPEN. ODDS opens its
--     own small window on top: a grid of tiles with each one's chance (2026-11-21: the odds
--     text used to fill the Unboxer itself).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local BoxLook = require(ReplicatedStorage.Shared.runner.BoxLook)
local Boxes = require(ReplicatedStorage.Shared.config.Boxes)
local Net = require(ReplicatedStorage.Shared.net)
local Palette = require(ReplicatedStorage.Shared.config.Palette)
local Menu = require(script.Parent.Parent.ui.Menu)
local Panel = require(script.Parent.Parent.ui.Panel)
local Sounds = require(script.Parent.Parent.ui.Sounds)
local VehicleConfig = require(ReplicatedStorage.Shared.config.Vehicles)

local C = Palette.Core
local player = Players.LocalPlayer

local Bag = {}

local items: { [string]: number } = {}
local RUN_ITEMS = { JuiceCan = true, BumpShield = true, Magnet = true } -- (server Unboxer.RUN_ITEMS)
local COSMETICS = { "LeafTrail", "CreamBag", "JungleBag" }

local function rarity(r: string?): Color3
	return (Palette.Rarity :: any)[r or "Common"] or C.MutedPlum
end

local function grid(parent: Instance, order: number, cell: number): Frame
	local f = Instance.new("Frame")
	f.BackgroundTransparency = 1
	f.Size = UDim2.fromScale(1, 0)
	f.AutomaticSize = Enum.AutomaticSize.Y
	f.LayoutOrder = order
	f.Parent = parent
	local g = Instance.new("UIGridLayout")
	g.CellSize = UDim2.fromOffset(cell, cell)
	g.CellPadding = UDim2.fromOffset(8, 8)
	g.HorizontalAlignment = Enum.HorizontalAlignment.Center
	g.SortOrder = Enum.SortOrder.LayoutOrder
	g.Parent = f
	return f
end

-- a square tile: its name, a line at the bottom, a border in its rarity's colour
local function tile(
	parent: Instance,
	name: string,
	badge: string,
	r: string?,
	order: number,
	big: boolean?
): TextButton
	local b = Instance.new("TextButton")
	b.LayoutOrder = order
	b.BackgroundColor3 = C.CreamPaper
	b.Text = ""
	Panel.edge(b, 12, 3)
	local st = b:FindFirstChildOfClass("UIStroke")
	if st then
		st.Color = rarity(r)
	end
	local n = Panel.text(b, name, C.InkPlum, if big then 22 else 14)
	n.Position = UDim2.fromOffset(4, 6)
	n.Size = UDim2.new(1, -8, 0.6, 0)
	local k = Panel.text(b, badge, rarity(r), if big then 20 else 15, Enum.Font.LuckiestGuy)
	k.Position = UDim2.new(0, 0, 1, if big then -30 else -22)
	k.Size = UDim2.new(1, 0, 0, if big then 24 else 18)
	b.Parent = parent
	return b
end

-- the Inventory screen ---------------------------------------------------------------------

local tab = "ITEMS"

function Bag.show()
	local body = Panel.screen(
		"BagScreen",
		"INVENTORY",
		C.Butter,
		{ "ITEMS", "STORK", "COSMETICS" },
		tab,
		function(t)
			tab = t
			Bag.show()
		end
	)
	-- the grid on the left, what you tapped on the right (Jungle Juice's shop)
	local list = Panel.scroll(body, UDim2.new(1, -330, 1, 0))
	local side = Instance.new("Frame")
	side.BackgroundColor3 = C.PaperShade
	side.AnchorPoint = Vector2.new(1, 0)
	side.Position = UDim2.fromScale(1, 0)
	side.Size = UDim2.new(0, 310, 1, 0)
	Panel.edge(side, 16, 3)
	side.Parent = body
	local sp = Instance.new("UIPadding")
	sp.PaddingTop, sp.PaddingBottom = UDim.new(0, 14), UDim.new(0, 14)
	sp.PaddingLeft, sp.PaddingRight = UDim.new(0, 14), UDim.new(0, 14)
	sp.Parent = side
	local sl = Instance.new("UIListLayout")
	sl.Padding = UDim.new(0, 10)
	sl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	sl.SortOrder = Enum.SortOrder.LayoutOrder
	sl.Parent = side
	local name = Panel.text(side, "", C.InkPlum, 28, Enum.Font.LuckiestGuy)
	name.LayoutOrder = 1
	local info = Panel.text(side, "", C.MutedPlum, 20)
	info.LayoutOrder = 2
	info.Size = UDim2.new(1, 0, 0, 0)
	info.AutomaticSize = Enum.AutomaticSize.Y
	local act = Panel.button(side, "", C.PostboxTeal)
	act.LayoutOrder = 3
	act.Size = UDim2.new(1, 0, 0, 52)
	act.Visible = false
	local onAct: (() -> ())? = nil
	act.Activated:Connect(function()
		if onAct then
			onAct()
		end
	end)
	local function pick(
		title: string,
		text: string,
		button: string?,
		colour: Color3?,
		fn: (() -> ())?
	)
		name.Text = title
		info.Text = text
		act.Visible = button ~= nil
		act.Text = button or ""
		act.BackgroundColor3 = colour or C.PostboxTeal
		onAct = fn
	end
	-- box slots (+1 for stars), along the bottom of the side card
	local slots = (player:GetAttribute("BoxSlots") :: number?) or 1
	local cap = (player:GetAttribute("BoxCap") :: number?) or 1
	local gemsHave = (player:GetAttribute("Tips") :: number?) or 0
	local cost = Boxes.slotCost(slots)
	local canBuy = slots < cap and cost ~= nil
	local slotLine = Panel.text(side, ("Box slots: %d/%d"):format(slots, cap), C.InkPlum, 20)
	slotLine.LayoutOrder = 10
	local buy = Panel.button(
		side,
		if slots >= cap
			then "REBIRTH FOR MORE"
			elseif cost then ("+1 SLOT %d GEMS"):format(cost)
			else "ALL BOUGHT",
		if canBuy and gemsHave >= (cost or 0) then C.PostboxTeal else C.MutedPlum
	)
	buy.LayoutOrder = 11
	buy.Size = UDim2.new(1, 0, 0, 44)
	buy.Activated:Connect(function()
		if not canBuy then
			return
		end
		local r = Net.invoke("BuyBoxSlot")
		if r and r.Ok then
			Sounds.play("Celebrate")
			Bag.show()
		else
			Sounds.play("Button")
			buy.Text = if r and r.Reason == "Gems" then "NEED MORE GEMS" else "CAN'T YET"
		end
	end)
	-- the tab in sections, as Jungle Juice (each made the first time something goes in it)
	local secs: { [number]: Frame } = {}
	local function sec(order: number, title: string, sub: string): Frame
		if secs[order] == nil then
			secs[order] = Panel.section(list, order, title, sub, Vector2.new(140, 140))
		end
		return secs[order]
	end
	if tab == "ITEMS" then
		local equipped = player:GetAttribute("EquippedItem") :: string?
		local any = false
		for i, id in Boxes.BarOrder do
			local n = items[id] or 0
			if n > 0 then
				any = true
				local it = Boxes.Items[id]
				local on = equipped == id
				local where = if RUN_ITEMS[id]
					then sec(1, "TAKE ON A RUN", "One item a run. Tap one to pick it.")
					else sec(2, "OTHER ITEMS", "Kept in your bag.")
				local b = tile(
					where,
					it.Name,
					(if on then "ON • " else "") .. "x" .. n,
					it.Rarity,
					i,
					true
				)
				b.Activated:Connect(function()
					Sounds.play("Ui")
					if not RUN_ITEMS[id] then
						return pick(it.Name, it.Info .. ".")
					end
					pick(
						it.Name,
						it.Info .. ".",
						if on then "UNEQUIP" else "TAKE ON NEXT RUN",
						if on then C.MutedPlum else C.PostboxTeal,
						function()
							local r = Net.invoke("EquipItem", if on then nil else id)
							Sounds.play(if r and r.Ok then "Accept" else "Button")
							Bag.show()
						end
					)
				end)
			end
		end
		if not any then
			pick("NO ITEMS YET", "Open special boxes at your Unboxer!")
		elseif equipped and Boxes.Items[equipped] then
			pick("NEXT RUN", ("%s. You take ONE item a run."):format(Boxes.Items[equipped].Name))
		else
			pick("ITEMS", "Tap an item to take it on your next run (one a run).")
		end
	elseif tab == "STORK" then
		-- your stork's skins (config/Vehicles; bought at the Stork Shop on Floor 2)
		local owned = string.split((player:GetAttribute("Vehicles") :: string?) or "", ",")
		for i, v in VehicleConfig.List do
			local has = table.find(owned, v.Id) ~= nil
			local where = if has
				then sec(1, "YOUR SKINS", "Your stork wears them on runs.")
				else sec(2, "STORK SHOP", "On Floor 2, by the Boss.")
			local b = tile(where, v.Name, if has then "OWNED" else "SHOP", v.Rarity, i, true)
			b.Activated:Connect(function()
				Sounds.play("Ui")
				pick(v.Name, if has then v.Blurb else "Buy it at the Stork Shop on Floor 2.")
			end)
		end
		pick("STORK", "Skins for your stork. Tap one.")
	else
		local any = false
		for i, id in COSMETICS do
			local it = Boxes.Items[id]
			if it then
				local n = items[id] or 0
				any = any or n > 0
				local where = if n > 0
					then sec(1, "FOUND", "Yours to wear.")
					else sec(2, "STILL TO FIND", "In special boxes.")
				local b = tile(
					where,
					if n > 0 then it.Name else "???",
					if n > 0 then "OWNED" else it.Rarity,
					it.Rarity,
					i,
					true
				)
				b.Activated:Connect(function()
					Sounds.play("Ui")
					if n > 0 then
						pick(it.Name, it.Info .. ".")
					else
						pick("???", "Find it in special boxes!")
					end
				end)
			end
		end
		pick("COSMETICS", if any then "Tap one." else "Rare ones come from special boxes!")
	end
end

-- the Unboxer screen ---------------------------------------------------------------------

-- its own small window on top: this island's box (and the next one's) as tiles with a chance
local function showOdds()
	local card = Panel.open("OddsScreen", "ODDS", C.Butter, 400)
	local sg = card:FindFirstAncestorOfClass("ScreenGui")
	if sg then
		sg.DisplayOrder = 31 -- over the Unboxer
	end
	local mine = "town"
	local list = { mine }
	local nxt = Boxes.Order[(table.find(Boxes.Order, mine) or 1) + 1]
	if nxt then
		table.insert(list, nxt)
	end
	for k, island in list do
		local box = Boxes.Islands[island]
		local total = 0
		for _, d in box.Drops do
			total += d.Weight
		end
		local h = Panel.text(
			card,
			box.Name .. (if k > 1 then " (next island)" else ""),
			if k > 1 then C.MutedPlum else C.InkPlum,
			18,
			Enum.Font.LuckiestGuy
		)
		h.LayoutOrder = k * 10
		local g = grid(card, k * 10 + 1, 72)
		for i, d in box.Drops do
			local it = Boxes.Items[d.Id]
			local name = if d.Id == "Gems"
				then tostring(d.Amount) .. " gems"
				else (if it then it.Name else d.Id)
			local pct = d.Weight / total * 100
			local badge = if pct >= 1
				then ("%d%%"):format(math.floor(pct + 0.5))
				else ("%.1f%%"):format(pct)
			tile(g, name, badge, if it then it.Rarity else "Common", i)
		end
	end
end

-- a drop's name and rarity, for the reel's tiles
local function dropLook(d: any): (string, string)
	if d.Id == "Gems" then
		return tostring(d.Amount) .. " gems", "Common"
	end
	local it = Boxes.Items[d.Id]
	return if it then it.Name else d.Id, if it then it.Rarity else "Common"
end

-- a weighted random drop for the reel's filler tiles
local function anyDrop(island: string): any
	local box = Boxes.Islands[island]
	local total = 0
	for _, d in box.Drops do
		total += d.Weight
	end
	local r = math.random() * total
	for _, d in box.Drops do
		r -= d.Weight
		if r <= 0 then
			return d
		end
	end
	return box.Drops[1]
end

-- the arrow that bounces beside the HUD's INVENTORY button, with "Equip it for your next
-- run!", until you open the inventory. It waits while a menu or the reveal is up: the HUD is
-- out of PlayerGui then (ui/Menu), so the button can't be found (2026-11-22: that's why it
-- never showed). 20 s on screen at most.
local function pointAtInventory()
	local pg = player:WaitForChild("PlayerGui")
	local sg = Instance.new("ScreenGui")
	sg.Name = "InventoryArrow"
	sg.IgnoreGuiInset = true
	sg.DisplayOrder = 29
	sg.Parent = pg
	local arrow = Instance.new("ImageLabel")
	arrow.BackgroundTransparency = 1
	arrow.Image = "rbxassetid://1053551368" -- the guide's own arrow (points down the image)
	arrow.ImageColor3 = Palette.Guide.From
	arrow.Rotation = -90 -- pointing right, at the button
	arrow.Size = UDim2.fromOffset(54, 54)
	arrow.AnchorPoint = Vector2.new(1, 0.5)
	arrow.Visible = false
	arrow.Parent = sg
	local say = Instance.new("TextLabel")
	say.BackgroundColor3 = C.InkPlum
	say.BackgroundTransparency = 0.15
	say.AnchorPoint = Vector2.new(1, 0.5)
	say.Size = UDim2.fromOffset(0, 30)
	say.AutomaticSize = Enum.AutomaticSize.X
	say.Font = Enum.Font.FredokaOne
	say.TextSize = 17
	say.TextColor3 = C.CreamPaper
	say.Text = "Equip it for your next run!"
	Instance.new("UICorner", say).CornerRadius = UDim.new(1, 0)
	local sp = Instance.new("UIPadding", say)
	sp.PaddingLeft, sp.PaddingRight = UDim.new(0, 12), UDim.new(0, 12)
	say.Visible = false
	say.Parent = sg
	local shownFor = 0
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		local btn = pg:FindFirstChild("INVENTORY", true) :: GuiObject?
		local wait = Menu.anyOpen() or pg:FindFirstChild("UnboxReveal") ~= nil or btn == nil
		if shownFor > 20 or pg:FindFirstChild("BagScreen") then
			conn:Disconnect()
			sg:Destroy()
			return
		end
		arrow.Visible = not wait
		say.Visible = not wait
		if wait or btn == nil then
			return
		end
		shownFor += dt
		local p, sz = btn.AbsolutePosition, btn.AbsoluteSize
		local inset = game:GetService("GuiService"):GetGuiInset().Y
		arrow.Position = UDim2.fromOffset(
			p.X - 6 - math.abs(math.sin(os.clock() * 5)) * 12,
			p.Y + inset + sz.Y / 2
		)
		say.Position = arrow.Position - UDim2.fromOffset(58, 0)
	end)
end

-- what you got, popping out big over the whole screen
local function reveal(d: any)
	local sg = Instance.new("ScreenGui")
	sg.Name = "UnboxReveal"
	sg.IgnoreGuiInset = true
	sg.DisplayOrder = 32
	sg.Parent = player:WaitForChild("PlayerGui")
	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.42)
	holder.Size = UDim2.fromScale(0.8, 0.3)
	holder.Parent = sg
	local function big(t: string, y: number, h: number, col: Color3)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Position = UDim2.fromScale(0, y)
		l.Size = UDim2.fromScale(1, h)
		l.Font = Enum.Font.LuckiestGuy
		l.TextScaled = true
		l.Text = t
		l.TextColor3 = col
		l.TextStrokeColor3 = C.InkPlum
		l.TextStrokeTransparency = 0
		l.Parent = holder
		return l
	end
	big("YOU GOT", 0, 0.3, C.CreamPaper)
	big(string.upper(d.Name) .. "!", 0.3, 0.5, rarity(d.Rarity))
	local note = big(
		if d.Id == "Gems" then "Added to your gems" else "It's in your INVENTORY",
		0.82,
		0.18,
		C.Butter
	)
	local sc = Instance.new("UIScale")
	sc.Scale = 0.2
	sc.Parent = holder
	TweenService
		:Create(
			sc,
			TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Scale = 1 }
		)
		:Play()
	task.delay(2.6, function()
		TweenService:Create(sc, TweenInfo.new(0.25), { Scale = 0 }):Play()
		task.wait(0.3)
		sg:Destroy()
	end)
	local _ = note
end

function Bag.unboxer()
	local card = Panel.open("UnboxerScreen", "UNBOXER", C.Butter, 320)
	local waiting = (player:GetAttribute("Boxes") :: number?) or 0
	-- the reel: a strip of tiles behind a window with a marker in the middle; OPEN spins it and
	-- it slows to a stop on what you got (2026-11-21: it used to just shake)
	local TILE, GAP = 76, 6
	local window = Instance.new("Frame")
	window.BackgroundColor3 = C.PaperShade
	window.ClipsDescendants = true
	window.Size = UDim2.new(1, 0, 0, TILE + 12)
	window.LayoutOrder = 1
	Panel.edge(window, 10, 3)
	window.Parent = card
	local strip = Instance.new("Frame")
	strip.BackgroundTransparency = 1
	strip.Size = UDim2.fromOffset(0, TILE)
	strip.Position = UDim2.fromOffset(0, 6)
	strip.Parent = window
	local marker = Instance.new("Frame")
	marker.BackgroundColor3 = C.StampRed
	marker.BorderSizePixel = 0
	marker.AnchorPoint = Vector2.new(0.5, 0)
	marker.Position = UDim2.fromScale(0.5, 0)
	marker.Size = UDim2.new(0, 4, 1, 0)
	marker.ZIndex = 5
	marker.Parent = window
	local idle = Instance.new("Frame") -- before a spin: just the box
	idle.BackgroundTransparency = 1
	idle.AnchorPoint = Vector2.new(0.5, 0.5)
	idle.Position = UDim2.fromScale(0.5, 0.5)
	idle.Size = UDim2.fromOffset(TILE, TILE)
	idle.ZIndex = 4
	idle.Parent = window
	BoxLook.face(idle, TILE)
	marker.Visible = false
	local count = Panel.text(card, ("x%d"):format(waiting), C.InkPlum, 24, Enum.Font.LuckiestGuy)
	count.LayoutOrder = 2
	local open = Panel.button(
		card,
		if waiting > 0 then "OPEN!" else "NO BOXES",
		if waiting > 0 then C.PostboxTeal else C.MutedPlum
	)
	open.LayoutOrder = 5
	open.Size = UDim2.fromOffset(180, 46)
	local odds = Panel.button(card, "ODDS", C.MutedPlum)
	odds.LayoutOrder = 6
	odds.Size = UDim2.fromOffset(100, 30)
	odds.Activated:Connect(function()
		Sounds.play("Ui")
		showOdds()
	end)
	local busy = false
	open.Activated:Connect(function()
		if busy or ((player:GetAttribute("Boxes") :: number?) or 0) <= 0 then
			return
		end
		busy = true
		Sounds.play("Ready")
		local r = Net.invoke("OpenBox")
		if not (r and r.Ok and r.Drop) or window.Parent == nil then
			busy = false
			return
		end
		local d = r.Drop
		-- lay the strip: filler, the prize at WIN, a few after it
		for _, c in strip:GetChildren() do
			c:Destroy()
		end
		local N, WIN = 34, 29
		for i = 1, N do
			local look = if i == WIN then d else anyDrop(d.Island or "town")
			if i == WIN + 1 and d.First then
				-- the free first box only: its rarest prize sits just past where it stops, a
				-- taste of what's in there (never on boxes anyone pays for)
				local box = Boxes.Islands[d.Island or "town"]
				for _, x in box.Drops do
					if
						x.Weight > 0
						and x.Id ~= "Gems"
						and x.Weight < (look.Weight or math.huge)
					then
						look = x
					end
				end
			end
			local name, rar = dropLook(look)
			if i == WIN then
				name, rar = d.Name, d.Rarity
			end
			local t = tile(strip, name, rar, rar, i)
			t.Size = UDim2.fromOffset(TILE, TILE)
			t.Position = UDim2.fromOffset((i - 1) * (TILE + GAP), 0)
			t.AutoButtonColor = false
		end
		idle.Visible, marker.Visible = false, true
		local w = window.AbsoluteSize.X
		local centre = (WIN - 1) * (TILE + GAP) + TILE / 2
		local finish = w / 2 - centre + math.random(-TILE * 0.3, TILE * 0.3)
		local SPIN = 3.2
		local t0 = os.clock()
		local lastTile = -1
		while window.Parent do
			local k = math.min(1, (os.clock() - t0) / SPIN)
			local e = 1 - (1 - k) ^ 4 -- fast, then a long slow-down
			local x = finish * e
			strip.Position = UDim2.fromOffset(x, 6)
			local under = math.floor((w / 2 - x) / (TILE + GAP))
			if under ~= lastTile then
				lastTile = under
				Sounds.play("Tap", 1 + k * 0.3) -- a tick for each tile past the marker
			end
			if k >= 1 then
				break
			end
			RunService.RenderStepped:Wait()
		end
		if window.Parent == nil then
			return
		end
		-- settle exactly on the prize
		TweenService:Create(strip, TweenInfo.new(0.25, Enum.EasingStyle.Quad), {
			Position = UDim2.fromOffset(w / 2 - centre, 6),
		}):Play()
		task.wait(0.25)
		Sounds.play(if d.Rarity == "Legendary" or d.Rarity == "Mythic" then "Celebrate" else "Done")
		reveal(d)
		if d.Id ~= "Gems" then
			pointAtInventory()
		end
		local left = (player:GetAttribute("Boxes") :: number?) or 0
		count.Text = ("x%d"):format(left)
		if left <= 0 then
			open.Text, open.BackgroundColor3 = "NO BOXES", C.MutedPlum
		end
		-- the first box: close the Unboxer so the arrow to INVENTORY is in plain view
		if d.First then
			task.delay(1.4, function()
				local sg = card:FindFirstAncestorOfClass("ScreenGui")
				if sg then
					sg:Destroy()
				end
			end)
		end
		busy = false
	end)
end

-- the bag tile -----------------------------------------------------------------------------

local function buildBar()
	local sg = Instance.new("ScreenGui")
	sg.Name = "InventoryBar"
	sg.IgnoreGuiInset = true
	sg.ResetOnSpawn = false
	sg.DisplayOrder = 5
	sg.Parent = player:WaitForChild("PlayerGui")
	-- small for now: a proper icon comes later (it was too big, 2026-11-21)
	local bag = Instance.new("TextButton")
	bag.AnchorPoint = Vector2.new(0.5, 1)
	bag.Position = UDim2.new(0.5, 0, 1, -10)
	bag.Size = UDim2.fromOffset(104, 46)
	bag.BackgroundColor3 = C.ParcelKraft
	bag.Text = ""
	Panel.edge(bag, 10, 3)
	bag.Parent = sg
	-- a ? box and how many you have of your slots (it said BAG; boxes are all it holds now,
	-- and the slots grow with rebirths, 2026-11-22)
	local icon = Instance.new("Frame")
	icon.BackgroundTransparency = 1
	icon.AnchorPoint = Vector2.new(0, 0.5)
	icon.Position = UDim2.new(0, 7, 0.5, 0)
	icon.Size = UDim2.fromOffset(32, 32)
	icon.Parent = bag
	BoxLook.face(icon, 32, 2)
	local bagN = Panel.text(bag, "", C.CreamPaper, 24, Enum.Font.LuckiestGuy)
	bagN.TextStrokeColor3 = C.InkPlum
	bagN.TextStrokeTransparency = 0
	bagN.AnchorPoint = Vector2.new(0, 0.5)
	bagN.Position = UDim2.new(0, 44, 0.5, 0)
	bagN.Size = UDim2.new(1, -50, 0, 28)
	bag.Activated:Connect(function()
		Sounds.play("Ui")
		Bag.show()
	end)
	local function refresh()
		bagN.Text = ("%d/%d"):format(
			(player:GetAttribute("Boxes") :: number?) or 0,
			(player:GetAttribute("BoxSlots") :: number?) or 1
		)
		bag.Visible = not player:GetAttribute("InRun") and not player:GetAttribute("InWorkshop")
	end
	for _, a in { "Boxes", "BoxSlots", "InRun", "InWorkshop" } do
		player:GetAttributeChangedSignal(a):Connect(refresh)
	end
	refresh()
	-- a delivery's ? boxes: once the results card is gone, a big box pops up in the middle,
	-- "+N BOX!", and flies down into the counter, which pops (2026-11-22: the reward needs a
	-- moment, they're no longer picked up on the street)
	Net.on("RunFinished", function(r: any)
		local n = type(r) == "table" and tonumber(r.Boxes) or 0
		if n == nil or n <= 0 then
			return
		end
		task.wait(1)
		while
			sg.Parent
			and (
				player.PlayerGui:FindFirstChild("Stamp")
				or player:GetAttribute("InRun")
				or not bag.Visible
			)
		do
			task.wait(0.2)
		end
		task.wait(0.4)
		local holder = Instance.new("Frame")
		holder.BackgroundTransparency = 1
		holder.AnchorPoint = Vector2.new(0.5, 0.5)
		holder.Position = UDim2.fromScale(0.5, 0.42)
		holder.Size = UDim2.fromOffset(150, 150)
		holder.ZIndex = 20
		holder.Parent = sg
		local glow = Instance.new("Frame")
		glow.AnchorPoint = Vector2.new(0.5, 0.5)
		glow.Position = UDim2.fromScale(0.5, 0.5)
		glow.Size = UDim2.fromScale(1.6, 1.6)
		glow.BackgroundColor3 = C.Butter
		glow.BackgroundTransparency = 0.45
		Instance.new("UICorner", glow).CornerRadius = UDim.new(1, 0)
		glow.Parent = holder
		local face = Instance.new("Frame")
		face.BackgroundTransparency = 1
		face.Size = UDim2.fromScale(1, 1)
		face.Parent = holder
		BoxLook.face(face, 150, 21)
		local word = Panel.text(
			holder,
			("+%d BOX%s!"):format(n, if n == 1 then "" else "ES"),
			C.Butter,
			40,
			Enum.Font.LuckiestGuy
		)
		word.TextStrokeColor3 = C.InkPlum
		word.TextStrokeTransparency = 0
		word.AnchorPoint = Vector2.new(0.5, 0)
		word.Position = UDim2.new(0.5, 0, 1, 12)
		word.Size = UDim2.fromOffset(320, 46)
		local sc = Instance.new("UIScale")
		sc.Scale = 0.2
		sc.Parent = holder
		Sounds.play("Ui")
		TweenService:Create(sc, TweenInfo.new(0.45, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		TweenService:Create(holder, TweenInfo.new(0.6, Enum.EasingStyle.Quad), { Rotation = 360 })
			:Play()
		task.wait(1.6)
		word.Visible, glow.Visible = false, false
		TweenService
			:Create(holder, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Position = UDim2.new(0.5, 0, 1, -32),
			})
			:Play()
		TweenService:Create(sc, TweenInfo.new(0.4), { Scale = 0.2 }):Play()
		task.wait(0.4)
		holder:Destroy()
		local bs = bag:FindFirstChildOfClass("UIScale") or Instance.new("UIScale", bag)
		bs.Scale = 1.3
		TweenService:Create(bs, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end)
end

function Bag.init()
	Net.on("Inventory", function(inv)
		if type(inv) == "table" then
			items = inv
		end
	end)
	Net.on("UnboxerOpen", function()
		Sounds.play("Ui")
		Bag.unboxer()
	end)
end

function Bag.start()
	buildBar()
end

return Bag
