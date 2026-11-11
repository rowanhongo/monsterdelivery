--!strict
-- config/Crate  GREYBOX (D69, replaces the Crank Crate of D50-D66)
--
-- The BASKET restock shop (players see "basket"; a crate read as gambling, D69): how a baby is
-- got. Click BASKET RESTOCK on the top bar to open the
-- shop, buy a crate with Tips, and a stork flies it down to your pod. On the way down the
-- stork "levels up" to show the rarity inside (a second stork, balloons, a golden crowned
-- stork, a rainbow trail). The basket lands and its blanket wiggles; pull the blanket and the baby springs out.
--
--   * Each crate TIER has a fixed price and fixed odds (percent, summing to 100). A dearer
--     crate only improves the odds; it never guarantees a rarity. No pity (as in Grow a
--     Garden and Steal a Brainrot).
--   * Two shelves restock on the UTC clock, the same in every server: the Quick shelf every
--     5 minutes, the Big shelf every 30. Each player gets their own stock roll, so nobody can
--     buy out anyone else.
--   * Each Quick restock also changes WHICH babies are inside (util/CrateLineup): every crate
--     tier draws from that restock's babies.
--   * Sometimes one tier is LUCKY for a restock: it uses the next tier's odds at its own price.
--   * Prices are ~40% of the crate's expected delivery Tips at a B grade (tools/econ_shop.py),
--     so every crate pays back and limited stock is what caps earnings.
--   * Tips can be boosted with Robux, so crates are paid random items: the shop shows every
--     tier's odds before purchase and the server refuses crates to policy-restricted players
--     (Policy service, fails closed).

local Crate = {}

export type Tier = {
	Id: string,
	Price: number,
	Shelf: string, -- "Quick" | "Big"
	Count: number, -- how many per restock; -1 = unlimited
	Chance: number, -- chance the tier is in stock at all this restock (1 = always)
	Odds: { [string]: number }, -- rarity -> percent, sums to 100
}

Crate.Shelves = { Quick = 5 * 60, Big = 30 * 60 }

-- cheapest first; this order is also the shop's row order
Crate.Tiers = {
	{
		Id = "Starter",
		Price = 160,
		Shelf = "Quick",
		Count = -1,
		Chance = 1,
		Odds = { Common = 85, Rare = 14, Epic = 1 },
	},
	{
		Id = "Common",
		Price = 480,
		Shelf = "Quick",
		Count = 2,
		Chance = 1,
		Odds = { Common = 60, Rare = 30, Epic = 8, Legendary = 1.8, Mythic = 0.2 },
	},
	{
		Id = "Uncommon",
		Price = 1_200,
		Shelf = "Quick",
		Count = 1,
		Chance = 1,
		Odds = { Common = 35, Rare = 40, Epic = 18, Legendary = 6, Mythic = 1 },
	},
	{
		Id = "Rare",
		Price = 2_500,
		Shelf = "Quick",
		Count = 1,
		Chance = 0.75,
		Odds = { Common = 10, Rare = 40, Epic = 35, Legendary = 12, Mythic = 3 },
	},
	{
		Id = "Epic",
		Price = 5_000,
		Shelf = "Big",
		Count = 2,
		Chance = 1,
		Odds = { Rare = 25, Epic = 45, Legendary = 22, Mythic = 8 },
	},
	{
		Id = "Legendary",
		Price = 9_000,
		Shelf = "Big",
		Count = 1,
		Chance = 0.6,
		Odds = { Epic = 40, Legendary = 45, Mythic = 15 },
	},
} :: { Tier }

Crate.LuckyChance = 0.15 -- per Quick restock: one in-stock tier (not the top) gets the next tier's odds

Crate.ArriveSeconds = 5 -- buy to the stork letting go above your pod (room for the level-ups)
Crate.FallSeconds = 0.5 -- the stork lets go; the crate drops onto the pod
Crate.FallHeight = 12 -- the lowest point of the stork's arc, above the crate's resting spot
Crate.LandAhead = 8 -- the crate lands this far in front of you when you stand in your pod

-- The babies inside: each Quick restock holds this many of each rarity (util/CrateLineup).
Crate.Mix = { Common = 3, Rare = 2, Epic = 2, Legendary = 1, Mythic = 1 }
Crate.Names = {
	"Candy",
	"Puffy",
	"Snuggle",
	"Sprinkle",
	"Cloudy",
	"Jelly",
	"Toasty",
	"Bubbly",
	"Fizzy",
	"Cosy",
	"Sugar",
	"Marshmallow",
}

function Crate.tier(id: string): Tier?
	for _, t in Crate.Tiers do
		if t.Id == id then
			return t
		end
	end
	return nil
end

-- the odds a tier sells at this restock: its own, or the next tier's when it is the lucky one
function Crate.odds(id: string, lucky: string?): { [string]: number }
	for i, t in Crate.Tiers do
		if t.Id == id then
			local up = Crate.Tiers[i + 1]
			return if lucky == id and up then up.Odds else t.Odds
		end
	end
	return {}
end

for _, t in Crate.Tiers do
	local sum = 0
	for _, p in t.Odds do
		sum += p
	end
	assert(math.abs(sum - 100) < 1e-6, "[config/Crate] odds of " .. t.Id .. " must sum to 100")
end

return Crate
