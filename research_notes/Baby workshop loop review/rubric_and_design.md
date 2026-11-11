# Baby Workshop Loop Review: Rubric and Design Notes

Written from established literature (not a fresh web crawl). Sources are listed at the end.

## Proposed loop
Request appears at home base -> build the baby at a Comfy-Cakes-style station (body / eyes+nose / colour / row 4) -> deliver it on foot through an obby route to the family's house -> delivered babies visit your base and wander there (social flex) -> rarer requests unlock (no gambling).

## Task 1: Rubric (each criterion scored 1-10)

| # | Criterion | Definition | What 10 looks like | What 4 looks like | Basis |
|---|---|---|---|---|---|
| 1 | Core-loop clarity | A new player can say what they do, why, and what it earns them within one loop | One read: request, build, deliver, reward, and each step feeds the next | Steps feel disconnected; the reward does not feed the next action | Core-loop writing (Deconstructor of Fun; Game Developer "core loop" articles) |
| 2 | Competence and mastery | Skill can grow, it gets measured, and players feel it | Speed, accuracy and route skill all give better results; fair feedback on every run | It works the same whether you are good or bad; no mastery signal | SDT/PENS competence (Rigby & Ryan 2011; Ryan, Rigby & Przybylski 2006) |
| 3 | Autonomy and expression | Meaningful choice and self-expression | Players choose which requests, which route, and how they style babies and base | It is fully on rails; the only choice is "go" | PENS autonomy; Quantic Foundry Creativity (Design) |
| 4 | Relatedness and social | Other players matter | Collections are seen, compared, gifted, and co-op deliveries exist | The game is solo in a shared server | PENS relatedness; Quantic Foundry Social/Community |
| 5 | Variety and replay | New situations keep arriving over hours | New combinations, routes, modifiers and events keep coming | The same loop is repeated with bigger numbers | MDA aesthetics "Discovery/Challenge" (Hunicke, LeBlanc, Zubek 2004) |
| 6 | Pacing and rhythm | The phases alternate between tension and calm, with good lengths | Calm build (20-40 s) then active delivery (60-120 s) then a payoff beat | One phase drags, or the phases feel the same | MDA dynamics; Schell, *Art of Game Design* (interest curves) |
| 7 | Onboarding and accessibility | Players learn by playing and the audience can manage it | A 7-year-old succeeds in the first minute without reading | Text tutorials, early failure walls | Roblox Creator Docs onboarding guidance; Nintendo-style teach-by-play |
| 8 | Progression and goals | Short, mid and long goals stack up | Next request, a new unlock in about 10 min, a collection to finish | Only one horizon, or goals you cannot see | Quantic Foundry Completion; Lazzaro / reward-schedule writing |

## Task 2: Scores

| Criterion | Score | Reasoning |
|---|---|---|
| Core-loop clarity | 8 | Request, build, deliver, collect is easy to read. Risk: the rewards for building and for delivering are separate. |
| Mastery | 5 | The Comfy Cakes match is a memory/match check with no skill ceiling. Mastery lives only in the obby. |
| Autonomy | 5 | Matching an order exactly removes all expression, and the audience loves expression. |
| Social | 7 | Visiting babies is a strong flex (like Adopt Me pets), but there is no co-op or gifting. |
| Variety | 5 | A fixed set of rows gets solved fast. Delivery routes repeat. |
| Pacing | 7 | Calm build then active obby is a good contrast. Risk: long obby failures punish a 7-year-old. |
| Onboarding | 8 | Button rows are tap-friendly and readable without text (icons). |
| Progression | 6 | Unlocked rare requests and the collection work, but the mid-term goal needs filling in. |
| **Average** | **6.4** | Solid base; weak in mastery, expression and long-run variety. |

## Comparables
- **Purble Place, Comfy Cakes**: an order is shown and you match it on a conveyor. Worked because it was instantly readable and the speed rose. Repetitive because it was pure matching, had no expression, and ended at maximum speed.
- **Papa's series (Flipline)**: split stations, partial-credit grading per station, customers who unlock, holidays/seasonal ingredients, and decorating your shop. Fixed repetition with constant small unlocks and seasonal swaps. Still grindy mid-game.
- **Good Pizza, Great Pizza**: vague requests ("make it look like a smile") turn matching into interpretation, plus story customers. Repetition was eased by personality and dialogue.
- **Cooking Mama**: gesture minigames per step with medal grading. Tactile and cute, but each recipe lost its novelty fast and replay depended on medals only.

Lesson: graded partial success + recurring characters + seasonal content + a creative slot is what kept these going.

## Risks and fixes
1. **The build is a solved memory task (mastery/variety).** Fix: grade it with stars (as Papa's does), make it a timed "rush" only optionally, and add vague requests such as "a baby that likes the sea" with several right answers (as Good Pizza does).
2. **Exact matching kills expression.** Fix: requests pin 2-3 rows and leave the rest free ("any colour!"). Families react to your free choices. Free picks are what show up in the visiting collection.
3. **Delivery fatigue and failure frustration.** Fix: several routes per family with a branch choice, checkpoints, and baby "mood" or wobble instead of a hard fail (a less happy baby gives fewer stars, never a lost run). Rotate modifiers (rain, night, umbrellas).
4. **Collection stalls.** Fix: recurring families with storylines, seasonal request sets, and co-op big-baby deliveries (two carriers) for relatedness.
5. **Two disconnected rewards.** Fix: one combined star score (build accuracy x delivery care). That score unlocks requests.

## 4th row options
- **Accessories (hats, bows, pacifiers, bibs)**: the best pick. They are the most visible on a wandering baby, so they drive the social flex, and they are easy to make content for.
- Patterns (spots, stripes, sparkles): cheap combinatorial variety.
- Personality/sound (giggle, sleepy, grumpy): this changes how the baby acts on the delivery (a grumpy baby wobbles more), so the build connects to gameplay.
- Wrapping/blanket/basket: on-theme for storks and visible during the carry.

**Recommendation:** make row 4 = accessory. Later, add a small "personality" pick that changes the delivery handling. That ties the two halves of the loop together.

## Sources
- Hunicke, LeBlanc, Zubek (2004). "MDA: A Formal Approach to Game Design and Game Research." AAAI Workshop on Challenges in Game AI.
- Ryan, Rigby, Przybylski (2006). "The Motivational Pull of Video Games: A Self-Determination Theory Approach." *Motivation and Emotion* 30.
- Rigby & Ryan (2011). *Glued to Games*. Praeger. (PENS: competence, autonomy, relatedness, intuitive controls)
- Quantic Foundry, Gamer Motivation Model (Yee): Action, Social, Mastery, Achievement, Immersion, Creativity.
- Schell, J. *The Art of Game Design: A Book of Lenses* (interest curves, lens of the toy).
- Deconstructor of Fun blog/podcast: core loop, meta loop and session design analyses.
- Game Developer (formerly Gamasutra): core-loop design articles; GDC talks on Papa's/Flipline-style time-management design.
- Roblox Creator Hub: onboarding and engagement design documentation.
