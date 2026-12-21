--!strict
-- Rebirth  (client controller)  (D81, docs/PROGRESSION_LOOP.md)
--
-- OWNS: the Rebirth screen (the HUD's REBIRTH button), in the Jungle Juice menu
--   (ui/Panel.screen): only the next rebirth. Its level and gem price along the top, then two
--   cards side by side: what you GET and what you KEEP (everything: a rebirth costs gems,
--   it no longer resets them); the button under them. The server (Rebirth service) checks and does it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.net)
local Palette = require(ReplicatedStorage.Shared.config.Palette)
local Panel = require(script.Parent.Parent.ui.Panel)
local RebirthConfig = require(ReplicatedStorage.Shared.config.Rebirths)
local Sounds = require(script.Parent.Parent.ui.Sounds)

local C = Palette.Core
local player = Players.LocalPlayer

local Rebirth = {}

-- one of the three cards: a coloured heading and its lines
local function column(
	parent: Instance,
	order: number,
	head: string,
	colour: Color3,
	lines: { string }
)
	local k = Instance.new("Frame")
	k.BackgroundColor3 = C.PaperShade
	k.Size = UDim2.new(0.45, 0, 1, 0)
	k.LayoutOrder = order
	Panel.edge(k, 16, 3)
	k.Parent = parent
	local st = k:FindFirstChildOfClass("UIStroke")
	if st then
		st.Color = colour
		st.Thickness = 4
	end
	local p = Instance.new("UIPadding")
	p.PaddingTop, p.PaddingBottom = UDim.new(0, 12), UDim.new(0, 12)
	p.PaddingLeft, p.PaddingRight = UDim.new(0, 12), UDim.new(0, 12)
	p.Parent = k
	local l = Instance.new("UIListLayout")
	l.Padding = UDim.new(0, 10)
	l.HorizontalAlignment = Enum.HorizontalAlignment.Center
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Parent = k
	local h = Panel.text(k, head, colour, 32, Enum.Font.LuckiestGuy)
	h.TextStrokeColor3 = C.InkPlum
	h.TextStrokeTransparency = 0
	for i, t in lines do
		local x = Panel.text(k, t, C.InkPlum, 22)
		x.LayoutOrder = i
		x.Size = UDim2.new(1, 0, 0, 0)
		x.AutomaticSize = Enum.AutomaticSize.Y
	end
end

function Rebirth.show()
	local done = (player:GetAttribute("Rebirths") :: number?) or 0
	local gems = (player:GetAttribute("Tips") :: number?) or 0
	local nextOne = RebirthConfig.List[done + 1]
	local body = Panel.screen("RebirthScreen", "REBIRTH", Palette.Rarity.Mythic)
	if nextOne == nil then
		local t = Panel.text(body, "You've done every rebirth there is. For now!", C.InkPlum, 30)
		t.Position = UDim2.fromScale(0, 0.4)
		return
	end
	local level = (player:GetAttribute("Level") :: number?) or 1
	local leveled = level >= nextOne.MinLevel
	local enough = gems >= nextOne.CostGems and leveled
	local top = Panel.text(
		body,
		if leveled
			then ("Rebirth %d costs %d gems   (you have %d)"):format(
				nextOne.Number,
				nextOne.CostGems,
				gems
			)
			else ("Rebirth %d needs level %d   (you're level %d)"):format(
				nextOne.Number,
				nextOne.MinLevel,
				level
			),
		if enough then C.TealPressed else C.StampRed,
		30,
		Enum.Font.LuckiestGuy
	)
	top.Size = UDim2.new(1, 0, 0, 40)
	local row = Instance.new("Frame")
	row.BackgroundTransparency = 1
	row.Position = UDim2.fromOffset(0, 52)
	row.Size = UDim2.new(1, 0, 1, -132)
	row.Parent = body
	local rl = Instance.new("UIListLayout")
	rl.FillDirection = Enum.FillDirection.Horizontal
	rl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	rl.SortOrder = Enum.SortOrder.LayoutOrder
	rl.Padding = UDim.new(0.02, 0)
	rl.Parent = row
	local gets = {
		("Carry %d special boxes a run"):format(nextOne.SlotCap),
		("+%d%% gems every delivery"):format(
			math.floor(RebirthConfig.TipsBonusPerRebirth * (done + 1) * 100 + 0.5)
		),
	}
	for _, u in nextOne.Unlocks do
		table.insert(gets, u)
	end
	column(row, 1, "YOU GET", C.PostboxTeal, gets)
	column(
		row,
		2,
		"YOU KEEP",
		C.Walnut,
		{ "Your other gems", "Stops", "Islands", "Box slots", "Items and cosmetics" }
	)
	local go = Panel.button(
		body,
		if enough
			then "REBIRTH!"
			elseif not leveled then ("REACH LEVEL %d"):format(nextOne.MinLevel)
			else "NEED MORE GEMS",
		if enough then Palette.Rarity.Mythic else C.MutedPlum
	)
	go.AnchorPoint = Vector2.new(0.5, 1)
	go.Position = UDim2.fromScale(0.5, 1)
	go.Size = UDim2.fromOffset(320, 64)
	go.Activated:Connect(function()
		local r = Net.invoke("Rebirth")
		if r and r.Ok then
			Sounds.play("Celebrate")
			Rebirth.show()
		else
			Sounds.play("Button")
			go.Text = if r and r.Reason == "Gems"
				then "NEED MORE GEMS"
				elseif r and r.Reason == "Level" then ("REACH LEVEL %d"):format(
					nextOne.MinLevel
				)
				elseif r and r.Reason == "InRun" then "FINISH YOUR RUN"
				else "CAN'T YET"
		end
	end)
end

function Rebirth.init() end

function Rebirth.start() end

return Rebirth
