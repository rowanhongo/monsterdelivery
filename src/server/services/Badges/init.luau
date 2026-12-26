--!strict
-- Badges  (server service)  Skullduggery
--
-- OWNS: THE GAME'S ROBLOX BADGES (config/Rewards.Badges). One so far: WELCOME, for everyone who joins
--   (the user, 2026-12-25: "I made this badge for people to join the game so we can easily track, so
--   everyone who joins can win this badge"). Roblox gives each only once and shows it itself.

local BadgeService = game:GetService("BadgeService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.config.Rewards)
local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("Badges")

local Badges = {}

local TRIES = 3 -- (Roblox's call can fail for a moment)

local function award(player: Player, id: number)
	for try = 1, TRIES do
		if player.Parent == nil then
			return
		end
		local ok, had = pcall(BadgeService.UserHasBadgeAsync, BadgeService, player.UserId, id)
		if ok and had then
			return
		end
		local fine, got = pcall(BadgeService.AwardBadgeAsync, BadgeService, player.UserId, id)
		if fine and got then
			log:info("badge given", { player = player.Name, badge = id })
			return
		end
		if try == TRIES then
			log:warn("badge not given", { badge = id, why = tostring(got) })
		else
			task.wait(5 * try)
		end
	end
end

function Badges.init() end

function Badges.start()
	local function joined(player: Player)
		task.spawn(award, player, Config.Badges.welcome)
	end
	Players.PlayerAdded:Connect(joined)
	for _, player in Players:GetPlayers() do
		joined(player)
	end
end

return Badges
