--!strict
-- SkyFloor  (client controller)
--
-- OWNS: The sky-blue floor far below the clouds (D36). Looking down shows blue sky, never a
--   baseplate. It is client-side and re-centres under the camera in 2048-stud steps, so the
--   11 x 11 tiles always reach ~10000 studs past you in every direction and the edge is never
--   in view (the old fixed server floor showed its edge from the HQ).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Palette = require(ReplicatedStorage.Shared.config.Palette)
local WorldLayout = require(ReplicatedStorage.Shared.config.WorldLayout)

local TILE = 2048
local REACH = 5 -- tiles each side: 11 x 11, wider than the cloud cover (D37)

local SkyFloor = {}

local model: Model

function SkyFloor.init()
	model = Instance.new("Model")
	model.Name = "SkyFloor"
	for i = -REACH, REACH do
		for j = -REACH, REACH do
			local p = Instance.new("Part")
			p.Name = "Tile"
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
			p.CastShadow = false
			p.Material = Enum.Material.SmoothPlastic
			p.Color = Palette.Sky.Top
			p.Size = Vector3.new(TILE, 1, TILE)
			p.Position = Vector3.new(i * TILE, WorldLayout.SKY_FLOOR_Y, j * TILE)
			p.Parent = model
		end
	end
	model.WorldPivot = CFrame.new(0, WorldLayout.SKY_FLOOR_Y, 0)
	model.Parent = workspace
end

function SkyFloor.start()
	local cx, cz = math.huge, math.huge
	RunService.RenderStepped:Connect(function()
		local cam = workspace.CurrentCamera
		if cam == nil then
			return
		end
		local pos = cam.CFrame.Position
		local x, z = math.round(pos.X / TILE), math.round(pos.Z / TILE)
		if x ~= cx or z ~= cz then
			cx, cz = x, z
			model:PivotTo(CFrame.new(x * TILE, WorldLayout.SKY_FLOOR_Y, z * TILE))
		end
	end)
end

return SkyFloor
