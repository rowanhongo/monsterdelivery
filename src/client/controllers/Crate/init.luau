--!strict
-- Crate  (client controller)  GREYBOX (D50)
--
-- OWNS: The crank meter for this player's crate. While the server says CrateState = "ready":
--   a tall meter in rarity bands, a big WIND button (hold; or hold E) and a POP button (or F).
--   Holding fires CrateWind(true), letting go CrateWind(false); the server moves the meter and
--   decides bursts. The meter shakes with CrateStrain. CrateOpened shows what came out.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.config.Crate)
local Net = require(ReplicatedStorage.Shared.net)
local Palette = require(ReplicatedStorage.Shared.config.Palette)

local player = Players.LocalPlayer
local C = Palette.Core

local Crate = {}

local gui: ScreenGui
local panel: Frame
local marker: Frame
local zoneLabel: TextLabel
local banner: TextLabel
local winding = false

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

local function setWind(on: boolean)
	if on == winding then
		return
	end
	if on and player:GetAttribute("CrateState") ~= "ready" then
		return
	end
	winding = on
	Net.fire("CrateWind", on)
end

local function button(text: string, color: Color3, pos: UDim2): TextButton
	local b = Instance.new("TextButton")
	b.Text = text
	b.Font = Enum.Font.FredokaOne
	b.TextScaled = true
	b.TextColor3 = C.InkPlum
	b.BackgroundColor3 = color
	b.AnchorPoint = Vector2.new(1, 1)
	b.Size = UDim2.fromOffset(130, 70)
	b.Position = pos
	b.AutoButtonColor = true
	corner(b, 16)
	stroke(b)
	b.Parent = gui
	return b
end

local function build()
	gui = Instance.new("ScreenGui")
	gui.Name = "CrateMeter"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.Enabled = false
	gui.Parent = player:WaitForChild("PlayerGui")

	panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(1, 0.5)
	panel.Position = UDim2.new(1, -180, 0.6, 0)
	panel.Size = UDim2.fromOffset(56, 280)
	panel.BackgroundColor3 = C.CreamPaper
	corner(panel, 12)
	stroke(panel)
	panel.Parent = gui
	-- rarity bands, bottom (Common) to top (Mythic)
	for i, z in Config.Zones do
		local nextFrom = if Config.Zones[i + 1] then Config.Zones[i + 1].From else 1
		local band = Instance.new("Frame")
		band.BorderSizePixel = 0
		band.BackgroundColor3 = (Palette.Rarity :: any)[z.Rarity]
		band.AnchorPoint = Vector2.new(0, 1)
		band.Position = UDim2.new(0, 6, 1 - z.From, -6 + 12 * z.From)
		band.Size = UDim2.new(1, -12, nextFrom - z.From, -12 * (nextFrom - z.From))
		band.Parent = panel
	end
	marker = Instance.new("Frame")
	marker.AnchorPoint = Vector2.new(0.5, 0.5)
	marker.Size = UDim2.new(1, 22, 0, 8)
	marker.BackgroundColor3 = C.InkPlum
	marker.BorderSizePixel = 0
	corner(marker, 4)
	marker.Parent = panel

	zoneLabel = Instance.new("TextLabel")
	zoneLabel.AnchorPoint = Vector2.new(0.5, 1)
	zoneLabel.Position = UDim2.new(0.5, 0, 0, -10)
	zoneLabel.Size = UDim2.fromOffset(150, 34)
	zoneLabel.BackgroundTransparency = 1
	zoneLabel.Font = Enum.Font.FredokaOne
	zoneLabel.TextScaled = true
	zoneLabel.TextStrokeTransparency = 0
	zoneLabel.TextStrokeColor3 = C.InkPlum
	zoneLabel.Parent = panel

	local wind = button("WIND", C.Butter, UDim2.new(1, -30, 1, -110))
	wind.InputBegan:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			setWind(true)
		end
	end)
	wind.InputEnded:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			setWind(false)
		end
	end)
	wind.MouseLeave:Connect(function()
		setWind(false)
	end)
	local pop = button("POP!", C.StampRed, UDim2.new(1, -30, 1, -30))
	pop.TextColor3 = C.CreamPaper
	pop.Activated:Connect(function()
		setWind(false)
		Net.fire("CratePop")
	end)

	-- result banner, independent of the meter
	local bg = Instance.new("ScreenGui")
	bg.Name = "CrateResult"
	bg.IgnoreGuiInset = true
	bg.ResetOnSpawn = false
	bg.Parent = gui.Parent
	banner = Instance.new("TextLabel")
	banner.AnchorPoint = Vector2.new(0.5, 0.5)
	banner.Position = UDim2.fromScale(0.5, 0.3)
	banner.Size = UDim2.fromOffset(520, 70)
	banner.BackgroundTransparency = 1
	banner.Font = Enum.Font.FredokaOne
	banner.TextScaled = true
	banner.TextStrokeTransparency = 0
	banner.TextStrokeColor3 = C.InkPlum
	banner.Visible = false
	banner.Parent = bg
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

local function refresh()
	local state = player:GetAttribute("CrateState")
	gui.Enabled = state == "ready"
	stationPrompts(state == nil)
	if state ~= "ready" then
		winding = false
	end
end

local shownAt = 0
local function show(result: any)
	if typeof(result) ~= "table" then
		return
	end
	local text, colour
	if result.Full then
		text, colour = "Crib is full! Deliver a baby first", C.CreamPaper
	elseif result.Burst then
		text, colour = "BURST! Only a Common " .. tostring(result.Name), C.StampRed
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

function Crate.init()
	build()
	player:GetAttributeChangedSignal("CrateState"):Connect(refresh)
	Net.on("CrateOpened", show)
	UserInputService.InputBegan:Connect(function(input, processed)
		if gui.Enabled and input.KeyCode == Enum.KeyCode.E then
			setWind(true)
		elseif gui.Enabled and input.KeyCode == Enum.KeyCode.F and not processed then
			setWind(false)
			Net.fire("CratePop")
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.E then
			setWind(false)
		end
	end)
end

function Crate.start()
	refresh()
	RunService.RenderStepped:Connect(function()
		if not gui.Enabled then
			return
		end
		local fill = (player:GetAttribute("CrateFill") or 0) :: number
		local strain = (player:GetAttribute("CrateStrain") or 0) :: number
		marker.Position = UDim2.new(0.5, 0, 1 - fill, -6 + 12 * fill)
		local zone = Config.zoneAt(fill)
		zoneLabel.Text = zone
		zoneLabel.TextColor3 = (Palette.Rarity :: any)[zone]
		local a = strain * 6
		panel.Position =
			UDim2.new(1, -180 + (math.random() * 2 - 1) * a, 0.6, (math.random() * 2 - 1) * a)
	end)
end

return Crate
