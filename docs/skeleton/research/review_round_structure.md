# Review: round structure, pacing and the deduction loop (2026-11-26)

This review covers round structure, pacing, the social loop and retention. A second reviewer is covering the killer's abilities and small lobbies. I read HANDOFF.md (through the third playtest), rules-v2.md, the r1/r2 research, `config/Night.luau`, and `services/Night` (init, meeting, detective, tasks). Claims about other games that I could not check are marked UNVERIFIED.

## 1. Why it doesn't feel fun yet

**The killer's side is built. The deduction side isn't.** The killer has four abilities, night sight, outlines, a stress meter and an instant kill. The innocents have a torch, three hold-E tasks and private coins. Most of what was meant to give innocents information is still missing: footprints on mess, play dead, the Bone Cannon, the job board, the evidence lines and ghosts. What's left is a hide-and-seek game with a vote stuck on the end.

**Meetings carry no information.** The meeting header says "BODY REPORTED · by X" and nothing else (`controllers/Night/meeting.luau`). It doesn't say which room the body was in, when the scream was, or who was near it. rules-v2 promised evidence lines ("the pile's zone, who found it, and how many seconds ago the scream was"), but they aren't built. With nothing to reason from, the honest vote is SKIP. Bots always skip. So a typical meeting is 65 s of standing in a ring that ends with "Nobody was voted out." That's the one moment that should be the most fun, and right now it's the dullest.

**Innocents have almost nothing to do.** Three tasks of 6–9 s each add up to about 22 s of an 8-minute night. Coins are now private, so they no longer pull players into the same rooms. In MM2, shared coins are why innocents cross paths. Players drift apart in the dark, and nobody has a reason to be anywhere in particular. Without a reason to be somewhere, nobody can be suspicious for being somewhere else.

**The night is too long for one fixed clock.** The sim says the killer usually wins or loses by about 4 minutes. The 8-minute clock mostly makes things worse for the losing side:
- The killer kills, then has 35 s of nothing to do.
- An unfound body means no meeting.
- A player killed at 0:40 sits in the lobby for 7+ minutes.

**Death means being sent to the lobby.** This is the worst retention problem in the build. Among Us's own developers admitted it ("dead and bored", r1-retention §3). There's also a leak. Dead players in the lobby can type in the same text chat as the living, because nothing filters it: there's no `TextChannel` or `ShouldDeliverCallback` code outside the trap chat block. A dead player can simply type the killer's name.

**Meetings depend on someone finding a body.** The museum is dark, the map is about 300×215 studs, and players walk at 42. Bodies get missed. Missed bodies mean long silent stretches followed by a sudden loss. Pacing is decided by luck, not by the design.

## 2. The acts proposal

**What's good about it (most of it):**
- **A fixed rhythm.** Players always know the next talk is at most 90 s away. That fixes the dark-map problem of bodies nobody finds.
- **Meetings happen whether a body is found or not**, so the detective's one check per meeting is guaranteed to come round.
- **Each act becomes a mini-round** with its own tension curve: "who survives Act 2?" It's easy to film and easy to explain.
- **It matches Mafia/Werewolf's night/day loop**, which kids already know from Roblox Mafia games and from Breaking Point's table rounds (Breaking Point's exact rules are UNVERIFIED; searches turned up nothing clear).

**What doesn't work: revealing only the count, not who.**
- **It can't hold.** Everyone is moved to a ring in the Foyer, the tiles show who is alive, nameplates show over heads (and go red on a body), and there are 4–12 players. Anyone can see who is missing in about two seconds. To hide the name you'd have to hide identity itself, and then the vote can't work.
- **Mafia, Werewolf and Town of Salem all reveal who died.** Town of Salem also reveals their role and last will. The dead person's identity is the main clue: who was last with them, and who had a grudge.
- **Keep the mystery somewhere else:**
  - Reveal **who** died.
  - Reveal **where** only if the body was found.
  - An unfound body reads "FEMUR IS MISSING". That's funny, and it rewards whoever finds and reports bodies.

**Cons of acts compared with reports:**
- **A kill at 0:85 and a kill at 0:05 look the same** unless the game tells players when the scream happened. So scream times must be shown.
- **If the killer could finish the round inside one act, meetings would be bypassed.** The 35 s cooldown already prevents this (at most about 2 kills an act).
- **Report-driven meetings still matter.** Keep reporting as a way to **end the act early**. The "I found a body!" moment is worth keeping.

**A shield in real time.** In Mafia the doctor saves someone at night. In Among Us, the Guardian Angel is a *dead* crewmate who protects a living player for a short time. Sources disagree on the defaults (one says a 30 s shield on a 60 s cooldown, another says a few seconds). A blocked kill is announced at the next meeting (UNVERIFIED in detail: the wiki fetch failed; from search snippets). **Make ghosts the shield-givers.** That one rule fixes "dead and bored" and adds the creator's shield, with no new role card:
- Each ghost can place **one shield per act** by tapping a living player while spectating. Only **one shield can be up at a time**, first come first served, so three ghosts can't lock the killer out.
- **Nobody sees the shield**, not even the player wearing it.
- **When the killer tries to clonk a shielded player:**
  - a CLANG plays;
  - the victim is told "SOMEONE TRIED TO CLONK YOU";
  - the killer is frozen for 1.5 s;
  - the kill cooldown restarts;
  - the next meeting says "A shield broke in the CAFÉ".
- Then the victim can claim "it was Ulna!". It's their word against the killer's, which is good drama.
- The shield ends when the act ends.

## 3. The recommended structure (deduction round, 4+ players)

**A night is up to 4 acts of 90 s each**, with the clock stopped during meetings.

**Act**
- First kill at 15 s into Act 1. Each later act starts with the kill cooldown fresh at 20 s, so nobody can be clonked as the ring breaks up.
- Cooldown 35 s. The stress meter stays.
- A body report, or the one bell, ends the act early.

**Meeting (the act's end), 50 s at most**
- **NEWS (8 s).** For each death: the victim, the room if the body was found (or "MISSING"), and the scream time ("0:52 into the act"). Plus any broken shield and its room. The detective's check result shows on their tiles.
- **TALK (17 s).** Each player taps the room they were in. The pins are shown on the map; anyone can lie. The job log also shows: who finished a task where, and at what act time. Jobs are real, timestamped alibis. The killer does jobs too, so the log only rules people out, which is how deduction should work.
- **VOTE (25 s).** It ends as soon as everyone has voted. A tie or a skip plurality sends nobody out. The result shows "WAS / WAS NOT the killer" with the Bone Cannon.
- **Total:** 4 acts plus 3 meetings is 6 min of play and about 9 min at most; the median should be around 5–6 min (sim it).

**Wins**
- **The killer wins** when enough others are out: 3 at 4–5 players, 4 at 6–8, 5 at 9–12 (the 9–12 number is new and needs the sim).
- **The innocents win** by voting out the killer, or by surviving to the end of Act 4 (sunrise).
- If the killer leaves, the innocents win.

**What is never revealed:** the detective's identity, check results (only the detective sees them), and who placed a shield.

**Scaling**
| Players | Mode | Acts | Out to win | Notes |
|---|---|---|---|---|
| 2 | Gun hunt | 2 × 90 s, no meetings | All | The gun hunt is fine as a duel; the shorter clock means no 5-minute stand-offs |
| 3 | Gun hunt | 3 × 90 s | All | Ghost shield on (the first dead player gets to shield) |
| 4–6 | Deduction | 4 | 3 (4–5), 4 (6) | The detective's check result is held to the *next* meeting, or 2–3 checks solve a 4-player game outright |
| 7–12 | Deduction | 4 | 4 (7–8), 5 (9–12) | Live check result; ghosts will often have shields up, so playtest the killer's win rate |

## 4. Retention and meta

- **Death must not mean the lobby.** Ghosts should spectate the living, follow the killer once dead, chat only with other ghosts on a dead-only text channel, place shields, and collect ghost coins. All of this is in r1-retention §7, and none of it is built.
- **Requeue in 15 s or less.** The results card should show coins and XP earned, "your killer chance next round: 18%", and progress to the next cosmetic.
- **Pay out for actions, not for sitting there:**
  - finishing tasks;
  - a correct vote;
  - finding a body;
  - a shield that saved someone;
  - surviving each act.
  - Cap the total per round (MM2 caps at 40/50).
- **The payoff moments are missing.** These are the clips players share, and the reason to want the killer role and its cosmetics:
  - a kill animation (right now the victim simply vanishes);
  - the Bone Cannon;
  - "WAS NOT the killer";
  - play dead's "SIKE".
- **Don't add roles yet.** The ghost guardian is the only one worth adding now; the role card only gets one new line. GGD's 40+ roles didn't stop its decline (r1-retention).
- **Friends and private servers** where the host picks the killer (r2-fun Q1). Co-play makes sessions 1.9× longer, according to Roblox's own figure.
- **Meetings must work with no text chat.** Room pins, the job log, accuse fingers and the news line all do. Many kids can't use chat (Roblox's age checks), so a meeting that needs typing is a dead meeting.

## 5. Top 5 changes, ranked by impact for the effort

1. **Meeting news plus the job log** (small effort, highest impact). Show the victim, the room or "MISSING", the scream time, and a timestamped list of tasks done this act. This turns votes from coin flips into reasoning. The data is already on the server (task completion is server-checked, and so is the kill position).
2. **Ghosts instead of the lobby, with a dead-only chat channel** (medium effort). This removes the worst retention problem and closes the ghosting leak. It's also the base for #3.
3. **Acts: 90 s, at most 4, a report ends one early, 50 s meetings** (small to medium). It's mostly a change to the night loop in `services/Night/init.luau` and to the meeting timings. Sim it at 4–12 players, then playtest.
4. **The ghost shield** (small once #2 exists). The creator's shield idea, realised in a way that also fixes the dead.
5. **Payoff moments: the Bone Cannon ejection and a 1 s kill animation** (medium). They're the reason to play, to clip and to come back. Play dead comes next once these land.

Leave these alone for now: more killer abilities, more lobby-size tuning, and more rooms. The killer's side is ahead. Make the innocents' side catch up first.

## Sources
- [Among Us Wiki: Guardian Angel guide](https://among-us.fandom.com/wiki/Guide:Guardian_Angel)
- [ProGameGuides: How Guardian Angels work](https://progameguides.com/among-us/how-do-guardian-angels-work-in-among-us/)
- [ScreenRant: Guardian Angel guide](https://screenrant.com/among-us-guardian-angel-role-guide-tips-tricks/)
- [Breaking Point on Roblox](https://www.roblox.com/games/3339266704) (rules not described there)
- Internal: research/r1-retention.md, research/r2-fun.md, research/round_design_numbers.md
