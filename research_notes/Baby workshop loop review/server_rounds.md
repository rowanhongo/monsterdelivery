# Server-wide request rounds: what Dress to Impress shows (research 2026-11-11)

## DTI loop (verified to the extent sources agree)
- Intermission in the lobby; the theme is revealed near the end of the countdown. Dressing takes 6 min (5 on Casual). The runway runs in join order, and players vote 1-5 stars during it. The top 3 go on a podium and everyone gets Cash. https://rblxguide.com/games/dress-to-impress/updates/beginners-guide
- Servers hold 13 (standard), 7 (Style Showdown) and 17 (Freeplay). Freeplay has no theme, timer or voting, and it is the solo/idle fallback. No minimum player count is documented.
- Themes are random. Theme voting was added back as a vote every 4 rounds in Aug 2025, and guides report it removed on 9 May 2026 (unverified). https://timesaver.gg/blog/dress-to-impress-themes , https://rblxguide.com/games/dress-to-impress/updates/themes-guide
- Custom themes: a "Theme Prop" (75 Robux, or earned through the Baddie Pass) picks or types the next theme. There is a "Report Custom Theme" button. In short, DTI sells paid player-written prompts. https://allthings.how/?p=317698
- Anti-abuse: penalties for unfair voting now apply only in Master servers. Players complain about friend blocs voting for each other and about tactical 1-star voting. https://varsity.co.uk/fashion/28397 , https://bcomber.org/arts-and-entertainment/2024/09/30/dress-to-impress-a-good-thing-gone-wrong
- Between rounds there are daily tasks and a login streak. Event quests sat alongside the 5-min intermission. https://devforum.roblox.com/t/behind-the-games-midnight-racing-tokyo-dress-to-impress-and-michael’s-zombies/3131289
- Speed Draw uses a "fair voting" fix where everyone starts at 1 star, and grew from 8 to 12 players. https://www.roblox.com/games/7074772062

## Policy: player-written text
- You must filter any displayed text you don't control with TextService:FilterStringAsync. Use GetNonChatStringForBroadcastAsync for server-wide text. The author must be in the server. https://create.roblox.com/docs/ui/text-filtering
- Selling free-text prompts to kids adds risk: filter bypasses, PII, and moderation on a paid product. Recommendation: let buyers choose from a curated request list (family + trait chips), never free text.

## Recommendations for Monster Delivery
- Fixed timed rounds: lobby 15s, build 45s, vote 20s, delivery 75s, results 10s, about 2.75 min in total. A cycle under 3 min beats DTI's slow 6-min one and suits kids. A rolling round that starts immediately beats a fixed "every 5 min" slot.
- Few players: start with 1 player. NPC monster parents score on how well the baby matches the request, which also gives a solo score. Mix bot judges into the vote below 4 players.
- Voting: no self-vote. Hide names until results and show everyone the same random order. Weight the result 50/50 between the parent's match score and player votes so friend blocs matter less. Votes are hearts, not 1 star, so there is no way to punish.
- AFK: anyone who builds nothing doesn't get displayed. A soft kick back to the lobby after 2 idle rounds.
- Between rounds: let players practise freely on their own station, add sticker/collection goals, and give daily requests.
- Paid influence: if you sell anything, sell a cosmetic "request card" from a curated list with a per-server cooldown. Give no gameplay edge.

## Scores (server-wide request round)
| Criterion | Score | Why |
|---|---|---|
| Clarity | 8 | One request, four rows |
| Mastery | 5 | Shallow; the request-match score helps |
| Choice/creativity | 7 | Limited by four rows |
| Social | 9 | Shared prompt plus voting |
| Variety | 6 | Needs a large request/trait pool |
| Pacing | 8 | If under 3 min; DTI's 6 min is the cautionary tale |
| Attachment | 6 | Keeping the baby or adding it to a collection would raise this |
| Roblox fit | 9 | A proven genre (DTI, Speed Draw, Fashion Famous) |
| Kid-safe ethics | 7 | 9 with curated prompts and no 1-star votes; 4 if it sells free text |
