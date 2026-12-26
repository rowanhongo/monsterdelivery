--!strict
-- Analytics/track  (server)  Skullduggery
--
-- WHAT ONLY THE SCREEN KNOWS, said by the client (ui/Track) on the "Track" remote and logged here
-- by services/Analytics: the device, the frame rate, which window opened and from where, a shop
-- tab, an item looked at, a Robux offer on screen or its button pressed (the prompts the client
-- opens itself: the Skull Club, the 2x pass, a private server), the invite prompt and invites
-- sent, the result card seen. Every message is checked against the lists below (anything else is
-- dropped) and a player may send only so many a minute: a client can say anything.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.net)

local Track = {}

local PER_MINUTE = 40

local DEVICES = { phone = true, tablet = true, computer = true, console = true }
local WINDOWS = {
	Shop = "Shop",
	Inventory = "Inventory",
	Rewards = "Rewards",
	Invite = "Invite",
	FreeGun = "FreeGun",
}
local OFFERS = {
	Packs = true,
	SkullClub = true,
	MurderBoost = true,
	MurderTurn = true,
	DoublePass = true,
	PrivateServer = true,
	CanePacks = true,
	EventItem = true,
}
-- the offers whose prompt the client opens itself (the rest are prompted by the server, which
-- logs them there)
local CLIENT_PROMPTS = { SkullClub = true, DoublePass = true, PrivateServer = true }

local function word(v: any): string?
	if type(v) == "string" and #v > 0 and #v <= 24 and not string.find(v, "[^%w _%-]") then
		return v
	end
	return nil
end

function Track.init(Analytics: any)
	local budget: { [Player]: { at: number, n: number } } = {}
	Players.PlayerRemoving:Connect(function(p)
		budget[p] = nil
	end)
	local function allowed(p: Player): boolean
		local b = budget[p]
		local now = os.clock()
		if b == nil or now - b.at > 60 then
			b = { at = now, n = 0 }
			budget[p] = b
		end
		b.n += 1
		return b.n <= PER_MINUTE
	end

	Net.listen("Track", function(player: Player, what: any, a: any, b: any)
		if type(what) ~= "string" or not allowed(player) then
			return
		end
		if what == "device" then
			if type(a) == "string" and DEVICES[a] then
				Analytics.setDevice(player, a)
			end
		elseif what == "fps" then
			local place = word(b)
			if type(a) == "number" and a == a and a >= 0 and a <= 1000 and place then
				Analytics.event(
					player,
					"Fps",
					math.floor(a + 0.5),
					{ Analytics.device(player), place }
				)
			end
		elseif what == "window_shut" then
			Analytics.window(player, nil)
		elseif what == "window" then
			Analytics.window(player, word(a))
			local funnel = WINDOWS[a]
			local how = word(b) or "-"
			if funnel == "Invite" then
				Analytics.step(player, "Invite", "Window opened", { how })
			elseif funnel then
				Analytics.step(player, funnel, "Opened", { how })
			end
		elseif what == "shop_tab" then
			local tab = word(a)
			if tab then
				Analytics.event(player, "ShopTab", 1, { tab })
			end
		elseif what == "shop_item" or what == "inv_item" then
			local kind = word(a)
			if kind then
				Analytics.step(
					player,
					if what == "shop_item" then "Shop" else "Inventory",
					"Item looked at",
					{ kind, word(b) or "-" }
				)
			end
		elseif what == "offer_seen" or what == "offer_click" then
			local offer, where = word(a), word(b) or "-"
			if offer and OFFERS[offer] then
				if what == "offer_seen" then
					Analytics.step(player, "RobuxOffer", "Seen", { offer, "-", where }, offer)
				elseif CLIENT_PROMPTS[offer] then
					Analytics.step(
						player,
						"RobuxOffer",
						"Prompt opened",
						{ offer, "-", where },
						offer
					)
				end
			end
		elseif what == "invite_prompt" then
			Analytics.step(player, "Invite", "Invite prompt")
		elseif what == "invite_sent" then
			if type(a) == "number" and a >= 1 and a <= 100 then
				Analytics.step(player, "Invite", "Invite sent", { if a == 1 then "1" else "2+" })
			end
		elseif what == "result_seen" then
			-- (their first tour's: it was counted as it ended)
			if Analytics.tours(player) == 1 then
				Analytics.onboard(player, "Result card")
			end
		end
	end)
end

return Track
