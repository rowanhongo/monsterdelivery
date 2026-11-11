--!strict
-- CrateShop  (client controller)  GREYBOX (D69)
--
-- OWNS: The basket restock shop panel, opened from the BASKET RESTOCK ticket on the top bar
--   (CrateShop.toggle). One row per basket tier: its name, price, how many are left this
--   restock, its odds as percentages (all of them, summing to 100: Roblox paid random items
--   policy, shown BEFORE buying) and a BUY button. A tier you can't afford yet shows a "saving"
--   fill on its button. The lucky tier of a restock wears a LUCKY tag and shows the boosted
--   odds it really sells at. Under the rows: the babies inside this restock, by rarity, and
--   both restock countdowns. Stock and luck come from the server (Stock_<Id>, StockLucky);
--   the server re-checks everything on CrateBuy.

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

local W = 560
local ROW_H = 64
local HEAD_H = 70
local SECTION_H = 30 -- the shelf headers: "EVERY 5 MINUTES" and "SPECIAL BASKETS"
local SECTIONS = {
	Quick = "EVERY 5 MINUTES",
	Big = "SPECIAL BASKETS  ·  best odds, every 30 min",
}
local FOOT_H = 84

local CrateShop = {}

local gui: ScreenGui
local panel: Frame
local scale: UIScale
local title: TextLabel
local clocks: TextLabel
local headers: { [string]: TextLabel } = {}
local inside: TextLabel
type Row = {
	Odds: TextLabel,
	Left: TextLabel,
	Buy: TextButton,
	Fill: Frame,
	Lucky: TextLabel,
	Name: TextLabel,
}
local rows: { [string]: Row } = {}

local function edge(p: GuiObject, radius: number, thickness: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = p
	local s = Instance.new("UIStroke")
	s.Color = C.InkPlum
	s.Thickness = thickness
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = p
end

local function text(parent: Instance, t: string, colour: Color3, font: Enum.Font?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = font or Enum.Font.FredokaOne
	l.TextScaled = true
	l.Text = t
	l.TextColor3 = colour
	l.TextXAlignment = Enum.TextXAlignment.Left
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

local function oddsText(odds: { [string]: number }): string
	local parts = {}
	for _, rarity in Rarities.Order do
		local p = odds[rarity]
		if p then
			table.insert(parts, rarity .. " " .. pct(p))
		end
	end
	return table.concat(parts, "  ·  ")
end

local function clock(seconds: number): string
	seconds = math.floor(seconds)
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

local function build()
	gui = Instance.new("ScreenGui")
	gui.Name = "CrateShop"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 15
	gui.Enabled = false
	gui.Parent = player:WaitForChild("PlayerGui")

	local h = HEAD_H + #Config.Tiers * (ROW_H + 8) + 2 * SECTION_H + FOOT_H
	panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.52)
	panel.Size = UDim2.fromOffset(W, h)
	panel.BackgroundColor3 = C.CreamPaper
	edge(panel, 18, 3)
	panel.Parent = gui
	scale = Instance.new("UIScale")
	scale.Parent = panel

	title = text(panel, "", C.InkPlum)
	title.Position = UDim2.fromOffset(18, 12)
	title.Size = UDim2.new(1, -80, 0, 30)
	clocks = text(panel, "", C.MutedPlum)
	clocks.Position = UDim2.fromOffset(18, 44)
	clocks.Size = UDim2.new(1, -80, 0, 18)

	local close = Instance.new("TextButton")
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -12, 0, 12)
	close.Size = UDim2.fromOffset(44, 44)
	close.BackgroundColor3 = C.StampRed
	close.Font = Enum.Font.FredokaOne
	close.TextScaled = true
	close.Text = "X"
	close.TextColor3 = C.CreamPaper
	edge(close, 22, 3)
	close.Parent = panel
	close.Activated:Connect(function()
		gui.Enabled = false
	end)

	local y = HEAD_H
	local shelf = ""
	for _, tier in Config.Tiers do
		if tier.Shelf ~= shelf then
			-- a header per shelf, so the 30-minute "special" baskets read as their own shelf
			shelf = tier.Shelf
			local head = text(panel, "", if shelf == "Big" then C.PostboxTeal else C.InkPlum)
			head.Position = UDim2.fromOffset(16, y + 4)
			head.Size = UDim2.new(1, -32, 0, SECTION_H - 8)
			headers[shelf] = head
			y += SECTION_H
		end
		local row = Instance.new("Frame")
		row.Position = UDim2.fromOffset(12, y)
		y += ROW_H + 8
		row.Size = UDim2.new(1, -24, 0, ROW_H)
		row.BackgroundColor3 = C.PaperShade
		edge(row, 12, 2)
		row.Parent = panel
		local name = text(row, tier.Id .. " Basket", C.InkPlum)
		name.Position = UDim2.fromOffset(12, 6)
		name.Size = UDim2.fromOffset(200, 26)
		local lucky = text(row, "LUCKY!", C.CreamPaper)
		lucky.BackgroundTransparency = 0
		lucky.BackgroundColor3 = C.PostboxTeal
		lucky.TextXAlignment = Enum.TextXAlignment.Center
		lucky.Position = UDim2.fromOffset(214, 8)
		lucky.Size = UDim2.fromOffset(70, 22)
		lucky.Visible = false
		edge(lucky, 8, 2)
		local left = text(row, "", C.MutedPlum)
		left.Position = UDim2.fromOffset(292, 8)
		left.Size = UDim2.fromOffset(90, 22)
		local odds = text(row, "", C.InkPlum, Enum.Font.GothamMedium)
		odds.Position = UDim2.fromOffset(12, 36)
		odds.Size = UDim2.new(1, -150, 0, 20)
		local buy = Instance.new("TextButton")
		buy.AnchorPoint = Vector2.new(1, 0.5)
		buy.Position = UDim2.new(1, -10, 0.5, 0)
		buy.Size = UDim2.fromOffset(126, ROW_H - 16)
		buy.BackgroundColor3 = C.Butter
		buy.Font = Enum.Font.FredokaOne
		buy.TextScaled = true
		buy.TextColor3 = C.InkPlum
		buy.ClipsDescendants = true
		edge(buy, 10, 3)
		buy.Parent = row
		local pad = Instance.new("UIPadding")
		pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 8), UDim.new(0, 8)
		pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 8), UDim.new(0, 8)
		pad.Parent = buy
		-- the "saving toward it" fill behind the price
		local fill = Instance.new("Frame")
		fill.BorderSizePixel = 0
		fill.BackgroundColor3 = C.PostboxTeal
		fill.BackgroundTransparency = 0.55
		fill.Position = UDim2.new(0, -8, 0, -8)
		fill.Size = UDim2.new(0, 0, 1, 16)
		fill.ZIndex = 0
		fill.Parent = buy
		buy.Activated:Connect(function()
			Net.fire("CrateBuy", tier.Id)
		end)
		rows[tier.Id] =
			{ Odds = odds, Left = left, Buy = buy, Fill = fill, Lucky = lucky, Name = name }
	end

	inside = text(panel, "", C.InkPlum, Enum.Font.GothamMedium)
	inside.Position = UDim2.new(0, 18, 1, -FOOT_H + 6)
	inside.Size = UDim2.new(1, -36, 0, FOOT_H - 34)
	inside.TextYAlignment = Enum.TextYAlignment.Top
	inside.TextScaled = false
	inside.TextSize = 15
	inside.TextWrapped = true
	inside.RichText = true
	local foot = text(
		panel,
		"Each rarity: one of its babies above, equal chance. A dearer basket only improves the odds.",
		C.MutedPlum,
		Enum.Font.GothamMedium
	)
	foot.Position = UDim2.new(0, 18, 1, -26)
	foot.Size = UDim2.new(1, -36, 0, 16)
end

local function fit()
	local view = workspace.CurrentCamera.ViewportSize
	local h = HEAD_H + #Config.Tiers * (ROW_H + 8) + 2 * SECTION_H + FOOT_H
	scale.Scale = math.min(1, (view.X - 24) / W, (view.Y - 24) / h)
end

local shownWindow = -1
local function refresh()
	local now = workspace:GetServerTimeNow()
	local window = CrateLineup.window(now, "Quick")
	local restock = CrateLineup.get(window)
	title.Text = restock.Name
	clocks.Text = "Pick a basket: dearer baskets have better odds"
	for shelf, head in headers do
		head.Text = (SECTIONS :: any)[shelf]
			.. "  ·  restock in "
			.. clock(CrateLineup.secondsLeft(now, shelf))
	end
	if window ~= shownWindow then
		shownWindow = window
		local lines = {}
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
		inside.Text = table.concat(lines, "   ")
	end
	local tips = (player:GetAttribute("Tips") or 0) :: number
	local lucky = player:GetAttribute("StockLucky") :: string?
	local restricted = player:GetAttribute("CratesRestricted") ~= false
	for _, tier in Config.Tiers do
		local row = rows[tier.Id]
		local left = (player:GetAttribute("Stock_" .. tier.Id) or 0) :: number
		row.Lucky.Visible = lucky == tier.Id
		row.Odds.Text = oddsText(Config.odds(tier.Id, lucky))
		row.Left.Text = if left < 0
			then "plenty"
			elseif left == 0 then "SOLD OUT"
			else left .. " left"
		local can = left ~= 0 and tips >= tier.Price and not restricted
		row.Buy.Text = if restricted then "N/A" else commas(tier.Price)
		row.Buy.BackgroundColor3 = if can then C.Butter else C.PaperShade
		row.Buy.AutoButtonColor = can
		row.Fill.Size = UDim2.new(if can then 0 else math.clamp(tips / tier.Price, 0, 1), 16, 1, 16)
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
