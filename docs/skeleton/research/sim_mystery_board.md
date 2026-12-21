# Mystery Board round: simulation results (2026-11-26)

Sim: `docs/skeleton/sim/mystery_sim.py` (agent sim on the real museum: 9 rooms, 2 corridors, 13 doors from
config/MuseumLayout, everyone at WalkSpeed 25.6, sight 32 studs in the same room, 0.25 s steps). Money model:
`docs/skeleton/sim/econ_model.py`. Raw numbers in `docs/skeleton/sim/out/`.

## What was tested

One long night, no chapters, no voting. Clues spawn around the museum; digging one up takes 6 s and highlights
the carrier to the killer until they deliver it to the board in the Foyer; each delivered clue crosses suspects
off the board for everyone. Innocents win by unmasking the killer (torch held on them); the killer wins by
getting 3/4/5 out. The killer blends in when watched, hunts (and can be spotted) when alone with prey, charges
anyone unmasking it if it can kill, and runs otherwise.

## Results

1. **As proposed (35 s cooldown, unmask 25 studs / 3 s), a smart killer wins 86-89%** at 5, 8 and 12 players;
   rounds end by kills in 1.6-2.8 minutes (out/mystery_quick.json, 250 rounds/size). A killer that chases
   highlighted carriers wins less (62-78%, out/mystery_sweep.log, 500 rounds/size): the highlight pulls it into
   chases that end at the board.
2. **The night's length never mattered** (300-480 s gave identical results): every round ended by kills or an
   unmask well before. Chapters are not needed for pacing.
3. **Make the unmask safe (torch slows the killer, 40 studs / 2 s) and innocents win 100%**, in 23-45 s. Even
   needing 2-3 clues per crossed-off suspect, and a weaker torch slow (0.7-0.8), innocents win 94-100% in about
   1 minute (out/mystery_quick2.json, quick3.json).
4. **Why it flips:** a witness (someone who saw a kill or the killer on all fours) knows, and an unmask that works
   turns that knowledge straight into a win. The unmask either fails (killer dominates) or ends the game
   (innocents dominate); there's no middle, so no setting balances it.

## What it means for the design

The round needs the unmask to **start the climax, not end the game**: unmasked, the monster is revealed to all
and gets a last chance (escape through the front doors, or keep killing against a short clock) while the gang
must trap it. And the board, not a single witness, should decide when an unmask is possible.

## Money and players (econ_model.py)

At 30 minutes played per player per day, 20,000 peak concurrent players means about 600,000 daily players. A
median-retention Roblox game (GameAnalytics 2026: D1 10.3%, D7 1.6%) needs about 337,000 new players every day
to hold that; a top-1% game (D1 22.2%, D7 9.1%) about 79,000. At that size, with 1-3% of daily players buying
about 150 Robux, the game earns about $72k-$215k a month after Roblox's 30% and DevEx ($0.0038/Robux).
Retention decides how many new players you need; minutes played and payers decide the money.
