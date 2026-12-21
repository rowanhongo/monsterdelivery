# Skullduggery: start here (handoff, 2026-11-26)

For a new Claude session (possibly on another account, without the old chat or its memory). Read this
first, then `HANDOFF.md` (the full build log, newest sections last) and `gameplay-v3.md`.

## The project

- **Skullduggery**: a Roblox social-deduction / killer game. Skeletons in a dark night-time museum, one secret
  killer. It lives inside the "MD" place (Monster Delivery's repo): `C:\Users\rowan\Desktop\Github\monster-delivery`.
- Code in `src/` (Rojo). The round is `src/server/services/Night/*` (server) and `src/client/controllers/Night/*`
  (client); every number is in `src/shared/config/Night.luau`. Docs in `docs/skeleton/`.
- **Rojo for MD serves on port 34873** (34872 is another project's). The Studio MCP instance id changes between
  Studio restarts: get it from `list_roblox_studios`.
- **Nothing is committed.** About 160 changed/new files on `main` (the whole Skullduggery build so far). Commit
  only when the user asks; never add a Co-Authored-By trailer.

## The user's standing rules

- Never bulk-upload assets; the user uploads. Never add a Co-Authored-By trailer.
- Patch `src/` only with Python scripts piped through `stylua -` (normalise CRLF first). Never use Edit/Write or
  `sed -i` on `src/` while Rojo serves (they crash Rojo 7.7). `docs/` and `tools/blender` can be edited normally.
- Leave no scratch instances in the saved place. Leave Play running at the end. Start and stop Play yourself;
  never cite play mode as a blocker.
- Check visually before reporting; quality always; delete unused code.
- Keys K, L, 4 and 7 are dead on the user's keyboard.
- Every Skullduggery map is at night (only the lobby has day lighting).
- Use they/them for the user. Keep their details private.
- **Simulations and checks: about 5 minutes at most**, testing only what matters (a 42-minute sweep was too much).
- When suggesting a mechanic, flesh it out step by step (how it plays, numbers), or don't suggest it: the user
  called half-formed ideas "not fleshed out".
- The user wants it **fun and clippable** (YouTubers, streamers), aiming at **20k CCU** and strong monetisation.

## What's built and working (checked in Play)

- **The night**: one killer among 5+ players. **Rounds need 5 players** (Studio test bots count toward it). The
  2-4 player gun hunt was removed.
- **4 chapters of 90 s**, each ending in a meeting in the **Foyer ring** (everyone standing idle) that lists who
  died this chapter, "found in the CAFÉ" or "X IS MISSING". Vote, then sunrise after chapter 4.
- **The killer's number scales**: 3 at 5-7 players, 4 at 8-10, 5 at 11-12; every role card says it.
- **Jobs**: 4 per chapter, each in a different room. **Coins**: per player, 30 out at once, plus 1 every 2 s;
  the 40-coin bag is the limit; spots on floors, balconies, landings and decks.
- **Killer**: kill (F, 6 studs, 35 s cooldown), stress meter (glows when it hasn't killed for 70 s).
  **Hunt mode on Q** (pad Y): camera out behind, night sight and red outlines (only in hunt mode), on all fours.
  On a climbing night, walking into a wall climbs it, silently. Climbing can't leave the museum. Traps and the
  map teleport (spirit) are the other abilities. **Invisibility is out** for now (code kept, add it back to
  `Night.AbilityOrder`).
- Detective with a KILLER/NOT KILLER check per meeting; the scream arrow; the Foyer mirror.
- Fixed this session: the Roman Baths double (the mirror reflecting through a wall), walking under staircases,
  the killer climbing out onto roofs.
- **Test panel in Studio: T.** The `DevRole` attribute on the player ("Killer"/"Detective") and
  `workspace.DevStartNow = true` start a test night.

## The design is being reworked: where the discussion stands

The user decided **talking and voting probably kill the game**: Roblox now age-checks chat, and preset chat is
only for gameplay. Kids can't type, and votes get toxic. So the plan in `gameplay-v3.md` (meetings, vote, shared
facts) is **on hold**. Research: `research/evidence_and_mystery_research.md`, `review_*.md`.

**Proposed instead (Scooby-Doo, no talking):**
- **One long night, no chapters.** The sim showed the night's length never mattered.
- **Everyone hunts clues.** Digging one up (about 6 s) **highlights the carrier to the killer** until they deliver
  it to the **Mystery Board** in the Foyer. Each delivered clue crosses suspects off for everyone.
- **No vote: the UNMASK.** Hold your torch on a suspect to pull their skull off.
- Ghosts (the dead) vote a shield onto a living player.
- Ideas still to fold in:
  - skeleton **classes** with small perks (the Dandy's World / Night with Opah lesson: collectible characters
    drive retention);
  - Lethal Ape-style greed: coins only count once you bank them.

**Simulated** (`sim/mystery_sim.py`; results in `research/sim_mystery_board.md`):
- As proposed, a smart killer wins 86-89% in under 3 minutes.
- Make the unmask safe and innocents win 100% in under a minute.
- No in-between setting balances it, because a witness turns knowledge straight into a win.

**Recommendation awaiting the user's answer:** the unmask should **start a final chase, not end the round**.
1. The unmask unlocks only once the board is down to its last suspects.
2. Unmasked, the monster is revealed and glows.
3. It gets 60-90 s to escape through the front doors or finish its kills.
4. The gang slows it with torches and shuts the doors.

Next step: a 1-minute sim of that version, then build.

**Money / CCU** (`sim/econ_model.py`):
- 20k peak CCU at 30 min/player/day ≈ 600k daily players.
- That needs about 337k new players/day at median retention, about 79k at top-1% retention (GameAnalytics 2026).
- At that size it earns about $72k-$215k a month at 1-3% payers.
- Agreed economy, in `HANDOFF.md`: doubloons (earned + sold), crates with shown odds (Robux crates hidden where
  paid random items are restricted), daily shop, 2x killer-chance product.

## Memory files from the old account (local, on this PC)

`C:\Users\rowan\.claude\projects\C--Users-rowan-Desktop-Github-Anime-Nexus-Online\memory\`, especially:
- `skeleton-deduction-game.md`
- `skullduggery-round-economy-design.md`
- `skullduggery-lobby.md`
- `paid-random-items-policy.md`
- `short-sim-runs.md`
- `never-bulk-upload-roblox-assets.md`
- `md-rojo-port-34873.md`
