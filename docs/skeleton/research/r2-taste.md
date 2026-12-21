# Round 2 review: the developer's taste vs draft v1 (2026-11-23)

Reviewer brief: predict every complaint the developer will make about `draft-v1.md`, and give a fix for each.

**How I read his taste.** I read Monster Delivery's DECISIONS (D1-D81 and the Rejected list), SPEC, MARKETING, ART_DIRECTION and PROGRESSION_LOOP. I read Jungle Juice's 00 plan, 03 retention and 06 extraction plan. I read the memory feedback notes. The patterns that repeat:

| His pattern | Where it shows |
|---|---|
| Rejects iteration on hits ("not innovation") | MD D13 rejected the ring-of-pens hub as Grow a Garden / Steal a Brainrot; JJ rejected Steal-an-Egg clones |
| Cuts anything that is complexity, not fun | JJ cut cards, enemies, gear, night variants ("confusing"); MD cut slides (D25), the POP button (D61), choice at spawn (D49), 16 houses as "too many for kids" (D80), and the whole cocoon-era system list (D81) |
| Anything that feels like gambling goes | crates, then baskets, then "babies are BUILT, never rolled" (D69-D74); the paid-random-items BIG NOTE |
| Walking always felt slow | walk speed 16, then 18.4, 21 and 42 across D32, D33 and D72 |
| Phones: context buttons only | MD D68: "No permanent touch buttons… Phones only get context buttons when usable" |
| Short, plain words that auto-translate | MD D65 |
| Wacky named characters carry the brand | the jacked Boss stork, the goth sister, TUNG; MARKETING: "Recurring characters that people recognise across clips" |
| Bright, warm, readable art | Plush Post golden hour, anime daylight (D311); "vibrant, not circus" (D36) |
| Every state defined before coding (died, left, extracted) | JJ 06 "Quality bar" |
| The greybox must feel final, and he complains when it doesn't | the greybox-feels-final note, MD D21 |
| Hates being misled about his own locked decisions | the never-guess, fix-what-was-asked and port-means-port notes |

---

## 1. Predicted complaints, most likely first

### C1. "This is just Among Us with skeletons." (very likely)
Count the Among Us parts in v1:
- chores plus a bar the chores fill (tasks and the task bar)
- the Bell (the emergency button)
- closets (vents)
- colour names
- ghosts doing chores (ghost tasks)
- the "WAS NOT THE BONKER" text (the ejection screen)

Roblox already has Among Us and TTT copies ("Impostor", "Traitor Town": [rowatcher 2026](https://rowatcher.com/news/why-social-deduction-games-rule-roblox-in-2026)). He killed Monster Delivery's hub for being "iteration, not innovation" (MD D13).

**Fix:** keep only the Among Us parts he asked for (meetings, the vote and the eject reveal). Make the rest MM2 or skeleton-native:
- **Cut closets.** They are vents with a pun on top, and "skeleton in the closet" is an idiom 9-year-olds and translated players won't get.
- **Replace the 3 chores and the sunrise bar with MM2-style pickups and a fixed sunrise clock.**
  - Pickups are instant: no 5-8 s holds on a phone and no chore UI.
  - They spread players out, as MM2's coins do, and they are the currency.
  - Make them milk bottles (the "skeleton calcium" joke, [KYM](https://knowyourmeme.com/memes/skeleton-calcium)): you drink and it splashes out through your ribs.
  - Sunrise is a plain countdown, so a round's length is predictable for streamers.
- Pitch the game on what's new: **footprints plus skeleton physics comedy**. Among Us is the familiar layer, not the product.

Honest caveat: I found no data that kids find Among Us tasks boring. PC Gamer even has a piece defending them ([PC Gamer](https://www.pcgamer.com/performing-menial-tasks-is-my-favourite-part-of-among-us/)), and the complaints I found are anecdotes ([Sportskeeda](https://sportskeeda.com/esports/among-us-task-wins-mistake-many-playgroups-make)). The case against chores is that they copy Among Us and are slow on a phone, not that they bore kids.

### C2. "Too complicated. Complexity disguised as depth." (very likely)
The footprint mechanic alone stacks 10 rules:
1. the MONOCLE button
2. a 3 s view
3. a 40-stud radius
4. a 12 s print age
5. a cooldown that depends on lobby size
6. a 20 s first unlock
7. crowd cover inside 12 studs
8. the closet network
9. wipe at meetings
10. a fallback rule

Then:
- The Bell has per-size counts and a 45 s lock.
- Meetings, kills, the monocle and round length each have their own per-size numbers.
- The role draw has a visible chance, a new-player guarantee, a no-repeat rule, an AFK filter and an Inspector opt-out.

He cut far less than this from Jungle Juice and Monster Delivery.

**Fix: one visible rule for footprints** (details in C3). Then:
- one Bell per round at every lobby size
- one set of numbers, with only the kill cooldown scaling by lobby size
- the role draw is a visible chance plus "never twice in a row", and nothing else (see section 2)

### C3. "I said the killer's footprints look different. Why are they plain?" (likely, and it will feel like being misled)
- Crowd cover makes the Bonker's prints **plain** whenever someone stands within 12 studs. The draft says this "keeps your locked decision exactly". It doesn't, and the fallback says outright that it bends the rule.
- A first-time Inspector watching a red trail turn plain will think the game is broken. Hidden rules look like bugs.
- It also only pays off in speech ("it's one of you three"). The draft's own premise is that half the lobby can't type, so most players can't pass that on.

**Fix (keeps the lock to the letter, removes the button):**
- **The Inspector always sees footprints. Nobody else does.**
  - Everyone's prints are plain bone-white, and the Bonker's always look different.
  - Prints fade after about 8 s and are wiped at every meeting.
- **Prints are only left on messy floor**: dust, flour, spilled sand, puddles. That is about a third of each zone, and anyone can see the mess itself.
- The limit is in the space, so it explains itself ("he walked through the flour").
  - The Bonker's counterplay is visible: step around the mess, which is a readable and funny tell.
  - The Inspector has to be near and on time.
- It's still unprovable, and the Bonker can still hunt the Inspector.
- If the round-2 sim says the Inspector is still too strong, turn **one** knob (fade time or how much floor is messy). Never add a new rule.
- Bonus: the Inspector needs no button.

### C4. "Bonk means sex." (likely: the docs are written in British English)
- Oxford Learner's Dictionaries marks *bonk* as British informal for "to have sex with somebody" ([Oxford](https://www.oxfordlearnersdictionaries.com/us/definition/english/bonk_2)).
- Merriam-Webster gives the same sense, "chiefly British" ([M-W](https://www.merriam-webster.com/dictionary/bonk)).
- Online, "BONK" is the "Go to Horny Jail" doge meme ([KYM](https://knowyourmeme.com/memes/go-to-horny-jail/); [KYM Bonk Cheems](https://knowyourmeme.com/memes/bonk-cheems)).
- Put it next to "bones" and **"Who Bonked Bones?" reads as innuendo to every UK, Australian and New Zealand viewer.** "The Bonker bonks skeletons" is no better.
- A Roblox experience called "💥Bonked!" (a duels game) already exists ([creator profile](https://www.roblox.com/users/791591866/profile)), which hurts the title on search and on Roblox's near-identical-title rule.

**Fix:** take "bonk" out of the title and the role name (see section 4). The hit sound effect can be "CLONK!".

### C5. "Red prints, and a player called RED?" (likely at the first greybox)
- The Bonker's prints are red, one of the 12 tints is surely red, and the draft's own win card reads "IT WAS RED ALL ALONG". The Quick Word "Red prints!" will be read as an accusation of RED.

**Fix:**
- The Bonker's prints get a **shape plus a colour that is not one of the 12 tints**, for example a scrape line dragged between the prints (the weapon) in a glow colour no tint uses.
- Rename the Quick Word to "Odd prints!" or "Bad prints!".

### C6. "Walking feels slow." (likely; it happened three times in Monster Delivery)
- The map maths uses 16 studs/s. He raised Monster Delivery from 16 to 18.4, then 21, then 42 (D32, D33, D72).

**Fix:**
- Choose the speed first (about 20) and size the map to it (25-30 s across, so about 500-600 studs).
- Put the speed in the first greybox walk test, not in a later pass.

### C7. "What do dead people do for four minutes?" (likely; the Jungle Juice research was about exactly this)
- A player bonked at 30 s waits up to about 4.5 minutes. The Among Us developers admitted that being dead was boring (r1-retention §2.2).
- The draft also contradicts itself: ghosts "never affect the living" but their chores "take up to 45 s off sunrise".

**Fix:**
- **Cap every round at about 4 minutes.** MM2 keeps death cheap with rounds of 3 minutes or less (r1-retention).
- **On death, play a 3 s "who got you" replay.** The streamer's "RED?! I trusted you!" is the clip.
- After that: free spectating, ghost-only chat and harmless ghost toys.
- Ghosts can keep collecting pickups **for coins only**, the Goose Goose Duck rule (r1-retention). This adds no new system and has no effect on the living.

### C8. "A haunted manor? MM2 already has Mansion." (likely)
- MM2's Mansion 2 is one of its most-voted maps ([Sportskeeda](https://www.sportskeeda.com/roblox-news/what-active-maps-in-roblox-murder-mystery-2); [rblxguide](https://rblxguide.com/games/murder-mystery-2/updates/mm2-maps-guide)).
- A spooky manor also pulls the game back to Halloween, which works against v1's claim that it plays all year. Skeleton memes like "doot" come back mainly in October ([KYM skull trumpet](https://knowyourmeme.com/memes/skull-trumpet-doot-doot)).
- It goes against his bright art too (Plush Post golden hour, the D311 daylight).

**Fix:** the museum setting in section 4.

### C9. "Too many buttons on the phone." (likely, given MD D68)
- v1 has BONK, MONOCLE, REPORT, BELL, chores, emotes, Quick Words and CLAIM INSPECTOR.

**Fix: context buttons only.**
- BONK appears only for the Bonker, and only while a target is in range.
- REPORT appears only beside a pile.
- The Bell is a world prompt.
- Quick Words, CLAIM and the vote live on the meeting screen.
- Emotes live in the lobby and in meetings.
- With passive prints, the Inspector has no button at all.

### C10. "Picking up the monocle proves who the new Inspector is." (medium)
- When an Inspector dies, the MM2-style monocle drop lets anyone see who grabs it, which breaks "can never prove the role". It is also one more system.
- Also check: the Inspector's own bone pile must **not** show a monocle, or dying reveals the role.

**Fix:**
- Cut the drop. A dead Inspector means no Inspector, and that is the stakes. The Bonker hunting the Inspector is the game's tension.
- Make sure every pile looks the same.

### C11. "Which is the bonker, the player or the stick?" (medium)
- "Bonker" is both the role and the weapon skin category.
- The weapon skin, the main thing you buy, is only seen in roughly 1 round in 8. MM2's knives sell because of trading ([parent guide](https://screenwiseapp.com/guides/parent-s-guide-to-roblox-murder-mystery-2)), and trading is banned here.

**Fix:**
- Rename the weapons (for example "bats").
- Show the equipped weapon in the lobby, on the results podium and in the final reveal, so the flex gets seen.

### C12. "Why is a brand-new player the killer?" (medium-low)
- "Guaranteed Bonker within the first 3 rounds" hands a confused newcomer the role that decides the round for 11 people. It also can't be kept on launch day, when everyone is new.

**Fix:** drop the guarantee. Keep the visible chance and "never twice in a row".

---

## 2. Too complex: cut or simplify

| Item | Verdict |
|---|---|
| Crowd cover | **Cut** (C3). It is a hidden rule, it bends the lock, and it only pays off in speech |
| Closets | **Cut** (C1). Post-launch idea if the Bonker needs an escape: "Play Dead", collapsing into a fake pile among the exhibit bones |
| MONOCLE button, cooldowns, first-use timer | **Cut**. Passive prints on messy floor instead (C3) |
| The red-only-after-a-bonk fallback | **Cut**. One tuning knob, never a rule swap |
| 3 chores each plus a sunrise bar | **Replace** with instant pickups and a fixed clock (C1) |
| Ghost chores that move sunrise | **Cut**. Ghost pickups pay coins only (C7) |
| Per-size numbers for the Bell, meetings, monocle and round | **One set.** Only the kill cooldown scales |
| Bell rules (1 or 2 per round, 45 s lock) | **1 Bell per round**, usable at any time |
| Role draw extras (new-player guarantee, AFK filter, Inspector opt-out) | Keep the visible chance and no-repeat. AFK players are skipped silently. **Cut** the guarantee and the opt-out |
| Monocle pickup on death | **Cut** (C10) |
| Danger music by distance | **Cut** (it leaks information; the draft says "probably not" already) |
| Christmas skin pack at launch | **Cut**. The 16+ gate needs 100 engaged plays in 60 days first, so a December launch is unrealistic |
| Host panel with 6 toggles | Keep, but ship 3 at launch: kill cooldown, meeting length, footprint fade. The rest come later |

## 3. "What about X?" Gaps he will ask about

1. **A character.** v1 has no mascot.
   - r1-streamers 6.2 recommended a named host for thumbnails and fan art, and his own MARKETING plan leans on recurring characters (the Boss stork, TUNG).
   - Add a host who reads the role cards in one line, opens meetings and pulls the cannon's lanyard. With the museum setting, that is the T-Rex skeleton or the night guard.
2. **A map.**
   - "Bones found in the LIBRARY" means nothing to someone who doesn't know where the library is.
   - He asked for baked top-down maps in Jungle Juice and Anime Nexus. Show a small baked map top right, and pin the pile on it in the meeting.
3. **Teaching the first round.** A 3 s role card can't teach a new Inspector what odd prints are. The host's one line plus a demo print on the card does.
4. **Fighting back or running.**
   - MM2 is "cartoon tag", and its clips are chases and sheriff shots. v1's bonk is instant, so nobody ever gets away.
   - Option: a 0.4 s visible wind-up. A missed bonk leaves the Bonker stuck for 1 s, and the survivor knows who it was, which makes a great meeting.
   - Test it in the sim before adopting it.
5. **Edge states** (his JJ quality bar). Define these before coding:
   - the Inspector or the Bonker leaves mid-meeting
   - the ejected player is the Inspector
   - a tie with one player AFK
   - joining mid-round (spectate)
   - a party bigger than the free slots
   - 3 players left at sunrise
6. **What a small server shows.**
   - The draft has no voting bots, the minimum is 4, and the game launches behind the 16+ gate.
   - Say what a lone player sees for the first weeks: a toy room, an invite button and a countdown that pulls players into fuller servers.
7. **Who the jokes are for at launch.** The first audience is 16+, the target is 9-16. Say which jokes land for both, and keep the comedy physical, not slang.

## 4. Names and setting

**Verdict.** Drop "Bonk" from the title and role (C4). Drop "Rattlebone Manor" as the launch map (C8). Keep the **Bone Cannon**: it is clear, funny and safe.

Use his own words for the roles: his locked notes say "killer" and "detective".

| Slot | v1 | Pick | Alternatives |
|---|---|---|---|
| Title | BONKED / Who Bonked Bones? / Rattlebone Manor | **Who's the Bad Bone?** | **RATTLED** (one word: skeletons rattle and you're rattled; no Roblox match found in my search), **Skeleton Suspects** (searchable for "skeleton") |
| Killer role | the Bonker | **the Bad Bone** ("bad to the bone") | the Culprit, the Rattler |
| Detective role | the Inspector | **the Detective**, still wearing the monocle | Inspector is acceptable |
| Hit sound | BONK | **CLONK!** | THWACK |
| Avoid | | the verbs "bonk", "bone" and "boink" (all are sex slang somewhere), and "Bone Zone" | |

No search found a Roblox game called "Rattled", "Skeleton Suspects" or "Bad Bones". Check Roblox's own search before locking a name.

**Setting pick: the Bone Museum after closing.**
- **The premise.** Every skeleton in the museum climbs off its plinth at night. One of them has gone bad. Survive until the doors open.
  - Sunrise has a reason: the doors open at sunrise.
  - The "dust the dinosaur" chore in v1 already points this way.
- **The end of a round.** When the doors open, every living skeleton snaps into a silly exhibit pose: a freeze-frame screenshot moment.
- **The Bone Cannon** sits in the Pirate wing.
- **Zones:** Dino Hall, Egypt, Pirate Ship, Ocean Hall (whale skeleton), Space, Gift Shop, Café, Storeroom.
- **The mess where prints show is native to each zone:** sand in Egypt, puddles in Ocean Hall, dust in the Storeroom, spilled milk in the Café.
- **The look** is bright skylights and moonlight, not spooky, so it plays all year and fits his art.
- **Why it's safe as a choice:**
  - No Roblox game with this premise turned up in my search.
  - "Exhibits come alive" is a familiar trope ([franchise](https://en.wikipedia.org/wiki/Night_at_the_Museum_(franchise))). Use the trope, never the film's name or characters.
- **Alternatives:**
  - Skeleton School: relatable for 9-16; the detective is a hall monitor and the eject is "detention". It suits a second map.
  - Calcium Gym: milk and calcium jokes.
  - The manor can come back later as a seasonal map.

## Sources
- rowatcher, "Why social deduction games rule Roblox in 2026" (Impostor, Traitor Town, Flicker): https://rowatcher.com/news/why-social-deduction-games-rule-roblox-in-2026
- MM2 maps (Mansion 2 among the most voted): https://www.sportskeeda.com/roblox-news/what-active-maps-in-roblox-murder-mystery-2 ; https://rblxguide.com/games/murder-mystery-2/updates/mm2-maps-guide
- MM2 is "cartoon tag"; its economy is knives and trading (search summaries, [B/C]): https://nichegamer.com/mm2-on-roblox-and-why-it-still-pulls-in-millions ; https://screenwiseapp.com/guides/parent-s-guide-to-roblox-murder-mystery-2
- "bonk" as British slang for sex: https://www.oxfordlearnersdictionaries.com/us/definition/english/bonk_2 ; https://www.merriam-webster.com/dictionary/bonk
- The bonk memes: https://knowyourmeme.com/memes/go-to-horny-jail/ ; https://knowyourmeme.com/memes/bonk-cheems
- The existing "Bonked!" Roblox experience (duels): https://www.roblox.com/users/791591866/profile
- Among Us tasks, for and against (anecdotal): https://www.pcgamer.com/performing-menial-tasks-is-my-favourite-part-of-among-us/ ; https://sportskeeda.com/esports/among-us-task-wins-mistake-many-playgroups-make
- The skeleton calcium and doot memes (doot comes back each October): https://knowyourmeme.com/memes/skeleton-calcium ; https://knowyourmeme.com/memes/skull-trumpet-doot-doot
- Skeleton games on Roblox are small (Skeleton Kingdom; a 1-CCU "skeletons roasting"): https://www.roblox.com/games/85235920168357 ; https://rowatcher.com/games/3451587128/small-update-skeletons-roasting
- Night at the Museum: no Roblox game with the premise found; the franchise: https://en.wikipedia.org/wiki/Night_at_the_Museum_(franchise)
- Flicker's Detective investigates players (DevForum guide): https://devforum.roblox.com/t/flicker-player-guide/205201
