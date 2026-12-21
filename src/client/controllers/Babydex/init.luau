--!strict
-- Babydex  (client controller)
--
-- OWNS: the Babydex sheet (the HUD's BABYDEX button) and the "new Babydex baby!" pop-up.
--   Every special combo, in a section per island (shared/config/Workshop .Dex): found ones show the baby and
--   its name; the rest are a plum "?" card with the hint. The bar on top shows how many you've
--   found and the next milestone's stars. The server decides what's found (Babydex service).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local BabyLook = require(ReplicatedStorage.Shared.util.BabyLook)
local Panel = require(script.Parent.Parent.ui.Panel)
local Sounds = require(script.Parent.Parent.ui.Sounds)
local Config = require(ReplicatedStorage.Shared.config.Workshop)
local Net = require(ReplicatedStorage.Shared.net)
local Palette = require(ReplicatedStorage.Shared.config.Palette)

local C = Palette.Core
local player = Players.LocalPlayer
local POP = TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

local Babydex = {}

local gui: ScreenGui
local open: Instance? = nil

local function dress(p: GuiObject, r: number, t: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = p
	local s = Instance.new("UIStroke")
	s.Color = C.InkPlum
	s.Thickness = t
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = p
end

local function label(parent: Instance, text: string, colour: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.Text = text
	l.TextColor3 = colour
	l.Parent = parent
	return l
end

-- the baby a combo makes: its rows, the rest from the default look
local function lookOf(d: any): any
	local l = Config.default() :: any
	for row, v in d.Need do
		l[row] = v
	end
	return l
end

local function babyView(parent: Instance, look: any)
	local vp = Instance.new("ViewportFrame")
	vp.BackgroundTransparency = 1
	vp.Size = UDim2.new(1, 0, 1, -30)
	vp.Ambient = Color3.fromRGB(200, 190, 200)
	vp.LightColor = Color3.fromRGB(255, 250, 240)
	vp.LightDirection = Vector3.new(-1, -1, 1)
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	cam.CFrame = CFrame.lookAt(Vector3.new(0, 1.4, -13), Vector3.new(0, 0.4, 0))
	cam.Parent = vp
	vp.CurrentCamera = cam
	vp.Parent = parent
	BabyLook.build(look).Parent = vp
end

local function close()
	if open then
		open:Destroy()
		open = nil
	end
end

local function show()
	close()
	local r = Net.invoke("GetBabydex")
	if not r.Ok then
		return
	end
	local found: { [string]: boolean } = {}
	local n = 0
	for _, id in (r :: any).Found do
		found[id] = true
		n += 1
	end
	-- the Jungle Juice menu (ui/Panel.screen): the bar along the top, the grid under it
	local page = Panel.screen("BabydexScreen", "BABYDEX", Palette.Rarity.Epic)
	open = page:FindFirstAncestorOfClass("ScreenGui")

	-- progress: found / total and the next milestone
	local total = #Config.Dex
	local nextM
	for _, m in Config.DexMilestones do
		if n / total < m.At - 1e-6 then
			nextM = m
			break
		end
	end
	local bar = Instance.new("Frame")
	bar.Size = UDim2.new(1, 0, 0, 36)
	bar.BackgroundColor3 = C.PaperShade
	dress(bar, 15, 3)
	bar.Parent = page
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(math.max(0.04, n / total), 1)
	fill.BackgroundColor3 = Palette.Rarity.Epic
	local fc = Instance.new("UICorner")
	fc.CornerRadius = UDim.new(0, 15)
	fc.Parent = fill
	fill.Parent = bar
	local bt = label(
		bar,
		string.format(
			"%d / %d%s",
			n,
			total,
			if nextM
				then string.format(
					"   next: %d at %d%%  +%d gems",
					math.ceil(nextM.At * total),
					math.floor(nextM.At * 100),
					nextM.Gems
				)
				else "   complete!"
		),
		C.InkPlum
	)
	bt.Size = UDim2.new(1, -16, 1, -8)
	bt.Position = UDim2.fromOffset(8, 4)
	bt.ZIndex = 2

	-- one section per island, as Jungle Juice's sections (2026-11-22)
	local list = Panel.scroll(page, UDim2.new(1, 0, 1, -50), UDim2.fromOffset(0, 50))
	local OrderConfig = require(ReplicatedStorage.Shared.config.Orders)
	local secs: { [number]: Frame } = {}
	for k, isl in OrderConfig.Islands do
		local got, all = 0, 0
		for _, d in Config.Dex do
			if d.Island == k then
				all += 1
				got += if found[d.Id] then 1 else 0
			end
		end
		if all > 0 then
			secs[k] = Panel.section(
				list,
				k,
				string.upper(isl.Name) .. " ISLAND",
				string.format("%d / %d found", got, all),
				Vector2.new(150, 170),
				Palette.Rarity.Epic
			)
		end
	end
	for i, d in Config.Dex do
		local cell = Instance.new("Frame")
		cell.LayoutOrder = i
		cell.Parent = secs[d.Island or 1]
		if found[d.Id] then
			cell.BackgroundColor3 = C.PaperShade
			dress(cell, 14, 3)
			babyView(cell, lookOf(d))
			local nm = label(cell, d.Name, C.InkPlum)
			nm.AnchorPoint = Vector2.new(0, 1)
			nm.Position = UDim2.new(0, 6, 1, -6)
			nm.Size = UDim2.new(1, -12, 0, 24)
		else
			cell.BackgroundColor3 = C.InkPlum
			dress(cell, 14, 3)
			local q = label(cell, "?", C.Butter)
			q.Font = Enum.Font.LuckiestGuy
			q.Size = UDim2.new(1, 0, 0, 80)
			q.Position = UDim2.fromOffset(0, 12)
			local hint = label(cell, d.Hint, C.PaperShade)
			hint.TextWrapped = true
			hint.AnchorPoint = Vector2.new(0, 1)
			hint.Position = UDim2.new(0, 8, 1, -8)
			hint.Size = UDim2.new(1, -16, 0, 44)
		end
	end
end

-- the pop-up when a combo is built for the first time
local function found(id: any)
	local d
	for _, e in Config.Dex do
		if e.Id == id then
			d = e
		end
	end
	if d == nil then
		return
	end
	local card = Instance.new("Frame")
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.42)
	card.Size = UDim2.fromOffset(240, 250)
	card.BackgroundColor3 = C.CreamPaper
	dress(card, 20, 4)
	card.Parent = gui
	local scale = Instance.new("UIScale")
	scale.Scale = 0.2
	scale.Parent = card
	TweenService:Create(scale, POP, { Scale = 1 }):Play()
	local top = label(card, "NEW BABYDEX!", Palette.Rarity.Epic)
	top.Font = Enum.Font.LuckiestGuy
	top.Position = UDim2.fromOffset(10, 8)
	top.Size = UDim2.new(1, -20, 0, 34)
	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	holder.Position = UDim2.fromOffset(10, 44)
	holder.Size = UDim2.new(1, -20, 1, -54)
	holder.Parent = card
	babyView(holder, lookOf(d))
	local nm = label(holder, d.Name, C.InkPlum)
	nm.AnchorPoint = Vector2.new(0, 1)
	nm.Position = UDim2.new(0, 0, 1, 0)
	nm.Size = UDim2.new(1, 0, 0, 28)
	task.delay(3, function()
		TweenService:Create(scale, TweenInfo.new(0.2), { Scale = 0 }):Play()
		task.wait(0.22)
		card:Destroy()
	end)
end

Babydex.show = show

function Babydex.init()
	gui = Instance.new("ScreenGui")
	gui.Name = "Babydex"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 19
	gui.Parent = player:WaitForChild("PlayerGui")
	Net.on("BabydexFound", found)
	UserInputService.InputBegan:Connect(function(io, used)
		if not used and io.KeyCode == Enum.KeyCode.Escape then
			close()
		end
	end)
end

function Babydex.start() end

return Babydex
