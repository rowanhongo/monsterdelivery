--!strict
-- Shop/pass  (server)  Skullduggery
--
-- THE 2X DOUBLOONS PASS (config/Night.Double; the user, 2026-12-21: "premium players get X2
-- doubloons... and then we also make a game pass for it"). "DoublePass" on the player while they
-- own it, which services/Night's tour pay reads (one more lot of the tour's pay, on top of the
-- Skull Club and Premium). Looked up as they join (MarketplaceService:UserOwnsGamePassAsync) and
-- set the moment they buy it in the game (PromptGamePassPurchaseFinished). Nothing while the pass
-- id is 0 (not made yet). Its offer funnel's last step, or a prompt shut without buying, goes to
-- services/Analytics.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.config.Night)
local Logger = require(ReplicatedStorage.Shared.util.Logger)

local Analytics = require(script.Parent.Parent.Analytics) :: any

local log = Logger.new("Pass")

local Pass = {}

local function check(player: Player)
	local id = Config.Double.pass
	if id == 0 then
		return
	end
	for attempt = 1, 3 do
		local ok, owns = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, id)
		end)
		if ok then
			if owns and player.Parent then
				player:SetAttribute("DoublePass", true)
			end
			return
		end
		task.wait(2 * attempt)
	end
	log:warn("pass check failed", { player = player.Name })
end

function Pass.start()
	Players.PlayerAdded:Connect(function(player)
		task.spawn(check, player)
	end)
	for _, player in Players:GetPlayers() do
		task.spawn(check, player)
	end
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(
		function(player: Player, id: number, bought: boolean)
			if id == 0 or id ~= Config.Double.pass then
				return
			end
			if bought then
				player:SetAttribute("DoublePass", true)
				log:info("bought", { player = player.Name })
				Analytics.step(
					player,
					"RobuxOffer",
					"Bought",
					{ "DoublePass", "-", "shop" },
					"DoublePass"
				)
			else
				Analytics.event(player, "PromptClosed", 1, { "DoublePass" })
			end
		end
	)
end

return Pass
