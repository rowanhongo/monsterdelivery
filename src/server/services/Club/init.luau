--!strict
-- Club  (server service)  Skullduggery
--
-- OWNS: who's in the SKULL CLUB (config/Club, Roblox's monthly subscription) and its months'
--   doubloons.
--   * "Club" on each player, true while subscribed: services/Night doubles their tour pay,
--     controllers/Club tags their name in chat, the shop and the side menu stop offering it.
--   * THE MONTH'S DOUBLOONS: every month Roblox's payment history for the subscription shows PAID
--     (MarketplaceService:GetUserSubscriptionPaymentHistoryAsync) and not given yet adds
--     Club.monthly to the profile's Club.Waiting; the month is kept in Club.Cycles by its start, so
--     it pays once. "ClubGift" on the player (the doubloons waiting) opens the gift window
--     (controllers/Club) till they claim it ("Club", "claim"). Refunded months give nothing.
--     (Roblox's docs: "Don't grant durable items or currency type subscription benefits to the
--     user until after payment has been confirmed for the current cycle.")
--   * Checked as you arrive, when Roblox says your subscription changed
--     (Players.UserSubscriptionStatusChanged: also as you subscribe in the game), and every ten
--     minutes (a renewal while you're in).
--   * In Studio, the workspace attribute "ClubTestId" stands in for the real id: Roblox's test ids,
--     EXP-0 active and renewing, EXP-2 refunded, EXP-3 pending payment.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.config.Club)
local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Net = require(ReplicatedStorage.Shared.net)

local Data = require(script.Parent.Data) :: any
local Analytics = require(script.Parent.Analytics) :: any

local log = Logger.new("Club")

local Club = {}

local KEEP = 24 -- months remembered (the payment history goes back a year)
local EVERY = 600 -- s between checks of everyone

local checking: { [Player]: boolean } = {}

local function subscription(): string
	if RunService:IsStudio() then
		local test = workspace:GetAttribute("ClubTestId")
		if type(test) == "string" and test ~= "" then
			return test
		end
	end
	return Config.id
end

local function stateOf(player: Player): any
	local d = Data.get(player)
	if d == nil then
		return nil
	end
	if type(d.Club) ~= "table" then
		d.Club = { Cycles = {}, Waiting = 0 }
	end
	d.Club.Cycles = d.Club.Cycles or {}
	d.Club.Waiting = d.Club.Waiting or 0
	return d.Club
end

local function publish(player: Player, c: any)
	player:SetAttribute("ClubGift", if c.Waiting > 0 then c.Waiting else nil)
end

-- (the oldest months forgotten past KEEP)
local function trim(cycles: { [string]: boolean })
	local keys = {}
	for k in cycles do
		table.insert(keys, k)
	end
	if #keys <= KEEP then
		return
	end
	table.sort(keys, function(a, b)
		return (tonumber(a) or 0) < (tonumber(b) or 0)
	end)
	for i = 1, #keys - KEEP do
		cycles[keys[i]] = nil
	end
end

local function check(player: Player)
	if checking[player] or stateOf(player) == nil then
		return
	end
	checking[player] = true
	local id = subscription()
	local ok, status = pcall(function()
		return MarketplaceService:GetUserSubscriptionStatusAsync(player, id)
	end)
	if ok and type(status) == "table" and player.Parent then
		local was = player:GetAttribute("Club")
		player:SetAttribute("Club", status.IsSubscribed == true)
		-- (joined while here: the Skull Club offer's last step, for the analytics)
		if was == false and status.IsSubscribed == true then
			Analytics.step(player, "RobuxOffer", "Bought", { "SkullClub", "-", "-" }, "SkullClub")
		end
	end
	-- the months paid (looked at even when it's off: a month paid and then cancelled is still owed)
	local okH, history = pcall(function()
		return MarketplaceService:GetUserSubscriptionPaymentHistoryAsync(player, id)
	end)
	checking[player] = nil
	local c = stateOf(player)
	if not okH or type(history) ~= "table" or c == nil or player.Parent == nil then
		if not okH then
			log:debug("history failed", { player = player.Name, err = tostring(history) })
		end
		return
	end
	local added = 0
	for _, e in history do
		if
			type(e) == "table"
			and e.PaymentStatus == Enum.SubscriptionPaymentStatus.Paid
			and typeof(e.CycleStartTime) == "DateTime"
		then
			local key = tostring(e.CycleStartTime.UnixTimestamp)
			if not c.Cycles[key] then
				c.Cycles[key] = true
				added += Config.monthly
			end
		end
	end
	if added > 0 then
		trim(c.Cycles)
		c.Waiting += added
		Data.push(player)
		log:info("month paid", { player = player.Name, doubloons = added })
	end
	publish(player, c)
end

local function claim(player: Player)
	local c = stateOf(player)
	local d = Data.get(player)
	if c == nil or d == nil or c.Waiting <= 0 then
		return
	end
	local n = c.Waiting
	c.Waiting = 0
	d.Doubloons += n
	player:SetAttribute("Doubloons", d.Doubloons)
	Analytics.earn(player, n, "SkullClub", "monthly")
	Data.push(player)
	publish(player, c)
	log:info("claimed", { player = player.Name, doubloons = n })
	Net.fireClient("ClubSaid", player, "claimed", { doubloons = n })
end

function Club.init()
	Net.listen("Club", function(player: Player, action: any)
		if action == "claim" then
			claim(player)
		end
	end)
end

function Club.start()
	-- the subscribe prompt shut without subscribing (for the analytics)
	pcall(function()
		MarketplaceService.PromptSubscriptionPurchaseFinished:Connect(
			function(player: Player, _id: string, tried: boolean)
				if not tried then
					Analytics.event(player, "PromptClosed", 1, { "SkullClub" })
				end
			end
		)
	end)
	Data.onLoaded(function(player: Player)
		task.spawn(check, player)
	end)
	Players.UserSubscriptionStatusChanged:Connect(function(player: Player, id: string)
		if id == subscription() then
			task.spawn(check, player)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		checking[player] = nil
	end)
	-- (Studio: setting a test id during Play checks everyone again)
	if RunService:IsStudio() then
		workspace:GetAttributeChangedSignal("ClubTestId"):Connect(function()
			for _, p in Players:GetPlayers() do
				task.spawn(check, p)
			end
		end)
	end
	task.spawn(function()
		while true do
			task.wait(EVERY)
			for _, p in Players:GetPlayers() do
				task.spawn(check, p)
			end
		end
	end)
end

return Club
