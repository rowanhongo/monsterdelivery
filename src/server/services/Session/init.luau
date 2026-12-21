--!strict
-- Session  (server service)  GREYBOX (D28)
--
-- OWNS: One player's loop state for this server visit: Tips, the baby being carried, and the chosen house.
--   Tips (the gems) are SAVED: loaded from the profile on join, written back on every change.
--   The carried baby and the chosen house are for this visit only.
--
--   Replicated to the owner as attributes: Tips. (Level, Xp are saved: Orders service.)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Tuning = require(ReplicatedStorage.Shared.config.Tuning)
local Data = require(script.Parent.Data)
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
	Xp: number?, -- an order from the board: XP and stars on delivery (Orders)
	Stars: number?,
	RewardStars: number?,
	OnDelivered: ((player: Player) -> ())?, -- the Server Request race (D74)
}
export type State = {
	Tips: number,
	Carrying: Baby?,
	House: number?,
	Pod: number?,
}

local Session = {}

local states: { [Player]: State } = {}

local function create(player: Player): State
	local data = Data.get(player)
	local tips = if data then data.Tips else 0
	local s: State = { Tips = tips }
	states[player] = s
	player:SetAttribute("Tips", tips)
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
		local data = Data.get(player)
		if data then
			data.Tips = s.Tips
		end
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
	-- the session can start before the profile loads: take the saved gems once it's in
	Data.onLoaded(function(player, data)
		local s = Session.get(player)
		if s then
			s.Tips = data.Tips
			player:SetAttribute("Tips", s.Tips)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		states[player] = nil
	end)
end

function Session.start() end

return Session
