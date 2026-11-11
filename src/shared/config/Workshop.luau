--!strict
-- config/Workshop  GREYBOX (D74)
--
-- The Baby Workshop (Purble Place "Comfy Cakes" style): a family's request comes in, you build
-- the baby row by row (body, eyes & nose, colour, accessory), then carry it off to deliver.
-- Nothing is random about what you GET: you make exactly the baby you choose.
--
-- Requests come in three kinds (research: reports/notes "Baby workshop loop review"):
--   Exact   every row is asked for            (about half)
--   Partial two rows are asked for, the rest is yours
--   Theme   a mood ("loves the sea"); rows that fit it score, nothing scores below 2 stars
-- Stars 1..3, never a fail: a wrong build still delivers.

local Workshop = {}

export type Look = { Body: string, Face: string, Colour: string, Extra: string }
export type Request = {
	Kind: string, -- "Exact" | "Partial" | "Theme"
	Family: string,
	Want: { [string]: string }, -- row id -> option id (Exact / Partial)
	Theme: string?, -- Theme text
	Likes: { [string]: { string } }?, -- Theme: row id -> options that fit
}

Workshop.Rows = {
	{ Id = "Body", Label = "BODY", Options = { "Round", "Tall", "Boxy", "Bean" } },
	{ Id = "Face", Label = "EYES & NOSE", Options = { "OneEye", "TwoEyes", "ThreeEyes", "Snout" } },
	{
		Id = "Colour",
		Label = "COLOUR",
		Options = { "Teal", "Butter", "Mint", "Sky", "Lilac", "Orange" },
	},
	{ Id = "Extra", Label = "ACCESSORY", Options = { "Bow", "Hat", "Bib", "Dummy" } },
}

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
}

-- no pink, no neon (house rule)
Workshop.Colours = {
	Teal = Color3.fromRGB(43, 179, 163),
	Butter = Color3.fromRGB(255, 212, 92),
	Mint = Color3.fromRGB(108, 203, 95),
	Sky = Color3.fromRGB(90, 169, 255),
	Lilac = Color3.fromRGB(168, 119, 255),
	Orange = Color3.fromRGB(255, 154, 61),
}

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

Workshop.Themes = {
	{
		Text = "a baby who loves the sea",
		Likes = { Colour = { "Sky", "Teal" }, Face = { "Snout" } },
	},
	{
		Text = "a sunny little baby",
		Likes = { Colour = { "Butter", "Orange" }, Extra = { "Hat" } },
	},
	{ Text = "a sleepy baby", Likes = { Body = { "Round", "Bean" }, Extra = { "Dummy" } } },
	{ Text = "a fancy baby", Likes = { Extra = { "Bow", "Hat" }, Colour = { "Lilac" } } },
	{ Text = "a baby who loves the garden", Likes = { Colour = { "Mint" }, Body = { "Bean" } } },
	{ Text = "a spooky baby", Likes = { Face = { "OneEye", "ThreeEyes" }, Colour = { "Lilac" } } },
	{ Text = "a messy eater", Likes = { Extra = { "Bib" }, Body = { "Round", "Boxy" } } },
	{ Text = "a tall, brave baby", Likes = { Body = { "Tall" }, Face = { "TwoEyes" } } },
}

Workshop.KindWeights = { Exact = 50, Partial = 30, Theme = 20 }
-- delivery Tips x this, by stars
Workshop.StarPay = { 1.0, 1.25, 1.5 }
-- the species rarity each kind of request brings (greybox; the collection book replaces this)
Workshop.KindRarity = { Exact = "Rare", Partial = "Common", Theme = "Common" }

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
	for _, r in Workshop.Rows do
		table.insert(ids, r.Id)
	end
	return ids
end

function Workshop.valid(look: any): boolean
	if type(look) ~= "table" then
		return false
	end
	for _, r in Workshop.Rows do
		local v = look[r.Id]
		if type(v) ~= "string" or table.find(r.Options, v) == nil then
			return false
		end
	end
	return true
end

function Workshop.default(): Look
	return { Body = "Round", Face = "TwoEyes", Colour = "Teal", Extra = "Bow" }
end

function Workshop.random(rng: Random): Look
	local look = {}
	for _, r in Workshop.Rows do
		look[r.Id] = r.Options[rng:NextInteger(1, #r.Options)]
	end
	return look :: any
end

-- `force` picks the kind (the first order of a visit is always Exact: it teaches, D77)
function Workshop.request(rng: Random, force: string?): Request
	local total = 0
	for _, w in Workshop.KindWeights do
		total += w
	end
	local roll = rng:NextNumber() * total
	local kind = "Theme"
	for _, k in { "Exact", "Partial", "Theme" } do
		roll -= (Workshop.KindWeights :: any)[k]
		if roll < 0 then
			kind = k
			break
		end
	end
	kind = force or kind
	local family = Workshop.Families[rng:NextInteger(1, #Workshop.Families)]
	if kind == "Theme" then
		local t = Workshop.Themes[rng:NextInteger(1, #Workshop.Themes)]
		return { Kind = kind, Family = family, Want = {}, Theme = t.Text, Likes = t.Likes }
	end
	local full = Workshop.random(rng) :: any
	local want = {}
	if kind == "Exact" then
		want = full
	else
		local ids = rowIds()
		for _ = 1, 2 do
			local id = table.remove(ids, rng:NextInteger(1, #ids)) :: string
			want[id] = full[id]
		end
	end
	return { Kind = kind, Family = family, Want = want }
end

-- 1..3 stars, and how many asked-for rows matched
function Workshop.score(req: Request, look: Look): number
	local l = look :: any
	if req.Kind == "Theme" then
		local hits = 0
		for id, opts in req.Likes or {} do
			if table.find(opts, l[id]) then
				hits += 1
			end
		end
		return if hits >= 2 then 3 else 2
	end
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
