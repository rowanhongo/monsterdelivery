--!strict
-- Sky  (server service)
--
-- OWNS: The game's lighting look: bright anime-cartoon daylight. Saturated colour, a cool
--   blue in the shade instead of grey, a warm sun, soft light bloom and a light sky haze.
--   Every value lives here so the look is tuned in one place (not by hand in Studio).
--   Lighting.Technology is plugin-only, so it is set in the place, not here.
--
--   init()   applies the look (no yields).

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.util.Logger)
local WorldLayout = require(ReplicatedStorage.Shared.config.WorldLayout)

local log = Logger.new("Sky")

local LOOK = {
	ClockTime = 13.5,
	Brightness = 2.6,
	Ambient = Color3.fromRGB(150, 160, 190), -- shade is a cool blue, not grey
	OutdoorAmbient = Color3.fromRGB(165, 180, 210),
	ColorShift_Top = Color3.fromRGB(255, 236, 205), -- warm sun on top faces
	ColorShift_Bottom = Color3.fromRGB(190, 210, 255),
	EnvironmentDiffuseScale = 0.4,
	EnvironmentSpecularScale = 0.15,
	ExposureCompensation = 0.1,
	ShadowSoftness = 0.6,
	GlobalShadows = true,
}

local function effect(className: string, props: { [string]: any })
	local e = Lighting:FindFirstChild("Sky_" .. className) or Instance.new(className)
	e.Name = "Sky_" .. className
	for k, v in props do
		(e :: any)[k] = v
	end
	e.Parent = Lighting
end

local Sky = {}

function Sky.init()
	for k, v in LOOK do
		(Lighting :: any)[k] = v
	end
	effect("ColorCorrectionEffect", {
		Saturation = 0.22,
		Contrast = 0.08,
		Brightness = 0.02,
		TintColor = Color3.fromRGB(255, 250, 242),
	})
	effect("BloomEffect", { Intensity = 0.35, Size = 24, Threshold = 1.7 })
	effect("Atmosphere", {
		Density = 0.22,
		Offset = 0.1,
		Color = Color3.fromRGB(200, 228, 255),
		Decay = Color3.fromRGB(255, 226, 200),
		Glare = 0.15,
		Haze = 0.6,
	})
	-- a sky-blue floor far below: looking down through the clouds shows sky, not a baseplate
	local old = workspace:FindFirstChild("SkyFloor")
	if old then
		old:Destroy()
	end
	local floor = Instance.new("Folder")
	floor.Name = "SkyFloor"
	for i = -2, 2 do
		for j = -2, 2 do -- 5 x 5 tiles of the 2048 part limit: sky to the horizon
			local p = Instance.new("Part")
			p.Name = "Tile"
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
			p.CastShadow = false
			p.Material = Enum.Material.SmoothPlastic
			p.Color = Color3.fromRGB(143, 211, 255) -- the sky's horizon blue (#8FD3FF)
			p.Size = Vector3.new(2048, 1, 2048)
			p.Position = Vector3.new(i * 2048, WorldLayout.SKY_FLOOR_Y, j * 2048)
			p.Parent = floor
		end
	end
	floor.Parent = workspace
	log:debug("applied")
end

function Sky.start() end

return Sky
