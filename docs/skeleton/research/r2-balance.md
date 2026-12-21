# R2 balance: tuning the v2 round with a Monte Carlo sim (2026-11-23)

- Sim: `docs/skeleton/sim/skeleton_sim_v2.py` (new; the v1 script `bonked_sim.py` is untouched).
- Outputs: `docs/skeleton/sim/out/v2_*.json`.
- Rules simulated: `docs/skeleton/rules-v2.md`.

## 1. Recommended values

Only **one** value scales with lobby size: the kill cooldown. The second allowed slot is not needed.

| Value | Recommended | Scales with lobby size? | Rules-v2 / v1 value |
|---|---|---|---|
| Kill cooldown (also restarts after every meeting) | **4 players: 5 s. 5 players: 25 s. 6–7 players: 35 s. 8–12 players: 40 s** | **YES** (the only one) | TUNE (v1: 25 s / 15 s) |
| Bad Bone win rule | **3 skeletons out (clonked or fired). No 1-vs-1 exception** | no | TUNE (v1: 1 vs 1) |
| Night length to sunrise | **165 s** (2:45 on the clock; it pauses in meetings) | no | TUNE (v1: 210 s) |
| Print fade on mess | **30 s** | no | 8 s |
| Messy floor | **a third** of the floor | no | about a third (kept) |
| First clonk unlocks | 20 s | no | 20 s (kept) |
| Bone-dust patch | about 20 studs; holds prints until the meeting | no | kept |
| Play Dead | once per night, up to 15 s | no | kept |
| Bell | 1 per round, any time | no | kept |
| Meeting | 45 s, plus a 3 s splash and a 4 s cannon card | no | kept |

Per-size cooldown, written out:

| Players | 4 | 5 | 6 | 7 | 8 | 9 | 10 | 11 | 12 |
|---|---|---|---|---|---|---|---|---|---|
| Kill cooldown (s) | 5 | 25 | 35 | 35 | 40 | 40 | 40 | 40 | 40 |

**The win rule, for a 10-year-old, in one line:** "If 3 skeletons get knocked out, by clonks or by the cannon, the Bad Bone wins."

- At 4 players, "3 out" means every innocent. The last one left has to hide until sunrise.
  - A 1-vs-1 meeting can never fire anyone (it is always a 1–1 tie), so the game can skip meetings at 2 living.
- At 5 players, "3 out" is the same as 1 vs 1.
- At 6–12 players, it means the Bad Bone wins with 3 to 9 skeletons still standing. That is a fixed goal the HUD can show as 3 bone icons.

**Why this rule, not 1 vs 1 or "living ≤ K":**
- 1 vs 1 cannot work at 7+ players. Every removal costs about one 52 s meeting, so the round runs out of clock long before 1 vs 1. The killer won 14% at 7 players under the rules as written (4% with the new numbers), and 0% at 10–12 under both (section 3).
- A "living ≤ K" table does work. With a 150 s night, the best K at every size from 5 to 12 was n − 3 (sim `explore`). That is the same thing as "3 out", said as one number instead of a table.
- "3 out" does not scale, so it costs none of the 2 scaling slots.

**Why the cooldown looks odd (5 s at 4 players, 40 s at 12):**
- "3 out" asks the same 3 removals at every size. Small lobbies are harder for the killer: at 4 it has to remove all 3 innocents, and at 5 it has to reach 1 vs 1.
- Big lobbies are easier for it. Votes get less accurate with more suspects, so more innocents get fired (0.63 per round at 12 players, 0.33 at 4), and every one counts toward the 3. The detective also has more suspects to sort through. So the cooldown grows with size.

**Why the fade moved from 8 s to 30 s:**
- At 8 s the detective saw odd prints in only 47–53% of rounds. The target is ≥70%.
- r2-taste says to turn one knob only (fade or mess). Fade 30 s with the mess left at a third gives 77–82%.
- A longer fade also makes most prints old by the time they are found, so the detective sees *that* the Bad Bone passed, not *who* it was. That kept first accusations under the cap.

## 2. Results per lobby size (recommended design)

40,000 rounds per size (`out/v2_final.json`). Win-rate noise is about ±0.5 points (2 standard errors). "Wall" = role card + night + meetings. Add up to 27 s for the lobby (≤15 s) and results (≤12 s).

| Players | Bad Bone wins | Detective saw odd prints | First accusation right | Median wall | p90 wall | Clonks | Meetings | Innocents fired | Detective clonked | Ends: sunrise / cannon / 3 out |
|---|---|---|---|---|---|---|---|---|---|---|
| 4 | **46.6%** | 77.1% | 33.9% | 3:05 | 4:32 | 1.81 | 1.21 | 0.33 | 62% | 31 / 22 / 47 |
| 5 | **47.9%** | 81.1% | 28.0% | 3:18 | 4:32 | 1.64 | 1.42 | 0.57 | 43% | 24 / 28 / 48 |
| 6 | **46.4%** | 82.3% | 24.7% | 3:29 | 4:32 | 1.59 | 1.49 | 0.57 | 34% | 26 / 27 / 46 |
| 7 | **49.7%** | 82.2% | 23.2% | 3:21 | 4:32 | 1.62 | 1.52 | 0.59 | 30% | 21 / 29 / 50 |
| 8 | **47.9%** | 81.9% | 20.6% | 3:19 | 4:32 | 1.55 | 1.53 | 0.62 | 24% | 20 / 32 / 48 |
| 9 | **49.2%** | 82.2% | 18.7% | 3:20 | 4:32 | 1.57 | 1.56 | 0.63 | 21% | 19 / 32 / 49 |
| 10 | **48.8%** | 82.1% | 17.6% | 3:18 | 4:32 | 1.55 | 1.57 | 0.63 | 19% | 18 / 33 / 49 |
| 11 | **48.3%** | 82.0% | 16.8% | 3:19 | 4:32 | 1.53 | 1.58 | 0.63 | 17% | 18 / 34 / 48 |
| 12 | **47.1%** | 81.8% | 16.7% | 3:19 | 4:32 | 1.51 | 1.60 | 0.63 | 15% | 18 / 35 / 47 |
| **Target** | 40–55% | ≥70% | ≤35% | about 3–4 min | ≤5 min | | | | | |

All five targets pass at all nine sizes.

Notes:
- **p90 is 4:32 at every size by construction:** 3 s card + 165 s night + two 52 s meetings. Only a round that reaches sunrise after 3 meetings goes past 5 min (5:24 max). That is 1% of rounds at 4 players and 3% at 12.
- **The tight one is the 4-player first accusation: 33.9% against a 35% cap.** At 4 players the detective has only 2 others to choose from, so even a blind claim is right half the time. Several ±50% behaviour shifts push it to 35–39% (section 4).
- "First accusation right" counts all rounds. Given that the detective accuses at all, they are right 43–65% of the time (53–65% at 4–5 players, 43% at 12).
- The detective claims at least once in 39–53% of rounds. A claimer is a priority target (2.5× weight).
- Fake piles get found ("SIKE!") 0.1 times per round at 4 players and 1.5 times at 12. The killer uses Play Dead to dodge a sighting in 14–28% of rounds.

## 3. Why the old numbers fail (`out/v2_baseline.json`, 10,000 rounds per size)

| Players | Rules as written (1v1, night 180, cd 25, fade 8) | 1v1, night 240, cd 15 | Recommended but 1 vs 1 | Recommended but fade 8 |
|---|---|---|---|---|
| 4 | 69% win, saw 47% | 77%, saw 45% | 74%, saw 72% | 48%, saw 49% |
| 6 | 32%, saw 55% | 57%, p90 5:47 | 16% | 48%, saw 53% |
| 8 | 4%, saw 56% | 30%, p90 7:16 | 0.4% | 49%, saw 51% |
| 10 | 0.1%, p90 6:12 | 11%, p90 8:04 | 0% | 51%, saw 48% |
| 12 | 0%, p90 6:31 | 2%, p90 8:23 | 0% | 49%, saw 47% |

- The rules as written repeat the v1 problem: sunrise or the cannon ends rounds before the Bad Bone gets anywhere near 1 vs 1.
- Making the night longer and the cooldown shorter helps the killer, but the round blows the 5-minute limit before 1 vs 1 becomes reachable at 9+ players.
- With 8 s prints the win rates are fine, but the detective sees odd prints in only about half of rounds.

## 4. Sensitivity: every behaviour value at ×0.5 and ×1.5

38 behaviour values × 2 = 76 runs, 5,000 rounds per size (`out/v2_sensitivity.json`). Probabilities are capped at 0.99. A "fail" is one target missed at one lobby size. With 5,000 rounds, a reading of 35% can be ±1.3 points of noise.

**62 of 76 shifts pass every target at every size.** Seven values matter:

| Shift | What breaks | Lobby sizes |
|---|---|---|
| Hunting time ×0.5 (killer finds a lone victim in 10 s, not 20 s) | Bad Bone wins 58–74% | all |
| Hunting time ×1.5 (30 s) | Bad Bone wins 29–39% | all |
| 4 zones instead of 8 (players bunch up) | Win 67% at 4 (and a 2:34 median), 56% at 5, 29–38% at 10–12 | 4, 5, 10–12 |
| Skip votes ×0.5 (0.23: kids vote more) | Win 56–59% | 7–12 |
| Skip votes ×1.5 (0.68: kids skip more) | Win 35–38% | 6, 8–12 |
| Killer avoids mess ×1.5 (75% of mess steps dodged) | Saw odd prints 63–67% | all |
| Sighting rate ×0.67 (t_see 135 s) | Saw odd prints 68% | 4 only |
| Sighting rate ×2 (t_see 45 s) | First accusation right 39% | 4 only |
| Following the crowd's suspect ×1.5 (f_crowd 0.57) | Win 56% | 12 only |
| acc2 ×1.5, t_view ×1.5, d6 ×0.5, avoid ×0.5, p_k_dodge ×0.5 | First accusation right 35% (noise-level) | 4 only |

Values that barely matter (all targets still pass): witness rate, the detective's search weight, self-reports, every Play Dead value (how many play dead, how findable fakes are, the SIKE delay, victim weight), the Bell values, every claim and counter-claim value, the detective's accuracy at 1 and 3 suspects, how close others stand to a trail, trust after a bad call, and following a witness.

**Can the one scaled value fix the big shifts?** (`out/v2_recover.json`, a fresh cooldown per size picked from 0–75 s):
- Hunting ×0.5: yes. Use cooldowns of 30 / 50 / 60 s; every size lands at 45–48%.
- 4 zones: yes, but the table flips (4p 25 s, 12p 0 s). The *shape* of the cooldown table depends on how players spread out, which the sim can only guess.
- Skip ×0.5 and ×1.5: yes, with cooldowns of 5–60 s and 5–35 s.
- Hunting ×1.5: yes at 5–12 players (cooldowns of 5–25 s). **Not at 4 players:** even a 0 s cooldown only gives 33%. The fallback is to let 4-player lobbies also win at 1 vs 1, with a 55 s cooldown. The sim gives 55% wins but 2:25 median rounds (`out/v2_candidates.json`, design D).
- Killer dodges 75% of mess: raising the fade to 40 s puts sightings back to 70–75%. The fade is the right knob for this.

**Verdict:** the design is robust to everything except three things: how fast a killer can catch a lone skeleton, how players spread over the map, and how often kids skip a vote. All three are fixed by re-fitting the cooldown table after the first playtest, without new rules. The one exception is a 4-player lobby with slow hunting.

## 5. Which target to relax

None has to be relaxed for the recommended design. If playtests disagree with the model, relax **"first accusation right ≤35%" at 4 players to ≤40%**:
- With 2 suspects, a coin-flip claim is right 50% of the time. The cap is close to what chance alone gives, and 6 of the 76 shifts already touch it.
- Holding it costs more than it gains. The levers that lower it (a shorter fade, less mess) also cut "saw odd prints", which is the target the detective's fun depends on.

## 6. Behaviour values (the model's guesses)

| Value | Default | Why |
|---|---|---|
| `t_hunt6` | 20 s | Mean time for a killer with the cooldown ready to find and catch a lone skeleton at 6 players. Same as v1. Pickups spread players out, but there are no chores pinning them in place. |
| `zones` | 8 | The museum's 8 zones. Lone players = m(1−1/8)^(m−1). |
| `avoid` | 0.5 | The killer dodges half of the mess it would cross. |
| `avoid_cost` | 1.5 | Hunting time × (1 + 1.5 × avoid × mess) = 1.25 at the defaults. Detours cost time. |
| `p_witness6` | 0.08 | Chance a clonk is seen at 6 players (v1 value). It rises with more players (19% at 12): no crowd cover and no closets. |
| `d6` | 15 s | Scream to report, with 5 searchers; faster with more. v1 used 20 s, but v2 has no chores to finish first. |
| `det_find_w` | 1.5 | The detective rushes to screams, because the dust trail is their best clue. |
| `t_see` | 90 s | Mean time between live odd-print sightings with no dodging, a third mess and an 8 s fade. Rate ∝ mess × (1 − avoid) × fade. Estimate: about 8% of the time a fresh trail is in view, in about 8 s episodes. |
| `t_view` | 4 s | The killer is still in sight if the newest print is under 4 s old (about 80 studs at 20 studs/s). |
| `q_near` | 0.15 | Each other skeleton is near the trail's end with this chance, which makes them a suspect too. |
| `p_dir`, `dir_frac` | 0.3, 0.5 | Killer out of sight: 30% of the time the trail's direction still rules out half of the others. |
| `acc1..3`, `acc_noinfo` | 0.9, 0.7, 0.45, 0.15 | Chance the detective claims and names someone with 1, 2, 3 or more suspects (v1). |
| `p_pd` | 0.5 | Half of innocents play dead once a night. Each fake pile is found at half a real pile's rate and costs 4 s of search. Someone playing dead is 2× likelier to be clonked. |
| `p_k_dodge` | 0.5 | A killer about to be pinned (≤2 suspects left) plays dead to dodge it, once a night. |
| `p_counter`, `p_fake_claim` | 0.4, 0.08 | The killer counter-claims when the detective names them, and sometimes fake-claims first (v1). |
| Voting | v1 | `lift` 1.5, `f_crowd` 0.38, `p_skip` 0.45, `f_det` 0.55, `f_witness` 0.6, `trust_hit` 0.3. In v1, with no detective, this gave Among Us-like meetings: 6–9% right, 33–39% wrong, 55–58% nobody fired. |

## 7. Assumptions and weak spots

Assumptions:
- Hazards are constant between events. Kills, sightings, finds and bells are drawn as exponentials (as in v1).
- The kill cooldown restarts in full after each meeting. All piles, fake piles, prints and dust are cleared at a meeting.
- The night clock pauses in meetings. Wall time counts the 3 s role card, the night, and 52 s per meeting. There is no early meeting end.
- Auto-notes mean the detective never forgets a clue: their suspect list only ever shrinks, across meetings.
- Pickups are not modelled one by one. They are folded into how spread out players are.
- No one leaves or goes AFK. There is no voice coordination beyond the vote model.

Known weak spots:
1. **Hunting speed is the biggest unknown. ±50% moves the win rate by 8–27 points.** Measure it in the first playtest: seconds from "cooldown ready" to the clonk, per lobby size. Then re-fit the cooldown table (`mode_explore4` or `mode_recover` do this in minutes).
2. **The isolation model treats players as spreading out independently.** Real players clump or scatter. That changes the *shape* of the cooldown table, not just its level.
3. **The vote model is borrowed from v1** and has never been checked against chat-locked kids. Skip rate is the voting value that matters most.
4. **The detective is a rate, not a player.** A sharp detective could camp a mess patch or tail people and be much stronger than modelled. The 4-player accusation cap would break first.
5. **A 30 s fade is only modelled as "older trails".** If long trails turn out easy to follow, accusations will rise. The fallback is a 24 s fade: sightings stay at 71–77% at 4–12 players (`out/v2_explore4.json`).
6. **Play Dead is modelled as small effects:** 2× victim weight, a 4 s SIKE delay, and the killer's dodge. The sim says it hardly moves balance. Its real cost may be confusion or griefing, which no sim captures.
7. **The 4-player last stand** (1 innocent vs the Bad Bone until sunrise) uses the normal hunt model with one target. Playtest that it feels fair, not hopeless.

## 8. How to reproduce

From `docs/skeleton/sim/` (Python 3.13, standard library only, uses every CPU core):

```
python -I skeleton_sim_v2.py final       # recommended design, 40k rounds/size   -> out/v2_final.json      (~2 min, 4 cores)
python -I skeleton_sim_v2.py baseline    # rules as written + contrasts          -> out/v2_baseline.json   (~2 min)
python -I skeleton_sim_v2.py sens        # 38 values x {0.5, 1.5}                -> out/v2_sensitivity.json (~12 min)
python -I skeleton_sim_v2.py recover     # re-fit the cooldown under big shifts  -> out/v2_recover.json    (~5 min)
python -I skeleton_sim_v2.py candidates  # 4 near-final designs                  -> out/v2_candidates.json (~3 min)
python -I skeleton_sim_v2.py explore4    # night x fade x per-size cooldown grid -> out/v2_explore4.json   (~2 min)
python -I skeleton_sim_v2.py all         # baseline + final + sens
```

- The design under test is `RECOMMENDED` in the script. Behaviour values are in `BEHAVIOUR`. Seeds are fixed, so reruns match exactly.
- `explore`, `explore2` and `explore3` are the earlier search grids (win threshold K, the "3 out" rule, mess × fade). Their outputs are kept as `out/v2_explore*.json`.
