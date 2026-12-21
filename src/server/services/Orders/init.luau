--!strict
-- Orders  (server service)
--
-- OWNS: the order boards and the player's level (shared/config/Orders).
--   Every player has their own board on each island: PerIsland orders, all dealt again every
--   EverySeconds for the whole server at once (workspace attribute OrdersEnd = server time of
--   the next batch). A taken order shows Done until then. An island's board opens at its
--   Level. Orders never ask for parts you
--   haven't unlocked (they're made for your level). Clients ask GetOrders and hear
--   OrdersUpdated when their board changes.
--   TakeOrder(id): an order on an island you've unlocked, none in hand: its request becomes
--   your Baby Workshop order (HasOrder); the arrow leads you to the workshop.
--   Orders.delivered(player, xp): a board order was delivered: XP (levels up) and 2-4 stars.
--   Saved in Progress { Level, Xp }; attributes Level, Xp on the player (stars removed 2026-11-22: gems are the one currency).
--   Boards live in memory.
--
--   Studio: player:SetAttribute("DevLevel", n) sets your level (and deals a new board).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.config.Workshop)
local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Net = require(ReplicatedStorage.Shared.net)
local OrderConfig = require(ReplicatedStorage.Shared.config.Orders)

local Data = require(script.Parent.Data) :: any
local Workshop = require(script.Parent.Workshop) :: any

local log = Logger.new("Orders")
local rng = Random.new()

local Orders = {}

type Order = { Id: number, Island: number, Req: any, Gems: number }
-- boards[player][island], made the first time they're looked at
local boards: { [Player]: { [number]: { Order } } } = {}
local done: { [Player]: { [number]: boolean } } = {} -- order ids taken this batch
local nextId = 0

local function level(player: Player): number
	return (player:GetAttribute("Level") or 1) :: number
end

local function newOrder(player: Player, island: number): Order
	local isl = OrderConfig.Islands[island]
	-- every order spells out every part (2026-11-22)
	local req = Config.request(rng, level(player))
	req.Gems = math.floor(isl.Gems / 10 + 0.5) * 10 -- the baby pays this at three stars
	req.Xp = isl.Xp
	nextId += 1
	return { Id = nextId, Island = island, Req = req, Gems = req.Gems }
end

local function boardOf(player: Player, island: number): { Order }
	local mine = boards[player] or {}
	boards[player] = mine
	if mine[island] == nil then
		local list = {}
		for i = 1, OrderConfig.PerIsland do
			table.insert(list, newOrder(player, island))
		end
		mine[island] = list
	end
	return mine[island]
end

-- the slot holding order `id`: (list, index, order)
local function find(player: Player, id: number): ({ Order }?, number?, Order?)
	for _, list in boards[player] or {} do
		for k, o in list do
			if o.Id == id then
				return list, k, o
			end
		end
	end
	return nil, nil, nil
end

-- what a client may see: every island (locked ones without orders) and your orders on each
local function view(player: Player): any
	local islands = {}
	for i, isl in OrderConfig.Islands do
		local entry =
			{ Name = isl.Name, Level = isl.Level, Locked = level(player) < isl.Level, Orders = {} }
		if not entry.Locked then
			for _, o in boardOf(player, i) do
				table.insert(entry.Orders, {
					Id = o.Id,
					Gems = o.Gems,
					Family = o.Req.Family,
					Kind = o.Req.Kind,
					Want = o.Req.Want,
					Done = (done[player] or {})[o.Id] == true,
				})
			end
		end
		table.insert(islands, entry)
	end
	return {
		Ok = true,
		Ends = workspace:GetAttribute("OrdersEnd"),
		Islands = islands,
	}
end

local function publish(player: Player, p: any)
	player:SetAttribute("Level", p.Level)
	player:SetAttribute("Xp", p.Xp)
	player:SetAttribute("XpNext", OrderConfig.xpFor(p.Level))
end

local function take(player: Player, id: any)
	if type(id) ~= "number" then
		return
	end
	local _, _, order = find(player, id)
	local mine = done[player] or {}
	done[player] = mine
	if
		order == nil
		or mine[id]
		or level(player) < OrderConfig.Islands[order.Island].Level
		or player:GetAttribute("HasOrder")
		or player:GetAttribute("InRun")
	then
		return
	end
	local req = table.clone(order.Req)
	Workshop.setRequest(player, req)
	player:SetAttribute("HasOrder", true)
	-- no letter (2026-11-22): the card already showed what to make; the arrow walks you to the
	-- workshop (client Tutorial), the walk keeps your hands busy
	if player:GetAttribute("FirstDay") == "Letter" then
		player:SetAttribute("FirstDay", "Build")
	end
	mine[id] = true
	Net.fireClient("OrdersUpdated", player)
	log:info("taken", { player = player.UserId, order = id, island = order.Island })
end

-- a board order was delivered: its XP (levelling up, maybe more than once)
function Orders.delivered(player: Player, xp: number?)
	local data = Data.get(player)
	if data == nil or type(xp) ~= "number" then
		return
	end
	local p = data.Progress
	p.Xp += xp
	local before = p.Level
	while p.Xp >= OrderConfig.xpFor(p.Level) do
		p.Xp -= OrderConfig.xpFor(p.Level)
		p.Level += 1
	end
	publish(player, p)
	local opened
	for _, isl in OrderConfig.Islands do
		if isl.Level > before and isl.Level <= p.Level then
			opened = isl.Name
		end
	end
	Net.fireClient("OrderRewards", player, {
		Xp = xp,
		Level = if p.Level > before then p.Level else nil,
		Island = opened,
	})
	log:info("delivered", { player = player.UserId, xp = xp, level = p.Level })
end

function Orders.init()
	Net.handle("GetOrders", function(player)
		return view(player)
	end)
	Net.listen("TakeOrder", take)
	Players.PlayerRemoving:Connect(function(player)
		boards[player], done[player] = nil, nil
	end)
end

-- everyone's boards are dealt again at once
local function newBatch()
	boards, done = {}, {}
	workspace:SetAttribute("OrdersEnd", workspace:GetServerTimeNow() + OrderConfig.EverySeconds)
	Net.fireAllClients("OrdersUpdated")
end

function Orders.start()
	newBatch()
	task.spawn(function()
		while true do
			task.wait(OrderConfig.EverySeconds)
			newBatch()
		end
	end)
	local function loaded(player: Player)
		local data = Data.get(player)
		if data then
			publish(player, data.Progress)
			-- the HUD shows Invite friends from the second delivery on
			player:SetAttribute("Deliveries", data.Stats.Deliveries)
		end
		player:GetAttributeChangedSignal("DevLevel"):Connect(function()
			local n = player:GetAttribute("DevLevel")
			local d = Data.get(player)
			if type(n) == "number" and d then
				player:SetAttribute("DevLevel", nil)
				d.Progress.Level, d.Progress.Xp = math.max(1, n), 0
				publish(player, d.Progress)
				boards[player] = nil
				Net.fireClient("OrdersUpdated", player)
			end
		end)
	end
	Data.onLoaded(loaded)
	for _, p in Players:GetPlayers() do
		if Data.isLoaded(p) then
			loaded(p)
		end
	end
end

return Orders
