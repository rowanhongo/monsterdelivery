# Research

This research comes from the planning chat and was added on 2026-11-09. Where it conflicts with a later decision in DECISIONS.md (D8 onward: cocoons, Cloud Post HQ, 39 species, street routes, walk speed 21), DECISIONS.md wins. Prices are from third-party guides.

## Roblox discovery

Sources: the Roblox newsroom (June 2026) and the Discovery FAQ.

**How Recommended For You ranks games.** It looks at retention over three windows: day 1, days 2 to 7, and days 8 to 28. The strongest signals are:

- play-through rate
- first-play bounce
- play days per user
- playtime per user
- intentional co-play days per user
- spend days per user

**Look-alikes are penalised.** Games that look like others (title, thumbnail, gameplay) get less exposure. So we never copy the names, art, UI or layouts of Crossy Road or Subway Surfers.

**What this means for the design:**

- Hook the player in the first 60 seconds: a baby in their arms by about 0:20 and the first route by about 0:30.
- The daily locker drives play days.
- Team Missions drive co-play days.
- Small, cheap purchases count as spend days.

## First session script

The target is about 3 minutes. Each step logs an analytics funnel event.

1. Spawn at your pod with a free cocoon (it warms for 10 seconds).
2. Press E.
3. The Route Board shows only house 1 lit.
4. Run the first, easy route on foot.
5. One forced TUNG, with a slow-motion BURP prompt.
6. The mama reveal. This happens the first time only, and there is no company-name change.
7. A fixed 200 Tips.
8. Back to the pod.
9. "Check your locker".
10. Buy incubator 2 (150 Tips).
11. The cocoon counter and its restock timer.

## TUNG intent

- TUNG is a comic gang in the style of Team Rocket. They never touch or take the baby.
- They appear on 50% of normal runs, always on Secret routes, and never in Team Missions.
- A miss drops a barricade, which you burp apart (5 burps).
- The "blasting off again" moment is meant to be a clip moment.

## Monetisation research

**What the big games sell:**

- **Rivals** earns the most from cosmetic-only skins opened from key cases, plus a battle pass of about 400 Robux.
- **MM2** runs on rarity-tier skins, limited seasonal crates and discontinued items.
- **Adopt Me** sells eggs for Robux and has limited event pets.
- **Blox Fruits** has a wide price ladder (50 to 3,000 Robux) and gifting.
- **Steal an Egg** has only 2× Money and 2× Growth passes, plus timer skips.
- **Pass prices** in hit games mostly run 119 to 699 Robux.
- **Steal a Brainrot** sells its admin panel for 1,999 to 4,319 Robux, and its commands troll other players. Ours are self-only.

**Lessons for us:**

- Sell looks at the clip moments: stamp skins, burp effects, station and pod decor, and vehicle skins later.
- Sell limited items that never return.
- Add a seasonal Delivery Pass later.
- Use promo codes, offer gifting everywhere, and keep a wide price ladder.
- No second premium currency.
- Nothing bought with Robux gives power that bypasses grades.

## Platform facts

- **Subscriptions** can be priced in Robux, with a 49 minimum, and the creator keeps 70%. Bronze, Silver and Gold style tiers that exclude each other aren't supported. Handle revocation with `GetUserSubscriptionStatusAsync` and `UserSubscriptionStatusChanged`.
- **Game passes can't be transferred.** A gift is a "Gift X" developer product that writes the perk into the friend's save.
- **Paid random items** must show their odds, and must be hidden wherever `PolicyService.ArePaidRandomItemsRestricted` is true.
- **Social slots** are capped at about 20% of max players, which is 2 on a 12-player server. So a party of 4 group-teleports together to a server that has room.
- **Audio** that someone uploaded only plays where its owner granted permission. So `;music` must test the ID and fall back to the licensed playlist.
- **Roblox Configs** let you change values in a live game without republishing. Use them for odds and prices. Check the docs for the read API.
- **A new UTC day** is `math.floor(os.time()/86400)`, worked out on the server and never from the client clock.
- **Restocks:** Grow a Garden restocks seeds and gear every 5 minutes on the real clock, and eggs every 30 minutes. Ours restocks every 5 minutes.
- **Rewarded video ads** exist: opt-in, up to 30 seconds, with eligibility thresholds. We chose no ads.

## Game references and what we took from each

- **Steal a Brainrot:** visible carried cargo, a short timed defence, a shared conveyor, a weekly event slot, and admin-abuse events.
- **Grow a Garden:** global restock timers, offline growth with the rare rolls online only, and expensive slot expansion.
- **99 Nights:** co-op "protect each other". Its day of 3 minutes plus a night of 1.5 minutes is the length of our short runs. It also has a weekly "Update Party".
- **Dead Rails:** a lobby Tailor that sells classes (our Jobs), and restocks during a run.
- **Animal Hospital** (May 2026, about 700K concurrent players): a job shift with a twist.
- **Escape Tsunami for Brainrots:** a hazard track and a collect-and-return loop.
- **Steal an Egg:** a speed upgrade plus simple 2× passes.
- **R.E.P.O.:** fragile cargo loses value.
- **Neon White:** a time medal per level, a hidden top tier, and unlocks for each medal. This is our S+.
- **Easy Delivery Co.:** cozy plus eerie, and the feel of driving matters most.
- **The gap:** delivery games on Roblox are nearly empty. Present Delivery peaked at about 600 players.

## Live-ops plan

Updates come weekly, on a fixed day. Each one has:

- a limited cocoon for that week
- an event patch
- a one-hour "TUNG Invasion" with double Tips

"A new island each week" was dropped from the plan, because the cadence isn't certain.

Later updates: vehicles (Fast routes), more islands, more rebirths (Steal a Brainrot has 15 to 19), and the Delivery Pass.
