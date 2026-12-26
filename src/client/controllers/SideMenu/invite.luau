--!strict
-- SideMenu/invite  (client)  Skullduggery
--
-- BRING A FRIEND (the user, 2026-12-16: "There should be like rewards for the number of invites...
-- people can click it and it just doesn't open the invite tab, but they can see like the rewards
-- by each number of invites"). The INVITE card opens this window of paper, not Roblox's prompt:
-- what every friend who joins is worth, the milestone prizes (config/Night.Crew.milestones) as the
-- shop's photographs with how many friends each takes (GOT IT once yours), how many you've
-- brought, and ONE action, INVITE FRIENDS, which opens Roblox's invite prompt (one decision at a
-- time). Counted are friends who really JOINED from your invite (services/Night/crew), never
-- invites sent.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")
local TweenService = game:GetService("TweenService")

local Cosmetics = require(ReplicatedStorage.Shared.config.Cosmetics)
local NightConfig = require(ReplicatedStorage.Shared.config.Night)
local UiSound = require(ReplicatedStorage.Shared.util.UiSound)
local G = require(script.Parent.Parent.Night.gallery)
local Paper = require(script.Parent.Parent.Night.paper)
local Locker = require(script.Parent.Parent.Wardrobe.locker)
local picture = require(script.Parent.Parent.Wardrobe.picture)
local Windows = require(script.Parent.Parent.Parent.ui.Windows)
local MarketplaceService = game:GetService("MarketplaceService")
local Track = require(script.Parent.Parent.Parent.ui.Track)

local make = G.make
local player = Players.LocalPlayer
local C = NightConfig.Crew

local W, H = 640, 432
local CARD_W, CARD_H = 136, 150

local Invite = {}

local gui: ScreenGui? = nil
local redraw: () -> () = function() end

-- Roblox's invite prompt, saying what a friend is worth
local function prompt(): boolean
	local ok, can = pcall(SocialService.CanSendGameInviteAsync, SocialService, player)
	if not (ok and can) then
		return false
	end
	local options = Instance.new("ExperienceInviteOptions")
	options.PromptMessage = string.format(
		"Bring a friend: you BOTH get x%d doubloons for %d tours, and %d doubloons for you when they join!",
		C.doubloons,
		C.tours,
		C.gift
	)
	Track.send("invite_prompt")
	pcall(SocialService.PromptGameInvite, SocialService, player, options)
	return true
end

-- THE MURDER BOOST's picture (fifteen friends' prize): the plain knife, x5 in red over its corner
local function boostArt(f: Frame)
	picture(f, "Knife", { id = "Steel" })
	Locker.chunky(f, {
		Name = "Times",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.fromScale(1, 1),
		Size = UDim2.fromScale(0.6, 0.42),
		TextScaled = true,
		TextColor3 = Paper.BLOOD,
		Text = string.format("x%d", NightConfig.Boost.times),
		ZIndex = 6,
	})
end

-- (invites sent, for the game's analytics: services/Analytics/track)
SocialService.GameInvitePromptClosed:Connect(function(who: Player, sent: { number })
	if who == player and type(sent) == "table" and #sent > 0 then
		Track.send("invite_sent", #sent)
	end
end)

local function build(): ScreenGui
	local sg = make("ScreenGui", {
		Name = "Invite",
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 40,
		Enabled = false,
	}, player:WaitForChild("PlayerGui"))
	-- (a prize card pressed opens it: Locker.viewer, made once the window is)
	local closeView: () -> () = function() end
	local function shut()
		closeView()
		sg.Enabled = false
		Windows.closed("Invite")
	end
	-- (a tap on the dim closes it)
	local dim = make("TextButton", {
		Name = "Dim",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.5,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
	}, sg)
	dim.Activated:Connect(shut)
	local holder, panel = Paper.window(sg, {
		Name = "Window",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(W, H),
	}, W)
	G.fit(holder, W + 40, H + 90)
	-- BRING A FRIEND! in ransom letters across the top edge
	local banner = make("Frame", {
		Name = "Title",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 6),
		Size = UDim2.new(1, -110, 0, 56),
		BackgroundTransparency = 1,
	}, panel)
	local words = Paper.ransom(banner, 56, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
	})
	words.set("BRING A FRIEND!", "bright")
	local shrink = make("UIScale", {}, words.frame)
	local function fit()
		local room = banner.AbsoluteSize.X
		local wide = words.frame.AbsoluteSize.X / math.max(shrink.Scale, 0.01)
		if room > 0 and wide > 0 then
			local want = math.min(1, room / wide)
			if math.abs(want - shrink.Scale) > 0.005 then
				shrink.Scale = want
			end
		end
	end
	words.frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		task.defer(fit)
	end)
	banner:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	Paper.close(panel, { ZIndex = 5 }, shut)
	local viewer, unview = Locker.viewer(panel)
	closeView = unview
	-- what each friend is worth
	make("TextLabel", {
		Position = UDim2.fromOffset(28, 50),
		Size = UDim2.new(1, -56, 0, 62),
		BackgroundTransparency = 1,
		FontFace = Paper.TYPE,
		TextSize = 16,
		TextColor3 = Paper.INK,
		TextWrapped = true,
		RichText = true,
		Text = string.format(
			'Every friend who <b>joins the game</b> from your invite: you <b>both</b> get <font color="#2E9E4E"><b>x%d DOUBLOONS</b></font> for %d tours, and you get <font color="#2E9E4E"><b>+%d</b></font>. Invites only count once they join.',
			C.doubloons,
			C.tours,
			C.gift
		),
	}, panel)
	make("TextLabel", {
		Position = UDim2.fromOffset(28, 118),
		Size = UDim2.new(1, -56, 0, 24),
		BackgroundTransparency = 1,
		FontFace = Paper.LABEL,
		TextSize = 20,
		TextColor3 = Paper.INK,
		Text = "FREE PRIZES WHEN FRIENDS JOIN",
	}, panel)
	local row = make("Frame", {
		Name = "Prizes",
		Position = UDim2.fromOffset(24, 150),
		Size = UDim2.new(1, -48, 0, CARD_H),
		BackgroundTransparency = 1,
	}, panel)
	local count = make("TextLabel", {
		Name = "Count",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 150 + CARD_H + 14),
		Size = UDim2.new(1, -56, 0, 24),
		BackgroundTransparency = 1,
		FontFace = Paper.LABEL,
		TextSize = 19,
		TextColor3 = Paper.FADED,
		Text = "",
	}, panel)
	local go = G.button(panel, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -26),
		Size = UDim2.fromOffset(250, 52),
		TextSize = 22,
	})
	make("UIStroke", {
		Color = Paper.INK,
		Thickness = 2.5,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, go.button)
	go.set("INVITE FRIENDS", "green")
	-- A PRIVATE SERVER (the user, 2026-12-19: private servers on, and cheap; then "has to also
	-- glow to entice people to get it"): a shining gold button beside INVITE FRIENDS, smaller than
	-- it, "OR GET YOUR OWN" over it; Roblox's own prompt (MarketplaceService:PromptVIPServerPurchase:
	-- it shows the price, or why not)
	local own = Paper.shiny(panel, {
		Name = "PrivateServer",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -34, 1, -30),
		Size = UDim2.fromOffset(150, 46),
	}, "PRIVATE SERVER")
	make("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(1, -34 - 75, 1, -30 - 46 - 6),
		Size = UDim2.fromOffset(170, 18),
		BackgroundTransparency = 1,
		FontFace = Paper.LABEL,
		TextSize = 15,
		TextColor3 = Paper.FADED,
		Text = "OR GET YOUR OWN",
	}, panel)
	own.Activated:Connect(function()
		UiSound.play(UiSound.CLICK, 1)
		Track.send("offer_click", "PrivateServer", "invite")
		pcall(function()
			MarketplaceService:PromptVIPServerPurchase(player)
		end)
	end)
	go.button.Activated:Connect(function()
		UiSound.play(UiSound.CLICK, 1)
		if not prompt() then
			-- (Studio, or invites off for this account)
			go.set("CAN'T INVITE HERE", "dark")
			task.delay(2, function()
				go.set("INVITE FRIENDS", "green")
			end)
		end
	end)

	redraw = function()
		local brought = player:GetAttribute("CrewBrought")
		local n = if type(brought) == "number" then brought else 0
		row:ClearAllChildren()
		for k, m in C.milestones do
			local item = if m.kind and m.id then Cosmetics.find(m.kind, m.id) else nil
			local got = n >= m.friends
			-- what it is: a hat, doubloons or a murderer boost (config/Night.Crew.milestones)
			local colour, label, draw, word, title, line
			if item then
				colour, label = Locker.rarity(item)
				word, title = item.name, item.name
				line = "Yours, and worn, when "
			elseif m.doubloons then
				colour, label = Locker.TAB_COLOUR.DOUBLOONS, "DOUBLOONS"
				draw = Locker.pile("Chest")
				word = "+" .. Locker.commas(m.doubloons)
				title = Locker.commas(m.doubloons) .. " DOUBLOONS"
				line = "Yours when "
			else
				colour, label = Paper.BLOOD, "MURDER BOOST"
				draw = boostArt
				word = string.format("x%d MURDER", NightConfig.Boost.times)
				title = "MURDER BOOST"
				line = string.format(
					"x%d your chance to be the murderer, every tour until you are. Yours when ",
					NightConfig.Boost.times
				)
			end
			local friends = if m.friends == 1
				then "1 friend joins"
				else m.friends .. " friends join"
			local b = Locker.card({ grid = row } :: any, {
				x = (k - 1) * (CARD_W + 12),
				y = 0,
				w = CARD_W,
				h = CARD_H,
			}, {
				kind = if item then m.kind else nil,
				item = item,
				draw = draw,
				name = if m.friends == 1 then "1 FRIEND" else m.friends .. " FRIENDS",
				colour = colour,
				word = word,
				tag = if got then "GOT IT" else nil,
				dim = got,
				still = true,
			})
			-- PRESSED, IT OPENS (as the shop's cards do): the prize big, and how to get it
			b.Active = true
			b.Activated:Connect(function()
				UiSound.play(UiSound.CLICK, 1)
				local strip = Locker.open(viewer, {
					kind = if item then m.kind else nil,
					item = item,
					draw = draw,
					kicker = label,
					colour = colour,
					name = title,
					line = if got
						then "You've got it."
						else line .. friends .. " from your invite.",
				}, closeView)
				local act = G.button(strip, { Size = UDim2.fromScale(1, 1), TextSize = 26 })
				if got then
					act.set("GOT IT", "dark")
					act.button.AutoButtonColor = false
				else
					act.set("INVITE FRIENDS", "green")
					act.button.Activated:Connect(function()
						UiSound.play(UiSound.CLICK, 1)
						prompt()
					end)
				end
			end)
		end
		count.Text = if n == 1
			then "1 FRIEND HAS JOINED FROM YOUR INVITES"
			else string.format("%d FRIENDS HAVE JOINED FROM YOUR INVITES", n)
	end
	-- (the lobby's only: a tour taking you shuts it)
	for _, attr in { "InRound", "TourShown" } do
		player:GetAttributeChangedSignal(attr):Connect(function()
			if sg.Enabled and player:GetAttribute(attr) == true then
				shut()
			end
		end)
	end
	player:GetAttributeChangedSignal("CrewBrought"):Connect(function()
		if sg.Enabled then
			redraw()
		end
	end)
	return sg
end

function Invite.open()
	if gui == nil then
		gui = build()
	end
	local sg = gui :: ScreenGui
	redraw()
	sg.Enabled = true
	Windows.opened("Invite", function()
		sg.Enabled = false
	end)
	Track.send("offer_seen", "PrivateServer", "invite")
	local holder = sg:FindFirstChild("Window") :: Frame
	holder.Position = UDim2.new(0.5, 0, 0.5, 16)
	TweenService:Create(
		holder,
		TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Position = UDim2.fromScale(0.5, 0.5) }
	):Play()
end

return Invite
