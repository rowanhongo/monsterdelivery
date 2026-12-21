# BONKED: skeleton social deduction, game plan (DRAFT v1, 2026-11-23)

Working title. Research behind every section: `research/r1-*.md` (streamers, comedy, design, platform, retention). Evidence grades: [A] official or primary data, [B] a single credible source, [C] inference.

## Locked by the user
- Everyone is a skeleton. Exactly ONE killer and ONE detective per round; everyone else is innocent. There are no factions and no bird kinds.
- The detective sees footprints, and the killer's footprints look different. The detective can never prove the role.
- Comedy comes first. Plays like Murder Mystery 2 crossed with Mafia / Among Us.
- Rejected: bone-debt / missing-bone clues, and the fox theme.

## The game in one line
Up to 12 skeletons tidy Rattlebone Manor before sunrise. One of them is secretly **the Bonker**, who bonks skeletons into piles of bones. One is secretly **the Inspector**, whose monocle shows footprints: everyone's are plain, the Bonker's are red. Find a bone pile, call a meeting, vote someone into the Bone Cannon.

## Why this game, and why now
- The genre is proven, but its talking half is empty.
  - Chase games where nobody talks dominate: MM2 averaged 423K players in October 2026, Forsaken 49K, Violence District 53K.
  - Talk-and-vote games are tiny: Flicker has about 300 concurrent players [B, r1-platform §2].
- That's because since January 2026 chat needs an age check and only works between nearby age bands, so about half of a young lobby can't text the room [A, r1-platform §1].
- **The opening:** a social-deduction game whose meetings work with no typing at all. Voting, pointing, claims and evidence all run on taps, with voice and text as extras.
- I found no skeleton social-deduction game [C]. Roblox lowers discovery for "near-identical visuals and titles" [A], and skeletons look unlike MM2's knives and Among Us beans.
- Skeleton memes are year-round now, not just October: the shield-bang meme was Know Your Meme's Meme of the Month in January 2026, and the 💀 "I'm dead" slang is everywhere [B, r1-comedy §1].

## Roles
| Role | Count | Knows | Does |
|---|---|---|---|
| Skeleton (innocent) | everyone else | own role only | chores, reports, votes |
| Inspector | 1 | own role only | MONOCLE: footprint snapshots; cannot prove it |
| Bonker | 1 | own role | BONK, closets; wins at 1-vs-1 |

- **Role draw:** a visible "Bonker chance", like TTT and MM2. It grows each round you aren't picked and resets when you are. Nobody is the Bonker twice in a row.
  - A new player is guaranteed to be the Bonker within their first 3 rounds.
  - The Inspector is drawn from players who were innocent last round and aren't AFK. Anyone can opt out of being Inspector.
  - **Role chance is never sold.** Flicker sells "2x chance", which in 6–12-player lobbies is pay-to-win and possibly a paid odds booster [C, r1-platform §4].
- **The ejection reveal only ever says "WAS / WAS NOT THE BONKER".** It never reveals the Inspector, so a claim stays unprovable and the Bonker can counter-claim [B, r1-design §3.3].

## The round (target 3.5 min at 6–8 players, 5 min at 9–12)
1. **Lobby (≤15 s).** Players wander the manor foyer and see their Bonker chance. The round starts at 4+ players. Below 4, the foyer becomes a toy room with an INVITE button. No voting bots.
2. **Role reveal (3 s).** A full-screen card. The Bonker's card shows their bonker swinging. The Inspector's card shows the monocle popping into place.
3. **Night.** Each player gets 3 chores. The SUNRISE bar fills over time, and each chore pushes it forward. At sunrise, the skeletons win.
   - Chores are 5–8 s actions on mobile: dust the dinosaur skeleton, polish the skull collection, play three organ notes, sweep cobwebs, wind the grandfather clock.
4. **Kill.** BONK needs a target within 6 studs.
   - The first bonk unlocks at 20 s. The cooldown is 25 s at 6–8 players and 15 s at 9–12.
   - The victim's scream is heard across the whole map but gives no location.
   - The body collapses into a bone pile (see Comedy).
5. **Report.** Walk up to a pile and press REPORT. Or ring the Bell: 1 per round at 6–8 players, 2 at 9–12, not in the first 45 s.
6. **Meeting (45 s at 6–8, 55 s at 9–12).** See below. All footprints are wiped.
7. **Bone Cannon.** The most-voted player is fired.
   - A tie, or a skip plurality, ejects nobody. Players who don't vote count as skip. Votes are public at the reveal.
8. **End.**
   - **Skeletons win** by cannoning the Bonker, or at sunrise.
   - **The Bonker wins** at 1 vs 1.
   - A Bonker who leaves gives the skeletons a full-reward win.
   - If the Inspector dies or leaves, the monocle drops for anyone to pick up, like the sheriff's gun in MM2.
9. **Results (≤12 s), then the next round.** Coins, XP, Bonker chance for next round, and at most one prompt (invite or capture). Dead air between rounds stays at or under 15 s [B, r1-retention].

Pacing is checked by sim (round 2). Targets: the Bonker wins 40–55% of rounds, and the Inspector's first accusation is right in at most 35% of rounds [C, r1-design §7].

## The footprints (the core mechanic)
**Why they need limits.** If the Inspector could see trails all the time, the freshest print would always sit under the Bonker's feet and the game would be solved. Among Us's own Detective role was redesigned after playtests because guaranteed killer info "exposed the Impostor too fast" [A, r1-design §1.2].
- The maths: with one killer, a perfectly informed detective cuts the killer's win rate from about 45–62% to about 12–25% [A maths, r1-design §2.1].

**The rule** (keeps your locked decision exactly):
- **MONOCLE button** (Inspector only). For 3 s it shows every footprint within 40 studs that is up to 12 s old. Everyone's prints are plain bone-white, and the Bonker's are red.
  - The cooldown is 30 s at 6–8 players and 20 s at 9–12. The first use unlocks at 20 s.
  - Only the Inspector's client gets print data. Nobody else can see that they are looking.
- **Crowd cover.** While another living skeleton is within 12 studs of the Bonker, the Bonker's new prints come out plain.
  - Red trails therefore lead into a group of 2–4, not to one name. "It's one of you three" is the stream moment.
- **Closets ("skeleton in the closet").** Wardrobes in each zone connect for the Bonker only.
  - The red trail stops at a wardrobe door, and anyone seen stepping out of one is a clip.
- **Prints wipe at every meeting.**

**Why this shape:**
- Every tracker in real games is limited by fade (5–15 s), a cooldown and a radius:
  - Dead by Daylight scratch marks last 10 s.
  - Town of Us prints last 10 s.
  - Phasmophobia UV prints last 10–15 s.
- And the hunted side gets cover: Dead by Daylight's "Collective Stealth" hides tracks near teammates; the Among Us mods give killers vents [A/B, r1-design §1–2].
- The cooldown (20–30 s) is longer than the print lifetime (12 s), so you can't follow a trail continuously. Each look is a decision about where and when to look.

**Fallback if the Inspector still names the Bonker in more than about 35% of first meetings:** the Bonker's prints are red only for 10 s after a bonk. This bends the locked rule, so it's a fallback only.

## Meetings that work with no typing
Roblox rules [A, r1-platform §1.5]:
- Every player-to-player message has to go through TextChatService.
- Custom preset chat is capped at 12 phrases, one send per 10 s, with no questions, no greetings, and no phrases that combine into sentences.
- From May 2027 every preset must go through Roblox's Quick Words.
- **Game-written one-way messages and gameplay actions are allowed for every age.**

So the meeting is gameplay, not chat:
- **Auto evidence.** The game posts system lines: "Bones found in the LIBRARY by BLUE", and "Scream heard 14 s ago".
- **Live votes as pointing.** Tapping a portrait points at that player, and everyone sees a bony finger appear over the portrait. You can change it until time is up. For players who can't chat, the vote is their voice.
- **The monocle claim.** Anyone can tap "CLAIM INSPECTOR" and wear a monocle icon for the meeting. The Bonker can claim too. **Two monocles mean one is lying**, which is the meeting's best moment.
- **Quick Words** (Roblox's reviewed presets, all ages), gameplay calls only: "Red prints!", "I was doing chores", "Skip", "Not me", "Bell".
  - UNVERIFIED: whether a preset may name a player. Assume not.
- **Text chat and voice** for whoever has them. Voice routing with the Audio API:
  - proximity voice during the night
  - everyone hears everyone in meetings
  - the dead are muted to the living
  - ghosts get their own channel [A, r1-platform §1.6]

**Colour names.** Every skeleton gets one of 12 bone tints from a fixed palette, as Among Us does. "It was BLUE" works for streams, clips and players who can't chat. Names show the colour.

## Comedy: the moments we build on purpose
The principle: comedy is surprise plus a harmless violation. Physics gives a different gag every time, and the timing is fixed [B, r1-comedy §2].
1. **The collapse.**
   - The scream is cut off by a clatter, then the bones scatter in a short, tight physics pile, then their hat or hair lands on top last.
   - The jaw keeps chattering for 2 s and shows the victim's last Quick Word or chat line.
   - Coco gave its skeletons hair so they stayed recognisable, and Dry Bones' collapse is the same gag [B].
2. **"BONES FOUND!"** A splash card with the pile and the hat. The pile twitches, tries to stand up, and gives up.
3. **The Bone Cannon.** A beat of silence, then the cannon fires. The skeleton comes apart mid-air, the card reads "BLUE WAS NOT THE BONKER", and the hat drifts down to a sad trumpet "doot".
   - The doot is our own recording. Never the skull-trumpet image.
   - The frame stays fixed so it can be screenshotted, just as Among Us's ejection text became a meme template [B].
4. **Bonker reveal on a win.** "IT WAS RED ALL ALONG". Red does a bony victory dance on the piles while the ghost skulls look on.
5. **💀 "I'm dead" emote.** You laugh so hard your skull pops off and rolls. That's the slang made literal, and it works all year.
6. **Rib-drum rage emote** (our own animation, a nod to the shield-bang meme without the Skyrim clip).
7. **Rattle footsteps**, and a xylophone-rib hit on the bonk (the 1929 Skeleton Dance gag; the film is US public domain since 2025, and we take the gag, not the footage).
8. **Music** that cuts between calm, danger (when the Bonker is near; client-side, Bonker-agnostic? see open) and "bones found".
9. **Ghosts are floating skulls in their own hat.** They have ghost chat, a spectator camera and ghost chores that take up to 45 s off sunrise. They never affect the living, so a ghost can't point at the killer.

**Banned** [A/B, r1-comedy legal]:
- the Spooky Scary Skeletons song or melody, and the Living Tombstone remix
- the Skyrim animation
- Sans, Papyrus and Megalovania
- Skid and Pump
- the "oof"
- any realistic gore, blood, or flesh with connective tissue (which pushes the rating to Moderate)

Danse Macabre is a public-domain composition; we can use a fresh recording.

**Rating:** cartoon deaths, screams and mild fear come out as **Mild**, which still reaches Roblox Kids and Select [A, r1-comedy §5].

## Identity: your avatar, as a skeleton
- Everyone uses the same skeleton body, the same size (no tiny Bonker).
- We copy over the player's hats, hair and face accessories, and add their colour tint and a big name plate. Clothing comes off.
- One skeleton rig is built and applied once in the lobby, never mid-round. Layered-clothing re-dress drops frames [A, r1-platform §6].
- Test: 12 heavily dressed avatars on a low-end phone.

## The map: Rattlebone Manor (launch map)
- Crossing it takes 25–30 s at 16 studs/s, so it's 400–480 studs across. Two floors.
- 6–8 named zones, corridors included: Foyer, Library, Kitchen, Ballroom, Crypt, Gallery, Greenhouse, Attic.
- Each zone has a chore, a wardrobe (closet network) and a landmark you can read from above.
- Night lighting is moonlight plus warm candles: readable, not scary.
- A second map in the first content update, around week 6.

## Between rounds and the meta
- **Coins** come from chores, surviving, winning and correct votes, capped per round.
  - Levels have low early thresholds.
  - There are 3 daily quests with no streak penalty.
- **Fixed-price cosmetics only:**
  - bonkers (the Bonker's weapon skin, shown only when you're the Bonker: frying pan, trombone, rubber chicken, femur)
  - screams
  - collapse effects
  - cannon effects
  - ghost hats
  - emotes
  - bone tints for the lobby only (in rounds, tints are your assigned colour)
- **Never:** crates or paid random items, trading, role-chance sales, or ads.
- **Events:** a Christmas skin pack is possible for launch. Halloween 2027 is the anchor event: MM2's 603K record came at a Halloween launch [B].
- **Updates:** a small one every 2–4 weeks. A new map or role every 4–8 weeks [B, r1-streamers].

## Streamers and YouTubers
What creators need [B, r1-streamers]:
- **Free private servers with a host panel:**
  - cooldowns
  - meeting length
  - footprint timing
  - crowd cover on/off
  - the "WAS NOT" reveal on/off
  - bell count
- **Streamer mode:**
  - hides the server join info
  - shows colour names instead of usernames
  - hides the creator's own name plate
- **The dead stay entertaining:** spectate the Bonker's view, plus ghost chat and ghost chores.
- **Every big moment works muted, centred, and in a 30 s Roblox capture.** The game prompts a Capture at the reveal. Roblox Moments clips drop voice audio, so the gags can't depend on voice.
- **Share Links.** Creator Rewards pays 35% of a new player's first $100 for arrivals through your link [A].
- **Avoid paying creators until the game holds players on its own** [B].

## Launch reality (the 16+ gate)
- Since 19 May 2026, a new all-ages game is first shown only to age-checked players aged 16+. It opens to under-16s after 100 plays from "highly engaged" age-checked players within 60 days [A, r1-platform §3.3].
- Needs ID verification, 2-step verification, and a refundable 1,000 R$ fee or Premium.
- **Plan:** seed with friends and older teens, plus an Ads Manager Engagement campaign. Older streamers are the right first audience anyway.
- **Discovery signals:** first-60 s quits, play-through rate, D1/D7/D28, and co-play with friends [A]. A custom thumbnail is required. Run 2–5 thumbnails through Thumbnail Personalization.
- **Targets:** session ≥11 min, D1 ≥10%, D7 ≥1.5% [B, GameAnalytics 2025].

## Build order (greybox first; each step is playable)
0. **New place and new repo** (recommended). Monster Delivery stays untouched instead of being archived inside the place.
1. **Greybox loop.** Manor from parts, roles, BONK, a simple collapse, report, meeting with live votes and the cannon, sunrise bar plus 3 chores, the monocle with prints, ghosts spectating, results, fast requeue. Studio test bots to fill lobbies. Mobile and PC controls.
2. **Comedy pass.** Physics collapse and hat landing, scream, cannon, doot, emotes, music layers, closets, crowd cover.
3. **Identity.** Skeleton rig plus accessories, colours, name plates.
4. **Meta.** Coins, levels, daily quests, shop, Bonker chance UI, private servers and host panel, streamer mode, Share Links, Capture prompt.
5. **Art pass and launch kit.** Thumbnails, icon, trailer clip, creator kit.

## Open (decide in round 2)
- Danger music: should it react to the Bonker's distance? It would leak information. Probably not.
- Does the monocle claim count as compliant gameplay or as a "preset"?
- Minimum players: 4 or 5.
- Name: BONKED / Who Bonked Bones? / Rattlebone Manor.
