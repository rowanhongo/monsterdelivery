# Status: where things stand (updated 2026-11-08)

A snapshot of work in progress, so a fresh session (or a compressed conversation) can pick up.
Decisions live in `DECISIONS.md`; this file is only the live state.

## Done and locked

- **Repo scaffold:** loaders, stubs, all configs, Data/Policy/Audio/Input infrastructure.
  StyLua, Selene and Rojo all pass.
- **Spec and decisions:** D1–D25. Highlights:
  - **Art and monsters:**
    - Art style "Plush Post" and the colour bible: `ART_DIRECTION.md`, `config/Palette.luau`.
    - Monster style "Gumdrop plush", with Minto as the tutorial monster.
    - Test model: `tools/blender/test_monster.py`.
    - Sweet Town has 39 species with final names, and rarity is fixed per species (D10, D14).
  - **Hub:** Cloud Post HQ, with Cloud Pods, the Drop, Special Instructions, Stars and storks
    (D13, D15).
  - **Marketing plan:** `MARKETING.md`.
- **Rojo:** locked to place **71845290407003** (D18). Serve with
  `rojo serve default.project.json --port 34873` (Anime Nexus uses 34872).

## The HQ layout (final, from three Studio walk tests: D19–D25)

Units are studs.

| Thing | Value |
|---|---|
| Floor 1 height (BASE) | 200 |
| Floor-to-floor height | 26 |
| Floors | 4: Mailroom, Hatchery, Jobs + Gear, Roof |
| Floor radius | 80, continuous glass walls |
| Updraft tube | radius 12, in the centre. The only way between floors, both directions. Sealed at the bottom. |
| Core ring around the tube | radius 12–26, solid floor on every floor |
| Slides | none (D25) |
| Floor menu | one "Choose floor" prompt opens a menu: `[n]` key labels, keys 1–4, click or tap, Esc closes. Your avatar headshot sits in a column beside the current floor's button (D23, D24). |
| Pods | 12, every 30° (centred at 15°, 45°, …), level with Floor 2 |
| Pod size | starter 52 × 52; grows outward only, XL 52 × 106 |
| Pod near edge | radius 140; neighbouring corners at least 22 apart |
| Bridges | 12 wide, 60 long, pink rails plus invisible walls |
| Pod interior | spawn pad near the entrance, crib on one side, locker on the other, incubators at the back, Station Board at the entrance |
| Floor 1 | hologram route table (south), Drop chute (south doorway), Team Cocoon, leaderboards |
| Floor 2 | cocoon counter ring at radius 38 around the tube |
| Floor 3 | Job Board (west), Gear racks |
| Roof | stork pad |
| Leaderboards | on every floor |

## In flight right now

- Walk test cleaned up (WalkTest_HQ deleted, SpawnLocation re-enabled).
- `tools/blender/hq_greybox.py` matches the final layout (renders in `art/test/hq_*.png`).
- **Rojo:** a `rojo serve` on port 34873 may still be running in the background.

## Next steps (agreed order)

1. ~~Clean up the walk test.~~ Done.
2. ~~Update `tools/blender/hq_greybox.py`.~~ Done.
3. Finish the HQ shell art in Blender: cute, each floor unique, no pods or furniture yet.
   Then import it into Studio as a finished piece (D17).
4. Later:
   - pods and furniture
   - the pod growth tiers
   - monster rigs (D17)
   - the core loop systems: Station/Data → CocoonShop → Incubator → Hatch → Crib → RouteRun

## Build plan (7 days, solo with Claude)

Added from the planning chat on 2026-11-09. Later decisions in DECISIONS.md win where they conflict.

1. **Day 1:** foundations and lanes.
2. **Day 2:** cocoons, incubator, crib and hatch, plus the seeded route generator.
3. **Day 3:** the full delivery loop. That means the Route Board, the run timer, grades, the stamp, Tips, TUNG and the teleport back. **This day can't slip.**
4. **Day 4:** progression.
   - Islands and their unlock cost.
   - Baby Book.
   - Rebirths 1 to 4.
   - Jobs and gear.
   - Lost cocoons.
   - Patches.
   - Days Worked and the locker.
5. **Day 5:** monetisation.
   - Passes, products and the subscription.
   - Gifts and the boost menu.
   - Wacky Panel.
   - Idempotent ProcessReceipt.
6. **Day 6:**
   - Party and group teleport.
   - Team Cradle.
   - Tutorial.
   - Analytics funnel.
   - Mobile pass.
   - Audio.
7. **Day 7:** a 12-client test, an exploit pass, balance, then publish.

**If we fall behind, cut in this order:**

1. Cosmetics and parcels.
2. Wacky Panel.
3. Lava.
4. Team Missions.
5. The 4th job.

**Never cut:** the Day 3 loop, saving, receipt handling and the tutorial.

**Flag to the user** if HQ art starts eating build days.

**Where we are:**

- The greybox core loop is done and has been playtested with a friend: cocoon, incubator, hatch, carry, drop, street route, deliver, stamp and Tips.
- Not built yet: TUNG, saving, and the Day 4 and later systems.
