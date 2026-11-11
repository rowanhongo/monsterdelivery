--!strict
-- Hud  (client controller)  GREYBOX (D66)
--
-- OWNS: The always-on HUD: the employee ID card. "MONSTER DELIVERY · EMPLOYEE" on a teal strip,
--   your avatar headshot, your name, your Stars and your Tips (the player's "Stars" and "Tips"
--   attributes). Bottom-left on PC; on touch screens a smaller card at the left edge,
--   middle height, because the top belongs to Roblox's buttons and the bottom-left to the stick. A placeholder for a better card later.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Palette = require(ReplicatedStorage.Shared.config.Palette)

local C = Palette.Core

local Hud = {}

local function edge(p: GuiObject, radius: number, thickness: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = p
	local s = Instance.new("UIStroke")
	s.Color = C.InkPlum
	s.Thickness = thickness
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = p
end

local function text(parent: Instance, t: string, colour: Color3, font: Enum.Font): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = font
	l.TextScaled = true
	l.Text = t
	l.TextColor3 = colour
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Parent = parent
	return l
end

-- 1234567 -> "1,234,567"
local function commas(n: number): string
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

function Hud.init() end

function Hud.start()
	local player = Players.LocalPlayer
	local sg = Instance.new("ScreenGui")
	sg.Name = "Hud"
	sg.IgnoreGuiInset = true
	sg.ResetOnSpawn = false

	local card = Instance.new("Frame")
	card.Name = "IdCard"
	card.Size = UDim2.fromOffset(270, 104)
	if UserInputService.TouchEnabled then
		-- phones: a smaller card on the left edge, middle height (where Grow a Garden and
		-- Pet Simulator keep currency), clear of the top buttons and the thumbstick
		card.AnchorPoint = Vector2.new(0, 0.5)
		card.Position = UDim2.new(0, 12, 0.42, 0)
		local small = Instance.new("UIScale")
		small.Scale = 0.72
		small.Parent = card
	else
		card.AnchorPoint = Vector2.new(0, 1)
		card.Position = UDim2.new(0, 16, 1, -16)
	end
	card.BackgroundColor3 = C.CreamPaper
	edge(card, 14, 3)
	card.Parent = sg

	-- the lanyard strip
	local strip = Instance.new("Frame")
	strip.Size = UDim2.new(1, 0, 0, 24)
	strip.BackgroundColor3 = C.PostboxTeal
	local sc = Instance.new("UICorner")
	sc.CornerRadius = UDim.new(0, 12)
	sc.Parent = strip
	strip.Parent = card
	local fill = Instance.new("Frame") -- squares the strip's bottom corners
	fill.BorderSizePixel = 0
	fill.BackgroundColor3 = C.PostboxTeal
	fill.Position = UDim2.new(0, 0, 1, -10)
	fill.Size = UDim2.new(1, 0, 0, 10)
	fill.Parent = strip
	local head = text(strip, "MONSTER DELIVERY  ·  EMPLOYEE", C.CreamPaper, Enum.Font.FredokaOne)
	head.ZIndex = 2
	head.Position = UDim2.fromOffset(12, 4)
	head.Size = UDim2.new(1, -24, 0, 16)
	head.TextXAlignment = Enum.TextXAlignment.Center

	-- photo
	local photo = Instance.new("ImageLabel")
	photo.Position = UDim2.fromOffset(10, 32)
	photo.Size = UDim2.fromOffset(62, 62)
	photo.BackgroundColor3 = C.PaperShade
	edge(photo, 10, 2)
	photo.Parent = card
	task.spawn(function()
		local ok, img = pcall(function()
			return Players:GetUserThumbnailAsync(
				player.UserId,
				Enum.ThumbnailType.HeadShot,
				Enum.ThumbnailSize.Size150x150
			)
		end)
		if ok then
			photo.Image = img
		end
	end)

	local name = text(card, player.DisplayName, C.InkPlum, Enum.Font.FredokaOne)
	name.Position = UDim2.fromOffset(82, 32)
	name.Size = UDim2.new(1, -92, 0, 26)

	local function chip(x: number, colour: Color3): TextLabel
		local f = Instance.new("Frame")
		f.Position = UDim2.fromOffset(x, 64)
		f.Size = UDim2.fromOffset(if x < 120 then 64 else 110, 28)
		f.BackgroundColor3 = colour
		edge(f, 8, 2)
		f.Parent = card
		local l = text(f, "", C.InkPlum, Enum.Font.FredokaOne)
		l.Position = UDim2.fromOffset(6, 3)
		l.Size = UDim2.new(1, -12, 1, -6)
		l.TextXAlignment = Enum.TextXAlignment.Center
		return l
	end
	local stars = chip(82, C.PaperShade)
	local tips = chip(152, C.Butter)

	sg.Parent = player:WaitForChild("PlayerGui")
	local function show()
		stars.Text = "★ " .. tostring(player:GetAttribute("Stars") or 0)
		tips.Text = commas((player:GetAttribute("Tips") or 0) :: number) .. " Tips"
	end
	player:GetAttributeChangedSignal("Tips"):Connect(show)
	player:GetAttributeChangedSignal("Stars"):Connect(show)
	show()
end

return Hud
