# Base visiting (Monster Delivery) - research notes, 2026-11-11

## Verdict
Do it, as a "snapshot visit": load the target's saved base from DataStore as a read-only copy
into a spare plot or pocket area of YOUR current server. No teleport. Teleporting to a reserved
server comes later (v2), and only for "join a friend who is online", where Roblox's own
friend-follow already does the job.

Scores: Social 7/10 | Roblox fit 8/10 | Effort 4/10 (low-medium, given a serialized base save already exists)

## Tech findings
- DataStore budget per server per minute: GetAsync = 60 + 40*players; ordered SetAsync = 30 + 5*players;
  4 MB per key. A visit is one GetAsync, so cost is negligible. Cache it, and rate-limit to about 1 visit per 10 s per player.
  https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits
- Players:GetUserIdFromNameAsync / GetNameFromUserIdAsync yield and can throw, so pcall them and cache (doc sample does both).
  https://create.roblox.com/docs/reference/engine/classes/Players#GetUserIdFromNameAsync
- Teleport route: ReserveServer is deprecated; ReserveServerAsync replaces it. Passing init data into a
  reserved server is awkward. The workaround is to key a DataStore by PrivateServerId.
  https://create.roblox.com/docs/reference/engine/classes/TeleportService/ReserveServerAsync
  https://devforum.roblox.com/t/add-ability-to-pass-initial-data-to-server-when-using-reserveserver/1215547
  https://devforum.roblox.com/t/teleporting-players-to-reserved-server-safely-with-match-data/210964
  Downsides: a loading screen breaks the session, the visitor lands in an empty server (bad for kids), and it adds failure modes.
- Global leaderboard ("most loved bases"): an OrderedDataStore of likes, read with GetSortedAsync top 50 and cached
  for 60 s in each server (or held in MemoryStore). Likes are 1 per visitor per base per day, deduped in the visitor's own save.
- MemoryStore (optional): a sorted map of currently-online owners in "jobId" form, used for "visit live".

## Safety / policy
- Never display a base name typed by a player unless it is filtered: TextService:FilterStringAsync, then
  GetNonChatStringForBroadcastAsync for any audience, including when the author is offline. Pcall it, it can over-filter,
  and it does not work in Studio. Simpler: let kids pick names from preset word parts (Adopt-Me style), so there is no free text.
  https://create.roblox.com/docs/reference/engine/classes/TextService#FilterStringAsync
  https://devforum.roblox.com/t/how-to-properly-filter-text/274880
  https://devforum.roblox.com/t/filterstringasyncgetnonchatstringforbroadcastasync-returns-empty-string-often/3275605
- Username search: usernames are public on Roblox, so looking one up is allowed. But a snapshot visit lets nobody
  meet the owner, which avoids stranger-following. Give owners a setting: base public / friends only / private.
  Respect blocks (Player:GetBlockedUserIdsAsync / social checks) before honouring "visit live".
- PolicyService:GetPolicyInfoForPlayerAsync does not gate this feature directly. Use it only if you add
  external links or paid random items. A snapshot carries no chat, which is the safest design for a kids game.

## Comparable games (could not verify via web, so this section is from knowledge, not citations)
- Searches for TPT2, Bloxburg, RT2 and Grow a Garden visit docs gave nothing authoritative (SEO junk, bug trackers).
  Known patterns: Bloxburg plots are live-server only (you need the owner present); a Bloxburg bug tracker shows
  loading friction https://app.betahub.io/projects/pr-1256368275/feature_requests/779 .
  Adopt Me lets you visit houses in the same server only. Theme Park Tycoon 2 and Restaurant Tycoon 2 do same-server visits,
  plus ratings/likes, and showcase via YouTube/TikTok. Pet Sim 99 showcases pets via trading plazas, not bases.
  The offline/cross-server snapshot visit is rarer, which makes it a differentiator, but it is unproven.

## Design value
+ A showcase gives babies an audience (a reason to collect/decorate), plus "go see my base" sharing on TikTok/YouTube,
  likes leaderboard aspiration, and lower empty-plot loneliness in quiet servers.
- An offline base is static, with no owner reaction, so add "X visited and left a heart" in the owner's mailbox on next login (big for retention).
- Teleports lose players, so avoid them for v1.

## Simplest plan
1. Base save = compact table {decor list, baby ids+cosmetics, preset name parts, likes}. (Probably already exists.)
2. VisitService (server): Visit(userId) -> pcall GetAsync(cache 60 s) -> build a read-only model in a
   "visit pocket" (offset area, StreamingEnabled-friendly) -> teleport the character there with a CFrame -> "Back home" button.
   Babies run a wander AI locally from the saved list; nothing can be clicked except Heart.
3. Entry points: click a plot in the same server (live), click a leaderboard row, search box -> GetUserIdFromNameAsync.
4. Hearts: dedupe in the visitor's save; queue the increment to an OrderedDataStore (batched every 60 s) plus an inbox note for the owner.
5. Privacy toggle + block check; no free-text names (or filter for broadcast).
6. v2: "Join live" via TeleportService only when the owner is online + a friend.
