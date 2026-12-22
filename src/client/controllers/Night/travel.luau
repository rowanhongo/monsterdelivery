--!strict
-- Night/travel  (client)  Skullduggery
--
-- TO THE NEXT ROOM, BY MAP (the user, 2026-12-06: "going to the next room is still so disorderly,
-- maybe we show the minimap and people's icons moving, then you're in the next room"). The
-- travel-map montage (the line across the map in Raiders of the Lost Ark, and 1930s serials before
-- it): everyone sees where they're going without walking it. services/Night sends "travel" with the
-- way (where the group is, each doorway, the group's place in the next room) and who is going:
--   * the museum's map opens over the screen with NEXT STOP and the room's name; the room is
--     outlined in gold
--   * a gold dotted line grows along the way, the Curator's face leading and everyone's icon (a
--     headshot in a ring of their bone colour; yours marked YOU) following in a queue
--   * they gather at the room, the room lights up, the screen fades to black (the server moves
--     everyone in meanwhile) and back
--   (THE CLUE was shown here, on the walk out of every other room, 2026-12-16 to 12-21; it is
--   the clue wheel's now, in the vote: Night/clue)
-- Also THE BLINK ("blink"): a quick fade to black and back, while the server stands everyone in the
-- ring for the vote.
-- The map's picture and framing are the old corner map's (controllers/Minimap, no longer started:
-- MuseumLayout.MapImage).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.config.Night)
local Maps = require(ReplicatedStorage.Shared.config.Maps)
local TourMapArt = require(script.Parent.Parent.Parent.ui.TourMapArt)
local UiFont = require(ReplicatedStorage.Shared.util.UiFont)
local UiSound = require(ReplicatedStorage.Shared.util.UiSound)
local Paper = require(script.Parent.paper)
local S = require(script.Parent.state)

local Travel = {}

local player = Players.LocalPlayer

local GUEST_PX = 30 -- a guest's icon on the map (yours a little bigger)
local LEAD_PX = 42 -- the Curator's
local DOT_EVERY = 13 -- px between the dots of the line
local MAP_SHARE = 0.84 -- the most of the screen the map takes
-- room left under the map for the Curator's words (Night/hud puts them there while the map is up),
-- px at scale 1
local CURATOR_ROOM = 96

local function make(class: string, props: { [string]: any }, parent: Instance?): any
	local o = Instance.new(class)
	for k, v in props do
		(o :: any)[k] = v
	end
	if parent then
		o.Parent = parent
	end
	return o
end

local function colourOf(name: any): Color3
	for _, c in Config.BoneColours do
		if c.name == name then
			return Color3.fromHex(c.hex)
		end
	end
	return S.BONE
end

local function round(o: GuiObject, radius: UDim?)
	make("UICorner", { CornerRadius = radius or UDim.new(0.5, 0) }, o)
end

-- headshots, fetched once per player
local headshots: { [number]: string } = {}
local function headshot(userId: number, apply: (string) -> ())
	if userId <= 0 then
		return
	end
	if headshots[userId] then
		apply(headshots[userId])
		return
	end
	task.spawn(function()
		local ok, image = pcall(function()
			return Players:GetUserThumbnailAsync(
				userId,
				Enum.ThumbnailType.HeadShot,
				Enum.ThumbnailSize.Size60x60
			)
		end)
		if ok and type(image) == "string" then
			headshots[userId] = image
			apply(image)
		end
	end)
end

-- the Curator's face for the map: the stork, posed in a little window (a gold disc with a C if
-- its model isn't out yet). Returns the icon and a function that puts the stork away again.
local function curatorFace(parent: Instance): (GuiObject, () -> ())
	local disc = make("Frame", {
		Name = "Curator",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(LEAD_PX, LEAD_PX),
		BackgroundColor3 = Paper.NEWS,
		ZIndex = 30,
	}, parent)
	round(disc)
	make("UIStroke", { Color = Paper.INK, Thickness = 3 }, disc)
	local ok, StorkRig = pcall(require, ReplicatedStorage.Shared.util.StorkRig)
	if ok and ReplicatedStorage:FindFirstChild("StorkAssets") then
		local made, rig = pcall(StorkRig.new, "StorkBoss")
		if made and rig then
			local view = make("ViewportFrame", {
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = Paper.NEWS,
				BackgroundTransparency = 0,
				Ambient = Color3.fromRGB(205, 200, 195),
				LightColor = Color3.new(1, 1, 1),
				LightDirection = Vector3.new(-0.3, -1, 0.6),
				ZIndex = 31,
			}, disc)
			round(view)
			-- facing -Z (StorkRig: moveTo takes the way it faces), its head framed from the front
			rig:moveTo(CFrame.new())
			rig.Model.Parent = view
			local box, size = rig.Model:GetBoundingBox()
			local head = box.Position + Vector3.new(0, size.Y * 0.32, 0)
			local cam = Instance.new("Camera")
			cam.FieldOfView = 30
			cam.CFrame = CFrame.lookAt(head + Vector3.new(0, size.Y * 0.05, -size.Y * 1.05), head)
			cam.Parent = view
			view.CurrentCamera = cam
			return disc, function()
				rig:destroy()
			end
		end
	end
	make("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		FontFace = UiFont.TITLE,
		Text = "C",
		TextSize = 24,
		TextColor3 = S.GOLD,
		ZIndex = 31,
	}, disc)
	return disc, function() end
end

-- a guest's icon: their headshot (a bot: its bone colour and initial) in a ring of their colour
local function guestIcon(parent: Instance, g: any): GuiObject
	local mine = g.who == player.Character
	local px = if mine then GUEST_PX + 6 else GUEST_PX
	local colour = colourOf(g.colour)
	local disc = make("ImageLabel", {
		Name = "Guest",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(px, px),
		BackgroundColor3 = colour,
		Image = "",
		ZIndex = if mine then 28 else 25,
	}, parent)
	round(disc)
	make(
		"UIStroke",
		{ Color = if mine then S.GOLD else colour, Thickness = if mine then 3 else 2.5 },
		disc
	)
	local letter = make("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		FontFace = UiFont.TITLE,
		Text = string.upper(string.sub(tostring(g.name or "?"), 1, 1)),
		TextSize = math.floor(px * 0.55),
		TextColor3 = S.INK,
		ZIndex = disc.ZIndex + 1,
	}, disc)
	headshot(tonumber(g.user) or 0, function(image)
		if disc.Parent then
			disc.Image = image
			letter.Visible = false
		end
	end)
	if mine then
		local tag = make("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 1, 2),
			Size = UDim2.fromOffset(40, 16),
			BackgroundColor3 = S.GOLD,
			FontFace = UiFont.TITLE,
			Text = "YOU",
			TextSize = 13,
			TextColor3 = S.INK,
			ZIndex = 29,
		}, disc)
		round(tag, UDim.new(0, 5))
	end
	return disc
end

-- a polyline in map px: where `s` px along it is
local function along(pts: { Vector2 }, lens: { number }, s: number): Vector2
	for i = 2, #pts do
		local len = lens[i]
		if s <= len or i == #pts then
			return if len > 0 then pts[i - 1]:Lerp(pts[i], math.clamp(s / len, 0, 1)) else pts[i]
		end
		s -= len
	end
	return pts[#pts]
end

local function ease(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

function Travel.start()
	local gui = make("ScreenGui", {
		Name = "TourTravel",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ScreenInsets = Enum.ScreenInsets.None,
		DisplayOrder = 60,
	}, player:WaitForChild("PlayerGui"))
	local black = make("Frame", {
		Name = "Black",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 100,
	}, gui)

	local function fade(to: number, seconds: number)
		TweenService:Create(black, TweenInfo.new(seconds, Enum.EasingStyle.Sine), {
			BackgroundTransparency = to,
		}):Play()
	end

	-- THE BLINK before the ring
	local function blink(seconds: number)
		fade(0, seconds * 0.3)
		task.delay(seconds * 0.5, function()
			fade(1, seconds * 0.5)
		end)
	end

	-- THE JOURNEY
	local stamp = 0
	local function journey(data: any)
		stamp += 1
		local mine = stamp
		local T = Config.Travel
		local start = if type(data.startAt) == "number" then data.startAt else S.now()
		-- tonight's map (config/Maps): its picture, or one drawn from its plan (ui/TourMapArt)
		local map = Maps.current()
		local Layout = map.layout
		local cx, cz, spanX, spanZ = Maps.frame(map)
		local imgSize = map.imageSize or { 1024, 1024 }
		local imgW, imgH = imgSize[1], imgSize[2]
		local screen = gui.AbsoluteSize
		local fitScale = math.min(
			screen.X * MAP_SHARE / spanX,
			(screen.Y * MAP_SHARE - (70 + CURATOR_ROOM) * S.scale()) / spanZ
		)
		local W, H = spanX * fitScale, spanZ * fitScale
		local o = Layout.Origin
		local function onMap(p: Vector3): Vector2
			return Vector2.new(
				(0.5 + (p.X - o.X - cx) / spanX) * W,
				(0.5 + (p.Z - o.Z - cz) / spanZ) * H
			)
		end

		local layer = make("Frame", {
			Name = "Journey",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
		}, gui)
		local dim = make("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = S.INK,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ZIndex = 1,
		}, layer)
		-- THE MAP'S WINDOW: a cream print's border round it (the case file's look, Night/paper)
		local mapY = (30 - CURATOR_ROOM / 2) * S.scale()
		local window = make("Frame", {
			Name = "MapWindow",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, mapY),
			Size = UDim2.fromOffset(W, H),
			BackgroundColor3 = S.INK,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ClipsDescendants = true,
			ZIndex = 2,
		}, layer)
		local rim =
			make("UIStroke", { Color = Paper.PAPER, Thickness = 6, Transparency = 1 }, window)
		local grow = make("UIScale", { Scale = 0.94 }, window)
		local panel = make("ImageLabel", {
			Name = "Map",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(W, H),
			BackgroundColor3 = S.INK,
			Image = map.image or "",
			ImageRectSize = Vector2.new(imgW, imgH),
			ScaleType = Enum.ScaleType.Stretch,
			ImageTransparency = 1,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ZIndex = 2,
		}, window)
		if map.image == nil then
			TourMapArt.draw(panel, map, function(x: number, z: number): Vector2
				return onMap(Vector3.new(x, 0, z))
			end, true)
		end
		-- a heading over the map: a kicker and a name in ransom letters
		local function headingOver(kick: string, name: string): (Frame, TextLabel, any)
			local h = make("Frame", {
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 0.5, mapY - H / 2 - 8),
				Size = UDim2.fromOffset(W, 60),
				BackgroundTransparency = 1,
				ZIndex = 3,
			}, layer)
			local k = make("TextLabel", {
				Size = UDim2.new(1, 0, 0, 18),
				BackgroundTransparency = 1,
				FontFace = Paper.LABEL,
				Text = kick,
				TextSize = 18,
				TextColor3 = Paper.PAPER,
				TextTransparency = 1,
				ZIndex = 3,
			}, h)
			local r = Paper.ransom(h, 38, {
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, 20),
				Visible = false,
			})
			r.set(name)
			S.fit(h)
			return h, k, r
		end
		-- NEXT STOP and the room's name
		local nextHead, kicker, title = headingOver("NEXT STOP", tostring(data.label or ""))
		-- the room, outlined on the map
		local roomBox: Frame? = nil
		for _, r in Layout.Rooms do
			if r.name == data.to then
				local b, sc = r.box, Layout.Scale
				local x0 = Vector3.new(o.X + b[1] * sc, 0, o.Z + b[2] * sc)
				local x1 = Vector3.new(o.X + (b[1] + b[3]) * sc, 0, o.Z + (b[2] + b[4]) * sc)
				local a, z = onMap(x0), onMap(x1)
				roomBox = make("Frame", {
					Name = "Room",
					Position = UDim2.fromOffset(a.X, a.Y),
					Size = UDim2.fromOffset(z.X - a.X, z.Y - a.Y),
					BackgroundColor3 = S.GOLD,
					BackgroundTransparency = 1,
					ZIndex = 4,
				}, panel)
				round(roomBox :: Frame, UDim.new(0, 6))
				make("UIStroke", { Color = S.GOLD, Thickness = 3, Transparency = 1 }, roomBox)
			end
		end
		-- the way, in map px
		local pts: { Vector2 } = {}
		for _, p in data.points or {} do
			if typeof(p) == "Vector3" then
				table.insert(pts, onMap(p))
			end
		end
		if #pts == 0 then
			pts = { Vector2.new(W / 2, H / 2) }
		end
		if #pts == 1 then
			table.insert(pts, pts[1])
		end
		local lens = { 0 }
		local L = 0
		for i = 2, #pts do
			lens[i] = (pts[i] - pts[i - 1]).Magnitude
			L += lens[i]
		end
		local dots: { { at: number, ui: Frame } } = {}
		local s = DOT_EVERY / 2
		while s < L do
			local p = along(pts, lens, s)
			local d = make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(p.X, p.Y),
				Size = UDim2.fromOffset(6, 6),
				BackgroundColor3 = S.GOLD,
				Visible = false,
				ZIndex = 10,
			}, panel)
			round(d)
			make("UIStroke", { Color = S.INK, Thickness = 1 }, d)
			table.insert(dots, { at = s, ui = d })
			s += DOT_EVERY
		end
		-- the icons: the Curator leading, everyone following in a queue
		local lead, putAway = curatorFace(panel)
		local guests: { GuiObject } = {}
		for _, g in data.guests or {} do
			table.insert(guests, guestIcon(panel, g))
		end
		local gap = GUEST_PX * 0.8
		local n = #guests
		-- where each ends: the Curator at the room's side of the group, the guests in a little
		-- cluster round the end
		local inDir = if #pts >= 2 and (pts[#pts] - pts[#pts - 1]).Magnitude > 1
			then (pts[#pts] - pts[#pts - 1]).Unit
			else Vector2.new(0, -1)
		local ends: { Vector2 } = {}
		for k = 1, n do
			local a = (k - 1) / math.max(n, 1) * 2 * math.pi
			local r = GUEST_PX * (if n <= 6 then 0.75 else 1.05)
			ends[k] = Vector2.new(math.cos(a), math.sin(a)) * r
		end
		local leadEnd = inDir * (GUEST_PX * 1.4)
		local total = L + n * gap

		UiSound.play(UiSound.SWITCH, 1.1)
		local conn: RBXScriptConnection
		local arrived = false
		local closing = false
		conn = RunService.RenderStepped:Connect(function()
			if mine ~= stamp then
				conn:Disconnect()
				putAway()
				layer:Destroy()
				return
			end
			local t = S.now() - start
			-- the map opens
			local open = ease(t / T.open)
			dim.BackgroundTransparency = 1 - 0.9 * open
			panel.ImageTransparency = 1 - open
			panel.BackgroundTransparency = 1 - open
			rim.Transparency = 1 - open
			grow.Scale = 0.94 + 0.06 * open
			window.Size = UDim2.fromOffset(W, H)
			nextHead.Position = UDim2.new(0.5, 0, 0.5, mapY - H / 2 * grow.Scale - 8)
			kicker.TextTransparency = 1 - open
			title.frame.Visible = open > 0.15
			-- the queue moves
			local f = ease((t - T.open) / T.move)
			local head = total * f
			local function at(sAlong: number, endOff: Vector2): Vector2
				local p = along(pts, lens, math.clamp(sAlong, 0, L))
				-- once there, each settles into its own place round the end
				local settle = math.clamp((sAlong - (L - gap)) / gap, 0, 1)
				return p + endOff * settle
			end
			local lp = at(head, leadEnd)
			lead.Position = UDim2.fromOffset(lp.X, lp.Y)
			local going = t >= T.open
			lead.Visible = going
			for k, icon in guests do
				local gp = at(head - k * gap, ends[k])
				icon.Position = UDim2.fromOffset(gp.X, gp.Y)
				icon.Visible = going
			end
			for _, d in dots do
				d.ui.Visible = d.at <= math.min(head, L)
			end
			-- there: the room lights up
			if not arrived and t >= T.open + T.move then
				arrived = true
				if roomBox then
					local stroke = roomBox:FindFirstChildOfClass("UIStroke")
					if stroke then
						stroke.Transparency = 0
					end
					roomBox.BackgroundTransparency = 0.6
					TweenService:Create(roomBox, TweenInfo.new(T.arrive, Enum.EasingStyle.Sine), {
						BackgroundTransparency = 0.82,
					}):Play()
				end
				kicker.Text = "HERE WE ARE"
			end
			if roomBox and not arrived then
				-- the room glows faintly the whole way, so you know where you're headed
				local stroke = roomBox:FindFirstChildOfClass("UIStroke")
				local pulse = 0.5 + 0.5 * math.sin(t * 6)
				if stroke then
					stroke.Transparency = 1 - open * (0.45 + 0.4 * pulse)
				end
			end
			-- to black (everyone is moved in), then back
			local out = T.open + T.move + T.arrive
			if not closing and t >= out then
				closing = true
				fade(0, T.fadeOut)
				task.delay(T.fadeOut + T.black * 0.5, function()
					if mine == stamp then
						layer.Visible = false
					end
				end)
				task.delay(T.fadeOut + T.black, function()
					fade(1, T.fadeIn)
					task.delay(T.fadeIn, function()
						if mine == stamp then
							stamp += 1
						end
					end)
				end)
			end
		end)
	end

	S.changed:Connect(function(what: string, kind: any, data: any)
		if what == "event" and type(data) == "table" then
			-- (only for those on the tour: the living and its ghosts)
			if S.role == nil then
				return
			end
			if kind == "travel" then
				journey(data)
			elseif kind == "blink" then
				blink(tonumber(data.seconds) or 0.6)
			end
		elseif what == "reset" then
			stamp += 1
			black.BackgroundTransparency = 1
		end
	end)
end

return Travel
