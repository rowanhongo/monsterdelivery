# Skullduggery v4 proposal: SAY CHEESE (2026-11-26, eighth draft)

Status: **proposal, close.** Changes from draft 6 (the user, 2026-11-26):
- no detective;
- everyone hears a kill;
- badges have 6 symbols;
- no photos of people;
- only close monster photos reveal;
- a 6 s cooldown;
- XP for kills and surviving;
- the killer's target scales with lobby size.

## The pitch

**Everyone has a camera. The camera is your light. And photos never lie.**

## Who the killer is

**A player hiding among the others, as in Murder Mystery 2**, not a monster that's always out. They look like
everyone else until they go into **hunt mode**. Then they become the monster: they crawl walls and ceilings,
shimmer in the dark, and can pounce. They come back out to blend in again.

This is what makes the photos matter: the monster is anonymous, so a photo of it is the only way to learn who it
is.

## The rules

1. **Your camera is your light.** Its battery drains while it's on. **Tasks give batteries.**
2. **Photos: one every 6 seconds.**
3. **Everyone has a badge of 6 symbols** (from a set of about 10: 🦴 🎩 🕯️ 🐀 🌙 🗝️ ☠️ 🕷️ 👁️ ⚰️), shown
   on their back.
   - **A close photo of the monster reveals one more of the killer's 6 symbols, in place**:
     "🎩 _ 🕯️ _ _ _".
   - From further away, the photo shows only a blur.
   - Badges share symbols: up to 3 revealed you still can't be sure; the 4th settles it.
4. **When someone is killed, everyone hears it.** Then everyone looks for the body.
5. **Entering a room with a body, you see the victim's name floating over the spot in red.**
6. **A photo of a body killed in the last 15 s** counts as a monster photo: one more symbol. Later than that,
   you'll have to photograph the monster itself.
7. **Anyone can call a meeting** (once each per round). Everyone shows one photo, then everyone votes. Or skip
   it and survive.

## Win

- **The killer wins at its target**, which scales with the lobby: 3 at 5-7 players, 4 at 8-10, 5 at 11-12.
  Rounds need at least 5 players.
- **Everyone else wins** by voting the killer out, or by surviving 6 minutes.

## The killer's moves

- **Hunt mode**: climbs walls and ceilings, night sight (built).
- **The leap** (built 2026-11-26): SPACE on a wall or ceiling springs you toward where you look, and the next
  wall or ceiling you hit catches you.
- **Shimmer**: nearly invisible in the dark. In a camera light it shimmers like a kaleidoscope, a little glowy.
- **Pounce**: from a wall or ceiling onto someone on the floor below. It kills them where they stand.

## Rewards

- **Coins: floor coins only**, as now (each player's own).
- **XP for kills and for surviving the night** (Murder Mystery 2's split). What XP unlocks is still open.

## The photo system (how it works in Roblox)

**What a player sees:**
- Tap to snap: a white flash, a shutter click, and a **polaroid** slides up in the corner.
- It **develops** from black over 2 s.
- Under the picture: the room, the time, and the symbol if it revealed one.
- Your photos sit in a small **album** (bottom corner).

**How it's built (no lag):**
- **Every photo is data, not pixels.** Roblox's own screenshot (CaptureService) makes an image only your own
  screen can show, so other players can't see it.
- On a snap, your screen sends the server only where your camera is pointing. **The server decides what's in
  the shot** (the monster, how close, a fresh body) and what it reveals. It keeps a small record: the room, the
  time, the subjects' positions and poses, and the symbol. About 200 bytes; it can't be faked from a player's
  screen.
- **Drawing a photo**: each screen rebuilds it once in a ViewportFrame inside the polaroid. After that it's a
  still picture. At most 6 subjects per photo.
- **At a meeting** the server sends everyone the chosen records, and each screen draws them.
- **Sharing outside the game**: your own screen also takes a real screenshot at the snap, so you can save your
  best shot to your Roblox captures at the end of the round.

## Slapstick (Tom and Jerry, tied to mechanics)

- Flash on the monster: it goes stiff and falls off the ceiling flat like a plank.
- A missed pounce slides it across the polished floor into a display case.
- A kill: the skeleton drops into a pile of bones, the jaw still chattering.
- Starting to run: the legs take off and the upper half hangs in the air for a beat, then follows.

## Open for a sim (about 5 minutes)

- With 6 symbols, a 6 s cooldown and close-only reveals, does the killer win 45-55%?
- How close is "close" (first guess: 15 studs)?

## Sources

- The Hidden: Source, https://en.wikipedia.org/wiki/The_Hidden_(video_game)
- Fatal Frame, https://fatalframe.fandom.com/wiki/Shutter_Chance
- CaptureService, https://create.roblox.com/docs/reference/engine/classes/CaptureService
- Murder Mystery 2 guides (no official source found), https://www.sportskeeda.com/roblox-news/10-things-know-playing-murder-mystery-2-roblox

## Eighth draft additions (2026-11-26)

### The evidence board
- A board in the Foyer.
- **Every photo that reveals a symbol is pinned to it automatically**, and everyone sees "345kazekane pinned a
  photo to the board".
- Other photos stay in your own album: 3 slots, opened to look through and to save the best to your Roblox
  captures.

### Bodies
- 15 s to photograph a body. The user asked for 2 photos per body; the sim recommends 1 (below).

### Badges are dealt, not random
- The server deals them: **two decoys share the killer's first 3 symbols** (in the order they'll be revealed)
  and differ on the 4th. Nobody else matches the first 3.
- So 3 symbols always leave 3 suspects and the 4th always settles it. Symbols come from a set of 10.
- Random badges can't do this: with 10 symbols the killer was the only match after 1-2 symbols. With 3 symbols
  it took anywhere from 2 to 6.

### Controls
- **Right click** (a button on phones) takes a photo. The camera is held like the torch was, and it is the light.

### Hunt mode posture (recommended)
- On all fours at once, as built.
- The monster has to look like the monster the moment it changes, or photos of an upright "monster" can't be
  told from photos of anyone else.

### Symbols on screen
- Emoji in text we write ourselves are allowed (only player-typed text is filtered).
- Our own drawn icons in the game's style would read better and look the same on every device. Emoji are fine
  to prototype with.

## Sim, 2026-11-26 (`sim/say_cheese_sim.py`, guessed odds, one-second steps on a room graph)

| Badges | Body photos | 5 players | 8 players | 12 players |
| --- | --- | --- | --- | --- |
| random, 2 symbols | 2 | 33% | 17% | 8% |
| dealt, 10 symbols | 2 | 47% | 16% | 1% |
| dealt, 10 symbols | 1 | **52%** | **36%** | 9% |

(killer wins)

- **The body photos decide it**: 2 per body hands out 2 symbols per kill, so 2 kills settle it. 1 per body is
  fairer.
- **Big lobbies are too easy for the cameras**: more people near every kill. Next to try: big lobbies need 5
  symbols (the decoys share 4), or close photos need closer.
- The odds are guesses; playtests set the real ones.
