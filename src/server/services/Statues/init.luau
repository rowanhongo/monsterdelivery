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
	{ Kind = "StorkBoss", Clip = "Flex", At = 1.5, Height = 11, Text = "MONSTER INC CEO" },
	{ Kind = "StorkSis", Clip = "Idle", At = 0, Height = 10.5, Text = "BABY INC CEO" },
}

local Statues = {}

local function plaque(plinth: BasePart, text: string)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 50
	gui.LightInfluence = 1
	local plate = Instance.new("Frame")
	plate.AnchorPoint = Vector2.new(0.5, 0.5)
	plate.Position = UDim2.fromScale(0.5, 0.5)
	plate.Size = UDim2.fromScale(0.8, 0.34)
	plate.BackgroundColor3 = Palette.Statue.Plaque
	Instance.new("UICorner", plate).CornerRadius = UDim.new(0, 12)
	local stroke = Instance.new("UIStroke", plate)
	stroke.Color, stroke.Thickness = Palette.Statue.Letters, 4
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(0.9, 0.8)
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Palette.Statue.Letters
	label.Text = text
	label.Parent = plate
	plate.Parent = gui
	gui.Parent = plinth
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
