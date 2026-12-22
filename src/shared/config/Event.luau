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

local Event = {}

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

-- the event's start, in UTC, for the game itself (the board reads Roblox's own): until then its
-- items (config/Cosmetics `event`) don't exist in the game, so nobody can have or wear one early
-- (the user, 2026-12-22: "the item shouldn't appear in the cosmetics list until the event has started")
function Event.live(now: number?): boolean
	local f = Event.Fallback
	if f == nil then
		return false
	end
	return (now or os.time())
		>= os.time({ year = f.year, month = f.month, day = f.day, hour = f.hour, min = 0, sec = 0 })
end

-- how often the board asks Roblox again (seconds)
Event.Refresh = 300

return Event
