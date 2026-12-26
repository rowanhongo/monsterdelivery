--!strict
-- config/Cosmetics  (shared)  Skullduggery
--
-- WHAT YOU CAN WEAR (the user, 2026-12-07: "the place where it is supposed to be a mirror
-- customization... a glowing pad... you walk in there and then you can now customize. We can do the
-- hats, the pets... the skins for the guns and the knives"; the pets went 2026-12-18). Customised
-- like Among Us: things that
-- never hide who you are (your bone colour stays the way people tell you apart), never a colour.
--   * HATS sit on the skull (everywhere, the tour too);
--   * KNIFE and REVOLVER SKINS repaint the weapons every skeleton wears on its belt (bare, so the
--     skin shows: services/Night/hands).
-- BOUGHT IN THE SHOP, WORN FROM YOUR INVENTORY (the user, 2026-12-07: "I shouldn't be able to buy
-- anything from there... when I go to the shop, that's where I can buy"): everything is bought ONCE
-- with doubloons at the stall (controllers/Shop, services/Shop), from a stock that CHANGES EVERY
-- HOUR, each player's own (services/Shop/stock) (no cases: the user leaned that way, and paid random
-- items bring PolicyService rules and takedown worries); equipped at the mirror's INVENTORY pad
-- (controllers/Wardrobe, services/Wardrobe). One of each kind is free, so there's something to
-- wear at once. `price` 0 = free. A `reward` item is never sold and never free: it's won from the
-- daily rewards (config/Rewards; the user, 2026-12-07: "for your first day reward, everyone should
-- get their sculpet for free"). RARER things show up in the shop less often (Shop.weight). The models:
-- util/CosmeticModels (hats)
-- and util/Weapons (each skin a modelled weapon in ReplicatedStorage.WeaponModels).

export type Rarity = "Common" | "Uncommon" | "Rare" | "Legendary" | "Godly"
export type Item = {
	id: string,
	name: string,
	price: number,
	rarity: Rarity?, -- nil for a free one
	reward: boolean?, -- only from the daily rewards (config/Rewards)
	invite: boolean?, -- only for bringing friends (config/Night.Crew.milestones)
	fan: boolean?, -- only for liking and favoriting the game (config/Rewards.Free)
	-- NEW, AND ALWAYS FOR SALE (the user, 2026-12-26, of the Krampus & El Silbon six: "these ones you
	-- can just buy directly with doubloons"): in every player's shop all the time, first on its front
	-- page, never one of the hour's picks; never on a bot
	new: boolean?,
}
export type Skin = Item & {
	-- its model, ReplicatedStorage.WeaponModels "<Shape>_<Skin>" (util/Weapons)
	model: string,
}

local Cosmetics = {}

Cosmetics.Hats = {
	-- THE SEVEN HATS (2026-12-18; the user picked the "more to buy" set, modelled in Blender like the
	-- knives: util/CosmeticModels). Each tier shows: the FEZ's tassel swings, the PROPELLER CAP's
	-- propeller spins, the VIKING HELMET shimmers, the HALO floats and sparkles, the CROWN's gems
	-- circle it (controllers/CosmeticMotion). BOWLER and GRAD CAP went: an owner of one wears none.
	{ id = "TopHat", name = "TOP HAT", price = 0 },
	{ id = "Fez", name = "FEZ", price = 700, rarity = "Common" },
	{ id = "PropCap", name = "PROPELLER CAP", price = 1400, rarity = "Uncommon" },
	{ id = "Viking", name = "VIKING HELMET", price = 2800, rarity = "Rare" },
	-- (prizes for bringing friends, never sold, 2026-12-16; the user: "if a pet is an invite gift
	-- then [it] should not be in [the] shop, same to daily rewards"): config/Night.Crew
	{ id = "Halo", name = "HALO", price = 0, rarity = "Legendary", invite = true },
	{ id = "Crown", name = "CROWN", price = 0, rarity = "Godly", invite = true },
	-- (the daily rewards' third day: config/Rewards)
	{ id = "Candle", name = "CANDLE", price = 0, rarity = "Uncommon", reward = true },
	-- KRAMPUS & EL SILBON'S HATS (2026-12-22, modelled to the posters' silhouettes): the Krampus horns' bell
	-- swings (controllers/CosmeticMotion)
	{ id = "Krampus", name = "KRAMPUS HORNS", price = 6600, rarity = "Legendary", new = true },
	{ id = "Sombrero", name = "SILBON SOMBRERO", price = 6600, rarity = "Legendary", new = true },
} :: { Item }

-- NO PETS (2026-12-18; the user: "they're not adding anything, so you can remove them... Everywhere
-- else"): the four pets, their shop tab, the pet hats, the bots' pets all went; an owner of one
-- keeps nothing for it (services/Wardrobe drops the old keys).

Cosmetics.Knife = {
	-- THE TWELVE KNIVES (2026-12-17; the user signed off the catalogue and the models: "Approved,
	-- export them"). Each is a painted model, WeaponModels "<Shape>_<Skin>" (util/Weapons). A shape
	-- first turns up at its own tier (the karambit at Rare, the butterfly at Legendary); after that a
	-- shape never means a rarity (FROST is a Godly classic knife, MIDNIGHT a Legendary
	-- karambit). The plain KARAMBIT and STEEL have no shine or effects (the user, 2026-12-17).
	-- The old built-from-parts skins (BONE, GRAVESTONE, LANTERN) went: an owner of one holds STEEL.
	{ id = "Steel", name = "STEEL", price = 0, model = "Knife_Steel" },
	-- (the daily rewards' second day: config/Rewards)
	{
		id = "Camo",
		name = "CAMO",
		price = 0,
		rarity = "Common",
		reward = true,
		model = "Knife_Camo",
	},
	{
		id = "Carbon",
		name = "CARBON",
		price = 700,
		rarity = "Common",
		model = "Knife_Carbon",
	},
	{
		id = "Gilded",
		name = "GILDED",
		price = 1400,
		rarity = "Uncommon",
		model = "Knife_Gilded",
	},
	{
		id = "Sakura",
		name = "SAKURA",
		price = 1400,
		rarity = "Uncommon",
		model = "Knife_Sakura",
	},
	-- the karambit and the butterfly (balisong), daily rewards only (the user, 2026-12-16: "they
	-- can only be got from daily rewards... like the karambit and the butterfly one")
	{
		id = "Karambit",
		name = "KARAMBIT",
		price = 0,
		rarity = "Rare",
		reward = true,
		model = "Karambit_Karambit",
	},
	{
		id = "Ruby",
		name = "RUBY",
		price = 2800,
		rarity = "Rare",
		model = "Karambit_Ruby",
	},
	{
		id = "Tiger",
		name = "TIGER",
		price = 2800,
		rarity = "Rare",
		model = "Karambit_Tiger",
	},
	{
		id = "Butterfly",
		name = "BUTTERFLY",
		price = 0,
		rarity = "Legendary",
		reward = true,
		model = "Butterfly_Butterfly",
	},
	-- (a Godly since 2026-12-17, the user: "Frost should also be godly")
	{
		id = "Frost",
		name = "FROST",
		price = 16500,
		rarity = "Godly",
		model = "Knife_Frost",
	},
	-- (sold since 2026-12-17, the user: "the midnight karambit is not a reward"; a shine of its own
	-- blue in place of its stars, as the butterfly's)
	{
		id = "Midnight",
		name = "MIDNIGHT",
		price = 6600,
		rarity = "Legendary",
		model = "Karambit_Midnight",
	},
	{
		id = "Obsidian",
		name = "OBSIDIAN",
		price = 16500,
		rarity = "Godly",
		model = "Butterfly_Obsidian",
	},
	-- KRAMPUS & EL SILBON'S KNIVES (2026-12-22): KRAMPUS a karambit with glowing red stripes, embers and a
	-- swinging chain and bell; EL SILBON a dagger with a femur hilt, a glowing blue wind and wisps
	{
		id = "Krampus",
		name = "KRAMPUS",
		price = 16500,
		rarity = "Godly",
		new = true,
		model = "Karambit_Krampus",
	},
	{
		id = "Silbon",
		name = "EL SILBON",
		price = 16500,
		rarity = "Godly",
		new = true,
		model = "Knife_Silbon",
	},
} :: { Skin }

Cosmetics.Revolver = {
	-- THE TWELVE REVOLVERS (2026-12-17 night; the user approved the set). Each is a painted model,
	-- WeaponModels "Revolver_<Skin>" (util/Weapons): the user's revolver re-unwrapped and painted,
	-- the Legendary and Godly ones with themed pieces of their own (docs/skeleton/murder-tour.md).
	-- The ladder: Common a print; Uncommon a print and a detail; Rare a shimmer (JADE); Legendary
	-- effects (GLACIER's drifting snow, SOLAR's glints); Godly animated (OBSIDIAN's cylinder rolls
	-- and embers rise: controllers/CosmeticMotion). BONEYARD (painted parts) went: an owner holds
	-- BLUED.
	{ id = "Blued", name = "BLUED", price = 0, model = "Revolver_Blued" },
	{
		id = "Paintball",
		name = "PAINTBALL",
		price = 700,
		rarity = "Common",
		model = "Revolver_Paintball",
	},
	{ id = "Camo", name = "CAMO", price = 700, rarity = "Common", model = "Revolver_Camo" },
	{ id = "Pearl", name = "PEARL", price = 700, rarity = "Common", model = "Revolver_Pearl" },
	{
		id = "Gilded",
		name = "GILDED",
		price = 1400,
		rarity = "Uncommon",
		model = "Revolver_Gilded",
	},
	{ id = "Rose", name = "ROSE", price = 1400, rarity = "Uncommon", model = "Revolver_Rose" },
	{
		id = "Sakura",
		name = "SAKURA",
		price = 1400,
		rarity = "Uncommon",
		model = "Revolver_Sakura",
	},
	{ id = "Jade", name = "JADE", price = 2800, rarity = "Rare", model = "Revolver_Jade" },
	-- (the daily rewards' fifth day: config/Rewards)
	{
		id = "Jungle",
		name = "JUNGLE",
		price = 0,
		rarity = "Rare",
		reward = true,
		model = "Revolver_Jungle",
	},
	-- (never sold since 2026-12-25: the free gun for a like and a favorite, config/Rewards.Free;
	-- whoever bought it keeps it)
	{
		id = "Glacier",
		name = "GLACIER",
		price = 0,
		rarity = "Legendary",
		fan = true,
		model = "Revolver_Glacier",
	},
	{ id = "Solar", name = "SOLAR", price = 6600, rarity = "Legendary", model = "Revolver_Solar" },
	{
		id = "Obsidian",
		name = "OBSIDIAN",
		price = 16500,
		rarity = "Godly",
		model = "Revolver_Obsidian",
	},
	-- KRAMPUS & EL SILBON'S REVOLVERS (2026-12-22): KRAMPUS spiked, a chain and two swinging bells, glowing
	-- red claws and embers; EL SILBON a bayonet under the barrel, bone teeth on the butt, a sack
	-- swinging on a string, a glowing blue wind and wisps
	{
		id = "Krampus",
		name = "KRAMPUS",
		price = 16500,
		rarity = "Godly",
		new = true,
		model = "Revolver_Krampus",
	},
	{
		id = "Silbon",
		name = "EL SILBON",
		price = 16500,
		rarity = "Godly",
		new = true,
		model = "Revolver_Silbon",
	},
} :: { Skin }

-- the kinds, in the inventory's tab order; `slot` is the profile field and player attribute
Cosmetics.Kinds = {
	{ kind = "Hats", slot = "Hat", label = "HATS" },
	{ kind = "Knife", slot = "Knife", label = "KNIVES" },
	{ kind = "Revolver", slot = "Revolver", label = "REVOLVERS" },
}

-- THE TIERS, Murder Mystery 2's (the user, 2026-12-08: "now let's talk about will be the tiers for
-- the items. I think I can just tell this from Murder Mystery"): COMMON grey, UNCOMMON blue, RARE
-- green, LEGENDARY red, GODLY pink, in MM2's colours. MM2's ANCIENT (above GODLY) is kept for the
-- PRICES (2026-12-10, the user: "those prices for buying those things are not enough... pushing
-- people to... pay Robux. Like if I want to grind, yeah I can"): at about 400 doubloons an hour
-- of tours, a COMMON is about an hour and a half, a RARE six, a LEGENDARY fifteen, a GODLY about
-- forty (were 250/600/1200/2500/5000: a GODLY in twelve hours). Cosmetics only, never power.
-- Robux-only limited skins, when there are some. `rank` sorts (rarest first); `price` what every
-- sold thing of that tier costs. (How often each turns up in the shop is the server's secret:
-- services/Shop/stock.)
-- PRICES (2026-12-08; research: docs/skeleton/murder-tour.md, sixteenth pass): a tour pays about
-- 60 doubloons, so a COMMON is about 4 tours (20 minutes), a GODLY about 80 (a week of an hour a
-- day, with the missions and daily rewards): grinding gets there, a doubloon pack gets there
-- tonight. Were 120-900, which bought the whole shop in a few days.
-- +10% (2026-12-16, the user: "increase the prices of items also by like 10%... round it up to the
-- higher flat number"): each up to the next hundred (were 600/1,200/2,500/6,000/15,000). The
-- doubloon packs stay as they were, so a pack buys a little less.
Cosmetics.Rarities = {
	Common = { label = "COMMON", colour = "#8C949F", rank = 1, price = 700 },
	Uncommon = { label = "UNCOMMON", colour = "#2F7BD9", rank = 2, price = 1400 },
	Rare = { label = "RARE", colour = "#2E9E4E", rank = 3, price = 2800 },
	Legendary = { label = "LEGENDARY", colour = "#D7263D", rank = 4, price = 6600 },
	Godly = { label = "GODLY", colour = "#E04FB8", rank = 5, price = 16500 },
}

-- THE SHOP: a new stock every hour, each player's own (services/Shop/stock holds how; the user,
-- 2026-12-17: "just have it reset every hour"). Was a daily stock and an hourly one from
-- 2026-12-08 (research, docs/skeleton/murder-tour.md, sixteenth pass).

-- DOUBLOON PACKS, for Robux (developer products). `product` 0 = not made on the Creator
-- Dashboard yet: the card says SOON and never prompts (config/Products' rule).
Cosmetics.Packs = {
	-- (2026-12-10, with the new prices: about 16 doubloons a Robux in the POUCH, a modest bonus for
	-- the bigger packs; a VAULT is about a LEGENDARY and a half)
	-- THE DECOY (2026-12-18, the user: "drop treasury to 699 to have 499 as the decoy"): the VAULT
	-- up to 499 (was 449) and the TREASURY down to 699 (was 999), so 200 Robux more than a VAULT
	-- buys well over twice the doubloons, and the TREASURY is the one that looks like the deal. Its
	-- doubloons down to 17,500 (were 22,000: at 699 that was a GODLY and a LEGENDARY; now just over a
	-- GODLY, still the best per Robux by far; the user: "treasury 17,500 coins, right?").
	{ id = "Pouch", name = "POUCH", doubloons = 800, robux = 59, product = 3747769231 },
	{ id = "Chest", name = "CHEST", doubloons = 1800, robux = 99, product = 3747769470 },
	{ id = "Hoard", name = "HOARD", doubloons = 4000, robux = 199, product = 3747769685 },
	{ id = "Vault", name = "VAULT", doubloons = 9500, robux = 499, product = 3747769938 },
	{ id = "Treasury", name = "TREASURY", doubloons = 17500, robux = 699, product = 3747770225 },
}

-- today's day number (UTC) and when it ends (unix seconds)
function Cosmetics.today(now: number?): (number, number)
	local t = now or os.time()
	local day = t // 86400
	return day, (day + 1) * 86400
end

-- this hour's number (UTC) and when it ends (unix seconds)
function Cosmetics.hour(now: number?): (number, number)
	local t = now or os.time()
	local h = t // 3600
	return h, (h + 1) * 3600
end

-- an item by kind and id
function Cosmetics.find(kind: string, id: string): any
	local list = (Cosmetics :: any)[kind]
	if type(list) ~= "table" then
		return nil
	end
	for _, item in list do
		if item.id == id then
			return item
		end
	end
	return nil
end

-- everyone has it without buying or winning it (a kind's free one)
function Cosmetics.free(item: any): boolean
	return item ~= nil and item.price == 0 and not item.reward and not item.invite and not item.fan
end

-- THE UPDATE'S GIFT (the user, 2026-12-26: "make the [Silbon] and the Krampus guns free for those
-- who are in the update. Tell them you get all this free stuff"): everyone who joins before `till`
-- gets these for keeps the moment they come in (services/Wardrobe), and a window says so once
-- (controllers/UpdateGift). After it they cost their price again. `till` is the end of the update's event
-- on the game's Roblox page, 4 Jan 2027 18:00 UTC. The first one is what TAKE puts on.
Cosmetics.Gift = {
	id = "Krampus2026",
	till = 1799085600,
	items = { { kind = "Revolver", id = "Krampus" }, { kind = "Revolver", id = "Silbon" } },
}

function Cosmetics.giving(): boolean
	return os.time() < Cosmetics.Gift.till
end

-- the key an item is owned under ("Hats/Bowler")
function Cosmetics.key(kind: string, id: string): string
	return kind .. "/" .. id
end

return Cosmetics
