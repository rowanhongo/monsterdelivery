--!strict
-- Rewards  (server service)  Skullduggery
--
-- OWNS: THE DAILY REWARDS and THE MISSIONS' pay (config/Rewards says what they are;
--   controllers/Rewards shows them from the side menu's REWARDS and RECORDS).
--   * DAILY ("Rewards", "daily"): today's reward, once a day (a UTC day), from the moment you're in
--     (it waited for your first tour till 2026-12-10). Each claim walks the week 1-7; away longer
--     than config/Rewards.Grace days, it starts over. An item you already have becomes its
--     doubloons.
--   * MISSIONS ("Rewards", "mission", record): the next step of that record's mission, once your
--     record has reached it.
--   On the player for their own screen: "RewardDone" (days claimed in this week round, 0-7),
--   "RewardReady" (today's to claim), "RewardWeeks" (weeks finished), "RewardPaid"
--   ("Tours:1,Wins:0,...": steps paid per record). The records are "Rec<record>" (services/Records).
--   * WELCOME BACK ("Rewards", "back"): back after a week or more away (config/Rewards
--     WelcomeBack), a gift of doubloons, kept till claimed. "WelcomeBack" (the doubloons waiting)
--     on the player. When you were last in is saved once a minute while you play.
--   Rewards never count toward the Earned record (that would pay its own mission).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.config.Rewards)
local Cosmetics = require(ReplicatedStorage.Shared.config.Cosmetics)
local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Net = require(ReplicatedStorage.Shared.net)

local Data = require(script.Parent.Data) :: any
local Records = require(script.Parent.Records) :: any
local Wardrobe = require(script.Parent.Wardrobe) :: any
local Analytics = require(script.Parent.Analytics) :: any

local log = Logger.new("Rewards")

local Rewards = {}

local function today(): number
	return (Cosmetics.today())
end

local function stateOf(player: Player): any
	local d = Data.get(player)
	if d == nil then
		return nil
	end
	if type(d.Rewards) ~= "table" then
		d.Rewards = { Day = 0, On = -1, Weeks = 0, Paid = {} }
	end
	local r = d.Rewards
	r.Paid = r.Paid or {}
	return r
end

-- the seventh day's item this week round, or nil once every one is won
local function week7(player: Player, weeks: number): Config.Item?
	for k = 1, #Config.Week7 do
		local item = Config.Week7[((weeks + k - 1) % #Config.Week7) + 1]
		if not Wardrobe.has(player, item.kind, item.id) then
			return item :: any
		end
	end
	return nil
end

local function publish(player: Player)
	local r = stateOf(player)
	if r == nil then
		return
	end
	local unclaimed = r.On ~= today()
	local done = if unclaimed then Config.next(r.Day, r.On, today()) - 1 else r.Day
	player:SetAttribute("RewardDone", done)
	player:SetAttribute("RewardReady", unclaimed)
	player:SetAttribute("RewardWeeks", r.Weeks)
	local paid = {}
	for _, m in Config.Missions do
		table.insert(paid, m.stat .. ":" .. tostring(r.Paid[m.stat] or 0))
	end
	player:SetAttribute("RewardPaid", table.concat(paid, ","))
	-- the seventh day's item this week (nil: its doubloons)
	local seven = week7(player, r.Weeks)
	player:SetAttribute("RewardWeek7", if seven then Cosmetics.key(seven.kind, seven.id) else "")
	player:SetAttribute("WelcomeBack", if (r.Back or 0) > 0 then r.Back else nil)
end

local function pay(player: Player, amount: number, why: string, sku: string?)
	local d = Data.get(player)
	if d == nil or amount <= 0 then
		return
	end
	d.Doubloons += amount
	player:SetAttribute("Doubloons", d.Doubloons)
	Analytics.earn(player, amount, why, sku)
end

local function claimDaily(player: Player)
	local r = stateOf(player)
	if r == nil or r.On == today() then
		return
	end
	local day = Config.next(r.Day, r.On, today())
	local spec = Config.Week[day]
	local got: { [string]: any } = { day = day }
	local item = if spec.week7 then week7(player, r.Weeks) else spec.item
	if item and Wardrobe.give(player, item.kind, item.id) then
		got.kind, got.id = item.kind, item.id
	else
		local n = spec.doubloons or spec.instead or 0
		pay(player, n, Enum.AnalyticsEconomyTransactionType.TimedReward.Name, "day " .. day)
		got.doubloons = n
	end
	r.Day, r.On = day, today()
	Analytics.step(player, "Rewards", "Claimed", { "daily", "day " .. day })
	if day == 7 then
		r.Weeks += 1
	end
	Data.push(player)
	publish(player)
	log:info("daily", { player = player.Name, day = day, got = got.id or got.doubloons })
	Net.fireClient("RewardsSaid", player, "daily", got)
end

local function claimMission(player: Player, stat: string)
	local r = stateOf(player)
	local recs = Records.of(player)
	if r == nil or recs == nil then
		return
	end
	for _, m in Config.Missions do
		if m.stat == stat then
			local paid = r.Paid[stat] or 0
			local step = m.steps[paid + 1]
			if step == nil or (recs[stat] or 0) < step.at then
				return
			end
			r.Paid[stat] = paid + 1
			pay(player, step.pay, "Mission", stat)
			Analytics.step(player, "Rewards", "Claimed", { "mission", stat })
			Data.push(player)
			publish(player)
			log:info("mission", { player = player.Name, stat = stat, step = paid + 1 })
			Net.fireClient("RewardsSaid", player, "mission", { stat = stat, doubloons = step.pay })
			return
		end
	end
end

-- back after a week away: the gift waits (once, till claimed); and now is when you were last in
local function arrived(player: Player)
	local r = stateOf(player)
	if r == nil then
		return
	end
	local now = os.time()
	local seen = r.Seen
	if type(seen) == "number" and now - seen >= Config.WelcomeBack.away and (r.Back or 0) == 0 then
		r.Back = Config.WelcomeBack.doubloons
		log:info("welcome back", { player = player.Name, days = math.floor((now - seen) / 86400) })
	end
	r.Seen = now
end

local function claimBack(player: Player)
	local r = stateOf(player)
	local n = if r then r.Back or 0 else 0
	if r == nil or n <= 0 then
		return
	end
	r.Back = nil
	pay(player, n, "WelcomeBack")
	Data.push(player)
	publish(player)
	Net.fireClient("RewardsSaid", player, "back", { doubloons = n })
end

local function onRewards(player: Player, action: any, stat: any)
	if action == "daily" then
		claimDaily(player)
	elseif action == "back" then
		claimBack(player)
	elseif action == "mission" and Net.isString(stat, 16) then
		claimMission(player, stat)
	end
end

function Rewards.init()
	Net.listen("Rewards", onRewards)
end

function Rewards.start()
	Data.onLoaded(function(player: Player)
		arrived(player)
		publish(player)
	end)
	-- (the day turns while you're in: once a minute is soon enough; and you're still here)
	task.spawn(function()
		local last = today()
		while true do
			task.wait(60)
			for _, p in Players:GetPlayers() do
				local r = stateOf(p)
				if r then
					r.Seen = os.time()
				end
			end
			if today() ~= last then
				last = today()
				for _, p in Players:GetPlayers() do
					publish(p)
				end
			end
		end
	end)
end

return Rewards
