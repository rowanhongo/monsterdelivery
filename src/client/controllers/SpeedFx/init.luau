--!strict
-- SpeedFx  (client controller)  (2026-11-22)
--
-- OWNS: the speed lines during a run: thin streaks rushing out from the middle of the screen
--   toward its edges, more and brighter the faster you go (dash lines that scale with speed
--   sell velocity; the run camera widens its view with speed too, runner/Runner JJRunCam).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Palette = require(ReplicatedStorage.Shared.config.Palette)

local player = Players.LocalPlayer
local SpeedFx = {}

local N = 22

function SpeedFx.init() end

function SpeedFx.start()
	local sg = Instance.new("ScreenGui")
	sg.Name = "SpeedLines"
	sg.IgnoreGuiInset = true
	sg.ResetOnSpawn = false
	sg.ScreenInsets = Enum.ScreenInsets.None
	sg.DisplayOrder = -1
	sg.Enabled = false
	local lines = {}
	local rng = Random.new()
	for i = 1, N do
		local f = Instance.new("Frame")
		f.BorderSizePixel = 0
		f.BackgroundColor3 = Palette.Core.CreamPaper
		f.AnchorPoint = Vector2.new(0, 0.5)
		f.Parent = sg
		lines[i] = { f = f, a = 0, u = rng:NextNumber(), spd = 0 }
	end
	sg.Parent = player:WaitForChild("PlayerGui")
	local function reset(l)
		-- only out at the sides and corners: the middle (the street ahead) stays clear
		local a
		repeat
			a = rng:NextNumber(0, math.pi * 2)
		until math.abs(math.sin(a)) < 0.75
		l.a = a
		l.u = 0
		l.spd = rng:NextNumber(1.6, 2.6)
		l.len = rng:NextNumber(0.08, 0.18)
	end
	for _, l in lines do
		reset(l)
		l.u = rng:NextNumber()
	end
	RunService.RenderStepped:Connect(function(dt)
		local on = player:GetAttribute("State") == "Running"
		local sp = (player:GetAttribute("RunSpeed") :: number?) or 0
		local k = math.clamp((sp - 40) / 20, 0, 1)
		sg.Enabled = on and k > 0
		if not sg.Enabled then
			return
		end
		local v = sg.AbsoluteSize
		local r0 = math.max(v.X, v.Y) * 0.32
		for _, l in lines do
			l.u += dt * l.spd
			if l.u >= 1 then
				reset(l)
			end
			local dir = Vector2.new(math.cos(l.a), math.sin(l.a))
			local r = r0 + l.u * math.max(v.X, v.Y) * 0.45
			local p = v / 2 + dir * r
			local f = l.f
			f.Position = UDim2.fromOffset(p.X, p.Y)
			f.Size = UDim2.fromOffset(l.len * v.X * (0.6 + l.u), 2)
			f.Rotation = math.deg(l.a)
			f.BackgroundTransparency = 1 - (0.12 + 0.3 * k) * math.sin(math.pi * l.u)
		end
	end)
end

return SpeedFx
