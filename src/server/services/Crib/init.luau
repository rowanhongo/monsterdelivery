--!strict
-- Crib  (server service)  GREYBOX (D28, D54)
--
-- OWNS: The babies waiting in each pod's crib (starter crib holds 4, SPEC). Click a baby (or use
--   the crib's prompt for the first one) and choose (CribOffer -> client):
--     * Deliver: pick it up to carry it to a house;
--     * Send to Baby Inc: pay double its delivery Tips to have your sister's company take it
--       off your hands, at most SEND_PER_WINDOW times per 15-minute UTC window (D54). A new
--       player's first FREE_SENDS are free, counted in the saved profile (D55, D56).
--   Greybox babies are spheres; each species gets its own colour until the baby kit exists.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Greybox = require(ReplicatedStorage.Shared.util.Greybox)
local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Net = require(ReplicatedStorage.Shared.net)
local Palette = require(ReplicatedStorage.Shared.config.Palette)

local Carry = require(script.Parent.Carry) :: any
local Data = require(script.Parent.Data) :: any
local Session = require(script.Parent.Session) :: any
local Station = require(script.Parent.Station) :: any

local log = Logger.new("Crib")

local CRIB_SLOTS = 4
local SEND_PER_WINDOW = 4
local SEND_WINDOW_SECONDS = 15 * 60
local SEND_COST = 2 -- x the baby's delivery Tips
local FREE_SENDS = 4 -- a new player's first sends cost nothing (D55)

local Crib = {}

Crib.SLOTS = CRIB_SLOTS

-- greybox baby colour: a stable pick per species, so the same baby always looks the same
local COLOURS = {
	Palette.Core.PostboxTeal,
	Palette.Core.Butter,
	Palette.Feedback.Warn,
	Palette.Rarity.Rare,
	Palette.Feedback.Good,
	Palette.Core.StampRed,
}
local function colourOf(id: string): Color3
	local h = 0
	for i = 1, #id do
		h = (h * 31 + string.byte(id, i)) % 100003
	end
	return COLOURS[h % #COLOURS + 1]
end

local wired: { [number]: boolean } = {}
local nextId = 0
local sends: { [Player]: { Window: number, Count: number } } = {}
-- free sends used, saved in the profile (D56); 0 while the profile is still loading
local function freeUsed(player: Player): number
	local data = Data.get(player)
	return if data then data.BabyIncFreeUsed or 0 else FREE_SENDS
end

local function costOf(player: Player, baby: any): number
	return if freeUsed(player) < FREE_SENDS then 0 else baby.Tips * SEND_COST
end

local function layout(pod: any, s: any)
	for i, b in s.Crib do
		if b.Ball then
			b.Ball.Position = (pod.Crib.CFrame * CFrame.new(0, 0.5, -4.5 + (i - 1) * 3)).Position
		end
	end
end

local function sendsLeft(player: Player): number
	local w = os.time() // SEND_WINDOW_SECONDS
	local rec = sends[player]
	if rec == nil or rec.Window ~= w then
		return SEND_PER_WINDOW
	end
	return SEND_PER_WINDOW - rec.Count
end

local function find(player: Player, id: any): (any, number?, any)
	local s = Session.get(player)
	local pod = Station.pod(player)
	if s == nil or pod == nil then
		return nil, nil, nil
	end
	for i, b in s.Crib do
		if b.Id == id then
			return s, i, pod
		end
	end
	return s, nil, pod
end

local function offer(player: Player, baby: any)
	Net.fireClient("CribOffer", player, {
		Id = baby.Id,
		Name = baby.Name,
		Rarity = baby.Rarity,
		Tips = baby.Tips,
		Cost = costOf(player, baby),
		SendsLeft = sendsLeft(player),
		SendsMax = SEND_PER_WINDOW,
	})
end

local function remove(s: any, i: number, pod: any): any
	local baby = table.remove(s.Crib, i)
	if baby.Ball then
		baby.Ball:Destroy()
		baby.Ball = nil
	end
	layout(pod, s)
	return baby
end

local function deliver(player: Player, id: any)
	local s, i, pod = find(player, id)
	if s == nil or i == nil then
		return
	end
	if s.Carrying then
		Net.fireClient("CrateOpened", player, { Message = "Your hands are full" })
		return
	end
	local baby = remove(s, i, pod)
	s.Carrying = baby
	Carry.hold(player, "Baby", baby.Color, 3)
	log:info("picked up", { player = player.UserId, species = baby.SpeciesId })
end

local function send(player: Player, id: any)
	local s, i, pod = find(player, id)
	if s == nil or i == nil then
		return
	end
	local baby = s.Crib[i]
	local cost = costOf(player, baby)
	if sendsLeft(player) <= 0 then
		Net.fireClient("CrateOpened", player, { Message = "Baby Inc is full up! Try again later" })
		return
	elseif s.Tips < cost then
		Net.fireClient("CrateOpened", player, { Message = "Not enough Tips (" .. cost .. ")" })
		return
	end
	local w = os.time() // SEND_WINDOW_SECONDS
	local rec = sends[player]
	if rec == nil or rec.Window ~= w then
		rec = { Window = w, Count = 0 }
		sends[player] = rec
	end
	rec.Count += 1
	if cost == 0 then
		local data = Data.get(player)
		if data then
			data.BabyIncFreeUsed = (data.BabyIncFreeUsed or 0) + 1
		end
	end
	Session.addTips(player, -cost)
	remove(s, i, pod)
	Net.fireClient("CrateOpened", player, { Message = "Sent " .. baby.Name .. " to Baby Inc" })
	log:info("sent to Baby Inc", { player = player.UserId, species = baby.SpeciesId, cost = cost })
end

local function wire(pod: any)
	if wired[pod.Index] then
		return
	end
	wired[pod.Index] = true
	local prompt = Greybox.prompt(pod.Crib, "Choose a baby", "Crib")
	prompt.Triggered:Connect(function(player)
		local mine = Station.pod(player)
		local s = Session.get(player)
		if mine == nil or mine.Index ~= pod.Index or s == nil or #s.Crib == 0 then
			return
		end
		offer(player, s.Crib[1])
	end)
end

function Crib.add(player: Player, pod: any, species: any)
	local s = Session.get(player)
	if s == nil or #s.Crib >= CRIB_SLOTS then
		return
	end
	wire(pod)
	nextId += 1
	local color = colourOf(species.Id)
	local ball = Greybox.ball(
		pod.Folder,
		"Baby_" .. species.Name,
		pod.Crib.Position,
		2.6,
		color,
		{ CanCollide = false }
	)
	local baby = {
		Id = nextId,
		SpeciesId = species.Id,
		Name = species.Name,
		Rarity = species.Rarity,
		Tips = species.Tips,
		Color = color,
		Ball = ball,
	}
	-- click (or tap) the baby itself to choose what to do with it
	local click = Instance.new("ClickDetector")
	click.MaxActivationDistance = 24
	click.MouseClick:Connect(function(who)
		if who == player then
			offer(player, baby)
		end
	end)
	click.Parent = ball
	table.insert(s.Crib, baby)
	layout(pod, s)
end

function Crib.init()
	Net.listen("CribDeliver", function(player, id)
		if Net.isInteger(id, 1, math.huge) then
			deliver(player, id)
		end
	end)
	Net.listen("CribSend", function(player, id)
		if Net.isInteger(id, 1, math.huge) then
			send(player, id)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		sends[player] = nil
	end)
end

function Crib.start() end

return Crib
