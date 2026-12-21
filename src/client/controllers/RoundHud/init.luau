--!strict
-- RoundHud  (client controller)  Skullduggery
--
-- OWNS: the round's state on screen (services/Rounds publishes it on workspace attributes): a
--   pill at the top centre ("NEXT ROUND IN 24", "WAITING FOR PLAYERS 1/4", the round's seconds
--   left: counted in seconds, not minutes, so a round reads shorter, the user 2026-11-25),
--   and in the lobby a SIT OUT toggle (bottom right; on a phone just above Roblox's jump button,
--   which sits in that corner: Roblox Creator Docs, Adaptive design) for anyone who doesn't want to be taken
--   into the next round (SetAfk). On a keyboard, P does the same (K and L are dead on the
--   user's keyboard; E, Q, M and 1 are taken).
--   * YOUR MURDERER CHANCE, in the lobby under the pill (the user, 2026-12-06: "people should see
--     the percentage of... your chance to be the murderer"): a case-file card (controllers/Night/
--     paper) with the percent services/Night/odds publishes on your "MurdererChance" attribute.
--     When it changes it rolls to the new number, like a counter.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Device = require(ReplicatedStorage.Shared.util.Device)
local UiFont = require(ReplicatedStorage.Shared.util.UiFont)
local Net = require(ReplicatedStorage.Shared.net)
local UiSound = require(ReplicatedStorage.Shared.util.UiSound)
local Paper = require(script.Parent.Night.paper)
local BoostWindow = require(script.boost)

-- Skullduggery's UI palette (docs/skeleton/draft-v2.md decisions block)
local INK_NIGHT = Color3.fromHex("#1E1A33")
local BONE_IVORY = Color3.fromHex("#F4EBD9")
local MUSEUM_GOLD = "#FFC94A"
local VELVET_RED = Color3.fromHex("#D94A5A")

local RoundHud = {}

-- whole seconds left, never minutes ("480", not "8:00")
local function clock(seconds: number): string
	return tostring(math.max(0, math.ceil(seconds)))
end

local function pillLabel(parent: Instance, name: string): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.AutomaticSize = Enum.AutomaticSize.X
	l.BackgroundColor3 = INK_NIGHT
	l.BackgroundTransparency = 0.2
	l.FontFace = UiFont.BOLD
	l.TextColor3 = BONE_IVORY
	l.RichText = true
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0, 10)
	round.Parent = l
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 14)
	pad.PaddingRight = UDim.new(0, 14)
	pad.Parent = l
	l.Parent = parent
	return l
end

function RoundHud.init() end

function RoundHud.start()
	local player = Players.LocalPlayer
	local gui = Instance.new("ScreenGui")
	gui.Name = "RoundHud"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 30

	local pill = pillLabel(gui, "State")
	pill.AnchorPoint = Vector2.new(0.5, 0.5)
	pill.Size = UDim2.fromOffset(0, 34)
	pill.TextSize = 16

	-- YOUR MURDERER CHANCE
	local odds = Paper.sheet(gui, {
		Name = "MurdererChance",
		AnchorPoint = Vector2.new(0.5, 0),
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 40),
		Rotation = -1,
		Visible = false,
	}, true)
	Paper.make("UIPadding", {
		PaddingLeft = UDim.new(0, 12),
		PaddingRight = UDim.new(0, 12),
	}, odds)
	Paper.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 10),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, odds)
	Paper.words(odds, {
		LayoutOrder = 1,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromScale(0, 1),
		FontFace = Paper.LABEL,
		TextSize = 16,
		TextColor3 = Paper.FADED,
		Text = "YOUR MURDERER CHANCE",
	})
	local oddsNumber = Paper.words(odds, {
		LayoutOrder = 2,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.new(0, 58, 1, 0),
		FontFace = Paper.LABEL,
		TextSize = 28,
		TextColor3 = Paper.BLOOD,
		TextXAlignment = Enum.TextXAlignment.Right,
		Text = "0%",
	})
	local oddsShown = -1 -- the number on the card, rolling toward the real one
	-- the Crew bonus while it lasts (services/Night/crew): a green chip, x2 and the tours left
	local crewChip = Paper.make("Frame", {
		Name = "Crew",
		LayoutOrder = 3,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 28),
		BackgroundColor3 = Paper.GREEN,
		BorderSizePixel = 0,
		Visible = false,
	}, odds)
	Paper.make("UICorner", { CornerRadius = UDim.new(0, 4) }, crewChip)
	Paper.make("UIPadding", {
		PaddingLeft = UDim.new(0, 8),
		PaddingRight = UDim.new(0, 8),
	}, crewChip)
	local crewText = Paper.words(crewChip, {
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromScale(0, 1),
		FontFace = Paper.LABEL,
		TextSize = 15,
		TextColor3 = Paper.WHITE,
	})

	-- THE MURDERER BOOST (services/Night/boost): a red BOOST on the card opens its window, where the
	-- odds are before you buy (RoundHud/boost); while one is held, a gold chip says it's on, and the
	-- chance on the card is the boosted one. Only where Roblox allows paid random items for you.
	local boostBtn = Paper.make("TextButton", {
		Name = "Boost",
		LayoutOrder = 4,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 28),
		BackgroundColor3 = Paper.BLOOD,
		BorderSizePixel = 0,
		AutoButtonColor = true,
		Text = "",
		Visible = false,
	}, odds)
	Paper.make("UICorner", { CornerRadius = UDim.new(0, 4) }, boostBtn)
	Paper.make("UIPadding", {
		PaddingLeft = UDim.new(0, 10),
		PaddingRight = UDim.new(0, 10),
	}, boostBtn)
	Paper.words(boostBtn, {
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromScale(0, 1),
		FontFace = Paper.LABEL,
		TextSize = 15,
		TextColor3 = Paper.WHITE,
		Text = "BOOST IT",
	})
	boostBtn.Activated:Connect(function()
		UiSound.play(UiSound.CLICK, 1)
		BoostWindow.open()
	end)
	local boostChip = Paper.make("Frame", {
		Name = "Boosted",
		LayoutOrder = 5,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 28),
		BackgroundColor3 = Paper.MUSTARD,
		BorderSizePixel = 0,
		Visible = false,
	}, odds)
	Paper.make("UICorner", { CornerRadius = UDim.new(0, 4) }, boostChip)
	Paper.make("UIPadding", {
		PaddingLeft = UDim.new(0, 8),
		PaddingRight = UDim.new(0, 8),
	}, boostChip)
	Paper.words(boostChip, {
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromScale(0, 1),
		FontFace = Paper.LABEL,
		TextSize = 15,
		TextColor3 = Paper.INK,
		Text = "x5 BOOST ON",
	})

	-- A FRIEND JOINED: a slip under the chance for a few seconds, when a friend you invited comes in
	-- (services/Night/crew sets CrewGift)
	local thanks = Paper.sheet(gui, {
		Name = "CrewThanks",
		AnchorPoint = Vector2.new(0.5, 0),
		AutomaticSize = Enum.AutomaticSize.XY,
		Size = UDim2.fromOffset(0, 0),
		Visible = false,
	}, true)
	Paper.make("UIPadding", {
		PaddingTop = UDim.new(0, 10),
		PaddingBottom = UDim.new(0, 10),
		PaddingLeft = UDim.new(0, 16),
		PaddingRight = UDim.new(0, 16),
	}, thanks)
	local thanksText = Paper.words(thanks, {
		AutomaticSize = Enum.AutomaticSize.XY,
		Size = UDim2.fromOffset(0, 0),
		FontFace = Paper.LABEL,
		TextSize = 19,
		RichText = true,
	})
	local thanksAt = 0
	player:GetAttributeChangedSignal("CrewGift"):Connect(function()
		local gift = player:GetAttribute("CrewGift")
		if type(gift) ~= "number" then
			return
		end
		thanksText.Text = string.format(
			'A FRIEND JOINED FROM YOUR INVITE!  <font color="#3C8A4C">%sx2 FOR 3 TOURS</font>',
			if gift > 0 then string.format("+%d DOUBLOONS  ·  ", gift) else ""
		)
		thanksAt += 1
		local mine = thanksAt
		thanks.Visible = true
		task.delay(7, function()
			if thanksAt == mine then
				thanks.Visible = false
			end
		end)
	end)
	-- an invite milestone's prize (services/Night/crew): said after the thanks
	player:GetAttributeChangedSignal("CrewPrize"):Connect(function()
		local prize = player:GetAttribute("CrewPrize")
		if type(prize) ~= "string" then
			return
		end
		task.wait(if thanks.Visible then 3 else 0)
		thanksText.Text = string.format(
			'INVITE MILESTONE!  YOU GOT <font color="#3C8A4C">%s</font>',
			string.upper(prize)
		)
		thanksAt += 1
		local mine = thanksAt
		thanks.Visible = true
		task.delay(7, function()
			if thanksAt == mine then
				thanks.Visible = false
			end
		end)
	end)

	-- WATCH, under the pill while a tour is on and you're in the lobby (the user, 2026-12-07: "I'm
	-- just stuck in the lobby now. I don't know what's happening... It's not even telling me
	-- what's next"): float into the tour as a ghost until the next one (services/Night.spectate)
	local watchBtn = Paper.sheet(gui, {
		Name = "Watch",
		AnchorPoint = Vector2.new(0.5, 0),
		Size = UDim2.fromOffset(0, 40),
		AutomaticSize = Enum.AutomaticSize.X,
		Rotation = 1,
		Visible = false,
	}, true)
	Paper.make("UIPadding", {
		PaddingLeft = UDim.new(0, 14),
		PaddingRight = UDim.new(0, 14),
	}, watchBtn)
	Paper.words(watchBtn, {
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromScale(0, 1),
		FontFace = Paper.LABEL,
		TextSize = 18,
		TextColor3 = Paper.INK,
		Text = "WATCH IT AS A GHOST",
	})
	local watchHit = Instance.new("TextButton")
	watchHit.BackgroundTransparency = 1
	watchHit.Text = ""
	watchHit.Size = UDim2.fromScale(1, 1)
	watchHit.ZIndex = 5
	watchHit.Parent = watchBtn
	watchHit.Activated:Connect(function()
		UiSound.play(UiSound.CLICK, 1)
		Net.fire("Spectate")
	end)

	local afk = Instance.new("TextButton")
	afk.Name = "SitOut"
	afk.AnchorPoint = Vector2.new(1, 1)
	afk.Position = UDim2.new(1, -16, 1, -16)
	afk.Size = UDim2.fromOffset(150, 44)
	afk.BackgroundColor3 = INK_NIGHT
	afk.BackgroundTransparency = 0.2
	afk.FontFace = UiFont.BOLD
	afk.TextSize = 15
	afk.TextColor3 = BONE_IVORY
	afk.AutoButtonColor = true
	local r = Instance.new("UICorner")
	r.CornerRadius = UDim.new(0, 10)
	r.Parent = afk
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = afk
	afk.Parent = gui
	local function toggle()
		if player:GetAttribute("InRound") ~= true then
			UiSound.play(UiSound.CLICK, 1)
			Net.fire("SetAfk", player:GetAttribute("Afk") ~= true)
		end
	end
	afk.Activated:Connect(toggle)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == Enum.KeyCode.P then
			toggle()
		end
	end)

	local function place()
		local bar = GuiService.TopbarInset
		-- up in the top bar itself, level with Roblox's buttons and the FPS readout (the user,
		-- 2026-11-25: not under the bar). (Your doubloons had this spot in the thirteenth pass, the
		-- pill under them; back on the side menu since 2026-12-07: "move the coins back")
		pill.Position = UDim2.new(0.5, 0, 0, bar.Min.Y + bar.Height / 2)
		odds.Position = UDim2.new(0.5, 0, 0, bar.Max.Y + 8)
		watchBtn.Position = UDim2.new(0.5, 0, 0, bar.Max.Y + 8)
	end
	place()
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(place)
	gui.Parent = player:WaitForChild("PlayerGui")

	RunService.Heartbeat:Connect(function(dt)
		local state = workspace:GetAttribute("RoundState")
		local left = (workspace:GetAttribute("RoundEndsAt") or 0) - workspace:GetServerTimeNow()
		local mine = player:GetAttribute("InRound") == true
		local sitting = player:GetAttribute("Afk") == true
		local text = ""
		if state == "Waiting" then
			-- (only ever a moment now, while someone's still loading in: bots fill every tour, and
			-- a player count would give them away; the user, 2026-12-10, "remove that waiting for
			-- players")
			text = "NEXT ROUND SOON"
		elseif state == "Intermission" then
			text = if sitting
				then "STAYING IN THE LOBBY"
				else string.format(
					'NEXT ROUND IN  <font color="%s">%s</font>',
					MUSEUM_GOLD,
					clock(left)
				)
		elseif state == "Playing" and not mine then
			text = string.format(
				'A TOUR IS ON  <font color="%s">%s</font>',
				MUSEUM_GOLD,
				if sitting then "YOU'RE STAYING IN THE LOBBY" else "YOU'RE IN THE NEXT ONE"
			)
		elseif state == "Ending" then
			text = "ROUND OVER"
		end
		watchBtn.Visible = state == "Playing" and not mine
		pill.Text = text
		pill.Visible = text ~= ""
		-- the murderer chance, in the lobby only, rolling to its number
		local chance = player:GetAttribute("MurdererChance")
		odds.Visible = not mine and not sitting and state ~= "Playing" and type(chance) == "number"
		if type(chance) == "number" then
			if oddsShown < 0 then
				oddsShown = chance
			else
				local step = math.max(dt * 25, math.abs(chance - oddsShown) * dt * 4)
				oddsShown = if oddsShown < chance
					then math.min(chance, oddsShown + step)
					else math.max(chance, oddsShown - step)
			end
			oddsNumber.Text = string.format("%d%%", math.floor(oddsShown + 0.5))
		end
		local held = player:GetAttribute("MurdererBoost") ~= nil
		boostChip.Visible = held
		boostBtn.Visible = not held and player:GetAttribute("BoostOnSale") == true
		local crew = player:GetAttribute("CrewTours")
		crewChip.Visible = type(crew) == "number" and crew > 0
		if crewChip.Visible then
			crewText.Text = string.format(
				"x2 DOUBLOONS  ·  %d TOUR%s",
				crew :: number,
				if crew == 1 then "" else "S"
			)
		end
		thanks.Position = odds.Position + UDim2.fromOffset(0, 52)
		-- (the AFK switch lives in the side menu now, Society of Suspects' place for it: the user,
		-- 2026-12-07; controllers/SideMenu. P still toggles it)
		afk.Visible = false
		afk.Position = if Device.prefersTouch()
			then UDim2.new(1, -16, 1, -112)
			else UDim2.new(1, -16, 1, -16)
		local key = if UserInputService.KeyboardEnabled then "  (P)" else ""
		afk.Text = (if sitting then "LOBBY: ON" else "LOBBY: OFF") .. key
		stroke.Color = if sitting then VELVET_RED else INK_NIGHT
	end)
end

return RoundHud
