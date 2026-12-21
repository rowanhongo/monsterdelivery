--!strict
-- ui/Club  (client)  Skullduggery
--
-- THE SKULL CLUB'S OFFER for this player (config/Club; services/Club says who's a member: "Club" on
-- the player). Its price as Roblox gives it to THIS player (regional pricing is always on for a
-- subscription sold in Robux; only the client may ask,
-- MarketplaceService:GetSubscriptionProductInfoAsync), whether it's on sale, and Roblox's own
-- subscribe prompt. The shop's TODAY card, the side menu's strip and the pay card's line ask here.
-- (In Studio it's offered even while off sale, at the Creator Hub price if Roblox won't say, so it
-- can be looked at before it's switched on.)

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.config.Club)
local Track = require(script.Parent.Track)

local Club = {}

local player = Players.LocalPlayer
local SET_PRICE = 199 -- Robux, Creator Hub's price: shown till Roblox answers
local info: any = nil
local asked = false
local listeners: { () -> () } = {}

local function tell()
	for _, f in listeners do
		task.spawn(f)
	end
end

-- ask Roblox about it (once a session)
function Club.fetch()
	if asked then
		return
	end
	asked = true
	task.spawn(function()
		for attempt = 1, 3 do
			local ok, got = pcall(function()
				return MarketplaceService:GetSubscriptionProductInfoAsync(Config.id)
			end)
			if ok and type(got) == "table" then
				info = got
				tell()
				return
			end
			task.wait(2 * attempt)
		end
	end)
end

-- a member (services/Club)
function Club.member(): boolean
	return player:GetAttribute("Club") == true
end

-- whether to offer it: on sale, and not to a member
function Club.offered(): boolean
	Club.fetch()
	if Club.member() then
		return false
	end
	return (info ~= nil and info.IsForSale == true) or RunService:IsStudio()
end

-- its price's words for this player: "R$ 199" (a month)
function Club.price(): string
	Club.fetch()
	if info and type(info.PriceInRobux) == "number" and info.PriceInRobux > 0 then
		return string.format("R$ %d", info.PriceInRobux)
	elseif info and type(info.DisplayPrice) == "string" and info.DisplayPrice ~= "" then
		return info.DisplayPrice
	end
	return string.format("R$ %d", SET_PRICE)
end

-- Roblox's subscribe prompt (services/Club hears when it goes through)
function Club.prompt()
	Track.send("offer_click", "SkullClub", "shop")
	pcall(function()
		MarketplaceService:PromptSubscriptionPurchase(player, Config.id)
	end)
end

-- `f` runs when the price comes in or you join or leave the club
function Club.onChange(f: () -> ())
	table.insert(listeners, f)
end

player:GetAttributeChangedSignal("Club"):Connect(tell)

return Club
