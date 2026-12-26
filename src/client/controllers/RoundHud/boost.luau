--!strict
-- RoundHud/boost  (client)  Skullduggery
--
-- BOOST IT OR BUY IT (services/Night/boost), opened from the red button on your lobby chance card.
-- Two cards side by side (the user, 2026-12-24: "So you can either boost or buy"):
--   * BOOST: your chance next tour now and with it, live ("MurdererChanceBoosted", Night/odds):
--     Roblox's paid random items rules want the odds before you buy. Not there for a player Roblox
--     doesn't allow paid random items for.
--   * BE THE MURDERER, outright: 100%, in red, and when: the next tour, or after how many others
--     who bought first ("MurdererQueue").
-- One button each: its price for this player, or SOON while its product isn't made. Bought, the
-- window shuts and the chance card says so.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.config.Night)
local Net = require(ReplicatedStorage.Shared.net)
local Own = require(ReplicatedStorage.Shared.util.Own)
local UiSound = require(ReplicatedStorage.Shared.util.UiSound)
local G = require(script.Parent.Parent.Night.gallery)
local Chunky = require(script.Parent.Parent.Night.chunky)
local Paper = require(script.Parent.Parent.Night.paper)
local Windows = require(script.Parent.Parent.Parent.ui.Windows)
local Track = require(script.Parent.Parent.Parent.ui.Track)
local Price = require(script.Parent.Parent.Parent.ui.Price)

local Boost = {}

local player = Players.LocalPlayer
local make = Paper.make
local CARD_W, CARD_H, GAP = 270, 272, 18
local H = 380

type Card = { frame: Frame, big: TextLabel, small: TextLabel?, note: TextLabel, buy: any }
local gui: ScreenGui? = nil
local holder: Frame? = nil
local boostCard: Card? = nil
local turnCard: Card? = nil
local beat: RBXScriptConnection? = nil
local builtWith: boolean? = nil -- whether the boost is in the window as built

local function shut()
	if gui then
		gui.Enabled = false
	end
	if beat then
		beat:Disconnect()
		beat = nil
	end
	Windows.closed("Boost")
end

-- one of the two: its name on a band, a big number, a line, its price
local function card(
	parent: Instance,
	order: number,
	name: string,
	red: boolean,
	remote: string
): Card
	local f = make("Frame", {
		Name = name,
		LayoutOrder = order,
		Size = UDim2.fromOffset(CARD_W, CARD_H),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
	}, parent)
	make("UICorner", { CornerRadius = UDim.new(0, 14) }, f)
	make("UIStroke", { Color = Paper.INK, Thickness = 4 }, f)
	make("UIGradient", {
		Rotation = 90,
		Color = if red
			then ColorSequence.new(Color3.fromHex("#F0505A"), Color3.fromHex("#9E1B2C"))
			else ColorSequence.new(Color3.fromHex("#FFD45E"), Color3.fromHex("#F39A2B")),
	}, f)
	-- (fat white words, outlined, as on the button)
	local function loud(t: TextLabel, thick: number)
		t.FontFace = Chunky.FONT
		t.TextColor3 = Color3.new(1, 1, 1)
		make("UIStroke", { Color = Paper.INK, Thickness = thick }, t)
	end
	loud(
		Paper.words(f, {
			Name = "Name",
			Position = UDim2.fromOffset(0, 16),
			Size = UDim2.new(1, 0, 0, 28),
			TextSize = 26,
			Text = name,
		}),
		2.5
	)
	local row = make("Frame", {
		Name = "Number",
		Position = UDim2.fromOffset(0, 48),
		Size = UDim2.new(1, 0, 0, 70),
		BackgroundTransparency = 1,
	}, f)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 10),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, row)
	local function number(k: number, size: number, text: string): TextLabel
		local t = Paper.words(row, {
			LayoutOrder = k,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromScale(0, 1),
			TextSize = size,
			Text = text,
		})
		loud(t, 3.5)
		return t
	end
	local small: TextLabel? = nil
	if not red then
		small = number(1, 36, "0%")
		Paper.words(row, {
			LayoutOrder = 2,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromScale(0, 1),
			FontFace = Paper.LABEL,
			TextSize = 34,
			TextColor3 = Paper.INK,
			Text = "→",
		})
	end
	local big = number(3, if red then 70 else 58, "100%")
	local note = Paper.words(f, {
		Name = "Note",
		Position = UDim2.fromOffset(12, 122),
		Size = UDim2.new(1, -24, 0, 54),
		FontFace = Paper.LABEL,
		TextSize = 21,
		TextWrapped = true,
		TextColor3 = if red then Paper.WHITE else Paper.INK,
	})
	local buy = Chunky.new(f, "Buy", "SOON", "dark", 34)
	buy.button.Position = UDim2.new(0.5, 0, 1, -48)
	buy.button.Size = UDim2.fromOffset(210, 64)
	buy.button.Activated:Connect(function()
		UiSound.play(UiSound.CLICK, 1)
		Net.fire(remote)
	end)
	return { frame = f, big = big, small = small, note = note, buy = buy }
end

local function build(both: boolean)
	if gui then
		gui:Destroy()
	end
	builtWith = both
	local W = (if both then CARD_W * 2 + GAP else CARD_W) + 80
	local g = make("ScreenGui", {
		Name = "MurdererBoost",
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ScreenInsets = Enum.ScreenInsets.None,
		DisplayOrder = 37,
		Enabled = false,
	}, player:WaitForChild("PlayerGui"))
	-- (the world dimmed by half behind it; a tap there shuts it)
	local dim = make("TextButton", {
		Name = "Dim",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.5,
		AutoButtonColor = false,
		Text = "",
	}, g)
	dim.Activated:Connect(shut)
	local h, panel = Paper.window(g, {
		Name = "Window",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(W, H),
		ZIndex = 2,
	}, W)
	G.fit(h, W + 40, H + 90)
	local titleRow = make("Frame", {
		Name = "Title",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 6),
		Size = UDim2.new(1, -2 * 70, 0, 52),
		BackgroundTransparency = 1,
		ZIndex = 6,
	}, panel)
	local title = Paper.ransom(titleRow, 52, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
	})
	title.set(if both then "BOOST OR BUY" else "BUY IT", "bright")
	make("UIScale", { Scale = math.min(1, (W - 150) / 330) }, title.frame)
	Paper.close(panel, { ZIndex = 7 }, shut)
	local row = make("Frame", {
		Name = "Cards",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -32),
		Size = UDim2.fromOffset(W - 80, CARD_H),
		BackgroundTransparency = 1,
	}, panel)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, GAP),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, row)
	boostCard = if both then card(row, 1, "BOOST YOUR CHANCE", false, "ShopBoost") else nil
	turnCard = card(row, 2, "BE THE MURDERER", true, "ShopTurn")
	gui, holder = g, h
end

-- the numbers and the prices, as they are now (the chances roll as players come and go)
local shown = ""
local function update()
	local ahead = tonumber(Own.get(player, "MurdererQueue")) or 0
	local held = Own.get(player, "MurdererBoost") ~= nil
	local now = tonumber(Own.get(player, "MurdererChance")) or 0
	local with = tonumber(Own.get(player, "MurdererChanceBoosted")) or now
	local boostPrice = if Config.Boost.product == 0
		then "SOON"
		else Price.text(Config.Boost.product, Config.Boost.robux)
	local turnPrice = if Config.Turn.product == 0
		then "SOON"
		else Price.text(Config.Turn.product, Config.Turn.robux)
	local all = table.concat(
		{ tostring(ahead), tostring(held), tostring(now), tostring(with), boostPrice, turnPrice },
		"|"
	)
	if all == shown then
		return
	end
	shown = all
	local b = boostCard
	if b then
		if b.small then
			b.small.Text = string.format("%d%%", now)
		end
		b.big.Text = string.format("%d%%", with)
		b.note.Text = if held
			then "Your boost is on!"
			else string.format("x%d chance, until it's you", Config.Boost.times)
		b.buy.set(
			if held then "BOOST ON" else boostPrice,
			if held or Config.Boost.product == 0 then "dark" else "green"
		)
	end
	local t = turnCard
	if t then
		t.note.Text = if ahead == 0
			then "Next round, for sure!"
			else string.format(
				"For sure, after %d other buyer%s",
				ahead,
				if ahead == 1 then "" else "s"
			)
		t.buy.set(turnPrice, if Config.Turn.product == 0 then "dark" else "green")
	end
end

function Boost.open()
	local both = player:GetAttribute("BoostOnSale") == true
	if gui == nil or builtWith ~= both then
		build(both)
	end
	local g = gui :: ScreenGui
	local h = holder :: Frame
	Windows.opened("Boost", shut)
	if both and Config.Boost.product ~= 0 then
		Track.send("offer_seen", "MurderBoost", "boost")
	end
	if Config.Turn.product ~= 0 then
		Track.send("offer_seen", "MurderTurn", "boost")
	end
	shown = ""
	update()
	if beat == nil then
		beat = RunService.Heartbeat:Connect(update)
	end
	if not g.Enabled then
		g.Enabled = true
		-- (it pops up from below, like every window)
		h.Position = UDim2.fromScale(0.5, 1.4)
		TweenService:Create(
			h,
			TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Position = UDim2.fromScale(0.5, 0.5) }
		):Play()
	end
end

-- (bought: it shuts, and the chance card says so)
for _, name in { "MurdererBoost", "MurdererTurn" } do
	Own.changed(player, name, function()
		if Own.get(player, name) ~= nil and gui and gui.Enabled then
			shut()
		end
	end)
end
-- (the prices asked for before the window's ever opened)
Price.fetch(Config.Boost.product)
Price.fetch(Config.Turn.product)

return Boost
