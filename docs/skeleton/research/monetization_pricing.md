# Monetization and pricing: how round-based killer games charge, and numbers for Skullduggery

Researched 2026-11-25. Every number has a URL. **[unsourced]** marks anything I could not source; **[derived]** marks my own arithmetic on sourced numbers.

## How the data was collected

The fan wikis (murder-mystery-2.fandom.com, survivethekiller.fandom.com, flee-the-facility.fandom.com) refused automated fetches (HTTP 402), and Sportskeeda and progameguides refused them too (405/403). Instead, the **game pass and developer product price lists come straight from Roblox's own public catalogue APIs**, pulled on 2026-11-25. These are first-hand: the prices and descriptions the developers set.

- Game passes: `https://apis.roblox.com/game-passes/v1/universes/<universeId>/game-passes?passView=Full&pageSize=100`
- Developer products: `https://apis.roblox.com/developer-products/v2/universes/<universeId>/developerproducts?limit=100`
- Each game pass also has a store page at `https://www.roblox.com/game-pass/<id>` (linked below).

| Game | Place id | Universe id | Visits (API, 2026-11-25) |
|---|---|---|---|
| Murder Mystery 2 | 142823291 | 66654135 | 32.4 B |
| Survive the Killer! | 4580204640 | 1489026993 | 2.72 B |
| Flee the Facility | 893973440 | 372226183 | 6.18 B |
| RIVALS | 17625359962 | 6035872082 | 19.5 B |
| DOORS | 6516141723 | 2440500124 | 8.05 B |
| Dead Rails | 116495829188952 | 7018190066 | 6.68 B |
| Piggy | 4623386862 | 1516533665 | 14.5 B |

Visits come from `https://games.roblox.com/v1/games?universeIds=<id>`. Breaking Point was not checked: I didn't find its place id.

**Caveat on developer products:** the API lists every product still marked "for sale", including legacy ones the game may no longer show. For example, MM2's "+50 Coins … +3500 Coins" products were last edited in 2016. A listed product proves the price exists, not that the game shows it today. Where it matters, I say so.

---

## 1. Earning rates (soft currency per round / hour / day)

### Murder Mystery 2: Coins
- **Bag cap 40 coins per round for a standard player, 50 with Elite.** The Elite store description says "Coin bag limit raised to 50" — https://www.roblox.com/game-pass/429957 and https://allthings.how/murder-mystery-2-how-to-farm-coins-fast-best-method/
- The cap does not grow with level unless you own Elite — https://allthings.how/murder-mystery-2-how-to-farm-coins-fast-best-method/
- A focused farmer gets **35-40 coins a round**. A short session gives about **1,000 coins**, and casual play "a few thousand per week" — same allthings.how page.
- Round length: **[unsourced]**. No MM2 source states it; about 3 minutes from community memory. That makes coins per hour **[unsourced]**. If rounds plus intermission take ~4 min, a capped player earns about 40 × 15 = 600/hour **[derived, unsourced inputs]**.
- What coins buy: permanent boxes cost **1,000 Coins, 100 Diamonds or 1 Mystery Key** each — https://rblxguide.com/games/murder-mystery-2/crates. So one random box is **25 full-bag rounds** **[derived]**.
- Godly odds in a box are quoted at **0.2%**, with Chroma at **0.004%** — https://rblxguide.com/games/murder-mystery-2/crates

### Flee the Facility: Credits
- **6 credits per computer hacked, 25 for escaping, 20 for the first rescue** (repeat rescues give nothing). **Round length 15 minutes** — https://op.gg/roblox/wiki/flee-the-facility/guides
- Hacking is capped at 36 credits a round. The Beast earns 25 per survivor frozen, up to 4 (100) — https://www.supercheats.com/pc/fleethefacility.htm
- A good survivor round is therefore ~36 + 25 + 20 = **~81 credits**, or about **4-5 rounds/hour = ~300-400 credits/hour** **[derived]**.
- VIP: **+15% credits and +15% XP per round** — https://www.roblox.com/game-pass/3459098

### Survive the Killer: Coins and Gems
- Coins come "mostly from playing rounds". Gems are harder to get, and daily objectives are their main free source — https://bloxodes.com/wiki/survive-the-killer/crates
- Map loot pickups are worth **3-20 coins** each (Golden Pocket Watch 20, Binoculars 5, Pickaxe 3) — https://bloxodes.com/wiki/survive-the-killer/loot (summarised in search results; page not opened)
- Coins per round or per hour: **[unsourced]**.

### Rivals: Keys
- Daily Tasks (Update 22) pay **1 Key** for 5 duels, **2** for 15 eliminations and **3** for winning 2 duels: **6 Keys/day**. Beginner Tasks pay 18 Keys once. Keys are tied to task cards, not per match — https://pixeltwelve.com/articles/roblox-rivals-how-to-get-keys-fast (updated 2026-10-25)
- Prize Wheels pay 4 or 10 Keys at random, up to 5 a week — https://www.u7buy.com/blog/roblox-rivals-how-to-get-keys-fast/
- An older figure of 9 Keys/day — https://www.sportskeeda.com/roblox-news/how-earn-keys-rivals (could not be opened; seen in a search snippet)
- Rivals keeps the free income deliberately tiny. A free Rivals player earns **~40-60 Keys a week**, while Standard weapons cost **5-75 Keys** and Prime weapons **200-550** — https://timesaver.gg/blog/how-to-get-keys-in-roblox-rivals (seen in search snippets)

**Takeaway:** MM2 is the only one with a hard per-round cap on soft currency (40/50). The cap is the anti-farm lever, and the paid pass raises the cap rather than doubling income.

---

## 2. Price points

### Soft-currency prices vs time to earn
| Game | Item | Soft price | Time to earn **[derived]** | Source |
|---|---|---|---|---|
| MM2 | Any permanent box (random) | 1,000 Coins | 25 capped rounds (~1.5-2 h) | https://rblxguide.com/games/murder-mystery-2/crates |
| STK | 1st Generation Crate | 450 Coins / 40 Gems | [unsourced] | https://bloxodes.com/wiki/survive-the-killer/crates |
| STK | Brass Strongbox / Space Crate | 700 Coins / 60 Gems | [unsourced] | same |
| STK | Mining Crate (odds 70/24/5/1%) | 1,000 Coins / 80 Gems | [unsourced] | same |
| STK | Smouldering Chest (60/30/10%) | 7,000 Coins / 350 Gems | [unsourced] | same |
| STK | Killer skins in lobby shop | 500 / 1,000 / 2,000 / 5,000 Coins | [unsourced] | https://bloxodes.com/wiki/survive-the-killer/killers (search snippet) |
| Rivals | Standard weapon | 5-75 Keys | 1-12 days of dailies | https://timesaver.gg/blog/how-to-get-keys-in-roblox-rivals |
| Rivals | Prime weapon | 200-550 Keys | ~1-2 months | same |
| Rivals | Any skin / skin case | 10 Skin Tickets (Season Pass) | a season | https://allthings.how/rivals-how-to-get-and-use-skin-tickets-for-free-skins/ (search snippet) |

Exact hours per common/rare/legendary item are **[unsourced]** for every game: no source publishes per-hour rates. The pattern: **a random box is about 1.5-2 hours of capped MM2 play, and a top cosmetic is weeks to a season.**

### Robux prices of soft-currency packs (bonus on bigger packs)
All from the developer-product API above. Bonus = currency per Robux vs the smallest pack **[derived]**.

| Game | Packs (Robux → amount) | Top-pack bonus |
|---|---|---|
| MM2 seasonal Candies (2026 tier) | 100→800, 400→3,200, 800→6,400, 1,700→14,280, 4,500→46,800, 10,000→116,000, 22,500→270,000 | +5% at 1,700, +30% at 4,500, +45% at 10,000, **+50%** at 22,500 |
| MM2 Mystery Keys (1 key = 1 box) | 100→1, 400→4, 800→8, 1,700→20, 4,500→60, 10,000→150, 22,500→360; newer: 1,700→25, 4,500→70, 10,000→150 | 1 box ≈ **100 R$** single, ~63-68 R$ in bulk |
| MM2 Coins (legacy, last edited 2016) | 25→50, 50→100, 90→200, 220→500, 650→1,500, 1,450→3,500 | +21% |
| Flee the Facility Credits | 25→50, 50→100, 90→200, 220→500, 650→1,500, 1,700→4,000 | +18% |
| DOORS Knobs | 49→250, 99→600, 199→1,300, 399→2,800, 699→6,000, 1,799→16,000 | **+74%** |
| Piggy Tokens | 40→50, 79→100, 394→500, 786→1,000, 3,915→5,000 | ~+2% (flat) |
| Dead Rails Bonds | 65→5, 95→10, 129→20, 199→50, 379→100, 565→200 | steep (+360%) |
| STK Gems | 80 / 160 / 400 / 1,000 / 4,000 / 10,000 R$ (amounts not in the API) | [unsourced] |
| Rivals Keys | 59 / 199 / 385 / 1,649 / 3,749 R$ (2026-11-25 prices; gift versions 49/199/449/2,199/4,999) | Legendary bundle = 1,100 Keys for 4,999 R$ per an older guide (search snippet, robloxden/timesaver) |

**What Robux cost the player** (web vs app): $4.99 buys 500 R$ on the web or 400 in the app, $9.99 buys 1,000/800, $19.99 2,000/1,700, $49.99 5,250/4,500 and $99.99 11,000/10,000 — https://coingate.com/en/gift-cards/articles/article/robux-prices-how-much-is-robux-in-dollars-euros-and-more (updated 2026-07-09). Premium's 10% bonus on Robux purchases ended on 2026-05-30 — https://about.roblox.com/newsroom/2026/04/introducing-roblox-plus-subscription

### Typical Robux price of a crate and of a direct skin
- **Rivals Skin Case: 289 R$ single, 545 R$ for ×3** (2026-11-25; the gift price is 249 / 724) — dev-product API, universe 6035872082
- **MM2 box: 100 R$ via 1 Mystery Key** — dev-product API, universe 66654135; box = 1 key — https://rblxguide.com/games/murder-mystery-2/crates
- **Rivals direct Daily Shop skins: Common 299 R$, Rare 359-449 R$, Legendary 479-599 R$** (products "Daily Skin A-E") — dev-product API, universe 6035872082
- **MM2 limited Godly knife or gun: 1,699 R$; knife + gun bundle: 3,399 R$** — https://www.roblox.com/game-pass/2036403000 and the dev-product API
- **STK killer bundles: 199 / 799 / 899 R$** — https://bloxodes.com/wiki/survive-the-killer/killers (search snippet); STK "Monthly Special Bundle" 45 / 199 / 599 R$ — dev-product API, universe 1489026993

---

## 3. Game passes beyond "2x coins"

From the game-pass API, for-sale passes only, 2026-11-25:

| Game | Pass | R$ | Effect (developer's description) | Link |
|---|---|---|---|---|
| MM2 | **Elite** | 499 | 1.5x XP, bag cap 40→50, nametag, exclusive knife, radio skin, effect, pet | https://www.roblox.com/game-pass/429957 |
| MM2 | **Radio** | 475 | "Play music out loud for your friends (or random strangers)" | https://www.roblox.com/game-pass/1308795 |
| MM2 | Limited Godly bundle (Mortal) | 3,399 | knife + gun + effect, limited time | https://www.roblox.com/game-pass/2036403000 |
| STK | **3x Killer Chance** | 799 | "Permanently increases your chances of becoming the killer each round" | https://www.roblox.com/game-pass/8067562 |
| STK | **VIP** | 399 | +25% XP, chat tag, a knife, 1,000 Coins | https://www.roblox.com/game-pass/8005479 |
| STK | Double-Jump (Survivor) | 499 | double jump in-round | https://www.roblox.com/game-pass/8127740 |
| STK | Trading VIP | 399 | 8 trade slots, merchant cabin, title | https://www.roblox.com/game-pass/838068160 |
| STK | 3x Map Vote (off sale) | — | triple map vote | https://www.roblox.com/game-pass/8127821 |
| Flee the Facility | **VIP** (its only pass) | 420 | tag, badge, cosmetic hammer, gemstone, **2x map vote, +15% XP, +15% credits** | https://www.roblox.com/game-pass/3459098 |
| Piggy | **x2 Piggy Chance** | 150 | "Your chances of being selected as Piggy are doubled" | API, universe 1516533665 |
| Piggy | x2 Piggy Tokens | 300 | doubles token earnings | same |
| Piggy | Build Map Slot (×6) | 100 each | extra build-mode slots | same |
| DOORS | ADMIN PANEL | 499 | spawn entities and items; **no progression while enabled** | https://www.roblox.com/game-pass/972013377 |
| DOORS | Kitty Bundle | 299 | cosmetic light skins | https://www.roblox.com/game-pass/1640556449 |
| Rivals | Starter Bundle | 59 | crate + weapon + skins | https://www.roblox.com/game-pass/839491390 |
| Rivals | Standard Weapons Bundle | 799 | every standard weapon | https://www.roblox.com/game-pass/838203071 |
| Dead Rails | Tommy Gun / Mauser / Sawed-Off | 175 / 148 / 148 | start each run with the gun | API, universe 7018190066 |
| Dead Rails | +5 Storage | 95 | inventory slots | same |

**Private servers** are creator-priced per month. The price can change only once every 60 days, and a change cancels active subscriptions — https://en.help.roblox.com/hc/articles/205345050. **Roblox Plus** ($4.99/month) gives subscribers free private servers, and Roblox pays the creator **up to 100 R$ per Plus subscriber per month** who spends 60+ minutes in that game's paid private servers (up to 5 servers per subscriber) — https://about.roblox.com/newsroom/2026/04/introducing-roblox-plus-subscription

**Extra emote slots:** none of these games sells one as a pass **[no source found]**.

### Fair vs pay-to-win (community view)
- The general DevForum view: a game "shouldn't be pay to win", meaning paying shouldn't give a large advantage over others — https://devforum.roblox.com/t/how-far-a-game-pass-should-go/503433
- Paid role-chance passes are common enough that developers ask how to build them. One thread cites "3x Stalker Chance" (The Stalker: Reborn) and Piggy's x2 Piggy Chance, with no fairness discussion — https://devforum.roblox.com/t/how-do-people-make-3x-chance-gamepasses/797497
- No sourced player reaction specifically to STK's 3x Killer Chance, Piggy's x2 chance or FTF's beast chance **[unsourced]**. Reddit and fandom refused or returned nothing.
- The evidence still shows a pattern in what these developers chose. MM2, the biggest of them, sells **no** role-chance product: none of its passes or for-sale products mention murderer or sheriff (API checked). FTF limits its boost with its own fairness rules (below). The cosmetic, XP, vote and radio passes (MM2 Elite and Radio, FTF VIP, STK VIP) are the type nobody calls pay-to-win, because they don't change round outcomes. DOORS' Admin Panel disables progression to stay fair. The passes that change who wins are Dead Rails' starting guns and STK's Double-Jump.

---

## 4. Role-chance products and other consumables

| Game | Product | Type | R$ | How it works | Source |
|---|---|---|---|---|---|
| **MM2** | none | — | — | No murderer or sheriff chance product in passes or dev products (all pages checked, 2026-11-25) | API, universe 66654135 |
| **Survive the Killer** | 3x Killer Chance | permanent pass | 799 | "Permanently increases your chances"; multiplier 3x, no cap or queue stated | https://www.roblox.com/game-pass/8067562 |
| **Piggy** | x2 Piggy Chance | permanent pass | 150 | doubles the selection chance | API, universe 1516533665 |
| **Flee the Facility** | Increase Beast Chance | consumable dev product | 15 | "Your chances of becoming the beast reset after you become the beast … You cant become the beast twice in a row (for fairness purposes of course!)" | API, universe 372226183 |
| **Flee the Facility** | Decrease Beast Chance | consumable dev product | 15 | the same rules, in reverse (for players who don't want to be Beast) | same |

- **Guaranteed vs increased:** all four are *increased odds*. None of these games sells a guaranteed killer slot. No buyer-per-server limit or queue is described in any listing. FTF's reset-on-selection and no-twice-in-a-row rules are the only stated limits.
- DevForum implementations: weight the owner ×N in the pick, or add their name to the pool N times — https://devforum.roblox.com/t/how-do-i-design-a-role-chance-system-similar-to-murder-mystery-2/345037/5 and https://devforum.roblox.com/t/how-do-i-change-the-chance-of-a-person-getting-a-role-if-they-own-a-gamepass/566427. Fairness fixes: reset chance after selection, and everyone else gains a point each round — https://devforum.roblox.com/t/how-to-make-role-percentage/2072111

### Does Roblox treat boosted role odds as a paid random item?
- The policy covers random items bought directly or indirectly with Robux. It lists **"Probability modifier items: luck boosts, pity systems, enhanced resource drops, rate-up scrolls"** as a category. "Paid items that augment other random outcomes must also be explained before purchase", with numerical effects and odds that update while the boost is active — https://create.roblox.com/docs/production/monetization/paid-random-items
- The page **does not say whether a role (not an item) counts**. Its rules and examples are about items. Conservative reading: a paid "x2 killer chance" is a probability modifier on a random outcome. To be safe, **disclose the real numerical odds before purchase, update them live, and hide the product where `ArePaidRandomItemsRestricted` is true.** This is my interpretation, not a Roblox ruling **[unsourced]**.
- The same page says one compliant treatment is to "offer specific outcomes for guaranteed purchase". **A guaranteed turn (a queue) has no randomness**, so it sidesteps the question entirely.
- A 2023 DevForum thread argued Premium-boosted free spins aren't PRIs. It is an opinion and predates the current page — https://devforum.roblox.com/t/loot-box-like-mechanic-and-roblox-premium-increasing-odds/2302031

### Other consumables these games sell
- **Revives:** DOORS **1 for 40 R$, 5 for 145, 10 for 239, 25 for 479**, plus an instant revive at 60 then 120 R$. Dead Rails Self Revive **45**, Revive Team **200**, Revive Teammate Grave **67**. Piggy One Revive **15**, 4-pack **50**. All from the dev-product API. These are all **co-op PvE** games. No PvP or social-deduction game here sells revives.
- **Boosts:** DOORS 5x Knobs Boost 59 R$ (1) / 129 (3); STK XP Boost 50; Dead Rails Mastery XP Boost (3 runs) 100.
- **Season-pass skips:** Rivals +1 level 99 R$ … +70 levels 6,999. Piggy tier skips 99-399 R$, Season Premium Pass 599 R$.
- **Daily-quest skips:** Piggy 25 / 35 R$.
- **Radio:** sold as a permanent pass (MM2 475), not a consumable.
- **Event tickets:** STK Direwick Tickets 5 for 49 R$ … 150 for 949 R$.

---

## 5. Recommendation for Skullduggery

Inputs from our own docs: a round is **8 min (480 s) + 45 s intermission** (HANDOFF.md), the doubloon bag cap is **40** (MM2 parity), and **private/VIP servers pay no doubloons** (round_design_numbers.md). Killer-won nights end early, so assume **~6.5 rounds an hour** **[derived]**.

### Doubloons per round (average player)
| Source | Doubloons |
|---|---|
| Map coins (bag cap **40**, **50** with Elite); an average player fills ~25-30 | ~28 |
| Survived to sunrise | +10 |
| Team won (innocents, detective or killer) | +10 |
| Killer: +3 per kill (max +15) / Detective: +15 correct accusation | varies |
| First win of the day | +100 (once a day) |

**Average ≈ 40 per round ≈ 260 per hour**, **≈ 350-400 for a one-hour day** with the daily bonus **[derived]**. This deliberately sits below MM2's ~600/hour estimate because our rounds are longer. The bag cap keeps the earn rate predictable and anti-farm.

### Daily Shop tiers (fixed cosmetics, not random)
Exchange rate anchor: **~10 doubloons per Robux** at the base pack, the same as MM2's 1,000-coin box ≈ 100 R$ key.

| Tier | Doubloons | Play time **[derived]** | Robux-equivalent | Benchmark |
|---|---|---|---|---|
| Common | **300** | ~1.2 h | ~30 R$ | — |
| Rare | **900** | ~3.5 h | ~90 R$ | MM2 box = 1,000 coins ≈ 100 R$ |
| Epic | **2,000** | ~8 h | ~200 R$ | — |
| Legendary | **4,000** | ~15 h | ~400 R$ | Rivals Legendary direct skin 479-599 R$ |

A free player who plays an hour a day buys a Rare about every 2.5 days and a Legendary about every 2 weeks. That is generous next to Rivals, which is right for a small game that needs players to stay.

### Robux doubloon packs (developer products)
| R$ | Doubloons | Bonus vs smallest |
|---|---|---|
| 49 | 500 | — |
| 99 | 1,050 | +4% |
| 249 | 2,800 | +10% |
| 499 | 6,000 | +18% |
| 999 | 12,500 | +23% |
| 1,999 | 27,000 | +32% |

The bonus curve sits between FTF (+18% top) and MM2 Candies (+50% top). Price points land on the app Robux packs (400 / 800 / 1,700). Doubloons never buy crates, because Crate Tickets stay earned-only.

### Crates for Robux (developer product, hidden where `ArePaidRandomItemsRestricted`)
- **1 crate 99 R$, 3 crates 249 R$** (MM2 box ≈ 100 R$, Rivals case 289 / 545 for ×3). Show odds on the crate before purchase.

### Game passes (5 + private server)
| Pass | R$ | Contents | Why |
|---|---|---|---|
| **Night Curator (Elite)** | **449** | bag cap 40→50, 1.5x XP, nametag, exclusive lantern effect | MM2 Elite 499; raises the cap instead of doubling income |
| **Gramophone (radio)** | **249** | play library audio **in the lobby only**, per-player mute | MM2 Radio 475; in-round music would drown out footsteps, which is a deduction cue |
| **Emote Pack** | **149** | 4 extra emotes + 4 more wheel slots | cosmetic, no outcome effect |
| **Double Vote** | **99** | 2x map vote | FTF VIP includes 2x vote; STK sold 3x |
| **Wardrobe+** | **99** | +5 saved outfit slots at the mirror | like Dead Rails +5 Storage 95 R$, but cosmetic |
| Private server | **100 R$/month** | no doubloons, no tickets redeemed | 100 R$ lets a Plus subscriber earn the full 100 R$ cap (newsroom) |

**Do not sell** a permanent killer-chance pass (STK 799 / Piggy 150), in-round power (Dead Rails starting guns, STK double jump), or revives (a PvE habit that breaks deduction).

### Developer products (2-4)
1. **Doubloon packs** (above).
2. **Crate / 3 crates**: 99 / 249 R$ (above).
3. **Skeleton Writ: 79 R$**. Guaranteed killer on your next eligible round, via a queue.
4. **Detective Writ: 49 R$**. The same mechanism for detective.

### Keeping the Writs fair
- **Guaranteed, not boosted:** a queue has no random outcome, so the Writ stays outside the PRI odds rules. It can also show everywhere, including where PRIs are restricted.
- **One per round:** if more than one player holds a Writ, they queue **FIFO per server**. Show the buyer their queue position, and only to them.
- **At most every other round is a Writ round.** Free players still get the natural killer pick at least half the time.
- **Never twice in a row** (FTF's rule), and a Writ holder's natural weight resets when they are killer.
- **Only with 4+ players.** Duel mode (2-3 players) makes the killer obvious.
- **Public servers only.** Tokens are saved to the profile and wait for any public server, are never lost on leave, and do nothing in private servers.
- **Never announce a purchase** or tag Writ rounds. A public "X bought killer" would out the killer.
- **Optional soft limit:** at most 3 Writs per player per day **[unsourced; design choice]**.

## 6. Managed Pricing and regional prices (Roblox, researched 2026-12-07)

The user asked for notes on Roblox's managed and regional pricing. **Nothing in the game uses it yet; nothing was changed.**

**What it is.** Managed Pricing launched on 2026-06-15. It merges two older programs into one system:
- Regional Pricing: lower prices in lower-income countries;
- Price Optimization: Roblox tests prices and keeps the ones that earn more.

**What it covers**
- Passes: regional prices are on by default.
- Developer products: opt in per product with "Enable Managed Pricing".
- Robux subscriptions are always regional and can't be turned off.
- New experiences and items are enrolled by default.

**The rules**
- A regional price stays between 30% and 100% of the price you set.
- A player on a VPN, or whose location is unknown, pays the default price.
- Price tests run for about three weeks, at most once every 90 days.
- A tested price is adopted only if total revenue goes up.
- Creators are told 7 to 30 days ahead and can override any price or opt out.
- Experiences with few sales aren't fully supported for testing.

**What this means for our code.** A price written into the code goes wrong as soon as Roblox regionalizes or tests it. The player would see R$ 49 and be charged something else.
- Roblox detects hard-coded prices and asks for them to be fixed before an item is enrolled.
- The Creator Hub has a Dynamic Price Check tool for this.
- Read prices at runtime instead:
  - `MarketplaceService:GetProductInfoAsync(id, Enum.InfoType.Product)` for one product (or `.GamePass` for a pass);
  - `MarketplaceService:GetDeveloperProductsAsync()` for all of them.
  - Both return the price for the player who asks.
- Where a price matters for fairness, such as gifting or trading, `MarketplaceService:GetUsersPriceLevelsAsync(userIds)` returns each player's PriceLevel from 1 to 1000.

**Hard-coded prices in this repo today**
- Skullduggery's doubloon packs: `src/shared/config/Cosmetics.luau` has `robux = 49/99/199/449` and `product = 0`. The shop draws them with `string.format("R$ %d", p.robux)`.
- Monster Delivery's `Products.luau` has `PriceRobux` fields.

When the real developer products exist:
- keep `robux` only as a fallback;
- show the price from `GetProductInfoAsync`, cached per player;
- run the Dynamic Price Check before launch.

**Sources**
- https://create.roblox.com/docs/production/monetization/managed-pricing
- https://create.roblox.com/docs/production/monetization/regional-pricing
- https://create.roblox.com/docs/production/monetization/price-optimization
- https://devforum.roblox.com/t/managed-pricing-one-system-for-better-pricing-and-earnings-growth/4684738
- https://devforum.roblox.com/t/introducing-regional-pricing-for-developer-products/3971235
- https://devforum.roblox.com/t/enabling-regional-prices-for-all-passes-to-grow-your-global-audience/4471199
- https://devforum.roblox.com/t/introducing-regional-pricing-for-passes/3621382
