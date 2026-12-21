--!strict
-- VehicleShop  (client controller)
--
-- OWNS: the Stork Shop panel (skins for your stork, config/Vehicles), opened by standing on
--   the glowing pad in front of the Floor 2 stall (Vehicles service) and shut by stepping off or the X. Laid out like Jungle Juice's
--   shop in our colours: a tab row on top with your gems and a red X, and a card per vehicle
--   (its picture on a rarity-coloured well, name, and a gem price button: BUY / OWNED).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Net = require(ReplicatedStorage.Shared.net)
local Palette = require(ReplicatedStorage.Shared.config.Palette)
local VehicleConfig = require(ReplicatedStorage.Shared.config.Vehicles)
local Menu = require(script.Parent.Parent.ui.Menu)
local Sounds = require(script.Parent.Parent.ui.Sounds)

local C = Palette.Core
local player = Players.LocalPlayer

local GEM_SHEET = "rbxassetid://89148085552985" -- Jungle Juice's gem (the HUD's crop)
local GEM_OFFSET, GEM_SIZE = Vector2.new(16, 168), Vector2.new(232, 200)
local POP = TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local W, H = 640, 380

local VehicleShop = {}

local gui: ScreenGui
local holder: Frame
local fit: UIScale
local body: Frame
local openNow = false

local function corner(p: Instance, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = p
end

local function stroke(p: Instance, t: number)
	local s = Instance.new("UIStroke")
	s.Color, s.Thickness = C.InkPlum, t
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = p
end

local function label(parent: Instance, text: string, size: number, colour: Color3): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextSize = size
	t.TextColor3 = colour
	t.Text = text
	t.Parent = parent
	return t
end

local function gemIcon(parent: Instance, size: number): ImageLabel
	local g = Instance.new("ImageLabel")
	g.BackgroundTransparency = 1
	g.Image = GEM_SHEET
	g.ImageRectOffset, g.ImageRectSize = GEM_OFFSET, GEM_SIZE
	g.ScaleType = Enum.ScaleType.Fit
	g.Size = UDim2.fromOffset(size, size)
	g.Parent = parent
	return g
end

local function owns(id: string): boolean
	local list = player:GetAttribute("Vehicles")
	return type(list) == "string" and table.find(string.split(list, ","), id) ~= nil
end

local function untag(inst: Instance)
	for _, tag in inst:GetTags() do
		inst:RemoveTag(tag) -- the copy must not be spun in the world by VehiclePad
	end
end

-- the vehicle's picture: a copy of the one turning over the stall, slowly spinning. Made when
-- the shop opens (you are at the stall then, so it has streamed in)
local function picture(parent: Frame)
	local shop = workspace:FindFirstChild("VehicleShop")
	local src = shop and shop:FindFirstChild("Display") :: BasePart?
	if src == nil or parent:FindFirstChildOfClass("ViewportFrame") then
		return
	end
	local vp = Instance.new("ViewportFrame")
	vp.BackgroundTransparency = 1
	vp.Size = UDim2.fromScale(1, 1)
	vp.Ambient = C.CreamPaper
	vp.LightColor = C.CreamPaper
	vp.Parent = parent
	local b = src:Clone()
	untag(b)
	b.CFrame = CFrame.new()
	b.Parent = vp
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	local r = math.max(b.Size.X, b.Size.Z) * 2
	cam.CFrame = CFrame.lookAt(Vector3.new(r * 0.9, r * 0.7, r * 1.4), Vector3.zero)
	cam.Parent = vp
	vp.CurrentCamera = cam
	local t0 = os.clock()
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		if not vp.Parent then
			conn:Disconnect()
			return
		end
		if gui.Enabled then
			b.CFrame = CFrame.Angles(0, (os.clock() - t0) * 0.8, 0)
		end
	end)
end

-- bought: the shop closes and the ride pops up big, spinning, with a burst behind it (a reveal
-- moment, 2026-11-22: left in the shop, a new player didn't know what to do next). A menu
-- (ui/Menu) while it plays, so the HUD and the Boss wait for it.
local function reveal(v: VehicleConfig.Vehicle)
	VehicleShop.close()
	local sg = Instance.new("ScreenGui")
	sg.Name = "VehicleReveal"
	sg.IgnoreGuiInset = true
	sg.DisplayOrder = 32
	local shade = Instance.new("Frame")
	shade.BackgroundColor3 = C.InkPlum
	shade.BackgroundTransparency = 1
	shade.Size = UDim2.new(1, 0, 1, 200)
	shade.Position = UDim2.fromOffset(0, -100)
	shade.Parent = sg
	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.48)
	holder.Size = UDim2.fromOffset(520, 520)
	holder.Parent = sg
	local fit = Instance.new("UIAspectRatioConstraint")
	fit.Parent = holder
	local sc = Instance.new("UIScale")
	sc.Scale = 0.1
	sc.Parent = holder
	-- the burst: rays turning slowly behind the ride
	local rays = Instance.new("Frame")
	rays.BackgroundTransparency = 1
	rays.AnchorPoint = Vector2.new(0.5, 0.5)
	rays.Position = UDim2.fromScale(0.5, 0.45)
	rays.Size = UDim2.fromScale(1, 1)
	rays.Parent = holder
	for i = 0, 11 do
		local r = Instance.new("Frame")
		r.BackgroundColor3 = C.Butter
		r.BackgroundTransparency = 0.55
		r.BorderSizePixel = 0
		r.AnchorPoint = Vector2.new(0.5, 0.5)
		r.Position = UDim2.fromScale(0.5, 0.5)
		r.Size = UDim2.new(1, 0, 0, 26)
		r.Rotation = i * 15
		r.Parent = rays
	end
	local vp = Instance.new("ViewportFrame")
	vp.BackgroundTransparency = 1
	vp.AnchorPoint = Vector2.new(0.5, 0.5)
	vp.Position = UDim2.fromScale(0.5, 0.45)
	vp.Size = UDim2.fromScale(0.75, 0.75)
	vp.Ambient = C.CreamPaper
	vp.LightColor = C.CreamPaper
	vp.Parent = holder
	local shop = workspace:FindFirstChild("VehicleShop")
	local src = shop and shop:FindFirstChild("Display") :: BasePart?
	local b: BasePart? = nil
	if src then
		local m = src:Clone()
		untag(m)
		m.CFrame = CFrame.new()
		m.Parent = vp
		b = m
		local cam = Instance.new("Camera")
		cam.FieldOfView = 30
		local r = math.max(m.Size.X, m.Size.Z) * 2
		cam.CFrame = CFrame.lookAt(Vector3.new(r * 0.9, r * 0.7, r * 1.4), Vector3.zero)
		cam.Parent = vp
		vp.CurrentCamera = cam
	end
	local function words(t: string, y: number, size: number, col: Color3)
		local l = label(holder, t, size, col)
		l.Font = Enum.Font.LuckiestGuy
		l.AnchorPoint = Vector2.new(0.5, 0.5)
		l.Position = UDim2.fromScale(0.5, y)
		l.Size = UDim2.new(1.6, 0, 0, size + 8)
		l.TextStrokeColor3 = C.InkPlum
		l.TextStrokeTransparency = 0
	end
	words("NEW LOOK!", 0.06, 44, C.CreamPaper)
	words(string.upper(v.Name), 0.84, 64, (Palette.Rarity :: any)[v.Rarity] or C.Butter)
	words(v.Blurb, 0.96, 26, C.Butter)
	Menu.mark(sg)
	sg.Parent = player:WaitForChild("PlayerGui")
	TweenService:Create(shade, TweenInfo.new(0.3), { BackgroundTransparency = 0.35 }):Play()
	TweenService
		:Create(
			sc,
			TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Scale = 1 }
		)
		:Play()
	local t0 = os.clock()
	local conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		rays.Rotation = t * 20
		if b then
			b.CFrame = CFrame.Angles(0, t * 1.6, 0)
		end
	end)
	task.delay(3.2, function()
		TweenService:Create(sc, TweenInfo.new(0.25), { Scale = 0 }):Play()
		TweenService:Create(shade, TweenInfo.new(0.25), { BackgroundTransparency = 1 }):Play()
		task.wait(0.3)
		conn:Disconnect()
		sg:Destroy()
	end)
end

local function card(v: VehicleConfig.Vehicle)
	local k = Instance.new("Frame")
	k.Size = UDim2.fromOffset(190, 262)
	k.BackgroundColor3 = C.CreamPaper
	corner(k, 14)
	stroke(k, 3)
	k.Parent = body
	local well = Instance.new("Frame")
	well.Position = UDim2.fromOffset(8, 8)
	well.Size = UDim2.new(1, -16, 0, 130)
	well.BackgroundColor3 = (Palette.Rarity :: any)[v.Rarity] or Palette.Rarity.Common
	corner(well, 10)
	well.Parent = k
	well.Name = "Well"
	local name = label(k, v.Name, 24, C.InkPlum)
	name.Position, name.Size = UDim2.fromOffset(0, 142), UDim2.new(1, 0, 0, 26)
	local sub = label(k, v.Rarity .. "  ·  Vehicle", 15, C.MutedPlum)
	sub.Position, sub.Size = UDim2.fromOffset(0, 168), UDim2.new(1, 0, 0, 18)
	local note = label(k, v.Blurb, 13, C.MutedPlum)
	note.Position, note.Size = UDim2.fromOffset(10, 186), UDim2.new(1, -20, 0, 28)
	note.TextWrapped = true
	local buy = Instance.new("TextButton")
	buy.AnchorPoint = Vector2.new(0.5, 1)
	buy.Position = UDim2.new(0.5, 0, 1, -8)
	buy.Size = UDim2.new(1, -16, 0, 40)
	buy.Text = ""
	corner(buy, 10)
	stroke(buy, 2.5)
	buy.Parent = k
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.Padding = UDim.new(0, 6)
	list.Parent = buy
	local icon = gemIcon(buy, 26)
	local price = label(buy, "", 24, C.CreamPaper)
	price.AutomaticSize = Enum.AutomaticSize.X
	price.Size = UDim2.fromOffset(0, 30)
	price.TextStrokeColor3 = C.InkPlum
	local function paint()
		local have = owns(v.Id)
		local parked = player:GetAttribute("Vehicle") == v.Id
		icon.Visible = not have
		price.Text = if parked then "EQUIPPED" elseif have then "OWNED" else tostring(v.Price)
		buy.BackgroundColor3 = if have then C.PaperShade else C.PostboxTeal
		price.TextColor3 = if have then C.MutedPlum else C.CreamPaper
		price.TextStrokeTransparency = if have then 1 else 0
	end
	paint()
	buy.Activated:Connect(function()
		if owns(v.Id) then
			return
		end
		local tips = tonumber(player:GetAttribute("Tips")) or 0
		if tips < v.Price then
			Sounds.play("Ui")
			note.Text = ("You need %d more gems. Deliver another baby!"):format(v.Price - tips)
			note.TextColor3 = C.StampRed
			return
		end
		local r = Net.invoke("BuyVehicle", v.Id)
		if r.Ok then
			Sounds.play("Celebrate")
			reveal(v)
		end
		paint()
	end)
	player:GetAttributeChangedSignal("Vehicle"):Connect(paint)
	player:GetAttributeChangedSignal("Vehicles"):Connect(paint)
end

local function build()
	gui = Instance.new("ScreenGui")
	gui.Name = "VehicleShop"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 15
	gui.Enabled = false
	Menu.mark(gui)
	gui.Parent = player:WaitForChild("PlayerGui")
	holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.52)
	holder.Size = UDim2.fromOffset(W, H)
	holder.Parent = gui
	fit = Instance.new("UIScale")
	fit.Parent = holder
	-- the tab row (one tab for now), the gem chip and the X, above the panel
	local tab = label(holder, "Stork skins", 22, C.InkPlum)
	tab.BackgroundTransparency = 0
	tab.BackgroundColor3 = C.CreamPaper
	tab.Size = UDim2.fromOffset(140, 44)
	corner(tab, 8)
	stroke(tab, 3)
	local chip = Instance.new("Frame")
	chip.AnchorPoint = Vector2.new(1, 0)
	chip.Position = UDim2.new(1, -54, 0, 0)
	chip.Size = UDim2.fromOffset(130, 44)
	chip.BackgroundColor3 = C.CreamPaper
	corner(chip, 8)
	stroke(chip, 3)
	chip.Parent = holder
	local g = gemIcon(chip, 30)
	g.Position = UDim2.fromOffset(8, 7)
	local gemText = label(chip, "0", 22, C.InkPlum)
	gemText.Position, gemText.Size = UDim2.fromOffset(42, 0), UDim2.new(1, -50, 1, 0)
	gemText.TextXAlignment = Enum.TextXAlignment.Left
	local close = Instance.new("TextButton")
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.fromScale(1, 0)
	close.Size = UDim2.fromOffset(44, 44)
	close.BackgroundColor3 = C.StampRed
	close.Text = ""
	corner(close, 8)
	stroke(close, 3)
	close.Parent = holder
	for _, r in { 45, -45 } do -- a drawn cross, not a letter X
		local bar = Instance.new("Frame")
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.Position = UDim2.fromScale(0.5, 0.5)
		bar.Size = UDim2.new(0.56, 0, 0, 6)
		bar.Rotation = r
		bar.BackgroundColor3 = C.CreamPaper
		corner(bar, 3)
		bar.Parent = close
	end
	close.Activated:Connect(function()
		Sounds.play("Ui")
		VehicleShop.close()
	end)
	local panel = Instance.new("Frame")
	panel.Position = UDim2.fromOffset(0, 54)
	panel.Size = UDim2.new(1, 0, 1, -54)
	panel.BackgroundColor3 = C.PaperShade
	corner(panel, 16)
	stroke(panel, 4)
	panel.Parent = holder
	body = Instance.new("Frame")
	body.BackgroundTransparency = 1
	body.Position = UDim2.fromOffset(18, 18)
	body.Size = UDim2.new(1, -36, 1, -36)
	body.Parent = panel
	local row = Instance.new("UIListLayout")
	row.FillDirection = Enum.FillDirection.Horizontal
	row.Padding = UDim.new(0, 14)
	row.Parent = body
	for _, v in VehicleConfig.List do
		card(v)
	end
	local function gems()
		gemText.Text = tostring(player:GetAttribute("Tips") or 0)
	end
	gems()
	player:GetAttributeChangedSignal("Tips"):Connect(gems)
end

-- fits the panel on any screen (never larger than designed)
local function scaleToFit(): number
	local v = workspace.CurrentCamera.ViewportSize
	return math.min(1, (v.X - 32) / W, (v.Y - 40) / (H + 20))
end

function VehicleShop.isOpen(): boolean
	return openNow
end

function VehicleShop.open()
	if openNow then
		return
	end
	openNow = true
	Sounds.play("Ui")
	for _, d in body:GetDescendants() do
		if d.Name == "Well" then
			picture(d :: Frame)
		end
	end
	gui.Enabled = true
	local target = scaleToFit()
	fit.Scale = target * 0.6
	TweenService:Create(fit, POP, { Scale = target }):Play()
end

function VehicleShop.close()
	openNow = false
	gui.Enabled = false
end

function VehicleShop.init() end

function VehicleShop.start()
	build()
	-- the stall's pad: step on to open, off to shut (Jungle Juice's gem stall)
	local onPad = false
	RunService.Heartbeat:Connect(function()
		local shop = workspace:FindFirstChild("VehicleShop")
		local pad = shop and shop:FindFirstChild("ShopPad") :: BasePart?
		local root = player.Character
			and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if pad == nil or root == nil then
			return
		end
		local d = root.Position - pad.Position
		-- (the pad is an upright cylinder: its diameter is Size.Y)
		local now = Vector2.new(d.X, d.Z).Magnitude < pad.Size.Y / 2 and math.abs(d.Y) < 6
		if now and not onPad then
			VehicleShop.open()
		elseif onPad and not now then
			VehicleShop.close()
		end
		onPad = now
	end)
end

return VehicleShop
