--!strict
-- Session  (server service)  GREYBOX (D28)
--
-- OWNS: One player's loop state for this server visit: Tips, cocoons in hand, the incubator,
--   the crib, the baby being carried, the chosen house, and where they are in the intro.
--   Not saved yet: the Data service takes this over when the loop is final. Other services
--   read and change it only through this API, so the swap is one module.
--
--   Replicated to the owner as attributes: Tips, IntroStep; and an ObjectValue GuideTarget.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local IntroSteps = require(ReplicatedStorage.Shared.config.IntroSteps)
local Tuning = require(ReplicatedStorage.Shared.config.Tuning)
local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("Session")

export type Baby = { SpeciesId: string, Name: string, Tips: number, Color: Color3, Ball: Part? }
export type State = {
	Tips: number,
	Cocoons: { string }, -- rarity ids in hand
	Incubator: { Rarity: string, ReadyAt: number, Ball: Part? }?,
	Crib: { Baby },
	Carrying: Baby?,
	House: number?,
	Pod: number?,
	Step: number,
	FreeCocoonTaken: boolean,
	IntroDone: boolean?,
}

local Session = {}

local states: { [Player]: State } = {}
local stepIndex: { [string]: number } = {}
for i, s in IntroSteps do
	stepIndex[s.Id] = i
end

local function create(player: Player): State
	local s: State = { Tips = 0, Cocoons = {}, Crib = {}, Step = 1, FreeCocoonTaken = false }
	states[player] = s
	player:SetAttribute("Tips", 0)
	player:SetAttribute("IntroStep", 1)
	local v = Instance.new("ObjectValue")
	v.Name = "GuideTarget"
	v.Parent = player
	log:debug("session", { player = player.UserId })
	return s
end

-- Created on first use, so join order between services never matters.
function Session.get(player: Player): State?
	if states[player] == nil and player.Parent == Players then
		return create(player)
	end
	return states[player]
end

function Session.addTips(player: Player, amount: number)
	local s = states[player]
	if s then
		s.Tips += amount
		player:SetAttribute("Tips", s.Tips)
	end
end

-- Moves the intro to `id` (only forward), pointing the guide at `target`.
function Session.setStep(player: Player, id: string, target: Instance?)
	local s = Session.get(player)
	local i = stepIndex[id]
	if s == nil or i == nil then
		return
	end
	if s.IntroDone then
		return -- D33: the guide is gone for good once the first loop is finished
	end
	if s.Step == stepIndex.Again and id ~= "Again" then
		-- They bought the next cocoon after their first delivery: the tutorial is over.
		s.IntroDone = true
		s.Step = 0
		player:SetAttribute("IntroStep", 0)
		Session.point(player, nil)
		return
	end
	if i >= s.Step or id == "Again" or id == "GetCocoon" then
		s.Step = i
		player:SetAttribute("IntroStep", i)
	end
	Session.point(player, target)
end

function Session.stepIs(player: Player, id: string): boolean
	local s = states[player]
	return s ~= nil and s.Step == stepIndex[id]
end

function Session.point(player: Player, target: Instance?)
	local v = player:FindFirstChild("GuideTarget") :: ObjectValue?
	if v then
		v.Value = target
	end
end

function Session.init()
	Players.PlayerAdded:Connect(function(player)
		Session.get(player)
		-- Base walk speed (D32); every spawn, since a new Humanoid starts at 16.
		player.CharacterAdded:Connect(function(char)
			local h = char:WaitForChild("Humanoid") :: Humanoid
			h.WalkSpeed = Tuning.Movement.WalkSpeed
		end)
	end)
	Players.PlayerRemoving:Connect(function(player)
		local s = states[player]
		if s then
			if s.Incubator and s.Incubator.Ball then
				s.Incubator.Ball:Destroy()
			end
			for _, b in s.Crib do
				if b.Ball then
					b.Ball:Destroy()
				end
			end
		end
		states[player] = nil
	end)
end

function Session.start() end

return Session
