--!strict
-- Night/coins  (server)  Skullduggery
--
-- DOUBLOONS FLOATING ABOUT THE MAP (the user, 2026-12-07: "I also like the idea of the coins. You
-- can add the floating coins. Everyone sees their own. No like bag or limits. And obviously one coin
-- is just one coin"). Murder Mystery 2's coins, for the same reason: they keep everyone walking
-- about while the lights are on.
--   * Every guest still on the tour gets their OWN each time the lights come on (config/Night.Coins),
--     on open floor all over the map, a different few each; nobody else sees them.
--   * Walk into one and it is yours: the screen says so (NightCoin), the server checks you are
--     near enough and it is still there, and pays ONE doubloon. No bag, no cap.
--   * The next lights-on clears the last one's.
--   * WHILE THE EVENT IS ON (config/Event) a few CANDY CANES float among them, the same way: each
--     guest's own, one is one (Shop/event keeps the count).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.config.Night)
local Event = require(ReplicatedStorage.Shared.config.Event)
local Net = require(ReplicatedStorage.Shared.net)

local State = require(script.Parent.state)
local AntiCheat = require(script.Parent.Parent.AntiCheat)

local Coins = {}

type Participant = State.Participant

-- each player's coins: index -> where (nil once taken)
local dealt: { [Player]: { [number]: Vector3 } } = {}
local canes: { [Player]: { [number]: boolean } } = {} -- which of them are candy canes
local payTo: ((Player, number, string) -> ())? = nil
local rng = Random.new()

-- this lights-on's coins for every living player (`spots`: the map's open floor)
function Coins.deal(spots: { Vector3 })
	Coins.clear()
	local C = Config.Coins
	local sweets = if Event.phase() == "on" then Event.Canes.each else 0
	local want = C.each + sweets
	for _, p in State.living() do
		local pl = p.player
		if pl then
			-- SPREAD ROUND THE ROOM (the user, 2026-12-07: "a bit more spaced out. Like in parts
			-- of the room, so I'll actually walk there. They're just too concentrated"): the first
			-- anywhere, each next one as far as it can be from those already down (one of the
			-- two farthest, so everyone's few differ)
			local picks: { Vector3 } = {}
			-- (a few hundred of the map's thousands, each player's own: plenty to spread from)
			local pool: { Vector3 } = {}
			for _ = 1, math.min(400, #spots) do
				table.insert(pool, spots[rng:NextInteger(1, #spots)])
			end
			if #pool > 0 then
				table.insert(picks, table.remove(pool, rng:NextInteger(1, #pool)) :: Vector3)
			end
			-- (`near`: how far each is from the nearest coin down, kept as they go down)
			local near = table.create(#pool, math.huge)
			while #picks > 0 and #picks < want and #pool > 0 do
				local last = picks[#picks]
				local first, second = 1, 1
				for i, at in pool do
					near[i] = math.min(near[i], (at - last).Magnitude)
					if i == 1 then
						continue
					elseif near[i] > near[first] then
						first, second = i, first
					elseif second == first or near[i] > near[second] then
						second = i
					end
				end
				-- (one of the two farthest: three let two coins land close; the user, 2026-12-07,
				-- "space out the coins better")
				local pick = if rng:NextInteger(1, 2) == 1 then first else second
				table.insert(picks, table.remove(pool, pick) :: Vector3)
				table.remove(near, pick)
			end
			local mine: { [number]: Vector3 } = {}
			local list = {}
			for k, spot in picks do
				local at = spot + Vector3.new(0, C.height, 0)
				mine[k] = at
				list[k] = at
			end
			dealt[pl] = mine
			-- (any of the spots, not the last ones picked: those are the most crowded)
			local isCane: { [number]: boolean } = {}
			local which = {}
			local order = {}
			for k in list do
				table.insert(order, k)
			end
			rng:Shuffle(order)
			for i = 1, math.min(sweets, #order) do
				isCane[order[i]] = true
				table.insert(which, order[i])
			end
			canes[pl] = isCane
			Net.fireClient("NightEvent", pl, "coins", { list = list, canes = which })
		end
	end
end

-- every coin gone (a meeting, the end of the tour)
function Coins.clear()
	for pl in dealt do
		if pl.Parent then
			Net.fireClient("NightEvent", pl, "coins", { list = {} })
		end
	end
	table.clear(dealt)
	table.clear(canes)
end

-- someone out of the tour loses their coins
function Coins.drop(p: Participant)
	local pl = p.player
	if pl and dealt[pl] then
		dealt[pl] = nil
		canes[pl] = nil
		Net.fireClient("NightEvent", pl, "coins", { list = {} })
	end
end

local function onCoin(player: Player, index: any)
	if type(index) ~= "number" or index ~= index then
		return
	end
	local mine = dealt[player]
	local at = mine and mine[index]
	local p = State.ofPlayer(player)
	if at == nil or p == nil or not p.alive then
		return
	end
	AntiCheat.now(player)
	local r = State.root(p)
	if r == nil or AntiCheat.leapt(player) or (r.Position - at).Magnitude > Config.Coins.reach then
		return
	end
	(mine :: any)[index] = nil
	if payTo then
		payTo(player, 1, if canes[player] and canes[player][index] then "cane" else "coin")
	end
end

function Coins.init(pay: (Player, number, string) -> ())
	payTo = pay
	Net.listen("NightCoin", onCoin)
end

return Coins
