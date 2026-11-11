--!strict
-- Crate  (client controller)  GREYBOX (D50, D51, D52)
--
-- OWNS: This player's side of the Crank Crate:
--   * the stork (CrateIncoming), drawn only for this player: it comes out of the sky portal,
--     arcs down to its lowest point just above the pod, lets the crate go in front of the
--     player, barrel-rolls and climbs back into the portal;
--   * while the crate is ready: above it, a timer and a bar in rarity bands with a marker (what
--     you'd get right now); tap C (or the TAP button on touch) to wind; it opens when the
--     timer ends or it bursts;
--   * the rates panel (D63, D64): while you stand near your crate, the crate's
--     name, each rarity's band on the bar and every baby inside it. Shown on EVERY crate,
--     free or not, so boosted odds can slot in later (Roblox paid random items policy);
--   * the result banner (CrateOpened).
--   The server decides everything; this only sends taps and draws.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.config.Crate)
local CrateLineup = require(ReplicatedStorage.Shared.util.CrateLineup)
local Net = require(ReplicatedStorage.Shared.net)
local Palette = require(ReplicatedStorage.Shared.config.Palette)
local StorkRig = require(ReplicatedStorage.Shared.util.StorkRig)

local player = Players.LocalPlayer
local C = Palette.Core
local STORK_HEIGHT = 2.6 -- the stork's feet sit this far above the crate it carries
local SWOOP = 140 -- how far before and after the drop point the arc runs level-ish
local OUT_SECONDS = 2.6 -- drop point back into the portal
local ROLL_SECONDS = 0.7 -- the barrel roll right after letting go
local FADE = 0.35
local BAR_W = 220
local RATES_RANGE = 22 -- studs: the rates card and tap bar show only this close to your crate
local MIN_SHOWN = 0.07 -- no band is DRAWN thinner than this share of the bar, so Mythic reads

-- Where each band is drawn. The rules use the crate's real widths (its own rolled Zones, D66);
-- the bar stretches thin bands up to MIN_SHOWN and shrinks the rest to fit, and the marker is
-- mapped band by band so it is always inside the band it is really in.
local zones: { { From: number, Rarity: string } } = Config.Zones
local drawn: { { From: number, To: number, Start: number, Width: number } } = {}
local function layoutBands()
	drawn = {}
	local total = 0
	for i, z in zones do
		local to = if zones[i + 1] then zones[i + 1].From else 1
		local w = math.max(to - z.From, MIN_SHOWN)
		drawn[i] = { From = z.From, To = to, Start = 0, Width = w }
		total += w
	end
	local at = 0
	for _, d in drawn do
		d.Width /= total
		d.Start = at
		at += d.Width
	end
end
layoutBands()

local function onBar(luck: number): number
	for _, d in drawn do
		if luck < d.To or d == drawn[#drawn] then
			local t = math.clamp((luck - d.From) / (d.To - d.From), 0, 1)
			return d.Start + t * d.Width
		end
	end
	return 1
end

local Crate = {}

local LIDS = { C.StampRed, C.PostboxTeal, C.Butter } -- same order as the server's crate lids
local rates: Frame
local ratesTitle: TextLabel
local ratesSwatch: Frame
local ratesRows: { [string]: { Range: TextLabel, Names: TextLabel } } = {}
local bar: Frame

local gui: ScreenGui
local controls: Frame
local banner: TextLabel
local board: BillboardGui
local timerLabel: TextLabel
local zoneLabel: TextLabel
local marker: Frame
local strainFill: Frame
local shownLuck, shownStrain = 0, 0 -- eased toward the server values every frame

local function corner(p: Instance, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = p
end

local function stroke(p: Instance)
	local s = Instance.new("UIStroke")
	s.Color = C.InkPlum
	s.Thickness = 3
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = p
end

local function label(parent: Instance, text: string, color: Color3): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.Text = text
	t.TextColor3 = color
	t.TextStrokeTransparency = 0
	t.TextStrokeColor3 = C.InkPlum
	t.Parent = parent
	return t
end

local function button(parent: Instance, text: string, color: Color3): TextButton
	local b = Instance.new("TextButton")
	b.Text = text
	b.Font = Enum.Font.FredokaOne
	b.TextScaled = true
	b.TextColor3 = C.InkPlum
	b.BackgroundColor3 = color
	b.AutoButtonColor = true
	corner(b, 16)
	stroke(b)
	b.Parent = parent
	return b
end

local function tap()
	if player:GetAttribute("CrateState") == "ready" then
		Net.fire("CrateTap")
	end
end

local function build()
	gui = Instance.new("ScreenGui")
	gui.Name = "Crate"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.Parent = player:WaitForChild("PlayerGui")

	-- TAP button (touch) or the C hint (keyboard) while the crate is ready
	controls = Instance.new("Frame")
	controls.BackgroundTransparency = 1
	controls.AnchorPoint = Vector2.new(0.5, 1)
	controls.Position = UDim2.new(0.5, 0, 1, -28) -- bottom centre, clear of the stick and jump
	controls.Size = UDim2.fromOffset(300, 120)
	controls.Visible = false
	controls.Parent = gui
	if UserInputService.TouchEnabled then
		local tb = button(controls, "TAP!", C.Butter)
		tb.AnchorPoint = Vector2.new(0.5, 1)
		tb.Position = UDim2.fromScale(0.5, 1)
		tb.Size = UDim2.fromOffset(104, 104)
		local round = tb:FindFirstChildOfClass("UICorner") :: UICorner
		round.CornerRadius = UDim.new(0.5, 0) -- a circle
		tb.Activated:Connect(tap)
	else
		local hint = label(controls, "Tap C to wind", C.CreamPaper)
		hint.AnchorPoint = Vector2.new(0.5, 1)
		hint.Position = UDim2.fromScale(0.5, 1)
		hint.Size = UDim2.fromOffset(300, 30)
	end

	-- the rates panel: cream card, plum outline, one row per rarity from the top band down
	rates = Instance.new("Frame")
	rates.Name = "Rates"
	rates.AnchorPoint = Vector2.new(1, 0.5)
	rates.Position = UDim2.new(1, -24, 0.45, 0) -- right side: the Tips counter is on the left
	rates.Size = UDim2.fromOffset(300, 64 + #Config.Zones * 50 + 34)
	rates.BackgroundColor3 = C.CreamPaper
	rates.Visible = false
	corner(rates, 18)
	stroke(rates)
	rates.Parent = gui
	ratesSwatch = Instance.new("Frame")
	ratesSwatch.Position = UDim2.fromOffset(16, 14)
	ratesSwatch.Size = UDim2.fromOffset(34, 34)
	corner(ratesSwatch, 8)
	stroke(ratesSwatch)
	ratesSwatch.Parent = rates
	ratesTitle = label(rates, "", C.InkPlum)
	ratesTitle.TextStrokeTransparency = 1
	ratesTitle.Position = UDim2.fromOffset(60, 12)
	ratesTitle.Size = UDim2.new(1, -76, 0, 38)
	ratesTitle.TextXAlignment = Enum.TextXAlignment.Left
	for i = #Config.Zones, 1, -1 do
		local z = Config.Zones[i]
		local row = Instance.new("Frame")
		row.BackgroundColor3 = C.PaperShade
		row.Position = UDim2.fromOffset(12, 60 + (#Config.Zones - i) * 50)
		row.Size = UDim2.new(1, -24, 0, 44)
		corner(row, 12)
		row.Parent = rates
		local pill = Instance.new("TextLabel")
		pill.BackgroundColor3 = (Palette.Rarity :: any)[z.Rarity]
		pill.Position = UDim2.fromOffset(6, 6)
		pill.Size = UDim2.fromOffset(98, 32)
		pill.Font = Enum.Font.FredokaOne
		pill.TextScaled = true
		pill.Text = z.Rarity
		pill.TextColor3 = C.InkPlum
		corner(pill, 10)
		stroke(pill)
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 6), UDim.new(0, 6)
		pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 4), UDim.new(0, 4)
		pad.Parent = pill
		pill.Parent = row
		local range = label(row, "", C.InkPlum)
		range.TextStrokeTransparency = 1
		range.Position = UDim2.fromOffset(112, 3)
		range.Size = UDim2.new(1, -118, 0, 20)
		range.TextXAlignment = Enum.TextXAlignment.Left
		local names = label(row, "", C.MutedPlum)
		names.TextStrokeTransparency = 1
		names.Font = Enum.Font.GothamMedium
		names.Position = UDim2.fromOffset(112, 23)
		names.Size = UDim2.new(1, -118, 0, 17)
		names.TextXAlignment = Enum.TextXAlignment.Left
		ratesRows[z.Rarity] = { Range = range, Names = names }
	end
	local foot = label(rates, "Your band on the bar = your rarity", C.MutedPlum)
	foot.TextStrokeTransparency = 1
	foot.Position = UDim2.new(0, 16, 1, -30)
	foot.Size = UDim2.new(1, -32, 0, 20)

	banner = label(gui, "", C.CreamPaper)
	banner.AnchorPoint = Vector2.new(0.5, 0.5)
	banner.Position = UDim2.fromScale(0.5, 0.25)
	banner.Size = UDim2.fromOffset(560, 64)
	banner.Visible = false

	-- above the crate: timer, then the banded bar with its marker, then the band's name
	board = Instance.new("BillboardGui")
	board.Name = "CrateTimer"
	board.Size = UDim2.fromOffset(BAR_W + 20, 118)
	board.StudsOffset = Vector3.new(0, 8.5, 0) -- clear of the player's head from behind
	board.AlwaysOnTop = true
	board.LightInfluence = 0
	board.Enabled = false
	board.ResetOnSpawn = false
	board.Parent = gui.Parent -- a BillboardGui inside a ScreenGui never draws
	timerLabel = label(board, "", C.CreamPaper)
	timerLabel.Size = UDim2.new(1, 0, 0, 40)
	bar = Instance.new("Frame")
	bar.Position = UDim2.fromOffset(10, 46)
	bar.Size = UDim2.fromOffset(BAR_W, 22)
	bar.BackgroundColor3 = C.InkPlum
	corner(bar, 6)
	stroke(bar)
	bar.ClipsDescendants = true
	bar.Parent = board
	marker = Instance.new("Frame")
	marker.AnchorPoint = Vector2.new(0.5, 0.5)
	marker.Position = UDim2.fromOffset(10, 57)
	marker.Size = UDim2.fromOffset(8, 34)
	marker.BackgroundColor3 = C.CreamPaper
	corner(marker, 4)
	stroke(marker)
	marker.Parent = board
	-- strain: a red bar under the bands that fills as you tap too fast; full = burst
	local strainBar = Instance.new("Frame")
	strainBar.Position = UDim2.fromOffset(10, 72)
	strainBar.Size = UDim2.fromOffset(BAR_W, 8)
	strainBar.BackgroundColor3 = C.CreamPaper
	corner(strainBar, 4)
	stroke(strainBar)
	strainBar.Parent = board
	strainFill = Instance.new("Frame")
	strainFill.BackgroundColor3 = C.StampRed
	strainFill.BorderSizePixel = 0
	strainFill.Size = UDim2.fromScale(0, 1)
	corner(strainFill, 4)
	strainFill.Parent = strainBar
	zoneLabel = label(board, "", C.CreamPaper)
	zoneLabel.Position = UDim2.fromOffset(0, 84)
	zoneLabel.Size = UDim2.new(1, 0, 0, 30)
end

local shownAt = 0
local function show(result: any)
	if typeof(result) ~= "table" then
		return
	end
	local text, colour
	if result.Message then
		text, colour = tostring(result.Message), C.CreamPaper
	elseif result.Burst then
		text, colour =
			"BURST! " .. tostring(result.Rarity) .. " " .. tostring(result.Name), C.StampRed
	else
		local v = if result.Variant then result.Variant .. " " else ""
		text = tostring(result.Rarity) .. "! " .. v .. tostring(result.Name)
		colour = (Palette.Rarity :: any)[result.Rarity] or C.CreamPaper
	end
	banner.Text = text
	banner.TextColor3 = colour
	banner.Visible = true
	shownAt = os.clock()
	local mine = shownAt
	task.delay(2.8, function()
		if shownAt == mine then
			banner.Visible = false
		end
	end)
end

local function fade(model: Model, from: number, to: number, seconds: number)
	local parts = {}
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			table.insert(parts, p)
		end
	end
	local t = 0
	while t < seconds do
		t += RunService.RenderStepped:Wait()
		local v = from + (to - from) * math.min(1, t / seconds)
		for _, p in parts do
			p.LocalTransparencyModifier = v
		end
	end
end

local function bezier(a: Vector3, b: Vector3, c: Vector3, t: number): (Vector3, Vector3)
	local p = a * (1 - t) ^ 2 + b * 2 * (1 - t) * t + c * t * t
	local d = (b - a) * 2 * (1 - t) + (c - b) * 2 * t
	return p, d
end

-- the stork's body faces along the path, banked by `roll` radians
local function pose(rig: StorkRig.Rig, at: Vector3, dir: Vector3, roll: number)
	local look = if dir.Magnitude > 1e-3 then dir.Unit else Vector3.new(0, 0, -1)
	rig:moveTo(CFrame.lookAt(at, at + look) * CFrame.Angles(0, 0, roll))
end

-- Out of the portal, a swooping arc that bottoms out just above the drop point, let go, a
-- barrel roll, and a climb back into the portal.
local function flyIn(drop: any, lid: any, seconds: any)
	if typeof(drop) ~= "Vector3" or typeof(lid) ~= "Color3" or typeof(seconds) ~= "number" then
		return
	end
	local portal = workspace:FindFirstChild("SkyPortal")
	local gate = if portal and portal:IsA("BasePart")
		then portal.Position
		else drop + Vector3.new(0, 250, 200)
	local low = drop + Vector3.new(0, STORK_HEIGHT, 0)
	-- level-ish run across the pod: come in from the portal's side, leave the other way
	local across = (low - gate) * Vector3.new(1, 0, 1)
	across = if across.Magnitude > 1 then across.Unit else Vector3.new(0, 0, -1)
	local inCtrl = low - across * SWOOP
	local outCtrl = low + across * SWOOP + Vector3.new(0, SWOOP * 0.4, 0)

	local rig = StorkRig.new("StorkBase")
	rig:play("Fly")
	local box = Instance.new("Part")
	box.Name = "CarriedCrate"
	box.Size = Vector3.new(5, 5, 5)
	box.Color = C.ParcelKraft
	box.Material = Enum.Material.SmoothPlastic
	box.Anchored, box.CanCollide, box.CanQuery, box.CastShadow = true, false, false, false
	local top = box:Clone()
	top.Size = Vector3.new(5.4, 0.4, 5.4)
	top.Color = lid
	box.Parent, top.Parent = workspace, workspace

	pose(rig, gate, inCtrl - gate, 0)
	task.spawn(fade, rig.Model, 1, 0, FADE)
	local t = 0
	while t < seconds do
		t += RunService.RenderStepped:Wait()
		local s = math.min(1, t / seconds)
		local u = 1 - (1 - s) ^ 2 -- fast out of the portal, slowing into the drop
		local at, dir = bezier(gate, inCtrl, low, u)
		pose(rig, at, dir, 0)
		local under = at - Vector3.new(0, STORK_HEIGHT + 2.5, 0)
		box.CFrame = CFrame.new(under)
		top.CFrame = CFrame.new(under + Vector3.new(0, 2.7, 0))
	end
	box:Destroy() -- the server's crate takes over from here and falls
	top:Destroy()
	t = 0
	local faded = false
	while t < OUT_SECONDS do
		t += RunService.RenderStepped:Wait()
		local s = math.min(1, t / OUT_SECONDS)
		local u = s * s -- picks up speed on the climb
		local at, dir = bezier(low, outCtrl, gate, u)
		local r = math.min(1, t / ROLL_SECONDS)
		local roll = (r * r * (3 - 2 * r)) * math.pi * 2
		pose(rig, at, dir, roll)
		if not faded and t > OUT_SECONDS - FADE then
			faded = true
			task.spawn(fade, rig.Model, 0, 1, FADE)
		end
	end
	rig:destroy()
end

-- Jack-in-the-box pop: a coil shoots up out of the lid with the baby on top, overshoots,
-- bobs, then fades. Everyone near sees it (D66).
local function popOut(at: any, rarity: any)
	if typeof(at) ~= "Vector3" or type(rarity) ~= "string" then
		return
	end
	local colour = (Palette.Rarity :: any)[rarity] or C.CreamPaper
	local folder = Instance.new("Folder")
	folder.Name = "CratePop"
	local function part(shape: Enum.PartType, size: Vector3, col: Color3): Part
		local p = Instance.new("Part")
		p.Shape = shape
		p.Size = size
		p.Color = col
		p.Material = Enum.Material.SmoothPlastic
		p.Anchored, p.CanCollide, p.CanQuery, p.CastShadow = true, false, false, false
		p.Parent = folder
		return p
	end
	local coil = part(Enum.PartType.Cylinder, Vector3.new(0.1, 1.2, 1.2), C.Butter)
	local baby = part(Enum.PartType.Ball, Vector3.one * 2.6, colour)
	folder.Parent = workspace
	local up = CFrame.Angles(0, 0, math.pi / 2)
	local t = 0
	local life = 1.6
	while t < life do
		t += RunService.RenderStepped:Wait()
		-- spring curve: shoot past 5 studs, settle back to it with a damped bob
		local h = 5 * (1 - math.exp(-t * 7) * math.cos(t * 16))
		coil.Size = Vector3.new(math.max(h, 0.1), 1.2, 1.2)
		coil.CFrame = CFrame.new(at + Vector3.new(0, h / 2, 0)) * up
		baby.CFrame = CFrame.new(at + Vector3.new(0, h + 1.3, 0))
		if t > life - 0.4 then
			local f = (t - (life - 0.4)) / 0.4
			coil.Transparency, baby.Transparency = f, f
		end
	end
	folder:Destroy()
end

local function stationPrompts(enabled: boolean)
	local pods = workspace:FindFirstChild("Pods")
	if pods == nil then
		return
	end
	for _, d in pods:GetDescendants() do
		if d:IsA("ProximityPrompt") and d.ObjectText == "Stork Drop" then
			d.Enabled = enabled
		end
	end
end

local function myCrate(): BasePart?
	local pods = workspace:FindFirstChild("Pods")
	local pod = pods and pods:FindFirstChild("Pod" .. tostring(player:GetAttribute("Pod")))
	local crate = pod and pod:FindFirstChild("Crate")
	return crate and crate:FindFirstChild("Body") :: BasePart?
end

-- fill the rates panel from this window's crate (the same roll the server makes)
local function fillRates()
	local crate = CrateLineup.get(CrateLineup.window(workspace:GetServerTimeNow()))
	-- this crate's own bands on the bar
	zones = crate.Zones
	layoutBands()
	for _, old in bar:GetChildren() do
		if old.Name == "Band" then
			old:Destroy()
		end
	end
	for i, z in zones do
		local band = Instance.new("Frame")
		band.Name = "Band"
		band.BorderSizePixel = 0
		band.BackgroundColor3 = (Palette.Rarity :: any)[z.Rarity]
		band.Position = UDim2.fromScale(drawn[i].Start, 0)
		band.Size = UDim2.fromScale(drawn[i].Width, 1)
		band.Parent = bar
	end
	ratesTitle.Text = crate.Name
	ratesSwatch.BackgroundColor3 = LIDS[crate.Window % #LIDS + 1]
	for _, z in Config.Zones do
		local row = ratesRows[z.Rarity]
		local babies = crate.Mix[z.Rarity] or {}
		local list = {}
		for _, sp in babies do
			table.insert(list, sp.Name)
		end
		row.Range.Text = if #babies > 1
			then string.format("1 in %d each", #babies)
			elseif #babies == 1 then "1 in 1"
			else "none"
		row.Names.Text = table.concat(list, ", ")
	end
end

local function refresh()
	local state = player:GetAttribute("CrateState")
	if state ~= nil then
		fillRates()
	end
	controls.Visible = state == "ready"
	stationPrompts(state == nil)
	if state == "ready" then
		board.Adornee = myCrate()
		board.Enabled = board.Adornee ~= nil
	else
		board.Enabled = false
		board.Adornee = nil
	end
end

function Crate.init()
	build()
	player:GetAttributeChangedSignal("CrateState"):Connect(refresh)
	Net.on("CrateIncoming", function(drop, lid, seconds)
		task.spawn(flyIn, drop, lid, seconds)
	end)
	Net.on("CrateOpened", show)
	Net.on("CratePopped", function(at, rarity)
		task.spawn(popOut, at, rarity)
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or not controls.Visible then
			return
		end
		if input.KeyCode == Enum.KeyCode.C then
			tap()
		end
	end)
end

function Crate.start()
	refresh()
	RunService.RenderStepped:Connect(function(dt)
		-- the rates card only while you stand near your crate
		local body = if board.Enabled then board.Adornee :: BasePart? else nil
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local near = body ~= nil
			and root ~= nil
			and (root.Position - body.Position).Magnitude <= RATES_RANGE
		-- once you start tapping, clear the screen: only the crate's own bar stays (D66)
		local tapping = player:GetAttribute("CrateEndsAt") ~= nil
		rates.Visible = near and not tapping
		local pg = player:FindFirstChild("PlayerGui")
		for _, name in { "TopBar", "Hud" } do
			local other = pg and pg:FindFirstChild(name) :: ScreenGui?
			if other then
				other.Enabled = not tapping
			end
		end
		-- the tap bar above the crate shows only up close too (D65)
		for _, child in board:GetChildren() do
			if child:IsA("GuiObject") then
				child.Visible = near
			end
		end
		if not board.Enabled then
			shownLuck, shownStrain = 0, 0
			return
		end
		local endsAt = player:GetAttribute("CrateEndsAt") :: number?
		local ease = 1 - math.exp(-dt * 14)
		shownLuck += (((player:GetAttribute("CrateLuck") or 0) :: number) - shownLuck) * ease
		local luck = shownLuck
		if endsAt then
			local left = math.max(0, endsAt - workspace:GetServerTimeNow())
			timerLabel.Text = string.format("%.1f", left)
			timerLabel.TextColor3 = if left < 2 then C.StampRed else C.CreamPaper
		else
			timerLabel.Text = "TAP!"
			timerLabel.TextColor3 = C.Butter
		end
		marker.Position = UDim2.fromOffset(10 + BAR_W * onBar(luck), 57)
		shownStrain += (((player:GetAttribute("CrateStrain") or 0) :: number) - shownStrain) * ease
		local strain = shownStrain
		strainFill.Size = UDim2.fromScale(strain, 1)
		if strain > 0.05 then
			zoneLabel.Text = "TOO FAST! CRACKING"
			zoneLabel.TextColor3 = C.StampRed
		else
			local zone = Config.zoneAt(luck, zones)
			zoneLabel.Text = zone
			zoneLabel.TextColor3 = (Palette.Rarity :: any)[zone]
		end
		-- the whole board shudders with the strain, like the crate does
		local a = strain * strain * 0.25
		board.StudsOffset =
			Vector3.new((math.random() * 2 - 1) * a, 8.5 + (math.random() * 2 - 1) * a, 0)
	end)
end

return Crate
