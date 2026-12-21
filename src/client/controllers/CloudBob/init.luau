--!strict
-- CloudBob  (client controller)  (back 2026-11-22)
--
-- OWNS: the slow drift of every souvenir cloud stand (tag "CloudBob", server Displays): each
--   rises and sinks a little round its "Home" pivot, out of step by its "Phase".

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local CloudBob = {}

function CloudBob.init() end

function CloudBob.start()
	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		for _, m in CollectionService:GetTagged("CloudBob") do
			local home = m:GetAttribute("Home")
			if m:IsA("Model") and typeof(home) == "CFrame" then
				local ph = (m:GetAttribute("Phase") :: number?) or 0
				m:PivotTo(home * CFrame.new(0, math.sin(t * 1.1 + ph) * 0.35, 0))
			end
		end
	end)
end

return CloudBob
