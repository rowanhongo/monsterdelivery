--!strict
-- RoundHud/boost  (client)  Skullduggery
--
-- THE MURDERER BOOST'S WINDOW (services/Night/boost). Opened from the BOOST on your lobby chance
-- card. Roblox's paid random items rules want the odds before you buy, so it says, live, your chance
-- next tour now and with the boost ("MurdererChanceBoosted", Night/odds), what it does, and has one
-- thing to press (one decision at a time): its Robux price, or SOON while the developer product
-- isn't made. Bought, it shuts by itself (your chance card then says the boost is on).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.config.Night)
local Net = require(ReplicatedStorage.Shared.net)
local UiSound = require(ReplicatedStorage.Shared.util.UiSound)
local G = require(script.Parent.Parent.Night.gallery)
local Paper = require(script.Parent.Parent.Night.paper)
local Windows = require(script.Parent.Parent.Parent.ui.Windows)
local Track = require(script.Parent.Parent.Parent.ui.Track)
local Price = require(script.Parent.Parent.Parent.ui.Price)

local Boost = {}

local player = Players.LocalPlayer
local make = Paper.make
local W, H = 460, 340

local gui: ScreenGui? = nil
local holder: Frame? = nil
local nowText: TextLabel? = nil
local withText: TextLabel? = nil
local beat: RBXScriptConnection? = nil
local buy: any = nil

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

local function build()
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
	title.set("MURDER BOOST", "bright")
	make("UIScale", { Scale = math.min(1, (W - 150) / 330) }, title.frame)
	Paper.close(panel, { ZIndex = 7 }, shut)
	Paper.words(panel, {
		Name = "Kicker",
		Position = UDim2.fromOffset(0, 62),
		Size = UDim2.new(1, 0, 0, 22),
		FontFace = Paper.LABEL,
		TextSize = 17,
		TextColor3 = Paper.FADED,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = "YOUR MURDERER CHANCE NEXT TOUR",
	})
	-- NOW  ->  WITH IT
	local row = make("Frame", {
		Name = "Odds",
		Position = UDim2.fromOffset(0, 88),
		Size = UDim2.new(1, 0, 0, 76),
		BackgroundTransparency = 1,
	}, panel)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 18),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, row)
	nowText = Paper.words(row, {
		LayoutOrder = 1,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromScale(0, 1),
		FontFace = Paper.LABEL,
		TextSize = 44,
		TextColor3 = Paper.FADED,
		Text = "0%",
	})
	Paper.words(row, {
		LayoutOrder = 2,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromScale(0, 1),
		FontFace = Paper.LABEL,
		TextSize = 34,
		TextColor3 = Paper.INK,
		Text = "→",
	})
	withText = Paper.words(row, {
		LayoutOrder = 3,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromScale(0, 1),
		FontFace = Paper.LABEL,
		TextSize = 64,
		TextColor3 = Paper.BLOOD,
		Text = "0%",
	})
	Paper.words(panel, {
		Name = "Note",
		Position = UDim2.fromOffset(36, 172),
		Size = UDim2.new(1, -72, 0, 64),
		FontFace = Paper.BODY,
		TextSize = 15,
		TextWrapped = true,
		TextColor3 = Paper.INK,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Top,
		Text = string.format(
			"x%d your chance to be the murderer, every tour until you are. "
				.. "The chances change as players join, leave and wait their turn.",
			Config.Boost.times
		),
	})
	local ready = Config.Boost.product ~= 0
	local b = G.button(panel, {
		Name = "Buy",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -30),
		Size = UDim2.fromOffset(220, 54),
		TextSize = 22,
		ZIndex = 3,
	})
	buy = b
	b.button.Activated:Connect(function()
		if ready then
			UiSound.play(UiSound.CLICK, 1)
			Net.fire("ShopBoost")
		end
	end)
	-- (bought: it shuts, and the chance card says it's on)
	player:GetAttributeChangedSignal("MurdererBoost"):Connect(function()
		if player:GetAttribute("MurdererBoost") ~= nil then
			shut()
		end
	end)
	gui, holder = g, h
end

-- the two numbers, as they are now (they roll as players come and go)
local function update()
	local now = player:GetAttribute("MurdererChance")
	local with = player:GetAttribute("MurdererChanceBoosted")
	if nowText and withText then
		nowText.Text = string.format("%d%%", if type(now) == "number" then now else 0)
		withText.Text = string.format("%d%%", if type(with) == "number" then with else 0)
	end
end

function Boost.open()
	if gui == nil then
		build()
	end
	local g = gui :: ScreenGui
	local h = holder :: Frame
	Windows.opened("Boost", shut)
	-- (this player's own price, regional pricing: ui/Price)
	local ready = Config.Boost.product ~= 0
	if ready then
		Track.send("offer_seen", "MurderBoost", "boost")
	end
	buy.set(
		if ready then Price.text(Config.Boost.product, Config.Boost.robux) else "SOON",
		if ready then "green" else "dark"
	)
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

-- (the price asked for before the window's ever opened, and put on it if it comes in while open)
Price.fetch(Config.Boost.product)
Price.onKnown(function()
	if buy ~= nil and gui ~= nil and gui.Enabled and Config.Boost.product ~= 0 then
		buy.set(Price.text(Config.Boost.product, Config.Boost.robux), "green")
	end
end)

return Boost
