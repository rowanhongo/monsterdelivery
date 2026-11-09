--!strict
-- CocoonShop  (server service)  GREYBOX (D28)
--
-- OWNS: The cocoon counter on Floor 2: a ring at radius 38 round the tube (D19 layout) with six
--   cocoons on it. A first-time player's first cocoon is free (the tutorial's Minto cocoon, D10);
--   after that cocoons cost their rarity's Tips price. The greybox stock is fixed; the 5-minute
--   UTC restock (config/Cocoons) replaces it later. Buying puts the cocoon in your hands (Carry).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Greybox = require(ReplicatedStorage.Shared.util.Greybox)
local HqLayout = require(ReplicatedStorage.Shared.config.HqLayout)
local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Palette = require(ReplicatedStorage.Shared.config.Palette)
local Rarities = require(ReplicatedStorage.Shared.config.Rarities)
local Cocoon = require(ReplicatedStorage.Shared.util.Cocoon)
local TownSpecies = require(ReplicatedStorage.Shared.content.species.town) :: any

local Carry = require(script.Parent.Carry) :: any
local Session = require(script.Parent.Session) :: any
local Station = require(script.Parent.Station) :: any

local log = Logger.new("CocoonShop")

local STOCK = { "Common", "Rare", "Common", "Epic", "Common", "Rare" }
local RING_R, Z = 38, 227.4

local CocoonShop = {}

local function speciesList(): { any }
	return if TownSpecies.List
		then TownSpecies.List
		elseif TownSpecies.Species then TownSpecies.Species
		else TownSpecies
end

local function pick(rarity: string, tutorial: boolean): any
	local pool = {}
	for _, sp in speciesList() do
		if tutorial and sp.Tutorial then
			return sp
		end
		if sp.Rarity == rarity and not sp.Tutorial then
			table.insert(pool, sp)
		end
	end
	return pool[math.random(1, math.max(1, #pool))]
end

local counter: BasePart? = nil -- the stand the guide points at

function CocoonShop.counter(): BasePart?
	return counter
end

local function take(player: Player, species: any)
	local s = Session.get(player)
	if s == nil then
		return
	end
	if #s.Cocoons > 0 or s.Carrying or Carry.holding(player) then
		return -- hands full
	end
	local free = not s.FreeCocoonTaken
	local price = (Rarities.ById :: any)[species.Rarity].PriceTips or 0
	if free then
		species = pick("Common", true) -- the tutorial's Minto cocoon (D10)
		s.FreeCocoonTaken = true
	elseif s.Tips < price then
		log:debug("cannot afford", { player = player.UserId, species = species.Id })
		return
	else
		Session.addTips(player, -price)
	end
	table.insert(s.Cocoons, species)
	Carry.holdCocoon(player, Cocoon.look(species), 3)
	local pod = Station.pod(player)
	Session.setStep(player, "PlaceCocoon", pod and pod.Incubator)
	log:info("cocoon", { player = player.UserId, species = species.Id, free = free })
end

function CocoonShop.init() end

function CocoonShop.start()
	local model = HqLayout.findModel() or workspace:WaitForChild(HqLayout.MODEL_NAME, 30) :: Model?
	if model == nil then
		return
	end
	local pivot = model:GetPivot()
	local f = Greybox.folder(model, "CocoonCounter")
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
		-- each stand holds one species' cocoon; its pattern shows which monster is inside
		local species = pick(rarity, false)
		local cocoon = Cocoon.make(
			f,
			"Cocoon_" .. species.Id,
			cf * CFrame.new(0, 5.9, 0),
			4,
			Cocoon.look(species),
			true
		)
		local price = (Rarities.ById :: any)[rarity].PriceTips
		local pr =
			Greybox.prompt(cocoon, "Buy (" .. tostring(price) .. " Tips)", rarity .. " cocoon")
		pr.Triggered:Connect(function(player)
			take(player, species)
		end)
		if i == 3 then
			counter = cocoon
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
		"COCOON COUNTER",
		Palette.Core.Butter,
		Palette.Core.InkPlum
	)
	-- a first-timer's prompt says it's free
	Players.PlayerAdded:Connect(function(player)
		Session.setStep(player, "GetCocoon", counter)
	end)
	for _, p in Players:GetPlayers() do
		Session.setStep(p, "GetCocoon", counter)
	end
end

return CocoonShop
