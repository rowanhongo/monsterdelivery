--!strict
-- config/Event
--
-- THE NEXT EVENT (the user, 2026-12-22: "I want people getting ready for the next update... next
-- update coming, and then you can like join the event"). The event itself is a Roblox experience
-- event the user makes in Creator Hub (the game > Engagement > Events & Updates): its page on Roblox
-- gets a Notify Me button and Roblox tells everyone who pressed it when it starts.
-- controllers/EventBoard puts it in the lobby: the event's picture, a countdown and NOTIFY ME (the
-- same RSVP, asked in the game: SocialService:PromptRsvpToEventAsync).
--
-- The board reads the event from Roblox (SocialService:GetUpcomingExperienceEventsAsync): its title,
-- start, end and first thumbnail. Nothing here needs changing per event. Until a public event
-- exists it shows `Title` and counts down to `Fallback`; with neither it isn't built.

local RunService = game:GetService("RunService")

local Event = {}

-- its own name in every profile (Events.<Id>: its canes), so the next event starts from nothing
Event.Id = "Krampus2026"

-- shown until the Creator Hub event exists (and in Studio)
Event.Title = "EL SILBÓN & KRAMPUS"
Event.Subtitle = "EVENT COMING SOON"
-- the start to count down to until then, in UTC, and when the event's items unlock (Event.live):
-- the Creator Hub event's own start, Sat 26 Dec 2026 18:00 UTC = 21:00 Nairobi = 13:00 New York
-- (read back from Roblox 2026-12-22; it was 17 here, which would have unlocked the items an hour
-- before the board's countdown ended). KEEP THIS EQUAL TO THE CREATOR HUB START. nil = no board
-- without a real event
Event.Fallback =
	{ year = 2026, month = 12, day = 26, hour = 18 } :: { year: number, month: number, day: number, hour: number }?

-- when it ends, in UTC (the Creator Hub event's own end), and how many days more the canes already
-- earned can be spent (nothing is earned or sold for Robux in them)
Event.Ends = { year = 2027, month = 1, day = 4, hour = 18 }
Event.SpendDays = 3

-- CANDY CANES, the event's money (the user, 2026-12-22: ground out on tours, bought in packs, or
-- skipped by buying an item for Robux). A knife is about 50 hours of tours, a revolver 25, a hat 7
-- (the user's numbers): about 300 canes an hour, worked out by tools/cane_sim.py from the tour's
-- stage times (about 3.3 minutes a tour, the lobby in it). Never multiplied: the Skull Club, the
-- 2x pass and Premium say doubloons.
Event.Canes = {
	played = 8, -- everyone who took part, ghosts too
	won = 6, -- and on the winning side
	each = 6, -- floating about the map among the doubloons each time the lights come on, each guest their own
	daily = 100, -- your first tour finished each day (UTC)
}

-- WHAT IT SELLS (config/Cosmetics' `event` items): a side's knife, revolver, hat. `product`: a developer product for buying it
-- outright, 0 till it's made in Creator Hub (never prompted; the button isn't there)
export type Sold = { kind: string, id: string, canes: number, robux: number, product: number }
-- its two sides, each with half the event's window: three of the items below each, in order
Event.Sides = {
	{ name = "KRAMPUS", colour = "#D8301C" },
	{ name = "EL SILBÓN", colour = "#1D7FC4" },
}
Event.Items = {
	{ kind = "Knife", id = "Krampus", canes = 15000, robux = 799, product = 0 },
	{ kind = "Revolver", id = "Krampus", canes = 7500, robux = 449, product = 0 },
	{ kind = "Hats", id = "Krampus", canes = 2000, robux = 129, product = 0 },
	{ kind = "Knife", id = "Silbon", canes = 15000, robux = 799, product = 0 },
	{ kind = "Revolver", id = "Silbon", canes = 7500, robux = 449, product = 0 },
	{ kind = "Hats", id = "Sombrero", canes = 2000, robux = 129, product = 0 },
} :: { Sold }

-- CANE PACKS for Robux: the bigger, the more a Robux buys (14 up to 20). `product` as above
export type Pack = { id: string, name: string, canes: number, robux: number, product: number }
Event.Packs = {
	{ id = "CaneHandful", name = "HANDFUL", canes = 700, robux = 49, product = 0 },
	{ id = "CaneStocking", name = "STOCKING", canes = 1500, robux = 99, product = 0 },
	{ id = "CaneBasket", name = "BASKET", canes = 3300, robux = 199, product = 0 },
	{ id = "CaneSack", name = "SACK", canes = 9000, robux = 499, product = 0 },
	{ id = "CaneSleigh", name = "SLEIGH", canes = 20000, robux = 999, product = 0 },
} :: { Pack }

-- the cane's picture (an image id): 0 = the drawn sweet that stands in for it (ui/Cane). Its model:
-- the Model "CandyCane" in ReplicatedStorage (built in Studio 2026-12-25, it lives in the place
-- file); without it controllers/Night/coins shows the drawn one
Event.CaneIcon = 0

-- a picture for the board instead of the event's own thumbnail (an image id; 0 = the thumbnail)
Event.Art = 0

-- where it hangs: ON THE GATE (the user, 2026-12-22: "The event board, I'm thinking you put it on
-- the gate, right? I think that makes much more sense"; it stood in the middle of the courtyard
-- before, and on the south wall before that). Bolted across the two piers' fronts, facing the
-- courtyard, high: the countdown's lower edge is above a skeleton's eye line, so the view out
-- through the bars stays open (controllers/GateEyes' eyes in the trees past the gate). No posts or
-- roof on the gate; the NEXT EVENT plate sits on the frame. Blender units round the courtyard's
-- centre (world = Centre + (x, 0, -y)).
Event.Board = {
	mount = "gate", -- "gate": bolted to the piers; anything else: its own stand with posts and a roof
	at = { 0, -38.55 }, -- the board's middle on the floor: just in front of the piers (their fronts at -39)
	normal = { 0, 1 }, -- the way the poster faces (into the courtyard)
	poster = { 16, 9 }, -- studs, 16:9
	bottom = 11, -- the poster's lower edge above the floor (the countdown hangs under it)
	span = 19.4, -- the frame's back, wide enough to sit on both piers (their inner faces 18 apart)
}

-- WHERE THE EVENT IS: "before" it starts; "on"; "spend" (over, but its shop is open for the canes
-- people have: Event.SpendDays); "over". By the server's clock on every screen, never the
-- player's own. In Studio the workspace attribute "EventLive" overrides it: true / false, or one
-- of these four words.
export type Phase = "before" | "on" | "spend" | "over"
local PHASES: { [string]: Phase } = { before = "before", on = "on", spend = "spend", over = "over" }

local function at(t: { year: number, month: number, day: number, hour: number }): number
	return os.time({ year = t.year, month = t.month, day = t.day, hour = t.hour, min = 0, sec = 0 })
end

function Event.phase(now: number?): Phase
	if now == nil and RunService:IsStudio() then
		local o = workspace:GetAttribute("EventLive")
		if type(o) == "boolean" then
			return if o then "on" else "before"
		elseif type(o) == "string" and PHASES[o] then
			return PHASES[o]
		end
	end
	local start = Event.Fallback
	local t = now or workspace:GetServerTimeNow()
	if start == nil or t < at(start) then
		return "before"
	elseif t < at(Event.Ends) then
		return "on"
	elseif t < at(Event.Ends) + Event.SpendDays * 86400 then
		return "spend"
	end
	return "over"
end

-- its shop is open
function Event.open(): boolean
	local p = Event.phase()
	return p == "on" or p == "spend"
end

-- when what's on now ends (the event, then its shop), in unix seconds
function Event.closes(): number
	return at(Event.Ends) + (if Event.phase() == "spend" then Event.SpendDays * 86400 else 0)
end

-- the event's start, in UTC, for the game itself (the board reads Roblox's own): until then its
-- items (config/Cosmetics `event`) don't exist in the game, so nobody can have or wear one early
-- (the user, 2026-12-22: "the item shouldn't appear in the cosmetics list until the event has started")
-- (true for good after: what you got in it stays yours to wear)
function Event.live(now: number?): boolean
	return Event.phase(now) ~= "before"
end

-- how often the board asks Roblox again (seconds)
Event.Refresh = 300

return Event
