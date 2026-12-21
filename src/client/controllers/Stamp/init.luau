--!strict
-- Stamp  (client controller)  GREYBOX (D28)
--
-- OWNS: the delivery results card (RunFinished), told as a tally rather than a total:
--   the order's gems count up, the medal is SLAPPED on like a rubber stamp with its x3,
--   the order x medal counts up, then the gems picked up on the run, then the TOTAL rolls up
--   with a final pop (and a souvenir line from the second delivery on). Each count ticks,
--   a little higher each time. Tap the card to close it early.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Net = require(ReplicatedStorage.Shared.net)
local Palette = require(ReplicatedStorage.Shared.config.Palette)
local Sounds = require(script.Parent.Parent.ui.Sounds)

local C = Palette.Core
local BACK = TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local SLAP = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In)

local Stamp = {}

local function text(
	parent: Instance,
	y: number,
	h: number,
	s: string,
	size: number,
	colour: Color3
): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Position, t.Size = UDim2.fromOffset(0, y), UDim2.new(1, 0, 0, h)
	t.Font, t.TextSize, t.TextColor3, t.Text = Enum.Font.FredokaOne, size, colour, s
	t.Parent = parent
	return t
end

-- a number rolling from `from` to `to` over `secs`, ticking higher as it goes
local function count(
	label: TextLabel,
	from: number,
	to: number,
	secs: number,
	fmt: string,
	pitch: number
)
	local ticks = math.clamp(math.floor(secs / 0.05), 1, 14)
	for i = 1, ticks do
		local k = i / ticks
		local eased = 1 - (1 - k) * (1 - k)
		label.Text = fmt:format(math.floor(from + (to - from) * eased + 0.5))
		Sounds.play("Tap", pitch + k * 0.5)
		task.wait(secs / ticks)
	end
	label.Text = fmt:format(to)
end

local function pop(obj: GuiObject, from: number)
	local sc = obj:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	sc.Scale = from
	sc.Parent = obj
	TweenService:Create(sc, BACK, { Scale = 1 }):Play()
end

local function show(result: any)
	Sounds.play("Paper")
	local sg = Instance.new("ScreenGui")
	sg.Name = "Stamp"
	sg.IgnoreGuiInset = true
	sg.DisplayOrder = 14
	local card = Instance.new("TextButton") -- a button so a tap closes it early
	card.AutoButtonColor = false
	card.Text = ""
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.47)
	card.Size = UDim2.fromOffset(360, 430)
	card.BackgroundColor3 = C.CreamPaper
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 18)
	local stroke = Instance.new("UIStroke", card)
	stroke.Color, stroke.Thickness = C.InkPlum, 4
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local fit = Instance.new("UIScale")
	fit.Parent = card
	local view = workspace.CurrentCamera.ViewportSize
	local scale = math.min(1, (view.Y - 40) / 440, (view.X - 32) / 360)

	local medal = tostring(result.Medal or "Late")
	local colour = (Palette.Medal :: any)[medal] or C.InkPlum
	local base = tonumber(result.Base) or 0
	local bonus = tonumber(result.Bonus) or 0
	local picked = tonumber(result.Gems) or 0
	local total = tonumber(result.Tips) or 0
	local after = base + bonus

	text(card, 14, 30, tostring(result.Line or "Delivered!"), 26, C.InkPlum)
	text(
		card,
		44,
		22,
		tostring(result.Baby) .. " · " .. tostring(result.House or ""),
		18,
		C.MutedPlum
	)
	-- the time, and the special boxes you brought home (2026-11-21)
	local boxes = tonumber(result.Boxes) or 0
	text(
		card,
		66,
		22,
		("%.1f s"):format(tonumber(result.Seconds) or 0)
			.. (
				if boxes > 0
					then ("   ·   %d special box%s"):format(boxes, if boxes == 1 then "" else "es")
					else ""
			),
		18,
		if boxes > 0 then C.TealPressed else C.MutedPlum
	)
	if type(result.SoClose) == "number" then
		text(card, 88, 22, ("Only %.1f s from gold!"):format(result.SoClose), 19, C.StampRed)
	end

	-- the rows, filled in one by one
	local function row(y: number, name: string, nameColour: Color3): TextLabel
		local l = text(card, y, 28, name, 21, nameColour)
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.Position, l.Size = UDim2.fromOffset(34, y), UDim2.new(1, -68, 0, 28)
		l.Visible = false
		local v = text(l, 0, 28, "", 24, C.InkPlum) -- the value, right-aligned on the same line
		v.TextXAlignment = Enum.TextXAlignment.Right
		v.Size = UDim2.fromScale(1, 1)
		return l
	end
	local orderRow = row(122, "Order", C.MutedPlum)
	local multRow = row(232, "Medal bonus", C.MutedPlum)
	local gemRow = row(266, "Gems picked up", C.MutedPlum)
	local function value(l: TextLabel): TextLabel
		return l:FindFirstChildOfClass("TextLabel") :: TextLabel
	end

	-- the medal stamp (slapped on between the order and the multiplied order)
	local stampWord =
		text(card, 150, 74, if medal == "Late" then "LATE" else medal:upper(), 64, colour)
	stampWord.Font = Enum.Font.LuckiestGuy
	stampWord.Rotation = -8
	stampWord.Visible = false
	local ss = Instance.new("UIStroke", stampWord)
	ss.Color, ss.Thickness = C.InkPlum, 3
	local times = text(card, 150, 74, "+" .. tostring(bonus), 40, C.InkPlum)
	times.Font = Enum.Font.LuckiestGuy
	times.TextXAlignment = Enum.TextXAlignment.Right
	times.Position, times.Size = UDim2.fromOffset(0, 168), UDim2.new(1, -26, 0, 50)
	times.Visible = false

	local line = Instance.new("Frame")
	line.BackgroundColor3 = C.PaperShade
	line.BorderSizePixel = 0
	line.Position, line.Size = UDim2.fromOffset(30, 304), UDim2.new(1, -60, 0, 3)
	line.Visible = false
	line.Parent = card
	local totalWord = text(card, 312, 24, "TOTAL", 20, C.MutedPlum)
	totalWord.Visible = false
	local totalNum = text(card, 334, 54, "0", 50, C.TealPressed)
	totalNum.Font = Enum.Font.LuckiestGuy
	totalNum.Visible = false
	local tn = Instance.new("UIStroke", totalNum)
	tn.Color, tn.Thickness = C.InkPlum, 2.5

	card.Parent = sg
	sg.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	fit.Scale = scale * 2
	TweenService:Create(fit, BACK, { Scale = scale }):Play()

	local closed = false
	local function close()
		if closed then
			return
		end
		closed = true
		TweenService:Create(fit, TweenInfo.new(0.2), { Scale = scale * 0.6 }):Play()
		task.delay(0.2, function()
			sg:Destroy()
		end)
	end
	card.Activated:Connect(close)

	task.spawn(function()
		task.wait(0.2)
		-- 1. the order's gems
		orderRow.Visible = true
		count(value(orderRow), 0, base, 0.3, "%d", 0.9)
		task.wait(0.1)
		-- 2. SLAP: the medal stamp, then its multiplier
		stampWord.Visible = true
		local st = Instance.new("UIScale")
		st.Scale = 3
		st.Parent = stampWord
		TweenService:Create(st, SLAP, { Scale = 1 }):Play()
		task.wait(0.16)
		Sounds.play("Body")
		card.Position = UDim2.new(0.5, 6, 0.47, 4) -- the card jolts under the stamp
		task.delay(0.06, function()
			card.Position = UDim2.new(0.5, -3, 0.47, -2)
		end)
		task.delay(0.12, function()
			card.Position = UDim2.fromScale(0.5, 0.47)
		end)
		task.wait(0.15)
		times.Visible = true
		pop(times, 2.4)
		Sounds.play("Face")
		task.wait(0.15)
		-- 3. the order x the medal
		multRow.Visible = true
		count(value(multRow), base, after, 0.35, "%d", 1.0)
		task.wait(0.1)
		-- 4. the gems picked up on the run
		gemRow.Visible = true
		count(value(gemRow), 0, picked, 0.3, "+%d", 1.1)
		task.wait(0.1)
		-- 5. the total
		line.Visible, totalWord.Visible, totalNum.Visible = true, true, true
		count(totalNum, 0, total, 0.45, "%d", 1.0)
		pop(totalNum, 1.5)
		Sounds.play("Win")
		task.wait(1.4)
		close()
	end)
end

function Stamp.init()
	Net.on("RunFinished", show)
end

function Stamp.start() end

return Stamp
