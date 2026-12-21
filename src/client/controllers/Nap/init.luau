--!strict
-- Nap  (client controller)
--
-- OWNS: waking up from a nap on a nest (server Nap): moving the stick / keys or jumping while
--   "Napping" is set asks the server to stand you up.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Net = require(game:GetService("ReplicatedStorage").Shared.net)

local player = Players.LocalPlayer

local Nap = {}

function Nap.init() end

function Nap.start()
	local asked = 0
	local function wake()
		if player:GetAttribute("Napping") and os.clock() - asked > 0.5 then
			asked = os.clock()
			Net.fire("Wake")
		end
	end
	UserInputService.JumpRequest:Connect(wake)
	RunService.Heartbeat:Connect(function()
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum and hum.MoveDirection.Magnitude > 0.1 then
			wake()
		end
	end)
end

return Nap
