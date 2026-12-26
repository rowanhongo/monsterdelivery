--!strict
-- Rewards/welcome  (client)  Skullduggery
--
-- A GIFT WAITING, its window: WELCOME BACK below, and since 2026-12-19 the SKULL CLUB's month's
-- doubloons too (controllers/Club), each made from a Spec: its title, its lines, the heap shown,
-- the attribute holding the doubloons waiting, and how it's claimed.
--
-- WELCOME BACK (the user, 2026-12-07, thirteenth pass: "if a player is away for more than 7 days
-- add a welcome back"; the reference: "Welcome back, NAME! Here's a free weapon crate, just for
-- you!" over the game, a big x1 and Claim). Back after a week away, services/Rewards leaves a gift
-- of doubloons waiting ("WelcomeBack" on your player): in the lobby, once nothing of the tour is
-- on screen, a window of paper (Night/paper; the result slip's look since the fifteenth pass)
-- over a dimmed screen, WELCOME BACK in ransom letters across its top, says hello by your name and
-- shows the gift as the shop's photograph of a heap of doubloons, with one CLAIM. Claimed, the
-- coins ring and it goes.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Net = require(ReplicatedStorage.Shared.net)
local UiSound = require(ReplicatedStorage.Shared.util.UiSound)
local Focus = require(script.Parent.Parent.Parent.ui.Focus)
local G = require(script.Parent.Parent.Night.gallery)
local Paper = require(script.Parent.Parent.Night.paper)
local Locker = require(script.Parent.Parent.Wardrobe.locker)

local make = G.make
local player = Players.LocalPlayer

local W, H = 460, 420

export type Spec = {
	name: string, -- the ScreenGui's
	banner: string, -- the ransom letters across the top
	hello: () -> string, -- the line under them
	line: string, -- the typed line under that
	pile: string, -- the heap's picture (Wardrobe/locker's Locker.pile)
	attr: string, -- the player attribute with the doubloons waiting (nil: none)
	waitFor: { string }?, -- other gifts' attributes: this one waits till they're claimed
	claim: () -> (), -- asks the server for it
	said: string, -- the server's answer event (its sound)
	saidWhat: string, -- ...and the answer's kind
}

return function(spec: Spec)
	local gui = make("ScreenGui", {
		Name = spec.name,
		-- (children over their parents: the item view's card over its dim, Wardrobe/locker)
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 40,
		Enabled = false,
	}, player:WaitForChild("PlayerGui"))
	make("Frame", {
		Name = "Dim",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
	}, gui)
	local holder, panel = Paper.window(gui, {
		Name = "Window",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(W, H),
	}, W)
	G.fit(holder, W + 40, H + 90)
	-- WELCOME BACK! in ransom letters across the top edge
	local banner = make("Frame", {
		Name = "Title",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 6),
		Size = UDim2.new(1, -40, 0, 56),
		BackgroundTransparency = 1,
	}, panel)
	local words = Paper.ransom(banner, 56, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
	})
	words.set(spec.banner, "bright")
	-- (shrunk to the window's width)
	local shrink = make("UIScale", {}, words.frame)
	local function fit()
		local room = banner.AbsoluteSize.X
		local wide = words.frame.AbsoluteSize.X / math.max(shrink.Scale, 0.01)
		if room > 0 and wide > 0 then
			-- (only a real change: pixel rounding nudged it each pass, and setting it resized
			-- the words, which fitted it again, round and round: "Maximum event re-entrancy
			-- depth", 2026-12-10)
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
	local title = make("TextLabel", {
		Position = UDim2.fromOffset(20, 52),
		Size = UDim2.new(1, -40, 0, 30),
		BackgroundTransparency = 1,
		FontFace = Paper.LABEL,
		TextSize = 26,
		TextColor3 = Paper.INK,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = "",
	}, panel)
	make("TextLabel", {
		Position = UDim2.fromOffset(36, 86),
		Size = UDim2.new(1, -72, 0, 40),
		BackgroundTransparency = 1,
		FontFace = Paper.TYPE,
		TextSize = 16,
		TextColor3 = Paper.FADED,
		TextWrapped = true,
		Text = spec.line,
	}, panel)
	-- the gift: the shop's photograph of a heap of doubloons, how many on its band
	local giftW, giftH = 200, 170
	local gift = Locker.card({ grid = panel } :: any, {
		x = (W - giftW) / 2,
		y = 140,
		w = giftW,
		h = giftH,
	}, {
		draw = Locker.pile(spec.pile),
		name = "+0 DOUBLOONS",
		colour = Locker.TAB_COLOUR.DOUBLOONS,
		still = true,
	})
	gift.Active = false
	local amount = gift:FindFirstChild("Name", true) :: TextLabel
	local claim = G.button(panel, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -24),
		Size = UDim2.fromOffset(220, 48),
		TextSize = 20,
	})
	make("UIStroke", {
		Color = Paper.INK,
		Thickness = 2.5,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, claim.button)
	claim.set("CLAIM", "green")
	Focus.add({ panel }, { first = claim.button })
	local sent = false
	claim.button.Activated:Connect(function()
		if sent then
			return
		end
		sent = true
		UiSound.play(UiSound.CLICK, 1)
		claim.set("...", "dark")
		spec.claim()
		-- (no answer in a few seconds: let them press again)
		task.delay(4, function()
			if sent and gui.Enabled then
				sent = false
				claim.set("CLAIM", "green")
			end
		end)
	end)

	local function update()
		local n = player:GetAttribute(spec.attr)
		local first = true
		for _, other in spec.waitFor or {} do
			if player:GetAttribute(other) ~= nil then
				first = false
			end
		end
		local want = first
			and type(n) == "number"
			and n > 0
			and player:GetAttribute("InLobby") == true
			and player:GetAttribute("InRound") ~= true
			and player:GetAttribute("TourShown") ~= true
			and player:GetAttribute("Arriving") ~= true
		if want and not gui.Enabled then
			title.Text = spec.hello()
			amount.Text = string.format("+%s DOUBLOONS", Locker.commas(n :: number))
			sent = false
			claim.set("CLAIM", "green")
			gui.Enabled = true
			-- (in with a small rise, not a bounce)
			holder.Position = UDim2.new(0.5, 0, 0.5, 16)
			TweenService:Create(
				holder,
				TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ Position = UDim2.fromScale(0.5, 0.5) }
			):Play()
		elseif not want and gui.Enabled then
			gui.Enabled = false
		end
	end
	local watch = { spec.attr, "InLobby", "InRound", "TourShown", "Arriving" }
	for _, other in spec.waitFor or {} do
		table.insert(watch, other)
	end
	for _, attr in watch do
		player:GetAttributeChangedSignal(attr):Connect(update)
	end
	update()
	Net.on(spec.said, function(what: any)
		if what == spec.saidWhat then
			UiSound.play(UiSound.COIN, 1)
		end
	end)
end
