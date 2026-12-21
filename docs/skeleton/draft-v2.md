# SKULLDUGGERY. Game plan, DRAFT v2 (2026-11-23)

**Your decisions, 2026-11-23** (these override anything below that says otherwise):
- **Title:** Skullduggery. No game by that name comes up in Roblox's game search, under either spelling. "The Bad Bone" stays as the killer's name.
- **Knockouts to win:** 3 at 4–9 players, 4 at 10–12. The kill cooldown at 10–12 drops to 15 s. In the sim the killer wins 42–45% at 10–12 with rounds of about 3:30 (re-run 2026-11-23, 20,000 rounds per size).
- **Build-your-own skeleton:** 7 part slots: Skull, Rib cage, Backbone, Arms, Hands, Hips, Legs. Parts are unlocked, modelled in Blender, and cosmetic only, with the same body size and hitbox for everyone. The round colour still tints the bones, so "it was BLUE" keeps working.
- **The monocle:** only the Detective sees it on themselves.
- **Where:** in the Monster Delivery place. Monster Delivery's assets get archived into ServerStorage.Archive first.
- **Night jobs and the job board** (this replaces the milk pickups everywhere below):
  - Each player gets 3 short, funny museum jobs in different zones. Each takes about 3 s with one button, and each pays coins.
    - Examples: put the T-Rex's skull back on, polish the chattering skull collection, dust the sneezing mummy, feed the skeleton fish, wind the parrot skeleton, sweep up stray bones.
  - **Every finished job is logged, with the zone and the time, on a public job board.** Anyone can open it at any moment, at night and in meetings.
  - The Bad Bone can do jobs too, to build an alibi. A gap in someone's log at the time of the scream is a clue you read off the screen, with no chat needed.
  - Jobs never move sunrise.
  - The job board is the one button that is always on screen, on phones too. You asked for it to be checkable at any time.
- **Look (locked 2026-11-23):**
  - Every skeleton's bones are Bone Ivory `#F4EBD9`.
  - Your round colour shows as the **eye-socket glow and your name tag**. Any neck item you wear (the scarf is the free one) takes the round colour too. *(Changed 2026-11-23: the scarf is now a removable accessory, so it can't be the colour you rely on.)*
  - Cartoon proportions: big skull, a proper grin, real-ish ribs, bones thick enough to read on a phone.
  - Ink Night `#1E1A33` outlines.
  - The vibe comes from the user's dancing-sombrero-skeletons and spa-skeleton references (vibe only; we model our own).
  - **Cosmetics: 7 bone slots, plus Hat, plus Face.**
    - Hats: sombrero, spa towel turban, party hat, top hat, pirate bandana, chef's hat.
    - Face: cucumber slices, sunglasses, moustache.
  - Dancing is a core emote and also plays on the results screen.
  - The museum is moonlight plus warm candle and party lights.
  - The UI palette is Ink Night, Bone Ivory, Museum Gold `#FFC94A`, Velvet Red `#D94A5A`, Gallery Teal `#2FB8A8`, Moonlight `#9FB8FF`, and Bad Bone glow `#A6FF00` (no player tint is ever lime). The 12 player tints are Red, Blue, Green, Yellow, Orange, Purple, Pink, Cyan, Brown, White, Black and Grey.
- **Rig (2026-11-23): the R15 joint layout plus a Jaw bone, not R6.**
  - Dances and emotes are a core selling point, and R6 has no elbows, knees, waist or jaw.
  - Every bone mesh is rigid and weighted 100% to one bone, so a cosmetic part swap is a mesh swap.
  - Parts: Skull, Jaw, RibCage, BackboneUpper/Lower, Hips, plus per side UpperArm, LowerArm, Hand, UpperLeg, LowerLeg, Foot.
  - **Accessories are never part of the skeleton (2026-11-23).** The scarf, hats, glasses and face items are Roblox Accessories that attach by matching attachments (NeckAttachment, HatAttachment, FaceFrontAttachment, FaceCenterAttachment on the body) and can be put on, taken off or swapped. The library lives in `ServerStorage.Skullduggery.Accessories`. An accessory's outline goes inside it, joined with a Weld (a WeldConstraint gets left behind when the accessory moves).
  - **Bone slots swap meshes** on the existing parts (`MeshPart:ApplyMesh`), so joints, animations and outlines stay put. Every bone part ships with its own `<Part>Outline`.
  - **Black outlines are a must** (the user, 2026-11-23: "night and day"). Every bone and accessory gets one, sized for play distance (see `skull_skeleton.py`).
  - **Outlines stay at least 1.5 px wide at any zoom (2026-11-24).** Zoomed out, the fixed-width shells fell under 1 px and broke into dashes (the user's "blurry skull"). The client controller `OutlineLod` grows each shell as the camera pulls back (at most 0.1 studs per side), then hides the shells once they would need to be thicker than that and turns on a black Highlight outline instead (a fixed-pixel silhouette line), so a far skeleton keeps its outline and never goes black. Hiding the shells with no replacement made the lines vanish (the user, 2026-11-24). Size and visibility are set on this screen only.
  - **Keep the default skeleton** as built; no new import needed.
  - **Movement:** the user finds the current speed funny (WalkSpeed 42 from Monster Delivery's `Tuning.Movement.WalkSpeed`, at 1.6x scale with the default R15 walk). **The museum is sized like a Roblox murder-mystery map, not by walk time** (the user, 2026-11-24: the 1,190-stud greybox was "too huge for a roblox game"): ~300 x 215 studs, MM2-style maps being 150-225 studs square for normal avatars. It crosses in ~9 s at 42; if that is too frantic, walk speed is the knob. See `museum-layout.md`.
  - Build script: `tools/blender/skull_skeleton.py`. Model: `art/skullduggery/skeleton_base.blend`.
- **Museum build:** in order (walls, then lights, then exhibits). The layout, each room's contents and each room's jobs are planned before building.
  - Layout plan v3: `museum-layout.md`. 9 rooms (with the new **Spa**, the thumbnail room), mostly sharing walls, plus **three corridors**: the Tomb Tunnel (lurking), the Long Gallery (the main road) and the Dock Walk (the cannon line). The user rejected the v1 grid and then v2's 11 hallways (2026-11-24: "just a few really well placed ones"). Corridors have no jobs; the Storeroom is the one dead end. Café mess is chocolate milk and Spa mess is mud, because white prints don't show on white mess.
- **Round length:** the night clock is 2:45 and a whole round is about 3:00–3:30, about the same as a Murder Mystery 2 round.

This replaces `draft-v1.md`. Round rules: `rules-v2.md`. Research behind it, all in `research/`:
- `r1-*`: streamers, comedy, deduction design, platform, retention
- `r2-taste`, `r2-fun`: the two critics
- `r2-platform-check`: the Roblox rules fact-check
- `r2-balance`: the sim

Evidence grades: [A] primary source, [B] one credible secondary source, [C] inference.

## Locked by you
- Everyone is a skeleton. Exactly one killer (**the Bad Bone**) and one **Detective** per round; everyone else is innocent.
- The Detective sees footprints, and the Bad Bone's footprints look different. The Detective can never prove the role.
- Comedy comes first.
- Rejected: bone debt and the fox theme. Also dropped in v2: the name "Bonked" and the word "bonk", the haunted manor, chores, vents and closets, and crowd cover.

## The game in one line
At night in the Bone Museum, every skeleton climbs off its plinth. One of them is the Bad Bone. If it knocks out 3 skeletons before the doors open at sunrise, it wins. The Detective sees footprints in the sand, puddles and spilled milk. Find a bone pile, call a meeting, and fire someone out of the Bone Cannon.

## Why this game
- **The genre is proven, but its talking half is empty.**
  - Chase games where nobody talks are huge: MM2 had about 111K players on 18 Nov 2026 [B, r2-fun].
  - Talk-and-vote games are tiny (Flicker about 300 CCU) [B, r1-platform].
  - Chat needs an age check worldwide since 7 Jan 2026 and only works between adjacent age bands. 64% of daily players had checked by the end of Q3 2026; the share in our lobbies is unknown until we have analytics. Under-13s never have voice [A, r2-platform-check §1, §5].
  - **The opening:** meetings that work with no typing at all.
- **Nothing like it exists yet.**
  - No skeleton social-deduction game turned up.
  - "Who's the Bad Bone" and "Skeleton Suspects" are free on Roblox's own search [A, r2-platform-check §10].
  - Skeletons, a museum and bone piles look nothing like knives or Among Us beans. Roblox demotes "non-unique" games [A].
- **Honest caveat:** no social-deduction game broke out in autumn 2026. The lane is open, but demand is unproven [B, r2-fun].

## Names
| Thing | Name |
|---|---|
| Game | **Who's the Bad Bone?** (thumbnail text: "BAD BONE?") |
| Killer | the Bad Bone ("bad to the bone") |
| Detective | the Detective, who wears a monocle |
| The hit | **CLONK!** |
| The host | **Big Rex**, the T-Rex skeleton. He reads the role cards, opens meetings and pulls the cannon's lanyard. He is our recurring face for thumbnails |
| Eject | the Bone Cannon |

Words we never use: "bonk", "boink", and "bone" as a verb (all sex slang somewhere), and "Bone Zone" [B, r2-taste C4].

## Roles and the draw
- **Your killer chance is shown to you in the lobby.** It grows each round you aren't the Bad Bone, and nobody is the Bad Bone twice in a row.
- **Your first round is always innocent**, so newcomers learn by watching.
- **The Detective** is drawn from players who were innocent last round. AFK players are skipped silently.
- **Private servers:** the host can pick the Bad Bone and the Detective, for "1 Bad Bone vs 11 fans" videos.
- **Role chance is never sold.** A paid luck boost counts as a paid random item [A, r2-platform-check §9].

## The round (simulated: 40,000 rounds per lobby size)
| Step | Rule |
|---|---|
| Lobby | ≤15 s in the foyer. Starts at 4+ players. Below 4, it's a toy room with a "Find a fuller server" button |
| Role card | 3 s. Big Rex reads it in one line. The Detective's card shows a demo of odd prints |
| Night | **2:45 countdown to sunrise.** The clock pauses in meetings |
| Pickups | Milk bottles. Instant to collect, they pay coins and spread players out. You drink one and the milk splashes out through your ribs |
| CLONK | Instant, on a target within 6 studs. First unlock at 20 s . **One kill only, like MM2** (the user, 2026-11-24): one button, no throw (a ranged kill would skip the mess, so footprints stop working). Variety comes from clonker skins, each with its own sound and collapse gag. Built later |
| Kill cooldown | **The only number that scales:** 5 s at 4 players, 25 s at 5, 35 s at 6–7, 40 s at 8–12. It restarts after every meeting |
| Report | Walk up to a pile and press REPORT. Or ring the **one Bell** in the Dino Hall, any time |
| Meeting | 45 s, then the cannon |
| Cannon | The most-voted player is fired. A tie or a skip plurality fires nobody, and players who don't vote count as skip |
| **The Bad Bone wins** | **When 3 skeletons are out**, clonked or fired. The HUD shows 3 bone icons |
| **Innocents win** | By firing the Bad Bone, or at sunrise |
| Results | ≤12 s, then requeue |

**The win rule in one line:** "If 3 skeletons get knocked out, by clonks or by the cannon, the Bad Bone wins."
- Firing an innocent counts toward the Bad Bone's 3, so every vote matters.
- At 4 players, 3 out means everyone. The last innocent has to hide until sunrise.
- Why not 1 vs 1: there isn't time to reach it at 7+ players. The killer won 0–4% of rounds [A sim, r2-balance §3].

**Sim results at every lobby size, 4–12** [r2-balance]:
- The Bad Bone wins **46–50%** (target 40–55).
- The Detective sees odd prints in **77–82%** of rounds (target ≥70).
- The Detective's first accusation is right in **17–34%** of rounds (target ≤35).
- The median round is **3:05–3:29**. p90 is 4:32, and only 1–3% of rounds go past 5 minutes.
- In the stress test, 62 of 76 runs (every behaviour value at ×0.5 and ×1.5) passed every target. The biggest unknown is how fast a killer catches a lone victim, so the first playtest measures it (see Playtest).

## Footprints (the core mechanic)
- **The Detective always sees footprints**, with no button. Nobody else sees them.
- **Prints only show on mess:**
  - sand in Egypt
  - puddles in the Ocean Hall
  - dust in the Storeroom
  - spilled milk in the Café
  - about a third of the floor in total
  - Everyone can see the mess itself, just not the prints.
- **Everyone's prints are plain bone-white.** The Bad Bone's are a **drag-scrape** (its weapon dragging between the steps) in a glow colour that none of the 12 player tints use.
- **Prints fade after 30 s.** Every print and the dust are wiped at each meeting.
- **A clonk spills bone dust** about 20 studs around the pile. Prints on bone dust stay until the meeting, so the Bad Bone always leaves a trail away from a kill.
- **Auto-notes:** whenever the Detective sees odd prints, the game writes a line like "1:20, odd prints, EGYPT". It shows in the meeting, to the Detective only.
- **The Bad Bone's counterplay is visible:** step around the mess. A skeleton tiptoeing around a puddle is both a tell and a joke.
- **Why it's shaped this way.** A Detective who saw everything would solve every round: in Among Us, Detective roles were redesigned after guaranteed info "exposed the Impostor too fast" [A, r1-design]. Limiting prints by space explains itself ("it walked through the flour"), and leaves one rule on screen.
- **Tuning knobs, if a playtest disagrees:** fade time and how much floor is messy. Never a new rule.

## PLAY DEAD (everyone's troll move)
- Anyone, the Bad Bone included, can collapse into a fake bone pile **once per night, for up to 15 s**.
- Reporting a fake pile shows a big **"SIKE!"** splash, and no meeting is called.
- The Bad Bone can clonk a fake pile for real.
- The Bad Bone can also play dead to look like a victim.
- Why: every MM2 video format is built on a troll verb, and v1 gave innocents none. It is the chat-locked kid's joke and the stream's big laugh [B, r2-fun §1.2].

## Meetings with no typing
Everything here is gameplay UI with fixed meanings. Nothing is free text, and nothing can be chained into sentences [A/C, r2-platform-check §3–4].
- **Game-written evidence lines**, allowed for every player [A]:
  - "Bones found in EGYPT by BLUE"
  - "Scream heard 14 s ago"
  - "SIKE! GREEN was faking"
- **The meeting map** shows the pile's pin.
- **Finger-votes:** tap a portrait and a bony finger points at that player. The accused skeleton rattles harder the more fingers point at it. You can change your vote until time runs out.
- **CLAIM DETECTIVE:** one tap, once per meeting. The Bad Bone can claim too, and two monocles means one of them is lying.
  - A claimer may drop **one zone pin** on the map.
  - No drawing on the map: free drawing would make the game 16+ [A].
- **Quick Words:** Roblox's own reviewed phrases. They're fixed English phrases under 25 characters, with no names and no "!". Our own UI can't send them, and not every player has them yet.
  - Our wishlist: "Odd prints here", "I was in Egypt", "Not me", "Skip".
  - We submit a draft set early to see what passes. There's no custom preset wheel, because custom presets stop showing in chat from Feb–May 2027 [A].
- **Text chat and voice** for whoever has them.
  - Voice through the Audio API: proximity at night, everyone in meetings, the dead muted to the living, and a ghost channel [A].
- **Colour names:** 12 fixed bone tints, and name plates show the colour. "It was BLUE" works on stream and for players who can't chat.

## Comedy: built on purpose
Comedy is surprise plus a harmless violation. Physics makes each gag different every time, and the timing stays fixed [B, r1-comedy].
1. **CLONK.** A hit-stop frame with a big "CLONK!", then a xylophone-rib hit.
2. **The collapse.**
   - The scream is cut off by a clatter, and the bones land in a tight physics pile.
   - The hat or hair lands on top last.
   - The jaw keeps chattering for 2 s with a **game-written** last word ("I was so young!", or the victim's colour). Never the player's own chat: that would get around Roblox's age bands [A, r2-platform-check §4].
3. **"Who got you."** A 3 s replay for the victim. "RED?! I trusted you!" is the clip.
4. **BONES FOUND!** A splash card. The pile twitches, tries to stand up, and gives up.
5. **SIKE!** The fake pile jumps up and does a dance.
6. **The Bone Cannon.**
   - A beat of silence, then the boom.
   - The skeleton comes apart mid-air.
   - The card reads "BLUE WAS NOT THE BAD BONE" over our own sad trumpet "doot".
   - The fired bones **stay stuck in the whale skeleton** for the rest of the round.
   - The frame holds still so it can be screenshotted.
7. **Sunrise freeze.** The doors open and every living skeleton snaps into a random silly exhibit pose with a plaque.
8. **Bad Bone wins.** "IT WAS RED ALL ALONG". Red dances on the piles while the ghost skulls watch.
9. **Emotes:**
   - 💀 Skull-pop: you laugh so hard your skull rolls off, the "I'm dead" slang made literal.
   - Rib-drum, our own nod to the shield-bang meme.
10. **Rattle footsteps**, and milk splashing through ribs.

**Banned:**
- the Spooky Scary Skeletons song or melody, and the Living Tombstone remix
- the Skyrim animation
- Sans, Papyrus and Megalovania
- Skid and Pump
- the "oof"
- the skull-trumpet image
- the Night at the Museum name or characters

We can use a fresh recording of Danse Macabre, which is public domain [B, r1-comedy].

**Rating: Mild.** Cartoon skeletons with no tissue, organs or blood, no pain reactions and no gambling scenes. Screams count as mild fear, and falling apart counts as unrealistic violence [A, r2-platform-check §6]. Check the IARC preview, since some regions may show 7+.

## Death and ghosts
- After the 3 s replay you're a floating ghost skull wearing your hat.
- Ghosts get ghost chat, voice on the ghost channel, free spectating, and **ghost pickups that pay coins only**. Ghosts never affect the living.
- A player who joins mid-round spectates until the next round.
- Every pile looks the same, including a dead Detective's. A dead Detective means no Detective for the rest of the round.

## Identity: your avatar as a skeleton
- One shared skeleton body, all the same size.
- We keep your hats, hair and face accessories and strip your clothing. Your body gets your assigned colour tint and a big name plate.
- It's applied once, at spawn in the lobby, with no respawns mid-round. Re-dressing drops frames [A].
- We use one route only: HumanoidDescription. Avatar Settings won't work with a StarterCharacter.
- Test gate: 12 heavily dressed avatars on a low-end phone (the Redmi).

## The map: the Bone Museum (launch map)
- **Walk speed 20, decided first.** The map is sized to it: 25–30 s across, so about 500–600 studs. One floor, so prints and phones stay readable.
- **8 zones**, each with its own mess and a landmark you can read from above:
  - Dino Hall, the centre: Big Rex and the Bell
  - Egypt: sand
  - Ocean Hall: puddles, and the whale skeleton the cannon fires into
  - Pirate Ship: the Bone Cannon
  - Space
  - Gift Shop
  - Café: spilled milk
  - Storeroom: dust
- **The look:** bright skylights plus moonlight. Readable and friendly, not scary, so it works all year.
- A small baked map sits top right. The meeting map pins the pile.
- **The second map**, around week 6, is a skeleton school: the Detective is a hall monitor and the eject is "detention".

## Phones: context buttons only
- CLONK shows only for the Bad Bone, and only while a target is in range.
- REPORT shows only beside a pile.
- PLAY DEAD is a small button that disappears once you've used it.
- The Bell is a world prompt.
- The vote, CLAIM, the pin and Quick Words live on the meeting screen.
- Emotes live in the lobby and in meetings.
- The Detective has no button at all.

## Edge states, defined
| Case | What happens |
|---|---|
| The Bad Bone leaves | Innocents win with full rewards |
| The Detective leaves or dies | No Detective for the rest of the round |
| Someone leaves mid-meeting | Their vote is dropped and their portrait greys out |
| An innocent is fired | Counts toward the Bad Bone's 3 |
| Tie, or an AFK voter | Nobody is fired, and the AFK player counts as skip |
| 2 skeletons left alive | The meeting is skipped (it can only tie) |
| Joining mid-round | Spectate, then join the next round |
| Party bigger than the free slots | "Find a server with room for N" |
| Fewer than 4 players | Toy room plus "Find a fuller server" |

## Between rounds
- **Coins** come from pickups, surviving, winning and correct votes, capped per round.
- Levels have low early thresholds. There are 3 daily quests, with no streak penalty.
- **Fixed-price cosmetics only:**
  - **Clonkers**, the Bad Bone's weapon skin (frying pan, trombone, rubber chicken, femur). Shown in the lobby, on the results podium and in the reveal, so the flex gets seen.
  - screams
  - collapse effects
  - cannon trails
  - ghost hats
  - emotes
  - lobby-only tints (in rounds you wear your assigned colour)
- **Never:** crates, paid random items, trading, role-chance sales, or ads.
- **Events:** Halloween 2027 is the anchor event (MM2's 603K record came at Halloween) [B]. There is no Christmas pack, because the 16+ gate rules out a December launch.
- **Updates:** a small one every 2–4 weeks, and a map or mode every 4–8 weeks [B, r1-streamers].

## Streamers and YouTubers
- **Free private servers, with a host panel:**
  - pick the Bad Bone and the Detective
  - kill cooldown
  - meeting length
  - print fade
- **Streamer mode:** hides server join info, shows colour names instead of usernames, and hides the creator's own name plate.
- **Every big moment works muted and centred.** Video captures mute all voice, so no gag depends on voice [A].
- **Capture prompts:** only at the cannon reveal and on results, never during a meeting. They're gated on `IsContentSharingAllowed`, and there's no in-game feed of captures (that would risk a 16+ rating) [A].
- **Share Links:** Creator Rewards pays 35% of the first $100 from players new to Roblox, or back after 60+ days away. It only applies once the game averages 100+ daily players [A].
- **Don't pay creators until the game holds players on its own** [B].

## Launch reality
- **The 16+ gate.** New all-ages games are shown first only to age-checked players aged 16+. This started on 19 May 2026 in NZ, NL, AU and Indonesia, and went global on 16 Jun 2026.
  - A game opens to everyone after 100 unique plays from highly engaged checked players within 60 days [A].
- **To publish:**
  - ID: a government ID if you're 18+, face estimation if you're under 18
  - 2-step verification
  - the 1,000 R$ fee, or Plus or Premium held for 2 months in a row
  - the whole maturity questionnaire, answering yes to "users interact"
  - The docs give two different rules for refunding the fee. Expedited review costs 50,000 R$ [A].
- **Plan:** seed with friends and older teens, plus an Ads Manager engagement campaign. Older streamers are the right first audience anyway.
- **Ask Roblox before launch:** do finger-votes, the claim and the zone pin count as gameplay or as chat? There's no staff ruling yet. Our design follows the docs' definitions [C].
- **Discovery:**
  - first-60 s quits, play-through rate, D1/D7/D28, and co-play with friends [A]
  - a custom thumbnail, with 2–5 versions through Thumbnail Personalization
  - **Targets:** session ≥11 min, D1 ≥10%, D7 ≥1.5% [B].

## Playtest: what the first one measures
1. Seconds from "cooldown ready" to a clonk. This is the sim's biggest guess. Re-fit the cooldown table with `python -I skeleton_sim_v2.py recover`.
2. Whether the Detective sees odd prints in ≥70% of rounds.
3. How kids who can't chat vote. The vote model is borrowed and unchecked.
4. 4-player rounds. If the Bad Bone wins under 40%, fall back to 1 vs 1 with a 55 s cooldown at 4 players only [r2-balance §7].

## Build order (greybox first, every step playable)
0. **A new place and a new repo**, so Monster Delivery stays untouched. This is the one decision left for you.
1. **The greybox loop:**
   - the museum from parts, with the mess areas
   - roles and CLONK
   - a simple collapse, report and Bell
   - meetings with live votes, claims and pins, and the cannon
   - the night clock and pickups
   - passive prints, bone dust and auto-notes
   - Play Dead
   - ghosts and spectating
   - results and requeue
   - Studio test bots, mobile and PC controls, walk speed 20
2. **Comedy pass:** CLONK hit-stop, physics collapse and hat, chatter, the replay, SIKE, cannon and doot, bones in the whale, the sunrise freeze, emotes, music.
3. **Identity:** skeleton body plus accessories, colours and name plates. Phone performance test.
4. **Meta:** coins, levels, quests, shop, the killer-chance UI, private servers and the host panel, streamer mode, Share Links, capture prompts.
5. **Art and launch kit:** Big Rex, thumbnails, icon, trailer clip, creator kit.
