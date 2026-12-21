--!strict
-- The order boards (Orders service). Every player has their own board on each island
-- they've unlocked; all boards deal new orders every EverySeconds, at the same moment for the
-- whole server (2026-11-19: a fixed board with rerolls was tried and felt like nothing to
-- look forward to; the shared countdown is back).
--
-- Levels unlock islands. You level up from XP: every delivered order gives its island's Xp,
-- and level L -> L+1 needs xpFor(L) (the Jungle Juice curve, 150 + 150 x L).
--
-- Only the Jungle is built: until the other islands exist, every order is run on the Jungle
-- courses; the island on the card is what that level will become.

local Orders = {}

Orders.EverySeconds = 300
Orders.PerIsland = 6 -- orders on each island's board per batch

export type Island = {
	Name: string,
	Level: number, -- level that unlocks it
	Gems: number, -- what an order here pays at three stars (fewer stars pay less)
	Xp: number, -- XP for delivering one
}

Orders.Islands = {
	{ Name = "Jungle", Level = 1, Gems = 400, Xp = 150 },
	{ Name = "Ocean", Level = 5, Gems = 1000, Xp = 300 },
	{ Name = "Lava", Level = 12, Gems = 3000, Xp = 600 },
} :: { Island }

-- XP needed to go from level L to L+1
function Orders.xpFor(level: number): number
	return 150 + 150 * level
end

return Orders
