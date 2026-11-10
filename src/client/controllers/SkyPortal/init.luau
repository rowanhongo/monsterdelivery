--!strict
-- SkyPortal  (client controller)
--
-- OWNS: Spinning the portal that hangs high above the HQ (workspace.SkyPortal, a place part
--   with the swirl decal on its top and bottom faces). Local only: a turn a frame, no network.

local RunService = game:GetService("RunService")

local SPIN = math.rad(20) -- radians per second: visibly turning from the deck, never a blur

local SkyPortal = {}

function SkyPortal.start()
	local part = workspace:WaitForChild("SkyPortal", 30) :: BasePart?
	if part == nil then
		return
	end
	local home = part.CFrame
	local angle = 0
	RunService.RenderStepped:Connect(function(dt)
		angle = (angle + SPIN * dt) % (2 * math.pi)
		part.CFrame = home * CFrame.Angles(0, angle, 0)
	end)
end

return SkyPortal
