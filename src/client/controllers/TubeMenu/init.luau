--!strict
-- TubeMenu  (client controller)
--
-- OWNS: The "Choose floor" menu for the updraft tube (D22, D23). The server opens it
--   (TubeMenuOpened(currentFloor)); the player picks a floor with a big button (touch or
--   click) or keys 1-4; Esc, the X, or walking away closes it. Picking fires RideTube(floor);
--   the server decides whether the ride happens.
--
--   init()   wiring: bind remotes and keys. Must not yield.
--   start()  nothing to do.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local HqLayout = require(ReplicatedStorage.Shared.config.HqLayout)
local Menu = require(script.Parent.Parent.ui.Menu)
local Sounds = require(script.Parent.Parent.ui.Sounds)
local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Net = require(ReplicatedStorage.Shared.net)
local Palette = require(ReplicatedStorage.Shared.config.Palette)

local log = Logger.new("TubeMenu")

local WALK_AWAY = 14
-- the bible colours, lifted a step brighter so the pills pop on the cream panel
local function bright(c: Color3): Color3
	local h, s, v = c:ToHSV()
	return Color3.fromHSV(h, math.min(1, s * 1.1), math.min(1, v * 1.15))
end
local FLOOR_COLOURS = {
	bright(Palette.Core.PostboxTeal),
	bright(Palette.Rarity.Rare),
	bright(Palette.Feedback.Warn),
	bright(Palette.Core.Butter),
}

local TubeMenu = {}

local gui: ScreenGui? = nil
local watch: RBXScriptConnection? = nil

local function close()
	if watch then
		watch:Disconnect()
		watch = nil
	end
	if gui then
		gui:Destroy()
		gui = nil
	end
end

local function choose(floor: number, current: number)
	if floor ~= current then
		Net.fire("RideTube", floor)
	end
	close()
end

local function open(current: number)
	close()
	local player = Players.LocalPlayer
	local sg = Instance.new("ScreenGui")
	sg.Name = "TubeMenu"
	Menu.mark(sg)
	sg.IgnoreGuiInset = true
	sg.ResetOnSpawn = false
	local panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(360, 92 + #HqLayout.FLOORS * 62)
	panel.BackgroundColor3 = Palette.Core.CreamPaper
	panel.Parent = sg
	Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 16)
	local stroke = Instance.new("UIStroke", panel)
	stroke.Color, stroke.Thickness = Palette.Core.InkPlum, 3
	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Position, title.Size = UDim2.fromOffset(0, 12), UDim2.new(1, 0, 0, 36)
	title.Font, title.TextSize, title.TextColor3 = Enum.Font.FredokaOne, 28, Palette.Core.InkPlum
	title.Text = "Choose floor"
	title.Parent = panel
	local x = Instance.new("TextButton")
	x.AnchorPoint = Vector2.new(1, 0)
	x.Position, x.Size = UDim2.new(1, -10, 0, 10), UDim2.fromOffset(40, 40)
	x.BackgroundColor3 = Palette.Core.StampRed
	x.Font, x.TextSize, x.TextColor3, x.Text =
		Enum.Font.FredokaOne, 24, Palette.Core.CreamPaper, "X"
	Instance.new("UICorner", x).CornerRadius = UDim.new(1, 0)
	x.Activated:Connect(function()
		Sounds.play("Ui")
		close()
	end)
	x.Parent = panel
	-- top floor first, like a lift panel
	for i = #HqLayout.FLOORS, 1, -1 do
		local f = HqLayout.FLOORS[i]
		local here = i == current
		local b = Instance.new("TextButton")
		b.Position = UDim2.new(0, 16, 0, 60 + (#HqLayout.FLOORS - i) * 62)
		b.Size = UDim2.new(1, -92, 0, 54)
		b.BackgroundColor3 = if here then Palette.Core.PaperShade else FLOOR_COLOURS[i]
		b.AutoButtonColor = not here
		b.Font, b.TextSize = Enum.Font.FredokaOne, 24
		b.TextColor3 = if here then Palette.Core.MutedPlum else Palette.Core.InkPlum
		b.Text = ("[%s]  %s"):format(f.Short, f.Name)
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 12)
		local edge = Instance.new("UIStroke")
		edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		edge.Color, edge.Thickness = Palette.Core.InkPlum, 3
		edge.Parent = b
		b.Activated:Connect(function()
			choose(i, current)
		end)
		b.Parent = panel
		if here then
			-- you are here: your avatar's headshot in its own column beside the button (D23, D24)
			local face = Instance.new("ImageLabel")
			face.AnchorPoint = Vector2.new(1, 0)
			face.Position = UDim2.new(1, -16, 0, 60 + (#HqLayout.FLOORS - i) * 62)
			face.Size = UDim2.fromOffset(54, 54)
			face.BackgroundColor3 = Palette.Core.PaperShade
			Instance.new("UICorner", face).CornerRadius = UDim.new(1, 0)
			local ring = Instance.new("UIStroke", face)
			ring.Color, ring.Thickness = Palette.Core.InkPlum, 2
			face.Parent = panel
			task.spawn(function()
				local ok, img = pcall(
					Players.GetUserThumbnailAsync,
					Players,
					player.UserId,
					Enum.ThumbnailType.HeadShot,
					Enum.ThumbnailSize.Size150x150
				)
				if ok and face.Parent then
					face.Image = img
				end
			end)
		end
	end
	sg.Parent = player:WaitForChild("PlayerGui")
	gui = sg
	local root = player.Character
		and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local origin = root and root.Position
	watch = RunService.Heartbeat:Connect(function()
		local r = player.Character
			and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if r == nil or origin == nil or (r.Position - origin).Magnitude > WALK_AWAY then
			close()
		end
	end)
	sg:SetAttribute("Current", current)
end

function TubeMenu.init()
	Net.on("TubeMenuOpened", function(current)
		if type(current) == "number" then
			open(current)
		end
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if gui == nil or processed then
			return
		end
		if input.KeyCode == Enum.KeyCode.Escape then
			close()
			return
		end
		local n = input.KeyCode.Value - Enum.KeyCode.One.Value + 1
		if n >= 1 and n <= #HqLayout.FLOORS then
			choose(n, (gui :: ScreenGui):GetAttribute("Current") :: number)
		end
	end)
end

function TubeMenu.start()
	log:debug("started")
end

return TubeMenu
