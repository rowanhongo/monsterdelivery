# Skullduggery: round numbers research

Research date: 2026-11-25. Question set: coin economy, killer pacing, exposure timers, random killer abilities, detective perks and succession, for an 8-minute night with 2 to 12 players.

Every number taken from a source carries its URL. Anything marked **[unsourced]** is my own estimate or memory and should be checked or simulated (`docs/skeleton/sim`) before it is trusted. Most Roblox numbers come from community guides, not developers; Fandom wikis (MM2, Among Us, DbD English) refused automated fetches, so their figures are cited through mirrors and guides.

Conflicts with `rules-v2.md` that this brief has to resolve:
- rules-v2 starts a round at 4+ players; the brief now says 2+. Section 3 has a 2-3 player "duel" set.
- rules-v2 says at most two numbers scale with lobby size. My recommendation scales only **kill cooldown** and **stress timer**. The coin cap is a per-player formula, not a tuned table.
- rules-v2 has the scream map-wide with no location, a 45 s meeting, the clock paused during meetings, one Bell per round, and a first clonk unlock at 20 s. The numbers below keep all of those.

---

## 1. Coins and collectibles in comparable games

### Murder Mystery 2 (Roblox)
| Fact | Value | Source |
|---|---|---|
| Coin bag cap per round | 40 standard, 50 with Elite (499 R$) | https://allthings.how/murder-mystery-2-how-to-farm-coins-fast-best-method/ , https://progameguides.com/roblox/how-to-farm-coins-in-roblox-murder-mystery-2/ , https://bloxodes.com/wiki/murder-mystery-2 ("Coin bag limit raised to 50") |
| The standard bag has been buffed over time, so 40 may be out of date | guide warning | https://progameguides.com/roblox/how-to-farm-coins-in-roblox-murder-mystery-2/ |
| Spawns | "across the map each round", "in waves", first in "hot zones"; the count does **not** depend on lobby size | https://allthings.how/murder-mystery-2-how-to-farm-coins-fast-best-method/ (sources disagree; others say small servers help) |
| Private servers spawn no coins | anti-farm rule | https://allthings.how/murder-mystery-2-how-to-farm-coins-fast-best-method/ |
| Murderer and Sheriff collect coins | yes; the murderer is the slowest farmer | https://allthings.how/murder-mystery-2-how-to-farm-coins-fast-best-method/ |
| 35-40 coins per round is "routine" for a dedicated farmer | guide claim | same |
| Number of spawn points per map, active coins at once, respawn rate, time to fill a bag | **not found in any source**. From memory, a farmer fills the bag in roughly 2-3 min of a ~3 min round **[unsourced]** | none |
| Round length | not stated by any MM2 source found. About 3 min from memory **[unsourced]**. A different game (Chillz's MM2) runs up to 3 min | https://www.sportskeeda.com/roblox-news/how-play-chillz-s-murder-mystery-2 |
| Gun drop | if the Sheriff dies, or shoots an Innocent, the gun drops and any Innocent can grab it and become the Hero | https://bloxodes.com/wiki/murder-mystery-2 , https://rolearn.dev/guides/murder-mystery-2/ |

### Survive the Killer (Roblox)
- Collectibles are **loot items** sold at round end for coins, for example Golden Pocket Watch = 20, Tire = 3. https://bloxodes.com/wiki/survive-the-killer/loot , https://progameguides.com/roblox/how-to-get-coins-and-gems-fast-in-roblox-survive-the-killer/
- Killers earn coins per kill (doubled in 2x events). https://allthings.how/?p=355357
- The round is time-limited, and exits open near the end for an escape window (a built-in late-round pressure spike). Length not given. https://bloxodes.com/wiki/survive-the-killer

### Flee the Facility (Roblox)
- Round up to **15 min**. Survivors start **15 s** before the Beast. https://ofzenandcomputing.com/flee-the-facility-guide-for-beginners/
- Computers needed = survivors + 1 spawned, or 3/4/5 needed for 3/4/5 players (sources conflict). An exit takes **12 s** to open. Same source.
- Credits: hack **6**, first rescue **20**, escape **25** (guide). Beast: **25** credits and 200 XP per freeze. https://ofzenandcomputing.com/flee-the-facility-guide-for-beginners/ , https://flee-the-facility.fandom.com/wiki/Beast
- Flee has no free-roaming coins. Money comes from the objective, which is a useful contrast: there, rewarded actions are the actions that move the round forward.

### Other "collect to arm yourself" precedents
- Garry's Mod *Murder*: bystanders collect clues around the map, and enough clues grants a weapon. https://wiki.facepunch.com/gmod/gamemodes/Murder
- Minecraft murder-mystery variants: 10 gold buys an innocent a bow, the murderer pays 20 gold for a compass, and gold spawns at about 6 per 30 s (one map). https://www.curseforge.com/minecraft-bedrock/maps/murder-mystery-the-kingdom . The Hive cut bow access because it was "too strong for the Murderer". https://updates.playhive.com/murder-mystery-balance-patch-2Re1uo . A 10-coin weapon was argued to be too fast, with 15 proposed. https://forum.playhive.com/t/increase-amount-of-coins-needed-to-get-zapper/3848

**Takeaway:** in MM2 coins are pure meta-currency, and their gameplay job is to spread innocents out into lonely spots. Keep Skullduggery's doubloons that way (rules-v2 already says pickups "spread players out"). Don't let them buy in-round power. The Hive's bow trouble shows how quickly that warps the killer's odds.

---

## 2. Killer pacing in comparable games

### Among Us (defaults from the GameOptionsData protocol doc)
https://github.com/roobscoob/among-us-protocol/blob/master/07_miscellaneous/01_the_structure_of_the_gameoptionsdata_object.md
| Setting | Default |
|---|---|
| Kill cooldown | **45 s** |
| Discussion time | **15 s** |
| Voting time | **120 s** |
| Emergency meetings | **1 per player** |
| Emergency cooldown | **15 s** |
| Impostor vision | **1.5x** crewmate |
| Impostors | 1 (host-set, usually 2 at 10 players) |

- Range: kill cooldown 10-60 s in 2.5 s steps. Discussion 0-120 s, voting 0-300 s, emergency cooldown 0-60 s. https://among-us.fandom.com/wiki/File:Options_screenshot_outdated.png (via search; Fandom blocks fetch)
- Community standard for **10 players / 2 impostors: 22.5 s kill cooldown**. https://sportskeeda.com/esports/news-among-us-recommended-settings-streamers-use , https://progameguides.com/among-us/best-settings-for-among-us . 25-30 s, kept longer than the emergency cooldown: https://digitaltrends.com/gaming/best-settings-for-among-us . 30 s: https://gameranx.com/features/id/209614/article/among-us-use-these-settings-for-a-perfectly-balanced-game-community-settings-you-should-use/
- A meeting puts everything back on cooldown. https://www.shacknews.com/article/120611/how-to-call-an-emergency-meeting-among-us
- Implied pace: 2 impostors with 22.5 s cooldowns can make roughly one kill per ~11 s of killer-time across the lobby, but real kill intervals are far longer because they need isolation. In practice the cooldown is a **ceiling**, and isolation is the true limit **[unsourced: an observation, not data]**.

### Dead by Daylight: pressure on both sides
- **Endgame Collapse**: a **2 min** timer, triggered by an opened exit gate or the hatch being closed by the killer. It runs at **half speed** while a survivor is downed, hooked or caged, so the maximum is **4 min**. It never stops. https://deadbydaylight.wiki.gg/wiki/Endgame_Collapse . At launch (2019) it was 3 min. https://www.gamerevolution.com/news/527823-dead-by-daylight-endgame-collapse
- **Anti-facecamp meter** (7.3.0, Sep 2023): fills while the killer stays near a hooked survivor, faster when closer and slower when other survivors are near. When full, the survivor self-unhooks with **15 s** Endurance. https://www.sportskeeda.com/esports/dead-daylight-patch-7-3-0-official-notes-killer-updates-new-features-map-improvements , https://forums.bhvr.com/dead-by-daylight/kb/articles/409-developer-update-september-2023
- 9.3.0 escalation: the fill speed is **1x for 0-10 s, 2x for 10-20 s, 4x past 20 s**, with the base rate cut about 50% and the zone widened to **20 m** (from 16). https://forums.bhvr.com/dead-by-daylight/kb/articles/527-9-3-0-ptb-patch-notes . The anti-camp meter is off during the Endgame Collapse. https://mein-mmo.de/en/dead-by-daylight-has-had-a-problem-with-campers-for-years-finally-presenting-the-solution,986500
- Lesson: the anti-camp meter punishes **degenerate inaction near a victim**, not idleness in general, and it **escalates in steps** rather than flipping on at one cliff.

### Games that expose an idle killer
- **Garry's Mod *Murder***: a murderer who goes too long without a kill gets **fog rendered around them**. The convar `mu_murderer_fogtime` is "the time in seconds it takes for a Murderer to show fog for no kills, 0 to disable" (Version 11, Dec 2013). https://steamcommunity.com/sharedfiles/filedetails/changelog/187073946?p=1 (via search; Steam rate-limited the fetch). The default value was **not found [unsourced]**; I remember it as being around 3-4 min, unverified. This is the direct ancestor of Skullduggery's stress meter.
- **Town of Salem**: no idle-killer penalty found. https://town-of-salem.fandom.com/wiki/Strategies
- **Among Us**: no exposure mechanic. Pressure comes from task progress (crew task win) and sabotage timers **[unsourced: general knowledge]**.
- Roblox "Breaking Point" / "Murder Party": nothing found on exposure mechanics.

### What timers work (synthesis)
1. **Cooldown about 40-55% of the needed average kill interval.** Among Us 10p/2imp at 22.5 s with ~8 kills needed in a typical 8-12 min game fits this **[unsourced arithmetic]**.
2. **Pressure timers escalate in stages** (DbD 1x/2x/4x, Collapse half-speed) rather than one hard cliff.
3. **Pressure pauses or slows while the "good" thing is happening** (Collapse slows while a survivor is hooked). For Skullduggery: stress pauses during meetings and while the killer is chasing within 15 studs of a target.
4. **A late-round spike** (STK exits opening, the DbD Collapse) keeps the last minute from being a stall.

---

## 3. Recommended numbers (8-minute night)

**Kill requirement.** rules-v2 lets the Bad Bone win when the living players drop to the threshold. At 12 players the threshold of killer + 1 means 10 kills in about 480 s of night, which is one every ~48 s on average if nobody is ejected. At 6 players it is 4 kills, about one per 120 s.

### Lobby-scaled (the two scaling numbers)
| Players | Kills to win | Kill cooldown | Stress timer (time without a kill before exposure) |
|---|---|---|---|
| 2-3 (duel) | 1-2 | 30 s | 120 s |
| 4-5 | 2-3 | 30 s | 105 s |
| 6-7 | 4-5 | 27.5 s | 90 s |
| 8-9 | 6-7 | 25 s | 75 s |
| 10-12 | 8-10 | 22.5 s | 60 s |

- The first clonk unlocks at **20 s** (keeps rules-v2). The cooldown resets after a meeting, as in Among Us.
- Cooldown anchored on Among Us's 22.5 s community setting for 10p, and on its 45 s default as the ceiling. Stress ≈ 1.25-1.5x the needed average kill interval at large lobbies, so a killer on pace never sees it. **[unsourced: derived]**

### Stress and exposure (fixed)
- Stress starts filling only once the cooldown is **ready** (a killer can't be punished while unable to kill).
- It **pauses** during meetings and while the killer is within 15 studs of an innocent who isn't in a meeting (the hunt counts as activity, like DbD's "survivor near" slowdown).
- **Stage 1 at 70%**: a faint bone-rattle loop audible within 20 studs. It is deniable but gives a warning.
- **Stage 2 at 100%, EXPOSED**: a glow in the glow colour, visible **only to players with line of sight** (it does not show through walls), for **20 s** or until the next clonk, whichever comes first. The killer then gets **half** the stress timer before they can be exposed again (escalation, DbD-style).
- Exposure never names the killer in a meeting. It only makes them visible when seen. Witnesses still have to argue the case.

### Kill sound and hearing
- Everyone: the scream is map-wide with no location (rules-v2).
- **Detective**: hears the **zone** of a scream if it is within **2 room-hops** on the room graph (the room itself plus adjacent rooms plus one more), otherwise only a direction arrow. Define this by room graph, not studs. Stud distance through museum walls feels arbitrary. "2x distance" stated in room hops means the detective learns *which wing*, not *who*.

### Detective path inspect
- **1 inspect per meeting, at most 3 per night.** The detective picks one living player and sees that player's **zone sequence over the last 90 s of night** before the meeting (the clock pauses in meetings, so this is 90 s of play), shown as a list of zones with times, e.g. "Egypt 0:40 → Café 0:15 → Storeroom 0:35". It is not an exact line.
- 90 s rather than 120 s because a 120 s window covers about 25% of the whole night and nearly always contains the kill, which makes a single inspect too decisive in small lobbies. At 10-12 players, 120 s is safe **[unsourced: needs sim]**.
- Meeting frequency comes from reports plus **1 Bell per night** (rules-v2). Expected 2-4 meetings per 8 min night **[unsourced estimate]**.

### Torch battery
- Battery is measured in seconds of light. **Start 150 s, cap 210 s.** Drain is 1/s while the torch is on and 0 while off.
- A task takes **8-12 s** and gives **+60 s**. A ghost-free task respawns in its room **45 s** after completion.
- A player who wants light the whole 480 s night needs about 5-6 tasks. One who toggles sensibly needs about 3. That is the target: tasks are the reason to split up. **[unsourced: derived]**
- At 0 the torch flickers (a 2 s burst every 6 s), so a player is never fully blind and can still find a task.
- The killer's night vision covers only its current room. Its own torch should drain the same way, or a killer who never needs batteries stands out.

### Coins (doubloons)
- **Bag cap: 40** (MM2 parity). If a pass raises it, **50** to match Elite.
- **Spawn points per map: 80+** (at least 2.5x the maximum active, so positions aren't memorised) **[unsourced]**.
- **Active at once: 8 + 2 × living players, at most 30.**
- **Respawn**: whenever below the cap, spawn one coin every **max(1.5 s, 12 s ÷ living players)** at a random point not within 30 studs of a living player.
- Target: a focused collector fills 40 in about **5-6 min** of the 8 min night, so filling the bag competes with tasks and safety **[unsourced: derived; MM2 fill time not documented]**.
- **The killer collects** (as in MM2), with the same cap, so collecting is never a tell. Ghosts collect ghost coins (rules-v2).
- Private and VIP servers: **no doubloons**, MM2-style anti-farm.

### Duel (2-3 players)
- With 2 players the detective knows who the killer is, so the game is a survival chase, not deduction. Make it MM2-like: the detective wins by **surviving to sunrise** or by **one accusation** at the Bell (a wrong accusation means the killer wins). Stress 120 s keeps the killer hunting.
- At 3 players, deduction exists between the other two. Use normal rules.

---

## 4. Random killer abilities

One random ability per night. **Announce it to everyone at the role card** ("Tonight the Bad Bone can CLIMB WALLS"). DbD survivors read the killer's power from the killer model, and counterplay that nobody can know about isn't counterplay. Keep the killer's identity secret and the power public.

### The three brief ideas, fleshed out
1. **Wall Crawl**
   - Hold to cling to walls and ceilings: **8 s**, **25 s** cooldown, cannot clonk while attached, plus a 0.5 s drop to the floor.
   - Tells: bone dust trickles from the spot below; scrape audio within 25 studs; torchlight on the killer shows the glow outline.
   - Counter: look up, keep torches on ceilings, and avoid dead-end galleries.
2. **Chameleon Bones**
   - Stand still **2 s** and fade to 85% transparent. Moving faster than a walk or clonking breaks it.
   - Tells: a torch beam on the killer shows a heat-shimmer edge, and the killer still leaves prints on mess (the detective sees them).
   - Counter: sweep rooms with torches; the ability rewards keeping batteries up.
   - Not full invisibility. Full invisibility removes all counterplay in a dark map.
3. **Possess Exhibit**
   - 4-6 marked exhibits per map (the T-Rex, the sarcophagus, the knight armour, the whale). Possessing one takes **15 s** maximum and needs a **40 s** cooldown. The killer's body is left as a "napping" skeleton at the exhibit's base.
   - From the exhibit the killer sees and can make **one lunge clonk** (12 studs, in that exhibit's room only), then is ejected next to the exhibit.
   - Tells: the exhibit's eye sockets glow in the glow colour, and a creak plays on entry. The empty killer body is clonk-immune but can be **reported as suspicious** ("napping near the T-Rex").
   - Counter: don't linger beside glowing exhibits, and check who is "napping".

### Five more, museum-at-night
4. **Lights Out**: cut the power to one wing for **20 s**, cooldown **60 s**. Torches still work. A breaker task in that wing restores power early. Counter: batteries and the breaker. Synergy: it makes the torch economy matter.
5. **Portrait Eyes**: look out of any painting in a room the killer has visited this night, **10 s**, cooldown **30 s**. The painting's eyes visibly follow players while it is in use. Counter: players learn to watch paintings and call out the tell in the meeting.
6. **Display-Case Vents**: step into one glass case and out of another linked case in the same wing (Among Us vents). Tells: the glass fogs for **5 s** on both ends and a clunk plays. Counter: watching cases, and seeing fogged glass.
7. **Ventriloquist Jaw**: throw a fake clonk noise or scream into a chosen room up to 2 hops away. Only the detective's hearing perk notices that it is "too clean" (a small "?" on the zone). **45 s** cooldown, 2 charges. Counter: the detective perk, and cross-checking in meetings.
8. **Mummy Wrap Trap**: drop 1 bandage snare (max 2 placed). It roots a victim **3 s** and rings a bell for the killer. It is visible as a pale strip under torchlight only. Counter: torches on, and the detective sees the killer's prints near it.

Rejected: a dust-sweep that **erases prints**. It deletes the detective's core verb and the auto-note loop in rules-v2. Any ability that blanks the detective's information should be banned outright.

### Risks of randomness, and how to manage them
- **Balance variance**: some abilities will win more. Sim and log the win rate per ability, and tune or pull any ability outside 40-55% (the rules-v2 sim target).
- **Lobby-size mismatch**: Lights Out is brutal at 4 players and weak at 12. Weight the draw per lobby size.
- **Knowledge burden**: new players can't counter what they've never seen. Public announcement, a one-line tip on the role card, and the "who got you" replay (rules-v2) teach it.
- **Feel-bad for the killer**: offer **2 random, pick 1** (a draft) instead of pure random. It keeps variety and cuts dud nights.
- **Repetition**: never the same ability twice in a row on a server.

---

## 5. Detective

### Hearing vs slower battery
| | Hearing (2-hop zone of scream) | Slower drain (0.67x) |
|---|---|---|
| Fits the role | Yes. Information is the detective's job | No. An economy perk, not a deduction perk |
| Tell risk | Low. Invisible to others | Medium. The detective whose torch is always on gets spotted and clonked |
| Effect on play | Pulls the detective toward kills, so they find fresh prints and bone dust | Lets the detective skip tasks, so they spend less time near others |
| Counterplay for the killer | Kill far from the detective, or use Ventriloquist | None needed |

**Recommend hearing.** It feeds the print and auto-note loop that rules-v2 already built. Slower drain also quietly marks the detective, because a torch that never dies is visible.

### Replacement: MM2 drop vs auto-assign
- MM2: the gun drops and any Innocent can grab it and become the Hero. https://bloxodes.com/wiki/murder-mystery-2 . This works in MM2 because the gun is a **visible, physical win condition**, and grabbing it is a dramatic public moment.
- In Skullduggery the detective is secret and every pile looks the same (rules-v2). A physical dossier at the pile would **reveal that the dead player was the detective**, and the killer could **camp the pickup** and clonk whoever grabs it (the camping DbD had to patch).
- **Recommend auto-assign, secretly, at the start of the next meeting**, from living players who aren't the killer. Nobody but the new detective learns of it. Re-use the rules-v2 draw rule, skipping AFK players.

### Inheriting the dossier
- **Inherit the auto-notes and past inspect results, but not an unused inspect charge from the current meeting.** The new detective gets their own charge from the next meeting.
- Balance effect: with full inheritance, killing the detective costs the town only **time** (no hearing until the next meeting, prints invisible until then), not knowledge. That lowers the killer's reward for hunting the detective, which:
  - is good, because the detective survives longer by being less of a priority, and it stops the game becoming "find and kill the detective";
  - is bad, because it removes some killer agency. Offset this by letting the killer see the **"DETECTIVE INHERITED"** banner at the meeting, so they know the notes survived and that someone new holds them, which starts a new hunt.
- If the sim shows the town winning too much at large lobbies, inherit notes **only from before the last meeting** (the dead detective's most recent notes die with them).

---

## Numbers to sim first
1. Kill cooldown × stress timer per lobby size against the 40-55% killer win target.
2. 90 s vs 120 s path window at 4, 8 and 12 players.
3. Win rate per random ability.
4. Coin fill time with tasks competing for attention (target 5-6 min).
