--!strict
-- Spectate  (client controller)  Skullduggery
--
-- CAUGHT, YOU WATCH (the simpler flow, approved by the user 2026-12-05: one life a night; every top
-- Roblox killer game gives the caught something to watch). Back in the lobby while the night goes
-- on, your view follows someone still in it, from behind and above: the hunters and the monster.
-- ◀ ▶ on screen, or Q / E, picks who. The server streams the museum round them in for you
-- (services/Night, `Spectate`: your ReplicationFocus). When the night ends, your own view comes back.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Net = require(ReplicatedStorage.Shared.net)
local UiFont = require(ReplicatedStorage.Shared.util.UiFont)
local Areas = require(ReplicatedStorage.Shared.util.MuseumAreas)
local NightState = require(script.Parent.Night.state)

local Spectate = {}

local player = Players.LocalPlayer
local INK = Color3.fromHex("#1E1A33")
local BONE = Color3.fromHex("#F4EBD9")
local GOLD = Color3.fromHex("#FFC94A")
local RED = Color3.fromHex("#D94A5A")
local BEHIND, ABOVE = 9, 5 -- studs the view sits from whoever it follows

local watching = false
local index = 1
local target: Model? = nil
-- the view's own smoothed place (the first-person view pulls the camera back to your own body each
-- frame before this runs: easing from where it left the camera got stuck halfway, seen in Play)
local view: CFrame? = nil
local bar: Frame
local nameLabel: TextLabel

-- everyone still in the night, in a steady order: people and test bots in the museum, alive
local function candidates(): { Model }
	local out: { Model } = {}
	local function add(m: Instance?)
		if m == nil or not m:IsA("Model") or m == player.Character then
			return
		end
		local r = m:FindFirstChild("HumanoidRootPart") :: BasePart?
		local h = m:FindFirstChildOfClass("Humanoid")
		if r and h and h.Health > 0 and Areas.at(r.Position) ~= nil then
			table.insert(out, m)
		end
	end
	for _, p in Players:GetPlayers() do
		if p ~= player and p:GetAttribute("InRound") == true then
			add(p.Character)
		end
	end
	for _, name in { "NightBots", "NightMonster" } do
		local f = workspace:FindFirstChild(name)
		for _, b in (if f then f:GetChildren() else {}) :: { Instance } do
			add(b)
		end
	end
	table.sort(out, function(a, b)
		return a.Name < b.Name
	end)
	return out
end

local function pick(step: number)
	local list = candidates()
	if #list == 0 then
		target = nil
		return
	end
	index = ((index - 1 + step) % #list) + 1
	target = list[index]
	local who = target :: Model
	local monster = who:GetAttribute("Monster") == true
	nameLabel.Text = if monster then "THE MONSTER" else string.upper(who.Name)
	nameLabel.TextColor3 = if monster then RED else BONE
	local owner = Players:GetPlayerFromCharacter(who)
	Net.fire("Spectate", if owner then owner.UserId else who.Name)
end

local function stop()
	if not watching then
		return
	end
	watching = false
	target = nil
	view = nil
	bar.Visible = false
	workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
	Net.fire("Spectate", nil)
end

local function start()
	if watching then
		return
	end
	watching = true
	bar.Visible = true
	workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
	pick(0)
end

local function arrow(text: string, x: number, step: number)
	local b = Instance.new("TextButton")
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Position = UDim2.new(x, 0, 0.5, 0)
	b.Size = UDim2.fromOffset(44, 44)
	b.BackgroundColor3 = INK
	b.BackgroundTransparency = 0.15
	b.FontFace = UiFont.TITLE
	b.TextSize = 22
	b.TextColor3 = GOLD
	b.Text = text
	b.AutoButtonColor = true
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(1, 0)
	c.Parent = b
	b.Activated:Connect(function()
		pick(step)
	end)
	b.Parent = bar
end

function Spectate.init() end

function Spectate.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Spectate"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 6
	gui.Parent = player:WaitForChild("PlayerGui")
	bar = Instance.new("Frame")
	bar.Name = "Bar"
	bar.AnchorPoint = Vector2.new(0.5, 1)
	bar.Position = UDim2.new(0.5, 0, 1, -24)
	bar.Size = UDim2.fromOffset(340, 56)
	bar.BackgroundTransparency = 1
	bar.Visible = false
	bar.Parent = gui
	local watchingLabel = Instance.new("TextLabel")
	watchingLabel.BackgroundTransparency = 1
	watchingLabel.AnchorPoint = Vector2.new(0.5, 1)
	watchingLabel.Position = UDim2.new(0.5, 0, 0, 0)
	watchingLabel.Size = UDim2.fromOffset(240, 18)
	watchingLabel.FontFace = UiFont.TITLE
	watchingLabel.TextSize = 14
	watchingLabel.TextColor3 = BONE
	watchingLabel.TextStrokeColor3 = INK
	watchingLabel.TextStrokeTransparency = 0.3
	watchingLabel.Text = "WATCHING"
	watchingLabel.Parent = bar
	nameLabel = Instance.new("TextLabel")
	nameLabel.BackgroundTransparency = 1
	nameLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	nameLabel.Position = UDim2.fromScale(0.5, 0.5)
	nameLabel.Size = UDim2.fromOffset(220, 36)
	nameLabel.FontFace = UiFont.TITLE
	nameLabel.TextSize = 26
	nameLabel.TextColor3 = BONE
	nameLabel.TextStrokeColor3 = INK
	nameLabel.TextStrokeTransparency = 0.2
	nameLabel.Parent = bar
	arrow("◀", 0.06, -1)
	arrow("▶", 0.94, 1)
	UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if processed or not watching then
			return
		end
		if input.KeyCode == Enum.KeyCode.Q then
			pick(-1)
		elseif input.KeyCode == Enum.KeyCode.E then
			pick(1)
		end
	end)
	RunService:BindToRenderStep("Spectate", Enum.RenderPriority.Last.Value, function()
		local want = NightState.out
			and NightState.role == "Innocent"
			and workspace:GetAttribute("NightPhase") == "Night"
		if want and not watching then
			start()
		elseif not want and watching then
			stop()
		end
		if not watching then
			return
		end
		local t = target
		local r = t and t.Parent and t:FindFirstChild("HumanoidRootPart") :: BasePart?
		local h = t and t:FindFirstChildOfClass("Humanoid")
		if r == nil or h == nil or h.Health <= 0 then
			pick(1) -- they're gone: the next one
			return
		end
		local cam = workspace.CurrentCamera
		local back = r.CFrame.LookVector * Vector3.new(1, 0, 1)
		back = if back.Magnitude > 0.1 then back.Unit else Vector3.zAxis
		local want_at = r.Position - back * BEHIND + Vector3.new(0, ABOVE, 0)
		cam.CameraType = Enum.CameraType.Scriptable
		local goal = CFrame.lookAt(want_at, r.Position + Vector3.new(0, 1.5, 0))
		local was = view
		view = if was and (was.Position - goal.Position).Magnitude < 60 then was:Lerp(goal, 0.15) else goal
		cam.CFrame = view :: CFrame
	end)
end

return Spectate
