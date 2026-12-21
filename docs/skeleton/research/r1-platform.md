# R1: Platform rules and market for a skeleton social-deduction game on Roblox

Research date: 2026-11-23. Method: 4 search/review cycles, 39 web searches (the session's shared search budget ran out after that; the rest was done by opening primary pages directly), plus about 45 primary-page fetches: create.roblox.com docs, DevForum staff posts read through Discourse JSON, the Roblox newsroom, and the Q2 2026 shareholder letter and Q3 2026 earnings-call transcript (text extracted from the PDFs).

Evidence grades: **[A]** official Roblox docs, staff DevForum post, newsroom or financial filing. **[B]** one credible source or practitioner/tracker data. **[C]** opinion, a promotional site, or my own inference. **UNVERIFIED** means I could not confirm it.

Tracker warning: RoWatcher pages disagree with themselves. The stats panel and the body text often give different numbers on the same page, and "all-time peak" seems to cover only the tracker's own window. Treat every CCU figure as roughly right, give or take 2x.

---

## 1. Chat (the critical constraint)

### 1.1 Timeline [A]
- **18 Nov 2025:** age checks are announced as required for all chat (Experience, Party, Direct, Voice). The checks use Facial Age Estimation (run by Persona) or ID. Enforcement started in AU/NZ/NL in the first week of December 2025. (DevForum 4079702; newsroom 2025-11.)
- **7–9 Jan 2026:** the requirement goes live globally. Roblox says "tens of millions" of DAU had checked, and more than 50% of DAU in AU/NZ/NL had checked by 31 Dec 2025. (DevForum 4226101.)
- **Feb 2026:** Trusted Connections (13+) enabled in Experience Chat and Voice. **Mar 2026:** `TextChatService:GetChatGroupsAsync` and `VoiceChatService:GetChatGroupsAsync` ship. **May 2026:** Global Chat ships. **Jun 2026:** Roblox Kids / Select accounts launch globally. **Jul 2026:** Quick Words (Roblox's own preset system) rolls out. (DevForum 4539685; Q2 2026 letter.)

### 1.2 Who can text-chat with whom [A]
- Chat age groups: **under 9, 9–12, 13–15, 16–17, 18–20, 21+**. By default a user can chat with their own group and the groups directly above and below it. Example: 9–12 can chat with under-9 and 13–15. (DevForum 4226101; 4539685.)
- Users who have not checked **cannot chat at all, whatever their age**. Their chat window shows only system messages and an "Unlock chat" button. (DevForum 4079702; newsroom 2026-06 Kids/Select.)
- **Roblox Kids (5–8):** "All chat is disabled". A linked parent can turn on text-only in-game chat, but only after the child has age-checked. **Roblox Select (9–15):** "The types of chat allowed increase gradually", with the exact settings depending on age and region. **16+:** on. Self-declared accounts that have not checked: off. (Newsroom 2026-05 "what families should know"; newsroom 2026-06.)
- Trusted Connections let age-checked 13+ users chat across non-adjacent bands with people they know.

### 1.3 What a mixed-age server looks like [A]
- If you cannot chat with someone, their messages simply don't appear for you. (DevForum 4226101.)
- Since Jan 2026, Roblox has been testing **chat activity indicators**. Users who haven't checked, or who are in a band that can't read a conversation, see that chat is active but not what is said. Developers **cannot disable or customise these indicators** while they are experimental. (DevForum 4312540.)
- Default matchmaking already includes a **Text Chat signal**. Roblox's advice for games where chat is essential is to raise that signal's weight with Custom Matchmaking, so that players who can talk to each other land in the same server. (DevForum 4226101; 4079702.)
- Q3 2026: Roblox says it has "more and more incorporated age cohorts and play data into our recommendation algorithm". (Q3 2026 earnings-call transcript.)

### 1.4 What share of players can actually chat
- Age-check share of global DAU: **45%** in early Feb 2026 [B, newsroom via search], **57%** at end of Q2 2026 [A, Q2 letter], **64%** at end of Q3 2026 [B, secondary coverage of the Q3 letter; the Q3 call transcript confirms ">80% of US 13–17 daily users have age checked" [A]].
- By country: US and AU above 70% (Q2) [A], then US/UK 75% and AU 80% (Q3) [B]. Under-18s: 60% globally and 75% in the US (Q2) [A].
- Ages of the users who **have** checked (7 days to 30 Jun 2026): **35% under 13, 38% aged 13–17, 27% 18+** [A, Q2 letter footnote].
- Roblox itself says on-platform communication is still **below pre-age-check levels** and that it "still [has] more work to do" (Q2 letter) [A]. Chat DAUs grew 24% quarter on quarter in Q3 [A, Q3 call].
- **My estimate [C]:** at most about 64% of DAU can text-chat with anyone. Subtract under-9s without parental consent (their share isn't published), and the true figure is roughly 50–60% of DAU. Within one 12-player server, the number of people a given player can read is lower again, because of the adjacent-band rule. A comedy skeleton game will skew young, and younger players age-check less, so **plan for 40–50% of a lobby being unable to read or type to the whole room.** Roblox publishes no per-game figure: **UNVERIFIED**.

### 1.5 Rules for chat-like features in your game [A]
- All player-to-player text has to go through **TextChatService**. Custom chat, radios, phones and admin messaging all count as chat, and Roblox "might take your game down" if players can converse outside it. Use `CanUserChatAsync`, `CanUsersChatAsync` and `CanUsersDirectChatAsync` and adapt the UI to the result. (Docs: chat/guidelines.)
- **Developer-set one-way text is allowed**: menus, status updates, announcements, `TextChannel:DisplaySystemMessage`. It becomes chat if players can reply to it. (Docs: chat/guidelines; DevForum 4226101.)
- Player-editable text that others can see (signs, names) must be filtered and rate-limited to **one submission per player per minute**, and comments cannot support replies.
- **Custom preset systems** (Preset system guidelines; March 2026 roadmap):
  - At most **12 presets per universe**. You cannot have separate sets per role or team.
  - Sends rate-limited to **one per 10 s**.
  - Presets must be labelled "system preset", look visually distinct, carry **no terminal punctuation**, and pass through `TextService:FilterStringAsync()`.
  - **Not allowed:** greetings ("Hi"), yes/no small talk, **questions**, compliments, presets that gain meaning when combined or sequenced, and alphabet or number encoding.
  - **Allowed:** tactical or cooperative calls ("Enemy nearby", "Watch out", "Good luck").
  - Systems limited to in-game actions, confirmations or basic reactions may be used regardless of age or check status. Anything "free-form, two-way, directed, or dynamic" needs age checks and similar-age bands.
  - The compliance deadline for existing systems was 26 Apr 2026, and breaking these rules risks sequestering.
- **Quick Words** (docs: chat/quick-words):
  - Up to **3 custom categories × 3–10 phrases**, each **under 25 characters**, written in English and auto-translated.
  - Roblox reviews them on publish. They must "focus on gameplay coordination, not social chat" and cannot be open-ended questions.
  - They appear in the Here and Global tabs, and the docs describe them as for "players of all ages".
  - **By May 2027 every preset players can send must go through Quick Words** (docs: chat/guidelines).
  - RDC26 added pre-reviewed "Pre-set Quick Words" in late 2026.
  - Usage: more than 5M messages a day by Q2 (Q2 letter).
- **Still UNVERIFIED:** whether a Quick Word or preset may name a player ("Sus: Bob") or carry an accusation. The guidelines don't cover player names, and "directed" conversation needs age checks, so **assume preset accusations naming players are not allowed for unchecked users** [C].
- Roblox says it will "keep building systems to address workarounds such as emotes, editable objects, and external platforms" (DevForum 4079702) [A]. So emotes used to *encode language* are a risk. Emotes and pointing used as *gameplay actions* are not addressed: **UNVERIFIED but likely fine** [C].
- External and social links cannot appear in experiences (Discord invites, X links). `GetExternalLinkReference` has been sunset. (DevForum 4226101.)

### 1.6 Voice [A]
- **Only age-verified 13+ users** can use voice, in supported countries (others need ID). Voice is on by default for new games with 100 players or fewer. (Docs: chat/voice-chat.)
- `VoiceChatService:IsVoiceEnabledForUserIdAsync(userId)` reports whether a user has voice (client side).
- **Audio API:**
  - Set `VoiceChatService.UseAudioApi = Enabled`. Each player gets an `AudioDeviceInput`, which you route with `Wire` through `AudioFader` to `AudioDeviceOutput`.
  - Voice is spatial (proximity) by default. Non-spatial voice is built by wiring every input into one shared fader.
  - Team-only voice uses `AccessType` + `SetUserIdAccessList`.
  - That gives full control over who hears whom: you could mute everyone outside meetings, or mute the dead. (Docs: chat/voice-chat.)
- Voice is covered by the age-check requirement, and Trusted Connections were enabled for voice in Feb 2026, so **voice is also age-banded** [B/C inference].
- No public figure for the share of DAU with voice enabled: **UNVERIFIED**.
- Roadmap: Voice Typing (speech-to-text) and Integrated Voice Calls (Q2 letter) [A].

### 1.7 What current social-deduction games do [B/C]
- **Murder Mystery 2** has no meetings or votes. It deduces through movement and a gun, so it **doesn't need chat at all** [C]. That is a plausible reason it grew through the chat crackdown: it gained 193K average players in October 2026 [B].
- **Flicker** (JJ Studios, 2018) uses a day/vote structure built on text discussion. It now sits at hundreds of CCU [B].
- **Imposters & Roles** (61 roles, Among-Us-style tasks and meetings) is reported at about 4K CCU, with "voice common among friend groups" [C, promotional site].
- I could not confirm the specific quick-chat wheels in competitor games because the search budget ran out: **UNVERIFIED**.

---

## 2. Market

| Game | Format | Latest numbers | Source / date | Grade |
|---|---|---|---|---|
| Murder Mystery 2 (Nikilis, 2014) | 1-vs-all murder, no meetings, knife/gun trading economy | Oct 2026 avg **423K** (#2 on Roblox), peak 2.18M on 25 Oct (event; a community wiki reportedly blames bots). 23 Nov snapshot: 65K now, 7-day avg 116K, 30-day avg 363K. Visits 24.5B–32.4B (page conflict). 90.8% likes | Bloxodes Oct 2026 report; RoWatcher | B |
| Violence District | asymmetric 1-vs-all (DbD-like) | Oct avg **52.7K**, peak 204K, #20 | Bloxodes Oct 2026 | B |
| Forsaken | asymmetric 1-vs-all | Oct avg **48.7K**, peak 212K, #24. RoWatcher all-time peak 1.1M (Jul 2025). 4.7–6.0B visits | Bloxodes; RoWatcher | B |
| Murderers VS Sheriffs | MM2-derived duels | Oct avg **45.3K**, peak 115K, #28 | Bloxodes | B |
| Die of Death (Mar 2025) | asymmetric survival horror | RoWatcher peak 116K (Jul 2026). About 10.7K CCU now (page also says 747). 246–347M visits | RoWatcher | B |
| Murder DUELS | deathmatch | Oct avg 11.7K, #98 | Bloxodes | B |
| Imposters & Roles | Among Us-like, tasks + meetings | about 4K CCU; sells "role priority" passes | earnaldo (promotional), Jun 2026 | C |
| Flicker (2018) | text-discussion deduction, roles | 302 CCU, 871M visits, 91.9% likes; sells a "2x Murderer & Investigator Chance" pass for 599 R$ | RoWatcher; fandom wiki via search | B |
| Breaking Point | party knife game | about 1.4B visits; 7-day peak about 0 in that snapshot | Bloxodes (search snippet) | C |
| Mimic, "Murder Party", Among Us clones | — | not found | — | UNVERIFIED |

Genre and launch context:
- Survival was **15.1% of top-100 player share in Oct 2026, up 2.6 points**. It has 15 top-100 games and about 1.67M combined average players. Party & Casual was only 2.6% [B, Bloxodes].
- New games break in regularly:
  - 28% of the top-100 games by hours (Aug 2026) launched in the previous 90 days [A, RDC26].
  - **40% of the weekly top-100 RFY games by impressions were created in the last 3 months** [A, Q3 call].
  - 18 new games entered the top 100 in October [B].
- November's fastest risers include **Fake an Egg** (disguise/deception, about 19K) and DONT SPLASH (horror, about 97K) [B, GGRecon 2 Nov 2026].

**Skeleton social-deduction game:** I found none. Roblox's own search turned up skeleton-themed escape games and MM2 variants but no skeleton deduction game [C; the search was limited, so this is not exhaustive].

**Gap [C]:**
- 1-vs-all chase games with no talking (MM2, Forsaken, Violence District, Die of Death) hold tens to hundreds of thousands of CCU.
- Talk-and-vote games (Flicker, Imposters & Roles) hold hundreds to low thousands.
- The opening is a **comedy social-deduction game whose meetings work without free text**: a short MM2-style round loop, plus Among-Us-style reporting and voting carried by gameplay UI, evidence and voice for those who have it.
- The skeleton premise is visually distinctive. That matters because Roblox reduces discoverability for "near-identical visuals and titles" (Discovery FAQ) [A].

---

## 3. Discovery

### 3.1 Recommended For You (RFY) signals [A] (docs: discovery; Q2 letter; newsroom 2026-06)
- **Most important:** play-through rate (from RFY impressions), first-play bounce rate, play days per user (D1, D2–7, D8–28) and playtime per user (capped at **60 min per user per game per day**).
  - The bounce windows are "<60 s and 61–180 s" in the docs but "typically under 30 to 90 seconds" in the Q2 letter. The two sources conflict.
- **Important:** intentional co-play days per user (joins, invites, **private servers**), qualified play sessions per user, spend days per user, and Robux spent per user.
- All signals are per-user averages, not totals.
- Since April 2026 the window is **28 days, up from 7**. The old qualified-play-through signal was split into separate play-through, session-quality and spend signals.
- **Explore and expand:**
  - The game is tested on a cohort, then widened to similar cohorts.
  - "Early signals kick in immediately."
  - Retrieval needs "only a very low minimum number of plays from any source".
  - There is "no penalty for games that did not perform well at first".
- **Ads are excluded from ranking.** Engagement and spend from ad-acquired users don't count, and users who arrived through an ad usually won't see the game in RFY later. Genre tags are not a ranking factor, and inaccurate descriptions cause bounces. (Discovery FAQ.)
- Surfaces include RFY, Continue, Friends, Sponsored, curated sorts, **Standout Games** (hand-curated: "novel mechanics, visual styles, or underrepresented genres"), Live Events, Search (semantic), and Discover charts.
  - **"Up-and-Coming" and "Today's Picks" do not appear in the current docs.** Treat them as gone or irrelevant [C; UNVERIFIED whether they still exist anywhere].
- A custom thumbnail is required to be eligible for Home recommendation impressions (docs: discovery) [A]. The thumbnails page itself doesn't restate this.

### 3.2 Thumbnails and icons [A]
- Thumbnail Personalization:
  - Activate 2–5 thumbnails. Each is shown to random users, Roblox measures qualified play-through rate per user group, and each group's winner gets most of the traffic.
  - Testing averaged **+8.5% qPTR**, with some games up to +50%.
  - Staff advice: wait at least 7 days, or until the next update, before changing the set. (Docs: thumbnails; DevForum tips thread.)
- Video thumbnails must show real gameplay with no voice-over or promo claims, and you get 3 video uploads a month.
- You can switch icons back and forth (FAQ), but there is no documented icon A/B test: **UNVERIFIED**.
- Practitioner guidance [B, RoWatcher article]: judge a thumbnail by sub-60 s exits and session length, not CTR alone.

### 3.3 The new-game gate for under-16s (very important) [A]
- From **19 May 2026**, an all-ages game is "first made available only to age-checked users 16 and older" (plus Trusted Friends). It reaches Kids and Select accounts only after passing evaluation. (Docs: kids-and-select; DevForum 4573166.)
- **Current threshold (docs): 100 unique plays from highly engaged, age-checked users within 60 days**, evaluated hourly.
  - History: 500 highly engaged players at launch, then 250, then 100 in Nov 2026 (RDC26; DevForum 4630944, 4685717).
  - Maintenance threshold: 25 over 60 days (Jul 2026).
  - A "highly engaged player" is defined by account tenure, playtime and **spend anywhere on Roblox**.
- To publish for all ages you need:
  - **ID verification** (or facial estimation if you're under 18)
  - **2-Step Verification**
  - a Minimal, Mild or Moderate (9+) rating
  - a **refundable 1,000 R$ per-game fee**, *or* Roblox Plus/Premium held for 2 consecutive months.
- Expedited review is refundable: **50,000 R$ per the current docs**, though the June devforum post said 100,000 R$ with review "up to 48 hours". The sources conflict, so check before paying.
- Ads Manager has an **"Engagement" objective (beta)** aimed at reaching this threshold, and it may cost more than the Plays objective.

### 3.4 Creator Rewards (replaced Engagement-Based Payouts on 24 Jul 2025) [A]
- **Daily Engagement:** **5 R$ per Active Spender per day** who plays at least 10 min, provided your game is among the first 3 they launch that day.
  - An Active Spender is a user with at least $9.99 of qualifying purchases in the past 60 days, who was not a new or reactivated user in that period.
- **Audience Expansion:** **35% of the first $100** a new or reactivated user spends in their first 60 days.
  - Applies when the user joins through your Share Link, a direct link or a name search and plays at least 10 min.
  - Your game must average 100+ DAU, and you must be ID-verified.
- Rewards are held for 60 days, are uncapped, and bots or alts are prohibited.

### 3.5 Ads [A]
- Sponsored cost-per-play was "**<$0.01**" (2025 posts) [A, dated]. **Sponsored Tiles now reach users 13 and under** (Oct 2026). More than **70% of the top-100 games run sponsored ads** (Q3 call).
- Incrementality across 21 campaigns: median **+14% play sessions, +10% D7 retained users**.
- An "Earnings" objective is optimised for ROAS. Each pause restarts a 24–48 h learning period, so keep auto-reload on. (DevForum 4909790, 2 Oct 2026.)
- **Rewarded Video:**
  - Only users **13+** see the ads. Ads run 6–30 s, served with `AdService:ShowRewardedVideoAdAsync`, and the reward is a developer product.
  - Original eligibility was 100K+ DAU and Minimal/Mild maturity, with an expansion promised (DevForum 3838678, Jul 2025). Current eligibility: **UNVERIFIED**.
- Skippable **pre-roll** load-screen ads are coming, with revenue shared and no code needed (RDC26; Q3 call).
- **Developer push notifications** are coming in late 2026 (RDC26).

---

## 4. Monetization

- **Game passes / developer products:** standard. Nothing new found that limits them for this genre [C].
- **Subscriptions** [A]:
  - Robux price of 49 R$ or more, or local-currency tiers at $2.99–14.99.
  - 70% share. For local currency it's 70% in the first month and 100% after (paid in Robux).
  - You must not gate benefits behind further requirements, and benefits must be the same across devices.
  - Robux subscriptions are non-refundable. (Docs: subscriptions.)
- **Roblox Plus** (replaced Premium for new sign-ups on 30 Apr 2026) [A]:
  - $4.99 a month. Gives 10–20% off items, Robux transfers, **trading and reselling avatar items**, and free private servers.
  - **Since 24 Sep 2026: one free private server per game** (previously unlimited).
  - Creators earn **up to 100 R$ per Plus subscriber** who spends 60+ min in one paid private server per 30 days, across up to 5 servers.
  - Games using `PromptRobloxSubscriptionPurchase` earn **250 R$ a month for each new subscriber's first 3 months**. (Newsroom 2026-04; DevForum 4739922.)
  - Plus subscribers average 2x playtime and 7x Robux spend (Q3 call).
- **Private servers** [A]:
  - Free or paid. Changing the price cancels all active subscriptions, and the price can be changed once per 60 days [B, docs snippet].
  - There is **no official free private server for creators on their own games**; the requests on DevForum remain unanswered [B].
  - Private servers count toward the co-play signal, and a party game is played by friend groups, so **price them low or make them free** [C].
- **Paid random items (crates)** [A] (docs: paid-random-items):
  - Disclose every outcome with numeric odds summing to 100% before purchase. This covers keys and tickets bought with Robux-bought currency.
  - Probability modifiers ("luck boosts, pity systems, rate-up") are themselves paid random items, and "Paid items that augment the odds of other random outcomes must also be explained before purchase".
  - Call `PolicyService:GetPolicyInfoForPlayerAsync()`.
    - If `ArePaidRandomItemsRestricted` is true, offer one of: a free earnable path, a fixed disclosed order, direct purchase of specific outcomes, hide the feature, or block it.
    - If `IsPaidItemTradingAllowed` is false, the player **must not be able to trade the outcome of a paid random item**.
  - Free random rewards don't need disclosure.
- **"Role chance" boosts (e.g. 2x Killer chance):**
  - Roblox has **no explicit rule** on these [A, absence in docs].
  - Precedent: Flicker sells "2x Murderer & Investigator Chance" for 599 R$ [B], and Imposters & Roles sells "role priority" [C].
  - My reading [C]: a paid pass that raises the odds of a random outcome is a **probability modifier**. So disclose the numeric odds before purchase and while the boost is active, and expect to disable it for `ArePaidRandomItemsRestricted` users. That last point is an inference: a role isn't an "item", but the policy says "including but not limited to".
  - It is also a fairness and perception risk in 6–12-player lobbies, where every round's role is the core reward.
- **Trading / MM2-style godly economy:**
  - MM2's values are community-set and its drop odds aren't published [B, RoWatcher guide, about Mar 2026].
  - "Cross-trading" for Robux or real money breaks Roblox rules [B].
  - Roblox sued PlayerAuctions in Feb 2025 over real-money trading of Roblox goods. Game Developer reports that 12–15% of the relevant players were suspended or banned for unknowingly breaking the rules through such sites [B].
  - The Terms state that virtual content has "no real world equivalent value" [B, ConductAtlas diff; the help centre returned 403, so I couldn't confirm the exact wording: UNVERIFIED].
  - Trading also adds scam reports, support load, and the `IsPaidItemTradingAllowed` gating above [A/C].
- **Avatar-item cosmetics:** reported cut in the 2D creator share from 70% to 30% (14 Jul 2026), with ID plus Plus/Premium needed to publish [C, tech-insider; **UNVERIFIED** with Roblox].

---

## 5. Content maturity

- The label ladder [A, docs: content-maturity]:
  - **Minimal:** "occasional mild violence and/or light unrealistic blood".
  - **Mild:** "repeated mild violence, heavy unrealistic blood, mild fear-based content, and/or mild crude humor".
  - **Moderate:** "moderate violence, light realistic blood, moderate fear…".
- **Mild violence intensity** is defined as "Implied or unrealistic depictions of violence, such as **bodies disappearing the moment their health reaches zero**". If any consequence is realistic, the game moves up a level.
- **"Repeated"** covers violence that happens often.
- **Mild fear** explicitly includes "**shrieking or screaming**, creepy-looking NPCs, jump scares".
- **The cartoon skeleton kill rates Mild [C, from A text]:** a kill every round counts as *repeated* violence, and a scream on kill is *mild fear*, so both push past Minimal. The violence is still unrealistic, a bone-pile collapse with no blood.
  - Mild still qualifies for **Roblox Kids (5–8)** and **Select (9–15)** [A].
  - Keep it Mild: no blood (skeletons have none), no gore, no realistic death, no disfigured faces.
- **Unrated games** became unplayable to the public from 30 Sep 2025 (DevForum 3899317) [A].
- Roblox is moving to IARC ratings [A]. In Australia, Kids/Select games without IARC ratings by **26 Jan 2027** may be pulled from that catalog [A].
- Kids and Select exclude games with **social hangout** features, **free-form drawing**, sensitive topics, and **in-game one-to-one chat** [A, newsroom 2026-05].
  - A social-deduction game isn't a hangout, but don't add drawing or whisper/DM features [C].
- **Reach for under-9s [A+C]:** Kids accounts have **chat off** and Select accounts have limited chat, so a large slice of the likely audience plays meetings mute. The design must work for them, and those accounts can only see the game after the 16+ evaluation (3.3).
- RDC26: players 16+ will be asked a single age-restricted-content question instead of the full questionnaire [A]. This doesn't affect a Mild game.

---

## 6. Avatar tech: turning any avatar into a skeleton

Three routes:

1. **Avatar Settings** (Studio, Jul 2025) [A] (docs: avatar-settings; DevForum 3828640)
   - Body → Appearance → **Custom Parts** replaces a body part with an ID. Accessories and clothing are separate categories, each with "Player Choice" or per-category override or remove.
   - "Consistent Gameplay" gives everyone the same height and box collider.
   - Accessory Behaviors can turn off accessory **VFX, Sound and Emissives**.
   - Settings do **nothing if you use a StarterCharacter**, and scripts can't read them.
   - Whether overriding body parts keeps every accessory exactly in place: **UNVERIFIED**, prototype it.
2. **HumanoidDescription on the server** [A/B]
   - Call `Players:GetHumanoidDescriptionFromUserId`, set the body-part fields (or `BodyPartDescription.Instance`) to skeleton parts, clear Shirt/Pants/GraphicTShirt (classic textures would paint onto bones), keep the `AccessoryDescription`s, then call `ApplyDescription`.
   - The Upgraded API (Aug 2024) lets in-place **Instances** stand in for uploaded assets (stated explicitly for accessories). What `BodyPartDescription.Instance` requires is **undocumented** [A, absence].
   - **Since 27 Oct 2025 `ApplyDescription` verifies asset types by default** (`AssetTypeVerification.Always`). Custom or non-catalog assets need `ClientOnly` passed explicitly [A, DevForum 3982903].
   - `ApplyDescription` can mis-scale or misplace accessories [B, DevForum threads].
3. **Custom StarterCharacter skeleton plus copied accessories** [B]
   - Simple and predictable, but layered clothing won't wrap correctly, and Avatar Settings are switched off.

Skeleton assets:
- I found **no official free Roblox skeleton bundle** [C/UNVERIFIED]. UGC skeleton bundles exist on the marketplace, but I could not verify specific IDs or their cages.
- Building your own parts means uploading assets. Per standing memory, the user uploads assets, never in bulk.

R6 vs R15 [C, from A facts]:
- Layered clothing is cage-based and R15-skinned (docs: layered-accessories specs). **Use R15 only** for this game.
- Layered clothing will wrap to the skeleton body's cage. If the skeleton keeps a normal-body cage, jackets "float" around the bones, which suits a comedy game. If the cage hugs the bones, clothes collapse onto them.
- Hair and hats need the standard head attachments (HairAttachment, HatAttachment and so on) on the skull, or they misalign.
- Dynamic-head facial animation is lost unless the skull is a dynamic head.

Performance with 12 players [A]:
- Since Dec 2025, FastCluster no longer rebuilds on Highlight changes, seating or weld changes, or rigid tool equips. Color and transparency changes are also being removed from the rebuild list, though the timing was unclear.
- **Equipping or unequipping layered clothing, death and respawn, and scale changes still drop frames.** Fully asynchronous layered clothing was promised for early 2026, and whether it has shipped is **UNVERIFIED** (DevForum 4147160).
- Server-side weld creation on characters hurts every client [B].
- So: build the skeleton **once in the lobby**. Don't respawn or re-dress on death: turn the dead into ghosts with transparency, and show detective footprints with Highlights or decals. Keep accessories rigid.
- Silhouette-preserving layered clothing is due in early 2027 (RDC26) [A].

---

## Constraints and recommendations for the skeleton game

1. **Design meetings to work with zero text chat. This is the single most important constraint.** About half of any lobby may be unable to read or type to everyone (1.4), Kids accounts are fully mute, and you can't hide the "chat is active" indicators.
   - Build the discussion from **gameplay actions**: vote buttons on skeleton portraits, an "Accuse" point or gesture at a player, a Skip vote, and evidence cards the game generates.
   - Use **system messages the game itself emits** ("Bones found a body in the Crypt", "The detective saw red footprints near the Organ"). Developer one-way text is explicitly allowed [A].
   - Free text chat and voice then add to this for those who have them.
2. **Don't build a custom preset or quick-chat wheel.** Put gameplay calls into **Quick Words** (3 × 10 phrases, under 25 characters, no questions, no greetings, no player names) — every preset must go through Quick Words by May 2027.
   - Example phrases: "Body here", "Meeting now", "Follow me", "Watch out", "Skip vote".
   - Never let presets combine into sentences, and never use emotes as a language. Roblox has said it will go after emote workarounds.
3. **Voice as an optional bonus:** use the Audio API to open everyone's voice during meetings (non-spatial), make it proximity-based during rounds, and mute the dead. Remember it reaches only age-verified 13+ players.
4. **Matchmaking:** raise the Text Chat matchmaking weight (Custom Matchmaking). For party codes and private lobbies, use `GetChatGroupsAsync` to fill servers with players who can talk to each other.
5. **Round loop:** keep MM2's strengths, which don't depend on chat: short rounds (3–5 min), instant replay, one killer, and the detective's footprints visible to everyone afterwards. This targets the RFY signals: low first-play bounce (under 60 s to the first fun moment, because Roblox measures bounce under 60 s and at 61–180 s), and D1/D2–7/D8–28 return days.
6. **Content rating: aim for Mild deliberately.** Cartoon bone-pile collapse, no blood, comic scream. Complete the questionnaire before launch, since unrated games are unplayable.
7. **Plan the under-16 gate.** Have ID verification, 2SV, and either the 1,000 R$ refundable fee or Plus ready.
   - The game launches to age-checked 16+ only, and you need **100 unique plays from highly engaged age-checked users in 60 days** before kids can see it.
   - Seed with friends and teens/adults. Consider a small Ads Manager "Engagement" campaign. Don't pay the expedited review fee until you've confirmed whether it's 50K or 100K R$.
8. **Discovery basics:** use a custom thumbnail plus 3–5 personalised thumbnails and leave them running for at least 7 days. Make it visually distinct (a skeleton cast is distinct). Ads don't count toward ranking but give incremental retention. Integrate Share Links (35% Audience Expansion) and invites and private servers (co-play signal).
9. **Monetization:**
   - Sell **cosmetics** (bone colours, skull hats, death animations, scream packs, footprint trails) as passes and products, and maybe a cosmetic subscription. Add `PromptRobloxSubscriptionPurchase` (750 R$ per new Plus subscriber).
   - Make **private servers free or cheap** (100 R$ per Plus subscriber with 60+ min).
   - **Avoid selling killer-chance boosts** at launch. If you do sell them, cap them, disclose the odds numerically before purchase and while active, and gate them on `ArePaidRandomItemsRestricted`.
   - If you add crates: disclose odds, give `ArePaidRandomItemsRestricted` users an alternative, and **don't launch with trading**. It brings RMT, scam and support problems, and a separate `IsPaidItemTradingAllowed` duty.
10. **Avatar:**
    - R15 only. Build skeleton parts with standard attachments and cages, and apply them once in the lobby through Avatar Settings Custom Parts, or through `ApplyDescription` on the server with `ClientOnly` verification for your own assets.
    - Strip classic Shirt/Pants and keep accessories and layered clothing.
    - Use "Consistent Gameplay" sizing so no killer can be tiny, and turn off accessory sounds and VFX so they can't give away a hider.
    - Never re-dress mid-round, because of the layered-clothing frame drops.
    - Prototype with 12 heavy layered-clothing avatars on a low-end phone before committing.

---

## Sources (grade, date where known)

**Chat / safety**
- [A] Age Checks to Access Chat, Studio Team Create, and Links (18 Nov 2025): https://devforum.roblox.com/t/age-checks-to-access-chat-studio-team-create-and-links-on-roblox/4079702
- [A] Age Check Requirement to Chat Now Live Globally (7 Jan 2026): https://devforum.roblox.com/t/age-check-requirement-to-chat-now-live-globally/4226101
- [A] [March 26, 2026] Age Check to Chat Fast-Follow Roadmap (updated 1 and 30 Apr 2026): https://devforum.roblox.com/t/march-26-2026-an-update-on-our-age-check-to-chat-fast-follow-roadmap/4539685
- [A] [Test] Experience Chat Visibility indicators (29 Jan 2026): https://devforum.roblox.com/t/test-optimizing-social-context-through-experience-chat-visibility/4312540
- [A] Newsroom, age checks required to chat (Nov 2025): https://about.roblox.com/newsroom/2025/11/roblox-requires-age-checks-limits-minor-and-adult-chat
- [A] Newsroom, age checks required to chat (Jan 2026): https://about.roblox.com/newsroom/2026/01/roblox-age-checks-required-to-chat
- [A] Newsroom, Safety snapshot (3 Dec 2025): https://about.roblox.com/newsroom/2025/12/safety-snapshot-age-checks-for-chat
- [A] Newsroom, Kids & Select global (16 Jun 2026): https://about.roblox.com/newsroom/2026/06/age-based-roblox-kids-and-select-accounts-now-globally-available
- [A] Newsroom, What families should know (May 2026): https://about.roblox.com/newsroom/2026/05/what-families-should-know-roblox-kids-select
- [A] Docs, Chat system guidelines: https://create.roblox.com/docs/chat/guidelines
- [A] Docs, Preset system guidelines: https://create.roblox.com/docs/chat/preset-system-guidelines
- [A] Docs, Quick Words: https://create.roblox.com/docs/chat/quick-words
- [A] Docs, Voice chat / Audio API: https://create.roblox.com/docs/chat/voice-chat
- [A] Docs, TextChatService API: https://create.roblox.com/docs/reference/engine/classes/TextChatService
- [A] Q2 2026 Shareholder Letter: https://s27.q4cdn.com/984876518/files/doc_financials/2026/q2/Roblox-Q2-2026-Earnings-Shareholder-Letter.pdf
- [A] Q3 2026 Earnings Call Transcript (29 Oct 2026): https://s27.q4cdn.com/984876518/files/content_files/Roblox-Q3-2026-Earnings-Conference-Call-Transcript_.pdf
- [B] Gaming.net, Q3 2026 figures (64% age-checked): https://gaming.net/roblox-q3-revenue-rises-16-as-bookings-fall-12-to-1-7-billion
- [B] Newsroom, Moving beyond self-reported age (Feb 2026, 45% figure via search): https://about.roblox.com/newsroom/2026/02/moving-beyond-self-reported-age

**Market**
- [B] RoWatcher, MM2: https://rowatcher.com/games/66654135/murder-mystery-2 and trend page https://rowatcher.com/games/66654135/murder-mystery-2/dying
- [B] RoWatcher, Forsaken: https://rowatcher.com/games/6331902150/azure-forsaken
- [B] RoWatcher, Die of Death: https://rowatcher.com/games/7344582593
- [B] RoWatcher, Flicker: https://rowatcher.com/games/533435040
- [B] Bloxodes, Roblox in October 2026 report (updated 16 Nov 2026): https://bloxodes.com/stats/reports/roblox-october-2026
- [B] GGRecon, fastest-growing new games (Nov 2026): https://www.ggrecon.com/articles/fastest-growing-new-roblox-games-november-2026/
- [B] GGRecon, 30 of 99 top games new since October: https://www.ggrecon.com/articles/roblox-top-games-didnt-exist-before-october/
- [C] StudioKrew, top games Oct 2026 (MM2 bot-spike claim): https://studiokrew.com/blog/top-roblox-games-october-2026/
- [C] Earnaldo, Imposters & Roles vs MM2 (Jun 2026, promotional): https://earnaldo.com/blog/imposters-and-roles-vs-murder-mystery-2
- [B] Flicker gamepasses wiki (via search snippet; fetch blocked): https://robloxflicker.fandom.com/wiki/Gamepasses
- [B] RoWatcher, MM2 trading guide (about Mar 2026): https://rowatcher.com/news/murder-mystery-2-trading-guide-2026-how-the-knife-economy-works
- [A] RDC26: What We Announced (11 Sep 2026): https://devforum.roblox.com/t/rdc26-what-we-announced/4865880

**Discovery / ads / rewards**
- [A] Docs, Discovery: https://create.roblox.com/docs/discovery
- [A] Docs, Discovery FAQ: https://create.roblox.com/docs/discovery-faq
- [A] Newsroom, Optimizing discovery (15 Jun 2026): https://about.roblox.com/newsroom/2026/06/optimizing-discovery-great-games-reach-millions-players-roblox
- [A] Docs, Thumbnails: https://create.roblox.com/docs/production/promotion/thumbnails
- [A] DevForum, Thumbnail personalization live: https://devforum.roblox.com/t/live-now-personalize-your-thumbnails-to-attract-more-users/3257233
- [A] DevForum, 5 tips on thumbnail personalization: https://devforum.roblox.com/t/5-tips-from-roblox-staff-to-get-the-most-out-of-thumbnail-personalization/3471689
- [B] RoWatcher, Thumbnail A/B testing data: https://rowatcher.com/news/roblox-thumbnail-a-b-testing-what-the-data-actually-shows
- [A] Docs, Creator Rewards: https://create.roblox.com/docs/creator-rewards
- [A] DevForum, Ads Manager RDC recap (2 Oct 2026): https://devforum.roblox.com/t/ads-manager-rdc-recap-earnings-roas-reporting-incrementality/4909790
- [A] DevForum, More creators can use Rewarded Video (24 Jul 2025): https://devforum.roblox.com/t/more-creators-can-now-use-rewarded-video-ads/3838678
- [A] DevForum, Leveling up Ads Manager (CPP < $0.01, 2025): https://devforum.roblox.com/t/leveling-up-ads-manager-with-new-features/3587640
- [A] Docs, Roblox Kids and Select: https://create.roblox.com/docs/production/publishing/kids-and-select
- [A] DevForum, New publishing requirements & evaluation (13 Apr 2026): https://devforum.roblox.com/t/new-publishing-requirements-evaluation-process-for-games/4573166
- [A] DevForum, Alternate publishing requirements (11 May 2026): https://devforum.roblox.com/t/alternate-publishing-requirements-for-roblox-kids-and-select/4630944
- [A] DevForum, Kids & Select global launch: eligibility, Ads Manager, expedited review (16 Jun 2026): https://devforum.roblox.com/t/roblox-kids-and-select-global-launch-upcoming-updates-to-eligibility-ads-manager-and-expedited-review/4685717

**Monetization**
- [A] Docs, Paid random items: https://create.roblox.com/docs/production/monetization/paid-random-items
- [A] Docs, Subscriptions: https://create.roblox.com/docs/production/monetization/subscriptions
- [A] Docs, Private servers: https://create.roblox.com/docs/production/monetization/private-servers
- [A] Newsroom, Introducing Roblox Plus (10 Apr 2026): https://about.roblox.com/newsroom/2026/04/introducing-roblox-plus-subscription
- [A] DevForum, Changes to Roblox Plus private server limits (15 Jul 2026): https://devforum.roblox.com/t/changes-to-roblox-plus-private-server-limits/4739922
- [B] Game Developer, Roblox sues PlayerAuctions (7 Feb 2025): https://gamedeveloper.com/business/roblox-sues-rule-breaking-third-party-marketplace-playerauctions
- [B] ConductAtlas, Roblox ToS diffs (Virtual Content wording): https://conductatlas.com/change/2026-06-24-roblox-roblox-terms-of-use-3209/
- [C] Tech Insider, 2D creator revenue share cut (2026, unverified): https://tech-insider.org/roblox-2d-creator-revenue-share-cut-2026/

**Content maturity**
- [A] Docs, Content maturity: https://create.roblox.com/docs/production/promotion/content-maturity
- [A] DevForum, Unrated experiences (25 Aug 2025): https://devforum.roblox.com/t/important-updates-unrated-experiences-and-changes-to-experience-pages/3899317
- [A] DevForum, Restricted label 18+: https://devforum.roblox.com/t/updating-age-requirements-for-experiences-with-‘restricted’-content-maturity-label/3905863

**Avatar**
- [A] Docs, Avatar Settings: https://create.roblox.com/docs/studio/avatar-settings
- [A] DevForum, Introducing Avatar Settings (21 Jul 2025): https://devforum.roblox.com/t/introducing-avatar-settings-more-control-for-developers-better-expression-for-players/3828640
- [A] DevForum, Upgraded HumanoidDescription API (6 Aug 2024): https://devforum.roblox.com/t/upgraded-humanoiddescription-api/3105706
- [A] DevForum, HumanoidDescription AssetTypeVerification change (27 Oct 2025): https://devforum.roblox.com/t/potential-action-required-update-for-humanoiddescription-apis/3982903
- [A] Docs, BodyPartDescription: https://create.roblox.com/docs/reference/engine/classes/BodyPartDescription
- [A] DevForum, Making Avatar Rendering More Performant (12 Dec 2025): https://devforum.roblox.com/t/making-avatar-rendering-more-performant/4147160
- [A] Docs, Layered accessories specifications: https://create.roblox.com/docs/avatar/layered-accessories/specifications
- [B] DevForum, keep accessories on a premade character: https://devforum.roblox.com/t/how-do-i-load-a-premade-character-onto-a-player-while-keeping-their-customizable-features-like-hats-accessories-shirts-and-other-clothing/3640288
- [B] DevForum, stacked layered clothing lags the server: https://devforum.roblox.com/t/wearing-multiple-stacking-layered-clothing-and-spam-equipping-any-tool-lags-everyone-in-the-server/3924757

**UNVERIFIED items (to re-check with more search budget):** current numbers for Mimic, "Murder Party", Breaking Point and Among Us clones; whether Quick Words may name players or accuse; the share of DAU with voice; whether async layered clothing has shipped; current Rewarded Video eligibility; the current expedited-review fee (50K vs 100K R$); whether Avatar Settings Custom Parts keep every accessory; exact ToS wording on real-money trading; any existing skeleton deduction game.
