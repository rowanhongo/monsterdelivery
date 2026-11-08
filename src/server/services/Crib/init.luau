--!strict
-- Crib  (server service)  GREYBOX (D28)
--
-- OWNS: The babies waiting in each pod's crib (starter crib holds 4, SPEC) and picking one
--   up to carry it to a house. Greybox babies are spheres; each species gets its own colour
--   from the bible until the procedural baby kit exists.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Greybox = require(ReplicatedStorage.Shared.util.Greybox)
local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Palette = require(ReplicatedStorage.Shared.config.Palette)

local Carry = require(script.Parent.Carry) :: any
local RouteRun = require(script.Parent.RouteRun) :: any
local Session = require(script.Parent.Session) :: any
local Station = require(script.Parent.Station) :: any

local log = Logger.new("Crib")

local CRIB_SLOTS = 4
local BABY_COLOURS = {
	Palette.Core.PostboxTeal,
	Palette.Core.Butter,
	Palette.Feedback.Warn,
	Palette.Rarity.Rare,
	Palette.Feedback.Good,
	Palette.Core.StampRed,
}

local Crib = {}

local wired: { [number]: boolean } = {}

local function colourOf(speciesId: string): Color3
	local h = 0
	for i = 1, #speciesId do
		h = (h * 31 + string.byte(speciesId, i)) % 1000
	end
	return BABY_COLOURS[h % #BABY_COLOURS + 1]
end

local function layout(pod: any, s: any)
	for i, b in s.Crib do
		if b.Ball then
			b.Ball.Position = (pod.Crib.CFrame * CFrame.new(0, 0.5, -4.5 + (i - 1) * 3)).Position
		end
	end
end

local function wire(pod: any)
	if wired[pod.Index] then
		return
	end
	wired[pod.Index] = true
	local prompt = Greybox.prompt(pod.Crib, "Pick up", "Crib")
	prompt.Triggered:Connect(function(player)
		local mine = Station.pod(player)
		local s = Session.get(player)
		if mine == nil or mine.Index ~= pod.Index or s == nil or #s.Crib == 0 then
			return
		end
		if s.Carrying or #s.Eggs > 0 then
			return -- hands full
		end
		local baby = table.remove(s.Crib, 1)
		if baby.Ball then
			baby.Ball:Destroy()
			baby.Ball = nil
		end
		s.Carrying = baby
		Carry.hold(player, "Baby", baby.Color, 3)
		layout(pod, s)
		Session.setStep(player, "RouteBoard", RouteRun.board())
		log:info("picked up", { player = player.UserId, species = baby.SpeciesId })
	end)
end

function Crib.add(player: Player, pod: any, species: any)
	local s = Session.get(player)
	if s == nil or #s.Crib >= CRIB_SLOTS then
		return
	end
	wire(pod)
	local color = colourOf(species.Id)
	local ball = Greybox.ball(
		pod.Folder,
		"Baby_" .. species.Name,
		pod.Crib.Position,
		2.6,
		color,
		{ CanCollide = false }
	)
	table.insert(s.Crib, {
		SpeciesId = species.Id,
		Name = species.Name,
		Tips = species.Tips,
		Color = color,
		Ball = ball,
	})
	layout(pod, s)
	Session.setStep(player, "PickUp", pod.Crib)
end

function Crib.init() end

function Crib.start() end

return Crib
