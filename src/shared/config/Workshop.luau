--!strict
-- config/Workshop  GREYBOX (D74)
--
-- The Baby Workshop (Purble Place "Comfy Cakes" style): a family's request comes in, you build
-- the baby row by row (body, eyes & nose, colour, accessory), then carry it off to deliver.
-- Nothing is random about what you GET: you make exactly the baby you choose.
--
-- Every request asks for an exact part in every asked row (2026-11-22: "your choice" rows and
-- themes are gone; with nothing exact to aim for, the spinning parts meant nothing).
-- Stars 1..3, never a fail: a wrong build still delivers.

local Workshop = {}

export type Look = {
	Body: string,
	Face: string,
	Nose: string,
	Colour: string,
	Pattern: string,
	Outfit: string,
	Extra: string,
}
export type Request = {
	Kind: string, -- "Exact" (the only kind left; it picks the species rarity)
	Family: string,
	Want: { [string]: string }, -- row id -> option id
}

-- Ask = false: a row the families never ask for (yours to play with). Pattern and Outfit
-- (2026-11-19, replacing Size; Dress to Impress style: dress the baby up your way).
Workshop.Rows = {
	{ Id = "Body", Label = "BODY", Options = { "Round", "Tall", "Boxy", "Bean", "Tower", "Puff" } },
	{
		Id = "Face",
		Label = "EYES",
		Options = { "OneEye", "TwoEyes", "ThreeEyes", "Sleepy", "BigEyes", "Googly", "Lips" },
	},
	{
		Id = "Nose",
		Label = "NOSE",
		Options = { "Button", "Snout", "Beak", "Mustache", "Potato", "Clown", "Pickle" },
	},
	{
		Id = "Colour",
		Label = "COLOUR",
		Options = {
			"Teal",
			"Butter",
			"Mint",
			"Sky",
			"Lilac",
			"Orange",
			"Coral",
			"Navy",
			"Cream",
			"Mocha",
		},
	},
	{
		Id = "Pattern",
		Label = "PATTERN",
		Options = { "Plain", "Spots", "Stripes", "Belly", "Sparkle" },
		Ask = false,
	},
	{
		Id = "Outfit",
		Label = "OUTFIT",
		Options = { "None", "Overalls", "Tutu", "Cape", "Wings" },
		Ask = false,
	},
	{
		Id = "Extra",
		Label = "ACCESSORY",
		Options = {
			"Bow",
			"Hat",
			"Bib",
			"Dummy",
			"Crown",
			"Horns",
			"Antenna",
			"Scarf",
			"Fish",
			"Plunger",
		},
	},
}

-- the joke parts (the catch game's decoys, 2026-11-21): silly on purpose. Families never ask
-- for one, but catch one and it sticks.
Workshop.Jokes = {
	Googly = true,
	Lips = true,
	Mustache = true,
	Potato = true,
	Clown = true,
	Pickle = true,
	Fish = true,
	Plunger = true,
}

-- the level each part unlocks at (missing = from the start). Locked parts show as a padlock
-- tile with the level; orders never ask for a part you haven't unlocked.
Workshop.Unlock = {
	Sleepy = 2,
	Coral = 2,
	Stripes = 2,
	Cape = 3,
	Belly = 4,
	Tutu = 5,
	Sparkle = 6,
	Wings = 8,
	Tower = 3,
	Crown = 3,
	BigEyes = 4,
	Navy = 4,
	Horns = 5,
	Puff = 6,
	Cream = 6,
	Antenna = 7,
	Mocha = 8,
	Scarf = 9,
}

function Workshop.unlocked(opt: string, level: number): boolean
	return level >= ((Workshop.Unlock :: any)[opt] or 1)
end

-- what each option is called on screen
Workshop.Names = {
	Round = "Round",
	Tall = "Tall",
	Boxy = "Boxy",
	Bean = "Bean",
	OneEye = "1 eye",
	TwoEyes = "2 eyes",
	ThreeEyes = "3 eyes",
	Snout = "Snout",
	Googly = "Googly eyes",
	Lips = "Huge lips",
	Button = "Button nose",
	Beak = "Beak",
	Mustache = "Big nose + mustache",
	Potato = "Potato nose",
	Clown = "Clown nose",
	Pickle = "Pickle nose",
	Fish = "A fish",
	Plunger = "Plunger",
	Teal = "Teal",
	Butter = "Yellow",
	Mint = "Green",
	Sky = "Blue",
	Lilac = "Purple",
	Orange = "Orange",
	Bow = "Bow",
	Hat = "Hat",
	Bib = "Bib",
	Dummy = "Dummy",
	Tower = "Tower",
	Puff = "Puff",
	Sleepy = "Sleepy",
	BigEyes = "Big eyes",
	Coral = "Coral",
	Navy = "Navy",
	Cream = "Cream",
	Mocha = "Mocha",
	Crown = "Crown",
	Horns = "Horns",
	Antenna = "Antenna",
	Scarf = "Scarf",
	Plain = "Plain",
	Spots = "Spots",
	Stripes = "Stripes",
	Belly = "Belly",
	Sparkle = "Sparkle",
	None = "None",
	Overalls = "Overalls",
	Tutu = "Tutu",
	Cape = "Cape",
	Wings = "Wings",
}

-- no pink, no neon (house rule)
Workshop.Colours = {
	Teal = Color3.fromRGB(43, 179, 163),
	Butter = Color3.fromRGB(255, 212, 92),
	Mint = Color3.fromRGB(108, 203, 95),
	Sky = Color3.fromRGB(90, 169, 255),
	Lilac = Color3.fromRGB(168, 119, 255),
	Orange = Color3.fromRGB(255, 154, 61),
	Coral = Color3.fromRGB(255, 120, 96),
	Navy = Color3.fromRGB(62, 86, 160),
	Cream = Color3.fromRGB(250, 236, 210),
	Mocha = Color3.fromRGB(156, 104, 72),
}

-- The Babydex: special combos. Build one (any other rows) and it's yours for good. Hint is
-- what the locked "?" card says. Milestones: share found -> stars (Babydex service).
Workshop.Dex = {
	{
		Id = "LilKing",
		Island = 1, -- Orders.Islands (the Babydex groups by it)
		Name = "Lil' King",
		Need = { Body = "Boxy", Extra = "Crown" },
		Hint = "Boxy + a crown",
	},
	{
		Id = "SeaPup",
		Island = 2, -- Orders.Islands (the Babydex groups by it)
		Name = "Sea Pup",
		Need = { Colour = "Sky", Nose = "Snout" },
		Hint = "Blue with a snout",
	},
	{
		Id = "Sunny",
		Island = 1, -- Orders.Islands (the Babydex groups by it)
		Name = "Sunny",
		Need = { Colour = "Butter", Extra = "Hat" },
		Hint = "Yellow in a hat",
	},
	{
		Id = "Sleepyhead",
		Island = 1, -- Orders.Islands (the Babydex groups by it)
		Name = "Sleepyhead",
		Need = { Face = "Sleepy", Extra = "Dummy" },
		Hint = "Sleepy eyes, a dummy",
	},
	{
		Id = "Cyclops",
		Island = 1, -- Orders.Islands (the Babydex groups by it)
		Name = "Lil' Cyclops",
		Need = { Face = "OneEye", Body = "Tall" },
		Hint = "Tall with one eye",
	},
	{
		Id = "Spooky",
		Island = 3, -- Orders.Islands (the Babydex groups by it)
		Name = "Spooky",
		Need = { Face = "ThreeEyes", Colour = "Lilac" },
		Hint = "Purple, three eyes",
	},
	{
		Id = "Sprout",
		Island = 1, -- Orders.Islands (the Babydex groups by it)
		Name = "Sprout",
		Need = { Colour = "Mint", Body = "Bean" },
		Hint = "A green bean",
	},
	{
		Id = "MessyPup",
		Island = 1, -- Orders.Islands (the Babydex groups by it)
		Name = "Messy Pup",
		Need = { Extra = "Bib", Body = "Round" },
		Hint = "Round in a bib",
	},
	{
		Id = "HotSauce",
		Island = 3, -- Orders.Islands (the Babydex groups by it)
		Name = "Hot Sauce",
		Need = { Extra = "Horns", Colour = "Coral" },
		Hint = "Coral with horns",
	},
	{
		Id = "Alien",
		Island = 3, -- Orders.Islands (the Babydex groups by it)
		Name = "Space Baby",
		Need = { Extra = "Antenna", Colour = "Mint", Face = "ThreeEyes" },
		Hint = "Green, three eyes, antenna",
	},
	{
		Id = "Snowcloud",
		Island = 2, -- Orders.Islands (the Babydex groups by it)
		Name = "Snowcloud",
		Need = { Body = "Puff", Colour = "Cream" },
		Hint = "A cream puff",
	},
	{
		Id = "BigBoss",
		Island = 3, -- Orders.Islands (the Babydex groups by it)
		Name = "Big Boss",
		Need = { Outfit = "Cape", Extra = "Crown", Body = "Tower" },
		Hint = "A tower in a crown and cape",
	},
	{
		Id = "Ballerina",
		Island = 2, -- Orders.Islands (the Babydex groups by it)
		Name = "Ballerina",
		Need = { Outfit = "Tutu", Face = "BigEyes" },
		Hint = "Big eyes in a tutu",
	},
	{
		Id = "Captain",
		Island = 2, -- Orders.Islands (the Babydex groups by it)
		Name = "Captain",
		Need = { Colour = "Navy", Extra = "Hat" },
		Hint = "Navy in a hat",
	},
	{
		Id = "Cocoa",
		Island = 3, -- Orders.Islands (the Babydex groups by it)
		Name = "Cocoa",
		Need = { Colour = "Mocha", Extra = "Scarf" },
		Hint = "Mocha in a scarf",
	},
	{
		Id = "Hootling",
		Island = 2, -- Orders.Islands (the Babydex groups by it)
		Name = "Hootling",
		Need = { Face = "BigEyes", Body = "Round", Colour = "Mocha" },
		Hint = "Round, mocha, big eyes",
	},
}
-- found share -> stars, paid once each
Workshop.DexMilestones = {
	{ At = 0.25, Gems = 250 },
	{ At = 0.5, Gems = 500 },
	{ At = 0.75, Gems = 1000 },
	{ At = 1, Gems = 2500 },
}

function Workshop.dexMatches(look: any): { string }
	local hits = {}
	for _, d in Workshop.Dex do
		local ok = true
		for row, v in d.Need do
			if look[row] ~= v then
				ok = false
			end
		end
		if ok then
			table.insert(hits, d.Id)
		end
	end
	return hits
end

Workshop.Families = {
	"Grumbles",
	"Fuzzbottoms",
	"Snorkels",
	"Wobblers",
	"Bumbles",
	"Mudpuddles",
	"Gloops",
	"Hootles",
}

-- delivery Tips x this, by stars
Workshop.StarPay = { 1.0, 1.25, 1.5 }
-- the species rarity each kind of request brings (greybox; the collection book replaces this)
Workshop.KindRarity = { Exact = "Rare" }

-- Server Request event (D74): every EVERY seconds on the server clock, so every server and
-- every client agree on the countdown with no traffic.
Workshop.Event = {
	Every = 600,
	Join = 20,
	Build = 60,
	Vote = 20,
	Race = 90,
	Results = 8,
	NpcWeight = 0.5, -- share of the final score from the monster parents' match stars
	MinLive = 4, -- fewer players than this: the parents judge alone
}

local function rowIds(): { string }
	local ids = {}
	for _, r in Workshop.Rows :: any do
		if r.Ask ~= false then
			table.insert(ids, r.Id)
		end
	end
	return ids
end

-- a well-formed look; with `level`, every part must also be unlocked
function Workshop.valid(look: any, level: number?): boolean
	if type(look) ~= "table" then
		return false
	end
	for _, r in Workshop.Rows do
		local v = look[r.Id]
		if type(v) ~= "string" or table.find(r.Options, v) == nil then
			return false
		end
		if level and not Workshop.unlocked(v, level) then
			return false
		end
	end
	return true
end

-- a look still being built (the preview bubble): a Body and only valid parts, rows may be missing
function Workshop.validPart(look: any, level: number): boolean
	if type(look) ~= "table" or look.Body == nil then
		return false
	end
	for _, r in Workshop.Rows do
		local v = look[r.Id]
		if v ~= nil and (type(v) ~= "string" or table.find(r.Options, v) == nil or not Workshop.unlocked(v, level)) then
			return false
		end
	end
	return true
end

-- now and then a finished baby comes out sparkling: it glitters and pays bonus stars
Workshop.SparkleChance = 1 / 20
Workshop.SparkleGems = 100

function Workshop.default(): Look
	return {
		Body = "Round",
		Face = "TwoEyes",
		Nose = "Button",
		Colour = "Teal",
		Pattern = "Plain",
		Outfit = "None",
		Extra = "Bow",
	}
end

-- a random look from the parts unlocked at `level` (default: all)
function Workshop.random(rng: Random, level: number?): Look
	local look = {}
	for _, r in Workshop.Rows do
		local pool = {}
		for _, o in r.Options do
			if (level == nil or Workshop.unlocked(o, level)) and not (Workshop.Jokes :: any)[o] then
				table.insert(pool, o)
			end
		end
		look[r.Id] = pool[rng:NextInteger(1, #pool)]
	end
	return look :: any
end

-- an order: an exact part for every row the families ask about
function Workshop.request(rng: Random, level: number?): Request
	local family = Workshop.Families[rng:NextInteger(1, #Workshop.Families)]
	local full = Workshop.random(rng, level) :: any
	local want = {}
	for _, id in rowIds() do
		want[id] = full[id]
	end
	return { Kind = "Exact", Family = family, Want = want }
end

-- 1..3 stars, and how many asked-for rows matched
function Workshop.score(req: Request, look: Look): number
	local l = look :: any
	local asked, hit = 0, 0
	for id, v in req.Want do
		asked += 1
		if l[id] == v then
			hit += 1
		end
	end
	if asked == 0 or hit == asked then
		return 3
	elseif hit * 2 >= asked then
		return 2
	end
	return 1
end

return Workshop
