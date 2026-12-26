--!strict
-- Night/targets  Skullduggery
--
-- TARGETED. At the reveal, once the sights' red lines are up (Night/laser), a sheet of the tour's
-- paper slides in on the right (the user, 2026-12-10: "there should be a few seconds where it shows
-- you like targeted by so and so... so that people can now know and prepare their game plan
-- against them... Just have nice small pop up on the side"; then: "redesigned well and have our
-- paper look"). TARGETED in ransom letters across its top edge, a torn foot (Paper.window, the
-- Predict panel's look), and a line for each guest someone pointed at: their skull's photo on their
-- bone colour, their name, and TARGETED BY with a small photo of each shooter (the user,
-- 2026-12-10: "instead of the name, have smaller icons, just the picture"). Most-targeted first; the one about to be shot stamped SHOT; you are YOU. It stays
-- through the volley and goes with the verdict, so who shot whom can be read after the bang too.
-- services/Night sends who points at whom with the "shot" event.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.config.Night)
local Paper = require(script.Parent.paper)
local S = require(script.Parent.state)

local Targets = {}

local W = 300 -- the sheet's width
local SIDE = 18 -- its margin inside
local PHOTO = 54
local TEXT_X = SIDE + PHOTO + 12 -- where a line's words start
local MINI = 28 -- a shooter's photo
local MINI_GAP = 5
local TOP = 34 -- under the ransom title
local FOOT = 24 -- over the torn edge
local MOST = 6 -- lines at most (the rest: "+n more")
local BOARD_TOP = 92 -- the board's top edge: room for the title
local BOARD_TOP_PHONE = -20 -- (up beside the clock: a short screen left its words too small to read)
local IN_AFTER = 0.6 -- s after the reveal: the red lines are up first
local STAGGER = 0.12 -- s between lines

local function make(class: string, props: { [string]: any }, parent: Instance?): any
	local i = Instance.new(class)
	for k, v in props do
		(i :: any)[k] = v
	end
	if parent then
		i.Parent = parent
	end
	return i
end

local function colourOf(name: any): Color3
	for _, c in Config.BoneColours do
		if c.name == name then
			return Color3.fromHex(c.hex)
		end
	end
	return Paper.WHITE
end

local function nameOf(m: Model): string
	local p = Players:GetPlayerFromCharacter(m)
	return string.upper(if p then p.DisplayName else m.Name)
end

function Targets.start()
	local player = Players.LocalPlayer
	local gui = make("ScreenGui", {
		Name = "Targeted",
		ResetOnSpawn = false,
		DisplayOrder = 30,
	}, player:WaitForChild("PlayerGui"))

	local board: Frame? = nil
	local stamp = 0

	local function clear()
		stamp += 1
		local b = board
		board = nil
		if b then
			TweenService:Create(
				b,
				TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{ Position = UDim2.new(1, W + 40, 0, BOARD_TOP) }
			):Play()
			game:GetService("Debris"):AddItem(b, 0.3)
		end
	end

	-- one guest's line: their photo, name, and who targeted them (tape strips), from y = 0;
	-- returns how tall it is
	local function line(parent: Frame, target: Model, by: { Model }, doomed: boolean): number
		local mine = target == player.Character
		local tint = colourOf(target:GetAttribute("BoneColour"))
		-- the photo: a white print, the skull on its bone colour
		local print = make("Frame", {
			Name = "Photo",
			Position = UDim2.fromOffset(SIDE, 2),
			Size = UDim2.fromOffset(PHOTO, PHOTO),
			BackgroundColor3 = Paper.WHITE,
			BorderSizePixel = 0,
		}, parent)
		make("UIStroke", {
			Color = Paper.INK,
			Thickness = 2,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}, print)
		local shot = make("Frame", {
			Position = UDim2.fromOffset(4, 4),
			Size = UDim2.new(1, -8, 1, -8),
			BackgroundColor3 = tint,
			BorderSizePixel = 0,
		}, print)
		make("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(0.5, 0.5, 0.5)),
		}, shot)
		Paper.portrait(shot, target)
		-- the name (room kept for the stamp)
		Paper.words(parent, {
			Position = UDim2.fromOffset(TEXT_X, 0),
			Size = UDim2.fromOffset(W - TEXT_X - SIDE - (if doomed then 58 else 0), 22),
			FontFace = Paper.LABEL,
			TextSize = 19,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			TextColor3 = if mine then Paper.BLOOD else Paper.INK,
			Text = if mine then "YOU" else nameOf(target),
		})
		if doomed then
			local s = Paper.stamp(parent, "SHOT", {
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -SIDE, 0, 0),
				ZIndex = 4,
			})
			make("UIScale", { Scale = 0.55 }, s)
		end
		Paper.words(parent, {
			Position = UDim2.fromOffset(TEXT_X, 22),
			Size = UDim2.fromOffset(120, 13),
			FontFace = Paper.LABEL,
			TextSize = 11,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Paper.BLOOD,
			Text = "TARGETED BY",
		})
		-- a small photo of each shooter (yours ringed red), wrapped to the sheet
		local x, y = TEXT_X, 37
		for _, m in by do
			if x + MINI > W - SIDE and x > TEXT_X then
				x, y = TEXT_X, y + MINI + MINI_GAP
			end
			local mini = make("Frame", {
				Name = "By",
				Position = UDim2.fromOffset(x, y),
				Size = UDim2.fromOffset(MINI, MINI),
				BackgroundColor3 = colourOf(m:GetAttribute("BoneColour")),
				BorderSizePixel = 0,
			}, parent)
			make("UIStroke", {
				Color = if m == player.Character then Paper.BLOOD else Paper.INK,
				Thickness = if m == player.Character then 2.5 else 1.5,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}, mini)
			make("UIGradient", {
				Rotation = 90,
				Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(0.5, 0.5, 0.5)),
			}, mini)
			Paper.portrait(mini, m)
			x += MINI + MINI_GAP
		end
		return math.max(PHOTO + 4, y + MINI + 2)
	end

	local function show(order: { Model }, by: { [Model]: { Model } }, doomed: Model?)
		local mine = stamp
		local holder = make("Frame", {
			Name = "Board",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, W + 40, 0, BOARD_TOP),
			Size = UDim2.fromOffset(W, 100),
			BackgroundTransparency = 1,
		}, gui)
		local fit = make("UIScale", {}, holder)
		board = holder
		local window, sheet = Paper.window(holder, {
			Name = "Sheet",
			Size = UDim2.fromScale(1, 1),
		}, W)
		local title = Paper.ransom(sheet, 30, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0, 2),
			ZIndex = 5,
		})
		title.set("TARGETED", "red")
		-- the lines, each under the last, a hairline between
		local rows: { Frame } = {}
		local y = TOP
		for k, target in order do
			if k > MOST then
				break
			end
			if k > 1 then
				make("Frame", {
					Name = "Rule",
					Position = UDim2.fromOffset(SIDE, y - 6),
					Size = UDim2.fromOffset(W - SIDE * 2, 1),
					BackgroundColor3 = Paper.INK,
					BackgroundTransparency = 0.8,
					BorderSizePixel = 0,
				}, sheet)
			end
			local row = make("Frame", {
				Name = "Line",
				Position = UDim2.fromOffset(0, y),
				Size = UDim2.fromOffset(W, 0),
				BackgroundTransparency = 1,
				Visible = false,
			}, sheet)
			local h = line(row, target, by[target], target == doomed)
			row.Size = UDim2.fromOffset(W, h)
			table.insert(rows, row)
			y += h + 12
		end
		if #order > MOST then
			Paper.words(sheet, {
				Position = UDim2.fromOffset(SIDE, y - 4),
				Size = UDim2.fromOffset(W - SIDE * 2, 16),
				FontFace = Paper.TYPE,
				TextSize = 14,
				TextColor3 = Paper.FADED,
				TextXAlignment = Enum.TextXAlignment.Left,
				Text = string.format("+%d more", #order - MOST),
			})
			y += 18
		end
		local tall = y - 12 + FOOT
		holder.Size = UDim2.fromOffset(W, tall)
		window.Size = UDim2.fromScale(1, 1)
		-- as big as the screen's height lets it be (and again as the screen changes)
		local function refit()
			local top = if S.phone() then BOARD_TOP_PHONE else BOARD_TOP
			-- (a phone's: clear of the tour bar)
			local most = if S.phone() then S.scale() * 0.87 else S.scale()
			fit.Scale = math.min(most, (gui.AbsoluteSize.Y - top - 10) / tall)
		end
		refit()
		local resized = S.changed:Connect(function(what: string)
			if what == "layout" then
				refit()
			end
		end)
		holder.Destroying:Connect(function()
			resized:Disconnect()
		end)
		-- in from the right, then its lines one by one
		TweenService:Create(
			holder,
			TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Position = UDim2.new(1, -16, 0, if S.phone() then BOARD_TOP_PHONE else BOARD_TOP) }
		):Play()
		task.wait(0.2)
		for _, row in rows do
			if stamp ~= mine then
				return
			end
			row.Visible = true
			local pop = make("UIScale", { Scale = 0.85 }, row)
			TweenService:Create(
				pop,
				TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
				{ Scale = 1 }
			):Play()
			task.wait(STAGGER)
		end
	end

	S.changed:Connect(function(what: string, kind: any, data: any)
		if what == "reset" then
			clear()
			return
		end
		if
			what ~= "event"
			or kind ~= "shot"
			or type(data) ~= "table"
			or type(data.aims) ~= "table"
		then
			return
		end
		clear()
		local mine = stamp
		-- who each one was targeted by
		local by: { [Model]: { Model } } = {}
		local order: { Model } = {}
		for _, a in data.aims do
			if typeof(a.from) == "Instance" and typeof(a.to) == "Instance" then
				local to = a.to :: Model
				if by[to] == nil then
					by[to] = {}
					table.insert(order, to)
				end
				table.insert(by[to], a.from :: Model)
			end
		end
		if #order == 0 then
			return
		end
		table.sort(order, function(x, y)
			if #by[x] ~= #by[y] then
				return #by[x] > #by[y]
			end
			return x.Name < y.Name
		end)
		local doomed = if typeof(data.who) == "Instance" then data.who :: Model else nil
		task.delay(IN_AFTER, function()
			if stamp == mine then
				show(order, by, doomed)
			end
		end)
	end)
	-- gone with the verdict
	workspace:GetAttributeChangedSignal("NightStage"):Connect(function()
		if workspace:GetAttribute("NightStage") ~= "shot" then
			clear()
		end
	end)
end

return Targets
