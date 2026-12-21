--!strict
-- GemShop  (server service)  (2026-11-22)
--
-- OWNS: the Gem Shop stall on Floor 2, across the room from the vehicle stall (the starter
--   shops live on Floor 2 with the Boss, so new players never have to change floors). E opens
--   the gem packs screen (client GemShop). Robux sales aren't wired yet.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Greybox = require(ReplicatedStorage.Shared.util.Greybox)
local HqLayout = require(ReplicatedStorage.Shared.config.HqLayout)
local Net = require(ReplicatedStorage.Shared.net)
local Palette = require(ReplicatedStorage.Shared.config.Palette)

local C = Palette.Core

-- Floor 2 (Blender x, y): the mirror of the vehicle stall (36, -30), facing the doorway
local STALL = Vector2.new(-36, -30)
local FACE = Vector2.new(0, -24)

local GemShop = {}

local function stall(model: Model)
	local f = Greybox.folder(workspace, "GemShop")
	local p = model:GetPivot()
	local y = HqLayout.FLOORS[2].Z + HqLayout.TILE_TOP
	local at = HqLayout.world(p, STALL.X, STALL.Y, y)
	local face = HqLayout.world(p, FACE.X, FACE.Y, y)
	local cf = CFrame.lookAt(at, Vector3.new(face.X, at.Y, face.Z))
	local function box(n: string, offset: Vector3, size: Vector3, col: Color3)
		return Greybox.part(f, n, cf * CFrame.new(offset), size, col)
	end
	local counter = box("Counter", Vector3.new(0, 1.75, 0), Vector3.new(12, 3.5, 3), C.Walnut)
	box("CounterTop", Vector3.new(0, 3.7, 0), Vector3.new(13, 0.4, 3.8), C.CreamPaper)
	box("Back", Vector3.new(0, 5.5, 3), Vector3.new(14, 11, 1), C.ParcelKraft)
	for _, x in { -6.5, 6.5 } do
		box("Post", Vector3.new(x, 5.5, -1.3), Vector3.new(0.8, 11, 0.8), C.Walnut)
	end
	for i = 0, 6 do
		local stripe = Greybox.part(
			f,
			"Awning",
			cf * CFrame.new(-6 + i * 2, 11.3, 0) * CFrame.Angles(math.rad(-14), 0, 0),
			Vector3.new(2, 0.4, 6),
			if i % 2 == 0 then Palette.Rarity.Rare else C.CreamPaper
		)
		stripe.CanCollide = false
	end
	local sign = Greybox.sign(
		f,
		"Sign",
		cf * CFrame.new(0, 13.4, -0.6),
		Vector2.new(10, 2.4),
		"GEM SHOP",
		C.StampRed,
		C.CreamPaper
	)
	local label = sign:FindFirstChild("Label", true) :: TextLabel?
	if label then
		label.Font = Enum.Font.LuckiestGuy
		local stroke = Instance.new("UIStroke")
		stroke.Color, stroke.Thickness = C.InkPlum, 3
		stroke.Parent = label
	end
	local prompt = Greybox.prompt(counter, "Get gems", "GEM SHOP")
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Triggered:Connect(function(p)
		Net.fireClient("GemShopOpen", p)
	end)
end

function GemShop.init() end

function GemShop.start()
	local model = HqLayout.findModel() or workspace:WaitForChild(HqLayout.MODEL_NAME, 30) :: Model?
	if model then
		stall(model)
	end
end

return GemShop
