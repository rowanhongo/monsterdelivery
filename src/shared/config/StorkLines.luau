--!strict
-- What storks say when you press E to talk to them (2026-11-17, lines from the user).
-- One line per talk, in a shuffled order: no line repeats until every line has been said.

local StorkLines = {}

StorkLines.Worker = {
	"6 7.",
	"Bro is cooked. Absolutely cooked.",
	"No cap, I'm the sigma stork.",
	"That's so skibidi. I don't know what that means either.",
	"Aura +1000. You just walked up to a stork.",
	"Certified lonely stork moment.",
	"Mewing... don't mind me, I'm mewing.",
	"Rizz level: stork. Beak level: maximum.",
	"I used to deliver babies. Now I deliver vibes.",
	"I can stand on one leg for 6 hours. What's YOUR talent?",
	"Why am I a stork? Because 'flamingo' was already taken.",
	"I stood here for an hour waiting for someone to talk to me. Don't leave.",
	"Fun fact: I have no idea what's going on either.",
	"Be honest, is my beak too big, or is it just right?",
	"I'm not saying I'm the best stork, but... yeah, I'm saying it.",
	"Quick, ask me about the meaning of life.",
	"Don't tell the other storks I'm talking to you. They're jealous.",
	"I have a PhD in standing around.",
	"Go touch some grass. Oh wait, we're in the clouds.",
	"Only in Ohio... but also here, apparently.",
	"Lock in. We are LOCKED IN.",
	"That's lowkey a W stork.",
	"Chat, is this real?",
	"I have seen things. Terrible things. Mostly puddles.",
	"Every day I wake up and choose to stand here. Every. Day.",
	"They said I couldn't deliver a pizza. I haven't tried, but they said it.",
	"Oh, it's you again. Fine. What do you want?",
	"I'm not grumpy. I'm just a stork in a world of ducks.",
	"Stop staring. My beak is not a tourist attraction.",
	"Birds aren't real. Wait, that's bad for me.",
	"The pigeons are watching. Don't look. Don't look!",
	"Who's REALLY paying for all these babies?",
	"I lost a staring contest to a rock. It's still going.",
	"Knock knock. Who's there? Stork. Stork who? Stork you gave me a snack yet?",
	"Breaking news: local stork is very handsome. More at 11.",
	"Nah, I'd win.",
	"Is this the Krusty Krab? No? Then why am I here?",
	"Core memory unlocked: talking to a stork.",
	"Bro really walked up to a bird and said hi.",
	"Understandable, have a nice day.",
	"It's giving... stork.",
	"Wait, are YOU the one who's been following ME?",
	"I forgot what I was doing. Standing, probably.",
	"Is that a fish? No. Is that a fish? No. Is that... a shoe?",
	"I think I walked in a circle. On purpose.",
	"You're doing great today. A stork told you.",
	"Hydrate or diedrate. Stork's orders.",
	"Thanks for visiting my base. I mean your base. I mean OUR base.",
	"My feathers are fabulous and I will not be taking questions.",
	"I could have been a flamingo. I chose chaos.",
	"Plot twist: I'm three storks in a trench coat.",
	"What do you call a stork with no beak? Nothing. He doesn't talk to you.",
}

StorkLines.Boss = {
	"Do you even lift? I lift MONSTER BABIES. Daily.",
	"Leg day? Every day is leg day. I stand on one leg for a living.",
	"My biceps have biceps. Those biceps have a delivery route.",
	"Rule one of being boss: never drop the monster baby. Rule two: see rule one.",
	"I am the boss. The boss is me. Any questions? Wrong. No questions.",
	"Do you even lift? I lift this entire flock. Every day.",
	"Respect the beak. The beak signs the paychecks.",
	"I didn't skip leg day. I skipped every other day. Leg day is EVERY day.",
	"You want a promotion? Behold... more deliveries.",
	"I don't wake up at 5 AM. I wake up at 4:59 and wait for 5 so I can win.",
	"You think you're tired? I carried this entire company on my back. It was mostly paperwork.",
	"Winners train. Losers snooze. I train while snoozing. That's called talent.",
	"Teamwork makes the dream work. But I make the team work. Hard.",
	"I once stared at a deadline until it got scared and left.",
	"Stand tall, kid. Shoulders back, beak up. Now you look like you work for me.",
	"Today's goal: be 1% more stork than yesterday. I'm already at 6700%.",
}

-- A shuffled deck per list: every line is said once before any line comes round again, and
-- a fresh deck never starts with the line that ended the last one.
local decks: { [any]: { string } } = {}
local lastSaid: { [any]: string } = {}

function StorkLines.pick(list: { string }): string
	local deck = decks[list]
	if deck == nil or #deck == 0 then
		deck = table.clone(list)
		for i = #deck, 2, -1 do
			local j = math.random(1, i)
			deck[i], deck[j] = deck[j], deck[i]
		end
		-- drawn from the end: keep the previous line away from the top
		if #deck > 1 and deck[#deck] == lastSaid[list] then
			deck[1], deck[#deck] = deck[#deck], deck[1]
		end
		decks[list] = deck
	end
	local line = table.remove(deck) :: string
	lastSaid[list] = line
	return line
end

return StorkLines
