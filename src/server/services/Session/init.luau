--!strict
-- Session  (server service)  GREYBOX (D28)
--
-- OWNS: One player's loop state for this server visit: Tips, the baby being carried, and the chosen house.
--   Not saved yet: the Data service takes this over when the loop is final. Other services
--   read and change it only through this API, so the swap is one module.
--
--   Replicated to the owner as attributes: Tips, Stars (workshop stars, D75).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Tuning = require(ReplicatedStorage.Shared.config.Tuning)
local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("Session")

export type Baby = {
	Id: number,
	SpeciesId: string,
	Name: string,
	Rarity: string,
	Tips: number,
	Color: Color3,
	Look: any?, -- the workshop look (D74)
	Stars: number?,
	OnDelivered: ((player: Player) -> ())?, -- the Server Request race (D74)
}
export type State = {
	Tips: number,
	Stars: number,
	Carrying: Baby?,
	House: number?,
	Pod: number?,
}

local Session = {}

local states: { [Player]: State } = {}

local function create(player: Player): State
	local s: State = { Tips = 0, Stars = 0 }
	states[player] = s
	player:SetAttribute("Tips", 0)
	player:SetAttribute("Stars", 0)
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

-- Stars earned at the Baby Workshop; shown on the player's ID card (D75).
function Session.addStars(player: Player, amount: number)
	local s = states[player]
	if s then
		s.Stars += amount
		player:SetAttribute("Stars", s.Stars)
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
		states[player] = nil
	end)
end

function Session.start() end

return Session
