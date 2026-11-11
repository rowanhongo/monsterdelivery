# Shared vs individual delivery after a request round (2026-11-11)

## Evidence (web)
- Lobby death spiral: on-demand matches need a critical mass; when the pool shrinks, queues lengthen, players leave, and the game dies (Concord, Spectre Divide). Mitigations such as guaranteed match timers only delay it. https://ericguan.substack.com/p/revive-dead-games-with-multi-game , https://tech4gamers.com/concord-player-count-matchmaking , https://kotaku.com/highguard-layoffs-dead-game-awards-live-service-2000668192
- Roblox: half-empty servers look dead and discourage joins; launch at 6-15 max (8-12 suggested). Expect 1-4 people per server early on. https://rowatcher.com/news/why-your-roblox-game-dies-at-50-players-not-5-000 . Fill rates of 50-75% reported: https://devforum.roblox.com/t/what-is-the-ideal-server-size-social-slots-to-do-for-my-game/2319127 . No public figures exist for average server size or the share of solo play.
- Dress to Impress Style Showdown: a 10-player, roughly 3-minute themed build-and-vote round. Every player votes; eliminated players become the jury. This is the closest precedent for the request round. https://beebom.com/dress-to-impress-style-showdown-mode-explained/amp/ , https://rowatcher.com/news/dress-to-impress-how-a-teen-developer-s-fashion-game-hit-9-7-billion-visits
- Tower of Hell: one shared course on a round timer. You race "the clock and each other", with no checkpoints. It still works with one player because the clock is the opponent. https://www.pockettactics.com/obby-roblox-games , https://www.pockettactics.com/tower-of-hell/visits
- Grow a Garden: an idle, non-competitive core that works fully solo. Friends drive play, and updates ship weekly. https://newsletter.gamediscover.co/p/what-grow-a-gardens-89-million-ccu , https://rolearn.dev/insights/grow-a-garden-ccu-record-analysis
- Death Stranding: asynchronous social play. Other players' structures and paths appear in your world and earn "likes", so the social layer works with nobody online. https://www.cheatcc.com/articles/how-death-stranding-s-asynchronous-multiplayer-works/ , https://shacknews.com/article/125784/a-big-goal-of-death-stranding-directors-cut-was-improving-the-asynchronous-multiplayer
- Not searched this pass (design knowledge, unverified): Mario Kart time trials (race your ghost), Fall Guys (needs full lobbies and fills them with bots), Adopt Me and Animal Crossing (solo core, visiting is optional).

## Scores (1-10): A = shared race, everyone carries their OWN baby; B = individual delivery
| | A shared race | B individual |
|---|---|---|
| Clarity | 8 | 9 |
| Mastery | 8 (race lines) | 7 |
| Choice | 6 | 8 (pick house/route) |
| Social | 9 | 4 |
| Variety | 7 | 6 |
| Pacing | 8 (one climax) | 6 (round fizzles out) |
| Attachment | 9 (own baby) | 9 |
| Roblox fit | 9 (ToH/DTI pattern) | 7 |
| Kid-safe ethics | 7 (losers exist; reward finishing, not placing) | 9 |
| Works with 1-3 players | 5 alone / 7 with ghosts | 10 |
| **Total** | **76 (78 with ghosts)** | **75** |

Carrying the WINNING baby is a poor choice: it takes away the player's ownership of what they built. Everyone carries their own baby, and the winner's baby gets a crown or glow.

## Recommendation
1. Solo deliveries are always available and remain the main way to progress. The game never waits on other players.
2. Every 8-10 minutes, a request round is announced with a 30 s opt-in. It runs only if 3 or more players opt in. With fewer, it becomes an async round: same prompt, entries go to a cross-server gallery, and votes come in later (DTI meets Death Stranding).
3. Build: 90 s. Vote: 20 s. You cannot vote for your own baby; show 4-6 entries.
4. Delivery: one shared race to one house, everyone carrying their own baby. Use the clock as a second opponent, as Tower of Hell does, plus ghosts of the best solo times when 1-3 players are present.
5. Rewards: every finisher gets the round's prompt sticker or badge. The vote winner gets a copy of their baby in the collection plus a short title, such as "Star Builder". The first finisher gets a small cosmetic trail. No placing below first is shown; others see "Delivered!".
6. Scale with player count: 1-3 players get the async gallery and a ghost race; 4-8 get the live round; servers above 8 shorten the vote with a random sample of entries. Keep max server size around 8-12.
