--!strict
-- Night/watched  (client)  Skullduggery
--
-- THE MURDERER IS WATCHING YOU (the user, 2026-12-05: "when the murderer is close, it can say the
-- murderer is watching you... But not like exposing or anything like that"). In the dark, when
-- the murderer is near you (services/Night sets your "Watched", 0..1: how near, never who or
-- which way):
--   * THE EYE, top centre (the user: "We'll make like a proper eye"): a bloodshot eye in a dark
--     socket, its lids curved like a real eye's, that snaps open as the murderer nears, its round
--     pupil darting about and widening the nearer they are, blinking now and then. Under it,
--     THE MURDERER IS WATCHING YOU.
--   * THE HEARTBEAT: louder and quicker the nearer they are.
--   * THE EDGES of the screen pulse red with each beat, all round (no side gives them away).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local AudioBus = require(ReplicatedStorage.Shared.util.AudioBus)
local UiFont = require(ReplicatedStorage.Shared.util.UiFont)
local S = require(script.Parent.state)

local Watched = {}

local hidPointer = false -- the mouse pointer hidden while the eye is open

local player = Players.LocalPlayer

-- seconds every blackout opens with the eye and the words, for every guest
local OPENING_WATCH = 3
local HEART = "rbxassetid://176554627" -- "Slow Heartbeat", a 1 s loop (sped up as it nears)
local HEART_VOLUME = 1.4

local SOCKET = Color3.fromHex("#2A0A12")
local LID_EDGE = Color3.fromHex("#6E1424")
local WHITE = Color3.fromHex("#F3E6D8")
local VEIN = Color3.fromHex("#C8283C")
local IRIS = Color3.fromHex("#D4243A")
local IRIS_DEEP = Color3.fromHex("#7A0A18")
local EDGE = Color3.fromHex("#E8394A")

local EYE_W, EYE_H = 156, 84
-- (the eye sits under the tour bar and the Curator's line: Night/hud sets S.below)
local WHITE_W = EYE_W - 16
local IRIS_D = 56
-- pixels the iris darts either way, and up and down (2026-12-07: "not darting around as creepy
-- as the first one": it was 16 and 4, every 0.2-0.65 s)
local DART, DART_Y = 26, 7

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

function Watched.start()
	local gui = make("ScreenGui", {
		Name = "Watched",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ScreenInsets = Enum.ScreenInsets.None,
		DisplayOrder = 12,
	}, player:WaitForChild("PlayerGui"))

	-- THE EDGES: four gradients from each side inward, all pulsing together
	local sides = {}
	for _, spec in
		{
			{ UDim2.fromScale(1, 0.2), UDim2.fromScale(0, 0), 90 },
			{ UDim2.fromScale(1, 0.2), UDim2.fromScale(0, 0.8), -90 },
			{ UDim2.fromScale(0.14, 1), UDim2.fromScale(0, 0), 0 },
			{ UDim2.fromScale(0.14, 1), UDim2.fromScale(0.86, 0), 180 },
		}
	do
		local f = make("Frame", {
			Size = spec[1],
			Position = spec[2],
			BackgroundColor3 = EDGE,
			BorderSizePixel = 0,
			BackgroundTransparency = 1,
		}, gui)
		make("UIGradient", {
			Rotation = spec[3],
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0),
				NumberSequenceKeypoint.new(1, 1),
			}),
		}, f)
		table.insert(sides, f)
	end

	-- THE EYE, ALMOND-SHAPED WITH POINTED CORNERS (the user, 2026-12-07: "can you shape it more
	-- like an eye at the ends... instead of looking like just a oval, can you have like the sharp
	-- ends and it looks like a convincing eye"). Roblox's frames only make rectangles and rounded
	-- ends, so the eye is drawn as one-pixel COLUMNS, each as tall as the eye is at that point:
	-- the lids are curves y = h * (1 - u^2)^POINT (u: 0 in the middle, 1 at a corner), which come
	-- to a fine point at both corners. Layers, each its own columns: the socket (dark, rimmed red),
	-- the white (rimmed by the lids, pink toward the corners, shadowed under the upper lid), the
	-- iris (a circle cut to the white) and the slit pupil (cut the same way). Each column's colours
	-- are a vertical UIGradient, so a rim is exactly its pixels thick at any height. Drawn at the
	-- screen's own pixel size (no UIScale: a scaled one-pixel column leaves seams). No CanvasGroup
	-- (its clipping drops out at lower graphics quality).
	local POINT = 1.35 -- how fine the corners come to a point (1: plain arcs)
	local UPPER = 0.56 -- the upper lid's share of the eye's height (the lower lid is flatter)
	local holder = make("Frame", {
		Name = "Eye",
		Visible = false,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, S.below),
		Size = UDim2.fromOffset(EYE_W, EYE_H),
		BackgroundTransparency = 1,
	}, gui)
	-- the lid curve's height at u (0..1 from the middle to a corner), as a share of the full height
	local function lid(u: number): number
		local k = 1 - u * u
		return if k <= 0 then 0 else k ^ POINT
	end
	-- a layer: a pool of one-pixel columns with their gradients
	type Layer = { cols: { Frame }, grads: { UIGradient }, z: number }
	local function layer(z: number): Layer
		return { cols = {}, grads = {}, z = z }
	end
	local socket, white, iris, pupil = layer(1), layer(2), layer(4), layer(5) -- (veins: 3)
	local function column(l: Layer, i: number): (Frame, UIGradient)
		local f = l.cols[i]
		if f == nil then
			f = make("Frame", {
				BackgroundColor3 = Color3.new(1, 1, 1),
				BorderSizePixel = 0,
				ZIndex = l.z,
			}, holder)
			l.cols[i] = f
			l.grads[i] = make("UIGradient", { Rotation = 90 }, f)
		end
		return f, l.grads[i]
	end
	local function hideFrom(l: Layer, n: number)
		for i = n, #l.cols do
			l.cols[i].Visible = false
		end
	end
	-- a column's colours from the top down: { share, colour } pairs (0..1)
	local function paint(g: UIGradient, keys: { { number } | any })
		local list = {}
		for _, k in keys do
			table.insert(list, ColorSequenceKeypoint.new(math.clamp(k[1], 0, 1), k[2]))
		end
		table.sort(list, function(x, y)
			return x.Time < y.Time
		end)
		list[1] = ColorSequenceKeypoint.new(0, list[1].Value)
		list[#list] = ColorSequenceKeypoint.new(1, list[#list].Value)
		-- (keypoints must rise: nudge any that tie)
		for i = 2, #list - 1 do
			if list[i].Time <= list[i - 1].Time then
				list[i] =
					ColorSequenceKeypoint.new(math.min(list[i - 1].Time + 1e-3, 1), list[i].Value)
			end
		end
		g.Color = ColorSequence.new(list)
	end
	local PINK = Color3.fromHex("#E6B9AE")
	local SHADE = Color3.fromHex("#9C8E86")
	local IRIS_TOP = Color3.fromHex("#FF6A3D")
	-- THE VEINS: red lines running in from both corners toward the iris, each with a fork, ON
	-- TOP of the white and under the iris (the user, 2026-12-07: "those red marks in it... It's what
	-- made it creepy"). In the eye's pixels at scale 1, from its middle line; drawn only inside the
	-- white (an end past the lids is pulled back in).
	type Vein = { f: Frame, x0: number, y0: number, x1: number, y1: number, thick: number }
	local veins: { Vein } = {}
	local rng = Random.new(7)
	local function vein(x0: number, y0: number, x1: number, y1: number, thick: number)
		local f = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = VEIN,
			BorderSizePixel = 0,
			ZIndex = 3,
			Visible = false,
		}, holder)
		make("UICorner", { CornerRadius = UDim.new(1, 0) }, f)
		table.insert(veins, { f = f, x0 = x0, y0 = y0, x1 = x1, y1 = y1, thick = thick })
	end
	for _, side in { -1, 1 } do
		for n = 1, 6 do
			-- from near the corner, in toward the middle, fanning up and down
			local fan = (n - 3.5) / 2.5 -- -1..1
			local x0 = side * (WHITE_W / 2) * rng:NextNumber(0.8, 0.94)
			local y0 = fan * 4
			local len = rng:NextNumber(20, 36)
			local ang = fan * rng:NextNumber(0.35, 0.6) + rng:NextNumber(-0.1, 0.1)
			local x1 = x0 - side * len * math.cos(ang)
			local y1 = y0 + len * math.sin(ang)
			vein(x0, y0, x1, y1, 2)
			-- a fork off its middle
			local at = rng:NextNumber(0.45, 0.65)
			local bx, by = x0 + (x1 - x0) * at, y0 + (y1 - y0) * at
			local bang = ang
				+ (if rng:NextNumber() < 0.5 then -1 else 1) * rng:NextNumber(0.45, 0.8)
			local blen = rng:NextNumber(9, 16)
			vein(bx, by, bx - side * blen * math.cos(bang), by + blen * math.sin(bang), 1)
		end
	end
	local glint = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(9, 9),
		BackgroundColor3 = Color3.new(1, 1, 1),
		ZIndex = 6,
		Visible = false,
	}, holder)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, glint)

	-- the whole eye: `open` 0..1, the iris at (lookX, lookY) px from the middle, the pupil `slit`
	-- px wide, at scale `k`, faded to `alpha`
	local function drawEye(
		open: number,
		lookX: number,
		lookY: number,
		slit: number,
		k: number,
		alpha: number
	)
		local w = math.max(2, math.floor(EYE_W * k + 0.5))
		local h = math.max(2, math.floor(EYE_H * k + 0.5))
		holder.Size = UDim2.fromOffset(w, h)
		local t = 1 - alpha
		local mid = h * UPPER -- the corners' line, from the top
		local half = w / 2
		-- the white's own size inside the socket
		local wHalf = (WHITE_W / 2) * k
		local wUp = (EYE_H - 12) * UPPER * k * math.clamp(open, 0, 1)
		local wDown = (EYE_H - 12) * (1 - UPPER) * k * math.clamp(open, 0, 1)
		local rim = 3 -- the red rim round the socket, px
		local lidRim = math.max(1, math.floor(2.5 * k + 0.5)) -- the lids' line round the white
		local r = IRIS_D / 2 * k
		local cx, cy = half + lookX * k, mid + lookY * k
		local pr = slit * k / 2 -- the pupil's radius
		local nSocket, nWhite, nIris, nPupil = 1, 1, 1, 1
		for x = 0, w - 1 do
			local px = x + 0.5 - half
			-- the socket
			local u = math.abs(px) / half
			local top = mid - mid * lid(u)
			local bottom = mid + (h - mid) * lid(u)
			if bottom - top >= 1 then
				local f, g = column(socket, nSocket)
				nSocket += 1
				f.Visible = true
				f.Position = UDim2.fromOffset(x, math.floor(top))
				f.Size = UDim2.fromOffset(1, math.max(1, math.ceil(bottom - top)))
				f.BackgroundTransparency = t
				local e = rim / math.max(bottom - top, 1)
				paint(g, {
					{ 0, EDGE },
					{ e, EDGE },
					{ e + 0.001, SOCKET },
					{ 1 - e - 0.001, SOCKET },
					{ 1 - e, EDGE },
					{ 1, EDGE },
				})
			end
			-- the white
			local wu = math.abs(px) / wHalf
			if wu < 1 and wUp + wDown >= 1 then
				local wt = mid - wUp * lid(wu)
				local wb = mid + wDown * lid(wu)
				local tall = wb - wt
				if tall >= 1 then
					local f, g = column(white, nWhite)
					nWhite += 1
					f.Visible = true
					f.Position = UDim2.fromOffset(x, math.floor(wt))
					f.Size = UDim2.fromOffset(1, math.max(1, math.ceil(tall)))
					f.BackgroundTransparency = t
					-- pink toward the corners, a lid line top and bottom, the upper lid's shadow
					local body = WHITE:Lerp(PINK, math.clamp((wu - 0.45) / 0.5, 0, 1))
					local e = lidRim / tall
					paint(g, {
						{ 0, LID_EDGE },
						{ e, LID_EDGE },
						{ e + 0.001, SHADE:Lerp(body, 0.35) },
						{ 0.38, body },
						{ 1 - e - 0.001, body },
						{ 1 - e, LID_EDGE },
						{ 1, LID_EDGE },
					})
					-- the iris, cut to the white (inside its lid lines)
					local inTop, inBottom = wt + lidRim, wb - lidRim
					local dx = px - (cx - half)
					if math.abs(dx) < r and inBottom > inTop then
						local chord = math.sqrt(r * r - dx * dx)
						local it, ib = math.max(cy - chord, inTop), math.min(cy + chord, inBottom)
						if ib - it >= 1 then
							local fi, gi = column(iris, nIris)
							nIris += 1
							fi.Visible = true
							fi.Position = UDim2.fromOffset(x, math.floor(it))
							fi.Size = UDim2.fromOffset(1, math.max(1, math.ceil(ib - it)))
							fi.BackgroundTransparency = t
							-- darker toward its rim; orange at its top, deep at its foot
							local edge = math.abs(dx) / r
							local dim = Color3.new(1, 1, 1):Lerp(
								Color3.fromHex("#6A6A6A"),
								math.clamp((edge - 0.7) / 0.3, 0, 1)
							)
							fi.BackgroundColor3 = dim
							local function at(y: number): number
								return (y - it) / math.max(ib - it, 1)
							end
							paint(gi, {
								{
									0,
									IRIS_TOP:Lerp(
										IRIS,
										math.clamp((it - (cy - r)) / (r * 1.1), 0, 1)
									),
								},
								{ at(cy), IRIS },
								{
									1,
									IRIS:Lerp(
										IRIS_DEEP,
										math.clamp((ib - (cy - r)) / (2 * r), 0, 1)
									),
								},
							})
							-- the pupil, a round one cut the same way (a cat's slit until
							-- 2026-12-08: a thin upright bar darting about read as a text
							-- cursor; the user: "I'm seeing a cursor in it... people can just
							-- tell that's AI")
							if math.abs(dx) < pr then
								local pc = math.sqrt(math.max(0, pr * pr - dx * dx))
								local pt, pb = math.max(cy - pc, it), math.min(cy + pc, ib)
								if pb - pt >= 1 then
									local fp, gp = column(pupil, nPupil)
									nPupil += 1
									fp.Visible = true
									fp.Position = UDim2.fromOffset(x, math.floor(pt))
									fp.Size = UDim2.fromOffset(1, math.max(1, math.ceil(pb - pt)))
									fp.BackgroundTransparency = t
									fp.BackgroundColor3 = Color3.new(1, 1, 1)
									paint(
										gp,
										{ { 0, Color3.new(0, 0, 0) }, { 1, Color3.new(0, 0, 0) } }
									)
								end
							end
						end
					end
				end
			end
		end
		hideFrom(socket, nSocket)
		hideFrom(white, nWhite)
		hideFrom(iris, nIris)
		hideFrom(pupil, nPupil)
		-- is a point (px from the eye's middle line) inside the white?
		local function inWhite(x: number, y: number): boolean
			local u = math.abs(x) / wHalf
			if u >= 0.98 then
				return false
			end
			return y > -wUp * lid(u) + lidRim and y < wDown * lid(u) - lidRim
		end
		for _, v in veins do
			local x0, y0, x1, y1 = v.x0 * k, v.y0 * k, v.x1 * k, v.y1 * k
			-- pull either end back inside the white
			for _ = 1, 10 do
				if inWhite(x0, y0) then
					break
				end
				x0, y0 = x0 + (x1 - x0) * 0.15, y0 + (y1 - y0) * 0.15
			end
			for _ = 1, 10 do
				if inWhite(x1, y1) then
					break
				end
				x1, y1 = x1 + (x0 - x1) * 0.15, y1 + (y0 - y1) * 0.15
			end
			local len = math.sqrt((x1 - x0) ^ 2 + (y1 - y0) ^ 2)
			local ok = open > 0.45 and len >= 4 * k and inWhite(x0, y0) and inWhite(x1, y1)
			v.f.Visible = ok
			if ok then
				v.f.Position = UDim2.fromOffset(half + (x0 + x1) / 2, mid + (y0 + y1) / 2)
				v.f.Size = UDim2.fromOffset(len, math.max(1, v.thick * k))
				v.f.Rotation = math.deg(math.atan2(y1 - y0, x1 - x0))
				v.f.BackgroundTransparency = 0.1 + 0.9 * t
			end
		end
		local gx, gy = lookX * k - r * 0.4, lookY * k - r * 0.4
		glint.Visible = open > 0.4 and inWhite(gx, gy)
		glint.Position = UDim2.fromOffset(half + gx, mid + gy)
		glint.Size = UDim2.fromOffset(9 * k, 9 * k)
		glint.BackgroundTransparency = 0.1 + 0.9 * t
	end

	local words = make("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, S.below + EYE_H + 8),
		Size = UDim2.fromOffset(420, 24),
		BackgroundTransparency = 1,
		FontFace = UiFont.TITLE,
		TextSize = 20,
		TextColor3 = EDGE,
		TextStrokeColor3 = Color3.new(0, 0, 0),
		TextStrokeTransparency = 1,
		-- (2026-12-06: "the murderer is watching you doesn't seem to fit... on the prowl"; then
		-- 2026-12-07: "on the prowl... no one understands that. The murderer is hunting"; then the
		-- same day: "instead of murder is hunting have it say watch your back")
		Text = "WATCH YOUR BACK",
		TextTransparency = 1,
	}, gui)

	local heart = make("Sound", {
		Name = "Heartbeat",
		SoundId = HEART,
		Looped = true,
		Volume = 0,
	}, SoundService)
	AudioBus.route(heart, AudioBus.SFX)

	local shown = false
	local open = 0
	local blinkUntil = 0
	local nextBlink = 0
	local nextDart = 0
	local phase = 0
	local alpha = 0
	local look, lookTo = Vector2.zero, Vector2.zero
	local joltAt = -1 -- when it last snapped open (a jolt down and back, never a rescale)
	local drawn = "" -- what was last drawn, so a still eye costs nothing
	-- EVERY BLACKOUT OPENS WITH IT for every guest, near or not (the user, 2026-12-06: "the murderer
	-- is watching you... should say that maybe at the beginning of the night regardless because
	-- it's true"): the same for everyone, so it still gives nothing away
	local darkSince: number? = nil
	-- every column made up front, fully see-through (made on the first dark frame, a few hundred
	-- frames in one go hitched the eye's first moment)
	drawEye(1, 0, 0, 24, S.scale(), 0)
	S.fit(words)
	-- A GHOST'S LINE IN THE DARK (the user, 2026-12-21: ghosts "should not be told watch your
	-- back"; "tell them the murderer is making another killing or something... something funny"):
	-- no eye, no heartbeat, no red edges for a ghost (nothing can hurt them; it reverses
	-- 2026-12-07, when ghosts got the eye too), just this, at the top
	local ghostWords = make("TextLabel", {
		Name = "GhostLine",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, S.below + 8),
		Size = UDim2.fromOffset(620, 30),
		BackgroundTransparency = 1,
		FontFace = UiFont.TITLE,
		TextSize = 26,
		TextColor3 = Color3.new(1, 1, 1),
		TextStrokeColor3 = Color3.new(0, 0, 0),
		TextStrokeTransparency = 1,
		Text = "SHHH... THE MURDERER'S AT WORK. A NEW GHOST FRIEND SOON?",
		TextTransparency = 1,
	}, gui)
	S.fit(ghostWords)
	local ghostShown = 0
	RunService.RenderStepped:Connect(function(dt)
		-- under the tour bar and the Curator's line (Night/hud keeps S.below up to date)
		local size = S.scale()
		words.Position = UDim2.new(0.5, 0, 0, S.below + EYE_H * size + 8)
		local inNight = S.role == "Innocent"
			and not S.out
			and workspace:GetAttribute("NightPhase") == "Night"
		local dark = workspace:GetAttribute("Blackout") == true
		if dark and darkSince == nil then
			darkSince = os.clock()
		elseif not dark then
			darkSince = nil
		end
		local w = player:GetAttribute("Watched")
		local near = if inNight and type(w) == "number" then w else 0
		if inNight and darkSince and os.clock() - darkSince < OPENING_WATCH then
			near = math.max(near, 0.35)
		end
		-- (a ghost: its own line, ghostWords; not the eye)
		local ghost = S.role ~= nil and S.out and workspace:GetAttribute("NightPhase") == "Night"
		ghostShown = math.clamp(
			ghostShown + dt * (if ghost and dark and not S.hushed() then 3 else -3),
			0,
			1
		)
		ghostWords.Position = UDim2.new(0.5, 0, 0, S.below + 8)
		ghostWords.TextTransparency = 1 - ghostShown
		ghostWords.TextStrokeTransparency = 1 - ghostShown
		local on = near > 0 and dark
		-- the eye fades in, and SNAPS open with a jolt
		if on ~= shown then
			shown = on
			local info = TweenInfo.new(if on then 0.12 else 0.5)
			TweenService:Create(words, info, {
				TextTransparency = if on then 0 else 1,
				TextStrokeTransparency = if on then 0.3 else 1,
			}):Play()
			if on then
				-- (no blink the moment it opens: the first-frame blink read as a glitch, the user
				-- 2026-12-07: "it comes in so weird... like it's glitching")
				joltAt = os.clock()
				nextBlink = joltAt + 1.2 + math.random() * 1.5
				nextDart = joltAt + 0.15
			end
		end
		alpha = math.clamp(alpha + dt * (if on then 8 else -2), 0, 1)
		local now = os.clock()
		-- open wider the nearer it is; a blink now and then
		local want = if on then 0.55 + 0.45 * near else 0
		if on and now >= nextBlink then
			nextBlink = now + 1.5 + math.random() * 2.5
			blinkUntil = now + 0.12
		end
		if now < blinkUntil then
			want = 0
		end
		open += (want - open) * math.min(1, dt * 18)
		-- the pupil darts about (looking for them), wider the nearer
		-- (each dart lands far from the last: side to side, searching, now and then a double flick)
		if on and now >= nextDart then
			nextDart = now + if math.random() < 0.25 then 0.08 else 0.14 + math.random() * 0.4
			local side = if lookTo.X > 0 then -1 else 1
			lookTo = Vector2.new(side * math.random(DART // 3, DART), math.random(-DART_Y, DART_Y))
		end
		look += (lookTo - look) * math.min(1, dt * 45)
		-- THE JOLT as it snaps open: the whole eye knocked down a few pixels and settling back
		-- (moved, not rescaled: rescaling a one-pixel-column eye redraws and shimmers every frame)
		local since = now - joltAt
		local jolt = if since < 0.3 then 7 * math.exp(-since * 14) * math.cos(since * 38) else 0
		holder.Position = UDim2.new(0.5, 0, 0, S.below + jolt)
		local pop = 1
		if alpha > 0 then
			local slit = 16 + 14 * near
			local key = string.format(
				"%.2f|%.1f|%.1f|%.1f|%.3f|%.2f",
				open,
				look.X,
				look.Y,
				slit,
				size * pop,
				alpha
			)
			if key ~= drawn then
				drawn = key
				holder.Visible = true
				drawEye(open, look.X, look.Y, slit, size * pop, alpha)
			end
			-- no mouse pointer over the eye while it's open (nothing to click in the dark)
			if not hidPointer then
				hidPointer = true
				UserInputService.MouseIconEnabled = false
			end
		elseif drawn ~= "" then
			drawn = ""
			holder.Visible = false
			if hidPointer then
				hidPointer = false
				UserInputService.MouseIconEnabled = true
			end
		end
		-- the heartbeat, and the edges pulsing with it
		if on and not ghost then
			heart.Volume = HEART_VOLUME * (0.4 + 0.6 * near)
			heart.PlaybackSpeed = 0.9 + near * 0.9
			if not heart.IsPlaying then
				heart:Play()
			end
		elseif heart.IsPlaying then
			heart:Stop()
		end
		local rate = if heart.IsPlaying then heart.PlaybackSpeed else 1
		phase = (phase + dt * rate) % 1
		local beat = math.exp(-phase * 7)
		local strength = if on and not ghost then (0.25 + 0.6 * near) * (0.35 + 0.65 * beat) else 0
		for _, f in sides do
			f.BackgroundTransparency = 1 - strength
		end
	end)
end

return Watched
