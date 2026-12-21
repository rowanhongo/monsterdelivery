# Skullduggery: gameplay review (killer, detective, small lobbies)

Review date: 2026-11-26. Read: HANDOFF.md (through the third playtest fixes), rules-v2.md, round_design_numbers.md, config/Night.luau, services/Night (init, abilities, gun), the v3 sim. Treated as current: untimed wall crawl (Z on/off), untimed invisibility (X, usable while crawling, screech + pulse on exit, 0.5 s before a kill).

Claims about other games are marked **[verified: source]** or **[unverified]**.

## 1. Why it isn't fun yet

The museum, torch, mirror and darkness are strong. The round loop is the weak part. In order of blame:

1. **Death sends you to the lobby for the rest of an 8-minute night.** The first kill can come at 20 s. In a 4-player night the first victim can sit in the courtyard for 7 minutes. In small lobbies, where every death is a quarter of the server, this is the single biggest fun drain. (services/Night `out()` calls `LoadCharacter` into the lobby.)
2. **Innocents have almost nothing to do.** Three hold-E tasks of 6-9 s add up to about 25 s of work in 480 s. Tasks only refill the torch and don't touch the win: sunrise is a fixed clock. Once tasks are done, the best play is to stand somewhere safe. A game where waiting is the best move feels flat.
3. **The night is too long for the lobby sizes you will actually get.** 8 minutes was chosen to learn the map, but the sim's killer finishes in about 4 minutes, and 2-4 players in a 300 x 215 museum with 11 areas rarely meet. Long empty stretches feel like dead time, not tension.
4. **The killer is almost never seen.** Night sight, red outlines through exhibits, untimed invisibility and untimed crawl mean innocents get no sightings. Meetings then have nothing to argue over except the detective's check. Deduction without evidence is a coin flip.
5. **The stress meter does nothing against untimed invisibility.** `abilities.luau hide()` switches off every Highlight on the body, the stress glow included. An invisible killer never glows. The one anti-camping rule is cancelled.
6. **The numbers are stale.** The 4p 64% / 5p 59% killer win rates come from a sim with route checks and prints, a 3-stud kill and no abilities. The Mafia check, 6+4-stud kill, invisibility and the gun hunt are all unsimulated.

## 2. Killer kit

**Untimed crawl alone: fine.** It can't kill from the wall and moves at 12 (walk is 42), so it's a slow ambush and scouting tool. Add a small cost to dropping off: **0.75 s after landing before a kill**. Otherwise drop-and-kill from a ceiling is instant and the victim can't react.

**Untimed invisibility: not balanced.**
- The screech gives no real warning. At WalkSpeed 42 the killer covers 21 studs in the 0.5 s unveil, and the kill reaches 6 + 4 studs of leeway. An innocent has no defence in deduction. A gunner has to turn and hit within about 0.5 s, minus ping (Studio shows ~250 ms).
- It also kills the stress glow (above), and it denies every sighting the meetings need.

What counterplay is left today: the body still collides and still takes raycasts (only Transparency changes), so a blind shot at a screech can land. Doors still swing and creak for an invisible killer. Keep both; they're good.

**Recommended invisibility numbers:**
- A **20 s pool**: it drains while invisible and refills 1 s per 1.5 s visible, so it's full again after 30 s. If the user insists on "untimed", keep the rest of this list and it still works.
- **Speed 0.65x while invisible** (27 studs/s).
- **Unveil 1.0 s** (was 0.5). The screech is heard to 40 studs. Walk speed during the unveil is half.
- **A torch beam within 12 studs shows a faint shimmer** (an outline at 0.85 transparency). This makes the torch a defence and gives the battery a reason to matter.
- **No entering invisibility while the stress glow is on**, and a glow forces the killer out. Stress fills 1.5x while invisible.

**Crawl and invisibility together:** an invisible ceiling camper with outlines on everyone below has no counterplay. **Never allow both at once in live.** In Studio, keep all four for testing.

**One per night or a fixed kit:** keep **one per night, announced**, but as a **draft: draw 2, the killer picks 1**. round_design_numbers.md already suggests this, and it cuts dud nights. Never repeat the same ability twice in a row on a server. Log the win rate per ability, and pull or tune any that stays outside 40-55%. Spirit (the teleport) is the safest one to make permanent for everyone later, since it adds pace and no hiding.

## 3. Lobby sizes

**What comparable games do:**
- **MM2:** one Murderer, one Sheriff, the rest Innocents; innocents = players minus 2, so a 2-player round is Murderer vs Sheriff. **[verified, one secondary source: rblxguide.com MM2 roles guide]** Rounds are up to about 3 minutes. **[verified: rowatcher / sportskeeda guides]** If the Sheriff dies or shoots an innocent, the gun drops for any innocent to grab. **[verified: bloxodes, cited in round_design_numbers.md]**
- **Flee the Facility:** rounds start at 3-5 players, with computers needed scaling to match. **[verified, one source: op.gg wiki; sources conflict on max size]**
- **Piggy:** a bot Piggy replaces a human Piggy who leaves (since Feb 2020), and there's a Bot mode. **[verified: Piggy fandom wiki]** That it fills empty lobbies automatically is **[unverified]**.
- **Among Us:** ghosts keep doing tasks that count toward the crew's win. **[verified: Among Us wiki Guide:Ghost]**
- **Survive the Killer** (1 vs all, exits open late) and **Breaking Point:** small-lobby rules **[unverified; nothing found]**.

**2 players: the gun hunt is right in principle** (it's MM2's own 2-player case), but as built it is degenerate. Both players know the roles. The gunner wins at sunrise, so the best play is to camp the Storeroom (one door, short-reach, creaks) facing the door for 8 minutes. Change it to:
- A **4-minute night**.
- The gunner must **finish 4 tasks and then reach the Foyer front doors** to escape (a Flee the Facility-style objective). Shooting the killer still wins. **Time running out = the killer wins.** This forces movement.

**3 players: no friendly fire removes all deduction.** Each gunner can't tell which of the other two is the killer, but a wrong shot costs nothing, so shooting everyone you meet is optimal. Change it to:
- **MM2 rules: one secret Sheriff with the flintlock**, one unarmed innocent, one killer.
- Shooting the innocent **drops the gun at the Sheriff's feet** and **stuns the Sheriff for 3 s**.
- The unarmed innocent can pick the gun up.
- 4-minute night, the same escape objective for whoever is left.

**4-5 players: meetings don't carry enough information yet.** At 4 players the killer needs all 3 others out. One misvote plus two kills ends it, and with no sightings a vote is close to a coin flip. Two options:
- **Recommended:** extend the MM2 Sheriff mode to 4-5 players (the secret Sheriff is the detective; no meetings). Start meetings and the Mafia check **from 6 players**.
- **Or** keep meetings at 4-5 but fill the lobby to 6 with the Studio bots as innocents. They're built, and bots are cheap kill fodder, though they vote skip and are easy to spot.

## 4. Dead players

Don't send them to the lobby.
- **They stay in the museum as ghosts:** invisible to the living, flying, passing through walls, in ghost-only chat.
- **They can spectate any living player**, the killer included. Ghosts already know nothing that matters once they're out, and the living can't see their chat.
- **Ghost coins at the full rate**, so dying costs no doubloons (rules-v2 planned this). This removes the reason to quit.
- **One ghost task type that helps a little but reveals nothing:** each ghost task finished takes 5 s off the night (Among Us shows ghost tasks work).
- **A "back to lobby" button** for anyone who wants to leave.
- The killer's own death ends the round anyway, so no killer ghosts.

## 5. Top 5 changes (ranked by impact for effort)

1. **Ghosts instead of the lobby.** High impact, medium effort. Spectate, ghost chat, full-rate coins, each ghost task −5 s off the night, a lobby button.
2. **Fix invisibility.**
   - A 20 s pool (refill 1 s per 1.5 s), speed 0.65x, unveil 1.0 s with a 40-stud screech.
   - A torch shimmer within 12 studs.
   - No invisibility while glowing, and the glow forces the killer out. Stress fills 1.5x while invisible.
   - No invisibility while crawling in live. 0.75 s after a crawl drop before a kill.
   - Low effort, high impact.
3. **Tasks move sunrise, and the night shrinks.** Low effort, high impact.
   - The night base becomes **6:00** at 4+ players.
   - Each living player gets **5 tasks of 4-6 s**, and each finished task takes **8 s off the night**. With 5 innocents, all tasks done takes 200 s off.
   - Innocents now have a reason to move, and moving is what exposes them to the killer.
4. **Small-lobby rules.** Medium effort, high impact for a new game.
   - **2 players:** a 4-minute gun hunt with an escape objective (4 tasks, then the front doors); time running out = the killer wins.
   - **3-5 players:** one secret Sheriff flintlock. Shooting an innocent drops the gun and stuns the shooter 3 s. 8 s reload. No meetings.
   - **6+:** meetings and the Mafia check.
5. **Draft and measure the killer ability.** Low effort, medium impact.
   - Draw 2, the killer picks 1; announced; no repeat twice in a row.
   - Log the winner, reason, ability, player count and round length every night in analytics.
   - Re-run the sim with the Mafia check and 6+4-stud kill before trusting any win rate. Target 40-55% at each size, 45-55% for the 2-3 player gun hunt.

Not changed: the 35 s cooldown, the 70 s stress, the 6-stud kill and the night sight all look sensible once invisibility stops cancelling the glow.

## Sources
- MM2 roles and 2-player case: https://rblxguide.com/games/murder-mystery-2/updates/mm2-roles-guide
- MM2 round length: https://rowatcher.com/news/what-is-murder-mystery-2-a-guide-to-roblox-s-legendary-social-deduction-game
- Flee the Facility player counts: https://op.gg/sv/roblox/wiki/flee-the-facility/guides
- Piggy bot replacing a leaving Piggy: https://piggy.fandom.com/wiki/Player_(Gamemode)
- Among Us ghost tasks: https://among-us.fandom.com/wiki/Guide:Ghost
- MM2 gun drop, Among Us defaults: see round_design_numbers.md
