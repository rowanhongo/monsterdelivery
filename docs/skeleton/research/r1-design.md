# Skeleton social-deduction game: deduction design research (R1)

Research date: 2026-11-23. Scope: the footprint detective (fun but not game-solving), Mafia/Werewolf/Among Us balance theory, meetings for young players on phones, dead-player engagement, and round pacing.

**Evidence grades:** [A] primary or official data (game source code, the developer's own posts, platform docs, peer-reviewed or arXiv maths). [B] one credible secondary source (a fan wiki read directly, a guide that cites the wiki, practitioner writing). [C] opinion, community advice, or my own inference. **UNVERIFIED** means I looked and could not confirm it.

**Method:** five cycles of search, then review, then searching the gaps. I ran 28 web searches before the session's shared search budget ran out. I opened about 45 pages directly with WebFetch, and used the built-in browser for Fandom wikis, which block automated fetchers. Gaps the budget left open are listed in section 8.

---

## 0. The short version

1. **The precedent says the risk is real.** Among Us's developer built a Detective whose first version handed over a suspect list that always contained the killer. It made the Impostor too easy to find, so they redesigned the role until the Detective had to build the list from other players' statements, which can be lies [A, S23]. Our fixed rule, that the killer's prints look different, is that same "the culprit is always on the list" information in visual form. It needs limits.
2. **Every footprint or tracking mechanic I found is gated.** Short lifetimes are the norm: 5-10 s in Among Us mods, 10 s in Dead by Daylight, 10-15 s in Phasmophobia. The reveals are also limited by trigger, cooldown or target choice: Phasmophobia leaves prints for at most 2 s after salt, Town of Salem trackers pick one target per night, Goose Goose Duck's Detective checks once per round. And the hunted side gets counterplay: vents, camouflage, morphing, crowds, perks that suppress marks, carpets [A/B, S1-S11].
3. **Murder Mystery 2 inverts our idea.** In MM2 the *murderer* sees everyone's footprints (40 s, with direction). In MM1 everyone could see everyone's prints, and that was later taken away [B, S17]. So footprints already work on Roblox as the hunter's tool, and our design hands them to the hunted side instead.
4. **The maths of a lone killer.** In a classic 1-mafia game with forced eliminations and no detective, the mafioso wins about 62% of games at 6 players and about 45% at 12. Add a perfectly informed detective and that falls to roughly 12-25% [A maths, S39; applying it to real play is C]. **A detective whose information is reliable makes a lone killer lose most rounds**, so the detective's information must be partial, delayed or ambiguous, and never provable.
5. **Roblox chat is now age-banded and gated.** You cannot chat at all without an age check. Bands are under 9, 9-12, 13-15, 16-17, 18-20 and 21+, and each band can chat only with the bands either side of it [A, S44-S45]. A lobby aged 9-16 will often contain players who cannot chat with each other. **Meetings must work with zero typing:** quick-chat with name and place tokens, plus big vote buttons, which is how Among Us handles under-13s [A/B, S33-S34].
6. **Recommended detective design** (section 2 has the options, section 7 the numbers): an active **Bone Sense** pulse that shows prints up to 12 s old within 40 studs for 3 s, on a 20-30 s cooldown; plus **crowd cover**, so the killer's prints look normal while another living skeleton is within 12 studs; plus all prints wiped at every meeting. This keeps "the killer's prints look different" exactly as decided. The detective gets snapshots and directions, not a live GPS to the killer.

---

## 1. Footprint and tracking mechanics in real games

### 1.1 Among Us mods: Town of Us (Investigator) and The Other Roles (Detective)

| Setting | Town of Us Reactivated, Investigator [A, S1-S2] | The Other Roles, Detective [A, S3-S4] |
|---|---|---|
| Who sees prints | Investigator only | Detective only |
| Print interval | **0.1 s** default (range 0.05-1 s) | **0.5 s** default (range 0.25-10 s) |
| Print lifetime | **10 s** default (range 1-15 s) | **5 s** default (range 0.25-10 s) |
| Colours | Each player's own colour by default. "Anonymous Footprint" option makes all grey (default off) | Player colour by default. "Anonymous Footprints" option makes all the same colour (default off) |
| Vents | Prints near vents hidden by default ("Footprint Vent Visible" = false) | n/a in the options read |
| Print size | 4 (scale 1-10) | n/a |
| Extra clue | (Town of Us Detective, a separate role) examine cooldown 25 s; reporting within 15 s of death gives the killer's role, within 30 s gives the faction | Reporting a body within 20 s (default) of death gives the killer's colour type. The "name" window defaults to 0 s, so it is off |

**Counterplay the killer gets in TOR** [A, S3-S4]: the Camouflager turns *every* footprint grey, including prints already on the ground (10 s duration, 30 s cooldown by default). The Morphling changes the colour of its prints, again including existing ones (10 s / 30 s). Vents break trails, and Town of Us hides prints near vents by default.

**The key difference from our game.** In these mods the investigator does **not** know which prints are the killer's. They see everyone's colours and have to work out which colour came from the body. The "Anonymous" option exists to *weaken* the role further. Our fixed rule is strictly stronger: the killer's prints are labelled. So our game needs extra limits that these mods don't need [C].

The TOR **Tracker**, for comparison: arrow updates every 5 s by default, the target is kept across meetings by default, and corpse tracking has a 30 s cooldown and 5 s duration [A, S4]. The Town of Us Tracker updates its arrow every 5 s and allows at most 5 tracks [A, S1].

### 1.2 Among Us vanilla (Innersloth): Detective (v17.0, Oct 2025), Tracker, Noisemaker

- **Detective design history** [A, S23; B, S25]:
  - Version 1 had the Detective inspect a body to get a suspect list that always included the killer. It failed twice. Bodies were rarely found by the Detective, so the ability often went unused all game. And the list was too strong, because the Impostor was always on it, so it got narrowed down quickly.
  - Version 2 replaced bodies with crime scenes, and the Detective built the suspect list by interrogating crewmates about where they were. Because the killer was no longer guaranteed to be on the list, matches became more balanced.
  - Version 3, the one shipped, gave the Detective Notes, where they record where the body was based on what the reporter said, plus Interrogate. The developer says this boosted meeting discussion. It also gave Impostors counterplay: self-report and lie about the location.
  - A "hallway problem" nearly cancelled the role. Kills in unnamed corridors could not be placed. They fixed it with hand-drawn "Near X" zones.
  - The setting "Suspects per Case" ranges from 2 to 4 [B, S26].
- **Tracker** [A, S24; B, S26]: places a tracker on one player and follows them on the map. The settings are a tracking cooldown (10-120 s), a tracking delay (0-3 s, the lag between position updates) and a tracking duration (10-120 s). The developer's stated pairing is a low-skill-floor role (Noisemaker) next to a deeper one (Tracker).
- **Noisemaker:** on death, every crewmate gets an alert showing where the body is. Alert duration is 1-15 s [A, S24; B, S26]. This is very close to our "scream on a kill".

**Lessons I take from this [C]:** (1) Information that always includes the killer outs them too quickly. (2) Information that depends on luck, like finding a body, goes unused. (3) Location information needs **named zones** everywhere, corridors included. (4) Information should be fed through meeting talk, which the killer can corrupt.

### 1.3 Dead by Daylight: scratch marks [A/B, S5]

- Marks are visible **only to the Killer**, and only when a survivor is sprinting (≥60% of default movement speed with sprint held). Walking leaves none.
- Lifetime is **10 s**: full brightness after 1 s, held for 8 s, then a 1 s fade. On lighter surfaces the fade starts up to ~4 s earlier.
- Marks spawn in random chunks within a radius, so they're a rough trail, not exact steps. The wiki does not give the spawn radius (UNVERIFIED).
- **Survivor counterplay (perks):**
  - Lightweight: lifetime −3/4/5 s and −60% spawn chance.
  - Distortion: suppress for 8/10/12 s per token.
  - Dance With Me: 5 s after a fast vault, 20/20/15 s cooldown.
  - **Teamwork: Collective Stealth: suppressed while within 8/12/16 m of a teammate.**
  - Boon: Shadow Step: suppressed within 24 m of a boon totem.
  - Diversion: plants *fake* marks 20 m away.
  - Lucky Break, Poised, Babysitter and others suppress marks for 5-90 s.
- **Killer side:** the Blond Hair add-on doubles mark duration in a special mode.

**Design read [C]:** marks are a 10-second "warmer/colder" hint that survivors can turn off with skill (walking) or perks. Collective Stealth is a direct precedent for **crowd cover**.

### 1.4 Phasmophobia: UV footprints [B, S6-S7]

- Footprints only appear after the ghost steps in **salt** that a player placed. A trigger gates them.
- The ghost leaves a print per step **for at most 2 s, which is about 4 prints**. Each print fades after **10-15 s** and can only be seen under UV light.
- Only ghost types with UV evidence leave visible prints. The Wraith ignores salt completely. The Obake hides about 19-25% of its steps.
- Fingerprints last up to 2 min (1 min on Insanity).

**Design read [C]:** this is the most tightly gated footprint mechanic I found. The player has to set up the clue, and it yields a handful of prints pointing a direction.

### 1.5 Town of Salem: Tracker and Lookout (night-action trackers) [B, S8-S9]

- **Tracker:** picks **one** player per night and learns whom they visited. Astral visits leave nothing. Transporter and Disguiser actions corrupt the result.
- **Lookout:** watches one player's house and learns who visited it, **but can only identify up to 3 visitors, chosen at random.** If more came, it only knows that there were more than three. This is a "crowd covers tracks" rule in its purest form.
- Both have to *choose* their target before seeing any result. Information comes from choosing well, not from searching.

### 1.6 Goose Goose Duck [B, S10-S12]

- **There is no "Bloodhound" role** in the GGD wiki's role list (S10). That role is **UNVERIFIED and probably doesn't exist**. My guess is it was confused with the Stalker, or with Bloodhound from Apex Legends [C].
- **Stalker** (Goose): tracks one player with an arrow.
- **Tracker** (Goose): only on the Ancient Sands map, during sandstorms, and shows players outside as anonymous red dots.
- **Detective:** **once per round**, checks whether one player has killed *so far this round*. The wiki's strategy note says it's a timing gamble: check too early and nobody has killed yet, too late and the body is already reported.
- **Sheriff:** can kill anyone, but killing a goose is fatal to the Sheriff (MM2-style).
- **Vulture:** arrows to bodies. **Canadian:** their body self-reports 1 s after death.
- **Duck counterplay:** Undertaker drags bodies, Cannibal eats one body per game, Professional makes its victim's body hard to see.

### 1.7 Other games checked

- **Feign** [B, S13]: Lookout (sees all visitors to one house), Investigator (narrows a target's possible roles), Trapper.
  - Several innocent roles can also be impostor roles, so a role claim never proves alignment.
  - **"Insane"** gets a role with no real function and doesn't know it: deliberate misinformation, like Blood on the Clocktower's Drunk.
  - No footprints found.
- **Dread Hunger** [B, S14]: the Thrall's **Spirit Walk** makes them invisible and fast for 15/20/25 s on a 120 s cooldown. It's an escape tool against being followed. Whether Thralls leave footprints in snow is **UNVERIFIED**.
- **Project Winter** [C, search snippet only, S16]: a Detective role checks Survivor vs Traitor, but a traitor role mirrors it, so a claim can't be trusted. Snow footprints: **UNVERIFIED**.
- **Unfortunate Spacemen** [C, search snippets, S15]: the monster disguises as players it has consumed, and players are identified by a random colour rather than a username. Guides tell monsters to switch disguises often so they can't be tracked. No footprint mechanic found.
- **Roblox games with footprints:**
  - **MM2's Footsteps perk** [B, S17, S22]: free to all, but only works while you are the Murderer. Shows the trails of all Innocents and the Sheriff, randomised colours, lasts **40 s** (buffed in March 2020) and shows direction. In **MM1 everyone saw everyone's footprints**.
  - A Hive (Minecraft) forum suggestion proposed exactly our idea, a detective with a magnifying glass that sees the murderer's prints. It's only a player proposal [C, S49].

### 1.8 Counterplay catalogue: what hunted or hidden sides get

| Counter | Where | Our cheapest equivalent [C] |
|---|---|---|
| Short print lifetime | Every game (5-15 s) | Fixed print lifetime |
| Gated reveal (trigger, once-per-round, choose a target) | Phasmo salt, GGD Detective, ToS | Bone Sense cooldown |
| Crowds hide you | DbD Collective Stealth (8-16 m), ToS Lookout 3-visitor cap | **Crowd cover** radius |
| Surfaces hide you | Phasmo (carpet comes up in community posts), DbD light floors fade early | Rugs/grass/water leave no prints |
| Movement mode hides you | DbD (no marks when walking) | (optional) sneak walk |
| Disguise/recolour existing prints | TOR Camouflager/Morphling | Not recommended: extra killer button |
| Teleport/vent breaks the trail | Among Us vents, Dread Hunger totem teleport | Map shortcuts (doors/tunnels) |
| Fake trails | DbD Diversion (20 m) | Not recommended: too complex for 9-year-olds |
| Kill the tracker | Universal | Built in |

---

## 2. The core risk and how to bound it

### 2.1 Why the fixed rule is risky

If a print is laid continuously, **the freshest print of any trail is always under the walker's feet**. Fade time alone limits how far back the trail goes, **not** whether its end points at the killer. With Roblox's default walk speed of 16 studs/s [A, S46], a print lifetime of T seconds makes the killer's trail up to 16·T studs long. So any killer print the detective can see means the killer is at most 16·T studs away along the path, and the path points at them [C, arithmetic].

The maths bears this out [A maths, S39]. Brand (Nov 2026) studied one mafioso against n−1 players with forced daily eliminations and found:

| Players n | Mafioso win, no detective (exact) | Mafioso win, perfect detective (conjectured ≈1/n odd, 1.5/n even) |
|---|---|---|
| 6 | 62.5% | ≈25% |
| 7 | 45.7% | ≈14% |
| 8 | 54.7% | ≈19% |
| 10 | 49.2% | ≈15% |
| 12 | 45.1% | ≈12.5% |

The no-detective formula is (n−1)!!/n!! for odd n and 2·(n−1)!!/n!! for even n, from S39. I computed the values; the asymptotic forms check out.

Caveats [C]: these assume perfect play, forced eliminations, and a detective whose finds are revealed honestly through a cryptographic protocol. Real kids are nowhere near that. Wikipedia's summary of the research notes that innocents win more often in live play than theory predicts [B, S38]. Stock & da Silva's simulations also find that perfectly informed detectives sharply shorten mafia survival [A, S40]. The *direction* holds either way: **reliable detective information makes a lone killer lose most of the time.** Our counterweights are that the detective (a) can't prove their role, (b) can be counter-claimed, and (c) gets limited information.

Design writing points the same way:

- **Feedback and direct intel trade off.** werewolv.es argues that feedback (role reveals, claims collapsing) and direct investigative information should be inversely proportional, and that a strong seer swings small games most [B, S43]. Our wrong-vote reveal, "WAS NOT THE KILLER", is strong feedback, so the detective should be weaker.
- **Evil needs to corrupt information.** Blood on the Clocktower's designer says good's strength is information and evil's job is to make it unreliable, and that the most powerful evil tools are the ones that make good's information misleading [B, S42].

### 2.2 How designers bound tracker roles (the levers)

| Lever | Examples (numbers) |
|---|---|
| Fade time | TOU 10 s, TOR 5 s, DbD 10 s, Phasmo 10-15 s, MM2 murderer perk 40 s |
| Visibility radius / lens | DbD spawn radius (number unknown), Phasmo UV beam only |
| Cooldown / uses | GGD Detective 1/round. AU Tracker cooldown 10-120 s. TOR corpse tracking 30 s cooldown / 5 s duration. TOU Tracker 5 tracks |
| Only at fresh scenes / time windows | TOR: killer's colour only if the body is reported ≤20 s after death. TOU: role ≤15 s, faction ≤30 s. Phasmo: 2 s after salt |
| Target choice before info | ToS Tracker/Lookout, AU Tracker, GGD Stalker |
| Ambiguity | Anonymous prints (TOU/TOR), ToS Lookout 3-visitor cap, "Near X" zones in AU, Feign Insane, BotC Drunk/Poisoner |
| Killer abilities | Camouflager, Morphling, vents, DbD perks, Spirit Walk 15-25 s / 120 s cooldown |

### 2.3 Three simple balance options (numbers and reasoning) [C, anchored on the precedents above]

All three assume 16 studs/s walking, prints dropped every 0.5 s while moving (about 8 studs apart, TOR's default interval), plain prints for everyone, and distinct prints for the killer (for example red and cracked).

**Option 1: "Fresh-kill trail" (gated by a kill; strongest guard against solving)**
- How it works:
  - The detective passively sees prints within a 30-stud lens.
  - Everyone's plain prints last 6 s.
  - For **10 s after each kill**, the killer's prints are the distinct red ones and last **30 s**. Outside that window the killer's prints are plain.
- What it produces:
  - A red trail of up to ~160 studs starting at the body.
  - The plain continuation from its end fades 6 s later, so a detective who arrives after that finds a **dead end**.
  - The detective learns a direction, an end zone and a time, never a face.
- Why: Phasmophobia's 2 s / 4 prints after a trigger; TOR's 20 s fresh-report window; Innersloth's finding that information guaranteed to include the killer outs them too fast.
- Costs:
  - The detective has nothing to do before the first kill, apart from watching plain prints.
  - **It bends the fixed decision**: the killer's prints only look different for 10 s after a kill.
  - The scream-then-race moment is the fun part.

**Option 2: "Bone Sense" snapshots (active ability with a cooldown; keeps the fixed rule)**
- How it works:
  - The detective sees nothing passively.
  - Tapping SENSE shows, for **3 s**, every print within **40 studs** that is **≤12 s old**. The killer's prints are always distinct.
  - Cooldown: **30 s at 6-8 players, 20 s at 9-12**. First use is 20 s into the round.
- Why it stops trail-following:
  - A 12 s trail can only be followed if pulses come every 12 s or less, so a 20-30 s cooldown always leaves gaps.
  - Each pulse is one decision about where and when to look, which is skill expression.
  - Over a 3.5-5 min roam that's about 7-15 pulses.
- Why: DbD's 10 s marks; GGD's once-per-round Detective; AU Tracker's cooldown and duration; TOR's 5 s corpse tracking every 30 s.
- Cost:
  - One more button on mobile.
  - A killer walking *alone* inside a pulse at the right moment is identified, but the detective can't prove it. That's an earned, high-risk read: the detective is close to the killer when it happens.

**Option 3: "Crowd and floor cover" (counterplay through space; keeps the fixed rule)**
- How it works:
  - The detective passively sees prints within a 30-stud lens. Prints last 8 s.
  - The killer's prints are distinct **except while another living skeleton is within 12 studs**, when they look plain.
  - Nobody leaves prints on soft floors (rugs, grass, shallow water).
- What it produces: the red trail runs from where the killer was alone (the kill) to the **group** they joined. The detective gets a suspect *set* of 2-4, never one name. That's Innersloth's v2/v3 lesson in footprint form.
- Why: DbD Collective Stealth (8/12/16 m); the ToS Lookout's 3-visitor cap; carpets in Phasmophobia (community reports); prints hidden near vents in TOU.
- Cost:
  - It depends on the map: designers have to place soft floors on purpose.
  - A lone killer is still readable in real time.

**Recommendation:** combine **Option 2 with the crowd-cover rule from Option 3, and wipe prints at every meeting.** That keeps the fixed decision literally intact: when the killer leaves visible distinct prints, they always look different. It removes continuous following (cooldown) and turns trail-ends into suspect sets (crowd cover). Keep Option 1 as the fallback if playtests show the detective still names the killer correctly at the first meeting in more than about a third of rounds [C].

---

## 3. Social-deduction design theory

### 3.1 Informed minority vs uninformed majority, and why one killer can work

- Mafia is framed as a clash between an **informed minority** and an **uninformed majority** [B, S38].
- Theory: for balanced odds *without* detectives the mafia should number about √(players). *With* detectives it should be a fixed fraction of players [A via B summary, S38-S41].
- Classic table advice: Davidoff used about ⅓ mafia; Plotkin used 2 mafia with an odd player count [B, S38].
- **A single killer is "under-strength" by the √n rule (√12 ≈ 3.5)**. It still works because:
  - In Brand's exact 1-mafia results, forced eliminations wrongly remove innocents, which keeps a lone mafioso near 45-62% at 6-12 players [A, S39].
  - **MM2** makes one murderer work through *power asymmetry*, not numbers [B, S18-S21]:
    - The murderer gets a knife 10 s after the start, can kill without a cooldown, and can throw the knife.
    - The only counter is one Sheriff gun, which reloads after each shot and kills the Sheriff too if it hits an innocent.
    - There are no meetings, and a 3-minute timer ends the round in the Innocents' favour.
- Our game sits between Among Us (meetings) and MM2 (one killer). The killer's power comes from kill speed and from votes that eject innocents. The innocents' power is the vote plus the detective [C].

### 3.2 Balance at 6 vs 12 players [C, using the theory above]

- **6 players** (1 killer, 1 detective, 4 innocents): the killer needs 4 removals. With one kill and one wrong ejection per cycle, that's **2 cycles**. The detective is 1 of 5 non-killers, so their information is relatively strong (S43). Use the **longer** Sense cooldown and the shorter round.
- **12 players**: the killer needs 10 removals, which is **5 cycles** at one kill plus one wrong ejection each. Without faster kills, rounds run 8-10 minutes. Use a **shorter kill cooldown** and allow double kills (the scream does not reveal the location) so pacing holds.
- **Parity (even/odd) effects** exist in forced-elimination theory (S38-S39). They mostly wash out once skip votes are allowed, as here.

### 3.3 The information role must be unprovable but credible

- **Unprovable:** no in-game proof of the detective role. Don't reveal "was the Detective" on death or ejection. The ejection reveal should only ever say killer or not killer, as you already decided. If the game revealed the detective role, a killer's counterclaim would be suicidal and the detective effectively provable. Feign and Project Winter both deliberately let evil copy information roles so claims never prove anything [B/C, S13, S16].
- **Credible:** credibility builds over meetings through *feedback*. A claimed detective who accused someone later revealed as "WAS NOT THE KILLER" loses trust; one whose reads line up gains it. Public (non-anonymous) votes add feedback: Wikipedia cites a well-known observation that villagers allowed pen and paper always win, because voting patterns leak information [B, S38].
- **Detective claims, killer counterclaims:** with exactly one detective, two claims mean one of them is lying, which with sensible players means the killer. Innocents face a coin flip unless track record breaks the tie. Kids will troll-claim too, which is noise that favours the killer, much as claim space does (S43). That's acceptable; it is the social game [C].
- **Timing:** game-theory work on Werewolf treats the seer's reveal timing as the central trade-off. Reveal too early and you die; too late and the wolves control the votes [B, search snippet of arXiv 2408.17177]. Our detective faces the same decision with no special rules needed.

### 3.4 Among Us settings: defaults vs community-preferred

| Setting | Default per the protocol docs [B, S28] | Fandom technical page [B, S27] (conflicts) | Community picks [C, S35-S36] |
|---|---|---|---|
| Impostors | 1 | (1-3) | 1 under 8 players, 2 at 8+ (PCGamesN) |
| Kill cooldown | **45 s** | 15 s (likely a different mode; unreliable) | **22.5-30 s** (PCGamesN 25, Gameranx 30, ProGameGuides 22.5, streamers 22.5; Shacknews 45) |
| First kill | n/a | n/a | Kill page: cooldown starts at **10 s** at game start, resets to the full value after meetings, pauses in vents [B, S29] |
| Kill distance | Medium | n/a | Short (PCGamesN) |
| Emergency meetings / cooldown | 1 per player / 15 s | 3 / 15 s | 1, with a 20 s cooldown shorter than the kill cooldown (PCGamesN, Digital Trends) |
| Discussion / voting | **15 s / 120 s** | 15 s / 45 s | **45 s / 30 s** (PCGamesN); 75+/30 (Shacknews); 45/60 (PGG); 45/90 (Gameranx) |
| Confirm ejects | On | n/a | On for new players, off for veterans (PCGamesN) |
| Anonymous votes | Off | n/a | n/a |

The protocol docs describe an older 2020-21 data structure. The current in-game "Core Settings" preset values could not be checked (UNVERIFIED; search budget ran out).

**Meeting rules** [B, S30]: if the most votes go to skip, or there's a tie, **nobody is ejected**. All bodies disappear when a meeting is called. Voting is locked during discussion.

**Win conditions** [B, S29, S31]: Impostors win when crewmates lose their voting majority (parity) or through a critical sabotage. Crew win when every impostor is ejected or every task is done, ghosts' tasks included.

### 3.5 When the killer is a bad (or 9-year-old) player

- **Entry vs ceiling power** (BotC): balance complaints mostly come from new players. Veterans beat beginners often but not always, and that's the target [B, S42].
- **MM2's answers** [B, S19-S21]:
  - Murderer odds rise each round you aren't the murderer, so everyone gets turns.
  - The murderer gets a tracking aid: the Footsteps perk.
  - The 3-minute timer ends rounds with a passive murderer.
  - A Sheriff who leaves mid-round has their gun respawn on the map, so the round doesn't break.
- **Suggestions [C]:**
  - A one-screen killer tutorial on first draw.
  - A killer aid like MM2 Footsteps.
  - A **sunrise timer** so a passive killer can't stall the round.
  - An AFK check (no movement for 45 s means forfeit).
  - Weighted role draw.

---

## 4. Meetings vs no meetings

**The constraint (young players, phones, restricted chat)** [A, S44-S45; B, S50]:
- Since **January 2026**, Roblox requires a facial age estimate or ID check before *any* chat. Without it, there is no chat.
- Bands: under 9, 9-12, 13-15, 16-17, 18-20, 21+. By default a band can chat with its own band and the bands directly above and below.
- Chat in experiences is **off by default for under 9s**.
- In the first enforced markets, just over half of daily users had completed the check.
- In practice, in a 9-16 lobby:
  - a 9-12 player and a 16-year-old can't chat with each other;
  - anyone who hasn't done the age check can't chat at all.

**What Among Us did** [B, S33-S34]:
- Under-13s and guests are limited to **Quick Chat**: template phrases with player and location slots.
- There are 5 categories in meetings, among them accusation, location, statements, questions and responses.
- You can't string phrases together into your own sentence.
- Innersloth also brought Quick Chat in because typing was too slow on consoles.

**MM2's approach** [B, S18-S21]: no meetings. Deduction happens through action: the Sheriff watches and shoots, and a wrong shot kills both. That fits phones and no-chat players well, but leaves the detective with nothing to *say*. Our footprint detective has no gun, so without meetings it has no outlet [C].

**Recommendation [C]:** keep meetings, but make them **short and fully playable without typing**:
- **Quick-chat pads** with tokens [player] and [zone]:
  - "I saw [player] in [zone]"
  - "I was in [zone]"
  - "[player] is sus" / "[player] is safe"
  - "Footprints went to [zone]"
  - "I'm the detective!"
  - "Skip!"
- Emotes for comedy. Text chat as an extra for those who have it. **Every zone named**, including corridors (Innersloth's hallway problem).
- **Timing:**
  - 0-8 s: auto-post "Body found in [zone] by [player]". This lets the reporter's claim work as the detective's anchor, as Innersloth's Notes do.
  - 8-40 s: talk, with voting open.
  - Voting ends early once everyone alive has voted.
  - 5 s reveal.
- That's **about 45 s** at 6-8 players and **55 s** at 9-12. Among Us's defaults (15 s + 120 s) are too long for this audience; community picks of 45 + 30 s are close to this [C].
- **Vote UI:** big skeleton tiles with names and one big SKIP. Ties or a skip plurality mean nobody is ejected (S30). **Non-voters count as skip.** Votes are **public** at the reveal, which is both feedback and comedy.
- **Emergency "bell":** limit to **1 per round across the whole server at 6-8 players, 2 at 9-12**, and not in the first 45 s. Among Us gives one per *player*, but that's too spammy for 12 kids [C].

**Hybrid variants considered:**
1. *MM2-style one-shot accusation for the detective:* a correct accusation wins; a wrong one kills both. **Not recommended.** It makes the role provable once used, and combined with distinct prints it becomes the game-solver we're trying to avoid.
2. *Anyone can "Accuse" during roam to start an instant 20 s trial vote on one player:* fine as a later mode. It's basically an emergency meeting with a pre-filled target [C].

---

## 5. Dead-player engagement

- **Among Us** [B, S31-S32]:
  - Ghosts pass through walls, see everything and move 1.2× faster.
  - Crewmate ghosts **must still do tasks**, which count towards the crew task win. Impostor ghosts can sabotage.
  - Ghost chat is visible only to ghosts; ghosts can't vote.
  - Ghost roles:
    - **Guardian Angel** shields living players. Protect cooldown 35-120 s, duration 5-30 s.
    - **Influencer** (v19) sends living players a few images picked from a *random* set, on a cooldown. It's a deliberately constrained channel from the dead to the living.
- **MM2** [B, S20]:
  - The dead go to the lobby and can **spectate** any living player (Q/E or on-screen arrows).
  - Dead and lobby chat is hidden from players still in the round, because spectators were using it to spoil who the murderer was.
  - Rounds are short (about 3 min), so the wait is short.
- **GGD:** detailed ghost rules UNVERIFIED (search budget ran out). The Medium knows how many ghosts there are [B, S10].
- **Design writing on elimination** [B, S47]: it's a known pain point (left out, unknown wait). The main fixes are **short rounds** and giving eliminated players something to do. Hard elimination is tolerated mostly in short-round games [B, TV Tropes via search snippet].
- **DevForum** [C, S48]: Roblox developers treat spectating as the default fix, and note that removing it leaves the dead with nothing to do.
- **Data on quitting:** no hard numbers found on how much each fix cuts quitting (UNVERIFIED).

**Recommendation [C]:**
- Dead skeletons become **ghosts in the same map**. They're invisible to the living, can fly, and can spectate any player. They see who the killer is.
- Ghost chat is ghost-only (MM2/Among Us rule).
- **No ghost-to-living information channel at launch.** A ghost signal like the Influencer's is optional later, and must be random-pick only.
- **Ghost chores:** innocent ghosts can do short chores of 5-8 s each, and each one takes **5 s off the sunrise timer** (cap 45 s per round). It gives the dead a stake in the result, like Among Us ghost tasks, without leaking information.
- **Ghost comedy:** ghosts can do silly emotes visible only to other ghosts, plus a small ghost-only toy area (bone bowling, for example).
- **Stay-to-end rewards:** participation coins go to everyone still connected at the end of the round, ghosts included. Leaving early forfeits them.
- The short rounds (section 6) do most of the work.

---

## 6. Round pacing

| Game | Round length | First kill | Kills | Source |
|---|---|---|---|---|
| MM2 | Hard cap **3 min**; innocents win on timeout | Knife given **10 s** after start | No cooldown; can throw the knife | [B, S19, S21] |
| Among Us | Typically **10-15 min** | Cooldown starts at **10 s** | Default 45 s cooldown; community 22.5-30 s | [C, S37; B, S29; S28, S35] |
| Among Us Hide n Seek | Hiding time 160-300 s, plus a final hide of 30-120 s | n/a | n/a | [B, S26] |
| TOR/TOU (mods) | Like Among Us, plus a 30 s Camouflager/Morphling cooldown | n/a | n/a | [A, S4] |

**Cycle maths for our game** [C]:
- A cycle is roughly one roam (about 30-45 s: kill cooldown + hunt + discovery) plus one meeting (about 45-55 s), so **≈80-100 s**.
- To reach parity, the killer needs about `(players − 2) / (kills + wrong ejections per cycle)` cycles:
  - **6 players:** about 2 cycles, so about **3-4 min**.
  - **12 players:** at roughly 1.5 kills plus 0.6 wrong ejections per cycle, about 5 cycles, so about **6-8 min**.
- That puts us between MM2 (3 min) and Among Us (10-15 min), which suits short attention spans and a quick requeue.
- **Time to first kill:** a 20 s unlock means the first kill typically lands **20-45 s** in.
- **Target kill rate:** one kill per 30-45 s of roam time, which is about **1-1.5 kills per minute of roam**.

**Map size** [A walk speed, S46; the rest C]:
- At 16 studs/s, aim for a **25-30 s walk end to end (about 400-480 studs of path)**.
- Have **6-8 named zones** (corridors included) and 2-3 hubs where groups form, which is what makes crowd cover work.
- At 6-8 players, consider locking one wing so the map feels denser. MM2 and Among Us both use one fixed map for every player count.
- **Precedent for size:** MM2's wiki notes that larger maps make the Sheriff's job harder [B, S18]. Bigger maps help the killer.

---

## 7. Recommended rule set for the skeleton game, with numbers and why

Everything here is [C], my synthesis, anchored on the sources cited in each row. Treat the numbers as the first playtest build, not final tuning.

### 7.1 Roles and win conditions

| Rule | Value | Why |
|---|---|---|
| Roles | Exactly 1 killer, 1 detective, the rest innocent (your fixed decision) | — |
| Role draw | Weighted: your chance of being killer, or detective, rises each round you didn't get it | MM2 murderer odds [B, S19] |
| Innocents win | Killer voted out, **or** the sunrise timer runs out | MM2 timer win stops passive killers stalling [B, S21] |
| Killer wins | Only 1 non-killer left alive (1-v-1 parity) | Among Us parity rule [B, S29] |
| Ejection reveal | "WAS NOT THE KILLER" / "WAS THE KILLER" only. **Never reveal the detective**, on death or ejection | Keeps claims unprovable and counterclaims viable (S13, S43) |
| Sunrise (roam time only, pauses in meetings) | **3:30** at 6-8 players, **5:00** at 9-12 | Fits about 2 or about 5 cycles (section 6). Ends rounds with a bad killer |

### 7.2 Killer

| Rule | 6-8 players | 9-12 players | Why |
|---|---|---|---|
| Kill unlock | 20 s | 20 s | AU 10 s / MM2 10 s, plus 10 s for kids to spread out (S19, S29) |
| Kill cooldown | 25 s | 15 s | Community 22.5-30 s for one impostor (S35-S36). Shorter at 12 because parity is further away |
| Cooldown after a meeting | 15 s | 10 s | AU resets after meetings (S29). Shorter keeps pace |
| Kill range | about 5 studs (touch) | same | Short kill distance recommended (S35) |
| Scream | Heard by everyone, **no location** | same | Comedy and alarm. No location means bodies must be found, so double kills are possible (needed at 12) |
| Killer aid (optional) | Passively sees everyone's plain prints ≤8 s old within 40 studs | same | MM2 Footsteps perk [B, S17]. Helps young or bad killers find lone targets. The detective's prints look like everyone's, so it doesn't out them |
| AFK guard | No movement for 45 s means the killer forfeits | same | Protects the other 11 players' round |

### 7.3 Detective: footprints (the core recommendation)

| Rule | 6-8 players | 9-12 players | Why |
|---|---|---|---|
| Passive view | None | None | Stops continuous trail-following (section 2.1) |
| **Bone Sense** pulse | Shows prints within **40 studs**, **≤12 s old**, for **3 s** | same | DbD 10 s marks; Phasmo 10-15 s; TOR 5 s / TOU 10 s lifetimes (S1-S6) |
| Sense cooldown | **30 s** | **20 s** | Info is relatively stronger in small games (S43). GGD once per round, AU Tracker cooldowns (S11, S26) |
| First Sense | 20 s | 20 s | Lines up with the kill unlock |
| Print spacing | One print per 0.5 s while moving (~8 studs apart) | same | TOR default interval (S4); readable on phones |
| Print look | Innocents: plain bone-white. **Killer: always red, cracked**, big and high-contrast | same | Your fixed decision. Must be legible on a small screen |
| **Crowd cover** | Killer's prints look plain while **any other living skeleton is within 12 studs** | same | DbD Collective Stealth 8/12/16 m (S5); ToS Lookout 3-visitor cap (S9). Turns trail ends into suspect *sets* |
| Wipe | All prints cleared when a meeting starts | same | AU clears bodies at meetings (S30); no carry-over solving |
| Proof | None. The detective can only *say* "I'm the detective" with quick-chat, and the killer can say it too | same | Unprovable but credible (section 3.3) |
| Fallback lever | If playtests show the detective's first accusation is right in more than ~35% of rounds: shorten print age to 8 s, **or** switch to Option 1 (killer distinct only for 10 s after a kill) | — | Innersloth's v1 → v2 lesson (S23) |

**What the detective feels:** hear the scream, run, pulse near the body, see a red trail leaving towards Kitchen, follow, and 20-30 s later pulse again. Either the trail has faded, or it runs into a group of three in the Kitchen. At the meeting: "Footprints went to Kitchen! [Ana] [Bo] [Cy] sus." The detective is in danger the whole time, because following trails takes them where the killer went.

### 7.4 Meetings

| Rule | Value | Why |
|---|---|---|
| Trigger | Body report (within 10 studs of a body), or the emergency bell | AU (S30) |
| Emergency bell | 1 per round, server-wide (6-8 players); 2 (9-12); not before 45 s | Stops 12 kids spamming it [C] |
| Length | about 45 s (6-8) / 55 s (9-12): 8 s auto-posted body/zone/reporter, then talk with voting open, early end when all have voted, 5 s reveal | Community 45 + 30 (S35); kids need less dead air |
| Communication | Quick-chat pads with [player]/[zone] tokens plus emotes; text chat optional | Roblox age-gated chat (S44-S45); AU Quick Chat (S33) |
| Vote | Big portrait tiles plus SKIP. Tie or skip plurality means no ejection. Non-voters count as skip. Votes public at the reveal | AU tie/skip rule (S30); public votes give feedback (S38) |
| Dead players | Can't vote or talk to the living | AU / MM2 (S20, S31) |

### 7.5 Ghosts and retention

- Ghost in the same map: invisible to the living, can fly, can spectate any player, ghost-only chat (S20, S31).
- Innocent ghosts do **chores** (5-8 s each). Each one takes **5 s off sunrise**, capped at 45 s per round (Among Us ghost tasks, S31).
- Ghost-only toys and emotes. No ghost-to-living information at launch.
- Round-end coins for everyone still connected, ghosts included (S47's short-round logic). Requeue into the next round straight away.

### 7.6 Map and pacing targets

- Map: 400-480 studs of path end to end (25-30 s at 16 studs/s), 6-8 named zones including corridors, 2-3 hubs, and a few soft-floor areas (optional extra cover).
- Targets to measure in playtests:
  - **Killer win rate 40-55%**: BotC's good-side randomness band is 45-55% (S42); Brand's no-detective baseline is 45-62% at n=6-12 (S39).
  - Median round 3-4 min at 6 players, 6-8 min at 12.
  - First kill at 20-45 s.
  - **Detective's first accusation correct in ≤35% of rounds.**
  - Ghost quit rate, measured before and after adding chores.

---

## 8. Gaps, conflicts, UNVERIFIED

- **Among Us's current in-game defaults** for the "Core Settings" preset. The protocol docs (kill 45 s, discussion 15 s, voting 120 s) conflict with the wiki's technical page (kill 15 s, voting 45 s, 3 meetings). UNVERIFIED. The web-search budget ran out (28 searches used) before I could check further.
- **GGD "Bloodhound":** not in the GGD wiki's role list. Treat as nonexistent unless shown otherwise.
- **GGD ghost rules, GGD default meeting times, Project Winter / Dread Hunger snow footprints:** UNVERIFIED.
- **The DbD scratch-mark spawn radius** isn't given on the wiki: UNVERIFIED.
- **Roblox mobile share and under-13 share of users:** not fetched. The "many on phones" premise comes from the brief.
- **No hard data** on how much spectating, ghost tasks or rewards reduce quitting after death: UNVERIFIED. Treat the recommendations as hypotheses to A/B test.
- The Brand (2026) and Stock & da Silva (2026) results assume idealised players. Use them for *direction* only.

---

## Sources

S1. Town of Us Reactivated, README (Investigator, Tracker, Detective defaults). https://github.com/eDonnes124/Town-Of-Us-R [A]
S2. Town of Us Reactivated, `Generate.cs` (option defaults/ranges). https://github.com/eDonnes124/Town-Of-Us-R/blob/master/source/Patches/CustomOption/Generate.cs [A]
S3. The Other Roles, README (Detective, Tracker, Camouflager/Morphling footprint effects). https://github.com/TheOtherRolesAU/TheOtherRoles [A]
S4. The Other Roles, `CustomOptionHolder.cs` (defaults). https://raw.githubusercontent.com/TheOtherRolesAU/TheOtherRoles/main/TheOtherRoles/CustomOptionHolder.cs [A]
S5. Dead by Daylight Wiki, Scratch Marks. https://deadbydaylight.wiki.gg/wiki/Scratch_Marks [B]
S6. Phasmophobia Wiki, Ultraviolet. https://phasmophobia.fandom.com/wiki/Ultraviolet [B]
S7. Phasmophobia Wiki, Salt. https://phasmophobia.fandom.com/wiki/Salt [B]
S8. Town of Salem Wiki, Tracker (ToS). https://town-of-salem.fandom.com/wiki/Tracker_(ToS) [B]
S9. Town of Salem Wiki, Lookout (ToS). https://town-of-salem.fandom.com/wiki/Lookout_(ToS) [B]
S10. Goose Goose Duck Wiki, Roles. https://goose-goose-duck.fandom.com/wiki/Roles [B]
S11. Goose Goose Duck Wiki, Detective. https://goose-goose-duck.fandom.com/wiki/Detective [B]
S12. Gameranx, Goose Goose Duck all roles explained. https://gameranx.com/features/id/418188/article/goose-goose-duck-all-roles-explained/ [B]
S13. Lawod, Feign roles and beginner's guide. https://lawod.com/?p=7366 [B]
S14. Dread Hunger Wiki, Spirit Walk. https://dread-hunger.fandom.com/wiki/Spirit_Walk [B]
S15. Unfortunate Spacemen (search snippets only): Unreal Engine developer interview https://www.unrealengine.com/developer-interviews/revving-the-engine-unfortunate-spacemen ; Steamah guide https://steamah.com/?p=38723 [C]
S16. Project Winter roles (search snippet only). https://vip-develop.gamepur.com/?p=141118 [C]
S17. Murder Mystery 2 Wiki, Footsteps. https://murder-mystery-2.fandom.com/wiki/Footsteps [B]
S18. Murder Mystery 2 Wiki, Sheriff. https://murder-mystery-2.fandom.com/wiki/Sheriff [B]
S19. Murder Mystery 2 Wiki, Murderer. https://murder-mystery-2.fandom.com/wiki/Murderer [B]
S20. Murder Mystery 2 Wiki, Spectate. https://murder-mystery-2.fandom.com/wiki/Spectate [B]
S21. RBLXGuide, MM2 roles guide (3-minute timer, win conditions). https://rblxguide.com/games/murder-mystery-2/updates/mm2-roles-guide [B]
S22. RBLXGuide, MM2 powers guide (Footsteps 40 s, X-Ray, Ghost, Sprint numbers). https://rblxguide.com/games/murder-mystery-2/updates/mm2-powers-guide [B]
S23. Innersloth, "Behind the Beans: Detective" (Sept 2025). https://www.innersloth.com/behind-the-beans-detective/ [A]
S24. Innersloth, "Behind the Beans: Tracker & Noisemaker". https://www.innersloth.com/behind-the-beans-tracker-noisemaker/ [A]
S25. Among Us Wiki, Detective. https://among-us.fandom.com/wiki/Detective [B]
S26. Among Us Wiki, Options. https://among-us.fandom.com/wiki/Options [B]
S27. Among Us Wiki, Options/Technical. https://among-us.fandom.com/wiki/Options/Technical [B, conflicting]
S28. among-us-protocol, GameOptionsData structure (defaults). https://github.com/roobscoob/among-us-protocol/blob/master/07_miscellaneous/01_the_structure_of_the_gameoptionsdata_object.md [B]
S29. Among Us Wiki, Kill. https://among-us.fandom.com/wiki/Kill [B]
S30. Among Us Wiki, Emergency meeting. https://among-us.fandom.com/wiki/Emergency_meeting [B]
S31. Among Us Wiki, Ghost. https://among-us.fandom.com/wiki/Ghost [B]
S32. Among Us Wiki, Influencer. https://among-us.fandom.com/wiki/Influencer [B]
S33. Among Us Wiki, Quick Chat. https://among-us.fandom.com/wiki/Quick_Chat [B]
S34. Innersloth, Info on Accounts (free chat age 13, guests Quick Chat only). https://www.innersloth.com/info-on-accounts [A]
S35. PCGamesN, Among Us best settings. https://www.pcgamesn.com/among-us/settings-best [C]
S36. Other community settings (search snippets): https://shacknews.com/article/121100/best-lobby-settings-among-us ; https://progameguides.com/among-us/best-settings-for-among-us ; https://gameranx.com/features/id/209614/article/among-us-use-these-settings-for-a-perfectly-balanced-game-community-settings-you-should-use/ ; https://sportskeeda.com/esports/news-among-us-recommended-settings-streamers-use ; https://digitaltrends.com/gaming/best-settings-for-among-us [C]
S37. The Global Gaming, Among Us average match length. https://theglobalgaming.com/gaming/average-match-time-length-among-us [C]
S38. Wikipedia, Mafia (party game). https://en.wikipedia.org/wiki/Mafia_(party_game) [B]
S39. Brand, M. (2026) "How to Defeat a Mafia (of Size 1)", arXiv:2611.16496. https://arxiv.org/abs/2611.16496 and https://arxiv.org/html/2611.16496v1 [A]
S40. Stock & da Silva (2026) "Cumulative suspicion and absorption dynamics in an agent-based Mafia game", arXiv:2607.24980. https://arxiv.org/abs/2607.24980 [A]
S41. Yao, "A Theoretical Study of Mafia Games", arXiv:0804.0071 (search snippet). https://arxiv.org/pdf/0804.0071 [A, not opened]
S42. Blood on the Clocktower, "Behind the Curtain 7: Balance". https://bloodontheclocktower.com/blogs/news/behind-the-curtain-7-balance [B]
S43. werewolv.es, "How to Balance a Game of Werewolf or Mafia". https://werewolv.es/how-to-balance-a-werewolf-game [B]
S44. Roblox Newsroom (Nov 2025), age checks and age-based chat. https://about.roblox.com/newsroom/2025/11/roblox-requires-age-checks-limits-minor-and-adult-chat [A]
S45. Roblox Newsroom (7 Jan 2026), age checks required to chat. https://about.roblox.com/newsroom/2026/01/roblox-age-checks-required-to-chat [A]
S46. Roblox Creator Docs, Humanoid (WalkSpeed default 16 studs/s). https://create.roblox.com/docs/en-us/reference/engine/classes/Humanoid.md [A]
S47. League of Game Makers, "Game Elements: Elimination". https://leagueofgamemakers.com/game-elements-elimination [B]
S48. Roblox DevForum, "Spectating feature without a disable option?" (search snippet). https://devforum.roblox.com/t/spectating-feature-without-a-disable-option/2331805 [C]
S49. Hive forum, "Detective Mode (MM)" suggestion (search snippet). https://forum.playhive.com/t/detective-mode-mm-hive/65914 [C]
S50. TechCrunch (7 Jan 2026), Roblox requires age checks to chat (search snippet). https://techcrunch.com/2026/01/07/roblox-now-requires-all-users-globally-to-complete-age-checks-to-access-chat/ [B]
