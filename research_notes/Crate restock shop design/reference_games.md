# Restock / shop systems of top Roblox simulators (GAG, Steal a Brainrot, Steal an Egg, Throw Food for Animals)

All figures come from fan guides and wikis and are approximate. None of the developers publish official rates. Several primary pages (the Grow a Garden Fandom wiki and Gamezebo) blocked automated fetches with 402/403 errors, so some GAG numbers below come from search snippets of those pages.

## Restock intervals, items per restock, random quantities

### Takeaway
Grow a Garden (GAG) uses fixed global timers: seeds and gear every 5 minutes, eggs every 30 minutes, cosmetics every 4 hours. Each restock rolls every item on its own appearance chance. Steal a Brainrot has no restock at all: it uses a continuous conveyor that spawns a unit every 2-6 seconds.

### Cited Findings
- GAG seed shop refreshes every 5 minutes, and rarer seeds appear less often — [allthings.how](https://allthings.how/?p=5781); this agrees with [Gamezebo search snippet](https://www.gamezebo.com/walkthroughs/grow-a-garden-stock/).
- GAG Pet Egg shop restocks every 30 minutes, the longest timer in the game. Gear and Seed shops restock every 5 minutes — [Gamezebo eggs (snippet)](https://www.gamezebo.com/walkthroughs/grow-a-garden-pet-eggs/).
- GAG 2: Gear (5 min), Pet Egg (30 min) and Cosmetics (4 hr) timers are reported as carried over from GAG1 and are provisional. The seed shop restocks every 4-5 minutes — [allthings.how GAG2 predictor](https://allthings.how/grow-a-garden-2-stock-predictor-how-restock-timing-works/), [gag2-calculator](https://gag2-calculator.pages.dev/seeds/).
- GAG seed shop shows 6-8 seed slots per 5-minute refresh — [avergames](https://avergames.com/games/grow-a-garden/shop-stock-guide/).
- GAG egg shop holds up to 3 eggs at a time and refreshes every 30 minutes — [Sportskeeda (snippet)](https://www.sportskeeda.com/roblox-news/grow-garden-legendary-egg-guide).
- Each GAG item has its own chance to appear per restock. For example, Beanstalk is about 1 in 3,333 (0.03%) — [Sportskeeda Beanstalk](https://hindi3.sportskeeda.com/roblox-news/how-often-beanstalk-restock-grow-garden).
- GAG has a secondary "Tier 2" friendship stock at Sam's shop that refreshes hourly. Travelling merchants (Honey, Summer Seed) appear in randomised windows — [allthings.how](https://allthings.how/?p=5781).
- A sold-out item shows a grey "NO STOCK" button — [rblxguide seed shop](https://rblxguide.com/games/grow-a-garden/shops/seed-shop).
- Steal a Brainrot (SAB) spawn cadence by map: Classic main floor has 4 belts spawning every 3-5 s; second floor 2 belts every 4-6 s; Forest 3 belts every 3-4 s; Desert 5 belts every 2-4 s — [unofficial SAB wiki mirror](https://steal-a-brainrot-6ak.pages.dev/drop-rates.html). LOW CONFIDENCE: this site lists brainrot names that do not match the real game, such as "Skibidi Brainrot" and "Fanum Tax Brainrot".
- Ride A Pet (a comparable game): a green Restock button refills the Gears and Food stalls for 25 Robux, or the player waits out a free timer — [allthings.how](https://allthings.how/ride-a-pet-on-roblox-how-to-restock-the-shop-stalls/).

### Inferences
- In GAG the quantity per restock appears to be rolled per item. A rare item usually shows up in low quantity, or not at all.
- In GAG the timer is the core retention hook. Players log in at restock times, and third-party "live stock" trackers exist for it ([growagardencalculator](https://www.growagardencalculator.io/stocks), [gagcalculator](https://gagcalculator.app/stocks)). The existence of these trackers suggests stock is identical across servers. This is not confirmed by a cited source.

### Gaps
- Exact per-item quantity ranges per restock for GAG (for example "Carrot 5-25") were not retrievable. The Fandom wiki returned 402.
- Whether GAG stock is global (the same in every server) and whether the purchase cap is per player was not stated in any fetched source.

## Fixed vs variable prices; rarity appearance chances

### Takeaway
Prices are fixed per item type in every game examined. What varies is availability: in GAG, whether a rare item rolls into stock at all; in SAB, which unit rolls onto the belt.

### Cited Findings
- GAG egg prices and shop chances: Common Egg 50,000 (99% chance); Legendary Egg 3,000,000 (9%); Bug Egg 50,000,000 or 300 Robux (3%) — [Sportskeeda (snippet)](https://www.sportskeeda.com/roblox-news/grow-garden-legendary-egg-guide).
- Sources conflict on these chances. Gamezebo gives Common 99.99%, Legendary 9%, Mythical 7% and Bug 3% ([Gamezebo](https://www.gamezebo.com/walkthroughs/grow-a-garden-pet-eggs/)). rblxguide gives Legendary 16% ([rblxguide](https://rblxguide.com/games/grow-a-garden/eggs/legendary-egg)) and Bug 7% ([rblxguide](https://rblxguide.com/games/grow-a-garden/shops/pet-egg-shop)). The chances were likely retuned between updates.
- Legendary Egg also sells for 129 Robux at Raphael's Egg Shop — [search snippet via gamertweak](https://gamertweak.com/legendary-egg-in-grow-a-garden/).
- SAB rarity spawn odds per conveyor spawn (community data): Common 69.9%, Rare 20%, Epic 8%, Legendary 2%, Secret 0.1%. Another 2026 guide that assumes upgrades gives Common 35%, Legendary 6%, Secret 0.5% — [rblxguide SAB spawn rates](https://rblxguide.com/games/steal-a-brainrot/updates/steal-a-brainrot-spawn-rates-2026), [bloxodes](https://bloxodes.com/wiki/steal-a-brainrot/rarities).
- SAB has pity spawns: a Legendary about every 5 minutes and a Mythic about every 15 minutes in public servers. Secrets have no guaranteed timer and can take hours — [allthings.how SAB](https://allthings.how/steal-a-brainrot-brainrots-rarities-and-prices-full-list/), [noleep](https://noleep.com/en/?p=8328). The pages.dev mirror claims there is no pity; it is low confidence.
- SAB admin and event units (for example Kings Coleslaw, Skibidi Toilet) are only obtainable during "admin abuse" sessions or limited events — [allthings.how SAB](https://allthings.how/steal-a-brainrot-brainrots-rarities-and-prices-full-list/).

### Inferences
- The GAG model is a fixed price combined with a probabilistic slot. Scarcity comes from appearance chance, not from price swings.
- The SAB model is a fixed price on a random spawn stream, with pity guarantees on mid-high tiers. It creates "event" moments without timers.

### Gaps
- No source confirmed whether GAG announces rare restocks in chat. Community Discord bots announce them, but no source for that was retrieved.

## Guaranteeing cheap items for new players

### Takeaway
GAG keeps its bottom-tier seeds permanently in stock. SAB's high Common spawn share does the same job. Throw Food for Animals gives the first food free.

### Cited Findings
- Carrot, Strawberry and Blueberry are reportedly always in stock in GAG — [search summary of multiple guides](https://beebom.com/grow-a-garden-seed-shop-guide).
- Common Egg has a 99-99.99% shop chance, so it is effectively guaranteed — [Sportskeeda](https://www.sportskeeda.com/roblox-news/grow-garden-legendary-egg-guide), [Gamezebo](https://www.gamezebo.com/walkthroughs/grow-a-garden-pet-eggs/).
- SAB's cheapest unit, Noobini Pizzanini, costs 25 and earns 1/s, and Commons make up the majority of spawns — [allthings.how SAB](https://allthings.how/steal-a-brainrot-brainrots-rarities-and-prices-full-list/).
- Throw Food for Animals: the first food (Carrot) is free. The other 38 foods are bought in order at a "Buy new food" stall, from Common to Cosmic, topping out at Phantom Lobster for $200Ud. No restock mechanic was found — [bloxodes beginners guide](https://bloxodes.com/articles/throw-food-for-animals-beginners-guide), [nerdschalk tiers](https://nerdschalk.com/throw-food-for-animals-food-list-by-tier/).

### Gaps
- Throw Food for Animals released 2026-09-18 ([rotrends](https://www.rotrends.com/game/10766972131/Throw-Food-For-Animals)). No source describes stock limits, so it appears to be a linear unlock shop rather than a restock shop.

## Price ladder ratios between tiers

### Takeaway
The ladders are roughly geometric. GAG seeds step about 5-8x per early tier. GAG eggs step about 60x and then about 17x. SAB spans 25 to 500B, about 10^10, with roughly 10x per rarity.

### Cited Findings
- GAG seeds: Carrot 10, Strawberry 50, Blueberry 400. rblxguide lists Blueberry at 75, which conflicts — [Gamezebo](https://gamezebo.com/walkthroughs/grow-a-garden-seeds), [rblxguide](https://rblxguide.com/games/grow-a-garden/shops/seed-shop).
- GAG2 is cheaper: Carrot 1, Strawberry 10, Blueberry 25 — [propelrc](https://www.propelrc.com/?p=134345).
- GAG eggs: 50K, then 3M (x60), then 50M (x16.7) — [Sportskeeda](https://www.sportskeeda.com/roblox-news/grow-garden-legendary-egg-guide).
- GAG Evo I seeds: 100K / 250K / 600K / 850K Sheckles versus 99 / 119 / 149 / 179 Robux. The Sheckle price rises 8.5x while the Robux price rises only 1.8x — [allthings.how](https://allthings.how/?p=5781).
- SAB cheapest-to-dearest price per rarity:

  | Rarity | Cheapest | Most expensive |
  |---|---|---|
  | Common | 25 | 1.7K |
  | Rare | 2K | 9.7K |
  | Epic | 10K | 47.5K |
  | Legendary | 35K | 345K |
  | Mythic | 300K | 4.9M |
  | Brainrot God | 5M | 67M |
  | Secret | 50M | 200B |
  | OG | 350B | 500B |

  Income sits at roughly 1/s for every 7-25 of cost at the low end, for example 25 cost for 1/s and 1.7K cost for 14/s — [allthings.how SAB](https://allthings.how/steal-a-brainrot-brainrots-rarities-and-prices-full-list/).
- Steal an Egg: rarity tiers are Common, Uncommon, Rare, Epic, Legendary, Mythic, Cosmic, Secret. Income runs from $1/s (Chicken) to $8M/s (Cerberus). Eggs are stolen in biomes (Forest, Lake, Desert, Jungle, Snow, Volcano, Abyss Ocean, Prehistoric), and higher biomes hold higher tiers — [games.gg](https://games.gg/roblox/guides/steal-an-egg-all-eggs-pets-and-income-rates/). Its treadmill ladder has 10 tiers, with the top three at $2T, $50T and $1 quadrillion — [allthings.how](https://allthings.how/steal-an-egg-how-to-make-money-fast-in-roblox/).
- Throw Food for Animals' price ladder runs from free to $200Ud across 38 foods — [bloxodes](https://bloxodes.com/wiki/throw-food-for-animals/foods).

### Inferences
- Overlapping price bands are deliberate in SAB. The top Common (1.7K) is close to the bottom Rare (2K), so the ladder has no dead zones.

### Gaps
- No source gave Steal an Egg egg prices or a distance-to-price relationship. Eggs appear to be stolen rather than bought, and no conveyor exists in that game; the conveyor results belonged to Build a Zoo.

## Global vs per-player stock, announcements, Robux options

### Takeaway
Robux bypasses exist everywhere: GAG sells items directly for Robux, and Ride A Pet sells a 25 Robux restock. Global versus per-player stock is not documented in any source retrieved.

### Cited Findings
- GAG Bug Egg costs 300 Robux and Legendary Egg 129 Robux as alternatives to cash. Tier 2 seeds cost 768-939 Robux — [Sportskeeda](https://www.sportskeeda.com/roblox-news/grow-garden-legendary-egg-guide), [allthings.how](https://allthings.how/?p=5781).
- Ride A Pet sells a 25 Robux stall refill — [allthings.how](https://allthings.how/ride-a-pet-on-roblox-how-to-restock-the-shop-stalls/).
- SAB uses a different random seed per server, so each server's conveyor differs — [pages.dev mirror, low confidence](https://steal-a-brainrot-6ak.pages.dev/drop-rates.html).
- Steal an Egg sells Robux speed packs from 35 Robux (+150K speed) to 1,199 Robux (+1B speed) — [allthings.how gamepasses](https://allthings.how/steal-an-egg-how-to-get-gamepasses-in-roblox/).

### Inferences
- Live-stock tracker sites for GAG imply that a restock's contents are the same for all players at the same time. Treat this as likely but unverified.

### Gaps
- No retrieved source confirmed whether GAG has a paid "restock now" button or in-game server-wide rare-stock announcements. The DevForum was not searched.
