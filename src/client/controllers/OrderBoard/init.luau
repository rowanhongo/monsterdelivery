--!strict
-- OrderBoard  (client controller)
--
-- OWNS: the order board, opened by tapping your pod's ORDERS chute (its "Orders" prompt).
--   Two pages on one pinned sheet:
--   * Islands: one picture tile per island, scrolled sideways. Locked ones are shaded with
--     "Level 5". Tap one to see its orders.
--   * An island's orders: one card per order (family, gems, ACCEPT / DONE / Busy) and
--     "< Islands" back to the picker.
--   Every board is dealt again on a shared countdown (shown on the top bar); a taken
--   order shows Done until then. New cards arrive face down and flip on a tap. The board opens on the
--   island you looked at last (a new player: the first one). (Orders service.)

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Net = require(ReplicatedStorage.Shared.net)
local Menu = require(script.Parent.Parent.ui.Menu)
local Sounds = require(script.Parent.Parent.ui.Sounds)
local Palette = require(ReplicatedStorage.Shared.config.Palette)
local BabyLook = require(ReplicatedStorage.Shared.util.BabyLook)

local C = Palette.Core
local ISLAND_COLOUR = Palette.OrderIsland :: any
local player = Players.LocalPlayer
local POP = TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local GEM_SHEET = "rbxassetid://89148085552985"

local OrderBoard = {}

local gui: ScreenGui
local open: Frame? = nil
local lastIsland = 1 -- the island page the board opens on

local function round(p: GuiObject, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = p
end

local function outline(p: GuiObject, t: number)
	local s = Instance.new("UIStroke")
	s.Color = C.InkPlum
	s.Thickness = t
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = p
end

local function inked(p: GuiObject, t: number)
	local s = Instance.new("UIStroke")
	s.Color, s.Thickness = C.InkPlum, t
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

local function close()
	if open then
		open:Destroy()
		open = nil
	end
end

local function card(parent: Instance, o: any, order: number, colour: Color3): Frame
	-- the grid cell holds the face (and, for a new batch, a back that flips away)
	local cell = Instance.new("Frame")
	cell.LayoutOrder = order
	cell.BackgroundTransparency = 1
	cell.Parent = parent
	local f = Instance.new("Frame")
	f.Name = "Face"
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.5)
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundColor3 = C.CreamPaper
	round(f, 14)
	outline(f, 3)
	f.Parent = cell
	local strip = Instance.new("Frame")
	strip.Size = UDim2.new(1, 0, 0, 12)
	strip.BackgroundColor3 = colour
	round(strip, 12)
	strip.Parent = f
	local fam = label(f, "The " .. tostring(o.Family) .. " family", C.InkPlum)
	fam.Position = UDim2.fromOffset(8, 20)
	fam.Size = UDim2.new(1, -16, 0, 26)
	local gem = Instance.new("ImageLabel")
	gem.BackgroundTransparency = 1
	gem.Image = GEM_SHEET
	gem.ImageRectOffset, gem.ImageRectSize = Vector2.new(16, 168), Vector2.new(232, 200)
	gem.ScaleType = Enum.ScaleType.Fit
	gem.Position = UDim2.fromOffset(12, 54)
	gem.Size = UDim2.fromOffset(30, 30)
	gem.Parent = f
	-- "+500" in green: gems you EARN, not a price (a kid read the bare number as a cost)
	local pay = label(f, "+" .. tostring(o.Gems), Palette.Feedback.Good)
	local ps = Instance.new("UIStroke")
	ps.Color = C.InkPlum
	ps.Thickness = 2
	ps.Parent = pay
	pay.TextXAlignment = Enum.TextXAlignment.Left
	pay.Position = UDim2.fromOffset(48, 56)
	pay.Size = UDim2.new(1, -116, 0, 26)
	-- the baby they want, small, so you know what you're making before the workshop
	if o.Want then
		local vp = Instance.new("ViewportFrame")
		vp.AnchorPoint = Vector2.new(1, 0)
		vp.Position = UDim2.new(1, -8, 0, 44)
		vp.Size = UDim2.fromOffset(56, 56)
		vp.BackgroundColor3 = C.PaperShade
		vp.Ambient = C.PaperShade
		vp.LightColor = C.CreamPaper
		vp.LightDirection = Vector3.new(-0.6, -1, -0.4)
		round(vp, 10)
		vp.Parent = f
		local cam = Instance.new("Camera")
		cam.FieldOfView = 30
		cam.CFrame = CFrame.lookAt(Vector3.new(0, 1.2, -9), Vector3.new(0, 0.3, 0))
		cam.Parent = vp
		vp.CurrentCamera = cam
		local want = table.clone(o.Want)
		want.Body = want.Body or "Round"
		local ok, model = pcall(BabyLook.build, want)
		if ok and model then
			model.Parent = vp
		end
	end
	local b = Instance.new("TextButton")
	b.AnchorPoint = Vector2.new(0.5, 1)
	b.Position = UDim2.new(0.5, 0, 1, -8)
	b.Size = UDim2.new(1, -16, 0, 40)
	b.Font = Enum.Font.FredokaOne
	b.TextScaled = true
	b.TextColor3 = C.CreamPaper
	b.TextStrokeColor3 = C.InkPlum
	b.TextStrokeTransparency = 0
	round(b, 10)
	outline(b, 2)
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 7), UDim.new(0, 7)
	pad.Parent = b
	b.Parent = f
	if o.Done then
		b.Text = "Done!"
		b.BackgroundColor3 = C.MutedPlum
		b.AutoButtonColor = false
		fam.TextColor3 = C.MutedPlum
		-- greyed out under a big green tick: this one's already delivered
		local veil = Instance.new("Frame")
		veil.Size = UDim2.fromScale(1, 1)
		veil.BackgroundColor3 = C.PaperShade
		veil.BackgroundTransparency = 0.3
		veil.ZIndex = 5
		round(veil, 14)
		veil.Parent = f
		for _, bar in { { 0.36, 0.5, 0.26, 45 }, { 0.56, 0.42, 0.48, -55 } } do
			local k = Instance.new("Frame")
			k.BackgroundColor3 = Palette.Feedback.Good
			k.BorderSizePixel = 0
			k.AnchorPoint = Vector2.new(0.5, 0.5)
			k.Position = UDim2.fromScale(bar[1], bar[2])
			k.Size = UDim2.new(bar[3], 0, 0, 16)
			k.Rotation = bar[4]
			k.ZIndex = 6
			round(k, 8)
			outline(k, 3)
			k.Parent = veil
		end
	elseif player:GetAttribute("HasOrder") then
		b.Text = "Busy"
		b.BackgroundColor3 = C.MutedPlum
		b.AutoButtonColor = false
	else
		b.Text = "ACCEPT"
		b.BackgroundColor3 = C.PostboxTeal
		b.Activated:Connect(function()
			Sounds.play("Accept")
			Net.fire("TakeOrder", o.Id)
			close()
		end)
	end
	return cell
end

-- A new batch arrives face down (D79): tap any card and they all flip over in a quick wave.
local seen: { [number]: boolean } = {} -- order ids already revealed
-- every back is the island's colour with a "?"; only a faint pattern tells them apart
-- (placeholder art until the proper UI pass)
local PATTERNS = { "plain", "stripes", "dots", "ring", "bars", "corners" }
local function pattern(b: GuiObject, kind: string)
	local function bit(x: UDim2, size: UDim2, r: number?)
		local f = Instance.new("Frame")
		f.BorderSizePixel = 0
		f.BackgroundColor3 = C.CreamPaper
		f.BackgroundTransparency = 0.6
		f.Position, f.Size = x, size
		if r then
			round(f, r)
		end
		f.Parent = b
		return f
	end
	if kind == "stripes" then -- three lines across the top
		for i = 1, 3 do
			bit(UDim2.new(0, 14, 0, 10 + i * 9), UDim2.new(1, -28, 0, 3))
		end
	elseif kind == "dots" then -- a row of dots along the top
		for i = 0, 4 do
			bit(UDim2.new(0.1 + i * 0.18, -4, 0, 16), UDim2.fromOffset(8, 8), 4)
		end
	elseif kind == "ring" then -- a thin inner border
		local f = bit(UDim2.fromOffset(8, 8), UDim2.new(1, -16, 1, -16), 10)
		f.BackgroundTransparency = 1
		local s = Instance.new("UIStroke")
		s.Color = C.CreamPaper
		s.Transparency = 0.5
		s.Thickness = 2
		s.Parent = f
	elseif kind == "bars" then -- two lines down the sides
		bit(UDim2.new(0, 12, 0, 14), UDim2.new(0, 3, 1, -60))
		bit(UDim2.new(1, -15, 0, 14), UDim2.new(0, 3, 1, -60))
	elseif kind == "corners" then -- a dot in each top corner
		bit(UDim2.fromOffset(12, 12), UDim2.fromOffset(10, 10), 5)
		bit(UDim2.new(1, -22, 0, 12), UDim2.fromOffset(10, 10), 5)
	end
end
local function faceDown(cells: { Frame }, ids: { number }, colour: Color3)
	local backs = {}
	local flipped = false
	local function flipAll()
		if flipped then
			return
		end
		flipped = true
		for _, id in ids do
			seen[id] = true
		end
		for k, cell in cells do
			task.delay((k - 1) * 0.2, function() -- spaced so each flick is heard
				local back, face = backs[k], cell:FindFirstChild("Face") :: Frame?
				if back == nil or face == nil then
					return
				end
				Sounds.play("Flip") -- one flick per card, so the wave ripples
				local half = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				local tw = TweenService:Create(back, half, { Size = UDim2.fromScale(0, 1) })
				tw:Play()
				tw.Completed:Wait()
				back:Destroy()
				face.Size = UDim2.fromScale(0, 1)
				face.Visible = true
				TweenService:Create(
					face,
					TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
					{ Size = UDim2.fromScale(1, 1) }
				):Play()
			end)
		end
	end
	for k, cell in cells do
		local face = cell:FindFirstChild("Face") :: Frame?
		if face then
			face.Visible = false
		end
		local b = Instance.new("TextButton")
		b.Name = "Back"
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		b.Position = UDim2.fromScale(0.5, 0.5)
		b.Size = UDim2.fromScale(1, 1)
		b.BackgroundColor3 = colour
		b.Font = Enum.Font.FredokaOne
		b.TextSize = 54
		b.Text = "?"
		b.TextColor3 = C.Butter
		b.TextStrokeColor3 = C.InkPlum
		b.TextStrokeTransparency = 0
		pattern(b, PATTERNS[(k - 1) % #PATTERNS + 1])
		round(b, 14)
		outline(b, 3)
		b.Activated:Connect(flipAll)
		-- some players don't know to tap the backs
		local hint = Instance.new("TextLabel")
		hint.BackgroundTransparency = 1
		hint.AnchorPoint = Vector2.new(0.5, 1)
		hint.Position = UDim2.new(0.5, 0, 1, -8)
		hint.Size = UDim2.new(1, -12, 0, 24)
		hint.Font = Enum.Font.FredokaOne
		hint.TextSize = 20
		hint.Text = "TAP TO FLIP"
		hint.TextColor3 = C.Butter
		hint.Parent = b
		b.Parent = cell
		backs[k] = b
	end
	-- a pointing hand taps the first card, slides to the next and taps, then the third, then goes
	local gui = backs[1] and backs[1]:FindFirstAncestorOfClass("ScreenGui")
	if gui then
		local hand = Instance.new("TextLabel")
		hand.Name = "TapFinger"
		hand.BackgroundTransparency = 1
		hand.AnchorPoint = Vector2.new(0.3, 0)
		hand.Size = UDim2.fromOffset(56, 56)
		hand.Font = Enum.Font.FredokaOne
		hand.TextScaled = true
		hand.Text = "\u{1F446}"
		hand.ZIndex = 50
		hand.Parent = gui
		local function spot(k: number, dip: number): UDim2
			local card = backs[k]
			local at = card.AbsolutePosition
				- gui.AbsolutePosition
				+ card.AbsoluteSize * Vector2.new(0.5, 0.45)
			return UDim2.fromOffset(at.X, at.Y + 12 - dip * 12)
		end
		task.spawn(function()
			hand.Position = spot(1, 0)
			for k = 1, math.min(3, #backs) do
				if flipped or hand.Parent == nil then
					break
				end
				if k > 1 then
					local tw = TweenService:Create(
						hand,
						TweenInfo.new(0.45, Enum.EasingStyle.Sine),
						{ Position = spot(k, 0) }
					)
					tw:Play()
					tw.Completed:Wait()
				end
				for _, d in { 1, 0 } do -- the click: pressed down, then back up
					local tw =
						TweenService:Create(hand, TweenInfo.new(0.15, Enum.EasingStyle.Quad), {
							Position = spot(k, d),
							Size = UDim2.fromOffset(56 - d * 8, 56 - d * 8),
						})
					tw:Play()
					tw.Completed:Wait()
				end
				task.wait(0.2)
			end
			hand:Destroy()
		end)
	end
end

-- an island's picture tile on the picker: sky, sea, a round hill in the island's colour
local function tile(parent: Instance, isl: any, i: number, pick: (number) -> ())
	local b = Instance.new("TextButton")
	b.LayoutOrder = i
	b.Size = UDim2.new(0, 250, 1, -18)
	b.Text = ""
	b.AutoButtonColor = not isl.Locked
	b.BackgroundColor3 = Palette.Sky.BlushHaze
	round(b, 18)
	outline(b, 4)
	b.Parent = parent
	local sea = Instance.new("Frame")
	sea.AnchorPoint = Vector2.new(0, 1)
	sea.Position = UDim2.fromScale(0, 1)
	sea.Size = UDim2.fromScale(1, 0.4)
	sea.BackgroundColor3 = Palette.Rarity.Rare
	round(sea, 18)
	sea.Parent = b
	local hill = Instance.new("Frame")
	hill.AnchorPoint = Vector2.new(0.5, 0.5)
	hill.Position = UDim2.fromScale(0.5, 0.64)
	hill.Size = UDim2.fromScale(0.78, 0.42)
	hill.BackgroundColor3 = ISLAND_COLOUR[isl.Name] or C.PostboxTeal
	round(hill, 200)
	outline(hill, 3)
	hill.Parent = b
	local name = label(b, string.upper(tostring(isl.Name)), C.CreamPaper)
	name.Position = UDim2.fromOffset(10, 14)
	name.Size = UDim2.new(1, -20, 0, 42)
	inked(name, 3)
	if isl.Locked then
		local shade = Instance.new("Frame")
		shade.Size = UDim2.fromScale(1, 1)
		shade.BackgroundColor3 = C.InkPlum
		shade.BackgroundTransparency = 0.45
		shade.ZIndex = 2
		round(shade, 18)
		shade.Parent = b
		local need = label(b, "NOT UNLOCKED", C.Butter)
		need.ZIndex = 3
		need.AnchorPoint = Vector2.new(0.5, 0.5)
		need.Position = UDim2.fromScale(0.5, 0.62)
		need.Size = UDim2.new(1, -40, 0, 46)
		inked(need, 3)
	else
		b.Activated:Connect(function()
			pick(i)
		end)
	end
end

local function show()
	close()
	local r = Net.invoke("GetOrders")
	if not r.Ok then
		return
	end
	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.52)
	holder.Size = UDim2.fromOffset(640, 440)
	holder.Parent = gui
	Sounds.play("Board")
	open = holder
	local scale = Instance.new("UIScale")
	scale.Scale = 0.3
	scale.Parent = holder
	local v = workspace.CurrentCamera.ViewportSize
	local fit = math.min(1.2, (v.X - 24) / 640, (v.Y - 90) / 440)
	TweenService:Create(scale, POP, { Scale = fit }):Play()
	local page = Instance.new("Frame")
	page.Size = UDim2.fromScale(1, 1)
	page.BackgroundColor3 = C.CreamPaper
	round(page, 22)
	outline(page, 4)
	page.Parent = holder
	local title = label(page, "", C.StampRed)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Position = UDim2.fromOffset(24, 14)
	title.Size = UDim2.fromOffset(240, 44)
	inked(title, 2)
	local back = Instance.new("TextButton")
	back.Position = UDim2.fromOffset(20, 16)
	back.Size = UDim2.fromOffset(140, 42)
	back.BackgroundColor3 = C.Butter
	back.Font = Enum.Font.FredokaOne
	back.TextScaled = true
	back.Text = "< Islands"
	back.TextColor3 = C.InkPlum
	round(back, 12)
	outline(back, 3)
	local bp = Instance.new("UIPadding")
	bp.PaddingTop, bp.PaddingBottom = UDim.new(0, 6), UDim.new(0, 6)
	bp.Parent = back
	back.Parent = page
	local x = Instance.new("TextButton")
	x.AnchorPoint = Vector2.new(1, 0)
	x.Position = UDim2.new(1, -14, 0, 14)
	x.Size = UDim2.fromOffset(44, 44)
	x.BackgroundColor3 = C.StampRed
	x.Font = Enum.Font.FredokaOne
	x.TextScaled = true
	x.Text = "X"
	x.TextColor3 = C.CreamPaper
	round(x, 12)
	outline(x, 3)
	x.Parent = page
	x.Activated:Connect(function()
		Sounds.play("Ui")
		close()
	end)
	Menu.mark(holder)
	-- when the next batch of orders comes in (2026-11-22: moved here off the top bar)
	local when = Instance.new("Frame")
	when.BackgroundColor3 = C.PaperShade
	when.AnchorPoint = Vector2.new(1, 0)
	when.Position = UDim2.new(1, -70, 0, 14)
	when.Size = UDim2.fromOffset(130, 44)
	round(when, 10)
	outline(when, 3)
	when.Parent = page
	local cap = label(when, "NEW ORDERS", C.MutedPlum)
	cap.Position = UDim2.fromOffset(0, 3)
	cap.Size = UDim2.new(1, 0, 0, 13)
	local clock = label(when, "", C.StampRed)
	clock.Position = UDim2.fromOffset(0, 16)
	clock.Size = UDim2.new(1, 0, 1, -19)
	task.spawn(function()
		while holder.Parent do
			local left = math.max(
				0,
				((workspace:GetAttribute("OrdersEnd") or 0) :: number)
					- workspace:GetServerTimeNow()
			)
			local secs = math.floor(left)
			clock.Text = string.format("%d:%02d", secs // 60, secs % 60)
			task.wait(0.25)
		end
	end)
	local body = Instance.new("Frame")
	body.BackgroundTransparency = 1
	body.Position = UDim2.fromOffset(20, 70)
	body.Size = UDim2.new(1, -40, 1, -86)
	body.Parent = page

	local ordersPage: (number) -> ()
	local function islandsPage()
		body:ClearAllChildren()
		back.Visible = false
		title.Position = UDim2.fromOffset(24, 14)
		title.Text = "ISLANDS"
		title.TextColor3 = C.StampRed
		local row = Instance.new("ScrollingFrame")
		row.BackgroundTransparency = 1
		row.BorderSizePixel = 0
		row.Size = UDim2.fromScale(1, 1)
		row.CanvasSize = UDim2.new()
		row.AutomaticCanvasSize = Enum.AutomaticSize.X
		row.ScrollingDirection = Enum.ScrollingDirection.X
		row.ScrollBarThickness = 6
		row.ScrollBarImageColor3 = C.InkPlum
		row.Parent = body
		local list = Instance.new("UIListLayout")
		list.FillDirection = Enum.FillDirection.Horizontal
		list.Padding = UDim.new(0, 16)
		list.SortOrder = Enum.SortOrder.LayoutOrder
		list.Parent = row
		local pad = Instance.new("UIPadding")
		pad.PaddingTop, pad.PaddingLeft, pad.PaddingRight =
			UDim.new(0, 6), UDim.new(0, 6), UDim.new(0, 6)
		pad.Parent = row
		for i, isl in r.Islands do
			tile(row, isl, i, ordersPage)
		end
	end
	function ordersPage(i: number)
		local isl = r.Islands[i]
		if isl == nil or isl.Locked then
			return islandsPage()
		end
		lastIsland = i
		body:ClearAllChildren()
		back.Visible = true
		title.Position = UDim2.fromOffset(176, 14)
		title.Text = string.upper(tostring(isl.Name))
		title.TextColor3 = ISLAND_COLOUR[isl.Name] or C.StampRed
		local grid = Instance.new("ScrollingFrame")
		grid.BackgroundTransparency = 1
		grid.BorderSizePixel = 0
		grid.Size = UDim2.fromScale(1, 1)
		grid.CanvasSize = UDim2.new()
		grid.AutomaticCanvasSize = Enum.AutomaticSize.Y
		grid.ScrollBarThickness = 6
		grid.ScrollBarImageColor3 = C.InkPlum
		grid.Parent = body
		local layout = Instance.new("UIGridLayout")
		layout.CellSize = UDim2.fromOffset(186, 150)
		layout.CellPadding = UDim2.fromOffset(12, 12)
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Parent = grid
		local pad = Instance.new("UIPadding")
		pad.PaddingTop, pad.PaddingLeft = UDim.new(0, 4), UDim.new(0, 4)
		pad.Parent = grid
		local cells, ids = {}, {}
		for k, o in isl.Orders do
			local c = card(grid, o, k, ISLAND_COLOUR[isl.Name] or C.PostboxTeal)
			if not seen[o.Id] and not o.Done then
				table.insert(cells, c)
				table.insert(ids, o.Id)
			end
		end
		if #cells > 0 then
			faceDown(cells, ids, ISLAND_COLOUR[isl.Name] or C.PostboxTeal)
		end
	end
	back.Activated:Connect(islandsPage)
	ordersPage(lastIsland)
end

function OrderBoard.init()
	gui = Instance.new("ScreenGui")
	gui.Name = "OrderBoard"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 18
	gui.Parent = player:WaitForChild("PlayerGui")
	ProximityPromptService.PromptTriggered:Connect(function(p)
		if p.ActionText ~= "Orders" then
			return
		end
		local pods = workspace:FindFirstChild("Pods")
		local mine = pods and pods:FindFirstChild("Pod" .. tostring(player:GetAttribute("Pod")))
		if mine and p:IsDescendantOf(mine) then
			task.spawn(show)
		end
	end)
	-- new orders in: your mailbox calls you over (a hop and a glow; no sound since 2026-11-22)
	-- until you open it, then rests until the next batch (2026-11-22: it replaced the arrows)
	local seenEnd: number? = nil
	local box: Model?, rest: CFrame?, glow: Highlight?
	local function stopCalling()
		seenEnd = workspace:GetAttribute("OrdersEnd") :: number?
		if box and rest then
			box:PivotTo(rest)
		end
		if glow then
			glow:Destroy()
			glow = nil
		end
	end
	ProximityPromptService.PromptTriggered:Connect(function(p)
		if p.ActionText == "Orders" then
			stopCalling()
		end
	end)
	RunService.RenderStepped:Connect(function()
		local pods = workspace:FindFirstChild("Pods")
		local pod = pods and pods:FindFirstChild("Pod" .. tostring(player:GetAttribute("Pod")))
		local chute = pod and pod:FindFirstChild("MailChute", true)
		local tray = chute and chute:FindFirstChild("Tray")
		local pr = tray and tray:FindFirstChildOfClass("ProximityPrompt")
		local m = chute and chute:FindFirstChild("Mailbox")
		if m ~= box then -- a new pod (or none): forget the old mailbox
			if glow then
				glow:Destroy()
				glow = nil
			end
			box, rest = nil, nil
			if m and m:IsA("Model") then
				box, rest = m, m:GetPivot()
			end
		end
		if
			box == nil
			or rest == nil
			or pr == nil
			or not pr.Enabled
			or workspace:GetAttribute("OrdersEnd") == seenEnd
			or player:GetAttribute("HasOrder")
			or player:GetAttribute("InRun")
			or player:GetAttribute("FirstDay") == "Unlock"
		then
			if glow then -- stepped away: sit still until you come back
				(box :: Model):PivotTo(rest :: CFrame)
				glow:Destroy()
				glow = nil
			end
			return
		end
		if glow == nil then
			glow = Instance.new("Highlight")
			glow.FillColor = C.Butter
			glow.OutlineColor = C.Butter
			glow.DepthMode = Enum.HighlightDepthMode.Occluded
			glow.Parent = box
		end
		local now = os.clock()
		local g = glow :: Highlight
		g.FillTransparency = 0.55 + math.sin(now * 4) * 0.2
		-- a hop every 1.4s, then still
		local t = (now % 1.4) / 0.45
		if t < 1 then
			box:PivotTo(rest * CFrame.new(0, math.sin(t * math.pi) * 1.2, 0))
		else
			box:PivotTo(rest)
		end
	end)
	Net.on("OrdersUpdated", function()
		if open then
			task.spawn(show) -- the board changed while it's up: refresh it
		end
	end)
	UserInputService.InputBegan:Connect(function(io, used)
		if not used and io.KeyCode == Enum.KeyCode.Escape then
			close()
		end
	end)
end

-- for other screens (Studio test hooks): open the board
OrderBoard.show = show

return OrderBoard
