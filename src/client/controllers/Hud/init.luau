--!strict
-- Hud  (client controller)  GREYBOX (D66; Pet Simulator 99 layout 2026-11-18)
--
-- OWNS: The always-on HUD down the left edge, middle height (Pet Simulator 99's spot):
--   * your headshot in a round badge with your level bar beside it;
--   * Gems (the Jungle Juice gem; stands in for Tips, the "Tips" attribute), each
--     its own line: a big icon and a big outlined number, no box.
--   * right edge, middle: SHOP ("Coming soon"), INVENTORY (Bag), BABYDEX, REBIRTH;
--   * bottom-left: INVITE FRIENDS from the second delivery on (Roblox's invite prompt).
--   Everything scales with the screen's short side, so phones get it smaller and tablets
--   bigger (2026-11-18: it was tiny on an iPad), and sits close to the edge.

local Players = game:GetService("Players")
local SocialService = game:GetService("SocialService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Device = require(ReplicatedStorage.Shared.util.Device)
local TweenService = game:GetService("TweenService")

local Net = require(ReplicatedStorage.Shared.net)
local Palette = require(ReplicatedStorage.Shared.config.Palette)
local Sounds = require(script.Parent.Parent.ui.Sounds)

local C = Palette.Core

-- the gem from Jungle Juice's icon sheet (the same crop as its lobby boards)
local GEM_SHEET = "rbxassetid://89148085552985"
local GEM_OFFSET, GEM_SIZE = Vector2.new(16, 168), Vector2.new(232, 200)
local POP = TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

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

local function text(parent: Instance, t: string, colour: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.Text = t
	l.TextColor3 = colour
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Parent = parent
	return l
end

-- big white number with a thick plum outline (Pet Simulator's currency look)
local function bigNumber(parent: Instance): TextLabel
	local l = text(parent, "0", C.CreamPaper)
	local s = Instance.new("UIStroke")
	s.Color = C.InkPlum
	s.Thickness = 3
	s.Parent = l
	return l
end

-- 1234567 -> "1,234,567"
local function commas(n: number): string
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

local function headshot(parent: Instance, player: Player): ImageLabel
	local img = Instance.new("ImageLabel")
	img.BackgroundColor3 = C.PaperShade
	img.Image = "rbxthumb://type=AvatarHeadShot&id=" .. player.UserId .. "&w=150&h=150"
	img.Parent = parent
	return img
end

function Hud.init() end

function Hud.start()
	local player = Players.LocalPlayer
	local sg = Instance.new("ScreenGui")
	sg.Name = "Hud"
	sg.IgnoreGuiInset = true
	sg.ResetOnSpawn = false

	local column = Instance.new("Frame")
	column.Name = "LeftColumn"
	column.BackgroundTransparency = 1
	column.AnchorPoint = Vector2.new(0, 0.5)
	column.Position = UDim2.new(0, 10, 0.45, 0)
	column.Size = UDim2.fromOffset(240, 210)
	column.Parent = sg
	local touch = Device.prefersTouch()

	-- your face in a round frame (just the picture: the old ID card is gone)
	local badge = Instance.new("Frame")
	badge.Name = "Badge"
	badge.Size = UDim2.fromOffset(72, 72)
	badge.BackgroundColor3 = C.PostboxTeal
	edge(badge, 36, 3)
	badge.Parent = column
	local face = headshot(badge, player)
	face.AnchorPoint = Vector2.new(0.5, 0.5)
	face.Position = UDim2.fromScale(0.5, 0.5)
	face.Size = UDim2.new(1, -8, 1, -8)
	local fc = Instance.new("UICorner")
	fc.CornerRadius = UDim.new(0.5, 0)
	fc.Parent = face

	-- your Wing Power beside the badge (it replaced the level, 2026-11-22): a number that climbs
	-- as you train on the Sky Trampoline
	local wp = Instance.new("Frame")
	wp.Name = "WingPower"
	wp.Position = UDim2.fromOffset(80, 18)
	wp.Size = UDim2.fromOffset(150, 36)
	wp.BackgroundColor3 = C.PostboxTeal
	edge(wp, 18, 3)
	wp.Parent = column
	local wpText = text(wp, "WING 0", C.CreamPaper)
	wpText.TextXAlignment = Enum.TextXAlignment.Center
	wpText.Position = UDim2.fromOffset(0, 2)
	wpText.Size = UDim2.new(1, 0, 1, -4)
	wpText.ZIndex = 2
	local ls = Instance.new("UIStroke")
	ls.Color, ls.Thickness = C.InkPlum, 2
	ls.Parent = wpText
	local wpScale = Instance.new("UIScale")
	wpScale.Parent = wp
	local lastWp = nil
	local function showWing()
		local n = (player:GetAttribute("WingPower") :: number?) or 0
		wpText.Text = "WING " .. tostring(n) -- (the wing emoji doesn't render in Roblox)
		if lastWp and n > lastWp then -- a little pop each time it goes up
			wpScale.Scale = 1.12
			TweenService:Create(wpScale, TweenInfo.new(0.2), { Scale = 1 }):Play()
		end
		lastWp = n
	end
	player:GetAttributeChangedSignal("WingPower"):Connect(showWing)
	showWing()

	-- what a delivered order gave: a new island, when one opens
	Net.on("OrderRewards", function(r: any)
		local lines = {} -- no XP or level lines: Wing Power replaced the level (2026-11-22)
		if r.Island then
			table.insert(lines, string.upper(tostring(r.Island)) .. " island unlocked!")
		end
		for k, line in lines do
			task.delay((k - 1) * 1.4, function()
				local t = text(sg, line, if k == 1 then C.Butter else C.CreamPaper)
				t.TextXAlignment = Enum.TextXAlignment.Center
				t.AnchorPoint = Vector2.new(0.5, 0.5)
				t.Position = UDim2.fromScale(0.5, 0.3)
				t.Size = UDim2.fromOffset(460, 54)
				local st = Instance.new("UIStroke")
				st.Color, st.Thickness = C.InkPlum, 4
				st.Parent = t
				local u = Instance.new("UIScale")
				u.Scale = 0.3
				u.Parent = t
				TweenService:Create(u, POP, { Scale = 1 }):Play()
				task.wait(1.3)
				TweenService:Create(
					t,
					TweenInfo.new(0.3),
					{ TextTransparency = 1, Position = UDim2.fromScale(0.5, 0.26) }
				):Play()
				TweenService:Create(st, TweenInfo.new(0.3), { Transparency = 1 }):Play()
				task.wait(0.35)
				t:Destroy()
			end)
		end
	end)

	-- currency lines
	local function line(y: number, icon: GuiObject): TextLabel
		local row = Instance.new("Frame")
		row.BackgroundTransparency = 1
		row.Position = UDim2.fromOffset(0, y)
		row.Size = UDim2.fromOffset(240, 58)
		row.Parent = column
		icon.Position = UDim2.fromOffset(4, 0)
		icon.Size = UDim2.fromOffset(58, 58)
		icon.Parent = row
		local n = bigNumber(row)
		n.Position = UDim2.fromOffset(70, 4)
		n.Size = UDim2.new(1, -70, 1, -8)
		return n
	end
	local gem = Instance.new("ImageLabel")
	gem.BackgroundTransparency = 1
	gem.Image = GEM_SHEET
	gem.ImageRectOffset, gem.ImageRectSize = GEM_OFFSET, GEM_SIZE
	gem.ScaleType = Enum.ScaleType.Fit
	local gems = line(84, gem)

	-- a short "Coming soon" bubble next to a button that isn't built yet
	local function soon(b: GuiObject)
		local t = text(b, "Coming soon!", C.InkPlum)
		t.Name = "Soon"
		t.BackgroundTransparency = 0
		t.BackgroundColor3 = C.CreamPaper
		t.TextXAlignment = Enum.TextXAlignment.Center
		t.AnchorPoint = Vector2.new(1, 0.5)
		t.Position = UDim2.new(0, -8, 0.5, 0)
		t.Size = UDim2.fromOffset(120, 30)
		t.ZIndex = 5
		edge(t, 8, 2)
		task.delay(1.6, function()
			t:Destroy()
		end)
	end

	-- right edge: the big menu buttons (Pet Simulator's Rewards pill)
	local right = Instance.new("Frame")
	right.Name = "RightButtons"
	right.BackgroundTransparency = 1
	right.AnchorPoint = Vector2.new(1, 0.5)
	right.Position = UDim2.new(1, -10, 0.45, 0)
	right.Size = UDim2.fromOffset(124, 226)
	right.Parent = sg
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 10)
	list.HorizontalAlignment = Enum.HorizontalAlignment.Right
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = right
	for i, b in
		{
			{ "SHOP", C.StampRed },
			{ "INVENTORY", C.PostboxTeal }, -- rewards, items and vehicles all live here now (2026-11-21)
			{ "BABYDEX", Palette.Rarity.Epic },
			{ "REBIRTH", Palette.Rarity.Mythic },
		}
	do
		local btn = Instance.new("TextButton")
		btn.Name = b[1]
		btn.LayoutOrder = i
		btn.Size = UDim2.fromOffset(124, 46)
		btn.BackgroundColor3 = b[2]
		btn.Font = Enum.Font.FredokaOne
		btn.TextScaled = true
		btn.Text = b[1]
		btn.TextColor3 = C.CreamPaper
		btn.TextStrokeColor3 = C.InkPlum
		btn.TextStrokeTransparency = 0
		edge(btn, 14, 3)
		local pad = Instance.new("UIPadding")
		pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 10), UDim.new(0, 10)
		pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 10), UDim.new(0, 10)
		pad.Parent = btn
		btn.Parent = right
		btn.Activated:Connect(function()
			Sounds.play("Ui")
			if b[1] == "REBIRTH" then
				local Rebirth = require(script.Parent.Rebirth) :: any
				return task.spawn(Rebirth.show)
			end
			if b[1] == "INVENTORY" then
				local Bag = require(script.Parent.Bag) :: any
				return task.spawn(Bag.show)
			end
			if b[1] == "BABYDEX" then
				local Babydex = require(script.Parent.Babydex) :: any
				return task.spawn(Babydex.show)
			end
			if b[1] == "SHOP" then
				local GemShop = require(script.Parent.GemShop) :: any
				return task.spawn(GemShop.show)
			end
			if btn:FindFirstChild("Soon") == nil then
				soon(btn)
			end
		end)
	end

	-- bottom-left: invite friends (phones: under the left column, clear of the thumbstick)
	local invite = Instance.new("TextButton")
	invite.Name = "Invite"
	invite.AnchorPoint = if touch then Vector2.new(0, 0) else Vector2.new(0, 1)
	invite.Position = if touch then UDim2.fromOffset(0, 212) else UDim2.new(0, 10, 1, -10)
	invite.Size = UDim2.fromOffset(190, 52)
	invite.BackgroundColor3 = C.PostboxTeal
	invite.Text = ""
	edge(invite, 14, 3)
	invite.Parent = if touch then column else sg
	local it = bigNumber(invite)
	it.Text = "Invite friends!"
	it.TextXAlignment = Enum.TextXAlignment.Center
	it.Position = UDim2.fromOffset(8, 4)
	it.Size = UDim2.new(1, -16, 0, 26)
	local sub = text(invite, "You each get a vehicle", C.Butter)
	sub.TextXAlignment = Enum.TextXAlignment.Center
	sub.Position = UDim2.fromOffset(8, 30)
	sub.Size = UDim2.new(1, -16, 0, 16)
	invite.Activated:Connect(function()
		pcall(function()
			if SocialService:CanSendGameInviteAsync(player) then
				SocialService:PromptGameInvite(player)
			end
		end)
	end)

	-- sized by the screen's short side: ~0.65 on a phone, 1 on a laptop, ~1.3 on an iPad
	local scales = {}
	for _, g in { column, right } do
		local u = Instance.new("UIScale")
		u.Parent = g
		table.insert(scales, u)
	end
	local inviteScale = Instance.new("UIScale")
	inviteScale.Parent = invite
	local function fit()
		local v = workspace.CurrentCamera.ViewportSize
		local short = math.min(v.X, v.Y)
		local k = math.clamp(short / 700, 0.62, 1.35)
		for _, u in scales do
			u.Scale = k
		end
		inviteScale.Scale = if touch then 1 else k
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	fit()
	-- out on a delivery the screen belongs to the run: hide the menus
	local function inRun()
		local busy = player:GetAttribute("InRun") == true
		right.Visible = not busy
		-- Invite friends waits until you've done two deliveries
		invite.Visible = not busy and ((player:GetAttribute("Deliveries") or 0) :: number) >= 2
	end
	player:GetAttributeChangedSignal("InRun"):Connect(inRun)
	player:GetAttributeChangedSignal("Deliveries"):Connect(inRun)
	inRun()

	sg.Parent = player:WaitForChild("PlayerGui")
	local function show()
		local g = (player:GetAttribute("Tips") or 0) :: number
		-- gems go up when you're home from the run, not during it (2026-11-21)
		if not player:GetAttribute("InRun") then
			gems.Text = commas(g)
		end
	end
	for _, a in { "Tips", "InRun" } do
		player:GetAttributeChangedSignal(a):Connect(show)
	end
	show()
	-- the HUD shows itself a piece at a time on your first day (2026-11-21): your level and
	-- gems once your base is unlocked, stars, REBIRTH and BABYDEX once you've made a baby
	local function reveal()
		local day = player:GetAttribute("FirstDay") :: string?
		local unlocked = day ~= "Unlock"
		local baby = unlocked and day ~= "Letter" and day ~= "Build"
		badge.Visible, wp.Visible = unlocked, unlocked;
		(gems.Parent :: Frame).Visible = unlocked
		local rb, bd =
			right:FindFirstChild("REBIRTH") :: GuiObject?,
			right:FindFirstChild("BABYDEX") :: GuiObject?
		if rb and bd then
			rb.Visible, bd.Visible = baby, baby
		end
	end
	player:GetAttributeChangedSignal("FirstDay"):Connect(reveal)
	reveal()
end

return Hud
