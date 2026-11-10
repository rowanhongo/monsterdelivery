--!strict
-- Statues  (server service)
--
-- OWNS: The stone statues of the boss and his sister either side of the chute on Floor 1
--   (D44). Each is a still, posed, one-colour copy of the imported stork (StorkRig.statue) on
--   a square plinth with a plaque. Built once at start; nothing animates them.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HqLayout = require(ReplicatedStorage.Shared.config.HqLayout)
local Palette = require(ReplicatedStorage.Shared.config.Palette)
local Logger = require(ReplicatedStorage.Shared.util.Logger)
local StorkRig = require(ReplicatedStorage.Shared.util.StorkRig)

local log = Logger.new("Statues")

local PLINTH = Vector3.new(6, 3, 6)
-- kind, the pose (clip, seconds in), height in studs, plaque text
local STATUES = {
	{ Kind = "StorkBoss", Clip = "Flex", At = 1.5, Height = 11, Text = "MONSTER INC" },
	{ Kind = "StorkSis", Clip = "Idle", At = 0, Height = 10.5, Text = "BABY INC" },
}

local Statues = {}

-- A bronze plate fixed to the plinth's front: raised, riveted at the corners, the name cut
-- into it in a serif face like a real statue plate.
local function plaque(plinth: BasePart, text: string)
	local plate = Instance.new("Part")
	plate.Name = "Plaque"
	plate.Anchored, plate.CanCollide = true, false
	plate.Size = Vector3.new(4, 1.1, 0.12)
	plate.Color = Palette.Statue.Bronze
	plate.Material = Enum.Material.Metal
	plate.CFrame = plinth.CFrame * CFrame.new(0, 0.2, -PLINTH.Z / 2 - 0.06)
	plate.Parent = plinth
	for _, c in { Vector2.new(-1, -1), Vector2.new(1, -1), Vector2.new(-1, 1), Vector2.new(1, 1) } do
		local rivet = Instance.new("Part")
		rivet.Shape = Enum.PartType.Ball
		rivet.Name = "Rivet"
		rivet.Anchored, rivet.CanCollide = true, false
		rivet.Size = Vector3.one * 0.14
		rivet.Color = Palette.Statue.Bronze
		rivet.Material = Enum.Material.Metal
		rivet.CFrame = plate.CFrame * CFrame.new(c.X * 1.82, c.Y * 0.4, -0.06)
		rivet.Parent = plate
	end
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 80
	gui.LightInfluence = 1
	local border = Instance.new("Frame")
	border.AnchorPoint = Vector2.new(0.5, 0.5)
	border.Position = UDim2.fromScale(0.5, 0.5)
	border.Size = UDim2.fromScale(0.86, 0.66)
	border.BackgroundTransparency = 1
	local stroke = Instance.new("UIStroke", border)
	stroke.Color, stroke.Thickness = Palette.Statue.Engraved, 2
	border.Parent = gui
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.Size = UDim2.fromScale(0.78, 0.5)
	label.Font = Enum.Font.Garamond
	label.TextScaled = true
	label.TextColor3 = Palette.Statue.Engraved
	label.Text = text
	label.Parent = gui
	gui.Parent = plate
end

function Statues.init() end

function Statues.start()
	local hq = HqLayout.findModel()
	if hq == nil then
		log:warn("HQ missing")
		return
	end
	local pivot = hq:GetPivot()
	local centre = HqLayout.onFloor(pivot, 1, Vector2.zero)
	local folder = Instance.new("Folder")
	folder.Name = "Statues"
	for _, s in STATUES do
		local foot = HqLayout.onFloor(pivot, 1, HqLayout.STATUES[s.Kind])
		local facing = CFrame.lookAt(foot, Vector3.new(centre.X, foot.Y, centre.Z))
		local plinth = Instance.new("Part")
		plinth.Name = s.Kind .. "Plinth"
		plinth.Anchored = true
		plinth.Size = PLINTH
		plinth.Color = Palette.Statue.Plinth
		plinth.Material = Enum.Material.Slate
		plinth.CFrame = facing + Vector3.new(0, PLINTH.Y / 2, 0)
		plaque(plinth, s.Text)
		plinth.Parent = folder
		local statue = StorkRig.statue(s.Kind, s.Clip, s.At, s.Height, Palette.Statue.Stone)
		statue.Name = s.Kind .. "Statue"
		statue:PivotTo(facing * statue:GetPivot() + Vector3.new(0, PLINTH.Y, 0))
		statue.Parent = folder
	end
	folder.Parent = workspace
	log:info("placed", { count = #STATUES })
end

return Statues
