--!strict
-- VehiclePad  (client controller, D78)
--
-- OWNS: the gentle float of every pod's vehicle (tag "VehicleFloat", placed by the server's
--   VehiclePad): a slow turn and a soft bob around its Home attribute.

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local VehiclePad = {}

local SPIN = 0.6 -- radians a second
local BOB = 0.35 -- studs up and down

function VehiclePad.init() end

function VehiclePad.start()
	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		for _, v in CollectionService:GetTagged("VehicleFloat") do
			local home = v:GetAttribute("Home")
			if v:IsA("BasePart") and typeof(home) == "Vector3" then
				v.CFrame = CFrame.new(home + Vector3.new(0, math.sin(t * 1.6) * BOB, 0))
					* CFrame.Angles(0, t * SPIN, 0)
			end
		end
	end)
end

return VehiclePad
