--!strict
-- Incubator  (server service)  GREYBOX (D28)
--
-- OWNS: Each pod's incubator: place the egg you carry, let it warm, press E to hatch. The
--   baby goes into the pod's crib (Crib.add). The first hatch is always Minto (D10).
--   Greybox warm times: 10 s for the tutorial egg, 20 s for the rest, so the loop can be
--   played start to finish in minutes (config/Rarities has the real times).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Greybox = require(ReplicatedStorage.Shared.util.Greybox)
local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Net = require(ReplicatedStorage.Shared.net)
local Palette = require(ReplicatedStorage.Shared.config.Palette)
local WorldLayout = require(ReplicatedStorage.Shared.config.WorldLayout)
local TownSpecies = require(ReplicatedStorage.Shared.content.species.town) :: any

local Carry = require(script.Parent.Carry) :: any
local Crib = require(script.Parent.Crib) :: any
local Session = require(script.Parent.Session) :: any
local Station = require(script.Parent.Station) :: any

local log = Logger.new("Incubator")

local GREYBOX_WARM = 20

local Incubator = {}

local function speciesList(): { any }
	return if TownSpecies.List
		then TownSpecies.List
		elseif TownSpecies.Species then TownSpecies.Species
		else TownSpecies
end

local function pickSpecies(rarity: string, tutorial: boolean): any
	local pool = {}
	for _, sp in speciesList() do
		if tutorial and sp.Tutorial then
			return sp
		end
		if sp.Rarity == rarity then
			table.insert(pool, sp)
		end
	end
	return pool[math.random(1, math.max(1, #pool))]
end

local function owns(player: Player, pod: any): boolean
	local mine = Station.pod(player)
	return mine ~= nil and mine.Index == pod.Index
end

local function wire(pod: any)
	local prompt = Greybox.prompt(pod.Incubator, "Place egg", "Incubator", Enum.KeyCode.E)
	prompt.Triggered:Connect(function(player)
		if not owns(player, pod) then
			return
		end
		local s = Session.get(player)
		if s == nil then
			return
		end
		if s.Incubator == nil and #s.Eggs > 0 then
			local rarity = table.remove(s.Eggs, 1) :: string
			Carry.drop(player)
			local tutorial = Session.stepIs(player, "PlaceEgg") and #s.Crib == 0 and s.Tips == 0
			local warm = if tutorial then WorldLayout.Tutorial.WarmSeconds else GREYBOX_WARM
			local ball = Greybox.ball(
				pod.Folder,
				"WarmingEgg",
				pod.Incubator.Position,
				3.4,
				(Palette.Rarity :: any)[rarity],
				{ CanCollide = false }
			)
			ball.Size = Vector3.new(3, 3.8, 3)
			s.Incubator =
				{ Rarity = rarity, ReadyAt = os.clock() + warm, Ball = ball, Tutorial = tutorial }
			prompt.ActionText = "Warming..."
			Session.setStep(player, "Warming", pod.Incubator)
			task.delay(warm, function()
				if s.Incubator and s.Incubator.Ball == ball then
					prompt.ActionText = "Hatch"
					Session.setStep(player, "Hatch", pod.Incubator)
					-- wiggle so it reads as ready
					task.spawn(function()
						while ball.Parent do
							ball.CFrame = CFrame.new(pod.Incubator.Position)
								* CFrame.Angles(0, 0, math.sin(os.clock() * 12) * 0.25)
							task.wait(0.05)
						end
					end)
				end
			end)
		elseif s.Incubator and os.clock() >= s.Incubator.ReadyAt then
			local inc = s.Incubator
			s.Incubator = nil
			if inc.Ball then
				inc.Ball:Destroy()
			end
			prompt.ActionText = "Place egg"
			local sp = pickSpecies(inc.Rarity, inc.Tutorial)
			Crib.add(player, pod, sp)
			Net.fireAllClients("Confetti", pod.Incubator.Position + Vector3.new(0, 3, 0))
			log:info("hatched", { player = player.UserId, species = sp.Id })
		end
	end)
end

function Incubator.init() end

function Incubator.start()
	-- Station builds the pods in its own start(); wait for them
	local folder = workspace:WaitForChild("Pods", 30)
	if folder == nil then
		return
	end
	while #folder:GetChildren() < WorldLayout.Pods.Count do
		task.wait(0.2)
	end
	for _, pod in Station.all() do
		wire(pod)
	end
end

return Incubator
