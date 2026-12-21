# R2: Platform fact-check for the skeleton game

Checked on 2026-11-23 against `draft-v1.md` (sections "Why this game", "Meetings that work with no typing", "Identity", "Streamers", "Launch reality"), `rules-v2.md`, and `research/r1-platform.md`.

Method: I re-read the primary pages the last checker downloaded: Creator Docs pages, 13 DevForum topics (staff posts read from Discourse JSON), and the Q3 2026 shareholder letter. I then filled the gaps with web searches, fresh fetches of create.roblox.com and devforum.roblox.com, and Roblox's own public game search API (for the name check).

Grades: **[A]** primary source (Creator Docs, staff DevForum post, newsroom, shareholder letter). **[B]** one credible secondary source, or raw platform data. **[C]** my inference.
Status: **CONFIRMED**, **REFUTED**, **PARTLY** (right in part, needs a fix), **UNVERIFIABLE** (no source settles it).

---

## Verdict table

| # | Claim in the plan | Status | Grade | One-line correction |
|---|---|---|---|---|
| 1a | Since Jan 2026, text chat needs an age check | CONFIRMED | A | Global from 7 Jan 2026. AU/NZ/NL had it from 3 Dec 2025. |
| 1b | Chat only works between similar age bands | CONFIRMED | A | Your own band plus the bands just above and below it. Under-9s also need a parent. Trusted Connections (13+) are the exception. |
| 1c | About 64% of DAU are age-checked | CONFIRMED | A | 64% by the end of Q3 2026, a 7-day average. Roblox calls it an estimate. |
| 1d | "About half of a young lobby can't text the room" | UNVERIFIABLE | C | Roblox publishes no per-game figure. Say "a large share". Measure it later with the age-checked filter in your own analytics. |
| 2a | Since 19 May 2026, new all-ages games are shown first only to age-checked 16+ users | PARTLY | A | 19 May was NZ, NL, AU and Indonesia only. It went global on 16 Jun 2026. |
| 2b | Under-16s get the game after 100 plays from highly engaged age-checked users within 60 days | CONFIRMED | A | The docs say "100 unique plays", checked hourly. It started at 500. |
| 2c | To publish for all ages: ID verification, 2SV, and a refundable 1,000 R$ fee or Premium | PARTLY | A | Government ID if you are 18+, face estimation if under 18. Plus or Premium must be held 2 months in a row. You must also fill in the whole questionnaire and get Minimal, Mild or Moderate. |
| 3a | Custom presets: cap of 12, one send per 10 s, no questions, greetings or combinable phrases | CONFIRMED | A | These rules apply to presets you build yourself. Quick Words has its own limits. |
| 3b | Quick Words are Roblox's reviewed presets, for all ages | PARTLY | A | Up to 3 categories × 3–10 phrases, each under 25 characters. Some users still can't see them. Your scripts can't trigger them. |
| 3c | From May 2027, every preset must go through Quick Words | CONFIRMED | A | Also: custom presets "can no longer render in chat", and the preset policy changes by Feb 2027. |
| 3d | A preset or a game-UI button may name a player or a colour ("It was BLUE") | UNVERIFIABLE | C | A Quick Word can't hold a live name, because the phrases are fixed and not scriptable. Fixed colour phrases are untested, and staff avoided a direct question on accusations. A portrait tap isn't text. |
| 4a | Game-written system messages reach every player, unverified ones too | CONFIRMED | A | Staff say so outright. Creator announcements are one-way and aren't rate-limited. |
| 4b | Gameplay actions (tap to vote, zone pin, CLAIM button with an icon) are allowed for every age | PARTLY | C | No staff statement covers them. The written definitions support them. Keep each one non-text, fixed, limited and not combinable. |
| 4c | The jaw shows the victim's "last Quick Word or chat line" | REFUTED | A/C | Showing a player's chat line to the whole room outside TextChatService gets around the age bands. Code also can't read message text from May 2027. Cut it. |
| 5a | Audio API routing: proximity voice in rounds, everyone in meetings, the dead muted, a ghost channel | CONFIRMED | A | `UseAudioApi`, `Wire`/`AudioFader`, and `AccessType` + `SetUserIdAccessList` do all of this. |
| 5b | Who can use voice | CONFIRMED | A | Age-verified 13+ users in supported countries; others use ID. Under-13s never have voice. |
| 6a | Cartoon bone-pile death, screams, mild fear and a cannon stay "Mild" | CONFIRMED | A text, C fit | "Mild" covers repeated mild violence and mild fear, and screaming is listed as mild fear. "Characters falling apart" counts as unrealistic. |
| 6b | What would push it to Moderate | CONFIRMED | A | Realistic-looking violence or death, realistic blood, or "lack of flesh with realistic-looking connective tissues". Unplayable gambling content also counts. |
| 6c | Mild still reaches Roblox Kids (5–8) and Select (9–15) | CONFIRMED | A | It does, after the 16+ evaluation. Regional IARC ratings apply as well [C]. |
| 6d | (Not in the plan) In-game media-sharing tools | NEW RISK | A text, C fit | A game whose own tools share media that others can see is 16+ only. Whether a Capture prompt counts is unclear. |
| 7a | A game can force a skeleton body and keep the player's hats and hair | CONFIRMED | A | Avatar Settings → Custom Parts, or a HumanoidDescription. Neither works with a StarterCharacter. |
| 7b | Re-dressing mid-round drops frames | CONFIRMED | A | Layered clothing equip/unequip, death/respawn and scale changes still drop frames. The async fix was due "early 2026", and I found no word that it shipped. |
| 8a | Private servers can be free | CONFIRMED | A | Turn off "Requires Robux". Some under-13s can't join, depending on their settings. |
| 8b | Share Links: 35% of a new player's first $100 | PARTLY | A | Only users brand new to Roblox, or back after 60 days away. They must play 10+ min that day, and the game must average 100+ DAU for 60 days. |
| 8c | CaptureService can prompt a capture at a set moment | CONFIRMED | A | Screenshots and video clips of up to 30 s. |
| 8d | Moments clips drop voice audio | CONFIRMED | A | Voice is never recorded, and "all user voices are muted" while a video capture runs. Some music is cut too. |
| 9 | Selling "2x killer chance" would be a problem | CONFIRMED (the plan's ban is right) | A rule, C fit | Paid luck boosts are "probability modifier" paid random items. Roles aren't named, but the list says "not limited to". |
| 10 | Name collisions | Mostly free | B | No exact match for "Who's the Bad Bone", "Bad Bone", "Skeleton Suspects" or "Bone Museum". A dead game called "RATTLE" exists. "Bonked!" and "BONKER!" exist. |
| 11 | Roblox lowers discovery for near-identical titles and visuals | CONFIRMED | A | It's listed as "Non-unique games": metadata **and place files** that closely resemble existing games. |

---

## Details

### 1. Chat needs an age check, by band

**1a. Timeline [A] CONFIRMED.**
- The global launch post (7 Jan 2026) says users "who have not already completed an age check will see in-app prompts asking them to complete one to continue chatting." https://devforum.roblox.com/t/age-check-requirement-to-chat-now-live-globally/4226101
- The 18 Nov 2025 post's 3 Dec 2025 update says checks became "required to access chat in Australia, New Zealand, and the Netherlands." https://devforum.roblox.com/t/age-checks-to-access-chat-studio-team-create-and-links-on-roblox/4079702
- The check is Facial Age Estimation or ID.
- Unchecked users "will be unable to use any chat features (Experience, Party, Direct, or Voice)." (same post, FAQ)

**1b. Bands [A] CONFIRMED.**
- "By default, users in each age group can chat with users in the groups directly above and below theirs." (4226101)
- The bands are under 9, 9–12, 13–15, 16–17, 18–20 and 21+ (4539685, 30 Apr 2026 update).
- "Parental consent is required for users younger than 9 to access chat features." (4226101)
- If two users can't chat, "Neither user will see each other's chat; no message will appear for the other user." (4079702)
- Account tiers (Creator Docs, Kids and Select):
  - Kids chat is "Off by default".
  - Select chat is "Off for self-declared accounts".
  - https://create.roblox.com/docs/production/publishing/kids-and-select

**1c. Age-checked share [A] CONFIRMED.**
- The Q3 2026 shareholder letter says: "By the end of Q3'26, 64% of global DAUs had completed an age check, including more than 80% of DAUs aged 13 to 17."
- In key markets: "Australia, the U.S. and the U.K. ... reached 80%, 75% and 75%".
- Of the users who have checked: 34% are under 13, 37% are 13–17 and 29% are 18+.
- Caveat in the same letter: the figures are "estimates derived from limited information and evolving methodologies".
- https://s27.q4cdn.com/984876518/files/content_files/Q3-2026-Earnings-Shareholder-Letter.pdf

**1d. The "about half of a young lobby" estimate [C] UNVERIFIABLE.**
- 64% checked across the whole platform means about a third of users can't chat with anyone. A young lobby is probably worse, because band rules cut it further.
- No per-game figure exists.
- Creator analytics now show "what percentage of your Daily Active Users (DAU) is age checked" (4539685, 30 Apr 2026). Use that after launch.

### 2. The new-game gate and publishing requirements

**2a. Trial phase [A] PARTLY.**
- The rule is confirmed: "The game is first made available only to age-checked users 16 and older." https://create.roblox.com/docs/production/publishing/kids-and-select
- The date needs fixing:
  - 19 May 2026 was the rollout "in New Zealand, the Netherlands, Australia, and Indonesia" (DevForum 4630944).
  - The global launch was 16 Jun 2026: "Roblox Kids and Roblox Select accounts are live globally." (DevForum 4685717)
  - https://devforum.roblox.com/t/alternate-publishing-requirements-for-roblox-kids-and-select/4630944
  - https://devforum.roblox.com/t/roblox-kids-and-select-global-launch-upcoming-updates-to-eligibility-ads-manager-and-expedited-review/4685717
- Parents can still let a child into any non-18+ game through the "Approved Experience" control (Kids and Select doc, FAQ).

**2b. Threshold [A] CONFIRMED.**
- "Once the game reaches a benchmark of 100 unique plays by highly engaged age-checked users within a 60-day window..." (Kids and Select doc)
- Progress is "evaluated hourly".
- The entry bar was 500 at launch (4685717, 16 Jul 2026 update). The maintenance bar was cut from 100 to 25.
- A highly engaged player has "made a minimum purchase anywhere on Roblox in the last 60 days". They don't need to spend in your game.

**2c. Requirements [A] PARTLY.** The plan's list is incomplete. To reach all ages:
- Verify your account: "facial age estimation if you are under 18 years old, or through government ID if you are 18 years old or older."
- Enable 2FA.
- Hold Plus or Premium "for 2 consecutive months", or "Pay a one-time, refundable fee" of "1,000 Robux per game".
- Complete the **entire** Content Ratings Questionnaire and get Minimal, Mild or Moderate.
  - If you answer only the first question, the game gets "Content May Vary", which means 16+ only.
- Sources: https://create.roblox.com/docs/production/publishing/publish-games-and-places and the Kids and Select doc.
- The sources conflict on the fee refund:
  - publish-games-and-places says you get it back if the game "maintains 25 highly engaged players for 60 days".
  - The Kids and Select FAQ says "automatically refunded 90 days after your game becomes eligible".
  - Both agree it is forfeited only on permanent removal.
- Expedited review:
  - The current docs say "a one-time, refundable fee of 50,000 Robux per game".
  - The June post said 100,000 R$, with review "up to 48 hours".
  - Trust the docs, but check the Creator Hub before paying.

### 3. Presets and Quick Words

**3a. Custom preset rules [A] CONFIRMED.** From the Preset system guidelines:
- "Add a rate-limit (10 seconds per send)".
- "Limit the number of presets displayed to 12 or less for your Universe".
- "Presets should not incorporate any end marks or terminal punctuation".
- "Preset systems must not gain meaning when combined, repeated, or sequenced."
- Not allowed: "Questions or social questions" and greetings like "Hi!" "Hello!".
- Source: https://create.roblox.com/docs/chat/preset-system-guidelines
- Staff on 1 Apr 2026: "Yes/No" and greetings are "more social in nature" (4539685).

**3b. Quick Words [A] PARTLY.**
- Docs: "up to three custom categories, with three to ten Quick Words in each category. Each Quick Word must be fewer than 25 characters."
- Phrases are English only and auto-translated.
- They are "reviewed ... against the safety rules in the preset system guidelines". https://create.roblox.com/docs/chat/quick-words
- They exist so "players of all ages can safely coordinate gameplay".
- Not everyone has them yet. Asked "when all users will get quick chat?", staff replied: "We're working on expanding access to more users!" (DevForum 4932108, post 44)
- Scripts can't use them. Staff: "They are not scriptable at the moment." (post 45)
  - A Nov 2026 feature request asks for an API to send Quick Words from a custom UI (DevForum 4994430). So today your own UI can't trigger them.
- Review is strict and context-dependent. Staff: "Depending on the surrounding phrases some quick words may not be approved." (post 43)
  - One creator reported "Watch out" being rejected (post 54).
- https://devforum.roblox.com/t/create-your-game-specific-quick-words/4932108

**3c. May 2027 [A] CONFIRMED.**
- Chat guidelines: "By May 2027, any preset phrases that players can use ... must go through Quick Words". https://create.roblox.com/docs/chat/guidelines
- The TextChatService update post (21 Oct 2026) adds two points:
  - "Custom presets can no longer render in chat, and the preset policy will update by February 2027."
  - "Message content will no longer be accessible in code."
  - https://devforum.roblox.com/t/important-textchatservice-updates-how-to-test-and-whats-next/4948433
- Its timeline:
  - Feb 2027: games are opted in automatically.
  - May 2027: the new system is the only one.

**3d. Naming a player or a colour [C] UNVERIFIABLE.**
- A Quick Word is a fixed English phrase that scripts can't fill in, so it can't contain a live player name. A fixed set like "It was BLUE" × 12 colours is technically possible.
- Whether review would pass it is untested. Staff were asked directly about "social-deduction accusations" (4539685, 1 Apr 2026 FAQ). Their answer only listed allowed categories and never addressed accusations.
- The guidelines ban "social pressure". An accusation could be read that way.
- Custom presets that name players also run into the 12-phrase cap and the coming ban on custom presets in chat.
- A game-UI button that points at a portrait is not text and not a phrase. See 4b.

### 4. System messages and gameplay UI (the key question)

**4a. Game-written system messages [A] CONFIRMED for every player.**
- Staff FAQ, 18 Nov 2025: "Will I still be able to send messages to every player through system messages?" Answer: "Yes, ... even if they have not completed an age check". (4079702)
- Unchecked users' chat windows show "only system messages and an 'Unlock chat' button" (same post).
- Staff, 7 Jan 2026: "you can still use TextChannel:DisplaySystemMessage to send system messages at key moments" (4226101).
- Staff, 22 Oct 2026: "Game announcements you write as the creator are one-way, so they aren't subject to the 1-minute rate limit." (4948433)
- The chat guidelines define developer-set text as "one-way text written and controlled by a game's developers"; "Players can't alter it". Their example is "Two minutes remaining!".
- So "Bones found in EGYPT by BLUE" and "Scream heard 14 s ago" are developer-set text. The colour is assigned by the game, and the player didn't write the words.
- The one warning in the docs: if "several users can use developer-set text ... to chat", it becomes chat. Players must never be able to choose what the line says.

**4b. Gameplay UI actions [C] PARTLY.** I found **no staff statement** that names vote buttons, pings or role-claim buttons. These are the closest primary texts:
- Definition (chat guidelines): "**Chat** is any feature that lets players hold a back-and-forth conversation in under 60 seconds." Those guidelines also call themselves a guide to "each text surface".
- Preset guidelines: "If the system ... is purely to help players communicate in-game actions, confirmations, or basic reactions, you can use a preset system ... regardless of age or age check status."
  - That is the closest Roblox comes to clearing gameplay signals for everyone.
- Roblox's own stated goal (4539685): "we still want to support in-game coordination for all players, regardless of their age and whether they are age-checked."
- Warning signs:
  - Roblox will "continue to iterate and introduce new systems" against workarounds such as "emotes, editable objects" (4079702 FAQ).
  - The ratings questionnaire counts "emotes, or other custom-built shared content systems" as player-to-player communication. https://create.roblox.com/docs/production/promotion/content-ratings
  - That question only feeds the IARC descriptor, not the chat rules. But it shows Roblox treats emotes as communication.
- My reading [C]: a finger-vote, a single zone pin and a monocle claim icon are fixed-meaning game actions. They're like a ready button or a ping, not a conversation. They are probably fine for every age **if** they:
  - carry no free or player-chosen text
  - can't be chained into messages (no sequences, no free drawing on the map)
  - are limited per meeting (1 claim, 1 pin)
  - live in the game's meeting UI, not dressed up as chat.
- Because nothing official covers this, ask Roblox before launch: a DevForum question in the chat category, or a support ticket.

**4c. "The jaw shows the victim's last chat line" [A/C] REFUTED.**
- If the game copies a player's chat text into a world bubble, other players see it outside TextChatService's age-band checks. That is what the chat guidelines forbid: "Don't circumvent TextChatService, text filtering, or age-based limits."
- From May 2027, `TextChatMessage.Text` returns empty, so the code can't read the line anyway (4948433).
- Use a fixed game line instead, such as "…", "nyeh", or the victim's colour name.

### 5. Voice

**5a. Routing [A] CONFIRMED.**
- The docs show it directly: "you can set `UseAudioApi` to `Enabled` to take control over how voices are set up and used".
- Team-only voice uses `AccessType = Allow` + `SetUserIdAccessList`, and non-spatial voice wires every input into one shared `AudioFader`.
- Proximity voice is the default. Muting the dead and a ghost-only channel are the same access-list pattern.
- https://create.roblox.com/docs/chat/voice-chat

**5b. Who has voice [A] CONFIRMED.**
- "Voice Chat is currently available to all 13+ age-verified users in a specific set of countries." Others use ID verification.
- It is "enabled by default ... on all new games with a maximum of 100 players."
- Voice needs an age check (4079702).
- `VoiceChatService:GetChatGroupsAsync` shipped in early 2026 (4539685). So voice is grouped by age too [A existence, C exact rules].

**5c. Clash with captures [A].**
- `CaptureService:StartVideoCaptureAsync`: "During the video recording, all user voices are muted." (CaptureService API reference)
- Don't start a video capture while a meeting is running.

### 6. Content maturity

**6a and 6b [A] CONFIRMED.** Creator Docs, Content maturity (updated 2026-11-10), https://create.roblox.com/docs/production/promotion/content-maturity:
- Mild: "May contain repeated mild violence, heavy unrealistic blood, mild fear-based content, and/or mild crude humor."
- Mild violence: "Implied or unrealistic depictions of violence, such as bodies disappearing the moment their health reaches zero".
- Mild fear: "Loud/heavy breathing, pounding heart, shrieking or screaming, creepy-looking NPCs, jump scares, ominous music" and "gameplay that builds suspense".
- Moderate violence: "Non-graphic, realistic-looking depictions of violence and/or death".
- Moderate fear: "lack of flesh with realistic-looking connective tissues, organs, and/or blood vessels visible".
- The ratings doc lists "Characters falling apart before respawning" as **unrealistic** violence. https://create.roblox.com/docs/production/promotion/content-ratings
- So the plan rates Mild [C fit]:
  - a clean cartoon bone pile with no tissue
  - screams
  - a slapstick cannon
  - a kill every round (repeated)
- These would push it to Moderate:
  - realistic death reactions such as pain or wounds
  - any realistic blood
  - skeletons with realistic tissue or organs
  - unplayable gambling scenes
  - moderate crude humour
- Note: the IARC part of the questionnaire lists "lack of flesh" under **horrifying** elements, with the example "Includes realistic blood and a lack of flesh." Keep the skeletons clearly cute and cartoon. When you take the questionnaire, check the preview screen.

**6c [A] CONFIRMED, with a [C] caveat.**
- "Games with a Minimal or Mild rating are eligible for Roblox Kids (ages 5–8) and Roblox Select (ages 9–15)."
- Moderate still reaches Select (9–15). It only loses Kids.
- Caveat [C]: IARC regional ratings now sit beside the Roblox label, and a game "is only available to the appropriate audience according to their region's age rating criteria".
  - PEGI 7 covers "non-realistic violence" and "scenes or sounds that can possibly be frightening to younger children" (https://pegi.info/what-do-the-labels-mean).
  - So some regions may show 7+ rather than 3+. Check the questionnaire preview.

**6d. New risk: media sharing [A text, C fit].**
- Ratings doc: "Games that allow media sharing are only available to players that are at least 16 years old."
- This covers gameplay media that other users can see, shared through tools built into the game.
- It is unclear whether a `CaptureService` save/share prompt counts. It opens the device's own share sheet (see §8c).
- To stay safe:
  - Don't build an in-game feed, gallery or highlight wall that shows players' captures to other players.
  - Gate the prompt on `PolicyService` `IsContentSharingAllowed`.
- Related: showing captures *from other games* (`RecommendationService`) makes a game 13+.
- Also 16+ only, from the same doc: social hangouts, free-form drawing ("Temporary, per-round, or timed-reveal drawings" included), and sensitive-issue themes. A meeting map that lets players draw would trip the drawing rule.

### 7. Avatar

**7a. Skeleton body with the player's accessories [A] CONFIRMED.**
- Avatar Settings, Appearance: "Custom Parts: Lets you override a user's default body part to a custom ID."
- Accessories: "Player Choice (default): Keep user's avatar accessories."
- Clothing: an override with a blank ID "will remove all player clothing in that equip slot."
- https://create.roblox.com/docs/studio/avatar-settings
- Limits:
  - "If your experience uses a StarterCharacter, Avatar Settings will not have an effect." (DevForum 3828640)
  - Settings "are not visible outside of the settings interface or accessible with scripts".
- The script route is `Players:GetHumanoidDescriptionFromUserIdAsync` + `Humanoid:ApplyDescriptionAsync` (yields).
  - `HumanoidDescription.UseAvatarSettings` also applies the Avatar Settings.
  - The method assumes it is the only thing changing the character. Otherwise use `ApplyDescriptionResetAsync`.
  - Custom, non-catalog parts need the asset-type verification mode set (r1, DevForum 3982903).

**7b. Performance [A] CONFIRMED.**
- "equipping and unequipping Layered Clothing, death/respawn of an avatar, and changes to avatar scale" still cause frame drops. https://devforum.roblox.com/t/making-avatar-rendering-more-performant/4147160
- A fix was planned: "we plan to release an update in early 2026 to make Layered Clothing fully asynchronous". I found no post saying it shipped.
- So apply the skeleton at spawn in the lobby, and never respawn mid-round; the dead become ghosts in place.
- Stripping layered clothing is itself an unequip, so do it at spawn too.

### 8. Private servers, Share Links and captures

**8a [A] CONFIRMED.**
- "While private servers can be free..." The setting: "Disable Requires Robux to make private servers free to all."
- "Players under the age of 13 may not be able to join private servers depending on their privacy and parental control settings."
- https://create.roblox.com/docs/production/monetization/private-servers

**8b [A] PARTLY.**
- Creator Rewards: "the Creator earns a 35% revenue share on their first $100 of Qualifying Purchases anywhere on the platform during their first 60 days".
- It counts only for a "New User" ("completely new to Roblox"), or a user back after "60 consecutive days" away.
  - The user must "play that experience for 10+ minutes within the same day".
  - The game must keep "an average of 100+ DAU for 60 days".
- Direct links and a name search also qualify.
- Video Stars influencers can earn these rewards.
- https://create.roblox.com/docs/creator-rewards
- An existing Roblox player who is new to your game earns nothing.

**8c [A] CONFIRMED.**
- CaptureService "can be used to include preset moments where a capture is automatically taken for a user, and that user can then save, share, or delete the capture."
- Video clips stop at "30 seconds".
- `PromptShareCapture` uses "the native share sheet on their device" and carries an invite link with `launchData`.
- Source: CaptureService API reference, https://create.roblox.com/docs/reference/engine/classes/CaptureService

**8d [A] CONFIRMED.**
- Video Captures FAQ (staff): "voice communication will not be recorded in shared videos" and "some music assets will be excluded". https://devforum.roblox.com/t/beta-video-captures-api-bring-your-gameplay-moments-to-life/3823116
- Live voice is also muted during the recording (§5c).
- Roblox Moments itself is 13+ and rated Moderate (DevForum 3919813).
- So gags must work with no voice, and your own music may be cut. Use your own uploaded audio and test a capture.

### 9. Paid role chance

**[A rule, C fit] The plan's ban is right.**
- The Paid random items doc lists "Probability modifier items" as paid random items: "Luck boosts", "Pity systems", "Rate-up scrolls". The list is "including but not limited to".
- Any of these needs "all possible outcomes and the actual numerical odds" shown before purchase.
- Players with `ArePaidRandomItemsRestricted` true "can **not** interact with paid random item generators" (PolicyService).
- https://create.roblox.com/docs/production/monetization/paid-random-items
- A "2x killer chance" pass is a luck boost on a random draw, and the draw is the round's main reward.
- So it brings odds disclosure, a regional switch-off, and a pay-to-win feel in 4–12-player lobbies.
- Fixed-price cosmetics, with no crates and no trading, stay outside this policy.

### 10. Name collisions

Method: Roblox's public game search (`apis.roblox.com/search-api/omni-search`), run 2026-11-23 while logged out. Search is semantic and logged-out results may be filtered, so treat this as a snapshot [B]. Roblox titles don't have to be unique; the risk is getting buried in search, not a ban.

| Name | Result | Verdict |
|---|---|---|
| Who's the Bad Bone | No title match. The top results are unrelated (Fatal Baboons, "[👽] Who is the killer?") | **Free** |
| Bad Bone / Bad Bones | No title match. The space is crowded with bone-breaking ragdoll games: Broken Bones IV (1.4M likes), Break your Bones ☠️ (942K likes), Break All Bones | **Free**, but "bone" searches go to ragdoll games |
| RATTLED | No exact match. **"RATTLE"** exists (place 87986397120958): 0 players, 27 likes | **Near-collision** with a dead game. Usable, but not unique |
| Skeleton Suspects | No title match. Nearby: "🚨Suspect" (~1.7K players), "Society of Suspects" (~320) | **Free** |
| Bone Museum | No title match. Search returns dinosaur and fossil museum games ("Build a Dinosaur", "My Dino Museum", "Fossil Museum Tycoon", "Rebuild The Museum!") | **Free**, but it reads as a dinosaur game |
| Bonked (check of rules-v2) | **"Bonked!"** (place 73859892002771) and **"BONKER!"** (99428841375221) exist | Confirms why rules-v2 dropped the name |
| Rattlebone | No match | **Free** |
| "skeleton social deduction" / "skeleton impostor" | No skeleton deduction game. Results show MM2, Imposters & Roles, Guess The Imposter, Egg Imposter | Supports "no skeleton deduction game found" [B] |

### 11. Near-identical titles and visuals

**[A] CONFIRMED.**
- Discovery doc, "Issues that limit exposure": "Non-unique games - Games with metadata and place files that closely resemble existing games on Roblox are no longer prioritized for recommendations and might rank lower in search results."
- It also says: "Avoid publishing content with repetitive titles and images that have been previously published."
- Discovery FAQ: games "that have the same visuals and titles, making them virtually indistinguishable ... will have reduced discoverability". Roblox favours "the game that first added the unique metadata and/or placefile."
- https://create.roblox.com/docs/discovery and https://create.roblox.com/docs/discovery-faq
- The rule also covers place files, not just titles and art. Don't build on a free MM2 or Among Us kit.

---

## Changes the plan must make

1. **Launch dates and requirements (draft "Launch reality").**
   - Write "19 May 2026 in NZ/NL/AU/ID; global since 16 Jun 2026".
   - ID = government ID if you are 18+, face estimation if under 18.
   - Plus or Premium must be held 2 months in a row.
   - Fill in the whole questionnaire, or the game gets "Content May Vary" (16+ only).
   - Note the two conflicting fee-refund rules.
   - Expedited review is 50,000 R$ per the docs.
2. **Cut the "last chat line" jaw gag.** The jaw shows a fixed line or the victim's colour, never player text.
3. **Quick Words.**
   - Don't build a custom preset wheel. Custom presets can't render in chat from Feb–May 2027.
   - Quick Words are fixed English phrases under 25 characters, with no "!" and no names.
   - Not every player has them yet, and your own UI can't fire them.
   - Replace "Red prints!" with something like "Odd prints here", since v2 has no red prints.
   - Publish a draft set early to see what passes review. "Watch out" has been rejected for one creator.
4. **Meetings stay gameplay, not chat.**
   - Evidence lines are game-written: allowed for all.
   - Finger-votes, one claim and one zone pin per meeting must have fixed meanings and can't be chained.
   - No drawing on the meeting map; free drawing would make the game 16+.
   - Mark "gameplay UI is not chat" as **unconfirmed** and ask Roblox before launch.
   - Answer the questionnaire's "users interact" question as yes.
5. **Captures.**
   - Prompt captures only at the Cannon reveal and on results, never during a meeting. A video capture mutes every voice.
   - Gate on `IsContentSharingAllowed`.
   - Build no in-game feed of player captures (16+ risk).
   - Confirm in the questionnaire preview that the capture prompt doesn't count as media sharing.
6. **Share Links line.** Change it to "35% of the first $100 from users new to Roblox or back after 60+ days, if the game averages 100+ DAU". Existing players new to the game earn nothing.
7. **Chat-share line.** Replace "about half" with "64% of DAU had age-checked by end of Q3 2026 [A]; the share in our lobbies is unknown until analytics". Add the band rule and "under-13s never have voice".
8. **Rating.** Keep Mild:
   - cartoon skeletons with no tissue, organs or realistic blood
   - no pain reactions
   - no gambling scenes.
   Check the IARC preview, where some regions may give 7+. Moderate would still reach 9–15.
9. **Avatar.** Apply the skeleton and strip layered clothing at spawn in the lobby. Never respawn mid-round. Avatar Settings won't work with a StarterCharacter, so choose one route. Prototype 12 heavily dressed avatars on a low-end phone.
10. **Name.**
    - "Who's the Bad Bone" and "Skeleton Suspects" are free.
    - "RATTLED" sits next to a dead "RATTLE".
    - "Bone Museum" pulls dinosaur-museum searches.
    - Avoid any title or place file that copies MM2 or Among Us kits.
11. **Monetization stays as written.** Fixed-price cosmetics only, no role-chance sales, no crates, no trading. Free private servers are allowed.
