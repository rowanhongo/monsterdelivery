--!strict
-- Incubator  (server service)  GREYBOX (D28)
--
-- OWNS: Each pod's incubator: place the cocoon you carry, let it warm, press E to hatch. The
--   baby goes into the pod's crib (Crib.add). The first hatch is always Minto (D10).
--   Greybox warm times: 10 s for the tutorial cocoon, 20 s for the rest, so the loop can be
--   played start to finish in minutes (config/Rarities has the real times).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Cocoon = require(ReplicatedStorage.Shared.util.Cocoon)
local Greybox = require(ReplicatedStorage.Shared.util.Greybox)
local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Net = require(ReplicatedStorage.Shared.net)
local WorldLayout = require(ReplicatedStorage.Shared.config.WorldLayout)

local Carry = require(script.Parent.Carry) :: any
local Crib = require(script.Parent.Crib) :: any
local Session = require(script.Parent.Session) :: any
local Station = require(script.Parent.Station) :: any

local log = Logger.new("Incubator")

local GREYBOX_WARM = 20

local Incubator = {}

local function owns(player: Player, pod: any): boolean
	local mine = Station.pod(player)
	return mine ~= nil and mine.Index == pod.Index
end

local function wire(pod: any)
	local prompt = Greybox.prompt(pod.Incubator, "Place cocoon", "Incubator", Enum.KeyCode.E)
	prompt.Triggered:Connect(function(player)
		if not owns(player, pod) then
			return
		end
		local s = Session.get(player)
		if s == nil then
			return
		end
		if s.Incubator == nil and #s.Cocoons > 0 then
			local species = table.remove(s.Cocoons, 1) :: any
			Carry.drop(player)
			local tutorial = Session.stepIs(player, "PlaceCocoon") and #s.Crib == 0 and s.Tips == 0
			local warm = if tutorial then WorldLayout.Tutorial.WarmSeconds else GREYBOX_WARM
			local ball = Cocoon.make(
				pod.Folder,
				"WarmingCocoon",
				CFrame.new(pod.Incubator.Position),
				3.6,
				Cocoon.look(species),
				true
			)
			local home = ball.CFrame
			s.Incubator = { Species = species, ReadyAt = os.clock() + warm, Ball = ball }
			prompt.ActionText = "Warming..."
			Session.setStep(player, "Warming", pod.Incubator)
			task.delay(warm, function()
				if s.Incubator and s.Incubator.Ball == ball then
					prompt.ActionText = "Hatch"
					Session.setStep(player, "Hatch", pod.Incubator)
					-- wiggle so it reads as ready
					task.spawn(function()
						while ball.Parent do
							-- the pattern parts are welded, unanchored, so they follow the root
							ball.CFrame = (
								CFrame.Angles(math.sin(os.clock() * 12) * 0.25, 0, 0)
									* home.Rotation
								+ home.Position
							)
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
			prompt.ActionText = "Place cocoon"
			local sp = inc.Species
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
