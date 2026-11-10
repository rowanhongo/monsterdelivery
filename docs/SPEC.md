# Monster Delivery — Spec

Solo developer using Claude, 7-day build. Every number here lives in `src/shared/config/`;
when this file and config disagree, fix one of them in the same change and record why in
`DECISIONS.md`.

**Description:** Hatch baby monsters in your incubator, deliver them across dangerous islands
to their giant monster parents, dodge the Totally Unevil Neighbour Gang (TUNG), and fill your
Baby Book.

## Servers and social

- 12-player servers, 12 stations (one per player).
- Parties: you + up to 3 friends. If the party does not fit in a server, group-teleport.
- Gifting: yes. Trading: no. Ads: none.

## Core loop

Cocoon Shop → incubator → press **E** to hatch → crib → pick up baby → Route Board → route →
grade stamp + Tips → teleport back to your station.

**Tips** is the only currency.

## Cocoon Shop and cocoons

- Restocks every 5 minutes on the UTC clock, the same stock in every server. 6 cocoons per
  restock. Cocoons are tagged by island.
- A player can only buy cocoons for islands they have unlocked. The server enforces it; the UI
  greys the others out.

| Rarity | Tips price | Robux | Warm time | Restock odds | Species Tips range |
|---|---|---|---|---|---|
| Common | 50 | – | 60 s | 60% | 60–150 |
| Rare | 400 | – | 3 min | 28% | 500–1,200 |
| Epic | 3,000 | – | 20 min | 10% | 4,000–9,000 |
| Legendary | 25,000 | – | 45 min | 2% | 30,000–70,000 |
| Mythic | 150,000 | 999 | 2 h | 1 in 100 restocks | 200k–450k |
| Cosmic | 1,000,000 | 1,499 | 4 h | 1 in 500 restocks | 1M–2.5M |
| Secret | – | – | 8 h | lost cocoons only | 5M+ |

- **Shiny** 5% (×2 Tips) and **Golden** 1% (×5 Tips), rolled at hatch time.
- **Speed-ups** finish any cocoon instantly: 2 free per UTC day, extra ones 39 Robux.

## Station upgrades

- **Incubators:** free, 150, 10k, 500k, 10M, 100M Tips; then one at rebirth 4, one at
  rebirth 8; the +2 Incubators pass adds two.
- **Crib:** starts at 4. Slot 5 = 200 Tips, then ×2.5 each slot up to 20 (~170M per the
  summary; the exact ×2.5 curve gives 186.3M — see DECISIONS open questions). The +4 Crib
  pass adds 4 to the current count.

## Islands and houses

- Sweet Town (free) → island 2 (Sweet Town Big Delivery + 500k Tips) → island 3 (island 2 Big
  Delivery + 2.5M), then ×5 per further island.
- Themes: Sweet Town is candy and dessert plushies. Islands 2 and 3 are tentatively Jungle
  and Egypt and will be decided later. Monsters must not feel gendered: any kid can play.
- 15 houses per island. Houses are destinations, not species: any baby from the island can
  go to any house, so you never know which rarity a house run will carry. Delivering to 10
  different houses unlocks the island's **Big Delivery**.
- 39 species per island: 12 Common, 9 Rare, 9 Epic, 6 Legendary, 1 Mythic, 1 Cosmic,
  1 Secret. Mythic, Cosmic and Secret babies drop **auras** (ported from Anime Nexus later).
- Tutorial: the first hatch is always **Minto** (Common), and the second cocoon is a Rare.
- Each house has **Walking A**, **Walking B**, and **Secret** (unlocks after finishing both
  Walking routes at any grade).

## Routes

- Seeded procedural: `seed = islandId*10000 + house*10 + routeIndex` (1 A, 2 B, 3 Secret,
  4 Team, 9 Big Delivery).
- A safe lane at least every 3 hazard lanes (checkpoints). Deterministic obstacle schedules.
  Solvability check. **T = fastest traversal × 1.15.**
- Crossy Road-style lanes: Town cars, River logs, Lava rocks, spring pads, hurdles.
- Player-controlled walk + jump, walk speed 18, no stamina. Hit or fall = 2 s dizzy and back
  to the lane start.
- Lengths: Walking 60–75 s, Secret 75–90 s, Big Delivery ~120 s.
- Vehicles come later.

## Route abilities (D49, not built)

Each route grants one ability for the run (route 1 Time Stop, route 2 Extra Life, ...). Jobs
later unlock bringing any owned ability to any route; two abilities in one run costs 15 Robux.

## TUNG

- Ambush on 50% of Walking runs, always on Secret, 2 on Big Delivery, never in Team.
- **BURP** button, 1.5 s window. Miss = a barricade, broken with 5 burps.

## Grades and Tips

| Grade | Rule | Multiplier |
|---|---|---|
| S+ | beat your own S time with no assist boosts | ×4 |
| S | ≤ 1.1 T | ×3 |
| A | ≤ 1.25 T | ×2 |
| B | ≤ 1.5 T | ×1.5 |
| C | ≤ 2 T | ×1.2 |
| D | anything slower | ×1 |

**Tips** = species Tips × grade × variant × (1 + 0.05 × rebirths) × 2× pass × subscription
1.4 × Golden Bottle 3 + TUNG bonus; then ×2 for 19 Robux (Double Tips on this delivery).

- First S on each Secret route = a Legendary cocoon, once.
- First S+ on each Secret route = one 5% roll for a Shiny Legendary cocoon, once per Secret
  route. Walking routes get no roll.
- Lost cocoons: 3% per Secret run (12% with Cocoon Magnet) → a Secret cocoon.
- The board shows S count, S+ count, Days Worked, rebirth stars. Assisted runs count for S,
  not S+.

## In-run boosts (Robux)

| Boost | Robux | Kind | Effect |
|---|---|---|---|
| Golden Bottle | 49 | reward | ×3 Tips |
| Lucky Bubble | 39 | reward | 5% Shiny at the door |
| Cocoon Magnet | 79 | reward | lost cocoon chance 12% |
| Delivery Copter | 25 | assist | skip 4 lanes |
| TUNG Repellent | 39 | assist | no TUNG |
| Dizzy Shield | 29 | assist | ignore the next 2 hits |

## Jobs and gear

1 job slot (+2 with the pass), bought with Tips. Level 2 at 10 deliveries, level 3 at 40.

| Job | Cost | Effect | Gear (tier 1 / tier 2, rebirth 3) |
|---|---|---|---|
| Runner | 1,000 | +5% / +12% speed | Speed Boots 500 / Rocket Shoes 5,000 |
| Bodyguard | 5,000 | burp window +0.3 / +0.6 s | Burp Booster 800 / Mega Burp 8,000 |
| Cocoon Hunter | 25,000 | lost cocoon +1% / +3% | Cocoon Radar 2,000 / Lucky Map 20,000 |
| Lucky Charmer | 100,000 | Shiny +0.5% / +1% | Lucky Rattle 5,000 / Golden Rattle 50,000 |

Gear is single-use, carry 2, and only works with its job.

## Rebirth

100k Tips, then ×4.5 each. Resets Tips only. +5% speed and +5% Tips each. Rebirth 3 unlocks
tier-2 gear; rebirth 4 unlocks incubator 7. Rebirths 1–4 at launch. Never sold.
Every rebirth also grows your pod and gives it a new look (D46).

## Baby Book and patches

- 39 slots per island (one per species) × Normal / Shiny / Golden, plus Twins. Page rewards 50k / 500k / 5M
  Tips + patches.
- 15 launch patches: First Delivery, Town Courier, River Courier, Lava Courier, Special Agent
  Ozo (100 TUNG), Burp Master (500), S Collector (25 S), S+ Legend (25 S+), Shiny Hunter,
  Golden Touch, Secret Keeper, Twins, Reborn, Week Worker (7 days), Month Worker (30 days).
  Plus Founding Courier, Wacky, Club.
- The first delivery of each species earns a patch shaped like that monster. Special
  patches (Mythic, Cosmic, Secret, events) get extra-cool designs.
- 3 patches shown, 4 for subscribers.

## Days Worked and the Locker

- Days Worked = distinct UTC days logged in (server clock).
- The Locker is a **30-day calendar**. The UI shows all 30 rewards as Day 1–30. Each new
  UTC day the player logs in unlocks the next day's reward, which waits in the locker until
  collected. A missed day pauses the calendar and never resets it. After Day 30 it loops
  back to Day 1.
- Rewards run small to big. The big days are Day 7 Epic cocoon, Day 14 Legendary cocoon, Day 21
  Mythic cocoon, and Day 30 Cosmic cocoon plus the locker patch. The other days use the rest of
  the reward set: Tips 100 / 250 / 500 / 1k (twice) / 2.5k / 5k / 10k / 25k; Common ×1 / ×2 /
  ×3; Rare ×1 / ×2; 1 or 2 free speed-ups; Speed Boots + Burp Booster; Lucky Rattle; Golden
  Bottle; TUNG Repellent; Delivery Copter; Lucky Hatch; 2× Tips 15 / 30 min; 2× Warm 30 min;
  Mystery Parcel. The exact order is in `config/LockerRewards.luau`.
- A player restricted from paid random items gets Tips instead on the Mystery Parcel day
  (placeholder amount).

## Team Missions (2–4 players)

- The Team Cocoon warms in 30 s and hatches Twins (Common–Epic).
- The cradle moves by the average of everyone's input; jumps need everyone within 0.5 s.
- Speed 0.8 / 0.9 / 1.0× for 2 / 3 / 4 players. Countdown = 1.5 × the Team route's T.
- Success = Twins Tips × (1 + 0.1 per teammate) + a Twins Baby Book entry. Retry is free.

## Monetization

- **Delivery Club** subscription, 115 Robux/month: +40% Tips, 4th patch slot, daily bonus cocoon,
  1 free Golden Bottle per day, Club patch, chat tag.
- **Passes:** 2× Tips 299, VIP 499 (+10% speed, patch, tag), +2 Incubators 349, +4 Crib 249,
  +2 Job slots 249, 2× Warm Speed 399, Auto-Place 149, Wacky Panel 8,999.
- **Wacky Panel** (self-only commands): `;tiny ;giant ;bighead ;rainbow ;babyhat ;dance
  ;spin` anywhere; `;music` (paste an ID, with a fallback licensed playlist); `;moonjump
  ;zoom ;fly` at HQ only; `;disco ;confetti ;snow ;fireworks` at your own station. Only the
  cosmetic ones work during runs.
- **Products:** Double Tips 19, speed-up 39, finish all incubators 99, Lucky Hatch 79, server
  restock 49, Tips packs 49 / 199 / 499, Mythic cocoon 999, Cosmic cocoon 1,499, Mystery Parcels 49
  / 199 / 449 (hide where PolicyService ArePaidRandomItemsRestricted), stamp skins
  99 / 249 / 499, burp effects 99 / 199 / 399, Founding Courier pack 799, gift versions of
  everything.
- **Odds are shown wherever a paid random item exists** (Mystery Parcels).
- Rebirths are never sold.

## Architecture rules

From the Roblox Creator Docs and DevForum research:

- One server Script and one client Script; everything else is ModuleScripts with
  `init()` / `start()`.
- No scripts in Workspace. Use CollectionService tags: `Incubator`, `HouseDoor`,
  `SpringPad`, `TungSpot`.
- Every remote is declared once in `shared/net/definitions.luau` and validated on the server.
- Every number is in `shared/config/`.
- Save data goes through ProfileStore with a template and migrations.
- Secret odds stay server-side.

The user's standing rules:

- Modular, independently testable systems.
- Structured logs through Logger.
- Mobile and PC are both first-class.
- Never bulk-upload Roblox assets.
- Delete unused code.
- No Co-Authored-By trailer on commits.

## Hub: Cloud Post HQ (D13, replaces the Parcel Plaza)

- **The tower.** A post-office tower above the clouds. Departments are on separate floors
  (Cocoon Hatchery, Gear Room, Job Board), linked by one glass updraft tube in the centre. You
  pick a floor from a menu (keys 1–4, click or tap) and it carries you up or down. There is
  no elevator and no slides (D25).
- **Cloud Pods.** Each player's Cloud Pod (incubators, crib, locker) docks to the tower and
  grows with upgrades. Pods can be customised and visited.
- **The Drop.** A run starts with the Drop, a fall from the sky to the island. It ends with a
  fast stork ride back up.
- **Special Instructions.** Each run has an optional mood-based Special Instruction. Doing it
  earns Stars, which buy cosmetic storks.
- **Procedural babies.** Babies are built from a modular part kit. Species are fixed
  combinations, and each hatch adds a seeded variation.
- **Performance floor.** 40 fps on a low-end phone. Islands seen from the sky are cheap
  backdrops, and the playable route is a small separate zone.
- **Later: Air Race events.**
