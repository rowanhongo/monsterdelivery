--!strict
-- CrateShop  (client controller)  GREYBOX (D69, D70)
--
-- OWNS: The basket shop panel, opened from the BASKET RESTOCK ticket on the top bar
--   (CrateShop.toggle). Built for phones first (D70): fixed, readable text sizes (no UIScale
--   shrinking everything), a panel that fits the screen, two tabs for the two shelves and a
--   scrolling list of basket cards.
--   * Tabs: EVERY 5 MIN (Starter..Rare) and SPECIAL (Epic, Legendary: best odds, every 30
--     min), each with its own restock countdown.
--   * A card: basket icon, name, how many are left (or LUCKY / SOLD OUT), every odd as a
--     coloured rarity chip with its percent (all of them, summing to 100: Roblox paid random
--     items policy, shown BEFORE buying) and a BUY button with the price. A basket you can't
--     afford yet shows a "saving" fill. The lucky tier shows the boosted odds it sells at.
--   * Under the cards: the babies inside this restock, by rarity.
--   Stock and luck come from the server (Stock_<Id>, StockLucky, CratesRestricted); the
--   server re-checks everything on CrateBuy.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.config.Crate)
local CrateLineup = require(ReplicatedStorage.Shared.util.CrateLineup)
local Net = require(ReplicatedStorage.Shared.net)
local Palette = require(ReplicatedStorage.Shared.config.Palette)
local Rarities = require(ReplicatedStorage.Shared.config.Rarities)

local player = Players.LocalPlayer
local C = Palette.Core

local MAX_W, MAX_H = 620, 560
local HEAD_H = 58
local TAB_H = 46
local CARD_H = 108
local FONT = Enum.Font.FredokaOne
local BODY = Enum.Font.GothamMedium

local CrateShop = {}

type Card = {
	Frame: Frame,
	Shelf: string,
	Left: TextLabel,
	Lucky: TextLabel,
	Chips: Frame,
	Buy: TextButton,
	Price: TextLabel,
	Fill: Frame,
	OddsKey: string,
}

local gui: ScreenGui
local panel: Frame
local list: ScrollingFrame
local title: TextLabel
local subtitle: TextLabel
local inside: TextLabel
local tabs: { [string]: { Button: TextButton, Label: TextLabel } } = {}
local cards: { [string]: Card } = {}

local function edge(p: GuiObject, radius: number, thickness: number?)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = p
	if thickness then
		local s = Instance.new("UIStroke")
		s.Color = C.InkPlum
		s.Thickness = thickness
		s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		s.Parent = p
	end
end

local function text(
	parent: Instance,
	t: string,
	colour: Color3,
	size: number,
	font: Enum.Font?
): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = font or FONT
	l.TextSize = size
	l.Text = t
	l.TextColor3 = colour
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextYAlignment = Enum.TextYAlignment.Center
	l.Parent = parent
	return l
end

local function commas(n: number): string
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

local function pct(p: number): string
	return if p == math.floor(p) then string.format("%d%%", p) else string.format("%.1f%%", p)
end

local function clock(seconds: number): string
	seconds = math.floor(seconds)
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

-- dark text on the pale rarity colours, cream on the deep ones
local function inkOn(colour: Color3): Color3
	local l = 0.299 * colour.R + 0.587 * colour.G + 0.114 * colour.B
	return if l > 0.6 then C.InkPlum else C.CreamPaper
end

local function fillChips(card: Card, odds: { [string]: number })
	for _, old in card.Chips:GetChildren() do
		if old:IsA("TextLabel") then
			old:Destroy()
		end
	end
	for i, rarity in Rarities.Order do
		local p = odds[rarity]
		if p == nil then
			continue
		end
		local colour = (Palette.Rarity :: any)[rarity]
		local chip = text(card.Chips, rarity .. " " .. pct(p), inkOn(colour), 14)
		chip.LayoutOrder = i
		chip.BackgroundTransparency = 0
		chip.BackgroundColor3 = colour
		chip.AutomaticSize = Enum.AutomaticSize.X
		chip.Size = UDim2.fromOffset(0, 24)
		chip.TextXAlignment = Enum.TextXAlignment.Center
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 8), UDim.new(0, 8)
		pad.Parent = chip
		edge(chip, 12)
	end
end

local function makeCard(tier: any, order: number): Card
	local f = Instance.new("Frame")
	f.Name = tier.Id
	f.LayoutOrder = order
	f.Size = UDim2.new(1, -8, 0, CARD_H)
	f.BackgroundColor3 = C.PaperShade
	edge(f, 14, 2)
	f.Parent = list

	-- basket icon: kraft box with a cream blanket
	local icon = Instance.new("Frame")
	icon.Position = UDim2.fromOffset(12, 16)
	icon.Size = UDim2.fromOffset(60, 52)
	icon.BackgroundColor3 = C.ParcelKraft
	edge(icon, 10, 2)
	icon.Parent = f
	local blanket = Instance.new("Frame")
	blanket.Position = UDim2.fromOffset(-4, -6)
	blanket.Size = UDim2.new(1, 8, 0, 18)
	blanket.BackgroundColor3 = C.CreamPaper
	edge(blanket, 9, 2)
	blanket.Parent = icon

	local name = text(f, tier.Id, C.InkPlum, 22)
	name.Position = UDim2.fromOffset(84, 8)
	name.Size = UDim2.new(1, -220, 0, 26)
	local left = text(f, "", C.MutedPlum, 15, BODY)
	left.Position = UDim2.fromOffset(84, 34)
	left.Size = UDim2.new(1, -220, 0, 18)
	local lucky = text(icon, "LUCKY!", C.CreamPaper, 13)
	lucky.BackgroundTransparency = 0
	lucky.BackgroundColor3 = C.PostboxTeal
	lucky.TextXAlignment = Enum.TextXAlignment.Center
	lucky.Position = UDim2.new(0, -6, 1, 4)
	lucky.Size = UDim2.new(1, 12, 0, 22)
	lucky.ZIndex = 3
	lucky.Visible = false
	edge(lucky, 8, 2)

	local chips = Instance.new("Frame")
	chips.BackgroundTransparency = 1
	chips.Position = UDim2.fromOffset(84, 56)
	chips.Size = UDim2.new(1, -220, 0, 52)
	chips.Parent = f
	local flow = Instance.new("UIListLayout")
	flow.FillDirection = Enum.FillDirection.Horizontal
	flow.Wraps = true
	flow.Padding = UDim.new(0, 5)
	flow.SortOrder = Enum.SortOrder.LayoutOrder
	flow.Parent = chips

	local buy = Instance.new("TextButton")
	buy.AnchorPoint = Vector2.new(1, 0.5)
	buy.Position = UDim2.new(1, -12, 0.5, 0)
	buy.Size = UDim2.fromOffset(118, 68)
	buy.BackgroundColor3 = C.Butter
	buy.Text = ""
	buy.ClipsDescendants = true
	edge(buy, 14, 3)
	buy.Parent = f
	local fill = Instance.new("Frame")
	fill.BorderSizePixel = 0
	fill.BackgroundColor3 = C.PostboxTeal
	fill.BackgroundTransparency = 0.5
	fill.Size = UDim2.fromScale(0, 1)
	fill.Parent = buy
	local cap = text(buy, "BUY", C.InkPlum, 14)
	cap.TextXAlignment = Enum.TextXAlignment.Center
	cap.Position = UDim2.fromOffset(0, 6)
	cap.Size = UDim2.new(1, 0, 0, 16)
	cap.ZIndex = 2
	local price = text(buy, commas(tier.Price), C.InkPlum, 24)
	price.TextXAlignment = Enum.TextXAlignment.Center
	price.Position = UDim2.fromOffset(0, 24)
	price.Size = UDim2.new(1, 0, 0, 34)
	price.ZIndex = 2
	buy.Activated:Connect(function()
		Net.fire("CrateBuy", tier.Id)
	end)

	return {
		Frame = f,
		Shelf = tier.Shelf,
		Left = left,
		Lucky = lucky,
		Chips = chips,
		Buy = buy,
		Price = cap,
		Fill = fill,
		OddsKey = "",
	}
end

local function selectShelf(which: string)
	for id, tab in tabs do
		local on = id == which
		tab.Button.BackgroundColor3 = if on
			then (if id == "Big" then C.PostboxTeal else C.Butter)
			else C.PaperShade
		tab.Label.TextColor3 = if on and id == "Big" then C.CreamPaper else C.InkPlum
	end
	for _, card in cards do
		card.Frame.Visible = card.Shelf == which
	end
	list.CanvasPosition = Vector2.zero
end

local function build()
	gui = Instance.new("ScreenGui")
	gui.Name = "CrateShop"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 15
	gui.Enabled = false
	gui.Parent = player:WaitForChild("PlayerGui")

	-- tap outside the panel to close
	local shade = Instance.new("TextButton")
	shade.Text = ""
	shade.AutoButtonColor = false
	shade.BackgroundColor3 = C.InkPlum
	shade.BackgroundTransparency = 0.55
	shade.Size = UDim2.fromScale(1, 1)
	shade.Parent = gui
	shade.Activated:Connect(function()
		gui.Enabled = false
	end)

	panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.BackgroundColor3 = C.CreamPaper
	panel.Active = true
	edge(panel, 20, 3)
	panel.Parent = gui

	title = text(panel, "BASKET SHOP", C.InkPlum, 26)
	title.Position = UDim2.fromOffset(18, 8)
	title.Size = UDim2.new(1, -90, 0, 28)
	subtitle = text(panel, "", C.MutedPlum, 14, BODY)
	subtitle.Position = UDim2.fromOffset(18, 36)
	subtitle.Size = UDim2.new(1, -90, 0, 16)

	local close = Instance.new("TextButton")
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -10, 0, 8)
	close.Size = UDim2.fromOffset(44, 44)
	close.BackgroundColor3 = C.StampRed
	close.Font = FONT
	close.TextSize = 24
	close.Text = "X"
	close.TextColor3 = C.CreamPaper
	edge(close, 22, 3)
	close.Parent = panel
	close.Activated:Connect(function()
		gui.Enabled = false
	end)

	-- the two shelves as tabs
	for i, id in { "Quick", "Big" } do
		local b = Instance.new("TextButton")
		b.Text = ""
		b.Position = UDim2.new((i - 1) * 0.5, if i == 1 then 12 else 4, 0, HEAD_H)
		b.Size = UDim2.new(0.5, -16, 0, TAB_H - 6)
		b.BackgroundColor3 = C.PaperShade
		edge(b, 12, 2)
		b.Parent = panel
		local l = text(b, "", C.InkPlum, 16)
		l.TextXAlignment = Enum.TextXAlignment.Center
		l.Size = UDim2.fromScale(1, 1)
		l.TextWrapped = true
		b.Activated:Connect(function()
			selectShelf(id)
		end)
		tabs[id] = { Button = b, Label = l }
	end

	list = Instance.new("ScrollingFrame")
	list.Position = UDim2.fromOffset(12, HEAD_H + TAB_H + 4)
	list.Size = UDim2.new(1, -16, 1, -(HEAD_H + TAB_H + 14))
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 6
	list.ScrollBarImageColor3 = C.MutedPlum
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.Parent = panel
	local stack = Instance.new("UIListLayout")
	stack.Padding = UDim.new(0, 8)
	stack.SortOrder = Enum.SortOrder.LayoutOrder
	stack.Parent = list
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 2), UDim.new(0, 8)
	pad.Parent = list

	for i, tier in Config.Tiers do
		cards[tier.Id] = makeCard(tier, i)
	end

	inside = text(list, "", C.InkPlum, 14, BODY)
	inside.LayoutOrder = 100
	inside.Size = UDim2.new(1, -8, 0, 0)
	inside.AutomaticSize = Enum.AutomaticSize.Y
	inside.TextWrapped = true
	inside.RichText = true
	inside.TextYAlignment = Enum.TextYAlignment.Top
	local foot = text(
		list,
		"Each rarity is one of its babies above, equal chance. A dearer basket only improves the odds.",
		C.MutedPlum,
		12,
		BODY
	)
	foot.LayoutOrder = 101
	foot.Size = UDim2.new(1, -8, 0, 0)
	foot.AutomaticSize = Enum.AutomaticSize.Y
	foot.TextWrapped = true

	selectShelf("Quick")
end

local function fit()
	local view = workspace.CurrentCamera.ViewportSize
	panel.Size = UDim2.fromOffset(math.min(MAX_W, view.X - 24), math.min(MAX_H, view.Y - 24))
end

local shownWindow = -1
local function refresh()
	local now = workspace:GetServerTimeNow()
	local window = CrateLineup.window(now, "Quick")
	if window ~= shownWindow then
		shownWindow = window
		local restock = CrateLineup.get(window)
		subtitle.Text = restock.Name .. "  ·  dearer baskets have better odds"
		local lines = { "<b>Inside this restock</b>" }
		for _, rarity in Rarities.Order do
			local babies = restock.Mix[rarity]
			if babies and #babies > 0 then
				local names = {}
				for _, sp in babies do
					table.insert(names, sp.Name)
				end
				table.insert(lines, "<b>" .. rarity .. ":</b> " .. table.concat(names, ", "))
			end
		end
		inside.Text = table.concat(lines, "\n")
	end
	tabs.Quick.Label.Text = "EVERY 5 MIN  ·  " .. clock(CrateLineup.secondsLeft(now, "Quick"))
	tabs.Big.Label.Text = "SPECIAL  ·  " .. clock(CrateLineup.secondsLeft(now, "Big"))

	local tips = (player:GetAttribute("Tips") or 0) :: number
	local lucky = player:GetAttribute("StockLucky") :: string?
	local restricted = player:GetAttribute("CratesRestricted") ~= false
	for _, tier in Config.Tiers do
		local card = cards[tier.Id]
		local left = (player:GetAttribute("Stock_" .. tier.Id) or 0) :: number
		local isLucky = lucky == tier.Id
		card.Lucky.Visible = isLucky
		local key = if isLucky then "lucky" else "plain"
		if card.OddsKey ~= key then
			card.OddsKey = key
			fillChips(card, Config.odds(tier.Id, lucky))
		end
		card.Left.Text = if left < 0
			then "Always in stock"
			elseif left == 0 then "SOLD OUT  ·  wait for the restock"
			else left .. " left this restock"
		local can = left ~= 0 and tips >= tier.Price and not restricted
		card.Price.Text = if restricted
			then "N/A"
			elseif left == 0 then "SOLD OUT"
			elseif can then "BUY"
			else "SAVING"
		card.Buy.BackgroundColor3 = if can then C.Butter else C.PaperShade
		card.Buy.AutoButtonColor = can
		card.Fill.Size =
			UDim2.fromScale(if can or left == 0 then 0 else math.clamp(tips / tier.Price, 0, 1), 1)
	end
end

function CrateShop.toggle()
	gui.Enabled = not gui.Enabled
	if gui.Enabled then
		fit()
		refresh()
	end
end

function CrateShop.init()
	build()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
end

function CrateShop.start()
	local last = 0
	RunService.Heartbeat:Connect(function()
		if gui.Enabled and os.clock() - last > 0.25 then
			last = os.clock()
			refresh()
		end
	end)
end

return CrateShop
