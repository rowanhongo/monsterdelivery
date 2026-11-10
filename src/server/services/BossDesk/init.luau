--!strict
-- BossDesk  (server service)
--
-- OWNS: Placing the boss stork's desk (the user's "Old Fashioned Desk" model in Workspace) on
--   Floor 2, just ahead of the first spawn, so the new hire spawns in front of it and the boss
--   stands behind it (D42). The boss himself is drawn by each client (controllers/BossStork).
--   A framed photo of the boss and his sister stands on the desk, facing the new hire (D44).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HqLayout = require(ReplicatedStorage.Shared.config.HqLayout)
local Palette = require(ReplicatedStorage.Shared.config.Palette)
local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("BossDesk")

local DESK_NAME = "Old Fashioned Desk"
local FRONT_TURN = CFrame.Angles(0, math.pi, 0) -- the model's front is its -LookVector
-- art/stork/BossPhoto.png once uploaded (the user uploads, never bulk); blank cream until then
local PHOTO = ""
local FRAME = Vector3.new(1.5, 1.5, 0.14)

local BossDesk = {}

-- A small standing frame: walnut border, the photo inset on its front, a strut behind.
local function photoFrame(): Model
	local m = Instance.new("Model")
	m.Name = "BossPhoto"
	local frame = Instance.new("Part")
	frame.Name = "Frame"
	frame.Anchored, frame.CanCollide = true, false
	frame.Size = FRAME
	frame.Color = Palette.Stork.Walnut
	frame.Material = Enum.Material.Wood
	frame.Parent = m
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 200
	gui.LightInfluence = 1
	local photo = Instance.new("ImageLabel")
	photo.AnchorPoint = Vector2.new(0.5, 0.5)
	photo.Position = UDim2.fromScale(0.5, 0.5)
	photo.Size = UDim2.fromScale(0.84, 0.84)
	photo.BackgroundColor3 = Palette.Core.CreamPaper
	photo.BorderSizePixel = 0
	photo.Image = PHOTO
	photo.ScaleType = Enum.ScaleType.Crop
	photo.Parent = gui
	gui.Parent = frame
	local strut = Instance.new("Part")
	strut.Name = "Strut"
	strut.Anchored, strut.CanCollide = true, false
	strut.Size = Vector3.new(0.3, 1.3, 0.1)
	strut.Color = Palette.Stork.Walnut
	strut.Material = Enum.Material.Wood
	strut.CFrame = frame.CFrame * CFrame.new(0, -0.08, 0.3) * CFrame.Angles(math.rad(-25), 0, 0)
	strut.Parent = m
	m.PrimaryPart = frame
	return m
end

function BossDesk.init() end

function BossDesk.start()
	local desk = workspace:FindFirstChild(DESK_NAME) :: Model?
	local model = HqLayout.findModel()
	if desk == nil or model == nil then
		log:warn("desk or HQ missing", { desk = desk ~= nil })
		return
	end
	local pivot = model:GetPivot()
	local at = HqLayout.onFloor(pivot, 2, HqLayout.BOSS_DESK)
	local you = HqLayout.onFloor(pivot, 2, Vector2.new(0, -24))
	for _, p in desk:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = true
		end
	end
	-- turn it to face the spawn, then sit its bottom on the floor
	local cf, size = desk:GetBoundingBox()
	local offset = desk:GetPivot():ToObjectSpace(cf)
	local want = CFrame.lookAt(at, Vector3.new(you.X, at.Y, you.Z)) * FRONT_TURN
	desk:PivotTo((want + Vector3.new(0, size.Y / 2, 0)) * offset:Inverse())
	-- the photo on the desk's right-hand end (as the new hire sees it), turned a little toward
	-- them and leaning back on its strut
	local top = want * CFrame.new(-size.X / 2 + 1.1, size.Y, -size.Z / 2 + 1.2)
	local frame = photoFrame()
	frame:PivotTo(
		top
			* CFrame.Angles(0, math.rad(-20), 0)
			* CFrame.new(0, FRAME.Y / 2 * 0.95, 0)
			* CFrame.Angles(math.rad(12), 0, 0)
	)
	frame.Parent = desk
	log:info("placed")
end

return BossDesk
