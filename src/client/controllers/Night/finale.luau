--!strict
-- Night/finale  (client)  Skullduggery
--
-- THE END OF THE TOUR, CELEBRATED (the user, 2026-12-06: "when people win... play the winning
-- sound for them... the guest win should be like a big celebratory, like the guest win type of
-- thing"). On "result" (services/Night):
--   * a big banner across the top third, in ransom letters: THE GUESTS WIN! (or THE MURDERER
--     WINS!), slammed down like a stamp, with a cut-out strip under it: who won;
--   * THE TWO ENDINGS LOOK NOTHING ALIKE (2026-12-07: "it shouldn't be the same colors because it's
--     kind of hard to tell the guest win versus when the murderer wins... maybe like a blood
--     dripping on the screen when the murderer is the one who wins"):
--       the guests: a storm of bright confetti over the WHOLE screen (gold, green, sky blue,
--         cream), the rousing fanfare and a cheer for the guests;
--       the murderer: ALL RED, and the devilish waltz sting plays for EVERYONE (2026-12-07: "I
--         like the murderer theme that plays when you win... I think it should play for
--         everyone"). The same storm of confetti in reds only, the banner's every scrap red, the
--         strip under it red with white words (the fifteenth pass, the user: "blood is also really
--         bad on Roblox... Maybe the confetti is like fully red. Um, maybe the murderer wins can
--         also be fully red... You figure it out"). Blood ran down the screen until the
--         fourteenth pass ("the blood when murderer wins is so bad remove it"): gore is what
--         Roblox's maturity questionnaire asks about, and it read badly anyway.
--   * THE CREDITS (2026-12-07: "flash quickly a list, like the credits that roll up... whoever
--     pointed at the Red murderer... to make those people feel seen"): a moment after the banner,
--     the good calls of the night roll up the middle of the screen, quickly, each name in its bone
--     colour (services/Night.finish writes them). Then the result card (Night/hud, which asks
--     Finale.cardDelay when to show it).
--   * THE ONES WHO SHOT THE MURDERER (2026-12-25), before the credits: Night/shooters.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Track = require(script.Parent.Parent.Parent.ui.Track)

local Config = require(ReplicatedStorage.Shared.config.Night)
local Paper = require(script.Parent.paper)
local S = require(script.Parent.state)
local Shooters = require(script.Parent.shooters)

local Finale = {}

local player = Players.LocalPlayer
local make = Paper.make

-- the endings' sounds (Creator Store, Roblox-licensed)
local SOUNDS = {
	-- "1812 Overture (sting b)", APM Music: rousing, 4.7 s (the winning guests)
	guests = { id = "rbxassetid://9045751375", volume = 0.9 },
	-- Monster Delivery's "Celebrate": a party cheer under it
	cheer = { id = "rbxassetid://2789429656", volume = 0.7 },
	-- "Wander Waltz (sting)", APM Music: a devilish mystery waltz, 5.5 s (everyone)
	murderer = { id = "rbxassetid://9041915227", volume = 0.9 },
	-- the kill's own swing (Night/hands): the murderer's knife
	stab = { id = "rbxassetid://102755180901852", volume = 0.8 },
	-- "Revolver Gunshot" (Night/blackout's), quieter: each shooter's cut
	bang = { id = "rbxassetid://120771468205926", volume = 0.45 },
}
local SCRAPS = 110 -- confetti pieces
local STORM = 5 -- seconds they keep falling
local BANNER_TIME = 10 -- seconds the banner stays (the round's end: services/Night + Rounds)
-- the credits: from this long after the banner, each line this many seconds, rolling this fast
local CREDITS_AT = 2.2
local SHOOTERS_AT = 1.5
local CREDIT_LINE = 0.55
local CREDITS_LEAST = 2.6

local GUEST_COLOURS = {
	Paper.MUSTARD,
	Color3.fromHex("#3FBF5A"),
	Color3.fromHex("#4FB8FF"),
	Paper.PAPER,
	Color3.fromHex("#FF8A1F"),
	Paper.WHITE,
}

-- the murderer's confetti: reds only, light to dark
local MURDER_COLOURS = {
	Paper.BLOOD,
	Paper.RED_DEEP,
	Paper.RED_HI,
	Color3.fromHex("#F2606B"),
	Color3.fromHex("#8E1A24"),
}

local function play(spec: { id: string, volume: number })
	local s = Instance.new("Sound")
	s.SoundId = spec.id
	s.Volume = spec.volume
	s.Parent = SoundService
	s:Play()
	game:GetService("Debris"):AddItem(s, 12)
end

local function hexOf(colour: any): string
	for _, c in Config.BoneColours do
		if c.name == colour then
			return c.hex
		end
	end
	return "#F2E8D5"
end

local function creditsTime(data: any): number
	local n = if type(data) == "table" and type(data.credits) == "table" then #data.credits else 0
	if n == 0 then
		return 0
	end
	return math.max(CREDITS_LEAST, 1.2 + n * CREDIT_LINE)
end

-- who gets the wall (Night/shooters): the ones who shot the murderer, if that's how it ended, or
-- the murderer who got away with it
local function starsOf(data: any): { Shooters.Shooter }
	if type(data) ~= "table" then
		return {}
	elseif data.winner == "Murderer" then
		return if data.murdererColour ~= ""
			then {
				{
					name = data.murderer,
					colour = data.murdererColour,
					knife = data.knife or "Steel",
					userId = data.murdererId,
				},
			}
			else {}
	end
	return if data.caught == true and type(data.shooters) == "table" then data.shooters else {}
end

-- when the credits roll: after them
local function creditsAt(data: any): number
	local n = #starsOf(data)
	return if n > 0 then SHOOTERS_AT + Shooters.time(n) else CREDITS_AT
end

-- when the result card should show (Night/hud): after the shooters and the credits, if any
function Finale.cardDelay(data: any): number
	local roll = creditsTime(data)
	return if roll > 0 or #starsOf(data) > 0 then creditsAt(data) + roll else 0.6
end

function Finale.start()
	local gui = make("ScreenGui", {
		Name = "TourFinale",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ScreenInsets = Enum.ScreenInsets.None,
		DisplayOrder = 70, -- (over the Curator's line, which it hides meanwhile)
		Enabled = false,
	}, player:WaitForChild("PlayerGui"))
	local storm = make("Frame", {
		Name = "Storm",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
	}, gui)
	local banner = make("Frame", {
		Name = "Banner",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.2),
		Size = UDim2.fromOffset(0, 96),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
	}, gui)
	local bannerScale = S.fit(banner)
	local title = Paper.ransom(banner, 66, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
	})
	-- (the strip and the credits are cream slips with ink words: the user, 2026-12-07, "that
	-- black border on the text and credits that rolls up just makes it unreadable")
	local strip = Paper.sheet(gui, {
		Name = "Strip",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0.2, 50),
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 38),
	}, true)
	make("UIPadding", { PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18) }, strip)
	local stripText = Paper.words(strip, {
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromScale(0, 1),
		FontFace = Paper.LABEL,
		TextSize = 24,
		TextColor3 = Paper.INK,
	})
	local stripScale = S.fit(strip)

	-- THE CREDITS: a window down the middle, the lines rolling up through it
	local window = make("Frame", {
		Name = "Credits",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.34),
		Size = UDim2.new(0, 620, 0.6, 0),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Visible = false,
	}, gui)
	local creditsScale = S.fit(window)
	local roll = make("Frame", {
		Name = "Roll",
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
	}, window)
	make("UIListLayout", {
		Padding = UDim.new(0, 10),
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, roll)

	type Scrap = {
		f: Frame,
		x: number,
		y: number,
		vx: number,
		vy: number,
		spin: number,
		sway: number,
	}
	local scraps: { Scrap } = {}
	local stamp = 0
	-- the Curator's line steps aside while the banner is up (the card under it says why)
	local function curator(on: boolean)
		local c = player.PlayerGui:FindFirstChild("TourCurator") :: ScreenGui?
		if c then
			c.Enabled = on
		end
	end
	local function clear()
		for _, s in scraps do
			s.f:Destroy()
		end
		table.clear(scraps)
		for _, c in roll:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		window.Visible = false
	end

	local function credits(list: { any }, mine: number)
		for k, c in list do
			-- a cream slip: their colour as a chip, then the name and what they did in ink
			local line = Paper.sheet(roll, {
				LayoutOrder = k,
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.fromOffset(0, 40),
			}, true)
			make("UIPadding", {
				PaddingLeft = UDim.new(0, 14),
				PaddingRight = UDim.new(0, 16),
			}, line)
			make("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, 10),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}, line)
			local chip = make("Frame", {
				LayoutOrder = 1,
				Size = UDim2.fromOffset(18, 18),
				BackgroundColor3 = Color3.fromHex(hexOf(c.colour)),
				BorderSizePixel = 0,
			}, line)
			make("UICorner", { CornerRadius = UDim.new(1, 0) }, chip)
			make("UIStroke", { Color = Paper.INK, Thickness = 2 }, chip)
			Paper.words(line, {
				LayoutOrder = 2,
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.fromScale(0, 1),
				FontFace = Paper.LABEL,
				TextSize = 22,
				TextColor3 = Paper.INK,
				RichText = true,
				Text = string.format(
					'<font color="#%s">%s</font>  %s',
					Paper.BLOOD:ToHex(),
					string.upper(tostring(c.name or "?")),
					string.upper(tostring(c.text or ""))
				),
			})
		end
		local seconds = creditsTime({ credits = list })
		window.Visible = true
		task.defer(function()
			if mine ~= stamp then
				return
			end
			-- the window starts under the strip (never over it), down to near the screen's foot
			local k = math.max(creditsScale.Scale, 0.05)
			local vh = workspace.CurrentCamera.ViewportSize.Y
			local top = if strip.Visible
				then strip.AbsolutePosition.Y + strip.AbsoluteSize.Y + 16
				else vh * 0.34
			local h = math.max(vh * 0.95 - top, 120) / k
			window.Position = UDim2.new(0.5, 0, 0, top)
			window.Size = UDim2.fromOffset(620, h)
			-- from just under the window's foot to just over its head
			local tall = roll.AbsoluteSize.Y / math.max(creditsScale.Scale, 0.05)
			roll.Position = UDim2.fromOffset(0, h)
			TweenService:Create(
				roll,
				TweenInfo.new(seconds, Enum.EasingStyle.Linear),
				{ Position = UDim2.fromOffset(0, -tall) }
			):Play()
			task.delay(seconds, function()
				if mine == stamp then
					window.Visible = false
				end
			end)
		end)
	end

	local function show(data: any)
		if data.spectator ~= true then
			Track.send("result_seen")
		end
		stamp += 1
		local mine = stamp
		clear()
		local murdererWon = data.winner == "Murderer"
		local iWon = not data.spectator and (data.you == "Murderer") == murdererWon
		title.set(
			if murdererWon then "THE MURDERER WINS!" else "THE GUESTS WIN!",
			if murdererWon then "red" else nil
		)
		strip.BackgroundColor3 = if murdererWon then Paper.BLOOD else Paper.PAPER
		stripText.TextColor3 = if murdererWon then Paper.WHITE else Paper.INK
		stripText.Text = if murdererWon
			then string.format("%s GOT AWAY WITH IT", string.upper(data.murderer or "THE MURDERER"))
			elseif data.you == "Murderer" then (if data.caught
				then "YOU WERE CAUGHT"
				else "YOU RAN OUT OF TIME")
			elseif data.caught then "THE MURDERER WAS CAUGHT"
			else "THE GUESTS SURVIVED THE TOUR"
		gui.Enabled = true
		banner.Visible = true
		banner.Position = UDim2.fromScale(0.5, 0.2)
		strip.Position = UDim2.new(0.5, 0, 0.2, 50)
		curator(false)
		-- slammed down like a stamp
		local size = S.scale()
		bannerScale.Scale = size * 2.2
		banner.Rotation = -8
		TweenService:Create(
			bannerScale,
			TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Scale = size }
		):Play()
		TweenService:Create(banner, TweenInfo.new(0.35), { Rotation = 0 }):Play()
		strip.Visible = false
		task.delay(0.4, function()
			if mine == stamp then
				strip.Visible = true
				stripScale.Scale = size * 0.6
				TweenService:Create(stripScale, TweenInfo.new(0.25, Enum.EasingStyle.Back), {
					Scale = size,
				}):Play()
			end
		end)
		-- the sounds: the murderer's waltz for everyone; the guests' fanfare for the guests
		if murdererWon then
			play(SOUNDS.murderer)
		elseif iWon then
			play(SOUNDS.guests)
			play(SOUNDS.cheer)
		end
		-- (the whole screen, from the camera: the gui's own size can still be stale the frame it
		-- is switched on, which once piled every scrap up on the left edge)
		local screen = workspace.CurrentCamera.ViewportSize
		local rng = Random.new()
		-- THE CONFETTI, over the whole screen (all reds for the murderer)
		local colours = if murdererWon then MURDER_COLOURS else GUEST_COLOURS
		do
			for k = 1, SCRAPS do
				local w = rng:NextNumber(9, 18) * size
				local f = make("Frame", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Size = UDim2.fromOffset(w, w * rng:NextNumber(0.45, 1.3)),
					BackgroundColor3 = colours[(k - 1) % #colours + 1],
					BorderSizePixel = 0,
				}, storm)
				make("UIStroke", { Color = Paper.INK, Thickness = 1, Transparency = 0.6 }, f)
				table.insert(scraps, {
					f = f,
					x = rng:NextNumber(0, screen.X),
					y = -rng:NextNumber(10, screen.Y * 0.9),
					vx = rng:NextNumber(-50, 50),
					vy = rng:NextNumber(170, 320) * size,
					spin = rng:NextNumber(-280, 280),
					sway = rng:NextNumber(0, math.pi * 2),
				})
			end
		end
		-- the credits, then the card (Night/hud)
		local list = if type(data.credits) == "table" then data.credits else {}
		local shot = starsOf(data)
		if #shot > 0 then
			Shooters.play(shot, SHOOTERS_AT, function()
				-- (the banner makes way for the cuts, and is back over the team photo, higher up)
				banner.Visible = false
				strip.Visible = false
			end, function()
				play(if murdererWon then SOUNDS.stab else SOUNDS.bang)
			end, function()
				if mine == stamp then
					if not murdererWon then
						stripText.Text = "THEY SHOT THE MURDERER"
					end
					banner.Position = UDim2.fromScale(0.5, 0.13)
					strip.Position = UDim2.new(0.5, 0, 0.13, 50 * size)
					banner.Visible = true
					strip.Visible = true
				end
			end, function()
				return mine == stamp and gui.Enabled
			end)
		end
		if #list > 0 then
			task.delay(creditsAt(data), function()
				if mine == stamp then
					credits(list, mine)
				end
			end)
		end
		local t0 = os.clock()
		task.delay(BANNER_TIME, function()
			if mine == stamp then
				gui.Enabled = false
				curator(true)
				clear()
			end
		end)
		local conn: RBXScriptConnection
		conn = RunService.RenderStepped:Connect(function(dt)
			if mine ~= stamp or not gui.Enabled then
				conn:Disconnect()
				return
			end
			local now = os.clock() - t0
			local falling = now < STORM
			for _, s in scraps do
				s.sway += dt * 3
				s.x += (s.vx + math.sin(s.sway) * 60) * dt
				s.y += s.vy * dt
				if falling and s.y > screen.Y + 20 then
					s.y = -20 -- round again while the storm lasts
					s.x = rng:NextNumber(0, screen.X)
				end
				s.f.Position = UDim2.fromOffset(s.x, s.y)
				s.f.Rotation += s.spin * dt
			end
		end)
	end

	S.changed:Connect(function(what: string, kind: any, data: any)
		if what == "event" and kind == "result" and type(data) == "table" and S.role ~= nil then
			show(data)
		elseif what == "reset" then
			stamp += 1
			gui.Enabled = false
			curator(true)
			clear()
		end
	end)
end

return Finale
