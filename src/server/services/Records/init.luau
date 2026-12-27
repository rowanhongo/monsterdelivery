--!strict
-- Records  (server service)  Skullduggery
--
-- OWNS: everyone's RECORDS and the lobby's LEADERBOARDS (the user, 2026-12-07: "we're also going
--   to build leaderboards. So obviously, most kills... Most doubloons... maybe 3 or 2 on one side
--   of the wall, the side for the shop, and 3 or 2 on the side for the dressing room").
--   * THE RECORDS, kept in the profile's `Records` for good (services/Data):
--       Kills   people murdered as the murderer (services/Night, the stab)
--       Wins    tours won: the murderer's win, or every guest's when the murderer is shot
--       Earned  every doubloon ever earned (coins and pay; spending never lowers it)
--       Caught  votes that shot the murderer (you pointed at them and they were shot)
--       Tours   tours played (no board yet)
--     and, for the missions only (no board, no ordered store: config/Rewards), since 2026-12-19:
--       Survived    tours ended alive as a guest          LastGuest  last guest standing
--       MurderWins  tours won as the murderer             Calls      next victims called as a ghost
--       Tasks       tasks done (not faked)                Picked     doubloons picked up on tours
--     Each is also on its player as "Rec<record>" for their own screen (the missions'
--     progress, config/Rewards).
--   * THE BOARDS (config/LobbyLayout.Boards): two by the inventory, two by the shop, each the top
--     ten across ALL servers from an OrderedDataStore per record ("Skull_Kills"...), read once a
--     minute; your own new numbers are written at most once a minute, and as you leave. Anyone in
--     this server is merged in live, so a board moves the moment you score (and in Studio, where
--     data stores may be off, the boards still show this server's players).
--   * A BOARD: a MUSEUM PLAQUE (2026-12-07, the user: "too much glowing on the leaderboards... they
--     look quite basic, and that text on them does not suit it. It looks too cartoony"; it was a
--     cream sheet that bloomed under the lobby's lights, in the round cartoon font): a walnut frame,
--     a brass name plate engraved in a heavy serif, and a dark board of ten lines in a condensed
--     face (the gallery look of the panels, Night/gallery): the place in the serif (1st gold, 2nd
--     silver, 3rd bronze), the name, the number in brass. Its words take the lobby's light
--     (the plate fully, the board's lines mostly), so nothing on it glows.
--   * MORE AWESOME (the user, 2026-12-07: "The leaderboards look alright, but they need to feel more
--     awesome"), still a museum piece, nothing glowing: a gilt bead round the board, a brass
--     picture lamp over it (no crest: "remove those skeletons on top. That looks ugly", 2026-12-07;
--     no light from the lamp, it flooded in late), and the podium: 1st, 2nd and 3rd on a medal (gold,
--     silver, bronze), the 1st's line in a gold wash with its name in bright brass. A footer says
--     the board is every server's.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Layout = require(ReplicatedStorage.Shared.config.LobbyLayout)
local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Night = require(ReplicatedStorage.Shared.config.Night)

local Data = require(script.Parent.Data) :: any
local Parts = require(script.Parent.Night.parts)

local log = Logger.new("Records")

local Records = {}

local STATS = {
	"Kills",
	"Wins",
	"Earned",
	"Caught",
	"Tours",
	"Survived",
	"LastGuest",
	"MurderWins",
	"Calls",
	"Tasks",
	"Picked",
}
-- (the ones written to an OrderedDataStore, for the boards: the missions-only ones aren't)
local STORED = { "Kills", "Wins", "Earned", "Caught", "Tours" }
local TOP = 50 -- names on a board (ten at once: scroll for the rest; the user, 2026-12-10, "let them
-- scroll down and they show the top. 50 plus")
local SHOWN = 10
local READ_EVERY, WRITE_EVERY = 60, 60

-- FILLERS for a new game's boards (the user, 2026-12-22: "add some bots on the leaderboard so it
-- doesn't feel empty... someone who's played maybe around 4, 5 hours... once there are 10 actual
-- players enough to put there, those are removed"). Ten made-up players, from about five hours'
-- play down to one (about 400 doubloons an hour, config/Cosmetics; six tours an hour). Their names
-- are in the shapes of services/Night/bots' names. Each was checked to be no Roblox account
-- (2026-12-22), and each server checks again as it starts: a name someone has since taken is
-- dropped, so a stranger never shows on the boards. Real players always show. Each real player on a
-- board pushes out its lowest filler, so with ten real players on a board, no fillers are left.
local FILL: { { name: string, Kills: number, Wins: number, Earned: number, Caught: number } } = {
	{ name = "Kaizrex7713", Kills = 17, Wins = 14, Earned = 2140, Caught = 6 },
	{ name = "jxsh48217", Kills = 11, Wins = 15, Earned = 1930, Caught = 8 },
	{ name = "Vxndrel4471", Kills = 14, Wins = 10, Earned = 1675, Caught = 4 },
	{ name = "ezraa60218", Kills = 8, Wins = 11, Earned = 1460, Caught = 6 },
	{ name = "itzmxlo3092", Kills = 10, Wins = 8, Earned = 1205, Caught = 3 },
	{ name = "Drakvo2219", Kills = 6, Wins = 7, Earned = 1040, Caught = 4 },
	{ name = "owenYT55203", Kills = 7, Wins = 5, Earned = 860, Caught = 2 },
	{ name = "lilzxyn8830", Kills = 4, Wins = 5, Earned = 655, Caught = 3 },
	{ name = "mateoo71904", Kills = 3, Wins = 3, Earned = 540, Caught = 1 },
	{ name = "notkxi9035", Kills = 2, Wins = 2, Earned = 405, Caught = 1 },
}
local fillOk: { [number]: boolean } = {} -- filler k still no real account (checked at start)

-- (the panels' palette and faces: controllers/Night/gallery)
local BONE = Color3.fromHex("#EFE4CB")
local BONE_DIM = Color3.fromHex("#A3957F")
local BRASS = Color3.fromHex("#C9A24A")
local ENGRAVED = Color3.fromHex("#2A1D0E")
local BOARD = Color3.fromHex("#2A2019")
local ROW = Color3.fromHex("#3A2D24")
local FIRST = Color3.fromHex("#4A3A1E") -- the 1st's line, a gold wash
local BRASS_HI = Color3.fromHex("#E9CB7E")
local GILT = Color3.fromHex("#C29A48")
local PLACE = { Color3.fromHex("#E3B44A"), Color3.fromHex("#B9C0C9"), Color3.fromHex("#C98552") }
local function face(e: Enum.Font, w: Enum.FontWeight): Font
	return Font.new(Font.fromEnum(e).Family, w)
end
local SERIF = face(Enum.Font.Merriweather, Enum.FontWeight.Heavy)
local NAME = face(Enum.Font.Oswald, Enum.FontWeight.Medium)
local NUMBER = face(Enum.Font.Oswald, Enum.FontWeight.Bold)

local stores: { [string]: OrderedDataStore? } = {}
local global: { [string]: { { id: number, value: number } } } = {} -- the last read, per record
local dirty: { [Player]: boolean } = {}
-- each player's Records table, kept from their join: it's still there to write from once they've
-- left (their save session ends first, so Data.get is nil by then; the pre-launch check)
local kept: { [Player]: any } = {}
local names: { [number]: string } = {}
local boards: { [string]: { TextLabel } } = {} -- record -> its ten lines' names and numbers

local function recordsOf(player: Player): any
	local d = Data.get(player)
	if d == nil then
		return nil
	end
	if type(d.Records) ~= "table" then
		d.Records = {}
	end
	for _, s in STATS do
		d.Records[s] = d.Records[s] or 0
	end
	return d.Records
end

local function nameOf(id: number): string
	if id < 0 then
		return FILL[-id].name
	end
	if names[id] then
		return names[id]
	end
	local p = Players:GetPlayerByUserId(id)
	if p then
		names[id] = p.DisplayName
		return p.DisplayName
	end
	local ok, n = pcall(Players.GetNameFromUserIdAsync, Players, id)
	names[id] = if ok and type(n) == "string" then n else "?"
	return names[id]
end

local function short(n: number): string
	if n >= 1e6 then
		return string.format("%.1fM", n / 1e6)
	elseif n >= 1e4 then
		return string.format("%.1fK", n / 1e3)
	end
	return tostring(n)
end

-- the top ten of a record: the last global read, with this server's players live over it
local function top(stat: string): { { id: number, value: number } }
	local by: { [number]: number } = {}
	for _, e in global[stat] or {} do
		by[e.id] = e.value
	end
	for _, p in Players:GetPlayers() do
		local r = recordsOf(p)
		if r and (r[stat] or 0) > 0 then
			by[p.UserId] = math.max(by[p.UserId] or 0, r[stat])
		end
	end
	local list = {}
	for id, v in by do
		table.insert(list, { id = id, value = v })
	end
	-- the fillers (ids -1 to -10), as many as the real players leave room for
	local real = #list
	for k, f in FILL do
		local v = (f :: any)[stat]
		if fillOk[k] and type(v) == "number" then
			table.insert(list, { id = -k, value = v })
		end
	end
	table.sort(list, function(a, b)
		return a.value > b.value
	end)
	local room = math.max(SHOWN - real, 0)
	local fills = #list - real
	for i = #list, 1, -1 do
		if fills <= room then
			break
		end
		if list[i].id < 0 then
			table.remove(list, i)
			fills -= 1
		end
	end
	while #list > TOP do
		table.remove(list)
	end
	return list
end

local function draw(stat: string)
	local lines = boards[stat]
	if lines == nil then
		return
	end
	local list = top(stat)
	for i = 1, TOP do
		local e = list[i]
		lines[i * 2 - 1].Text = if e then nameOf(e.id) else "-"
		lines[i * 2].Text = if e then short(e.value) else ""
	end
end

---------------------------------------------------------------------------- the boards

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

-- a board on the wall: the frame, the lamp, the brass plate and the dark sheet (its height share
-- under the plate)
local function hang(spec: any, name: string): (Model, Part, number)
	local w, h = Layout.BoardSize[1], Layout.BoardSize[2]
	local a = spec.at
	local at = Layout.Centre + Vector3.new(a[1], a[3], -a[2])
	local n = Vector3.new(spec.normal[1], 0, -spec.normal[2])
	local cf = CFrame.lookAt(at, at + n)
	local model = Instance.new("Model")
	model.Name = name
	-- the frame, the brass plate, the board: each standing proud of the one behind (never flush)
	part({
		Name = "Frame",
		Size = Vector3.new(w + 0.7, h + 0.7, 0.3),
		CFrame = cf * CFrame.new(0, 0, 0.15),
		Material = Enum.Material.Wood,
		Color = Color3.fromHex("#2B1D14"),
	}, model)
	-- the gilt bead round the board, standing proud of the frame
	for _, e in
		{
			{ 0, h / 2 + 0.02, w + 0.1, 0.14 },
			{ 0, -h / 2 - 0.02, w + 0.1, 0.14 },
			{ -w / 2 - 0.02, 0, 0.14, h + 0.1 },
			{ w / 2 + 0.02, 0, 0.14, h + 0.1 },
		}
	do
		part({
			Name = "Bead",
			Size = Vector3.new(e[3], e[4], 0.1),
			CFrame = cf * CFrame.new(e[1], e[2], -0.05),
			Material = Enum.Material.Metal,
			Color = GILT,
		}, model)
	end
	-- THE PICTURE LAMP: a brass arm out from the wall over the board, a hood along its width
	-- (no light: a light source floods in late, 2026-12-07)
	local lampAt = cf * CFrame.new(0, h / 2 + 2.05, -1.1)
	for _, x in { -w * 0.3, w * 0.3 } do
		part({
			Name = "LampArm",
			Size = Vector3.new(0.12, 0.12, 1.25),
			CFrame = cf * CFrame.new(x, h / 2 + 2.05, -0.5),
			Material = Enum.Material.Metal,
			Color = GILT,
		}, model)
	end
	local hood = part({
		Name = "LampHood",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(w * 0.72, 0.36, 0.36),
		CFrame = lampAt,
		Material = Enum.Material.Metal,
		Color = GILT,
	}, model)
	local headH = 1.5
	local sheet = part({
		Name = "Sheet",
		Size = Vector3.new(w - 0.3, h - 0.3, 0.06),
		CFrame = cf * CFrame.new(0, 0, -0.03),
		Material = Enum.Material.SmoothPlastic,
		Color = BOARD,
		-- (seen by rays: a GUI on a part takes the wheel only where a ray finds the part;
		-- controllers/Boards scrolls it)
		CanQuery = true,
	}, model)
	local head = part({
		Name = "Head",
		Size = Vector3.new(w - 1.6, headH - 0.3, 0.08),
		CFrame = cf * CFrame.new(0, h / 2 - headH / 2 - 0.15, -0.1),
		Material = Enum.Material.Metal,
		Color = Color3.fromHex("#C29A48"),
		Reflectance = 0,
	}, model)
	local hg = Instance.new("SurfaceGui")
	hg.Face = Enum.NormalId.Front
	hg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	hg.PixelsPerStud = 60
	hg.LightInfluence = 1
	label(hg, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.92, 0.66),
		FontFace = SERIF,
		TextColor3 = ENGRAVED,
		Text = string.upper(spec.title),
	})
	hg.Parent = head
	return model, sheet, headH / (h - 0.3)
end

local function buildBoard(spec: any, folder: Folder)
	local model, sheet, headShare = hang(spec, "Board_" .. spec.stat)
	local sg = Instance.new("SurfaceGui")
	-- ("Lines": each screen copies it into its PlayerGui to scroll it, controllers/Boards)
	sg.Name = "Lines"
	sg.Face = Enum.NormalId.Front
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 60
	-- (a little of its own light, so the lines read across the courtyard at night; the glow was the
	-- old cream sheet blooming, not this)
	sg.LightInfluence = 0.6
	-- the ten lines, under the plate
	-- (a scrolling list: ten lines in view, the canvas all TOP)
	local list = Instance.new("ScrollingFrame")
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Position = UDim2.fromScale(0.05, headShare + 0.02)
	list.Size = UDim2.fromScale(0.9, 1 - headShare - 0.1)
	list.CanvasSize = UDim2.fromScale(0, TOP / SHOWN)
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.ScrollBarThickness = 10
	list.ScrollBarImageColor3 = BRASS
	list.ScrollBarImageTransparency = 0.2
	list.VerticalScrollBarInset = Enum.ScrollBarInset.Always
	list.ElasticBehavior = Enum.ElasticBehavior.Never
	list.Parent = sg
	label(sg, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.985),
		Size = UDim2.fromScale(0.8, 0.035),
		FontFace = NAME,
		TextColor3 = BONE_DIM,
		Text = "EVERY SERVER  ·  THE TOP " .. TOP .. "  ·  SCROLL FOR MORE",
	})
	local lines = {}
	local rowH = 1 / TOP
	for i = 1, TOP do
		local row = Instance.new("Frame")
		row.BorderSizePixel = 0
		-- (every other line a shade lighter, to follow a name across to its number)
		row.BackgroundColor3 = if i == 1 then FIRST else ROW
		row.BackgroundTransparency = if i == 1 or i % 2 == 1 then 0 else 1
		row.Position = UDim2.fromScale(0, (i - 1) * rowH)
		row.Size = UDim2.fromScale(1, rowH)
		row.Parent = list
		if PLACE[i] then
			-- the podium: a medal with the place struck in it
			local medal = Instance.new("Frame")
			medal.AnchorPoint = Vector2.new(0.5, 0.5)
			medal.Position = UDim2.fromScale(0.07, 0.5)
			medal.Size = UDim2.fromScale(0.82, 0.82)
			medal.SizeConstraint = Enum.SizeConstraint.RelativeYY
			medal.BackgroundColor3 = PLACE[i]
			medal.BorderSizePixel = 0
			medal.Parent = row
			local round = Instance.new("UICorner")
			round.CornerRadius = UDim.new(1, 0)
			round.Parent = medal
			label(medal, {
				Size = UDim2.fromScale(0.7, 0.7),
				Position = UDim2.fromScale(0.15, 0.13),
				FontFace = SERIF,
				TextColor3 = ENGRAVED,
				Text = tostring(i),
			})
		else
			label(row, {
				Size = UDim2.fromScale(0.1, 0.8),
				Position = UDim2.fromScale(0.03, 0.1),
				FontFace = SERIF,
				TextColor3 = BONE_DIM,
				TextXAlignment = Enum.TextXAlignment.Left,
				Text = tostring(i),
			})
		end
		local nm = label(row, {
			Size = UDim2.fromScale(0.58, 0.76),
			Position = UDim2.fromScale(0.14, 0.12),
			FontFace = NAME,
			TextColor3 = if i == 1 then BRASS_HI elseif i <= 3 then BONE else BONE_DIM,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Text = "-",
		})
		local val = label(row, {
			Size = UDim2.fromScale(0.24, 0.76),
			Position = UDim2.fromScale(0.73, 0.12),
			FontFace = NUMBER,
			TextColor3 = if i == 1 then BRASS_HI else BRASS,
			TextXAlignment = Enum.TextXAlignment.Right,
			Text = "",
		})
		nm.Name = "Name" .. i
		val.Name = "Value" .. i
		table.insert(lines, nm)
		table.insert(lines, val)
	end
	sg.Parent = sheet
	boards[spec.stat] = lines
	model.Parent = folder
end

-- HOW TO PLAY (the user, 2026-12-24: "in the lobby, there can be a board next to the side of the
-- inventory that shows the base rules as murderer and as a guest"): the same board, two halves,
-- four short lines each, the last how you win. Its numbers are the round's own (config/Night). E
-- plays the tutorial again (controllers/Practice).
local function buildRules(folder: Folder)
	local model, sheet, headShare = hang(Layout.HowToPlay, "HowToPlay")
	local sg = Instance.new("SurfaceGui")
	sg.Name = "Rules"
	sg.Face = Enum.NormalId.Front
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 60
	sg.LightInfluence = 0.6
	local W, H = 642, 522 -- (the sheet's pixels)
	local top = headShare * H + 14
	local half = (W - 3 * 18) / 2
	for n, side in
		{
			{
				title = "THE MURDERER",
				colour = "#B3242F",
				lines = {
					string.format(
						"Press LIGHTS OUT. Again after %d s of light.",
						Night.LightsCooldown
					),
					string.format("%d seconds of dark: stab or throw!", Night.Stage.blackout),
					"Your tasks are fake. Act innocent!",
				},
				win = "Leave just one guest.",
			},
			{
				title = "A GUEST",
				colour = "#23803F",
				lines = {
					"Do tasks to unlock the safes.",
					"Lights out? Hide, or shoot the eyes!",
					"Report bodies. Accuse in meetings.",
				},
				win = string.format(
					"Catch them or last %d minutes.",
					math.floor(Night.RoundSeconds / 60)
				),
			},
		}
	do
		local x = 18 + (n - 1) * (half + 18)
		local card = Instance.new("Frame")
		card.Position = UDim2.fromOffset(x, top)
		card.Size = UDim2.fromOffset(half, H - top - 20)
		card.BackgroundColor3 = ROW
		card.BorderSizePixel = 0
		card.Parent = sg
		local band = Instance.new("Frame")
		band.Size = UDim2.new(1, 0, 0, 52)
		band.BackgroundColor3 = Color3.fromHex(side.colour)
		band.BorderSizePixel = 0
		band.Parent = card
		label(band, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.9, 0.68),
			FontFace = NUMBER,
			TextColor3 = Color3.new(1, 1, 1),
			Text = side.title,
		})
		for k, words in side.lines do
			local y = 62 + (k - 1) * 80
			label(card, {
				Position = UDim2.fromOffset(12, y),
				Size = UDim2.fromOffset(30, 72),
				TextScaled = false,
				TextSize = 42,
				FontFace = NUMBER,
				TextColor3 = BRASS_HI,
				Text = tostring(k),
			})
			label(card, {
				Position = UDim2.fromOffset(52, y),
				Size = UDim2.new(1, -62, 0, 72),
				TextScaled = false,
				TextSize = 31,
				TextWrapped = true,
				FontFace = NUMBER,
				TextXAlignment = Enum.TextXAlignment.Left,
				Text = words,
			})
		end
		local win = Instance.new("Frame")
		win.AnchorPoint = Vector2.new(0, 1)
		win.Position = UDim2.fromScale(0, 1)
		win.Size = UDim2.new(1, 0, 0, 82)
		win.BackgroundColor3 = FIRST
		win.BorderSizePixel = 0
		win.Parent = card
		label(win, {
			Position = UDim2.fromOffset(12, 0),
			Size = UDim2.new(1, -20, 1, 0),
			TextScaled = false,
			TextSize = 30,
			TextWrapped = true,
			RichText = true,
			FontFace = NUMBER,
			TextXAlignment = Enum.TextXAlignment.Left,
			Text = '<font color="#E9CB7E">TO WIN</font>  ' .. side.win,
		})
	end
	sg.Parent = sheet
	Parts.prompt(sheet, "Tutorial", "PLAY THE TUTORIAL", 11).Enabled = true
	model.Parent = folder
end

---------------------------------------------------------------------------- the data stores

local function storeOf(stat: string): OrderedDataStore?
	if stores[stat] == nil then
		local ok, s =
			pcall(DataStoreService.GetOrderedDataStore, DataStoreService, "Skull_" .. stat)
		stores[stat] = if ok then s else nil
	end
	return stores[stat]
end

local function write(player: Player)
	local r = kept[player] or recordsOf(player)
	dirty[player] = nil
	-- (never from Studio: it plays on a throwaway save, and wrote its small numbers over your real
	-- ones on the boards)
	if r == nil or RunService:IsStudio() then
		return
	end
	for _, stat in STORED do
		local s = storeOf(stat)
		if s and (r[stat] or 0) > 0 then
			local ok, err = pcall(s.SetAsync, s, tostring(player.UserId), math.floor(r[stat]))
			if not ok then
				log:debug("write failed", { stat = stat, err = tostring(err) })
			end
		end
	end
end

local function read()
	for _, spec in Layout.Boards do
		local s = storeOf(spec.stat)
		if s then
			local ok, pages = pcall(s.GetSortedAsync, s, false, TOP)
			if ok and pages then
				local list = {}
				for _, e in pages:GetCurrentPage() do
					table.insert(list, { id = tonumber(e.key) or 0, value = e.value })
				end
				global[spec.stat] = list
			end
		end
		draw(spec.stat)
	end
end

---------------------------------------------------------------------------- the api

-- a player's own numbers (nil before their profile is in)
function Records.of(player: Player): { [string]: number }?
	return recordsOf(player)
end

-- a record as it now is, on the player (every screen gets it) and the lobby's board
function Records.tell(player: Player?, stat: string)
	local r = player and recordsOf(player)
	if player == nil or r == nil or r[stat] == player:GetAttribute("Rec" .. stat) then
		return
	end
	player:SetAttribute("Rec" .. stat, r[stat])
	task.spawn(draw, stat) -- (a name lookup may wait)
end

-- `n` more of a record for a player (bots and nil are ignored). `quiet`: counted, but on nobody's
-- screen till Records.tell (a kill in the middle of a round would say who the murderer is)
function Records.add(player: Player?, stat: string, n: number, quiet: boolean?)
	if player == nil or n == 0 then
		return
	end
	local r = recordsOf(player)
	if r == nil then
		return
	end
	r[stat] = (r[stat] or 0) + n
	dirty[player] = true
	if not quiet then
		Records.tell(player, stat)
	end
end

function Records.init() end

function Records.start()
	-- the fillers' names: still no one's account? (a name lookup that fails means free)
	task.spawn(function()
		for k, f in FILL do
			local taken = pcall(Players.GetUserIdFromNameAsync, Players, f.name)
			fillOk[k] = not taken
			if taken then
				log:warn("filler name now taken, dropped", { name = f.name })
			end
		end
		for _, spec in Layout.Boards do
			draw(spec.stat)
		end
	end)
	local folder = Instance.new("Folder")
	folder.Name = "Leaderboards"
	for _, spec in Layout.Boards do
		buildBoard(spec, folder)
	end
	buildRules(folder)
	folder.Parent = workspace
	Data.onLoaded(function(player: Player)
		-- (your own numbers on you, "RecKills"...: the missions read them, controllers/Rewards)
		local r = recordsOf(player)
		kept[player] = r
		for _, s in STATS do
			player:SetAttribute("Rec" .. s, r[s])
		end
		-- (the boards' name lookups can wait seconds: not holding up everyone else's join work)
		for _, spec in Layout.Boards do
			task.spawn(draw, spec.stat)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		if dirty[player] then
			write(player)
		end
		dirty[player] = nil
		kept[player] = nil
		task.defer(function()
			for _, spec in Layout.Boards do
				draw(spec.stat)
			end
		end)
	end)
	task.spawn(function()
		local lastWrite = os.clock()
		while true do
			-- (in a pcall, and over a copy of who's due: a write waits, and someone scoring
			-- meanwhile added to the table being walked, which can stop this loop for good)
			local ok, err = pcall(read)
			if not ok then
				log:warn("boards read failed", { err = tostring(err) })
			end
			task.wait(READ_EVERY)
			if os.clock() - lastWrite >= WRITE_EVERY then
				lastWrite = os.clock()
				local due = {}
				for p in dirty do
					table.insert(due, p)
				end
				for _, p in due do
					if p.Parent then
						pcall(write, p)
					end
				end
			end
		end
	end)
	game:BindToClose(function()
		local due = {}
		for p in dirty do
			table.insert(due, p)
		end
		for _, p in due do
			pcall(write, p)
		end
	end)
end

return Records
