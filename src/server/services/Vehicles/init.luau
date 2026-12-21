--!strict
-- Vehicles  (server service)
--
-- OWNS: the vehicle stall on Floor 2 (Jungle Juice's gem stall, in our colours: a counter
--   under a striped awning, the board floating on it, and a glowing pad in front: stand on
--   the pad and the client opens the shop), buying with gems (BuyVehicle), and parking what
--   you own on your pod's vehicle pad (its "Equip" prompt; VehiclePad draws it).
--   Attributes on the player: Vehicles ("Skateboard,..." owned), Vehicle (the parked one,
--   ridden on runs), Guide (the after-day-one guide's step, Tutorial client controller).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Greybox = require(ReplicatedStorage.Shared.util.Greybox)
local HqLayout = require(ReplicatedStorage.Shared.config.HqLayout)
local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Net = require(ReplicatedStorage.Shared.net)
local Palette = require(ReplicatedStorage.Shared.config.Palette)
local VehicleConfig = require(ReplicatedStorage.Shared.config.Vehicles)
local Bandana = require(ReplicatedStorage.Shared.util.Bandana)

local Data = require(script.Parent.Data) :: any
local Session = require(script.Parent.Session) :: any
local VehiclePad = require(script.Parent.VehiclePad) :: any

local log = Logger.new("Vehicles")
local C = Palette.Core

local Vehicles = {}

-- Floor 2 (with the Boss: new players never change floors), south side, west of the tube's doorway (Blender x, y): faces the doorway
local STALL = Vector2.new(36, -30)
local FACE = Vector2.new(0, -24)

local function setGuide(player: Player, data: any, guide: string?)
	data.Tutorial.Guide = guide
	player:SetAttribute("Guide", if guide == "Done" then nil else guide)
end

local function publish(player: Player, data: any)
	local owned = {}
	for id in data.Vehicles do
		table.insert(owned, id)
	end
	player:SetAttribute("Vehicles", if #owned > 0 then table.concat(owned, ",") else nil)
	player:SetAttribute("Vehicle", data.EquippedVehicle)
end

local function buildStall(model: Model)
	local f = Greybox.folder(workspace, "VehicleShop")
	local p = model:GetPivot()
	local floor = HqLayout.FLOORS[2]
	local y = floor.Z + HqLayout.TILE_TOP
	local at = HqLayout.world(p, STALL.X, STALL.Y, y)
	local face = HqLayout.world(p, FACE.X, FACE.Y, y)
	local cf = CFrame.lookAt(at, Vector3.new(face.X, at.Y, face.Z)) -- front = -Z
	local function box(name: string, offset: Vector3, size: Vector3, colour: Color3, props: any?)
		return Greybox.part(f, name, cf * CFrame.new(offset), size, colour, props)
	end
	box("Counter", Vector3.new(0, 1.75, 0), Vector3.new(12, 3.5, 3), C.Walnut)
	box("CounterTop", Vector3.new(0, 3.7, 0), Vector3.new(13, 0.4, 3.8), C.CreamPaper)
	box("Back", Vector3.new(0, 5.5, 3), Vector3.new(14, 11, 1), C.ParcelKraft)
	for _, x in { -6.5, 6.5 } do
		box("Post", Vector3.new(x, 5.5, -1.3), Vector3.new(0.8, 11, 0.8), C.Walnut)
	end
	-- the striped awning, tipped down toward the front
	for i = 0, 6 do
		local stripe = Greybox.part(
			f,
			"Awning",
			cf * CFrame.new(-6 + i * 2, 11.3, 0) * CFrame.Angles(math.rad(-14), 0, 0),
			Vector3.new(2, 0.4, 6),
			if i % 2 == 0 then C.PostboxTeal else C.CreamPaper
		)
		stripe.CanCollide = false
	end
	local sign = Greybox.sign(
		f,
		"Sign",
		cf * CFrame.new(0, 13.4, -0.6),
		Vector2.new(10, 2.4),
		"STORK SHOP",
		C.StampRed,
		C.CreamPaper
	)
	local label = sign:FindFirstChild("Label", true) :: TextLabel
	label.Font = Enum.Font.LuckiestGuy
	local stroke = Instance.new("UIStroke")
	stroke.Color, stroke.Thickness = C.InkPlum, 3
	stroke.Parent = label
	-- the bandana for sale, turning over the counter (the client VehiclePad spins VehicleFloat)
	do
		local b = Bandana.build(2.4)
		local home = (cf * CFrame.new(0, 6.2, 0)).Position
		b.CFrame = CFrame.new(home)
		b:SetAttribute("Home", home)
		b.Name = "Display"
		CollectionService:AddTag(b, "VehicleFloat")
		b.Parent = f
	end
	-- the hologram pad in front: standing on it opens the shop (client Vehicles controller)
	local pad = Greybox.disc(
		f,
		"ShopPad",
		(cf * CFrame.new(0, 0.12, -7)).Position,
		11,
		0.2,
		C.PostboxTeal,
		{
			Material = Enum.Material.Neon,
			Transparency = 0.45,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
		}
	)
	pad:SetAttribute("ShopPad", true)
end

local function buy(player: Player, id: any): any
	local v = VehicleConfig.get(id)
	local data = Data.get(player)
	if v == nil or data == nil then
		return { Ok = false, Reason = "Unknown" }
	end
	if data.Vehicles[v.Id] then
		return { Ok = false, Reason = "Owned" }
	end
	local s = Session.get(player)
	if s == nil or s.Tips < v.Price then
		return { Ok = false, Reason = "Gems" }
	end
	Session.addTips(player, -v.Price)
	data.Vehicles[v.Id] = true
	publish(player, data)
	data.EquippedVehicle = v.Id -- you ride what you buy (swap in the Inventory)
	publish(player, data)
	if data.Tutorial.Guide == "Shop" or data.Tutorial.Guide == "Equip" then
		-- the last step of the guide (training came before it)
		setGuide(player, data, "Done")
	end
	VehiclePad.refresh(player)
	log:info("bought", { player = player.UserId, vehicle = v.Id, price = v.Price })
	return { Ok = true }
end

-- the pad's Equip prompt: parks the first owned vehicle that isn't parked yet
function Vehicles.equip(player: Player)
	local data = Data.get(player)
	if data == nil then
		return
	end
	for _, v in VehicleConfig.List do
		if data.Vehicles[v.Id] and data.EquippedVehicle ~= v.Id then
			data.EquippedVehicle = v.Id
			publish(player, data)
			VehiclePad.refresh(player)
			if data.Tutorial.Guide == "Equip" then
				setGuide(player, data, "Done")
			end
			log:info("equipped", { player = player.UserId, vehicle = v.Id })
			return
		end
	end
end

-- whether the pad's Equip prompt should show for this player
function Vehicles.canEquip(player: Player): boolean
	local data = Data.get(player)
	if data == nil then
		return false
	end
	for id in data.Vehicles do
		if data.EquippedVehicle ~= id then
			return true
		end
	end
	return false
end

function Vehicles.init()
	Net.handle("BuyVehicle", buy)
	Data.onLoaded(function(player: Player, data: any)
		publish(player, data)
		local g = data.Tutorial.Guide
		player:SetAttribute("Guide", if g == "Done" then nil else g)
	end)
end

function Vehicles.start()
	local model = HqLayout.findModel() or workspace:WaitForChild(HqLayout.MODEL_NAME, 30) :: Model?
	if model then
		buildStall(model)
	end
end

return Vehicles
