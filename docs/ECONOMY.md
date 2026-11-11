# Monster Delivery economy plan (draft, 2026-11-11)

Models: `tools/econ_crate.py` (the crate exactly as built), `tools/econ_plan.py` (5-hour
earnings), `tools/econ_longrun.py` (1 day to 1 year). Re-run them after any tuning change.

## Targets (from the user)

- A strong free player reaches about **1.5M Tips in 5 hours** of play.
- A whale (every Robux multiplier) reaches about **5M** in the same 5 hours: at most ~3.3x a
  free player. That caps the paid multiplier stack.

## What the research says

- **Faucets and sinks** (Castronova; Lehdonvirta & Castronova, *Virtual Economies*): money
  enters through faucets (deliveries) and must leave through sinks (rebirths, upgrades,
  boosts, fees), or prices lose meaning. A missing sink caused Diablo III's hyperinflation.
  Add sinks early; cutting income later causes backlash.
- **Wealth concentrates**: in Star Wars Galaxies, 6% of players held 95% of the wealth.
- **Grow a Garden** lost players over its economy:
  - a duplication bug inflated prices to quintillions;
  - the gap between new and veteran players grew until new players could not progress;
  - its fix was a 10% trade tax (a sink).
- **Steal a Brainrot**:
  - income per second jumps by tiers (Legendary hundreds per second, Mythic thousands,
    Secrets millions);
  - rebirth costs escalate steeply and each rebirth raises a multiplier;
  - it keeps players with weekly updates and weekend admin events, not with the economy alone.
- **Steal an Egg**: income is fixed per pet (species × size × mutation), so better pets are the
  whole progression.

## The faucet: one delivery

Tips = species Tips × grade (D 1, C 1.2, B 1.5, A 2, S 3, S+ 4) × rebirth bonus × paid multipliers.

Delivery cycle as built is about **65-80 s**: whistle and crate 12 s, crib and route board 10 s,
the route about 34 s × the time ratio, and the ride back 8 s. That is about **230-275
deliveries in 5 hours**.

Rarities from the crate as built, 4,000 simulated crates per pace, with each crate's own band
widths:

| Player | Pace (taps/s) | Common | Rare | Epic | Legendary | Mythic |
|---|---|---|---|---|---|---|
| casual | 4.5 | 29% | 47% | 22% | 2% | 0% |
| engaged | 4.8 | 14% | 39% | 38% | 9% | 0.7% |
| skilled | 5.0 | 15% | 29% | 40% | 14% | 1.2% |

## Payouts: current vs proposed (Sweet Town)

| Rarity | Current avg Tips | Proposed avg Tips |
|---|---|---|
| Common | 98 | 90 |
| Rare | 780 | 300 |
| Epic | 6,000 | 1,200 |
| Legendary | 44,250 | 5,500 |
| Mythic | 300,000 | 30,000 |

Earnings over 5 hours:

| Player | Current | Proposed |
|---|---|---|
| casual (B grades) | 0.97M | 0.20M |
| engaged (A grades) | 4.3M | 0.64M |
| skilled (S grades) | **10.2M** | **1.41M** ✓ |
| whale (skilled × 2 Tips pass × 1.4 Club × ~1.2 luck) | ~34M | **4.7M** ✓ |

The current payouts are about 7x too generous. Under the proposal, an engaged player earns
~129k an hour, so the first rebirth (100k) lands in about 50 minutes.

## Long run (adopted payouts, islands as built) (D67)

Assumptions:
- **Play time:** casual 30 min a day, 4 days a week; engaged 1 hour a day, 6 days a week;
  skilled and whale 2.5 hours a day, every day.
- **Islands as built:** the three islands pay nearly the same (×1, ×1.08, ×1.15), and each
  later island adds about 8%.
- **Rebirths:** cost ×4.5 each, +5% Tips each.

| | casual | engaged | skilled | whale |
|---|---|---|---|---|
| Day 1 | 20k | 129k | 0.73M | 2.5M |
| 1 month | 0.36M | 3.7M | 26M | 93M |
| 3 months | 1.1M | 12M | 84M | 307M |
| 6 months | 2.2M | 25M | 175M | 650M |
| 1 year | 4.6M | 51M | 372M | 1.4B |

After a year a whale has about 300× a casual player. That gap is explained by 8× the hours,
skill and the 3.4× paid stack, not by compounding.

**Rejected alternative: ×4 per island.** It reached 7.4B (skilled) and 69B (whale) by six
months, about 30,000× a casual player, the Grow a Garden new-versus-veteran trap. Keep islands
as side-grades (fix 2 below).

## Fixes to adopt (proposed)

1. **Compete on skill, not wealth.** Leaderboards and events rank S grades, best crate band
   and deliveries this week, not total Tips. A new player can top the weekly board.
2. **Islands are side-grades after the first three.** New islands bring new babies to
   collect at roughly the same Tips band. Don't keep ×4 per island: collection, not
   inflation.
3. **Catch-up:** each new island's first hour pays a "fresh island" bonus for everyone, so
   new and old players start the update level.
4. **Sinks scale with income** (percentages, not flat costs):
   - rebirths;
   - crib slots (×2.5 each);
   - Baby Inc fees (2× a delivery);
   - Tips-priced luck boosts (expensive by design, about one engaged hour of income for 15 min);
   - pod cosmetics (status sinks, Castronova's "expensive, high-demand" items).
5. **No trading of Tips at all.** Babies can be gifted (D65), but nothing converts back to
   Tips except delivering, so duplication bugs cannot crash the currency.
6. **Hard cap on paid multipliers at ~3.3×** total, matching the 1.5M vs 5M target.

## Open questions for the user

- Applied (D67): the proposed payouts are now in `content/species/*.luau` and config/Rarities.
- Which other fixes (1, 3-6) to adopt? Islands stay side-grades (fix 2) as built.
- The rebirth cap is 4 at launch (config/Rebirths), but the long-run model assumes no cap.
  Raise it per update?

Sources: Castronova / Virtual Economies summaries (antoinebuteau.com, obsidian notes), the
Diablo III and Ultima Online cases (mises.org, Medium 1kx "Sinks & Faucets"), the arXiv
2210.07970 gold-sinks paper, Grow a Garden coverage (roonby.com, PC Gamer, Game Rant via
OpenCritic, ggwtb.com), Steal a Brainrot guides (allthings.how, Sportskeeda, rblxguide), and
Steal an Egg guides (games.gg, allthings.how). Fan-wiki figures are approximate.
