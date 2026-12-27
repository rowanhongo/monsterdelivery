--!strict
-- Equipped  (client controller)  Skullduggery
--
-- OWNS: the card that comes up with every new thing you get (the user, 2026-12-27: "when people get
--   new guns... auto equips, and then tells them the current gun is auto equipped"): its picture,
--   KRAMPUS EQUIPPED!, where to change it, and one button. Bought, won, claimed or given, they all
--   come here ("WardrobeSaid" "new", services/Wardrobe). Two given at once: it says which one is on,
--   and that the other's in your inventory. One at a time, over whatever window it came from; never
--   in a round or over its end screens (it waits).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Cosmetics = require(ReplicatedStorage.Shared.config.Cosmetics)
local Net = require(ReplicatedStorage.Shared.net)
local UiSound = require(ReplicatedStorage.Shared.util.UiSound)
local Chunky = require(script.Parent.Night.chunky)
local G = require(script.Parent.Night.gallery)
local Paper = require(script.Parent.Night.paper)
local Focus = require(script.Parent.Parent.ui.Focus)
local Locker = require(script.Parent.Wardrobe.locker)

local Equipped = {}

local player = Players.LocalPlayer
local make = Paper.make

type News = { kind: string, id: string, worn: boolean, also: { string } }

local KICKER = { Hats = "NEW HAT!", Knife = "NEW KNIFE!", Revolver = "NEW GUN!" }
local W, H = 560, 340
local PIC = 160

local queue: { News } = {}
local showing = false

-- is one up, or about to be?
function Equipped.busy(): boolean
	return showing or #queue > 0
end

local function free(): boolean
	return player:GetAttribute("InRound") ~= true
		and player:GetAttribute("TourShown") ~= true
		and player:GetAttribute("Practising") == nil
end

local function card(n: News)
	local item = Cosmetics.find(n.kind, n.id)
	if item == nil then
		return
	end
	local name = string.upper(item.name)
	local gui = make("ScreenGui", {
		Name = "Equipped",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ScreenInsets = Enum.ScreenInsets.None,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 44,
	}, player:WaitForChild("PlayerGui"))
	make("TextButton", {
		Name = "Dim",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.5,
		AutoButtonColor = false,
		Text = "",
	}, gui)
	local holder, panel = Paper.window(gui, {
		Name = "Window",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 20),
		Size = UDim2.fromOffset(W, H),
		ZIndex = 2,
	}, W)
	G.fit(holder, W + 60, H + 110)
	local head = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 4),
		Size = UDim2.new(1, -40, 0, 56),
		BackgroundTransparency = 1,
		ZIndex = 6,
	}, panel)
	Paper.ransom(head, 52, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
	}).set(KICKER[n.kind] or "NEW!", "bright")
	Locker.card({ grid = panel } :: any, { x = 26, y = 52, w = PIC, h = PIC }, {
		kind = n.kind,
		item = item,
		name = item.name,
		colour = (Locker.rarity(item)),
		still = true,
	}).Selectable =
		false
	-- KRAMPUS EQUIPPED!, big (bare words: in a box it looked like a second button)
	local banner = make("Frame", {
		Name = "Banner",
		Position = UDim2.fromOffset(26 + PIC + 18, 52),
		Size = UDim2.new(1, -26 * 2 - PIC - 18, 0, 104),
		BackgroundTransparency = 1,
		ZIndex = 2,
	}, panel)
	local said = make("TextLabel", {
		Name = "Said",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.52),
		Size = UDim2.new(1, -20, 1, -14),
		BackgroundTransparency = 1,
		FontFace = Chunky.FONT,
		TextScaled = true,
		TextWrapped = true,
		TextColor3 = if n.worn then Color3.fromHex("#5BD63F") else Color3.fromHex("#FFC94A"),
		Text = name .. (if n.worn then "\nEQUIPPED!" else "\nIS YOURS!"),
		ZIndex = 3,
	}, banner)
	make("UITextSizeConstraint", { MaxTextSize = 50 }, said)
	make("UIStroke", { Color = Paper.INK, Thickness = 3 }, said)
	-- where to change it, and what else came
	local line
	if #n.also > 0 and n.worn then
		line = string.format(
			"Change it in your inventory.\n%s is in there too!",
			string.upper(n.also[1])
		)
	elseif #n.also > 0 then
		line = string.format("%s is too! They're in your inventory.", string.upper(n.also[1]))
	elseif n.worn then
		line = "Change it in your inventory."
	else
		line = "It's in your inventory."
	end
	Paper.words(panel, {
		Name = "Line",
		Position = UDim2.fromOffset(26 + PIC + 18, 162),
		Size = UDim2.new(1, -26 * 2 - PIC - 18, 0, 50),
		FontFace = Paper.LABEL,
		TextSize = 24,
		TextWrapped = true,
		TextColor3 = Paper.INK,
		Text = line,
		ZIndex = 2,
	})
	local nice = Chunky.new(panel, "Nice", "NICE!", "green", 40).button
	nice.Position = UDim2.new(0.5, 0, 1, -66)
	nice.Size = UDim2.fromOffset(240, 78)
	local done = false
	nice.Activated:Connect(function()
		UiSound.play(UiSound.CLICK, 1)
		done = true
	end)
	Focus.add({ panel }, {
		first = nice,
		back = function()
			done = true
		end,
	})
	UiSound.play(UiSound.COIN, 1)
	TweenService:Create(
		holder,
		TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Position = UDim2.fromScale(0.5, 0.5) }
	):Play()
	-- (a round can take you: it's been said)
	while not done and free() do
		task.wait(0.05)
	end
	gui:Destroy()
end

function Equipped.init() end

function Equipped.start()
	Net.on("WardrobeSaid", function(what: any, info: any)
		if what ~= "new" or type(info) ~= "table" then
			return
		end
		table.insert(queue, {
			kind = tostring(info.kind),
			id = tostring(info.id),
			worn = info.worn == true,
			also = if type(info.also) == "table" then info.also else {},
		})
		if showing then
			return
		end
		showing = true
		while #queue > 0 do
			while not free() do
				task.wait(0.3)
			end
			local ok, why = pcall(card, table.remove(queue, 1) :: News)
			if not ok then
				warn("[Equipped] " .. tostring(why))
			end
		end
		showing = false
	end)
end

return Equipped
