# Rules v2: the settled round (2026-11-23)

This file is the single source for the round rules. Draft v2 and the balance sim both read from it. Any value marked TUNE is set by the sim.

**TUNE values, set by `research/r2-balance.md`:**
- Night: 165 s.
- Prints fade after 30 s (not 8).
- Mess: a third of the floor.
- Kill cooldown: 5 s at 4 players, 25 s at 5, 35 s at 6–7, 40 s at 8–12. This is the only value that scales with lobby size.
- The Bad Bone wins when 3 skeletons are out (clonked or fired).

**The user's change, 2026-11-23:** the Bad Bone needs 4 out at 10–12 players, and the kill cooldown at 10–12 becomes 15 s. In the sim the killer wins 42–45% at those sizes.

## Locked by the user (unchanged)
- Everyone is a skeleton. Exactly one killer and one detective per round; everyone else is innocent.
- The detective sees footprints, and the killer's footprints look different. The detective can never prove the role.
- Comedy comes first.

## Changes from v1, and why
| v1 | v2 | Why |
|---|---|---|
| "Bonker" / "Inspector" | **Bad Bone** / **Detective** | "bonk" is British slang for sex, and "Bonked!" already exists on Roblox. "Detective" is the user's own word |
| Monocle button, 3 s view, cooldowns | **Passive:** the detective always sees prints, but only on mess | One rule that explains itself; no button on the phone |
| Crowd cover | **Cut** | It made the killer's prints plain, which broke the locked rule |
| Red killer prints | A **drag-scrape** shape in a glow colour none of the 12 tints use | Red clashed with the player tint RED |
| Closets (vents) | **Cut**. Play Dead is the escape trick instead | It copied Among Us |
| 3 chores plus a sunrise bar | **Instant pickups plus a fixed night clock** | It copied Among Us, and 5–8 s holds are slow on a phone |
| Ghost chores push sunrise | Ghost pickups pay **coins only** | Ghosts never affect the living |
| Monocle drops on death | **Cut**: a dead detective means no detective | Picking it up would prove who the new detective is |
| Bell 1–2, 45 s lock | **1 Bell per round, usable at any time** | One set of numbers |
| Per-lobby-size numbers everywhere | At most **2 numbers scale** with lobby size (sim picks which) | Simpler |
| Haunted manor | **The Bone Museum after closing** | MM2 already has a Mansion map; the museum is bright and plays all year |
| New player guaranteed the killer | **A player's first round is always innocent** | Newcomers can't carry the key role |

## The round
1. **Lobby (≤15 s)** in the museum foyer. Each player sees their own killer chance. The round starts at 2+ players; 2–3 players play the gun hunt (see HANDOFF, "Round, killer and economy design agreed", 2026-11-25).
2. **Role card (3 s).** The host, Big Rex (the T-Rex skeleton), reads it out in one line. The detective's card shows a demo of odd prints.
3. **Night.** A plain countdown to sunrise, when the museum doors open (TUNE: length). The clock pauses during meetings.
   - **Pickups** (milk bottles) spawn around the map. Collecting is instant and pays coins. They spread players out and don't affect the clock.
4. **CLONK.** Instant, on a target within 6 studs. It first unlocks at 20 s (TUNE: cooldown).
   - The scream is heard across the map with no location.
   - The victim collapses into a bone pile. Every pile looks the same, including a dead detective's.
5. **Footprints.**
   - **Mess:** sand (Egypt), puddles (Ocean Hall), dust (Storeroom), spilled milk (Café), and so on. Everyone can see where the mess is. About a third of the floor is messy (TUNE).
   - Every skeleton leaves prints on mess. Only the detective can see them.
   - Everyone's prints are plain bone-white. The Bad Bone's are a drag-scrape in the glow colour.
   - Prints fade after 8 s (TUNE).
   - **A clonk spills bone dust** around the pile (about 20 studs). Prints on bone dust stay until the meeting, so the killer always leaves a trail away from a kill.
   - When the detective sees odd prints, an auto-note is written ("1:20, odd prints, EGYPT").
   - All prints and dust are wiped at every meeting.
6. **PLAY DEAD.** Anyone, the killer included, can collapse into a fake pile once per night, for up to 15 s.
   - Reporting a fake pile shows a "SIKE!" splash and no meeting.
   - A fake pile can be clonked for real.
7. **Report** a pile, or ring the one **Bell** in the Dino Hall.
8. **Meeting (45 s).**
   - The game writes the evidence lines itself: the pile's zone, who found it, and how many seconds ago the scream was.
   - Live finger-votes: tapping a portrait points a bony finger at that player.
   - **CLAIM DETECTIVE:** anyone can claim, the killer included. A claimer may drop one zone pin on the meeting map. Claiming reveals the real detective's auto-notes only to the detective.
   - Then Quick Words, text chat and voice for whoever has them.
9. **Bone Cannon.** The most-voted player is fired. A tie or a skip plurality ejects nobody, and players who don't vote count as skip.
   - The card reads "X WAS / WAS NOT THE BAD BONE". It never reveals the detective.
   - The fired bones stay stuck in the whale skeleton for the rest of the round.
10. **Death.** A 3 s "who got you" replay plays. Then you're a ghost: spectate, ghost chat, and ghost pickups for coins.
11. **End.**
    - **Innocents win** by firing the Bad Bone, or at sunrise. At sunrise every living skeleton freezes in an exhibit pose.
    - **The Bad Bone wins** when the living players drop to the win threshold (TUNE; v1 was 1 vs 1).
    - If the Bad Bone leaves, the innocents win with full rewards. If the detective leaves, the round has no detective.
12. **Results (≤12 s), then requeue.** A player who joins mid-round spectates until the next round.

## Role draw
- Each player's killer chance is visible to them. It grows each round they aren't picked, and nobody is the killer twice in a row.
- A player's first round is always innocent.
- The detective is drawn from players who were innocent last round. AFK players are skipped.
- In private servers the host may pick the killer and the detective.
- Role chance is sold as a 2× killer-chance developer product, 15 R$ (the user, 2026-11-25). The normal and boosted chance are shown before buying, and it is hidden where paid random items are restricted.

## Sim targets
- The Bad Bone wins 40–55% of rounds at every lobby size from 4 to 12.
- The detective sees odd prints at least once in ≥70% of rounds.
- The detective's first accusation is right in ≤35% of rounds.
- A round's median wall time is about 3–4 min, and p90 is ≤5 min.
- At most 2 values scale with lobby size.
