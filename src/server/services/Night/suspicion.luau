--!strict
-- Night/suspicion  (server)  Skullduggery
--
-- WHAT EACH BOT THINKS OF EVERYONE, built up through the tour out of what a guest could know
-- (config/Night.BotVotes has the numbers and the user's words):
--   * who stood near the bones as the lights came back on, more the nearer
--   * who was in a safe when someone was killed: it wasn't them
--   * a glimpse of the knife, now and then, by a bot right beside a kill
--   * who talked everyone into shooting an innocent
-- Each bot takes in only some of it, so they don't vote as one; and it adds up, so the second and
-- third votes are better than the first. The murderer's own bot thinks the same way of the others.
-- Only ids and places in here: nothing in it knows who the murderer is but the glimpse.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local V = require(ReplicatedStorage.Shared.config.Night).BotVotes

local Suspicion = {}

export type Seen = { id: string, at: Vector3, safe: boolean }
type Thought = { score: number, why: string, most: number }

local rng = Random.new()
local minds: { [string]: { [string]: Thought } } = {} -- whose, of whom
local bones: { Vector3 } = {} -- this dark's

local function think(me: string, of: string, much: number, why: string)
	local mind = minds[me] or {}
	minds[me] = mind
	-- (a hair's difference each, so equal suspects split the bots instead of all going one way)
	local t = mind[of] or { score = rng:NextNumber() * 0.4, why = "hunch", most = 0 }
	mind[of] = t
	t.score += much
	if much > t.most then
		t.most, t.why = much, why
	end
end

function Suspicion.reset()
	table.clear(minds)
	table.clear(bones)
end

-- someone was killed `at`; `others`: everyone else living
function Suspicion.kill(at: Vector3, by: string, others: { Seen })
	table.insert(bones, at)
	for _, me in others do
		for _, q in others do
			if q ~= me and q.safe and rng:NextNumber() < V.notice then
				think(me.id, q.id, V.safe, "safe")
			end
		end
		if
			not me.safe
			and (me.at - at).Magnitude <= V.glimpse.studs
			and rng:NextNumber() < V.glimpse.chance
		then
			think(me.id, by, V.glimpse.weight, "saw")
		end
	end
end

-- the lights are back: who's near the bones
function Suspicion.lightsOn(everyone: { Seen })
	-- (some darks nobody gets a good look, or the one by the bones would be shot every first vote)
	local notice = if rng:NextNumber() < V.look then V.notice else V.glance
	for _, q in everyone do
		local d = math.huge
		for _, at in bones do
			d = math.min(d, (q.at - at).Magnitude)
		end
		for _, step in V.near do
			if d <= step[1] then
				for _, me in everyone do
					if me ~= q and rng:NextNumber() < notice then
						think(me.id, q.id, step[2], "body")
					end
				end
				break
			end
		end
	end
	table.clear(bones)
end

-- `by` had an innocent shot
function Suspicion.wrong(by: string)
	for me in minds do
		if me ~= by then
			think(me, by, V.wrong, "lied")
		end
	end
end

-- who `me` would shoot out of `list`, and why; nil: not sure enough of anyone
function Suspicion.pick(
	me: string,
	list: { string },
	accused: { by: string, human: boolean, who: string }?
): (string?, string?)
	local mind = minds[me] or {}
	local follows = false
	if accused and rng:NextNumber() < V.trust.follow then
		-- (not if they think it's the accuser, or know better about the accused)
		local by, who = mind[accused.by], mind[accused.who]
		follows = not (by and by.score >= V.near[1][2]) and not (who and who.score < 0)
	end
	local best, most, why = nil, V.enough, nil
	for _, id in list do
		local t = mind[id]
		local score, reason = if t then t.score else 0, if t then t.why else "hunch"
		if accused and follows and id == accused.who then
			score += if accused.human then V.trust.player else V.trust.bot
			reason = "accused"
		end
		if score >= most then
			best, most, why = id, score, reason
		end
	end
	return best, why
end

return Suspicion
