--!strict
-- Night/prompts  (client)  Skullduggery
--
-- THE ROUND'S E's (a task, a safe, a body: services/Night/parts makes them
-- all "Custom"), drawn as a slip of the case file: an ink key and plain bold words. A phone taps the
-- slip itself; a controller sees its button. Ghosts get none, and there are none while you're busy
-- with a task (S.busy).

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Device = require(ReplicatedStorage.Shared.util.Device)
local Keys = require(script.Parent.Parent.Parent.ui.Keys)
local Paper = require(script.Parent.paper)
local S = require(script.Parent.state)

local Prompts = {}

local player = Players.LocalPlayer
local make = Paper.make

local FILL = {
	Task = { Paper.PAPER, Paper.INK },
	Safe = { Color3.fromHex("#22B35E"), Paper.WHITE },
	Body = { Paper.BLOOD, Paper.WHITE },
	Tutorial = { Paper.MUSTARD, Paper.INK }, -- (the lobby's HOW TO PLAY board, services/Records)
}

local function mayUse(): boolean
	return player:GetAttribute("Ghost") ~= true and not S.busy
end

function Prompts.refresh()
	ProximityPromptService.Enabled = mayUse()
end

function Prompts.start()
	local gui = make("ScreenGui", {
		Name = "TourPrompts",
		ResetOnSpawn = false,
		DisplayOrder = 5,
	}, player:WaitForChild("PlayerGui"))
	ProximityPromptService.PromptShown:Connect(function(q: ProximityPrompt)
		local fill = FILL[q.Name]
		if fill == nil or q.Style ~= Enum.ProximityPromptStyle.Custom then
			return
		end
		-- (by the device, not by what was pressed last, which is all Roblox says here)
		local touch = Device.mode() == "Touch"
		local k = S.scale()
		local tall = (if touch then 58 else 48) * k
		local board = make("BillboardGui", {
			Name = "Slip",
			Adornee = q.Parent,
			AlwaysOnTop = true,
			LightInfluence = 0,
			Active = true,
			Size = UDim2.fromOffset(420 * k, tall + 12),
		}, gui)
		local slip = make("TextButton", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, tall),
			BackgroundColor3 = fill[1],
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Text = "",
		}, board)
		make("UICorner", { CornerRadius = UDim.new(0, 6) }, slip)
		make("UIStroke", {
			Color = Paper.INK,
			Thickness = 3,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}, slip)
		make("UIPadding", {
			PaddingLeft = UDim.new(0, 7 * k),
			PaddingRight = UDim.new(0, 14 * k),
		}, slip)
		make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 10 * k),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}, slip)
		local cap = make("TextLabel", {
			LayoutOrder = 1,
			Size = UDim2.fromOffset((if touch then 56 else 34) * k, tall - 14 * k),
			BackgroundColor3 = Paper.INK,
			BorderSizePixel = 0,
			FontFace = Paper.LABEL,
			TextSize = 24 * k,
			TextColor3 = Paper.PAPER,
			Text = "TAP",
		}, slip)
		make("UICorner", { CornerRadius = UDim.new(0, 4) }, cap)
		if not touch then
			Keys.cap(cap, "E", q.GamepadKeyCode)
		end
		Paper.words(slip, {
			LayoutOrder = 2,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromScale(0, 1),
			FontFace = Paper.LABEL,
			TextSize = 24 * k,
			TextColor3 = fill[2],
			Text = q.ActionText,
		})
		local pop = make("UIScale", { Scale = 0.6 }, slip)
		TweenService:Create(pop, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		slip.InputBegan:Connect(function(io: InputObject)
			if
				io.UserInputType == Enum.UserInputType.Touch
				or io.UserInputType == Enum.UserInputType.MouseButton1
			then
				q:InputHoldBegin()
			end
		end)
		slip.InputEnded:Connect(function(io: InputObject)
			if
				io.UserInputType == Enum.UserInputType.Touch
				or io.UserInputType == Enum.UserInputType.MouseButton1
			then
				q:InputHoldEnd()
			end
		end)
		q.PromptHidden:Once(function()
			board:Destroy()
		end)
	end)
	player:GetAttributeChangedSignal("Ghost"):Connect(Prompts.refresh)
	S.changed:Connect(function(what: string)
		if what == "busy" or what == "reset" then
			Prompts.refresh()
		end
	end)
	Prompts.refresh()
end

return Prompts
