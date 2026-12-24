--!strict
-- MapVote  (client controller)  Skullduggery
--
-- OWNS: THE MAP VOTE on this screen (the user, 2026-12-21: "for voting show two pictures and
--   people click the map they want"): in the lobby, while the next round counts down, the cards in
--   the middle of the screen (the user: "in the middle of the screen, not at the bottom") with a photo card for each map (config/Maps `picture`; drawn from its plan, ui/
--   TourMapArt, till it has one), its name and its votes. Click one to vote (`VoteMap`,
--   services/MapVote counts); yours gets a gold edge and YOUR VOTE. Click the other to change.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Maps = require(ReplicatedStorage.Shared.config.Maps)
local Rounds = require(ReplicatedStorage.Shared.config.Rounds)
local Net = require(ReplicatedStorage.Shared.net)
local UiSound = require(ReplicatedStorage.Shared.util.UiSound)
local Paper = require(script.Parent.Night.paper)
local TourMapArt = require(script.Parent.Parent.ui.TourMapArt)

local make = Paper.make

local CARD_W, PIC_H, NAME_H = 196, 110, 34
local GAP = 14
local HEAD_H = 40 -- the heading tab (the user: "the vote for the next map text should be bigger")
local TOP = HEAD_H + 8 -- where the cards start

local MapVote = {}

function MapVote.init() end

function MapVote.start()
	if #Maps.open() < 2 then
		return -- (one map: nothing to vote for)
	end
	local player = Players.LocalPlayer
	local gui = make("ScreenGui", {
		Name = "MapVote",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 4,
		Enabled = false,
	}, player:WaitForChild("PlayerGui"))
	local open = Maps.open()
	local n = #open
	local holder = make("Frame", {
		Name = "Strip",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(n * CARD_W + (n - 1) * GAP, TOP + PIC_H + NAME_H + 12),
		BackgroundTransparency = 1,
	}, gui)
	local scale = make("UIScale", {}, holder)
	local function place()
		local view = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize
			or Vector2.new(1280, 720)
		scale.Scale = math.clamp(view.Y / 820, 0.62, 1.15)
		holder.Position = UDim2.fromScale(0.5, 0.5)
	end
	place()
	-- the heading: a dark tab over the cards
	local head = Paper.board(holder, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromOffset(n * CARD_W + (n - 1) * GAP, HEAD_H),
	}, true)
	Paper.words(head, {
		Size = UDim2.fromScale(1, 1),
		FontFace = Paper.LABEL,
		TextSize = 28,
		TextColor3 = Paper.PAPER,
		Text = "VOTE FOR THE NEXT MAP",
	})
	type Card = { map: Maps.Map, edge: UIStroke, tag: Frame, count: TextLabel }
	local cards: { Card } = {}
	for k, map in open do
		local card = Paper.sheet(holder, {
			Name = map.name,
			Position = UDim2.fromOffset((k - 1) * (CARD_W + GAP), TOP),
			Size = UDim2.fromOffset(CARD_W, PIC_H + NAME_H + 12),
		})
		-- the photo
		local pic = make("ImageLabel", {
			Name = "Picture",
			Position = UDim2.fromOffset(6, 6),
			Size = UDim2.fromOffset(CARD_W - 12, PIC_H),
			BackgroundColor3 = Paper.INK,
			BorderSizePixel = 0,
			ScaleType = Enum.ScaleType.Crop,
			Image = map.picture or "",
			ClipsDescendants = true,
		}, card)
		if map.picture == nil then
			-- its plan, fitted in the frame, till it has a photo
			local cx, cz, spanX, spanZ = Maps.frame(map)
			local o = map.layout.Origin
			local w, h = CARD_W - 12, PIC_H
			local s = math.min(w / spanX, h / spanZ)
			TourMapArt.draw(pic, map, function(x: number, z: number): Vector2
				return Vector2.new(w / 2 + (x - o.X - cx) * s, h / 2 + (z - o.Z - cz) * s)
			end, false)
		end
		Paper.words(card, {
			Position = UDim2.fromOffset(10, PIC_H + 8),
			Size = UDim2.new(1, -20, 0, NAME_H),
			FontFace = Paper.LABEL,
			TextSize = 22,
			TextXAlignment = Enum.TextXAlignment.Left,
			Text = map.label,
		})
		-- how many have voted for it: a dark tab on the photo's top right, always shown, 0 too
		-- (the user: "it should show the number of people who voted for it")
		local badge = Paper.board(pic, {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -6, 0, 6),
			Size = UDim2.fromOffset(92, 28),
			ZIndex = 5,
		}, true)
		local count = Paper.words(badge, {
			Size = UDim2.fromScale(1, 1),
			FontFace = Paper.LABEL,
			TextSize = 20,
			TextColor3 = Paper.PAPER,
			Text = "",
			ZIndex = 6,
		})
		-- yours: a gold edge round the card and a tag on the photo
		local edge = make("UIStroke", {
			Color = Paper.MUSTARD,
			Thickness = 4,
			Enabled = false,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}, card)
		local tag = Paper.board(pic, {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -6),
			Size = UDim2.fromOffset(104, 24),
			Visible = false,
			ZIndex = 5,
		}, true)
		Paper.words(tag, {
			Size = UDim2.fromScale(1, 1),
			FontFace = Paper.LABEL,
			TextSize = 16,
			TextColor3 = Paper.MUSTARD,
			Text = "YOUR VOTE",
			ZIndex = 6,
		})
		local hit = make("TextButton", {
			Name = "Pick",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = "",
			ZIndex = 10,
		}, card)
		hit.Activated:Connect(function()
			if player:GetAttribute("MapVote") ~= map.name then
				UiSound.play(UiSound.CLICK, 1)
				Net.fire("VoteMap", map.name)
			end
		end)
		table.insert(cards, { map = map, edge = edge, tag = tag, count = count })
	end
	local function refresh()
		local mine = player:GetAttribute("MapVote")
		for _, c in cards do
			local v = workspace:GetAttribute("MapVotes_" .. c.map.name)
			local k = if type(v) == "number" then v else 0
			c.count.Text = string.format(
				'<font color="#%s">%d</font> VOTE%s',
				Paper.MUSTARD:ToHex(),
				k,
				if k == 1 then "" else "S"
			)
			c.edge.Enabled = mine == c.map.name
			c.tag.Visible = mine == c.map.name
		end
	end
	for _, m in open do
		workspace:GetAttributeChangedSignal("MapVotes_" .. m.name):Connect(refresh)
	end
	player:GetAttributeChangedSignal("MapVote"):Connect(refresh)
	refresh()
	-- shown in the lobby while the next round counts down, to anyone not sitting it out, once
	-- they've been back Rounds.VoteAfter seconds (a moment to get their bearings first); it pops in
	local since: number? = nil
	RunService.Heartbeat:Connect(function()
		local state = workspace:GetAttribute("RoundState")
		local here = (state == "Intermission" or state == "Waiting")
			and player:GetAttribute("InRound") ~= true
			and player:GetAttribute("Afk") ~= true
		since = if here then since or os.clock() else nil
		local on = here and os.clock() - (since :: number) >= Rounds.VoteAfter
		if gui.Enabled ~= on then
			gui.Enabled = on
			if on then
				place()
				local full = scale.Scale
				scale.Scale = full * 0.8
				TweenService:Create(
					scale,
					TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
					{ Scale = full }
				):Play()
			end
		end
	end)
end

return MapVote
