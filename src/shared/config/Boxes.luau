--!strict
-- config/Boxes (D81, docs/PROGRESSION_LOOP.md)
--
-- The ? boxes you grab on a run (only as many as your box slots), kept if you deliver,
-- opened at home on the Unboxer cloud. Each island has its own box; the Unboxer shows this
-- island's odds and the next one's. Boxes are never sold, for Robux or any currency.
--
-- Items land in the profile's Inventory (id -> count). Gems go straight to your gems.

export type Drop = {
	Id: string, -- "Gems" or an item id (Items below)
	Amount: number?, -- gems only
	Weight: number, -- relative chance in this box
}

local Boxes = {}

-- what an item is (inventory bar, reveal card)
Boxes.Items = {
	JuiceCan = { Name = "Juice Can", Rarity = "Common", Info = "+5 s on a run" },
	BumpShield = { Name = "Bump Shield", Rarity = "Rare", Info = "One free bump" },
	Magnet = { Name = "Gem Magnet", Rarity = "Rare", Info = "Pulls in gems for a run" },
	StopKey = { Name = "Stop Key", Rarity = "Epic", Info = "Unlocks your next stop free" },
	LeafTrail = { Name = "Leaf Trail", Rarity = "Legendary", Info = "Cosmetic: a trail of leaves" },
	CreamBag = { Name = "Cream Bag", Rarity = "Epic", Info = "Cosmetic: a cream courier bag skin" },
	JungleBag = { Name = "Jungle Bag", Rarity = "Mythic", Info = "Cosmetic: a jungle bag skin" },
} :: { [string]: { Name: string, Rarity: string, Info: string } }

-- the bar's order (cosmetics live in the bag, not the bar)
Boxes.BarOrder = { "JuiceCan", "BumpShield", "Magnet", "StopKey" }

-- per island: its box name and drop table (weights add to 1000 here so they read as per-mille)
Boxes.Islands = {
	town = {
		Name = "Jungle Box",
		Drops = {
			{ Id = "Gems", Amount = 300, Weight = 390 },
			{ Id = "Gems", Amount = 800, Weight = 200 },
			{ Id = "JuiceCan", Weight = 150 },
			{ Id = "BumpShield", Weight = 100 },
			{ Id = "Magnet", Weight = 90 },
			{ Id = "StopKey", Weight = 40 },
			{ Id = "LeafTrail", Weight = 15 },
			{ Id = "CreamBag", Weight = 10 },
			{ Id = "JungleBag", Weight = 5 },
		} :: { Drop },
	},
	ocean = {
		Name = "Ocean Box",
		Drops = {
			{ Id = "Gems", Amount = 900, Weight = 390 },
			{ Id = "Gems", Amount = 2400, Weight = 200 },
			{ Id = "JuiceCan", Weight = 140 },
			{ Id = "BumpShield", Weight = 110 },
			{ Id = "Magnet", Weight = 90 },
			{ Id = "StopKey", Weight = 45 },
			{ Id = "LeafTrail", Weight = 10 },
			{ Id = "CreamBag", Weight = 10 },
			{ Id = "JungleBag", Weight = 5 },
		} :: { Drop },
	},
}
Boxes.Order = { "town", "ocean" } -- island order: the Unboxer shows yours and the next

-- box slots: the first is free; each one bought with stars costs more (cap set by rebirth)
Boxes.SlotCostGems = { 500, 1000, 2000, 4000, 8000, 12000, 16000, 20000, 25000 } -- cost of slot 2, 3, ...

function Boxes.slotCost(owned: number): number?
	return Boxes.SlotCostGems[owned]
end

-- one roll (rng: a Random), returns the drop
function Boxes.roll(island: string, rng: Random): Drop
	local box = Boxes.Islands[island] or Boxes.Islands.town
	local total = 0
	for _, d in box.Drops do
		total += d.Weight
	end
	local r = rng:NextNumber() * total
	for _, d in box.Drops do
		r -= d.Weight
		if r <= 0 then
			return d
		end
	end
	return box.Drops[1]
end

return Boxes
