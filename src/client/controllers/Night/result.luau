--!strict
-- Night/result  (client)  Skullduggery
--
-- THE RESULT CARD'S INSIDE (Night/hud puts it on the torn slip under YOU WIN! / YOU LOSE). It was a
-- typed receipt of up to six lines (the user, 2026-12-23: "it's now too many words. So it's not easy
-- to read"), then one number on a bare slip ("That one is too simple... Check references"). Now laid
-- out as Murder Mystery 2's Round Ending Screen is, in our paper look:
--   * PICTURES on the left: the murderer's skull in their bone colour, crossed out if they were
--     caught, and the knife they did it with (worn skins get seen);
--   * THE TOTAL in a big dark plate: the doubloons, and the event's candy canes beside them;
--   * under it at most four SHORT ROWS, a word or two and a number, the biggest first.
-- The total counts up and the rows drop in one by one.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Bones = require(ReplicatedStorage.Shared.util.Bones)
local ClubConfig = require(ReplicatedStorage.Shared.config.Club)
local Cosmetics = require(ReplicatedStorage.Shared.config.Cosmetics)
local NightConfig = require(ReplicatedStorage.Shared.config.Night)
local Cane = require(script.Parent.Parent.Parent.ui.Cane)
local UiClub = require(script.Parent.Parent.Parent.ui.Club)
local picture = require(script.Parent.Parent.Wardrobe.picture)
local Gal = require(script.Parent.gallery)
local Paper = require(script.Parent.paper)

local Result = {}

Result.WIDTH = 640 -- the slip's, px at scale 1

local TALL = 180
local FACE_W, KNIFE_W = 138, 112
local GAP = 12
local PLATE_H = 60
local ROW_GAP = 3
local ROW_MOST = 55 -- a row alone or in a pair grows to fill the card, up to this
local ROWS = 4
local COUNT = 0.7 -- seconds the total takes to count up

local GREEN = Color3.fromHex("#2F7D46")
local GOLD = Color3.fromHex("#F2C14E")
local CLUB = Color3.fromHex("#9A6B0F")
local CASE = Color3.fromHex("#0F0B09")

local function make(class: string, props: { [string]: any }, parent: Instance?): any
	local i = Instance.new(class) :: any
	for k, v in props do
		i[k] = v
	end
	i.Parent = parent
	return i
end

local function words(parent: Instance, props: { [string]: any }): TextLabel
	local t = make("TextLabel", { BackgroundTransparency = 1, FontFace = Paper.LABEL }, nil)
	for k, v in props do
		t[k] = v
	end
	t.Parent = parent
	return t
end

local function boneHex(name: any): Color3
	for _, c in NightConfig.BoneColours do
		if c.name == name then
			return Color3.fromHex(c.hex)
		end
	end
	return Paper.WHITE
end

-- a picture's frame: a lit case with its name along the foot
local function case(
	parent: Instance,
	order: number,
	width: number,
	light: Color3,
	name: string
): Frame
	local f = make("Frame", {
		LayoutOrder = order,
		Size = UDim2.new(0, width, 1, 0),
		BackgroundColor3 = Paper.INK,
		BorderSizePixel = 0,
	}, parent)
	Gal.corner(f, 6)
	local shot = make("Frame", {
		Name = "Shot",
		Position = UDim2.fromOffset(4, 4),
		Size = UDim2.new(1, -8, 1, -36),
		BackgroundColor3 = CASE,
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, f)
	Gal.corner(shot, 4)
	local glow = make("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = light,
		BorderSizePixel = 0,
	}, shot)
	Gal.corner(glow, 4)
	make("UIGradient", {
		Rotation = -90,
		Transparency = NumberSequence.new(0.1, 0.8),
	}, glow)
	words(f, {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 6, 1, -3),
		Size = UDim2.new(1, -12, 0, 28),
		TextSize = 21,
		TextColor3 = Paper.WHITE,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = name,
	})
	return shot
end

export type View = { show: (data: any) -> (), hide: () -> () }

function Result.build(parent: Instance): View
	local holder = make("Frame", {
		Name = "Result",
		LayoutOrder = 2,
		Size = UDim2.new(1, 0, 0, TALL),
		BackgroundTransparency = 1,
		Visible = false,
	}, parent)
	local run = 0 -- (a newer card stops an older one's counting)
	local clubSaid = false -- (the Skull Club's row: once a visit)

	local function show(data: any)
		run += 1
		local mine = run
		holder:ClearAllChildren()
		make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			Padding = UDim.new(0, GAP),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}, holder)
		holder.Visible = true

		-- THE MURDERER
		local bone = boneHex(data.murdererColour)
		local shot = case(holder, 1, FACE_W, Paper.PAPER, tostring(data.murderer or "?"))
		local folder = ReplicatedStorage:FindFirstChild("Characters")
		local skeleton = folder and folder:FindFirstChild("Skeleton")
		if skeleton and skeleton:IsA("Model") then
			-- (the game's skeleton painted their colour, not their body: caught, it lies in pieces)
			local face = Paper.portrait(shot, skeleton)
			if face then
				Bones.paint(face, bone)
			end
		end
		if data.caught == true then
			for _, turn in { 45, -45 } do
				make("Frame", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.56),
					Size = UDim2.fromOffset(150, 13),
					Rotation = turn,
					BackgroundColor3 = Paper.RED_HI,
					BackgroundTransparency = 0.15,
					BorderSizePixel = 0,
					ZIndex = 3,
				}, shot)
			end
		end
		local ribbon = words(shot, {
			Size = UDim2.new(1, 0, 0, 25),
			BackgroundTransparency = 0,
			BackgroundColor3 = Paper.BLOOD,
			BorderSizePixel = 0,
			TextSize = 19,
			TextColor3 = Paper.WHITE,
			Text = if data.caught == true then "CAUGHT" else "MURDERER",
			ZIndex = 4,
		})
		Gal.corner(ribbon, 4)

		-- THEIR KNIFE
		local knife = Cosmetics.find("Knife", tostring(data.knife or ""))
			or Cosmetics.find("Knife", "Steel")
		if knife then
			picture(case(holder, 2, KNIFE_W, Paper.KRAFT, knife.name), "Knife", knife)
		end

		local side = make("Frame", {
			LayoutOrder = 3,
			Size = UDim2.new(1, -(FACE_W + KNIFE_W + GAP * 2), 1, 0),
			BackgroundTransparency = 1,
		}, holder)
		if data.spectator == true then
			-- (someone who only watched has no pay to show)
			words(side, {
				Size = UDim2.fromScale(1, 1),
				TextSize = 32,
				TextWrapped = true,
				TextColor3 = Paper.INK,
				Text = "YOU'RE IN\nTHE NEXT TOUR!",
			})
			return
		end

		-- THE TOTAL
		local plate = make("Frame", {
			Size = UDim2.new(1, 0, 0, PLATE_H),
			BackgroundColor3 = Paper.INK,
			BorderSizePixel = 0,
		}, side)
		Gal.corner(plate, 6)
		make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}, plate)
		local canes = if type(data.canes) == "table" then data.canes else nil
		local counting: { { label: TextLabel, to: number } } = {}
		local function sum(order: number, icon: any, size: number, colour: Color3, to: number)
			icon(plate, { LayoutOrder = order, Size = UDim2.fromOffset(size, size) })
			local label = words(plate, {
				LayoutOrder = order + 1,
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.fromScale(0, 1),
				TextSize = if canes then 42 else 50,
				TextColor3 = colour,
				Text = "+0",
			})
			table.insert(counting, { label = label, to = to })
		end
		local pay = data.doubloons or 0
		sum(1, Gal.coin, 72, GOLD, pay) -- (the coin's picture has a wide clear edge)
		if canes then
			make(
				"Frame",
				{ LayoutOrder = 3, Size = UDim2.fromOffset(6, 1), BackgroundTransparency = 1 },
				plate
			)
			sum(4, Cane.icon, 42, Paper.WHITE, canes.total or 0)
		end

		-- THE ROWS: the biggest first; what doesn't fit is added up as OTHER, so they make the total
		local rows: { { word: string, value: string, colour: Color3, cane: boolean? } } = {}
		local daily = if canes then canes.daily or 0 else 0
		local club = pay > 0 and daily == 0 and not clubSaid and UiClub.offered()
		local room = ROWS - (if daily > 0 or club then 1 else 0)
		local lines = table.clone(data.lines or {})
		table.sort(lines, function(a, b)
			return a[2] > b[2]
		end)
		local other = 0
		for k, l in lines do
			if k < room or #lines <= room then
				table.insert(rows, {
					word = string.upper(tostring(l[1])),
					value = "+" .. tostring(l[2]),
					colour = GREEN,
				})
			else
				other += l[2]
			end
		end
		if other > 0 then
			table.insert(rows, { word = "OTHER", value = "+" .. other, colour = GREEN })
		end
		if daily > 0 then
			table.insert(rows, {
				word = "FIRST TOUR TODAY",
				value = "+" .. daily,
				colour = Paper.BLOOD,
				cane = true,
			})
		elseif club then
			clubSaid = true
			table.insert(rows, {
				word = "SKULL CLUB GETS",
				value = string.format("+%s MORE", tostring(pay * (ClubConfig.pay - 1))),
				colour = CLUB,
			})
		end
		-- (a loss is a short list: what winning would have added fills it)
		if #rows == 1 and (data.winner == "Murderer") ~= (data.you == "Murderer") then
			local P = NightConfig.Pay
			table.insert(rows, {
				word = "WINNERS GOT",
				value = "+"
					.. (if data.winner == "Murderer" then P.murdererWins else P.innocentsWin),
				colour = Paper.FADED,
			})
		end
		local rowH = math.min(
			ROW_MOST,
			math.floor((TALL - PLATE_H - 6 - (#rows - 1) * ROW_GAP) / math.max(#rows, 1))
		)
		local size = math.clamp(math.floor(rowH * 0.8), 21, 30)
		local made = {}
		for k, r in rows do
			local row = make("Frame", {
				Position = UDim2.fromOffset(0, PLATE_H + 6 + (k - 1) * (rowH + ROW_GAP)),
				Size = UDim2.new(1, 0, 0, rowH),
				BackgroundColor3 = Paper.PAPER_LOW,
				BorderSizePixel = 0,
				Visible = false,
			}, side)
			Gal.corner(row, 4)
			words(row, {
				Position = UDim2.fromOffset(10, 0),
				Size = UDim2.new(1, -20, 1, 0),
				TextSize = size,
				TextColor3 = if r.colour == GREEN then Paper.INK else r.colour,
				TextXAlignment = Enum.TextXAlignment.Left,
				Text = r.word,
			})
			words(row, {
				Position = UDim2.fromOffset(10, 0),
				Size = UDim2.new(1, if r.cane then -44 else -20, 1, 0),
				TextSize = size + 2,
				TextColor3 = r.colour,
				TextXAlignment = Enum.TextXAlignment.Right,
				Text = r.value,
			})
			if r.cane then
				Cane.icon(row, {
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, -8, 0.5, 0),
					Size = UDim2.fromOffset(22, 22),
				})
			end
			table.insert(made, row)
		end

		task.spawn(function()
			local began = os.clock()
			while run == mine do
				local a = math.min((os.clock() - began) / COUNT, 1)
				for _, c in counting do
					c.label.Text = string.format("+%d", math.floor(c.to * (1 - (1 - a) ^ 2) + 0.5))
				end
				for k, row in made do
					row.Visible = a >= k / (#made + 1)
				end
				if a >= 1 then
					return
				end
				task.wait()
			end
		end)
	end

	return {
		show = show,
		hide = function()
			run += 1
			holder.Visible = false
			holder:ClearAllChildren()
		end,
	}
end

return Result
