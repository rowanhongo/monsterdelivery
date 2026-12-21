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
local Palette = require(ReplicatedStorage.Shared.config.Palette)

local log = Logger.new("Sky")

local LOOK = {
	ClockTime = 13.5,
	Brightness = 2.6,
	Ambient = Color3.fromRGB(150, 160, 190), -- shade is a cool blue, not grey
	OutdoorAmbient = Palette.Sky.BlushShade, -- soft pink shade under the blush sky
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

local CLOUDS_ABOVE_Y = 1700 -- well above the sky portal (y 980) so it is never hidden
local CLOUDS_SPREAD = 2 -- the painted cloud sheets are stretched this much wider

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
	-- one Atmosphere and one Bloom only: extras left in the place by inserted assets grey the
	-- sky (Atmosphere) or make the whole map glow (a second, full-strength Bloom; D79)
	for _, a in Lighting:GetChildren() do
		if
			(a:IsA("Atmosphere") and a.Name ~= "Sky_Atmosphere")
			or (a:IsA("BloomEffect") and a.Name ~= "Sky_BloomEffect")
		then
			a:Destroy()
		end
	end
	effect("Atmosphere", {
		-- airy sunset gradient: thin haze (low density) so the air stays clear, a peach horizon
		-- (Color) fading up into lavender (Decay)
		Density = 0.12,
		Offset = 0.6,
		Color = Palette.Sky.BlushHaze,
		Decay = Palette.Sky.BlushDecay,
		Glare = 0.3, -- was 0.6: the map glowed (D79)
		Haze = 1.6,
	})
	-- the skybox's bottom face is grey cloud: looking down from the Aviary should show blue
	-- sky, so the bottom reuses the top face (D41)
	local sky = Lighting:FindFirstChildOfClass("Sky")
	if sky then
		sky.SkyboxDn = sky.SkyboxUp
	end
	-- the sky above the Aviary: a copy of the painted beam clouds below (workspace.clouds,
	-- y 223), lifted above the portal, so the sky matches top and bottom (D64; replaces the
	-- Roblox Terrain clouds of D53)
	local old = workspace.Terrain:FindFirstChildOfClass("Clouds")
	if old then
		old:Destroy()
	end
	local below = workspace:FindFirstChild("clouds")
	if below and below:IsA("Model") and workspace:FindFirstChild("cloudsAbove") == nil then
		-- stretch the painted sheets wider in every direction (spread from the centre and
		-- grow each sheet by the same factor), so the edge never shows from the islands
		local centre = below:GetBoundingBox().Position
		for _, part in below:GetDescendants() do
			if part:IsA("BasePart") then
				local off = part.Position - centre
				part.Size = Vector3.new(
					part.Size.X * CLOUDS_SPREAD,
					part.Size.Y,
					part.Size.Z * CLOUDS_SPREAD
				)
				part.Position = centre
					+ Vector3.new(off.X * CLOUDS_SPREAD, off.Y, off.Z * CLOUDS_SPREAD)
			end
		end
		local above = below:Clone()
		above.Name = "cloudsAbove"
		above:PivotTo(below:GetPivot() + Vector3.new(0, CLOUDS_ABOVE_Y - below:GetPivot().Y, 0))
		above.Parent = workspace
	end
	log:debug("applied")
end

function Sky.start() end

return Sky
