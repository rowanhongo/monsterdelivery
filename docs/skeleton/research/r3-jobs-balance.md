# R3 balance: night jobs and the job board (2026-11-23)

- Sim: `docs/skeleton/sim/skeleton_sim_v3.py` (new). `skeleton_sim_v2.py` is untouched.
- With jobs switched off, v3 gives exactly the same numbers as v2, round for round (checked at 4, 8 and 12 players).
- Outputs: `docs/skeleton/sim/out/v3_*.json`.
- Rules read: `rules-v2.md`, the decisions block at the top of `draft-v2.md`, and `research/r2-balance.md`.

## 1. Recommended values

The job board alone cannot hit every target with the allowed knobs. It makes the detective's first accusation right too often at 4 and 5 players (38%), whatever the cooldown, fade or mess. So there are two packages.

- **Option B (recommended):** the allowed knobs, plus the job board shows times **rounded to 15 s** ("0:45", "1:00", "1:15"). It passes every target at every size. The 4-player first accusation lands right on the cap (35.2%, within noise of 35%).
- **Option A (allowed knobs only):** exact times on the board. Win rate, prints, p90 and median all pass. The first accusation is 38% at 4 and 5 players, and right at the cap at 6 (35.0%).

| Value | Option B (recommended) | Option A (exact times) | Developer's current value |
|---|---|---|---|
| Kill cooldown, 4 players | **5 s** | 5 s | 5 s |
| 5 players | **25 s** | 20 s | 25 s |
| 6 players | **30 s** | 25 s | 35 s |
| 7 players | **35 s** | 30 s | 35 s |
| 8 players | **40 s** | 35 s | 40 s |
| 9 players | **40 s** | 35 s | 40 s |
| 10–12 players | **10 s** | 5 s | 15 s |
| Job board times | **rounded to 15 s** | exact | (new) |
| Night | 165 s (kept) | 165 s | 165 s |
| Print fade | 30 s (kept) | 30 s | 30 s |
| Mess | a third (kept) | a third | a third |
| Win rule | 3 out at 4–9, 4 out at 10–12 (not touched) | same | same |

Why only the cooldown moves:
- Fade and mess barely move the first-accusation number (section 3). They mostly move "saw odd prints". Fade 30 s with a third mess keeps prints at 76–82%, so neither needs to change.
- The night stays at 165 s. A shorter night makes 4-player and 10–12-player rounds shorter than 3 minutes. A longer one is not needed.

Why the cooldowns drop at 10–12 players:
- The job board helps the innocents. With the developer's 15 s cooldown and jobs on, the Bad Bone wins only 35–38% at 10–12.
- Big lobbies have the most cleared innocents (about 6 per round at 12), so the crowd's votes land on the Bad Bone more often.

## 2. Results per lobby size

40,000 rounds per size. Win-rate noise is about ±0.5 points. "Wall" is the role card, the night and the meetings. The lobby and results screens add up to 27 s more.

**Option B** (`out/v3_final_option_b.json`):

| Players | Bad Bone wins | Saw odd prints | First accusation right | Median wall | p90 wall | Clonks | Meetings | Innocents fired | Innocents cleared by the board | Win if it fakes jobs / just hunts |
|---|---|---|---|---|---|---|---|---|---|---|
| 4 | **48.1%** | 76.6% | 35.2% | 3:00 | 4:32 | 1.85 | 1.22 | 0.32 | 0.3 | 44% / 53% |
| 5 | **46.0%** | 80.4% | 31.2% | 3:16 | 4:32 | 1.65 | 1.43 | 0.54 | 0.6 | 42% / 50% |
| 6 | **47.9%** | 81.6% | 27.7% | 3:19 | 4:32 | 1.63 | 1.50 | 0.56 | 0.8 | 45% / 51% |
| 7 | **48.0%** | 81.8% | 25.6% | 3:20 | 4:32 | 1.60 | 1.53 | 0.58 | 1.0 | 45% / 51% |
| 8 | **46.1%** | 81.8% | 22.9% | 3:17 | 4:32 | 1.54 | 1.53 | 0.60 | 1.2 | 44% / 49% |
| 9 | **47.8%** | 82.2% | 20.2% | 3:19 | 4:32 | 1.56 | 1.57 | 0.62 | 1.4 | 45% / 50% |
| 10 | **46.3%** | 78.6% | 21.6% | 3:18 | 4:43 | 2.10 | 1.92 | 0.74 | 2.0 | 44% / 49% |
| 11 | **46.1%** | 78.7% | 21.0% | 3:18 | 4:44 | 2.06 | 1.94 | 0.74 | 2.2 | 44% / 48% |
| 12 | **43.7%** | 78.5% | 19.6% | 3:17 | 4:46 | 2.01 | 1.95 | 0.74 | 2.5 | 42% / 46% |
| **Target** | 40–55% | ≥70% | ≤35% | about 3–3.5 min | ≤5 min | | | | | |

**Option A** (`out/v3_final.json`):

| Players | Bad Bone wins | Saw odd prints | First accusation right | Median wall | p90 wall | Innocents cleared by the board | Win if it fakes jobs / just hunts |
|---|---|---|---|---|---|---|---|
| 4 | **46.4%** | 76.5% | **38.1%** (fails) | 2:57 | 4:32 | 0.8 | 42% / 50% |
| 5 | **45.9%** | 79.3% | **37.6%** (fails) | 3:04 | 4:32 | 1.6 | 43% / 49% |
| 6 | **47.6%** | 79.8% | 35.0% (at the cap) | 3:06 | 4:32 | 2.2 | 45% / 50% |
| 7 | **46.2%** | 80.3% | 34.0% | 3:07 | 4:32 | 2.7 | 44% / 49% |
| 8 | **45.4%** | 80.8% | 30.0% | 3:07 | 4:32 | 3.3 | 43% / 48% |
| 9 | **47.0%** | 80.9% | 27.2% | 3:10 | 4:32 | 3.8 | 45% / 49% |
| 10 | **45.3%** | 75.9% | 28.1% | 2:58 | 4:31 | 4.7 | 44% / 46% |
| 11 | **44.5%** | 76.1% | 27.0% | 2:59 | 4:32 | 5.3 | 43% / 46% |
| 12 | **43.0%** | 76.5% | 25.8% | 3:00 | 4:32 | 5.8 | 41% / 45% |

What the board does (developer's design, same seeds, 20,000 rounds per size, `out/v3_base.json`):

| Players | Win, milk pickups → jobs | First accusation right, pickups → jobs |
|---|---|---|
| 4 | 47.0% → 46.3% | 33.0% → 37.5% |
| 6 | 46.6% → 40.1% | 24.3% → 35.6% |
| 8 | 48.4% → 42.5% | 20.8% → 29.7% |
| 10 | 44.4% → 38.0% | 20.1% → 29.6% |
| 12 | 41.7% → 35.4% | 18.3% → 27.1% |

- The board costs the Bad Bone 5–7 points at 5–12 players. At 4 it is a wash, because jobs also make victims easier to find.
- The board raises the detective's first accusation by 4–11 points. The detective crosses cleared skeletons off its list, so it claims with fewer suspects.
- **Rounding the times to 15 s** means a clear needs a bigger gap between zones. Clears drop to about 40% of what they were. That cuts the first accusation by 3–8 points and gives the Bad Bone 2–5 points back (`out/v3_board_round.json`). Rounding to 30 s cuts clears to almost none, and the "you were across the museum" moment disappears, so 15 s is the better step.

Notes:
- p90 is 4:32 at most sizes: 3 s card + 165 s night + two 52 s meetings. In Option B, at 10–12 players, p90 rises to 4:43–4:46 because rounds there have more meetings.
- The tight cells are the 4-player first accusation (35.2% in B) and the 4- and 10–12-player medians in A (2:57–3:00).
- **Faking jobs is worse for the Bad Bone than just hunting, by 2–9 points.** Each fake job before a clonk costs 12 s of hunting. A job in the pile's own zone also looks suspicious. Only a fake job done right *after* the clonk, while the cooldown runs, pays. An "all after the clonk" killer wins 46–51% under Option A, about 1 point better than a pure hunter (`out/v3_strategy.json`). Expert killers will learn this, and it stays inside the band.
- A Bad Bone who never fakes jobs shows a gap at every scream. A faking one shows a gap at 24–43% of meetings with a scream.

## 3. How the tuning was found

- `tune` (`out/v3_tune.json`): fade 20/24/30/36 s × mess 0.30/a third/0.40 × cooldown 0–45 s, per size, 4,000 rounds each.
  - At 4 players, the first accusation was 34–41% in every cell that kept the win rate in band and prints at ≥70%. At 5 players it was 33–40%, and the low end only comes with a 60% win rate or 2:30 rounds.
  - A lower fade or less mess lowers the first accusation by only 1–2 points, and it takes prints below 70% at 10–12 players first.
- `refine` (`out/v3_refine.json`): a narrow cooldown grid at 10,000 rounds for the three best fade/mess pairs. Fade 30 s with a third mess was as good as any, so it stays.
- `refine15` (`out/v3_refine15.json`): the same grid with times rounded to 15 s. That gave the Option B table.
- The first accusation rises slowly with a longer cooldown (longer rounds mean more meetings), so the cooldown cannot buy it back either.

## 4. Sensitivity: every behaviour value at ×0.5 and ×1.5

53 values (15 new job values + the 38 from v2) × 2 = 106 runs, 4,000 rounds per size. Probabilities are capped at 0.99. At 4,000 rounds a reading can be ±1.5 points of noise. A shift counts as breaking something below if it takes the win rate outside 40–55%, prints below 70%, p90 over 5 min, the median outside 2:48–3:35, or the first accusation over 35% *and* 2+ points above the default.

**Option B** (`out/v3_sensitivity_option_b.json`): 94 of 106 shifts break nothing. **None of the 15 job values breaks anything.** The only flags are the 4-player first accusation wobbling around 35–36% and the 4-player median around 2:58, both at the default's own edge.

**Option A** (`out/v3_sensitivity.json`): 87 of 106 shifts break nothing new. The 4–5-player first accusation fails in the default and in almost every shift.

The 15 job values, Option B (win range over 4–12 players; highest first accusation):

| Value | ×0.5 | ×1.5 |
|---|---|---|
| `job_hop` | 45–49%, ≤34% | 44–50%, ≤36% |
| `job_start` | 45–48%, ≤36% | 44–48%, ≤35% |
| `job_idle` | 43–49%, ≤34% | 46–50%, ≤35% |
| `p_job_skip` | 45–49%, ≤35% | 44–50%, ≤34% |
| `read_win` | 44–49%, ≤36% | 44–48%, ≤36% |
| `p_board` | 47–50%, ≤35% | 44–48%, ≤35% |
| `w_clear` | 44–50%, ≤36% | 45–49%, ≤36% |
| `w_gap` | 44–49%, ≤36% | 43–48%, ≤35% |
| `w_scene` | 44–50%, ≤36% | 43–49%, ≤35% |
| `p_alibi` | 47–50%, ≤34% | 41–47%, ≤34% |
| `t_k_job` | 45–51%, ≤35% | 41–46%, ≤35% |
| `p_k_after` | 43–47%, ≤36% | 44–50%, ≤36% |
| `p_k_same` | 44–49%, ≤35% | 44–49%, ≤35% |
| `job_iso` | 43–47%, ≤34% | 45–50%, ≤36% |
| `p_det_board` | 44–50%, ≤35% | 43–49%, ≤36% |

Every "highest first accusation" above 35% is the 4-player lobby, within noise of the default's 35.2%. The full rows, per size, are in the JSON.

In Option A, one job value does break something: **`p_det_board` ×1.5** (the detective uses the board 75% of the time) takes the first accusation to 35–42% at 4–8 players.

Extreme cases (Option A cooldowns, 20,000 rounds per size, `out/v3_strategy.json`):

| Case | Bad Bone wins | First accusation right |
|---|---|---|
| Nobody reads the board | 49–55% | 17–34% |
| Everyone reads it, the detective too | 39–44% | 30–46% |
| Jobs don't make players easier to find (`job_iso` 0) | 40–45% | 26–38% |
| Milk pickups instead of jobs, same cooldowns | 48–55% | 17–33% |

The old values still matter most, as in v2:

| Shift | What breaks (Option B) |
|---|---|
| Hunting time ×0.5 / ×1.5 | Win 50–75% / 31–39%, all sizes |
| 4 zones instead of 8 | Win 66% at 4, 56–57% at 5–6, 28–38% at 10–12 |
| Skip votes ×0.5 / ×1.5 | Win 56% at 9 / 37–39% at 7–9, p90 5:24 at 10–12 |
| Killer dodges mess ×1.5 | Prints 61–67%, all sizes |
| Sighting rate ×0.67 | Prints 68–69% at 4 and 10–12 |
| Sighting rate ×2 | First accusation 38–39% at 4–5 |
| Witness rate ×1.5 | Win 37–40% at 10–12 |
| Crowd following ×0.5 | p90 5:01–5:06 at 10–12 |

All of these are fixed by re-fitting the cooldown table after the first playtest, as in v2. The board does not add a new weak spot of that size.

## 5. Which target to relax

With Option B, none needs relaxing. The 4-player first accusation sits at the cap, as it did in v2 without jobs (33–34%).

If the developer wants exact times on the board (Option A), relax **"first accusation right ≤35%" to ≤40% at 4–5 players.** At 4 players the detective has only 2 suspects, so a blind claim is right half the time. The board gives the detective a real, fair clue. That is the job board working, not a bug.

## 6. New behaviour values (the model's guesses)

| Value | Default | Why (one line) |
|---|---|---|
| `job_hop` | 9 s | One zone is about 150 studs, and Roblox's default walk speed is 16 studs/s. |
| `job_start` | 5 s (mean) | Kids head for the first job almost at once, because jobs pay coins. |
| `job_idle` | 20 s (mean) | Between jobs, kids wander, chase coins, look at exhibits and chat. All 3 jobs are done by about 1:40. |
| `p_job_skip` | 0.1 | About 1 in 10 innocents ignore jobs (new, AFK-ish, or just running around). |
| `read_win` | ±15 s | The meeting says "scream 40 s ago". Kids match a job to that by eye, to about a quarter of a minute. |
| `p_board` | 0.5 | Half the time, the board shapes the crowd's suspect and each random vote. Many kids won't open it. |
| `w_clear` | 0.25 | A skeleton the board puts across the museum keeps a quarter of its usual suspicion. Kids don't fully trust logic. |
| `w_gap` | 2.0 | "Where were you? No job!" doubles suspicion for each scream with no job near it. |
| `w_scene` | 1.5 | A job in the pile's own zone at the scream time puts you at the scene: a milder bump. |
| `p_alibi` | 0.5 | Half of Bad Bones fake jobs. The rest just hunt. This is the strategy mix. |
| `t_k_job` | 12 s | A fake job before a clonk costs a short walk plus 3 s at the station. |
| `p_k_after` | 0.5 | Half of fake jobs are done right after the clonk, when the cooldown is running and it is free. |
| `p_k_same` | 0.4 | 40% of fake jobs are in the pile's own zone. The rest are one zone over. Walking further breaks the alibi window. |
| `job_iso` | 0.3 | The killer finds a lone target up to 30% faster while everyone still has jobs, because stations are fixed and known. Players with jobs left are 1.3× likelier victims. |
| `p_det_board` | 0.5 | Half the time, the detective crosses board-cleared skeletons off its suspect list at a meeting. |

Design values: 3 jobs, 3 s at a station, 8 zones on a 2-row grid (the museum's two wings). `board_round` is the display rounding (0 or 15 s).

## 7. Assumptions and weak spots

How the board is modelled:
- **Cleared** means the board shows a job in a zone too far to walk from the pile in the time between the job and the scream. It is permanent, because there is only one Bad Bone. The Bad Bone can never be cleared: it was at every clonk.
- **Gap** means no job within ±15 s of a scream. **At the scene** means a job in the pile's zone within ±15 s.
- With 15 s rounding, a clear needs the walk to beat the gap plus 15 s, and "around the scream" widens to 15 s.
- The crowd's suspect and random votes are re-weighted. Claims, witnesses and the killer's own vote work as in v2.
- A fake job planned for after a clonk does not happen if a meeting comes first.

Assumptions:
- The pile's zone is random. The model does not track where idle players stand. Only the job log places them.
- Job times run on the night clock and do not reset after meetings.
- Doing jobs does not take the detective's eyes off the mess. Stations do not make piles faster to find.
- Voters do not discount a detective claim against a cleared skeleton. The killer does not pick victims to stop them clearing others.
- There is no suspicion for "did no jobs all night", only for gaps at screams.
- Everything else is as in r2-balance section 7.

Weak spots:
1. **How much kids read the board is the biggest new unknown.** From nobody to everyone, the win rate moves by about 10 points and the first accusation by up to 12. Measure it in the first playtest: how often the board is opened during meetings, and how often the cannon fires a "gap" player.
2. **The detective's use of the board drives the first accusation.** If detectives use it every meeting, Option A breaks at 4–8 players. Option B holds.
3. **The killer's best strategy is "fake a job right after the clonk".** It is free, and in the model it is about 1 point better than pure hunting. The model only gives the killer three plain choices (no job, a job just before, a job just after). If playtests show a cleverer alibi trick, re-check.
4. **The 2-row zone grid is a guess.** The real museum's walking distances set how often a clear happens. Feed the real zone-to-zone walk times into `hops()` once the map exists.
5. **Hunting time, how players spread out, and the skip rate still matter most** (section 4). Re-fit the cooldown table after the first playtest, as in v2.
6. **The 4-player lobby is on the edge everywhere:** first accusation at the cap, median about 3:00.

## 8. How to reproduce

From `docs/skeleton/sim/` (Python 3.13, standard library only, uses every CPU core; times are for 4 cores):

```
python -I skeleton_sim_v3.py base         # developer's design, pickups vs jobs, 20k/size   -> out/v3_base.json          (~2 min)
python -I skeleton_sim_v3.py tune         # fade x mess x cooldown grid, jobs on             -> out/v3_tune.json          (~15 min)
python -I skeleton_sim_v3.py refine       # narrow cooldown grid, exact times, 10k           -> out/v3_refine.json        (~5 min)
python -I skeleton_sim_v3.py refine15     # narrow cooldown grid, 15 s rounding              -> out/v3_refine15.json      (~3 min)
python -I skeleton_sim_v3.py final        # Option A, 40k/size                               -> out/v3_final.json         (~2 min)
python -I skeleton_sim_v3.py final15      # Option B, 40k/size                               -> out/v3_final_option_b.json (~2 min)
python -I skeleton_sim_v3.py board_round  # Option A cooldowns, times exact / 15 s / 30 s     -> out/v3_board_round.json   (~3 min)
python -I skeleton_sim_v3.py strategy     # killer strategy and board-reading extremes       -> out/v3_strategy.json      (~6 min)
python -I skeleton_sim_v3.py sens         # 53 values x {0.5, 1.5}, Option A                  -> out/v3_sensitivity.json   (~15 min)
python -I skeleton_sim_v3.py sens15       # same, Option B                                    -> out/v3_sensitivity_option_b.json (~15 min)
```

- Option A is `RECOMMENDED` in the script (cooldowns `CD_REC`). Option B is `OPTION_B` (cooldowns `CD_B`, `board_round` 15).
- Behaviour values are in `BEHAVIOUR`. The job values are listed in `JOB_SENS`.
- `DESIGN["jobs"] = False` gives the v2 round exactly. Seeds are fixed, so reruns match.
