# R1: Retention, the round loop, the meta loop and how players come back

Research for the skeleton social-deduction game (Roblox, 6-12 players, one killer, one footprint detective, the rest innocent; scream on kill, report, meeting, vote). Date: 2026-11-23.

**Evidence grades.** [A] = official data, primary documentation, source code or replicated research. [B] = a single credible source, practitioner data or a reputable third-party tracker. [C] = opinion, fan wiki or my own inference. **UNVERIFIED** = I looked and could not confirm it.

**Method.** Five search-and-review cycles, 44 web searches, plus primary pages opened directly (Roblox Creator Docs, Roblox newsroom, the Innersloth blog, SteamCharts, the GameAnalytics report, the TTT source code on GitHub, Gaggle's own op-ed). The search budget ran out during cycle 5. The one search that did not run covered "ghosting" (dead players calling out the killer over Discord). The tool limits are covered at the end.

**Three of the brief's premises did not hold up:**
1. **"Among Us faded."** On Steam it fell about 98% from its peak, but it has held a steady long tail for five years: a monthly average of about 4.5-9k players on Steam, and an estimated ~30M MAU across platforms. It did not die. It shrank to a stable core.
2. **"Goose Goose Duck held a niche."** On Steam, GGD's spike (Jan 2023) was driven by a celebrity stream and Chinese players. It has since decayed to about 0.4% of its peak and now sits *below* Among Us on Steam. GGD is the case that faded, and Among Us is the case that held. (Mobile data for GGD is not public.)
3. **"The MM2 murderer-chance system."** Fan sources say the chance rises each round you are not picked. Nikilis has never documented it. I treat it as probable but unofficial.

---

## 1. Why Murder Mystery 2 has lasted about 12 years

### 1.1 Facts and data

| Fact | Value | Grade / source |
|---|---|---|
| Creator | Nikilis (solo dev). Original *Murder Mystery* Jan 2014, *MM2* later in 2014 (fan wiki says Dec 2014; trackers list the universe as created 18 Jan 2014) | [B] [rowatcher](https://rowatcher.com/news/how-nikilis-keeps-murder-mystery-2-alive-after-12-years-and-24-6-billion-visits), [C] [MM fandom](https://murder-mystery-2.fandom.com/wiki/Murder_Mystery), [B] [Rotrends](https://rotrends.com/game/66654135/Murder-Mystery-2) |
| Origin | Adapted from the Garry's Mod "Murder" mode | [B] [rowatcher guide](https://rowatcher.com/news/what-is-murder-mystery-2-a-guide-to-roblox-s-legendary-social-deduction-game) |
| Total visits | 32.4B (Nov 2026, Rotrends and Bloxodes agree). Passed 20B on 31 Mar 2025. An older rowatcher piece says 24.6B; the figures disagree because of their dates | [B] [Rotrends](https://rotrends.com/game/66654135/Murder-Mystery-2), [B] [Bloxodes](https://bloxodes.com/stats/games/murder-mystery-2-66654135), [B] [rowatcher 2026](https://rowatcher.com/news/why-social-deduction-games-rule-roblox-in-2026) |
| Favourites | 24.9M | [B] Rotrends, Bloxodes |
| CCU now | ~60-64k at fetch time; 7-day average 115.9k; 14-day average 200.5k; 24h peak 212.7k | [B] Rotrends, Bloxodes |
| CCU history | 65k (May 2019, Season 1), 111.2k (Halloween 2020), 150k+ typical in 2023, **603,346 all-time peak on 18 Oct 2025 (Halloween event launch)** | [B] rowatcher; [C] [fan wiki Halloween 2025](https://murder-mystery-2.fandom.com/wiki/Halloween_Event_2025) via search snippet. Rotrends shows a "Peak CCU 2.2M" that I could not reconcile: **UNVERIFIED** |
| Average session | 10.3-10.9 min (90th-94th percentile among Roblox games) | [B] [Rotrends](https://rotrends.com/game/66654135/Murder-Mystery-2) |
| Server size | 12. Roles: 1 Murderer, 1 Sheriff, up to 10 Innocents | [B] rowatcher; [C] [rblxguide](https://rblxguide.com/games/murder-mystery-2/updates/mm2-roles-guide) |
| Start condition | "Rounds start when more than one player is in a public server" | [C] rblxguide |
| Round length | Innocents win if the 3-minute clock runs out. The murderer gets the knife 10 s after the start | [C] rblxguide, fan wiki |
| Leavers | **Murderer leaves mid-round → Innocents win. Sheriff leaves → the gun drops on the map for any Innocent ("Hero")** | [C] rblxguide |
| Dead players | Go to the lobby. "Chat from dead players or the lobby is not visible to players in the round" | [C] rblxguide |
| Role chance | Murderer: "starts low and rises each game you don't get the role". Sheriff depends on player count. No official numbers | [C] rblxguide; a Hive forum thread shows players seeing % numbers but cannot explain them ([playhive](https://forum.playhive.com/t/remove-percentages/2747), a different game). **Official mechanism UNVERIFIED** |
| XP | Innocent survival = 5 XP per second (900 XP over 3 min). Elite pass = 1.5x XP | [C] rblxguide; [B] [allthings.how](https://allthings.how/murder-mystery-2-how-to-farm-coins-fast-without-robux/) |
| Coins | **Capped per round: 40 (50 with Elite).** Coins open weapon boxes and buy effects and pets | [B] allthings.how |
| Monetisation | Elite 499 R$ (1.5x XP, +10 coin cap), Radio 475 R$, mystery boxes bought with coins *or Robux keys*, event bundles, battle-pass tiers. Community guess: >1B Robux lifetime | [B] rowatcher; the revenue figure is [C] |
| Rarity | 11 tiers. Common box drop 70%, **Godly 0.2%**, plus Chroma, Vintage (from MM1, never re-made) and Unique (top-100 seasonal leaderboard) | [B]/[C] rowatcher |
| Events | About 4 a year (Summer, Halloween, Christmas, Valentine's). **Event items are never sold again** | [B] rowatcher |
| Halloween 2025 | Alien/UFO lobby, 4 godlies, new map, new box, **25-tier battle pass** (tier 1 free, then 800 candies a tier), candy-only coin spawns | [C] fan wiki via search; [B] [allthings.how schedule](https://allthings.how/murder-mystery-2-halloween-schedule/) |
| Christmas 2025 | **30-tier pass, daily quests (3 a day, reset 08:00 UTC), crafting (fuse low-rarity skins), Snowball Fight 6v6 mode** | [B] rowatcher (both articles); [B] [iggm](https://www.iggm.com/news/murder-mystery-2-christmas-2025-update-new-lobby-map-battle-pass-rewards-crafting) |
| Trading | Hundreds of tradeable knives and guns. MM2Values list has 2.6M users. Past event items become trading-only. A "Trading Hub" server in Mar 2025 appears only in a fan timeline: **UNVERIFIED** | [B] rowatcher; [C] [Bloxodes wiki](https://bloxodes.com/wiki/murder-mystery-2) |
| Prestige | Reset from level 100 for a status badge (rowatcher). Level-cap and XP formulas come from SEO sites: **UNVERIFIED** | [C] rowatcher 2026 |
| Known problems | **Teaming, camping, spam-jumping, gun inconsistency, item-duplication bugs that devalued Godlies, and "beaming" (account theft of kids lured by "free Godlies")** | [B] rowatcher |

### 1.2 Why it lasts (synthesis; all [C] unless marked)

1. **Death is cheap.** A round is 3 minutes at most, so a dead player waits under 3 minutes. Many rounds end in under a minute (one guide says to switch servers "If rounds keep ending in under 45 seconds", [B] allthings.how). This matches the ~10-11 min average session ([B] Rotrends): about 3-5 rounds per visit.
2. **Everyone gets the power role eventually.** The rising murderer chance means every round you stay raises your odds, so the next round is always a reason to stay.
3. **The rare role is the showcase.** A knife skin only matters when you are the murderer, so the status item appears on screen at the most dramatic moment of the round. Cosmetics and role are welded together.
4. **The game survives leavers by design.** Murderer quits → innocents win (no stuck round). Sheriff quits or dies → the gun becomes a pickup (the Hero mechanic), so the game never loses its detective function.
5. **Calendar spikes.** Halloween is the biggest one: the 603k peak came at a Halloween launch ([C]). Events stack FOMO (items never return), a battle pass and, since Christmas 2025, daily quests.
6. **The collection economy is the long-term meta, and the trading economy is its engine.** It is also MM2's biggest liability: dupes, scams, beaming and real-money trading ([B] rowatcher). The developer's taste (no trading) removes the engine *and* the liability. The skeleton game has to keep collection-as-status without it (section 7).
7. **Low skill barrier, high social content.** The rowatcher 2026 piece argues that social interaction, not mechanical skill, is the core, and that short rounds suit mobile ("roughly 80% of Roblox play is on mobile", [B] [rowatcher 2026](https://rowatcher.com/news/why-social-deduction-games-rule-roblox-in-2026)).

---

## 2. Among Us and Goose Goose Duck: what faded, what held, and why

### 2.1 Among Us data

| Metric | Value | Grade / source |
|---|---|---|
| Steam all-time peak | 438,524 (Sep 2020) | [B] [SteamCharts](https://steamcharts.com/app/945360) |
| Steam monthly average | Sep 2020 151,380 → Jan 2021 42,007 → Jun 2021 9,608 → Dec 2021 8,769. Yearly means (my average of monthly figures) 2022 ≈6.6k, 2023 ≈4.8k, 2024 ≈4.5k, 2025 ≈4.9k; Jul-Oct 2026 6.8-8.9k | [B] SteamCharts |
| Cross-platform MAU | ~30M (2023 and 2024 estimates); 31.2M average monthly players; **D30 retention 2.4%** (AppMagic-based) | [B] [Business of Apps](https://www.businessofapps.com/?p=63178), [C] [Udonis](https://blog.udonis.co/mobile-marketing/mobile-games/among-us-player-count) |
| Lobby size | Minimum 4 for 1 impostor (7 for 2, 9 for 3). Maximum 15 since v2021.6.15 (was 10) | [B] [Among Us wiki via search](https://among-us.fandom.com/wiki/Host), [B] [PC Gamer](https://www.pcgamer.com/among-us-is-getting-15-player-lobbies) |

### 2.2 Why Among Us shrank: what Innersloth said, and what can be inferred

- **Small team, broken codebase, burnout.** Three people at the time of the surge. Fans assumed new content was easy because the game looked simple, but the original code "broke when updated". Artist Amy Liu described burnout. [B] [Kotaku via PC Gamer](https://pcgamer.com/among-us-sudden-twitch-success-left-its-developer-feeling-burnt-out), [B] [NME](https://www.nme.com/news/gaming-news/among-us-developers-burnt-out-following-twitch-success-2973232)
- **They scrapped Among Us 2 and patched the original.** Bromander: "should we do Among Us 2? Or should we update the game that everyone is already playing?" [B] [GameRant on Visionaries podcast](https://gamerant.com/among-us-abandoned-innersloth/). Bromander also accepted that "you can't go up forever". [B] [Kotaku](https://kotaku.com/among-us-developers-say-they-burnt-out-after-twitch-suc-1847122851) (secondary quotation)
- **Public lobbies got poisoned at the peak.** The "Eris Loris" spam attack (Oct 2020) hit up to ~5M players. Innersloth told players to play private games with trusted friends. [B] [Engadget](https://www.engadget.com/among-us-eris-loris-hack-223724773.html), [B] [WeLiveSecurity](https://www.welivesecurity.com/2020/10/26/among-us-players-hit-major-spam-attack/)
- **Players quit when they did not get impostor.** Innersloth added a 5-minute rejoin block for deliberate leavers. [B] [ScreenRant, Nov 2020](https://screenrant.com/among-us-ban-message-5-minute-quit-disconnect/)
- **Being dead was boring, and the devs said so.** In an AMA they called the ghost aspect something they wanted to change but found hard. [B] [gameranx citing Inverse, Oct 2020](https://gameranx.com/updates/id/210500/article/among-us-devs-reveal-what-area-of-the-game-needs-overhauled/). Sportskeeda reports that most dead players simply left. [C] [Sportskeeda](https://sportskeeda.com/esports/among-us-developer-s-discuss-changes-ghosts-can)
- **The fixes came a year after the peak.** Nov 2021 brought the Scientist, Engineer, **Guardian Angel (a ghost role that shields the living)** and Shapeshifter roles, plus an **XP system, multiple currencies and Cosmicubes** (a battle-pass-like track). Roles are host-tunable, including their probability. [B] [GamesRadar](https://gamesradar.com/among-us-adds-new-roles-and-a-storefront-for-cosmetics), [B] [Kotaku](https://kotaku.com/among-us-just-added-scientist-shapeshifter-roles-1848025749)
- **Matchmaking was overhauled only in March 2025:** a game list with filters (map, impostor count, roles, speed, kill cooldown, vote settings, **Beginner/Intermediate/Expert tags**), built from a player survey. [A] [Innersloth blog, 25 Mar 2025](https://www.innersloth.com/a-match-made-in-update-16-0-0-emergency-meeting-40/)
- **Inference [C]:** the decline was mainly (a) streamer-driven novelty ending, (b) public lobbies that were hostile (spam, quitters, a solved meta, "ghosting" over Discord, UNVERIFIED in this pass), and (c) no progression or role variety until a year after the peak. **What held** is friend groups in private lobbies. That matches Gaggle's thesis below.

### 2.3 Goose Goose Duck data

| Metric | Value | Grade / source |
|---|---|---|
| Steam all-time peak | 701,898 (Jan 2023). Gamediscover: 700k Steam CCU and 800k with mobile. Peaked at #13 on Steam global revenue | [B] [SteamCharts](https://steamcharts.com/app/1568590), [B] [Gamediscover](https://newsletter.gamediscover.co/p/how-goose-goose-duck-hit-700k-ccu) |
| Before the spike | Steam release Oct 2021. A Western streamer push in early 2022 "never got much past 20k CCU" (Jan 2022 average 3.5k) | [B] Gamediscover, SteamCharts |
| Cause of the spike | BTS member V streamed it on Weverse on 14 Nov 2022. Most new Steam reviews were Chinese (the game is not licensed in China; Steam is the unofficial route). The CEO had worked on Werewolf-style consumer research in China | [B] Gamediscover |
| Decay | Jan 2023 average 121,554 → Jun 2023 10,876 → 2024 ≈6-8k → 2025 ≈4-8k → **Oct 2026 2,936 (last 30 days 2,701)**, below Among Us on Steam | [B] SteamCharts |
| F2P rule of thumb | "Most F2P Steam games peak at launch and settle at 6% (continually updated) to 20% (exceptionally strong retention) of that peak." GGD is now at ~0.4% | [B] Gamediscover (client research); the % is my arithmetic |
| Match size | 16 players | [B] [Inven Global interview, Nov 2022](https://www.invenglobal.com/lol/articles/18100/gaggle-ceo-shawn-fischtein-the-main-core-value-was-fun-and-if-it-wasnt-fun-we-didnt-put-it-in) |
| Roles | 40-45+ optional roles. "Draft" mode shows 3 roles to pick from | [C] [GameRevolution](https://www.gamerevolution.com/guides/931845-goose-goose-duck-roles-full-list-descriptions-draft-mode) |

**What Gaggle said (CEO Shawn Fischtein):**
- Design rule: "First, it's got to be fun and then it's got to be easy." Among Us is "more of a checkers game"; GGD aimed for "a lot more chaos and a lot more variability". A new role ships "48-72 hours" after it is approved. Voice chat was designed in as "a core mechanic". [B] Inven Global
- Cadence: "minor updates every 2-3 weeks, with more substantial updates every 6-8 weeks". [B] Gamediscover
- **Most important for us:** in his 2025-26 op-ed Fischtein says Gaggle ships "as many as 50 content updates a year" and that these **mattered less for retention than expected**. "What actually decides whether someone returns is whether their friend group is still around." Also: "The only thing we sell is cosmetics", "never locking content behind a paywall", and "Players who feel the game treats them fairly stick around longer." [B] [Xsolla / Gaggle op-ed](https://xsolla.com/game-biz-institute/articles/staying-lean-how-we-built-the-world-s-biggest-social-deduction-game)
- Progression: daily reward every 24h, 1,000+ levels, achievement-locked cosmetics (38 achievements), +5% XP for doing your role's (real or fake) tasks. A crossover "Flight Pass" exists. [C] [Prima Games](https://primagames.com/gaming/goose-goose-duck-exp-guide), [C] [Destructoid via search](https://vip-develop.destructoid.com/?p=552315), [C] [ProGameGuides](https://progameguides.com/goose-goose-duck/all-achievements-in-goose-goose-duck/)
- Dead geese do "fake" tasks that do not count toward the quota but still earn XP and achievements, so the living never depend on ghosts. Ghosts can fart and emote. [C] [TV Tropes](https://tvtropes.org/pmwiki/pmwiki.php/VideoGame/GooseGooseDuck)

**Takeaway [C]:** GGD shows that a role zoo plus 50 updates a year does not hold players without a friend group. Its own CEO says so. Among Us held a long tail with few roles because friend groups keep coming back to a known ritual. The skeleton game should invest in "my friends are here" rather than in content volume.

---

## 3. Retention killers specific to social deduction, and fixes that have worked

| Killer | Evidence | Fix with precedent |
|---|---|---|
| **Dead and bored** | Among Us devs admitted it; most ghosts leave [B]/[C] (sec 2.2) | MM2: rounds ≤3 min, so death is cheap [C]. Among Us: ghost tasks, then Guardian Angel [B]. GGD: fake tasks still earn XP; ghost emotes [C]. MM2: dead chat invisible to the living [C] |
| **Never getting the fun role** | Among Us players quit when not impostor, which led to the 5-min ban [B] | MM2: chance rises each round not picked [C]. **TTT source code [A]:** a player who was traitor last round is only re-picked on a 1-in-3 roll; detective is preferred for players who were innocent last round *and* have karma > 600; players can tick "avoid detective" ([init.lua `SelectRoles`](https://github.com/Facepunch/garrysmod/blob/master/garrysmod/gamemodes/terrortown/gamemode/init.lua)) |
| **Selling role chance** | Forsaken sells "+15 Killer Chance" for 200 R$ (consumable) [B] [Destructoid](https://www.destructoid.com/roblox-forsaken-all-killers/) | Anti-pattern for this developer: it is pay-to-get-the-fun and undermines the fairness Gaggle credits for retention [C] |
| **Killer quits** | (common) | MM2: innocents win instantly [C]. Do not stall the round |
| **Detective quits or dies** | (common) | MM2: the gun drops as a pickup (Hero) [C]. Skeleton version: the footprint lens drops |
| **Teaming / killer revealed via third-party chat** | MM2 teaming and camping is a top complaint [B] rowatcher. Among Us "ghosting": **UNVERIFIED** (search budget ran out) | Cannot be stopped technically. Mitigate: short rounds (a ruined round costs 3 min), dead chat hidden from the living [C], public-lobby party-size caps [C] |
| **Exploit-based killer reveal** | General Roblox reality [C] | Never replicate the killer's role or the killer-footprint flag to non-detective clients. Server decides, and only the detective's client gets footprint data [C] (matches the project's "server owns config" rule) |
| **Spam and griefers in public lobbies** | Eris Loris hit ~5M players [B] | Server-side rate limits; vote-kick; matchmaking that favours friends [C] |
| **Empty or small servers die** | DevForum: if players leave early, newcomers find nobody, and "everyone keeps leaving early". Another dev: matches not joinable, so newcomers leave within two minutes [B] [devforum](https://devforum.roblox.com/t/people-leaving-game-really-early-on/2158215?page=2) | Pack players into fewer servers (Roblox matchmaking *Occupancy* signal [A]); a waiting toy; join-in-progress as a spectator, not a 3-minute black screen [C] |
| **How many players to start** | MM2: 2 [C]. TTT default `ttt_minimum_players 2`, detective only at 8+ players, traitors 25% [A] source. Among Us: 4 for 1 impostor [B] | For a meeting-and-vote game, 4 is the practical floor (killer, detective, 2 innocents). Below 4, run a lobby toy instead of a round [C] |
| **Bots to fill** | No public evidence for social deduction. Bots cannot discuss or vote meaningfully [C] | Do not use voting bots. Optional comedic NPC skeletons as decoys only if playtesting shows it helps: **UNVERIFIED idea** |
| **AFK farming** | MM2 caps coins per round (40/50) [B] | Cap per-round earnings; reward actions (tasks, correct votes, survival time) not just presence [C] |
| **Text chat that cannot be used** | **Roblox now requires a facial age check for chat; without it "features like chat will not be accessible". Enforced Dec 2025 in AU/NZ/NL and globally from early Jan 2026. Users can only chat within similar age bands (<9, 9-12, 13-15, 16-17, 18-20, 21+)** [A] [Roblox newsroom, 19 Nov 2025](https://about.roblox.com/newsroom/2025/11/roblox-requires-age-checks-limits-minor-and-adult-chat). Roblox raised the matchmaking *Text Chat* signal default from 0 to 3 (Dec 2025) [B] [devforum, via search snippet](https://devforum.roblox.com/t/updates-to-matchmaking-introducing-the-new-text-chat-signal/4116099) | **Meetings must be fully playable with zero text chat:** quick-chat phrases, accuse buttons, a vote UI, emotes and visible evidence [C]. This is the biggest platform-specific retention risk for a meeting-based game in 2026 |

---

## 4. The meta loop: what players work toward between rounds

### 4.1 What Roblox's own docs say [A]

- **Onboarding.** "New players typically decide their interest in a game within minutes." Teach essentials and the core loop, **get to the fun quickly**, keep early XP thresholds low, give starter items and currency, show short-, mid- and long-term goals, and end onboarding with "an intentionally designed moment of joy". Use Experiments and Configs to tune. [A] [create.roblox.com onboarding](https://create.roblox.com/docs/production/game-design/onboarding)
- **Retention.** D1 = core loop, D7 = progression balance, D30 = social mechanics (trading, guilds, leaderboards). Get users to the fun "ideally within 5 minutes". Smaller updates every 2-4 weeks, bigger ones every 2-3 months. [A] [create.roblox.com retention](https://create.roblox.com/docs/production/analytics/retention)
- **Discovery (June 2026).** Recommended For You moved from a 7-day to a **28-day** retention view, with separate D1, D2-7 and D8-28 signals. Play-through, session quality, spend and **co-play** are named. Overweighting short-term clicks ("exciting thumbnails") is called a problem. [A] [Roblox newsroom, 15 Jun 2026](https://about.roblox.com/newsroom/2026/06/optimizing-discovery-great-games-reach-millions-players-roblox)

### 4.2 What social deduction games actually ship

| Element | MM2 | Among Us | GGD | Proven to retain? |
|---|---|---|---|---|
| Account level / XP | Yes; prestige at 100 [C] | XP since Nov 2021 [B] | 1,000+ levels [C] | Universal; no public causal data. **UNVERIFIED** |
| Per-round currency | Coins, capped 40/50 [B] | Beans, Stars (premium), Pods [B] | Yes [C] | Universal |
| Cosmetic shop | Boxes (random) and bundles [B] | Direct store, Cosmicubes [B] | Cosmetics only; a CNY gacha once [B] | Cosmetics-only monetisation is common to all three. Gaggle credits "fairness" for retention [B] |
| Kill effects / role-visible cosmetics | Knife and gun skins shown in role [B] | Pets, skins [C] | Costumes [B] | Status moment tied to the role is MM2's signature [C] |
| Battle pass / track | Seasonal, 25-30 tiers [B] | Cosmicubes [B] | Flight Pass [C] | All three ship one. Retention effect **UNVERIFIED** |
| Daily rewards / quests | Daily quests (Christmas 2025) [B] | Not found | Daily reward + missions [C] | Common; effect **UNVERIFIED** |
| Seasonal events | 4 a year; Halloween = record CCU [B]/[C] | Collabs [A] Innersloth blog | Crossovers [C] | **Strongest evidence of the lot: MM2's all-time peak came at a Halloween event launch** [C] |
| Trading | Core, and harmful (dupes, beaming) [B] | No | No | Drives MM2's long tail, but Among Us and GGD held cores without it |
| Many roles | 3 roles + modes | ~6 roles (2021) | 40+ roles | GGD's role zoo did not stop decay (sec 2.3) [B]/[C] |

**Bottom line [C]:** the evidence that *any* specific meta feature causes retention in social deduction is thin; none of these studios published causal data. The strongest supported levers are (1) short rounds with a guaranteed chance at the fun role, (2) friends, (3) calendar events, and (4) cosmetics shown at dramatic moments.

---

## 5. Social and virality loops: Roblox platform features [A unless noted]

| Feature | What it does | Source |
|---|---|---|
| **Invite prompt** | `SocialService:CanSendGameInviteAsync` (pcall) then `PromptGameInvite(player, ExperienceInviteOptions)`. Options: `PromptMessage` (dropped if it overflows), `InviteUser` (one friend), `InviteMessageId` (custom notification asset; must include `{experienceName}`), `LaunchData` (≤200 chars, read via `Player:GetJoinData()`, may take a few seconds to arrive). Does not work in Studio. `GameInvitePromptClosed` returns recipient IDs | [create.roblox.com invite prompts](https://create.roblox.com/docs/production/promotion/invite-prompts), [SocialService ref](https://create.roblox.com/docs/reference/engine/classes/SocialService) |
| **Friend referral rewards** | `GetJoinData().ReferredByPlayerId` fills for all invite types. Reward the inviter and invitee; reward banner set in the Creator Hub (Engagement → Referral Rewards), e.g. "up to 3 rewards per inviter". Anti-abuse: one-time rewards (DataStore), cooldowns. Game must be live ≥1 day. Launched Apr 2025 [B] | [create.roblox.com referral](https://create.roblox.com/docs/production/promotion/referral-system), [devforum announcement](https://devforum.roblox.com/t/announcing-the-new-friend-referral-system-for-your-experiences/3623795) |
| **Party** | Up to 6 friends join together and spawn together; launched 3 Dec 2024. **"Sessions where users play with friends are an average of 1.9 times longer than those where users play solo"** (data as of 30 Jun 2024). Dev API: `Player.PartyId`, `SocialService:GetPartyAsync`, `GetPlayersByPartyId` | [Roblox newsroom](https://about.roblox.com/newsroom/2024/12/join-the-party-on-roblox), SocialService ref |
| **Link sharing** | `SocialService:PromptLinkSharingAsync(player, options)` with `ExpirationSeconds`, preview title/description, `LaunchData` | SocialService ref |
| **Experience notifications** | Opted-in users 13+ only. **1 per user per day per experience.** Personalised, no false urgency, no disguised ads. "Games should not require users to turn on notifications". Opt-in prompt via `ExperienceNotificationService:CanPromptOptInAsync` / `PromptOptIn`; text not customisable; not shown again within 30 days. Notification `launchData` ≤200 bytes | [create.roblox.com notifications](https://create.roblox.com/docs/production/promotion/experience-notifications), [ExperienceNotificationService](https://create.roblox.com/docs/reference/engine/classes/ExperienceNotificationService) |
| **Experience Events (RSVP)** | `GetUpcomingExperienceEventsAsync`, `PromptRsvpToEventAsync`, `GetEventRsvpStatusAsync`, for scheduled events such as a Halloween launch | SocialService ref |
| **Captures / Moments** | `CaptureService:TakeScreenshotCaptureAsync`, `StartVideoCaptureAsync` / `StopVideoCapture`, `PromptShareCapture(content, launchData, …)`, gallery save, upload APIs. **Moments** (beta, Sep 2025, 13+): 30-s clips with a "Join" button straight into the game. 930M screenshots and 240M videos captured in one month (Jul-Aug 2025) | [CaptureService ref](https://create.roblox.com/docs/reference/engine/classes/CaptureService), [Roblox newsroom Moments](https://about.roblox.com/newsroom/2025/09/roblox-moments-user-generated-discovery) |
| **Matchmaking** | Default signals: Friends/Connections, Occupancy, Age, Language, Voice Chat, Text Chat, Device Type, Latency, Play History. Custom matchmaking is open to all games: 5 server and 5 player attributes, 2 custom signals, and a preview tool. Dec 2025 default changes: Connections 10→15, Language 1→2, Text Chat 0→3 [B, via search snippet] | [attributes and signals](https://create.roblox.com/docs/matchmaking/attributes-and-signals), [customize](https://create.roblox.com/docs/matchmaking/customize-matchmaking) |
| **Practitioner view** | Gaggle: the friend group decides whether someone returns [B]. Roblox: friend co-play makes sessions 1.9x longer [A] | above |

---

## 6. Session and retention numbers

| Metric | Value | Grade / source |
|---|---|---|
| **GameAnalytics 2025 Roblox benchmarks (D1)**, by average session length | 0-3 min: P50 4.3%, P90 9.3%. 4-6 min: P50 6.2%, P90 11.7%. 7-12 min: P50 7.9%, P90 11.6%. **13-18 min: P50 10.2%, P90 15.0%.** 19-24 min: P50 11.5%, P90 18.2%. 25+ min: P50 10.8%, P90 18.9% | [B] [GameAnalytics 2025 Roblox report](https://www.gameanalytics.com/cn/reports/2025-roblox-report) (Jan 2023-Jul 2025 data, "nearly half (47%)" of Roblox engagement) |
| **D7** | P50 0.4-1.8%, P90 1.8-5.9% (rising with session length); 13-18 min band P50 1.2%, P90 2.7% | [B] same |
| **D30** | P50 0.13-0.50%, P90 0.6-1.45% | [B] same |
| Daily session length per user | P50 6.6 min, P75 14.5, P90 26.4 (2025) | [B] same |
| Total daily playtime per user | P50 16.8 min, P75 34.6, P90 64.9 (2025) | [B] same |
| Roblox's own D1 benchmark example | "50th to 90th percentile … 12.4% - 24.1%" for similar experiences. Example from a DevForum announcement; the page text was not readable: **UNVERIFIED** on the page | [devforum](https://devforum.roblox.com/t/analytics-similar-experience-benchmarks-broader-access/2210285) |
| MM2 average session | 10.3-10.9 min | [B] Rotrends |
| Among Us D30 | 2.4% (mobile estimate) | [C] Udonis |
| Friend co-play | 1.9x longer sessions | [A] Roblox |
| Platform (Q3 2026) | 138M average DAU (−9% YoY), ~34B hours, about 2.7 h per DAU per day (my arithmetic) | [B] [GamesBeat](https://gamesbeat.com/roblox-grows-revenues-in-q3-by-16-but-stock-falls-in-after-hours-trading/) |
| D1/D7 for MM2, Flicker or other top Roblox social games | **Not public. UNVERIFIED.** No developer of a top social-deduction game has published cohort retention that I could find | |

**Realistic targets for the skeleton game [C], derived from GameAnalytics bands:** sessions ≥11 min (MM2-like), D1 ≥10% (P50 of the 13-18 min band), stretch 15%+ (P90). D7 ≥1.5%, stretch 3%+. Above all, a high share of sessions with a friend present, since co-play is now a named discovery signal [A].

---

## 7. Recommended loop for the skeleton game

All [C] (design inference from the evidence above). Fits the developer's taste: simple rules, no trading, no ads, no paid random items, fast "go again", mobile = PC.

### 7.1 The round (target 3-5 minutes total)

1. **Start at 4 players** (killer, detective, 2 innocents). Cap at 12. Below 4, the server runs a **lobby toy** (bone-throwing, scream-button, footprint sandbox) with a visible "Need 1 more skeleton - Invite" button. No voting bots.
2. **Role pick (server-only):**
   - **Killer chance** is a visible weighted lottery. Every round you are not the killer adds weight; being picked resets it. No back-to-back killer except on a TTT-style 1-in-3 re-roll.
   - **Detective:** prefer players who were innocent last round and are not flagged AFK or griefing (the TTT karma gate). Offer an "avoid detective" toggle.
   - **Never sell chance.**
3. **Clocks:** a 3-minute hunt clock (MM2 tested), which pauses during meetings. The killer is unarmed for the first ~10 s (MM2 precedent) so nobody dies at the spawn.
4. **Kill → scream:** the scream is global comedy *and* the report trigger.
5. **Meeting** (on report or body found): ~40-45 s. **It must work with no text chat** because of Roblox's age-gated chat:
   - quick-chat phrases ("I saw weird footprints at the crypt"), a one-tap Accuse/Defend, emotes;
   - the detective gets a **"Show evidence"** button that pins a footprint snapshot on everyone's screen;
   - vote, eject, and the bones clatter.
   - Cap meetings (e.g. 2 per round) so a round cannot sprawl past ~5 min.
6. **Leavers never stall the round:**
   - Killer leaves → innocents win and everyone gets full rewards.
   - Detective leaves or dies → the **footprint lens drops** as a pickup (the MM2 Hero mechanic). Whoever grabs it sees prints until the round ends.
   - AFK at round start → not eligible for a role. AFK 60 s mid-round → turned into a ghost.
7. **Dead = ghost, not bench:**
   - ghost-only chat, invisible to the living (MM2);
   - free spectate camera with "follow killer" *after* death only, so the dead see the comedy;
   - harmless ghost toys (rattle, moan, emote);
   - optional ghost chores that earn XP but never affect the living (the GGD rule).
   - With a 3-5 min round, the worst-case bench is short.
8. **End of round (≤10 s):** killer reveal plus a short **kill-cam / funniest-death replay**, then the reward tally, then straight into the next role roll. Total dead air between rounds should be ≤15 s.

### 7.2 Between rounds (10-15 s)

- **Results card:** XP bar, coins earned (capped per round like MM2, earned by survival seconds, chores, correct votes, kills and detective finds), "Your killer chance next round: 18%", and progress toward the next cosmetic.
- **One contextual social prompt at most:** "Invite a friend" when the server has fewer than 6 players, or "Share this clip" (CaptureService `PromptShareCapture` with launch data) after a funny kill-cam.

### 7.3 Meta (long term)

- **Level** with low early thresholds (Roblox onboarding guidance) and a cosmetic every few levels in the first session. A first-session "moment of joy": guarantee a new player the killer role within their first 3 rounds, via a starting killer-chance boost.
- **Direct-price cosmetic shop, no random boxes:**
  - skull hats, bone colours;
  - **scream sounds, kill effects and death poses**: comedy is the content;
  - **killer-only cosmetics that only show when you are the killer**, so the rare role is the showcase moment (the MM2 knife lesson without trading).
  - **No footprint skins:** footprints are the detective's evidence, and anything that blurs "killer prints look different" breaks the core clue.
- **Collection status without trading:** a profile shelf and "worn by X players" counters; limited event items earned by playing, never sold as random.
- **Daily:** 3 small daily quests (MM2 Christmas 2025 model, e.g. "Survive 3 rounds", "Win a vote") with no streak punishment.
- **Calendar:** **Halloween is the anchor event for a skeleton game** (MM2's record peak came at a Halloween launch). Christmas is second. Each event brings one new map, one mode, and a free event track earned by play. Use Experience Events RSVP plus one opt-in notification at launch. Hold a paid battle pass back until the free track proves engagement.
- **Content cadence:** small updates every 2-4 weeks and a bigger one every 2-3 months (Roblox doc). Do not chase a role zoo; Gaggle says content volume mattered less than friend groups.

### 7.4 Social

- **Parties are sacred:** read `Player.PartyId` and never split a party across servers. Spawn parties together in the lobby.
- **Matchmaking:** custom matchmaking with high **Occupancy** (fill servers so rounds can start), high **Connections**, and raised **Text Chat** and **Language** weights so meetings work. Optionally a "has played before" attribute to keep veterans from steam-rolling first-timers.
- **Referral reward:** a cosmetic for inviter and invitee (`ReferredByPlayerId`), limited to ~3 per inviter, one-time only.
- **Private servers** for friend groups (the Among Us survivors are private lobbies), with the same short round.
- **Notifications:** ask for opt-in only after a win or the first killer round, never as a gate. Send at most one a day, only personal ("Your friend is playing", "Halloween map is live").
- **Captures:** auto-offer the kill-cam clip for sharing; Moments clips carry a "Join" button.

### 7.5 What to avoid

1. **Paid killer chance** (Forsaken pattern) and **paid random boxes** (MM2 pattern).
2. **Trading and an item economy.** It is MM2's engine, but it also brought dupes, scams, beaming and real-money trading.
3. **Rounds over ~5 minutes or meetings over ~1 minute.** Long dead time is Among Us's admitted weak spot.
4. **Meetings that need typing.** Age-checked chat makes these unplayable for many Roblox users in 2026.
5. **A role zoo.** GGD's 40+ roles did not prevent ~99% decay on Steam, and it contradicts the developer's "no complexity disguised as depth" rule.
6. **Leaking roles to clients.** Footprint data and role must exist only on the server and the detective's client.
7. **Stalled rounds from leavers.** Always resolve: the killer quits → win; the detective quits → the lens drops.
8. **Spamming notifications or requiring opt-in.** Both are against Roblox rules.
9. **Measuring success by the 7-day hype curve.** Roblox discovery now looks at 28-day retention and co-play.

---

## 8. Gaps and unverified items

- MM2's official role-chance formula, prestige cap, intermission length, and the March 2025 "Trading Hub": UNVERIFIED (fan sources only; Fandom pages blocked the fetcher with HTTP 402).
- Rotrends' "Peak CCU 2.2M" for MM2 conflicts with the 603k Halloween 2025 record: UNVERIFIED.
- Public D1/D7 for any top Roblox social-deduction game: none found.
- Among Us "ghosting" over Discord: not searched (search budget exhausted).
- Exact current matchmaking default weights: taken from a DevForum post seen only as a search snippet. DevForum pages did not render for the fetcher.
- Roblox's "12.4%-24.1%" D1 benchmark example: seen only in a search snippet.
- Whether battle passes or daily quests *cause* retention in social deduction: no public causal data from MM2, Innersloth or Gaggle.

---

## 9. Source list

**Roblox official (Creator Docs and newsroom)**
- https://create.roblox.com/docs/production/promotion/invite-prompts
- https://create.roblox.com/docs/reference/engine/classes/SocialService
- https://create.roblox.com/docs/production/promotion/referral-system
- https://devforum.roblox.com/t/announcing-the-new-friend-referral-system-for-your-experiences/3623795
- https://create.roblox.com/docs/production/promotion/experience-notifications
- https://create.roblox.com/docs/reference/engine/classes/ExperienceNotificationService
- https://create.roblox.com/docs/reference/engine/classes/CaptureService
- https://create.roblox.com/docs/production/game-design/onboarding
- https://create.roblox.com/docs/production/analytics/retention
- https://create.roblox.com/docs/matchmaking/attributes-and-signals
- https://create.roblox.com/docs/matchmaking/customize-matchmaking
- https://devforum.roblox.com/t/updates-to-matchmaking-introducing-the-new-text-chat-signal/4116099 (search snippet only)
- https://devforum.roblox.com/t/analytics-similar-experience-benchmarks-broader-access/2210285 (search snippet only)
- https://about.roblox.com/newsroom/2024/12/join-the-party-on-roblox
- https://about.roblox.com/newsroom/2025/09/roblox-moments-user-generated-discovery
- https://about.roblox.com/newsroom/2025/11/roblox-requires-age-checks-limits-minor-and-adult-chat
- https://about.roblox.com/newsroom/2026/06/optimizing-discovery-great-games-reach-millions-players-roblox
- https://devforum.roblox.com/t/people-leaving-game-really-early-on/2158215?page=2

**Murder Mystery 2**
- https://rowatcher.com/news/how-nikilis-keeps-murder-mystery-2-alive-after-12-years-and-24-6-billion-visits
- https://rowatcher.com/news/why-social-deduction-games-rule-roblox-in-2026
- https://rowatcher.com/news/what-is-murder-mystery-2-a-guide-to-roblox-s-legendary-social-deduction-game
- https://rotrends.com/game/66654135/Murder-Mystery-2
- https://bloxodes.com/stats/games/murder-mystery-2-66654135
- https://bloxodes.com/wiki/murder-mystery-2
- https://rblxguide.com/games/murder-mystery-2/updates/mm2-roles-guide
- https://allthings.how/murder-mystery-2-how-to-farm-coins-fast-without-robux/
- https://allthings.how/murder-mystery-2-halloween-schedule/
- https://murder-mystery-2.fandom.com/wiki/Murder_Mystery (search snippet; page blocked)
- https://murder-mystery-2.fandom.com/wiki/Halloween_Event_2025 (search snippet; page blocked)
- https://www.iggm.com/news/murder-mystery-2-christmas-2025-update-new-lobby-map-battle-pass-rewards-crafting
- https://forum.playhive.com/t/remove-percentages/2747 (a different game; context only)

**Among Us / Innersloth**
- https://steamcharts.com/app/945360
- https://www.innersloth.com/a-match-made-in-update-16-0-0-emergency-meeting-40/
- https://kotaku.com/among-us-developers-say-they-burnt-out-after-twitch-suc-1847122851
- https://pcgamer.com/among-us-sudden-twitch-success-left-its-developer-feeling-burnt-out
- https://www.nme.com/news/gaming-news/among-us-developers-burnt-out-following-twitch-success-2973232
- https://gamerant.com/among-us-abandoned-innersloth/
- https://www.engadget.com/among-us-eris-loris-hack-223724773.html
- https://www.welivesecurity.com/2020/10/26/among-us-players-hit-major-spam-attack/
- https://screenrant.com/among-us-ban-message-5-minute-quit-disconnect/
- https://gameranx.com/updates/id/210500/article/among-us-devs-reveal-what-area-of-the-game-needs-overhauled/
- https://sportskeeda.com/esports/among-us-developer-s-discuss-changes-ghosts-can
- https://gamesradar.com/among-us-adds-new-roles-and-a-storefront-for-cosmetics
- https://kotaku.com/among-us-just-added-scientist-shapeshifter-roles-1848025749
- https://www.pcgamer.com/among-us-is-getting-15-player-lobbies
- https://among-us.fandom.com/wiki/Host (search snippet)
- https://www.businessofapps.com/?p=63178
- https://blog.udonis.co/mobile-marketing/mobile-games/among-us-player-count

**Goose Goose Duck / Gaggle**
- https://steamcharts.com/app/1568590
- https://newsletter.gamediscover.co/p/how-goose-goose-duck-hit-700k-ccu
- https://xsolla.com/game-biz-institute/articles/staying-lean-how-we-built-the-world-s-biggest-social-deduction-game
- https://www.invenglobal.com/lol/articles/18100/gaggle-ceo-shawn-fischtein-the-main-core-value-was-fun-and-if-it-wasnt-fun-we-didnt-put-it-in
- https://www.gamerevolution.com/guides/931845-goose-goose-duck-roles-full-list-descriptions-draft-mode
- https://primagames.com/gaming/goose-goose-duck-exp-guide
- https://progameguides.com/goose-goose-duck/all-achievements-in-goose-goose-duck/
- https://tvtropes.org/pmwiki/pmwiki.php/VideoGame/GooseGooseDuck

**Other games and data**
- https://github.com/Facepunch/garrysmod/blob/master/garrysmod/gamemodes/terrortown/gamemode/init.lua (TTT `SelectRoles`, convars: round 10 min, prep 30 s, post 30 s, min players 2, detective min 8, traitor 25%, detective karma 600)
- https://www.destructoid.com/roblox-forsaken-all-killers/
- https://www.gameanalytics.com/cn/reports/2025-roblox-report
- https://gamesbeat.com/roblox-grows-revenues-in-q3-by-16-but-stock-falls-in-after-hours-trading/
