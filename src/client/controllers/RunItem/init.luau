--!strict
-- RunItem  (client controller)  (2026-11-22)
--
-- OWNS: the card bottom right during a run showing the item you took (the RunItem attribute
--   the server sets as the run starts): it pops in saying ACTIVE!, then the Gem Magnet drains a
--   bar to its end, the Bump Shield says READY until it takes a bump, the Juice Can says +5 s.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Boxes = require(ReplicatedStorage.Shared.config.Boxes)
local Palette = require(ReplicatedStorage.Shared.config.Palette)
local Panel = require(script.Parent.Parent.ui.Panel)

local C = Palette.Core
local player = Players.LocalPlayer

local RunItem = {}

local gui: ScreenGui? = nil
local beat: RBXScriptConnection? = nil

local function clear()
	if beat then
		beat:Disconnect()
		beat = nil
	end
	if gui then
		gui:Destroy()
		gui = nil
	end
end

local function show(id: string)
	clear()
	local it = Boxes.Items[id]
	if it == nil then
		return
	end
	local colour = (Palette.Rarity :: any)[it.Rarity] or C.Butter
	local sg = Instance.new("ScreenGui")
	sg.Name = "RunItem"
	sg.IgnoreGuiInset = true
	sg.ResetOnSpawn = false
	sg.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	local card = Instance.new("Frame")
	card.AnchorPoint = Vector2.new(1, 1)
	card.Position = UDim2.new(1, -20, 1, -20)
	card.Size = UDim2.fromOffset(190, 84)
	card.BackgroundColor3 = C.CreamPaper
	Panel.edge(card, 14, 3)
	card.Parent = sg
	local st = card:FindFirstChildOfClass("UIStroke")
	if st then
		st.Color = colour
		st.Thickness = 4
	end
	local name = Panel.text(card, it.Name, C.InkPlum, 24, Enum.Font.LuckiestGuy)
	name.Size = UDim2.new(1, 0, 0, 30)
	name.Position = UDim2.fromOffset(0, 8)
	local status = Panel.text(card, "ACTIVE!", C.TealPressed, 20, Enum.Font.LuckiestGuy)
	status.Size = UDim2.new(1, 0, 0, 24)
	status.Position = UDim2.fromOffset(0, 38)
	local track = Instance.new("Frame")
	track.BackgroundColor3 = C.PaperShade
	track.BorderSizePixel = 0
	track.Position = UDim2.new(0, 14, 1, -18)
	track.Size = UDim2.new(1, -28, 0, 8)
	track.Visible = false
	track.Parent = card
	local fill = Instance.new("Frame")
	fill.BackgroundColor3 = colour
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(1, 1)
	fill.Parent = track
	-- it pops in
	local pop = Instance.new("UIScale")
	pop.Scale = 0.4
	pop.Parent = card
	TweenService:Create(
		pop,
		TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Scale = 1 }
	):Play()
	sg.Parent = player:WaitForChild("PlayerGui")
	gui = sg

	local t0 = os.clock()
	local untilAt = player:GetAttribute("MagnetUntil") :: number?
	local span = if untilAt then untilAt - workspace:GetServerTimeNow() else 0
	beat = RunService.Heartbeat:Connect(function()
		if os.clock() - t0 < 1.2 then
			return -- ACTIVE! first
		end
		if id == "Magnet" then
			local left = ((player:GetAttribute("MagnetUntil") :: number?) or 0)
				- workspace:GetServerTimeNow()
			track.Visible = true
			fill.Size = UDim2.fromScale(math.clamp(left / math.max(span, 1), 0, 1), 1)
			status.Text = if left > 0 then ("PULLING GEMS  %ds"):format(math.ceil(left)) else "DONE"
			status.TextColor3 = if left > 0 then C.TealPressed else C.MutedPlum
		elseif id == "BumpShield" then
			local on = player:GetAttribute("Shield") == true
			status.Text = if on then "READY" else "USED!"
			status.TextColor3 = if on then C.TealPressed else C.MutedPlum
		else
			status.Text = "+5 s ADDED"
		end
	end)
end

function RunItem.init() end

function RunItem.start()
	local function changed()
		local id = player:GetAttribute("RunItem") :: string?
		if id then
			show(id)
		else
			clear()
		end
	end
	player:GetAttributeChangedSignal("RunItem"):Connect(changed)
	changed()
end

return RunItem
