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
	-- one Atmosphere only: a second one (left in the place by an inserted asset) greys the sky
	for _, a in Lighting:GetChildren() do
		if a:IsA("Atmosphere") and a.Name ~= "Sky_Atmosphere" then
			a:Destroy()
		end
	end
	effect("Atmosphere", {
		-- sky blue all round: heavy haze tints the skybox's horizon the same blue as the
		-- distance below, so there is no seam where they meet (D47)
		Density = 0.3,
		Offset = 0.1,
		Color = Color3.fromRGB(110, 185, 245),
		Decay = Color3.fromRGB(110, 185, 245),
		Glare = 0,
		Haze = 2.2,
	})
	-- the skybox's bottom face is grey cloud: looking down from the Aviary should show blue
	-- sky, so the bottom reuses the top face (D41)
	local sky = Lighting:FindFirstChildOfClass("Sky")
	if sky then
		sky.SkyboxDn = sky.SkyboxUp
	end
	-- wispy light clouds overhead, so the sky above the Aviary is not empty (D53)
	local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
	clouds.Cover = 0.62
	clouds.Density = 0.35
	clouds.Color = Color3.new(1, 1, 1)
	clouds.Parent = workspace.Terrain
	log:debug("applied")
end

function Sky.start() end

return Sky
