# Portal Run Design: making "going in" intriguing and replayable

One-pass research from known design of the cited games (no live web fetch this pass; verify specifics before quoting externally). Audience: young, casual, many girls, cozy, mobile-first, co-op, no PvP stealing.

## 1. What the references teach

**Lethal Company (Zeekerss, 2023).** Loop: a fixed quota due in 3 days; each day you pick a moon, scavenge scrap inside a procedurally assembled facility, carry it back before the ship leaves at midnight, sell at the Company. Why it works:
- The quota is an external, escalating goal that makes every run matter, and the deadline creates a natural "one more run" rhythm.
- Moons give macro variety (weather, risk tier, loot value); interiors are tile-assembled so layout knowledge never fully solves a run.
- Scrap is physical: you carry it, it weighs you down, hands are limited. The trip back is half the drama.
- Tension comes from the clock (day ends), uncertainty (what's around the corner), and shared vulnerability (friends' voices, comedy of failure).
- Cozy translation: keep the quota, clock, physical carrying, layout variety and co-op comedy. Remove death/gore; failure = "the portal blew you home, basket dropped back where you found it", not losing progress. Replace monsters-that-kill with mischief (things that knock baskets loose, steal hats, sneeze you backward).

**Deep Rock Galactic.** Mission = biome + objective + modifier ("Low Oxygen", "Gold Rush"), shown on a mission board before choosing. Procedural caves; the extraction call ("drop pod in 5 minutes, run!") is the peak moment every time. Lesson: show a board of portal "destinations" with readable tags; end every run with a fun timed dash home.

**PEAK (2025).** Co-op climbing; the mountain changes daily, everyone sees the same daily layout. Physical, floppy co-op (help pull friends up), stamina. Lesson: a daily shared world creates talk ("did you find today's sky island?"), and friendly physical help between players is the co-op glue.

**R.E.P.O. (2025).** Physics-carrying valuables that break if you bump them; quota per level; carrying heavy items together. Lesson: carefully carrying a fragile thing as a team is inherently funny and tense without violence. A basket that wobbles if you fly too fast is our version.

**Grounded.** Familiar place made strange by scale; biomes gated by tools. Lesson: the monster world should feel like a known kind of place (a garden, a bedroom, a candy forest) at a whimsical scale.

**Pikmin (esp. Pikmin 2/4).** Day limit with sunset return, collecting creatures/treasures with descriptive names and journal entries, caves as procedural sublevels. Lesson: a collection journal with a cute description per baby is a massive replay driver; sunset return is a gentle, non-scary deadline.

**Animal Crossing mystery islands (Nook Miles Ticket).** Random island type with rare variants (bamboo island, fruit island, rare villager to recruit). Lesson: random "what will this one be" reveal on arrival, with known rare island types players chase and share.

**Roblox: Steal an Egg / Grow a Garden.** Biomes by distance (further = rarer); timed global events and weather (e.g. Grow a Garden's rain/thunder/blood moon mutations) that make everyone log in at once. Lesson: distance-ring rarity and server-wide weather events that create rare variants. (We drop the stealing.)

**Roblox: Doors / Pressure.** Room-by-room procedural sequences with named room types, rare special rooms, entity "tells" with learnable counters. Lesson: authored chunks shuffled per run; hazards announce themselves (sound/light) and have a clear dodge, which kids learn and master.

**Roblox: Dandy's World.** Most relevant. Kid-friendly, cute toon art, floor-by-floor; each floor you complete machines while Twisteds roam; collect ichor/currency; an elevator between floors; a large cast of collectible characters with personalities and gacha-ish unlocks; very popular with young and female players. Lesson: cute characters + a light "get the job done then reach the exit" floor loop + collection/cast attachment is proven for exactly this audience. Keep threats soft (they chase, you hide) and emphasize the cast.

**Roblox: Regretevator.** An elevator that opens onto a random silly floor each stop; tons of memorable characters; humor over horror; community lore. Lesson: "the door opens and you don't know which world" is the hook; personality-driven NPCs are what kids talk about.

**Where's Waldo / Hidden Folks.** Finding a specific described thing in a busy scene is satisfying when clues are visual, partial and progressively revealed, and the scene is alive with funny reactions when tapped. Lesson: description cards, decoys that are close-but-wrong, and joyful tap reactions.

## 2. Design ideas, ranked by fit

1. **Description-card hunting with near-miss decoys** (Where's Waldo, Hidden Folks, Lethal Company scrap). Each order is a card: "one eye, purple, sleepy, likes moss". Each portal world has 15-30 baskets; only some match. Decoys share 2 of 3 traits. Peeking into a basket shows the baby (a cute reaction); wrong babies giggle and wave. Core of the whole fetch; fits kids, mobile (tap to peek), co-op (split up and call out).

2. **Portal board of destinations with readable tags** (Deep Rock mission board, Lethal Company moons, Nook Miles Tickets). At the Stork Nest, 3 portals glow each round: "Mushroom Marsh - Rainy - Lots of babies", "Candy Cliffs - Windy - Rare chance". Players vote or the party leader picks. Choice + variety without complexity.

3. **Worlds assembled from authored chunks, reshuffled every restock** (Doors, Lethal Company interiors, Pikmin caves). 6-8 themes, each with ~10 hand-made chunks (nest tree, cloud lagoon, sleepy cave) stitched per visit. Layout knowledge helps but never solves it. Keeps build cost bounded.

4. **Sunset portal timer with a gentle "fly home!" finale** (Pikmin sunset, Deep Rock extraction, Lethal Company ship leaving). Portal shrinks over ~4-6 minutes; at 60s music swells and a glowing trail points home. Missing it = puffed home safely, unclaimed baskets lost (no other penalty). Creates urgency without fear.

5. **Physical, wobbly baskets carried by flight** (R.E.P.O., Lethal Company carrying). Max 1-2 baskets per stork; flying fast/bumping makes the baby wake and cry, slowing you; two storks can carry a big basket together for a bonus. Cozy tension and co-op.

6. **Collection journal ("Babybook") with rare variants** (Pikmin piglopedia, Animal Crossing critterpedia, Grow a Garden mutations). Every delivered baby type gets a page; variants (sparkly, rainbow, tiny, sleepy-hat) are rare. Completion stickers and Boss Stork stamps. Long-term replay and bragging.

7. **Weather and world events that change what spawns** (Grow a Garden weather, Lethal Company moon weather, Steal an Egg biomes). Rain = puddle babies appear; Starfall night = glitter variants; server-wide "Baby Boom" event announced in advance. Gives reasons to log in at specific times.

8. **Friendly mischief hazards with clear tells** (Doors/Pressure entity tells, Dandy's World soft chases). Crows that grab shiny things (caw first, shoo by tapping), gusts that push you (leaves swirl first), sneezing clouds, a sleepy giant monster parent you must tiptoe past (snoring cue). Never damage; only delay or drop a basket.

9. **Clue helpers that reward exploring** (Hidden Folks hints, Pikmin radar). Monster-world NPCs give partial hints ("the one-eyed baby likes high places"); a sniffing companion chick points briefly once per run; finding a clue fruit reveals one trait. Keeps young players from getting stuck.

10. **Distance rings of rarity inside a world** (Steal an Egg biomes by distance, AC rare islands). Near the portal = common babies; far edge = rare ones, but the timer makes going far a real choice.

11. **Rare special portals** (Regretevator random floors, AC rare islands, Doors rare rooms). ~1 in 20 restocks a golden portal opens: a themed world (Birthday Planet, Moon Nursery) with unique babies and a cosmetic reward. Shareable moments.

12. **Party roles that are optional and cute** (Deep Rock classes, Dandy's World character stats). Scout stork (faster), Carrier stork (2 baskets), Finder stork (longer peek range). Pure flavour for solos; adds co-op texture.

## 3. Recommended portal-run structure

1. **Nest briefing (20-30s).** Boss Stork hands each party a quota sheet of 3-5 description cards; quota grows each "week" of 3 days. Portal board shows 3 destinations with tags.
2. **Choose and fly in.** Party picks a portal; swoopy transition; arrival reveal of the theme, weather and any event banner.
3. **Explore and hunt (3-5 min).** Chunk-built world, rarity rings outward, baskets to peek, decoys, clue NPCs, friendly hazards. Call-outs/pings for co-op.
4. **Carry back.** Wobbly baskets, carry limits, optional team-carry for big babies.
5. **Sunset finale (last 60s).** Portal shrinks, music lifts, home trail; dive through.
6. **Hand-off to the human-world obby.** Babies sit on the delivery dock; the on-foot delivery leg follows.
7. **Results.** Quota progress, new Babybook pages, rare-variant fanfare, next restock teaser (tomorrow's weather/event).

Failure is always soft: you keep what you brought; missed babies return to the board. The quota is a cheerful goal, not a game-over.
