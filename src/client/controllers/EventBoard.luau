--!strict
-- EventBoard  (client controller)  Skullduggery
--
-- OWNS: the NEXT EVENT stand in the middle of the lobby (config/Event says why and where). Two tall
--   wooden posts under a little slate roof, a NEXT EVENT plate on the beam, the event's poster in a
--   gilt frame ringed with marquee bulbs that chase round it, and under it the countdown (DAYS HRS
--   MIN SEC tiles) with NOTIFY ME, which asks Roblox's own RSVP prompt (the Notify Me on the game's
--   page: Roblox tells you when it starts). Built on this screen only: it shows this player's own
--   RSVP. The poster's and countdown's GUIs live in your PlayerGui, pointed at the stand, because a
--   GUI out in the world takes no clicks.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")

local Event = require(ReplicatedStorage.Shared.config.Event)
local Layout = require(ReplicatedStorage.Shared.config.LobbyLayout)
local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("EventBoard")

local EventBoard = {}

local BONE = Color3.fromHex("#EFE4CB")
local BONE_DIM = Color3.fromHex("#A3957F")
local BRASS = Color3.fromHex("#C9A24A")
local BRASS_HI = Color3.fromHex("#E9CB7E")
local ENGRAVED = Color3.fromHex("#2A1D0E")
local WOOD = Color3.fromHex("#2B1D14")
local WOOD_LIGHT = Color3.fromHex("#3B2A1E")
local SLATE = Color3.fromHex("#23262E")
local TILE = Color3.fromHex("#17120E")
local GILT = Color3.fromHex("#C29A48")
local GREEN = Color3.fromHex("#5FAF68")
local RED = Color3.fromHex("#E2553F")
local BULB_ON = Color3.fromHex("#FFD27A")
local BULB_OFF = Color3.fromHex("#7A5A2A")

local function face(e: Enum.Font, w: Enum.FontWeight): Font
	return Font.new(Font.fromEnum(e).Family, w)
end
local SERIF = face(Enum.Font.Merriweather, Enum.FontWeight.Heavy)
local NUMBER = face(Enum.Font.Oswald, Enum.FontWeight.Bold)
local SMALL = face(Enum.Font.Oswald, Enum.FontWeight.Medium)
local TITLE = Font.fromEnum(Enum.Font.LuckiestGuy)

type Info = {
	id: string?, -- nil: no Roblox event yet (the fallback)
	title: string,
	start: number, -- unix seconds
	finish: number?,
	art: string?,
	going: boolean,
}

type Ui = {
	guis: { SurfaceGui },
	art: ImageLabel,
	card: Frame,
	cardTitle: TextLabel,
	when: TextLabel,
	tiles: { TextLabel },
	live: TextLabel,
	button: TextButton,
	bulbs: { Part },
}

local player = Players.LocalPlayer
local info: Info? = nil
local ui: Ui? = nil
local model: Model? = nil
local asking = false

local function unix(t: any): number
	return DateTime.fromUniversalTime(
		t.Year,
		t.Month,
		t.Day,
		t.Hour or 0,
		t.Minute or 0,
		t.Second or 0
	).UnixTimestamp
end

-- the next public event from Roblox, else the fallback, else nil
local function fetch(): Info?
	local ok, events = pcall(function()
		return SocialService:GetUpcomingExperienceEventsAsync()
	end)
	if ok and type(events) == "table" and events[1] then
		local e = events[1] :: any
		local thumb = e.ThumbnailIds and e.ThumbnailIds[1]
		return {
			id = e.Id,
			title = string.upper(
				(e.DisplayTitle ~= nil and e.DisplayTitle ~= "" and e.DisplayTitle)
					or e.Title
					or Event.Title
			),
			start = unix(e.StartTime),
			finish = e.EndTime and unix(e.EndTime) or nil,
			art = if Event.Art ~= 0
				then "rbxassetid://" .. Event.Art
				elseif thumb then "rbxassetid://" .. tostring(thumb)
				else nil,
			going = e.UserRsvpStatus == Enum.RsvpStatus.Going,
		}
	elseif not ok then
		log:info("no events from Roblox", { err = tostring(events) })
	end
	local f = Event.Fallback
	if f then
		local start = DateTime.fromUniversalTime(f.year, f.month, f.day, f.hour).UnixTimestamp
		if workspace:GetServerTimeNow() < start then
			return {
				id = nil,
				title = Event.Title,
				start = start,
				art = if Event.Art ~= 0 then "rbxassetid://" .. Event.Art else nil,
				going = false,
			}
		end
	end
	return nil
end

local function part(props: { [string]: any }, parent: Instance): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.CastShadow = false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end

local function label(parent: Instance, props: { [string]: any }): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.TextScaled = true
	t.TextColor3 = BONE
	for k, v in props do
		(t :: any)[k] = v
	end
	t.Parent = parent
	return t
end

local function surface(name: string, on: BasePart, ppu: number, clicks: boolean): SurfaceGui
	local g = Instance.new("SurfaceGui")
	g.Name = name
	g.Adornee = on
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = ppu
	g.LightInfluence = 0.25 -- (lit a little by itself: it reads across the courtyard at night)
	g.MaxDistance = 140
	g.ResetOnSpawn = false
	g.Parent = if clicks then player:WaitForChild("PlayerGui") else on
	return g
end

local function build()
	local B = Event.Board
	local W, H = B.poster[1], B.poster[2]
	local floor = Layout.Centre + Vector3.new(B.at[1], 0, -B.at[2])
	local n = Vector3.new(B.normal[1], 0, -B.normal[2])
	local cf = CFrame.lookAt(floor, floor + n) -- -Z toward the viewer, Y up, from the floor
	local mid = B.bottom + H / 2
	local plaqueH = 2.8
	local plaqueMid = B.bottom - 0.25 - plaqueH / 2
	local postX = W / 2 + 1.15
	local top = B.bottom + H + 1.0
	local m = Instance.new("Model")
	m.Name = "EventBoard"

	local onGate = B.mount == "gate"
	local backW = if onGate and B.span then B.span else W + 1.6
	-- the two posts (they collide: you walk round them) with brass caps and stone feet (a stand's
	-- only: on the gate the piers hold it)
	for _, s in if onGate then {} else { -1, 1 } do
		local x = s * postX
		local post = part({
			Name = "Post",
			Size = Vector3.new(0.9, top + 0.6, 0.9),
			CFrame = cf * CFrame.new(x, (top + 0.6) / 2, 0.1),
			Material = Enum.Material.Wood,
			Color = WOOD,
		}, m)
		post.CanCollide = true
		part({
			Name = "Foot",
			Size = Vector3.new(1.6, 0.8, 1.6),
			CFrame = cf * CFrame.new(x, 0.4, 0.1),
			Material = Enum.Material.Slate,
			Color = Color3.fromHex("#5E5A55"),
		}, m)
		for _, y in { B.bottom - 0.25 - plaqueH - 0.3, top - 0.2 } do
			part({
				Name = "Band",
				Size = Vector3.new(1.02, 0.22, 1.02),
				CFrame = cf * CFrame.new(x, y, 0.1),
				Material = Enum.Material.Metal,
				Color = GILT,
			}, m)
		end
	end
	-- the beam across the top, with its NEXT EVENT plate (on the gate: the plate on the frame's top
	-- edge, on a wooden cap the frame's width)
	if not onGate then
		part({
			Name = "Beam",
			Size = Vector3.new(2 * postX + 1.8, 0.8, 1.0),
			CFrame = cf * CFrame.new(0, top, 0.1),
			Material = Enum.Material.Wood,
			Color = WOOD_LIGHT,
		}, m)
	else
		part({
			Name = "Cap",
			Size = Vector3.new(backW + 0.3, 0.5, 0.7),
			CFrame = cf * CFrame.new(0, mid + H / 2 + 1.05, 0.2),
			Material = Enum.Material.Wood,
			Color = WOOD_LIGHT,
		}, m)
	end
	local plateY = if onGate then mid + H / 2 + 1.85 else top + 0.05
	local plate = part({
		Name = "Plate",
		Size = Vector3.new(6.4, 1.15, 0.12),
		CFrame = cf * CFrame.new(0, plateY, if onGate then 0.1 else -0.45),
		Material = Enum.Material.Metal,
		Color = GILT,
	}, m)
	local pg = surface("Plate", plate, 50, false)
	label(pg, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.52),
		Size = UDim2.fromScale(0.86, 0.66),
		FontFace = SERIF,
		TextColor3 = ENGRAVED,
		Text = "NEXT EVENT",
	})
	-- the little slate roof, two slopes over the beam (a stand's only)
	local roofW = 2 * postX + 3
	for _, s in if onGate then {} else { -1, 1 } do
		part({
			Name = "Roof",
			Size = Vector3.new(roofW, 0.22, 1.7),
			CFrame = cf
				* CFrame.new(0, top + 0.95, 0.1 + s * 0.68)
				* CFrame.Angles(s * math.rad(-28), 0, 0),
			Material = Enum.Material.Slate,
			Color = SLATE,
		}, m)
	end
	if not onGate then
		part({
			Name = "Ridge",
			Size = Vector3.new(roofW + 0.1, 0.24, 0.3),
			CFrame = cf * CFrame.new(0, top + 1.3, 0.1),
			Material = Enum.Material.Metal,
			Color = GILT,
		}, m)
	end

	-- the poster: a wooden back, a frame and a gilt bead round it, the picture on the sheet
	-- (SOLID, this and the plaque's back: they're where the camera sits behind someone just spawned,
	-- and Roblox's camera only stops at solid parts. Until 2026-12-23 it ended up inside the board
	-- and the first thing a new player saw was black)
	part({
		Name = "Back",
		Size = Vector3.new(backW, H + 1.6, 0.3),
		CFrame = cf * CFrame.new(0, mid, 0.25),
		Material = Enum.Material.Wood,
		Color = WOOD,
		CanCollide = true,
		CanQuery = true,
	}, m)
	-- on the gate: iron bolts where the back sits on each pier
	if onGate then
		for _, s in { -1, 1 } do
			for _, y in { -H / 2 - 0.3, H / 2 + 0.3 } do
				part({
					Name = "Bolt",
					Shape = Enum.PartType.Cylinder,
					Size = Vector3.new(0.2, 0.42, 0.42),
					CFrame = cf
						* CFrame.new(s * (backW / 2 - 0.35), mid + y, 0.05)
						* CFrame.Angles(0, math.rad(90), 0),
					Material = Enum.Material.Metal,
					Color = Color3.fromHex("#2A2622"),
				}, m)
			end
		end
	end
	for _, e in
		{
			{ 0, H / 2 + 0.05, W + 0.3, 0.2 },
			{ 0, -H / 2 - 0.05, W + 0.3, 0.2 },
			{ -W / 2 - 0.05, 0, 0.2, H + 0.3 },
			{ W / 2 + 0.05, 0, 0.2, H + 0.3 },
		}
	do
		part({
			Name = "Bead",
			Size = Vector3.new(e[3], e[4], 0.16),
			CFrame = cf * CFrame.new(e[1], mid + e[2], -0.02),
			Material = Enum.Material.Metal,
			Color = GILT,
		}, m)
	end
	local sheet = part({
		Name = "Sheet",
		Size = Vector3.new(W, H, 0.06),
		CFrame = cf * CFrame.new(0, mid, 0.07),
		Material = Enum.Material.SmoothPlastic,
		Color = TILE,
		CanQuery = true,
	}, m)
	-- the marquee bulbs round it (neon, no light: a light source floods in late)
	local bulbs = {}
	local function bulbsAlong(a: Vector2, b: Vector2, count: number)
		for k = 0, count - 1 do
			local p = a:Lerp(b, (k + 0.5) / count)
			local bulb = part({
				Name = "Bulb",
				Shape = Enum.PartType.Ball,
				Size = Vector3.new(0.36, 0.36, 0.36),
				CFrame = cf * CFrame.new(p.X, mid + p.Y, -0.2),
				Material = Enum.Material.Neon,
				Color = BULB_ON,
			}, m)
			table.insert(bulbs, bulb)
		end
	end
	local bx, by = W / 2 + 0.5, H / 2 + 0.5
	bulbsAlong(Vector2.new(-bx, by), Vector2.new(bx, by), 15)
	bulbsAlong(Vector2.new(bx, by), Vector2.new(bx, -by), 9)
	bulbsAlong(Vector2.new(bx, -by), Vector2.new(-bx, -by), 15)
	bulbsAlong(Vector2.new(-bx, -by), Vector2.new(-bx, by), 9)

	-- the countdown plaque under it, on two short chains from the frame
	for _, x in { -W * 0.36, W * 0.36 } do
		part({
			Name = "Chain",
			Size = Vector3.new(0.1, 0.5, 0.1),
			CFrame = cf * CFrame.new(x, B.bottom - 0.5, 0.05),
			Material = Enum.Material.Metal,
			Color = GILT,
		}, m)
	end
	part({
		Name = "PlaqueBack",
		Size = Vector3.new(W + 0.4, plaqueH + 0.4, 0.25),
		CFrame = cf * CFrame.new(0, plaqueMid, 0.2),
		Material = Enum.Material.Wood,
		Color = WOOD,
		CanCollide = true,
		CanQuery = true,
	}, m)
	local plaque = part({
		Name = "Plaque",
		Size = Vector3.new(W, plaqueH, 0.06),
		CFrame = cf * CFrame.new(0, plaqueMid, 0.05),
		Material = Enum.Material.SmoothPlastic,
		Color = Color3.fromHex("#201812"),
		CanQuery = true,
	}, m)
	m.Parent = workspace
	model = m

	-- THE POSTER'S GUI: the picture, or until there is one a title card in the event's colours
	local ag = surface("EventPoster", sheet, 40, true)
	local art = Instance.new("ImageLabel")
	art.Name = "Art"
	art.BackgroundTransparency = 1
	art.Size = UDim2.fromScale(1, 1)
	art.ScaleType = Enum.ScaleType.Crop
	art.Parent = ag
	local card = Instance.new("Frame")
	card.Name = "Card"
	card.BackgroundColor3 = Color3.fromHex("#0E0B10")
	card.BorderSizePixel = 0
	card.Size = UDim2.fromScale(1, 1)
	card.Parent = ag
	local glow = Instance.new("UIGradient")
	glow.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHex("#16324A")),
		ColorSequenceKeypoint.new(0.5, Color3.fromHex("#0E0B10")),
		ColorSequenceKeypoint.new(1, Color3.fromHex("#4A1612")),
	})
	glow.Parent = card
	local cardTitle = label(card, {
		Name = "Title",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.36),
		Size = UDim2.fromScale(0.92, 0.3),
		FontFace = TITLE,
		Text = Event.Title,
		TextColor3 = BONE,
	})
	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHex("#8FE3FF")),
		ColorSequenceKeypoint.new(0.47, Color3.fromHex("#8FE3FF")),
		ColorSequenceKeypoint.new(0.53, Color3.fromHex("#FF5440")),
		ColorSequenceKeypoint.new(1, Color3.fromHex("#FF5440")),
	})
	grad.Parent = cardTitle
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 6
	stroke.Color = Color3.new(0, 0, 0)
	stroke.Parent = cardTitle
	-- six mystery marks, the poster's three red and three blue
	for k = 1, 6 do
		local q = label(card, {
			Name = "Mark",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.13 + (k - 1) * 0.148, 0.7),
			Size = UDim2.fromScale(0.1, 0.24),
			FontFace = TITLE,
			Text = "?",
			TextColor3 = if k <= 3 then Color3.fromHex("#FF6A55") else Color3.fromHex("#8FE3FF"),
		})
		local qs = Instance.new("UIStroke")
		qs.Thickness = 4
		qs.Color = Color3.new(0, 0, 0)
		qs.Parent = q
	end
	label(card, {
		Name = "Sub",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.92),
		Size = UDim2.fromScale(0.6, 0.08),
		FontFace = SERIF,
		Text = Event.Subtitle,
		TextColor3 = BRASS_HI,
	})

	-- THE COUNTDOWN'S GUI: STARTS IN, four tiles, NOTIFY ME
	local cg = surface("EventCountdown", plaque, 50, true)
	local when = label(cg, {
		Name = "When",
		Position = UDim2.fromScale(0.02, 0.06),
		Size = UDim2.fromScale(0.14, 0.88),
		FontFace = SERIF,
		TextColor3 = BONE_DIM,
		Text = "STARTS\nIN",
	})
	local tiles = {}
	for k, name in { "DAYS", "HRS", "MIN", "SEC" } do
		local tile = Instance.new("Frame")
		tile.Name = name
		tile.BackgroundColor3 = TILE
		tile.BorderSizePixel = 0
		tile.Position = UDim2.fromScale(0.17 + (k - 1) * 0.112, 0.1)
		tile.Size = UDim2.fromScale(0.1, 0.8)
		tile.Parent = cg
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0.12, 0)
		c.Parent = tile
		local e = Instance.new("UIStroke")
		e.Thickness = 2
		e.Color = Color3.fromHex("#5A4522")
		e.Parent = tile
		-- the flip card's hinge line
		local hinge = Instance.new("Frame")
		hinge.BackgroundColor3 = Color3.fromHex("#000000")
		hinge.BackgroundTransparency = 0.4
		hinge.BorderSizePixel = 0
		hinge.Position = UDim2.fromScale(0, 0.4)
		hinge.Size = UDim2.new(1, 0, 0, 2)
		hinge.Parent = tile
		tiles[k] = label(tile, {
			Name = "Value",
			Position = UDim2.fromScale(0.06, 0.02),
			Size = UDim2.fromScale(0.88, 0.7),
			FontFace = NUMBER,
			TextColor3 = BONE,
			Text = "00",
		})
		label(tile, {
			Name = "Unit",
			Position = UDim2.fromScale(0.1, 0.72),
			Size = UDim2.fromScale(0.8, 0.22),
			FontFace = SMALL,
			TextColor3 = BRASS,
			Text = name,
		})
	end
	local live = label(cg, {
		Name = "Live",
		Position = UDim2.fromScale(0.17, 0.12),
		Size = UDim2.fromScale(0.43, 0.76),
		FontFace = TITLE,
		TextColor3 = RED,
		Text = "LIVE NOW!",
		Visible = false,
	})
	local button = Instance.new("TextButton")
	button.Name = "Notify"
	button.AutoButtonColor = true
	button.AnchorPoint = Vector2.new(1, 0.5)
	button.Position = UDim2.fromScale(0.98, 0.5)
	button.Size = UDim2.fromScale(0.34, 0.74)
	button.BackgroundColor3 = BRASS
	button.FontFace = SERIF
	button.TextScaled = true
	button.TextColor3 = ENGRAVED
	button.Text = "NOTIFY ME"
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.2, 0)
	corner.Parent = button
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0.07, 0), UDim.new(0.07, 0)
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0.22, 0), UDim.new(0.22, 0)
	pad.Parent = button
	local edge = Instance.new("UIStroke")
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Thickness = 3
	edge.Color = Color3.fromHex("#6B5124")
	edge.Parent = button
	button.Parent = cg

	ui = {
		guis = { ag, cg },
		art = art,
		card = card,
		cardTitle = cardTitle,
		when = when,
		tiles = tiles,
		live = live,
		button = button,
		bulbs = bulbs,
	}

	button.Activated:Connect(function()
		local i = info
		if asking or not i or not i.id then
			return
		end
		asking = true
		local ok, status = pcall(function()
			return SocialService:PromptRsvpToEventAsync(i.id :: string)
		end)
		asking = false
		if ok then
			i.going = status == Enum.RsvpStatus.Going
		else
			log:warn("RSVP prompt failed", { err = tostring(status) })
		end
	end)
end

local function tear()
	if model then
		model:Destroy()
		model = nil
	end
	if ui then
		for _, g in ui.guis do
			g:Destroy()
		end
		ui = nil
	end
end

local function show()
	local i, u = info, ui
	if not i or not u then
		return
	end
	u.art.Image = i.art or ""
	u.card.Visible = i.art == nil
	u.cardTitle.Text = i.title
	local now = workspace:GetServerTimeNow()
	local isLive = now >= i.start
	for _, t in u.tiles do
		(t.Parent :: Frame).Visible = not isLive
	end
	u.live.Visible = isLive
	u.when.Text = if isLive then "THE\nEVENT" else "STARTS\nIN"
	if not isLive then
		local s = math.max(0, math.floor(i.start - now))
		local parts = { s // 86400, (s % 86400) // 3600, (s % 3600) // 60, s % 60 }
		for k, v in parts do
			u.tiles[k].Text = string.format("%02d", v)
		end
	end
	-- NOTIFY ME only for a real Roblox event that hasn't started; without it the clock is centred
	u.button.Visible = i.id ~= nil and not isLive
	local shift = if u.button.Visible then 0 else 0.2
	u.when.Position = UDim2.fromScale(0.02 + shift, 0.06)
	for k, t in u.tiles do
		(t.Parent :: Frame).Position = UDim2.fromScale(0.17 + shift + (k - 1) * 0.112, 0.1)
	end
	u.live.Position = UDim2.fromScale(0.17 + shift, 0.12)
	if i.going then
		u.button.Text = "✓ YOU'LL BE NOTIFIED"
		u.button.BackgroundColor3 = GREEN
	else
		u.button.Text = "🔔 NOTIFY ME"
		u.button.BackgroundColor3 = BRASS
	end
end

function EventBoard.init() end

function EventBoard.start()
	-- the marquee: every other bulb lit, swapping (a theatre's chase)
	task.spawn(function()
		local phase = 0
		while true do
			task.wait(0.45)
			local u = ui
			if u then
				phase = 1 - phase
				for k, b in u.bulbs do
					b.Color = if k % 2 == phase then BULB_ON else BULB_OFF
				end
			end
		end
	end)
	task.spawn(function()
		local nextAsk = 0
		while true do
			if os.clock() >= nextAsk then
				nextAsk = os.clock() + Event.Refresh
				local fresh = fetch()
				-- (keep a RSVP pressed since the last ask: Roblox's answer can lag behind it)
				if fresh and info and fresh.id == info.id and info.going then
					fresh.going = true
				end
				info = fresh
				if info and not ui then
					build()
				elseif not info and ui then
					tear()
				end
			end
			local i = info
			if i and i.finish and workspace:GetServerTimeNow() >= i.finish then
				nextAsk = math.min(nextAsk, os.clock() + 30) -- over: ask for the next one soon
			end
			show()
			task.wait(1)
		end
	end)
end

return EventBoard
