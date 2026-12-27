--!strict
-- UpdateGift  (client controller)  Skullduggery
--
-- OWNS: FREE GUNS!, the window that tells you what the update gave you (config/Cosmetics.Gift; the user,
--   2026-12-26: "Tell them you get all this free stuff"). The things are already yours
--   (services/Wardrobe); this shows them, once, the first time you're free to look in the lobby. One
--   button, TAKE, which also puts the first one on (not over one you've picked yourself; the card after it
--   says which: controllers/Equipped). A round taking you shuts it, and it's back after.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Cosmetics = require(ReplicatedStorage.Shared.config.Cosmetics)
local Net = require(ReplicatedStorage.Shared.net)
local UiSound = require(ReplicatedStorage.Shared.util.UiSound)
local G = require(script.Parent.Night.gallery)
local Paper = require(script.Parent.Night.paper)
local Locker = require(script.Parent.Wardrobe.locker)
local Windows = require(script.Parent.Parent.ui.Windows)

local UpdateGift = {}

local player = Players.LocalPlayer
local make = G.make

local W, H = 760, 470
local SIDE, TOP, GAP = 30, 56, 20
local CARD_H = 260

local gui: ScreenGui? = nil
local taken = false -- TAKE pressed (the server's word for it is a moment behind)

local function shut()
	if gui then
		gui:Destroy()
		gui = nil
		Windows.closed("UpdateGift")
	end
end

local function take()
	taken = true
	local first = Cosmetics.Gift.items[1]
	UiSound.play(UiSound.COIN, 1)
	Net.fire("Wardrobe", "gift", first.kind, first.id)
	shut()
end

local function open()
	local sg = make("ScreenGui", {
		Name = "UpdateGift",
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 40,
	}, player:WaitForChild("PlayerGui"))
	gui = sg
	make("Frame", {
		Name = "Dim",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.5,
		BorderSizePixel = 0,
		Active = true,
	}, sg)
	local holder, panel = Paper.window(sg, {
		Name = "Window",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(W, H),
	}, W)
	G.fit(holder, W + 40, H + 90)
	Paper.ransom(panel, 60, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 6),
		ZIndex = 4,
	}).set("FREE GUNS!", "bright")
	local body = make("Frame", {
		Name = "Body",
		Position = UDim2.fromOffset(SIDE, TOP),
		Size = UDim2.new(1, -SIDE * 2, 0, CARD_H),
		BackgroundTransparency = 1,
	}, panel)
	local n = #Cosmetics.Gift.items
	local w = (W - SIDE * 2 - GAP * (n - 1)) / n
	for k, e in Cosmetics.Gift.items do
		local item = Cosmetics.find(e.kind, e.id)
		Locker.card({ grid = body } :: any, { x = (k - 1) * (w + GAP), y = 0, w = w, h = CARD_H }, {
			kind = e.kind,
			item = item,
			name = item.name,
			colour = (Locker.rarity(item)),
			tag = "FREE",
			tagInk = Paper.GREEN,
			tagBig = true,
			still = true,
		}).Selectable =
			false
	end
	make("TextLabel", {
		Position = UDim2.fromOffset(SIDE, TOP + CARD_H + 8),
		Size = UDim2.new(1, -SIDE * 2, 0, 34),
		BackgroundTransparency = 1,
		FontFace = Paper.LABEL,
		TextSize = 26,
		TextColor3 = Paper.INK,
		Text = "FOR PLAYING THIS UPDATE. BOTH ARE YOURS TO KEEP!",
	}, panel)
	local b = G.button(panel, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -26),
		Size = UDim2.fromOffset(320, 70),
		TextSize = 40,
	})
	b.button:SetAttribute("First", true) -- (a controller starts on it: ui/Focus)
	make("UIStroke", {
		Color = Paper.INK,
		Thickness = 2.5,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, b.button)
	b.set("TAKE!", "green")
	b.button.Activated:Connect(take)
	Windows.opened("UpdateGift", function()
		sg:Destroy()
		gui = nil
	end)
	holder.Position = UDim2.new(0.5, 0, 0.5, 16)
	TweenService:Create(
		holder,
		TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Position = UDim2.fromScale(0.5, 0.5) }
	):Play()
end

function UpdateGift.init() end

function UpdateGift.start()
	for _, attr in { "InRound", "TourShown" } do
		player:GetAttributeChangedSignal(attr):Connect(function()
			if player:GetAttribute(attr) == true then
				shut()
			end
		end)
	end
	task.spawn(function()
		-- (until it's been taken; "GiftNew" comes with your things)
		while
			not taken
			and (player:GetAttribute("Owned") == nil or player:GetAttribute("GiftNew") == true)
		do
			if
				gui == nil
				and player:GetAttribute("GiftNew") == true
				-- (or the dressing lesson has asked for it: Arrival/dressing)
				and (player:GetAttribute("Arriving") ~= true or player:GetAttribute("GiftNow") == true)
				and player:GetAttribute("InRound") ~= true
				and player:GetAttribute("TourShown") ~= true
				and player:GetAttribute("InLobby") == true
				and not Windows.busy()
			then
				open()
			end
			task.wait(0.4)
		end
	end)
end

return UpdateGift
