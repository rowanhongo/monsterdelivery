--!strict
-- Crate  (client controller)  GREYBOX (D50, D51)
--
-- OWNS: This player's side of the Crank Crate:
--   * the crate menu after a whistle (CrateMenu): this window's three crates, pick one;
--   * the stork that flies the crate in from the portal and back (CrateIncoming), drawn only
--     for this player, at a stork's normal flying pace;
--   * while the crate is ready: a timer and luck bar above the crate, tap C (or the TAP button
--     on touch) to wind, F (or POP) to open;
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
local LIDS = { C.StampRed, C.PostboxTeal, C.Butter }
local STORK_HEIGHT = 2.6 -- the stork's feet sit this far above the crate it carries
local STORK_SPEED = 28 -- studs/s, a sky stork's pace
local FADE = 0.5

local Crate = {}

local gui: ScreenGui
local menu: Frame
local menuTimer: TextLabel
local menuButtons: { TextButton } = {}
local controls: Frame
local banner: TextLabel
local board: BillboardGui
local timerLabel: TextLabel
local luckFill: Frame
local menuOpenAt = 0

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

local function pop()
	if player:GetAttribute("CrateEndsAt") then
		Net.fire("CratePop")
	end
end

local function closeMenu()
	menu.Visible = false
end

local function build()
	gui = Instance.new("ScreenGui")
	gui.Name = "Crate"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.Parent = player:WaitForChild("PlayerGui")

	-- the crate menu
	menu = Instance.new("Frame")
	menu.AnchorPoint = Vector2.new(0.5, 0.5)
	menu.Position = UDim2.fromScale(0.5, 0.5)
	menu.Size = UDim2.fromOffset(420, 300)
	menu.BackgroundColor3 = C.CreamPaper
	menu.Visible = false
	corner(menu, 18)
	stroke(menu)
	menu.Parent = gui
	local title = label(menu, "Pick a crate", C.InkPlum)
	title.Position = UDim2.fromOffset(20, 12)
	title.Size = UDim2.new(1, -80, 0, 40)
	title.TextXAlignment = Enum.TextXAlignment.Left
	menuTimer = label(menu, "", C.MutedPlum)
	menuTimer.Position = UDim2.new(0, 20, 1, -40)
	menuTimer.Size = UDim2.new(1, -40, 0, 26)
	local x = button(menu, "X", C.StampRed)
	x.TextColor3 = C.CreamPaper
	x.Position = UDim2.new(1, -56, 0, 12)
	x.Size = UDim2.fromOffset(42, 42)
	x.Activated:Connect(closeMenu)
	for slot = 1, Config.PerWindow do
		local b = button(menu, "", C.PaperShade)
		b.Position = UDim2.new(0, 20, 0, 64 + (slot - 1) * 64)
		b.Size = UDim2.new(1, -40, 0, 54)
		b.TextXAlignment = Enum.TextXAlignment.Left
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 64)
		pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 8), UDim.new(0, 8)
		pad.Parent = b
		local swatch = Instance.new("Frame")
		swatch.BackgroundColor3 = LIDS[slot]
		swatch.Position = UDim2.new(0, -52, 0, -2)
		swatch.Size = UDim2.fromOffset(40, 42)
		corner(swatch, 8)
		stroke(swatch)
		swatch.Parent = b
		b.Activated:Connect(function()
			closeMenu()
			Net.fire("CrateOrder", slot)
		end)
		menuButtons[slot] = b
	end

	-- TAP / POP while the crate is ready
	controls = Instance.new("Frame")
	controls.BackgroundTransparency = 1
	controls.AnchorPoint = Vector2.new(1, 1)
	controls.Position = UDim2.new(1, -30, 1, -30)
	controls.Size = UDim2.fromOffset(150, 170)
	controls.Visible = false
	controls.Parent = gui
	local pb = button(controls, "POP!", C.StampRed)
	pb.TextColor3 = C.CreamPaper
	pb.AnchorPoint = Vector2.new(1, 1)
	pb.Position = UDim2.fromScale(1, 1)
	pb.Size = UDim2.fromOffset(130, 70)
	pb.Activated:Connect(pop)
	if UserInputService.TouchEnabled then
		local tb = button(controls, "TAP!", C.Butter)
		tb.AnchorPoint = Vector2.new(1, 1)
		tb.Position = UDim2.new(1, 0, 1, -80)
		tb.Size = UDim2.fromOffset(150, 90)
		tb.Activated:Connect(tap)
	else
		local hint = label(controls, "Tap C to wind   F to pop", C.CreamPaper)
		hint.TextStrokeTransparency = 0
		hint.TextStrokeColor3 = C.InkPlum
		hint.AnchorPoint = Vector2.new(1, 1)
		hint.Position = UDim2.new(1, 0, 1, -80)
		hint.Size = UDim2.fromOffset(300, 30)
		hint.TextXAlignment = Enum.TextXAlignment.Right
	end

	banner = label(gui, "", C.CreamPaper)
	banner.AnchorPoint = Vector2.new(0.5, 0.5)
	banner.Position = UDim2.fromScale(0.5, 0.25)
	banner.Size = UDim2.fromOffset(560, 64)
	banner.TextStrokeTransparency = 0
	banner.TextStrokeColor3 = C.InkPlum
	banner.Visible = false

	-- the timer and luck bar above the crate
	board = Instance.new("BillboardGui")
	board.Name = "CrateTimer"
	board.Size = UDim2.fromOffset(170, 74)
	board.StudsOffset = Vector3.new(0, 5.5, 0)
	board.AlwaysOnTop = true
	board.LightInfluence = 0
	board.Enabled = false
	board.ResetOnSpawn = false
	board.Parent = gui.Parent -- a BillboardGui inside a ScreenGui never draws
	timerLabel = label(board, "", C.CreamPaper)
	timerLabel.Size = UDim2.new(1, 0, 0, 44)
	timerLabel.TextStrokeTransparency = 0
	timerLabel.TextStrokeColor3 = C.InkPlum
	local bar = Instance.new("Frame")
	bar.Position = UDim2.new(0, 10, 0, 50)
	bar.Size = UDim2.new(1, -20, 0, 18)
	bar.BackgroundColor3 = C.CreamPaper
	corner(bar, 9)
	stroke(bar)
	bar.Parent = board
	luckFill = Instance.new("Frame")
	luckFill.BackgroundColor3 = C.Butter
	luckFill.BorderSizePixel = 0
	luckFill.Size = UDim2.fromScale(0, 1)
	corner(luckFill, 9)
	luckFill.Parent = bar
end

local function openMenu(secondsLeft: any)
	local lineup = CrateLineup.get(CrateLineup.window(workspace:GetServerTimeNow()))
	for slot, b in menuButtons do
		b.Text = lineup[slot].Name
	end
	menuOpenAt = os.clock() - (Config.RotateSeconds - (tonumber(secondsLeft) or 0))
	menu.Visible = true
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
		text, colour = "BURST! A Common " .. tostring(result.Name), C.StampRed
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

local function storkAt(rig: StorkRig.Rig, p: Vector3, face: Vector3)
	local feet = p + Vector3.new(0, STORK_HEIGHT, 0)
	rig:moveTo(CFrame.lookAt(feet, feet + face))
end

-- The stork flies in from the portal's side at its normal pace, lets go above the pod, and
-- flies back out. Starting distance = pace x ArriveSeconds, so it never looks sped up.
local function flyIn(drop: any, lid: any, seconds: any)
	if typeof(drop) ~= "Vector3" or typeof(lid) ~= "Color3" or typeof(seconds) ~= "number" then
		return
	end
	local portal = workspace:FindFirstChild("SkyPortal")
	local towards = if portal and portal:IsA("BasePart")
		then portal.Position
		else drop + Vector3.new(0, 250, 200)
	local start = drop + (towards - drop).Unit * STORK_SPEED * seconds
	local rig = StorkRig.new("StorkBase")
	local box = Instance.new("Model")
	box.Name = "CarriedCrate"
	local body = Instance.new("Part")
	body.Size = Vector3.new(5, 5, 5)
	body.Color = C.ParcelKraft
	body.Material = Enum.Material.SmoothPlastic
	body.Anchored, body.CanCollide, body.CanQuery, body.CastShadow = true, false, false, false
	body.Parent = box
	local top = body:Clone()
	top.Size = Vector3.new(5.4, 0.4, 5.4)
	top.Color = lid
	top.Parent = box
	box.Parent = workspace
	local flat = (drop - start) * Vector3.new(1, 0, 1)
	local look = if flat.Magnitude > 0.01 then flat.Unit else Vector3.new(0, 0, -1)
	local function carry(p: Vector3)
		storkAt(rig, p, look)
		body.CFrame = CFrame.new(p - Vector3.new(0, 2.5, 0))
		top.CFrame = CFrame.new(p + Vector3.new(0, 0.2, 0))
	end
	rig:play("Fly")
	carry(start)
	task.spawn(fade, rig.Model, 1, 0, FADE)
	local t = 0
	while t < seconds do
		t += RunService.RenderStepped:Wait()
		carry(start:Lerp(drop, math.min(1, t / seconds)))
	end
	box:Destroy() -- the server's crate takes over from here and falls
	t = 0
	local faded = false
	while t < seconds do
		t += RunService.RenderStepped:Wait()
		storkAt(rig, drop:Lerp(start, math.min(1, t / seconds)), -look)
		if not faded and t > seconds - FADE then
			faded = true
			task.spawn(fade, rig.Model, 0, 1, FADE)
		end
	end
	rig:destroy()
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

local function refresh()
	local state = player:GetAttribute("CrateState")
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
	Net.on("CrateMenu", openMenu)
	Net.on("CrateIncoming", function(drop, lid, seconds)
		task.spawn(flyIn, drop, lid, seconds)
	end)
	Net.on("CrateOpened", show)
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or not controls.Visible then
			return
		end
		if input.KeyCode == Enum.KeyCode.C then
			tap()
		elseif input.KeyCode == Enum.KeyCode.F then
			pop()
		end
	end)
end

function Crate.start()
	refresh()
	RunService.RenderStepped:Connect(function()
		if menu.Visible then
			local left = math.max(0, Config.RotateSeconds - (os.clock() - menuOpenAt))
			menuTimer.Text = string.format("New crates in %d:%02d", left // 60, left % 60)
		end
		if not board.Enabled then
			return
		end
		local endsAt = player:GetAttribute("CrateEndsAt") :: number?
		local luck = (player:GetAttribute("CrateLuck") or 0) :: number
		if endsAt then
			local left = math.max(0, endsAt - workspace:GetServerTimeNow())
			timerLabel.Text = string.format("%.1f", left)
			timerLabel.TextColor3 = if left < 3 then C.StampRed else C.CreamPaper
		else
			timerLabel.Text = "TAP!"
			timerLabel.TextColor3 = C.Butter
		end
		luckFill.Size = UDim2.fromScale(luck, 1)
	end)
end

return Crate
