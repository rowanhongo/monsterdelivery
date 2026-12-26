--!strict
-- FreeGun/page  (client)  Skullduggery
--
-- THE FREE GUN's page: the GLACIER big in its case, the steps beside it, and ONE button that is always
-- the next thing to do: FAVORITE, JOIN GROUP (once there's a group), I'LL LIKE IT, and it's yours.
--   * FAVORITE opens Roblox's own prompt; its answer comes back on this screen only
--   * the group is Roblox's prompt too, and the server checks it (services/Rewards)
--   * a LIKE is the player's word: Roblox gives a game no way to see one, or to ask for one with a
--     prompt; it's only on the game's page. So they say they will, and nobody has to leave for the gun
--     (the user: "I would prefer if they didn't have to leave for either")

local AvatarEditorService = game:GetService("AvatarEditorService")
local GroupService = game:GetService("GroupService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.config.Rewards)
local Cosmetics = require(ReplicatedStorage.Shared.config.Cosmetics)
local Net = require(ReplicatedStorage.Shared.net)
local UiSound = require(ReplicatedStorage.Shared.util.UiSound)
local G = require(script.Parent.Parent.Night.gallery)
local Paper = require(script.Parent.Parent.Night.paper)
local Locker = require(script.Parent.Parent.Wardrobe.locker)
local Windows = require(script.Parent.Parent.Parent.ui.Windows)

local Page = {}

local player = Players.LocalPlayer
local make = G.make
local F = Config.Free
local KEY = Cosmetics.key(F.kind, F.id)

local W, H = 800, 440
local SIDE, FOOT = 30, 28 -- the page's room beside and under the card
local X_TOP = 16 -- the X's top edge; the card starts under it, their left edges in line
local CARD_W = 340
local GREY = Color3.fromHex("#B9AE9C")

function Page.owned(): boolean
	local list = player:GetAttribute("Owned")
	return type(list) == "string"
		and string.find("," .. list .. ",", "," .. KEY .. ",", 1, true) ~= nil
end

-- one step: its number in a disc, green once done, and what to do
local function step(
	parent: Instance,
	y: number,
	n: number,
	text: string,
	done: boolean,
	now: boolean
)
	local disc = make("Frame", {
		Position = UDim2.fromOffset(2, y),
		Size = UDim2.fromOffset(46, 46),
		BackgroundColor3 = if done then Paper.GREEN elseif now then Paper.BLOOD else GREY,
		BorderSizePixel = 0,
	}, parent)
	G.corner(disc, 23)
	make("UIStroke", { Color = Paper.INK, Thickness = 2.5 }, disc)
	Locker.chunky(disc, {
		Size = UDim2.fromScale(1, 1),
		TextSize = 28,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = tostring(n),
	})
	make("TextLabel", {
		Position = UDim2.fromOffset(64, y),
		Size = UDim2.new(1, -64, 0, 46),
		BackgroundTransparency = 1,
		FontFace = Paper.LABEL,
		TextSize = 32,
		TextColor3 = if done then Paper.GREEN elseif now then Paper.INK else Paper.FADED,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = if done then text .. "  DONE" else text,
	}, parent)
end

local function draw(body: Frame)
	body:ClearAllChildren()
	local item = Cosmetics.find(F.kind, F.id)
	if item == nil then
		return
	end
	local h = body.Size.Y.Offset
	local owned = Page.owned()
	local favorited = owned or player:GetAttribute("RewardFavorite") == true
	local grouped = owned or F.group == 0 or player:GetAttribute("RewardGroup") == true
	Locker.card({ grid = body } :: any, { x = 0, y = 0, w = CARD_W, h = h }, {
		kind = F.kind,
		item = item,
		name = item.name,
		colour = (Locker.rarity(item)),
		tag = if owned then "YOURS" else "FREE",
		tagInk = Paper.GREEN,
		tagBig = true,
		still = true,
	}).Selectable =
		false

	local steps: { { text: string, done: boolean } } =
		{ { text = "FAVORITE THE GAME", done = favorited } }
	if F.group > 0 then
		table.insert(steps, { text = "JOIN THE GROUP", done = grouped })
	end
	table.insert(steps, { text = "LIKE THE GAME", done = owned })
	local liking = not owned and favorited and grouped

	-- (the steps, the button and the word under it, as one block in the middle of the card's height)
	local STEP, BUTTON, WORD = 60, 70, 30
	local tall = #steps * STEP + 16 + BUTTON + 8 + WORD
	local block = make("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, CARD_W + 34, 0, h / 2 + 12),
		Size = UDim2.new(1, -CARD_W - 34, 0, tall),
		BackgroundTransparency = 1,
	}, body)
	local before = true -- every step so far is done: the next one is the one to do
	for n, s in steps do
		step(block, (n - 1) * STEP, n, s.text, s.done, before and not s.done)
		before = before and s.done
	end
	local b = G.button(block, {
		Position = UDim2.fromOffset(0, #steps * STEP + 16),
		Size = UDim2.new(1, -6, 0, BUTTON),
		TextSize = 36,
	})
	b.button:SetAttribute("First", true) -- (a controller starts on it: ui/Focus)
	make("UIStroke", {
		Color = Paper.INK,
		Thickness = 2.5,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, b.button)
	b.set(
		if owned
			then "IT'S YOURS!"
			elseif not favorited then "FAVORITE"
			elseif not grouped then "JOIN GROUP"
			else "I'LL LIKE IT!",
		if owned then "dark" else "green"
	)
	b.button.Activated:Connect(function()
		if owned then
			return
		end
		UiSound.play(UiSound.CLICK, 1)
		if not favorited then
			pcall(function()
				AvatarEditorService:PromptSetFavorite(game.PlaceId, Enum.AvatarItemType.Asset, true)
			end)
		elseif not grouped then
			local ok, status = pcall(GroupService.PromptJoinAsync, GroupService, F.group)
			if
				ok
				and (
					status == Enum.GroupMembershipStatus.Joined
					or status == Enum.GroupMembershipStatus.AlreadyMember
				)
			then
				Net.fire("Rewards", "group")
			end
		else
			Net.fire("Rewards", "free")
		end
	end)
	if owned or liking then
		make("TextLabel", {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1),
			Size = UDim2.new(1, -6, 0, WORD),
			BackgroundTransparency = 1,
			FontFace = Paper.TYPE,
			TextSize = 20,
			TextColor3 = Paper.FADED,
			Text = if owned
				then "It's on your back now. Thank you!"
				else "The thumbs up is on the game's page.",
		}, block)
	end
end

local gui: ScreenGui? = nil
local body: Frame
local x: TextButton

-- the page under its X (which keeps its size on the screen however small the window is fitted, so
-- it's a different size in the window on each; the user, 2026-12-25: it sat over the card's corner)
local function layout()
	local top = math.ceil(X_TOP + x.Size.Y.Offset + 12)
	body.Position = UDim2.fromOffset(SIDE, top)
	body.Size = UDim2.new(1, -SIDE * 2, 0, H - top - FOOT)
	draw(body)
end

local function build(): ScreenGui
	local sg = make("ScreenGui", {
		Name = "FreeGun",
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 40,
		Enabled = false,
	}, player:WaitForChild("PlayerGui"))
	-- (a tap on the dim closes it)
	local dim = make("TextButton", {
		Name = "Dim",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.5,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Selectable = false,
		Text = "",
	}, sg)
	dim.Activated:Connect(Page.shut)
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
	}).set("FREE GUN", "bright")
	body = make("Frame", {
		Name = "Body",
		BackgroundTransparency = 1,
	}, panel)
	x = Paper.close(panel, { ZIndex = 5 }, Page.shut, Vector2.new(SIDE, X_TOP))
	return sg
end

function Page.shut()
	if gui and gui.Enabled then
		gui.Enabled = false
		Windows.closed("FreeGun")
	end
end

function Page.open(from: string)
	local sg = gui or build()
	gui = sg
	layout()
	sg.Enabled = true
	Windows.opened("FreeGun", function()
		sg.Enabled = false
	end, from)
	local holder = sg:FindFirstChild("Window") :: Frame
	holder.Position = UDim2.new(0.5, 0, 0.5, 16)
	TweenService:Create(
		holder,
		TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Position = UDim2.fromScale(0.5, 0.5) }
	):Play()
end

function Page.start()
	AvatarEditorService.PromptSetFavoriteCompleted:Connect(function(result: Enum.AvatarPromptResult)
		if result == Enum.AvatarPromptResult.Success and not Page.owned() then
			Net.fire("Rewards", "favorite")
		end
	end)
	local had = Page.owned()
	for _, attr in { "RewardFavorite", "RewardGroup", "Owned" } do
		player:GetAttributeChangedSignal(attr):Connect(function()
			local has = Page.owned()
			if gui and gui.Enabled then
				if has and not had then
					UiSound.play(UiSound.COIN, 1)
				end
				draw(body)
			end
			had = has
		end)
	end
	-- (the lobby's only: a tour taking you shuts it)
	for _, attr in { "InRound", "TourShown" } do
		player:GetAttributeChangedSignal(attr):Connect(function()
			if player:GetAttribute(attr) == true then
				Page.shut()
			end
		end)
	end
end

return Page
