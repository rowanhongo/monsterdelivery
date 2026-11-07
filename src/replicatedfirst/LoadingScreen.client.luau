--!strict
-- LoadingScreen  (ReplicatedFirst; RunContext = Client)
--
-- OWNS: the first thing a player sees while the place loads. Runs before anything else
-- replicates, so it may only use what exists already: no requires from ReplicatedStorage.
--
-- STUB: a plain cover with the game's name, removed once the game has loaded.

local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")

if script.Parent ~= ReplicatedFirst then
	return
end

ReplicatedFirst:RemoveDefaultLoadingScreen()

local screen = Instance.new("ScreenGui")
screen.Name = "LoadingScreen"
screen.IgnoreGuiInset = true
screen.ScreenInsets = Enum.ScreenInsets.None
screen.DisplayOrder = 1000
screen.ResetOnSpawn = false

local cover = Instance.new("Frame")
cover.Size = UDim2.fromScale(1, 1)
cover.BackgroundColor3 = Color3.fromRGB(255, 214, 102)
cover.BorderSizePixel = 0
cover.Parent = screen

local title = Instance.new("TextLabel")
title.AnchorPoint = Vector2.new(0.5, 0.5)
title.Position = UDim2.fromScale(0.5, 0.5)
title.Size = UDim2.fromScale(0.8, 0.15)
title.BackgroundTransparency = 1
title.Font = Enum.Font.FredokaOne
title.TextScaled = true
title.TextColor3 = Color3.fromRGB(60, 40, 20)
title.Text = "Monster Delivery"
title.Parent = cover

screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

if not game:IsLoaded() then
	game.Loaded:Wait()
end
screen:Destroy()
