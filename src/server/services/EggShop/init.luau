--!strict
-- EggShop  (server service)  GREYBOX (D28)
--
-- OWNS: The egg counter on Floor 2: a ring at radius 38 round the tube (D19 layout) with six
--   eggs on it. A first-time player's first egg is free (the tutorial's Minto egg, D10);
--   after that eggs cost their rarity's Tips price. The greybox stock is fixed; the 5-minute
--   UTC restock (config/Eggs) replaces it later. Buying puts the egg in your hands (Carry).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Greybox = require(ReplicatedStorage.Shared.util.Greybox)
local HqLayout = require(ReplicatedStorage.Shared.config.HqLayout)
local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Palette = require(ReplicatedStorage.Shared.config.Palette)
local Rarities = require(ReplicatedStorage.Shared.config.Rarities)

local Carry = require(script.Parent.Carry) :: any
local Session = require(script.Parent.Session) :: any
local Station = require(script.Parent.Station) :: any

local log = Logger.new("EggShop")

local STOCK = { "Common", "Rare", "Common", "Epic", "Common", "Rare" }
local RING_R, Z = 38, 227.4

local EggShop = {}

local counter: BasePart? = nil

function EggShop.counter(): BasePart?
	return counter
end

local function take(player: Player, rarity: string)
	local s = Session.get(player)
	if s == nil then
		return
	end
	if #s.Eggs > 0 or s.Carrying or Carry.holding(player) then
		return -- hands full
	end
	local free = not s.FreeEggTaken
	local price = (Rarities.ById :: any)[rarity].PriceTips or 0
	if free then
		rarity = "Common"
		s.FreeEggTaken = true
	elseif s.Tips < price then
		log:debug("cannot afford", { player = player.UserId, rarity = rarity })
		return
	else
		Session.addTips(player, -price)
	end
	table.insert(s.Eggs, rarity)
	Carry.hold(player, "Egg", (Palette.Rarity :: any)[rarity], 2.4)
	local pod = Station.pod(player)
	Session.setStep(player, "PlaceEgg", pod and pod.Incubator)
	log:info("egg", { player = player.UserId, rarity = rarity, free = free })
end

function EggShop.init() end

function EggShop.start()
	local model = HqLayout.findModel() or workspace:WaitForChild(HqLayout.MODEL_NAME, 30) :: Model?
	if model == nil then
		return
	end
	local pivot = model:GetPivot()
	local f = Greybox.folder(model, "EggCounter")
	for i, rarity in STOCK do
		-- six stands spread round the front half of the ring, either side of the tube door
		local a = math.rad(-90 + (i - 3.5) * 26)
		local pos = HqLayout.world(pivot, RING_R * math.cos(a), RING_R * math.sin(a), Z)
		local look = HqLayout.world(pivot, 0, 0, Z)
		local cf = CFrame.lookAt(pos, Vector3.new(look.X, pos.Y, look.Z))
		Greybox.part(
			f,
			"Stand",
			cf * CFrame.new(0, 1.75, 0),
			Vector3.new(6, 3.5, 6),
			Palette.Core.Walnut
		)
		Greybox.part(
			f,
			"Top",
			cf * CFrame.new(0, 3.65, 0),
			Vector3.new(6.6, 0.3, 6.6),
			Palette.Core.ParcelKraft
		)
		local egg = Greybox.ball(
			f,
			"Egg_" .. rarity,
			(cf * CFrame.new(0, 5.6, 0)).Position,
			3.4,
			(Palette.Rarity :: any)[rarity]
		)
		egg.Size = Vector3.new(3, 3.8, 3)
		local price = (Rarities.ById :: any)[rarity].PriceTips
		local pr = Greybox.prompt(egg, "Buy (" .. tostring(price) .. " Tips)", rarity .. " egg")
		pr.Triggered:Connect(function(player)
			take(player, rarity)
		end)
		if i == 3 then
			counter = egg
		end
	end
	Greybox.sign(
		f,
		"Sign",
		CFrame.lookAt(
			HqLayout.world(pivot, 0, -RING_R - 6, Z + 10),
			HqLayout.world(pivot, 0, -100, Z + 10)
		),
		Vector2.new(18, 4),
		"EGG COUNTER",
		Palette.Core.Butter,
		Palette.Core.InkPlum
	)
	-- a first-timer's prompt says it's free
	Players.PlayerAdded:Connect(function(player)
		Session.setStep(player, "GetEgg", counter)
	end)
	for _, p in Players:GetPlayers() do
		Session.setStep(p, "GetEgg", counter)
	end
end

return EggShop
