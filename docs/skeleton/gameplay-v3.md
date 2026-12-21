# Gameplay v3: a full night, chapter by chapter (2026-11-26)

The plan for the round, planned with the user; not built yet. It brings together the two reviews
(research/review_gameplay_killer.md, research/review_round_structure.md) and the research
(research/evidence_and_mystery_research.md). Where this disagrees with rules-v2 or HANDOFF, this is newer.

The feel (the user, 2026-11-26): "looking a bit like Scooby-Doo... which is a good thing because Scooby-Doo is
fun. More evidence." And a murder mystery dinner: chapters are the courses, each guest holds facts nobody else
has, and everyone compares them at the table.

## Decided (the user, 2026-11-26)

- **One game, 5 players at least** (the user, 2026-11-26: "so that we don't have 3 games in one"). The 2-4
  player gun hunt is removed. (Built: `config/Rounds.MinPlayers` = 5; Studio bots count toward it.)
- **The killer's number scales and is on every role card**: 3 at 5-7 players, 4 at 8-10, 5 at 11-12.
  (Built.)
- **4 chapters of 90 s.** Each ends in a meeting: at 90 s, or sooner on a report or the bell. The news says
  who was found where, and "X IS MISSING" for bodies nobody found. Sunrise after the 4th chapter. (Built.)
- **4 jobs a chapter**, each in a different room and never the one you're in, so everyone crosses the museum.
  (Built.)
- **Coins: plenty; the 40-coin bag is the limit.** 30 out at once, one more every 2 s, and spots up on the
  balconies, landings and decks too. (Built.)
- **Meetings in the Foyer ring**, everyone standing idle. (Built.)
- **The shield is a ghost power, voted by the dead** (below). Not built.
- **Private facts, one per player per meeting, shared at the table or kept secret** (the user: "I love this one
  fact per player"). Not built.
- The trap and a separate scream card: dropped.

## Mystery Night (5+ players)

**Start.** Everyone in the Foyer; a 5 s role card (KILLER, DETECTIVE or INNOCENT) and tonight's killer ability.
The card also says how many the killer needs tonight (see Win), so nobody has to learn a table.

**Chapters.** Up to 4 chapters of 90 s, each with a title card. A chapter ends at 90 s, or early when someone
reports a body or rings the bell (one bell a night). The clock stops in meetings. First kill 15 s into Chapter 1,
and 20 s after every meeting; kill cooldown 35 s (so at most about 2 kills a chapter).

**What everyone does in a chapter.** Four jobs across the museum (about 7 s each, plus the walk), picking
up coins (the bag holds 40), watching who goes where, finding bodies. The killer blends in (upright, normal
vision, fake jobs) or hunts (Q). The detective also hears screams (the arrow) and has one check a meeting.

**FACTS: the private secrets (the dinner-party booklet).** At a murder mystery dinner every guest holds facts
nobody else has, new ones come out each course, and the guests compare them before the vote
(https://en.wikipedia.org/wiki/Murder_mystery_game,
https://mastersofmystery.com/blogs/latest/how-do-murder-mystery-parties-work). Here:

1. **When:** as each meeting opens, every living player gets **one fact** about the chapter just played, on
   their own panel only.
2. **Always true.** The server already records where everyone is each second and what every job was, so it
   writes facts from what really happened. Kinds, best first (the first one that applies to you is yours):
   - **The killer's fake job:** "One of the killer's jobs this chapter was in the VIKING HALL." The killer's
     jobs look like everyone's but count for nothing; the job log (public, on the panel: who finished which
     job, where, when) shows who did a job in the Viking Hall. That narrows it to two or three. This is the
     user's example.
   - **A sighting near the scream:** "At 0:52, 6 s before the scream, you saw ULNA in the CAFÉ." (Someone in
     the same room, within 35 studs, nothing in between.)
   - **A room count:** "When the scream happened, 2 skeletons were in the BATHS."
   - **An alibi:** "You and TIBIA were together when the scream happened." (True for both of you, so it
     clears both, unless one of you lies about it.)
   - **A quiet chapter:** "Nobody passed you in the DINO HALL from 0:20 to 1:10."
3. **Sharing:** your fact has a SHARE button. Shared, it shows under your tile on everyone's panel ("FEMUR: I
   saw ULNA in the Café at 0:52"). Nothing to type.
4. **The killer lies:** the killer gets a real fact too, and **one forged fact a night**: they pick a kind,
   a name, a room and a time, and when they share it, it looks exactly like a real one. A forged fact can
   only be caught by another fact that contradicts it ("I was with Ulna in the Baths at 0:52").
5. **The detective** still gets their KILLER / NOT KILLER check on top.

**The meeting (in the Foyer ring; today 15 s talk, up to 45 s vote, 5 s result).**
1. **NEWS** (built, at the top of the panel): who died this chapter and where they were found, or "FEMUR IS MISSING". A broken shield and
   its room.
2. **TALK**: your fact and the job log are on your panel; SHARE shows your fact to everyone (no typing
   needed; Roblox now age-checks chat:
   https://devforum.roblox.com/t/march-26-2026-an-update-on-our-age-check-to-chat-fast-follow-roadmap/4539685).
3. **VOTE**: ends once everyone has voted; a tie or most skipping sends nobody.
4. **The unmasking**: the voted skeleton's skull comes off: WAS or was NOT the killer.

**Win.** Innocents: unmask the killer, or survive the 4 chapters. Killer: enough out (3 at 5-7 players, 4 at
8-10, 5 at 11-12; the role card says it). The killer leaving: innocents win.

**Ghosts and the shield (voted by the dead).**
- The dead stay in the night as ghosts: they watch (spectate the living), keep picking up their coins, chat
  only with each other, and can go back to the lobby.
- **The vote:** as each chapter starts, every ghost gets "WHO GETS THE SHIELD THIS CHAPTER?" with the living
  players' tiles, for 15 s. One ghost: their pick is it. Two or more: the most votes wins; a tie is drawn at
  random between the tied. Nobody votes: no shield.
- **The shield** is on that player for the whole chapter. Nobody living sees it, not even the one wearing it.
- **When the killer goes for them:** a CLANG, the killer is frozen 1.5 s, their kill cooldown starts again,
  and the shield is used up. The shielded player sees "SOMETHING SAVED YOU". The news at the meeting: "A
  shield broke in the CAFÉ."
- (Among Us's Guardian Angel works this way, but on its own, not voted:
  https://among-us.fandom.com/wiki/Guide:Ghost.)

## More evidence, later (in order)

| Evidence | In the museum | Cost |
|---|---|---|
| Cloth scraps | A kill drops a scrap in the killer's outfit colour AND a decoy in a random innocent's colour | Cheap |
| Claw scratches | Climbing leaves marks on walls for 45 s, seen only in torchlight | Medium |
| Turnstile tickets | Brass turnstiles on the main doorways; the last crossings before the scream | Cheap |
| Flash cameras | 2-3 old cameras snap a grainy photo at the scream | Medium |

Sources for these in research/evidence_and_mystery_research.md.

## Chat and the age check

Roblox requires an age check to chat since January 2026 (https://ir.roblox.com/news/news-details/2026/Roblox-Requires-Users-Worldwide-to-Age-Check-to-Access-Chat/default.aspx),
and preset chat may only be used for gameplay, at most 12 presets with a 10 s rate limit; whether accusations
count as gameplay in social deduction games is an open question Roblox hasn't answered
(https://devforum.roblox.com/t/march-26-2026-an-update-on-our-age-check-to-chat-fast-follow-roadmap/4539685).
No source found says how Roblox's Death Note or Among Us-style games handle it. So everything in a meeting is a
game action: SHARE a fact, tap a tile to vote, skip. Players who can chat can still talk; nobody needs to.

## Still to decide

1. The detective: recommended removing it (everyone investigates with facts now; the check is proof, which ends
   the argument; with 5 players one check can solve the night). The scream direction would become a fact kind.
2. The killer's forged fact: one a night, or one every other meeting?
