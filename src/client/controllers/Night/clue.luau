--!strict
-- Night/clue  (client)  Skullduggery
--
-- THE CLUE WHEEL, in the vote (config/Night.Clue; services/Night spinWheel). The user, 2026-12-21:
-- "you spin the wheel and then that decides if you get a clue for that room or not... it feels like
-- a gamble"; "it should just be no clue, clue"; "no one has to push it, it just happens every round".
--   * THE CYLINDER, in the standoff before the vote opens, right of the sight: a revolver's cylinder
--     from behind ("make it seem more like an actual barrel of a gun"), six chambers, a brass round
--     in the CLUE ones and the rest empty, spun with a click a chamber, slowing, stopping with one
--     under the red notch; under it CLUE? and then CLUE! or NO CLUE. Only the steel turns: the
--     words never do (turned text blurs, Roblox GUI).
--   * THE CLUE, once it stops on CLUE, pinned in its place for the rest of the vote, on a cream card:
--       - THE MURDERER STOOD HERE: this room's map, a ghost in a red ring where they stood when
--         the lights went out (the travel map's clue, 2026-12-16 to 12-21, in miniature)
--       - THESE MOVED IN THE DARK: each one's bone colour and name
--       - THE MURDERER WAS (NOT) NEAR YOU: yours alone (a ghost's card says each guest got one)
--   * Gone when the vote locks (the close-ups have the screen) or the stage moves on past it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Config = require(ReplicatedStorage.Shared.config.Night)
local Maps = require(ReplicatedStorage.Shared.config.Maps)
local TourMapArt = require(script.Parent.Parent.Parent.ui.TourMapArt)
local Paper = require(script.Parent.paper)
local S = require(script.Parent.state)

local Clue = {}

local player = Players.LocalPlayer
local make = Paper.make

local CHAMBERS = 6 -- a revolver's; the loaded (CLUE) ones in proportion to the chance
local STEP = 360 / CHAMBERS
local LAPS = 2 -- whole turns before it settles
local CYL = 150 -- px at scale 1
local CHAMBER = 40
local CARD_W = 280
local TICK = "rbxassetid://134410911353980" -- the vote's clock tick (Night/hands)
local GOLD = Color3.fromHex("#FFC94A")
local STEEL = Color3.fromHex("#5E6573")
local STEEL_DARK = Color3.fromHex("#3B4049")
local STEEL_LIGHT = Color3.fromHex("#A9B1BE")
local HOLE = Color3.fromHex("#0E0F12")
local BRASS = Color3.fromHex("#D9A441")
local BRASS_DARK = Color3.fromHex("#7A5418")
local PRIMER = Color3.fromHex("#F2D898")

local function colourOf(name: any): Color3
	for _, c in Config.BoneColours do
		if c.name == name then
			return Color3.fromHex(c.hex)
		end
	end
	return Paper.PAPER
end

local function tick(speed: number, volume: number)
	local s = Instance.new("Sound")
	s.SoundId = TICK
	s.PlaybackSpeed = speed
	s.Volume = volume
	s.Parent = SoundService
	s:Play()
	Debris:AddItem(s, 2)
end

local function round(o: GuiObject)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, o)
end

-- words with the instruction look: white, a thick black outline (the user's reference, 2026-12-21)
local function outlined(parent: Instance, props: { [string]: any }): TextLabel
	local l = make("TextLabel", {
		BackgroundTransparency = 1,
		FontFace = Paper.LABEL,
		TextColor3 = Color3.new(1, 1, 1),
		TextSize = 24,
	}, parent)
	make("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 3 }, l)
	for k, v in props do
		(l :: any)[k] = v
	end
	return l
end

function Clue.start()
	local gui = make("ScreenGui", {
		Name = "TourClue",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 8,
	}, player:WaitForChild("PlayerGui"))
	-- the right of the screen, half way down: clear of the sight, the tag and SKIP VOTE
	local holder = make("Frame", {
		Name = "Holder",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -24, 0.5, 0),
		Size = UDim2.fromOffset(CARD_W, 300),
		BackgroundTransparency = 1,
		Visible = false,
	}, gui)
	S.fit(holder)

	------------------------------------------------------------------ the cylinder
	local wheel = make("Frame", {
		Name = "Cylinder",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromOffset(CARD_W, CYL + 90),
		BackgroundTransparency = 1,
	}, holder)
	-- (only this turns: everything in it turns with it)
	local drum = make("Frame", {
		Name = "Drum",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(CARD_W / 2, 16),
		Size = UDim2.fromOffset(CYL, CYL),
		BackgroundColor3 = STEEL,
	}, wheel)
	round(drum)
	make("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 4 }, drum)
	local face = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(CYL - 16, CYL - 16),
		BackgroundColor3 = STEEL_DARK,
	}, drum)
	round(face)
	make("UIStroke", { Color = STEEL_LIGHT, Thickness = 2, Transparency = 0.35 }, face)
	local loadedCount = math.max(1, math.floor(CHAMBERS * Config.Clue.chance + 0.5))
	local loaded: { boolean } = {}
	local pops: { UIScale } = {}
	for i = 1, CHAMBERS do
		-- the loaded ones spread round, not side by side
		loaded[i] = (i - 1) % math.floor(CHAMBERS / loadedCount) == 0
			and math.floor((i - 1) / math.floor(CHAMBERS / loadedCount)) < loadedCount
		local a = math.rad((i - 1) * STEP) -- clockwise from the top
		local r = CYL * 0.29
		local chamber = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, math.sin(a) * r, 0.5, -math.cos(a) * r),
			Size = UDim2.fromOffset(CHAMBER, CHAMBER),
			BackgroundColor3 = if loaded[i] then BRASS else HOLE,
		}, face)
		round(chamber)
		make("UIStroke", {
			Color = if loaded[i] then BRASS_DARK else STEEL_LIGHT,
			Thickness = 2.5,
		}, chamber)
		pops[i] = make("UIScale", {}, chamber)
		if loaded[i] then
			local primer = make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(CHAMBER * 0.4, CHAMBER * 0.4),
				BackgroundColor3 = PRIMER,
			}, chamber)
			round(primer)
			make("UIStroke", { Color = BRASS_DARK, Thickness = 1.5 }, primer)
		end
		-- the cylinder's stop notch on the rim, between this chamber and the next
		local n = math.rad((i - 0.5) * STEP)
		local rim = CYL / 2 - 5
		local notch = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, math.sin(n) * rim, 0.5, -math.cos(n) * rim),
			Size = UDim2.fromOffset(7, 14),
			Rotation = (i - 0.5) * STEP,
			BackgroundColor3 = STEEL_DARK,
		}, drum)
		round(notch)
	end
	local pin = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(CYL * 0.15, CYL * 0.15),
		BackgroundColor3 = STEEL_LIGHT,
	}, face)
	round(pin)
	make("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 2 }, pin)
	-- the hammer's red notch at the top: the chamber under it is the one that counts
	local hammer = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(CARD_W / 2, 12),
		Size = UDim2.fromOffset(20, 20),
		Rotation = 45,
		BackgroundColor3 = Paper.BLOOD,
		ZIndex = 3,
	}, wheel)
	make("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 3 }, hammer)
	local middle = outlined(wheel, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(CARD_W / 2, 16 + CYL + 8),
		Size = UDim2.fromOffset(CARD_W, 36),
		TextSize = 34,
		Text = "CLUE?",
	})
	outlined(wheel, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(CARD_W / 2, 16 + CYL + 48),
		Size = UDim2.fromOffset(CARD_W, 22),
		TextSize = 17,
		RichText = true,
		Text = string.format(
			'<font color="#%s">BULLET</font> = CLUE    EMPTY = NO CLUE',
			GOLD:ToHex()
		),
	})

	------------------------------------------------------------------ the card
	local card = Paper.sheet(holder, {
		Name = "ClueCard",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(CARD_W, 60),
		AutomaticSize = Enum.AutomaticSize.Y,
		Visible = false,
	}, true)
	make("UIPadding", {
		PaddingLeft = UDim.new(0, 12),
		PaddingRight = UDim.new(0, 12),
		PaddingTop = UDim.new(0, 10),
		PaddingBottom = UDim.new(0, 12),
	}, card)
	make("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 6),
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
	}, card)
	local function clearCard()
		for _, c in card:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
	end
	local function heading(text: string, order: number, colour: Color3?)
		Paper.words(card, {
			LayoutOrder = order,
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			FontFace = Paper.LABEL,
			TextSize = 24,
			TextWrapped = true,
			TextColor3 = colour or Paper.BLOOD,
			Text = text,
		})
	end
	local function small(text: string, order: number)
		Paper.words(card, {
			LayoutOrder = order,
			Size = UDim2.new(1, 0, 0, 16),
			FontFace = Paper.LABEL,
			TextSize = 15,
			TextColor3 = Paper.FADED,
			Text = text,
		})
	end

	-- THE MURDERER STOOD HERE: the room's map, cropped, a ghost in a red ring on the spot
	local function stoodMap(data: any)
		-- (the room's own map, config/Maps)
		local tour = Maps.ofRoom(data.name) or Maps.current()
		local Layout = tour.layout
		local o = Layout.Origin
		local box: { number }? = nil
		for _, r in Layout.Rooms do
			if r.name == data.name then
				box = r.box
			end
		end
		local at = data.at :: Vector3
		local sc = Layout.Scale
		local bx = if box then o.X + box[1] * sc else at.X - 40
		local bz = if box then o.Z + box[2] * sc else at.Z - 30
		local bw = if box then box[3] * sc else 80
		local bh = if box then box[4] * sc else 60
		local maxW, maxH = CARD_W - 24, 170
		local ppS = math.min(maxW / (bw * 1.1), maxH / (bh * 1.1)) -- px a stud
		local cx, cz, spanX, spanZ = Maps.frame(tour)
		local W, H = spanX * ppS, spanZ * ppS
		local function onMap(x: number, z: number): Vector2
			return Vector2.new(
				(0.5 + (x - o.X - cx) / spanX) * W,
				(0.5 + (z - o.Z - cz) / spanZ) * H
			)
		end
		local winW, winH = bw * 1.1 * ppS, bh * 1.1 * ppS
		local window = make("Frame", {
			LayoutOrder = 3,
			Size = UDim2.fromOffset(winW, winH),
			BackgroundColor3 = Paper.INK,
			ClipsDescendants = true,
		}, card)
		make("UIStroke", { Color = Paper.INK, Thickness = 2 }, window)
		local mid = onMap(bx + bw / 2, bz + bh / 2)
		local map = make("ImageLabel", {
			Position = UDim2.fromOffset(winW / 2 - mid.X, winH / 2 - mid.Y),
			Size = UDim2.fromOffset(W, H),
			BackgroundTransparency = 1,
			Image = tour.image or "",
			ImageRectSize = Vector2.new(
				(tour.imageSize or { 1024, 1024 })[1],
				(tour.imageSize or { 1024, 1024 })[2]
			),
			ScaleType = Enum.ScaleType.Stretch,
		}, window)
		if tour.image == nil then
			TourMapArt.draw(map, tour, function(x: number, z: number): Vector2
				return onMap(x, z)
			end, false)
		end
		-- (the room in the dark, as it was)
		make("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.fromRGB(8, 10, 28),
			BackgroundTransparency = 0.45,
			BorderSizePixel = 0,
		}, window)
		local spot = onMap(at.X, at.Z)
		local d = math.max(2 * (tonumber(data.radius) or 6) * ppS, 30)
		local ring = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(
				spot.X + map.Position.X.Offset,
				spot.Y + map.Position.Y.Offset
			),
			Size = UDim2.fromOffset(d, d),
			BackgroundColor3 = Paper.PAPER,
			ZIndex = 3,
		}, window)
		round(ring)
		make("UIStroke", { Color = Paper.BLOOD, Thickness = 3 }, ring)
		local cutOut = Paper.silhouette(ring)
		cutOut.AnchorPoint = Vector2.new(0.5, 1)
		cutOut.Position = UDim2.fromScale(0.5, 1)
		cutOut.Size = UDim2.fromScale(0.92, 0.92)
		cutOut.ZIndex = 4
		make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, cutOut)
		make("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.38),
			Size = UDim2.fromScale(0.42, 0.42),
			BackgroundTransparency = 1,
			FontFace = Paper.LABEL,
			Text = "?",
			TextScaled = true,
			TextColor3 = Paper.PAPER,
			ZIndex = 5,
		}, ring)
	end

	local function show(data: any)
		clearCard()
		local kind = data.kind
		if kind == "stood" and typeof(data.at) == "Vector3" then
			heading("THE MURDERER STOOD HERE", 1)
			small("WHEN THE LIGHTS WENT OUT IN " .. tostring(data.room or ""), 2)
			stoodMap(data)
		elseif kind == "moved" then
			heading("THESE MOVED IN THE DARK", 1)
			local list = make("Frame", {
				LayoutOrder = 3,
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
			}, card)
			make("UIListLayout", {
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 4),
			}, list)
			for i, w in (if type(data.who) == "table" then data.who else {}) :: { any } do
				local row = make("Frame", {
					LayoutOrder = i,
					Size = UDim2.new(1, 0, 0, 26),
					BackgroundTransparency = 1,
				}, list)
				local dot = make("Frame", {
					AnchorPoint = Vector2.new(0, 0.5),
					Position = UDim2.fromScale(0, 0.5),
					Size = UDim2.fromOffset(22, 22),
					BackgroundColor3 = colourOf(w.colour),
				}, row)
				round(dot)
				make("UIStroke", { Color = Paper.INK, Thickness = 2 }, dot)
				Paper.words(row, {
					Position = UDim2.fromOffset(30, 0),
					Size = UDim2.new(1, -30, 1, 0),
					FontFace = Paper.LABEL,
					TextSize = 19,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Enum.TextTruncate.AtEnd,
					Text = string.format(
						"%s  (%s)",
						string.upper(tostring(w.name or "?")),
						string.upper(tostring(w.colour or ""))
					),
				})
			end
		elseif kind == "near" then
			if data.ghost == true then
				heading("EVERY GUEST GOT THEIR OWN HINT", 1, Paper.INK)
				small("NEAR THE MURDERER, OR NOT, WHEN THE LIGHTS WENT OUT", 2)
			elseif data.near == true then
				heading("THE MURDERER WAS NEAR YOU", 1)
				small("WHEN THE LIGHTS WENT OUT  ·  ONLY YOU SEE THIS", 2)
			else
				heading("THE MURDERER WAS NOT NEAR YOU", 1, Paper.INK)
				small("WHEN THE LIGHTS WENT OUT  ·  ONLY YOU SEE THIS", 2)
			end
		else
			return
		end
		wheel.Visible = false
		card.Visible = true
		Paper.slam(card)
	end

	------------------------------------------------------------------ the spin
	local spin: any = nil -- { start, length, turn, target, land, lastStep, done }
	local function startSpin(data: any)
		clearCard()
		card.Visible = false
		wheel.Visible = true
		middle.Text = "CLUE?"
		middle.TextColor3 = Color3.new(1, 1, 1)
		for _, p in pops do
			p.Scale = 1
		end
		-- a chamber of the landing kind; chamber i sits (i - 1) steps clockwise from the top, so
		-- it is under the hammer once the drum has turned a whole number of laps less that
		local wanted = data.land == true
		local pool = {}
		for i = 1, CHAMBERS do
			if loaded[i] == wanted then
				table.insert(pool, i)
			end
		end
		local target = pool[math.random(1, math.max(#pool, 1))] or 1
		drum.Rotation = 0
		spin = {
			start = tonumber(data.startAt) or S.now(),
			length = tonumber(data.spin) or Config.Clue.spin,
			turn = 360 * LAPS + (360 - (target - 1) * STEP) % 360,
			target = target,
			land = wanted,
			lastStep = 0,
			done = false,
		}
		holder.Visible = true
	end

	RunService.RenderStepped:Connect(function()
		local stage = workspace:GetAttribute("NightStage")
		local ends = workspace:GetAttribute("NightStageEndsAt")
		local left = if type(ends) == "number" then ends - workspace:GetServerTimeNow() else 0
		-- (in the standoff and the vote; gone at the lock, when the close-ups have the screen)
		if not (stage == "ring" or (stage == "vote" and left > Config.CloseUps)) then
			if holder.Visible then
				holder.Visible = false
				spin = nil
			end
			return
		end
		local sp = spin
		if sp == nil or sp.done then
			return
		end
		local f = math.clamp((S.now() - sp.start) / sp.length, 0, 1)
		-- quick, then slower and slower (ease out), a click each chamber
		local turned = (1 - (1 - f) ^ 3) * sp.turn
		drum.Rotation = turned
		local step = math.floor(turned / STEP)
		if step ~= sp.lastStep then
			sp.lastStep = step
			tick(1 + 0.25 * (1 - f), 0.5)
		end
		if f >= 1 then
			sp.done = true
			middle.Text = if sp.land then "CLUE!" else "NO CLUE"
			middle.TextColor3 = if sp.land then GOLD else Color3.new(1, 1, 1)
			tick(if sp.land then 0.7 else 0.5, 1.3)
			-- the chamber under the hammer jumps
			local pop = pops[sp.target]
			pop.Scale = 1.35
			TweenService:Create(pop, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1.15 })
				:Play()
		end
	end)

	S.changed:Connect(function(what: string, kind: any, data: any)
		if what == "event" and type(data) == "table" then
			if kind == "clueWheel" then
				startSpin(data)
			elseif kind == "clue" then
				holder.Visible = true
				show(data)
			end
		elseif what == "reset" then
			holder.Visible = false
			spin = nil
		end
	end)
end

return Clue
