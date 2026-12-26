# Skullduggery: the Murder Tour (agreed 2026-12-05)

Replaces the AI-monster / haunts / cases design. Inspired by the loop of Society of Suspects
(roblox.com/games/71544510823763), made funnier and set in our museum.

## One sentence
A skeleton party tours the museum at night: in every room the lights go out and someone dies,
and when they come back on everyone points their revolver at who they think did it.

## The round
- Minimum 4 players. One murderer per server.
- The tour always starts in the Foyer, then follows a random path of rooms (different every
  night). Smaller servers get shorter tours.
- In each room:
  1. Lights out. The murderer kills by getting close with the knife (works only in the dark).
  2. Lights on. Everyone is brought to the centre of the room.
  3. 12 seconds to point your revolver at a suspect. No arguing phase.
  4. Most-pointed-at player is shot. A tie is settled by a coin flip.
- No kill in a room: that room is skipped (no vote). Two rooms in a row with no kill: the
  survivors win at once.
- Murderer shot: innocents win. Murderer and one innocent left: murderer wins; the last innocent
  is the survivor.
- Being shot is slapstick: the skeleton bursts into bones.

## Players
- Every skeleton carries a knife and a revolver (only the murderer's knife kills).
- Custom skeletons: each wears its player's own avatar clothes (services/Outfit) and gets its own
  bone colour, unique in the server. No names over heads. Nothing drops off as a clue.
- The Curator is a text voice giving instructions; no tour-guide character.

## Cues
- When the murderer is near you in the dark: "the murderer is watching you" (the eye, the
  heartbeat). It must NOT expose the murderer: no direction, no who.

## The dead
- Skeleton ghosts float around with their own chat (the living can't see it).
- Side bets: who dies next (each room), and who the murderer is (once).

## Doubloons
- Everyone gets a share for playing.
- The survivor (last innocent when the murderer wins) gets a bit more.
- Innocents winning gives the most for the innocents.
- The murderer winning gives the murderer the most, a bit more again (they lasted the whole tour).

## Decided while testing (2026-12-05)
- Ghosts see the dark almost as well as the murderer (they can't talk to the living, so it gives
  nothing away, and watching the kill is the point of their bets).
- After the ring, everyone's view is turned to the middle of the room (first person kept the
  camera's old heading, so you could be left staring at a wall).
- Bots vote for whoever stood nearest the bones when the lights came on, measured before the
  ring moves everyone.
- The bets panel is one list: each living guest, with a NEXT and a KILLER button.
- The eye is plain Frames (no CanvasGroup): a CanvasGroup's clipping drops out at lower graphics
  quality and the lids covered the screen.
- Test panel (T): DIE NOW (BE A GHOST) to try the ghost side.

## Tested in Studio (2026-12-05, 5 bots)
- Whole tours run start to end: kill in the dark, ring, 12 s vote, shot burst, verdict, next room;
  wins by the murderer shot, by two quiet rooms, and by murderer + one guest.
- Payouts: 10 for playing, +40 for a guest win.
- Murderer: night sight outlines, stab kills, lights back 2 s after.
- Ghost: floats, bets panel, sees in the dark.
- Not tested yet: real players together, phones, ghost chat, a right bet paying out.

## Second pass (the user's playtest notes, 2026-12-06)
Researched first. Society of Suspects' own rules aren't written down anywhere reachable (its Roblox
page only says lights out, a kill, then everyone points a revolver). So each choice below comes
from general sources, listed with it.

- **Lobby countdown 20 s** (was 45; the user asked for 15-20).
- **Third person for everyone** (was first person: your own bones blocked the view when running).
  Players dress their skeletons and should see them. Third person gives better awareness of the
  space around you (Gorisse et al. 2017, frontiersin.org/articles/10.3389/frobt.2017.00033) and less
  simulator sickness (Monteiro et al. 2018). Roblox's default camera is third person, and MM2
  guides recommend third person.
- **Rooms lit like the Foyer**: dark only during the blackout itself.
- **Pointing needs no click.** In the vote the camera goes over your shoulder with a sight in the
  middle, and whoever is under the sight is who your revolver points at. You can change your mind
  until the clock runs out; the last 3 seconds count down "3, 2, 1" and then every choice locks at
  once. Precedents: One Night Ultimate Werewolf's "3, 2, 1, VOTE" point-out, and Ca$h 'n Guns.
  Simultaneous lock-in stops people waiting to copy the majority (Lerner & Tetlock 1999 on
  accountability). There is no hover on a phone, so aiming is a drag on the camera there, and the
  stick on a pad.
- **Shoot where they stand, not in a ring.** When the lights come on everyone freezes where they
  are. Who stood by the bones is the clue, and the ring threw it away (the user's lean too: "shoot
  people where they stand"). The camera turns to the bones. Everyone's outline shows through the
  exhibits during the vote, so nobody is out of reach in a big room.
- **The firing squad**: every revolver that pointed at the one shot fires in turn, a bullet streak
  each, so you see how many it was and who.
- **The murderer gets away**: the lights come back 4 s after the kill (was 2). The scream still
  plays at once.
- **The round's opening** is shown in the table below. The Curator's lines are short (about
  15 characters a second, the children's subtitle rate; Netflix English style guide). Every role
  card has the same length and wording pattern, so the reveal gives nothing away (the Werewolf
  narrator rule). The first blackout is in the Foyer, after the mingle (Clocktower's first night has
  no kill; here the mingle is the grace period).

| Step | Length | What happens |
|---|---|---|
| Welcome | 5 s | The stork Curator greets everyone in the Foyer. |
| Roles | 7 s | Everyone's role card at the same moment. |
| Mingle | 20 s | Lights on, walk about, remember who is where. |
| Flicker | | Then the first blackout. |

- **"The murderer is watching you"** shows to every guest at the start of every blackout, as well
  as when the murderer is near. Everyone gets it, so it gives nothing away.
- **THE CURATOR IS A STORK** (Monster Delivery's boss stork, moustache and all, reused; not a
  skeleton, so nobody mistakes it for a guest). It walks ahead to the next room and waits inside,
  facing the door. This follows BioShock Infinite's Elizabeth, who stays a little ahead on the goal
  side (GDC 2014, gdcvault.com/play/1020831). The doorways on the way glow with a warm lamp; the
  rest stay dark. Real museum visitors walk toward a visible, lit doorway (Bitgood & Cota 1995;
  Melton 1933). The stork leaves while the lights are out and is back when they come on. Its text
  stays in the banner.
- **Knife and revolver are holstered**: the revolver on the right hip, the knife in a sheath at the
  back of the belt, the same on everyone. Everyone's knife comes out in the blackout and everyone's
  revolver comes out in the vote, so nothing tells the murderer apart. Both are proper detailed
  models now: the revolver has a fluted cylinder, hammer, trigger guard and ejector rod; the knife
  has a bone handle, brass guard and a blade with a fuller.

### Tested in Studio (2026-12-06, 5 bots)
- **Opening:** the Curator greets the guests, every role card shows at once, then the mingle.
- **Walk:** the stork walks ahead (its walk animation) to the next room, with the doorway lamps on the
  way lit. It waits inside, facing the doorway the guests come through.
- **Lighting:**
  - The Baths were near black at the old lamp level. At 0.78 they read as well as the Foyer.
  - The blackout tint is deeper, so it is still dark.
  - The murderer's outlines still show in the dark.
- **Kill:** the lights came back 4.2 s after a kill. The eye and "THE MURDERER IS WATCHING YOU" open
  every blackout.
- **Reveal:** every view turns to the bones (measured 0 degrees off).
- **Vote:**
  - The camera goes over the shoulder, and outlines show in each skeleton's bone colour.
  - The target turns red.
  - The vote counts down 3, 2, 1, then LOCKED!
  - A tie flips a coin.
- **Firing squad:** each shooter's bullet streak flies to the target.
- **Wins:** the murderer + one guest win; the quiet-rooms win; the murderer-shot win.
- **Weapons:** the revolver is holstered on the right hip and the bone-handled knife sheathed across the
  back. Knives are drawn in the blackout and revolvers in the vote, for everyone.
- **Not tested:** real players together, phones (the thumb-drag aim), a full tour through many rooms.

### Leftovers
- **Unloaded and due for deletion** (folder deletes can crash Rojo, so delete them at a Rojo restart):
  - `controllers/FirstPerson` and `ui/HeldView`, now that the game is third person.
  - The older list: CameraScreen, Spectate, Nameplates, TorchSlot, TorchShaft, services/Torch,
    ui/SceneView, ui/Shot.

## Third pass: the plan (the user's playtest notes, 2026-12-06 evening)

The user's notes: the rooms are still too dark; shooting where people stand is confusing when they
clump up; going to the next room is still disorderly ("maybe we show the minimap and people's icons
moving, then you're in the next room"); when the lights come back, the camera should show who is
dead and say their name; after a kill the murderer gets only 3 seconds ("if the timer was at 12
seconds when they kill, it should go to 3"); and a last pass over every piece of UI (placement,
text size). "Plan before you do stuff. I want quality work."

### Measured first
- **Brightness** (CIE L*, 0 = black, 100 = white, the 3D part of the screen only). The user's four
  Society of Suspects screenshots: 27, 29, 15 and 19 (their own materials are dark wood and red
  walls; the light is even, with no black corners). Ours, the Baths, the same kind of view: **3.6**.
  Four settings were tried on the same camera shots in Play; the one chosen (below) gives the Baths
  20.7, the Dino Hall 35.3 and the Cafe 17.7, inside their range.

### The changes, and why
1. **Lighting, lights on** (config/MuseumLayout): Ambient 165,155,150; OutdoorAmbient 140,140,150;
   Brightness 1; ExposureCompensation 0.5; EnvironmentDiffuseScale 0.6; EnvironmentSpecularScale
   0.4; lamps at 1.1; the haze nearly gone (density 0.03); the colour grade near neutral
   (saturation -0.05, tint 255,250,242). The blackout's tints are re-set against the brighter
   rooms, so the dark is as dark as before (measured).
2. **The kill: 3 seconds** (the user's number). The moment someone is killed, the blackout's clock
   drops to 3 on every screen (it pulses red) and the lights come back when it runs out.
3. **The body**: lights on, everyone frozen, and every camera cuts to the bones: it starts close
   and pulls back and up over the room, so you see the body and where everyone was standing when
   the lights came on (the clue). Over it: "<NAME> IS DEAD", the name in their bone colour. Like
   Among Us's "Dead body reported" splash and the werewolf narrator's morning announcement: the
   death is announced to everyone before anyone talks.
4. **The vote in a ring**: after the body shot, a quick blink and everyone stands in a ring on the
   open floor nearest the room's middle, facing in, the Curator just outside it. You turn to aim
   (no click), then 3, 2, 1, LOCKED, as before.
   - Why a ring: in a clump, people overlap on screen and the sight can't tell them apart. In a
     ring, any two neighbours are 180/n degrees apart from where you stand (12 guests: 15 degrees),
     so whoever is nearest the sight is never ambiguous. Pointing is easier the bigger and further
     apart the targets look (angular size and distance model 3D pointing best: arXiv 2505.03027).
   - Precedent: Among Us puts everyone back round the Cafeteria table after every meeting
     (among-us.fandom.com/wiki/Emergency_button); Ca$h 'n Guns has everyone round the table "aiming
     everyone" (rulebook, rulespal.com/cash-n-guns/rulebook).
   - The clue isn't lost: the body shot shows where everyone stood before the ring.
   - Placement: the ring's middle is the open floor spot nearest the room's middle where every
     place on the ring is floor, nothing solid stands in it, and nothing blocks the view across.
     About 6 studs between neighbours (radius 7 to 11.5); tighter if a room is cramped; where
     they stand only if no ring fits. Each guest takes the ring place nearest their own angle
     round the middle, so nobody swaps sides.
5. **The next room by map** (the user's idea; it replaces the walk behind the stork and the lit
   doorways). After the verdict, the museum's map opens on every screen with "NEXT STOP" and the
   room's name; a gold dotted line grows along the way through the doorways, and the Curator's
   icon leads everyone's icons (your headshot in your bone colour) along it in a queue. On arrival
   the room on the map lights up, the screen fades to black, everyone is in the new room together
   by its door, the stork in front greeting them, and the screen fades back in. About 6 seconds
   instead of 28. This is the travel-map montage (the red line across the map in Raiders of the Lost
   Ark, and 1930s serials before it: tvtropes.org/pmwiki/pmwiki.php/Main/TravelMontage): everyone
   sees where they're going without walking it. Then 10 seconds to mingle before the lights
   flicker. The stork no longer walks (its walk, the pathfinding and the doorway lamps are deleted);
   it stands and greets.
6. **The UI, one pass over all of it**, against this checklist:
   - Text: important text at least 18 px on a computer (Xbox Accessibility Guideline 101: 18 px
     minimum on a PC at 1080p), labels no smaller than 13. On a phone the HUD scales down to no
     less than 0.85, so labels stay at least 11 pt (Apple's smallest text size).
   - Contrast at least 4.5:1 for words that matter (XAG 102); every line on a dark plate.
   - Phones: nothing important in the bottom-left and bottom-right corners, where Roblox's thumbstick
     and jump button are. Buttons used often go near the jump button, others out of the way (Roblox
     Creator Docs, Adaptive design). Only what matters right now is on screen.
   - The layout: the tour bar at the top in the middle (room and what's happening | the clock |
     guests left), level with Roblox's buttons where there is room, else just under them. The
     Curator's line centred under it, sized to its words and wrapping (not a wide empty banner).
     Your role (GUEST or MURDERER, with your bone colour) top left under Roblox's buttons: the
     murderer's reminder moves out of the bottom-left thumbstick corner. Big cards fit 90 percent of
     a phone's width. The vote's count no longer covers the target's head. SIT OUT moves above the
     jump button on phones.
7. **Tidying**: whatever these changes leave unused is deleted (the stork's walk and the doorway
   lamps, the turn-to-the-bones event).

### What changed from the plan while building it
- **The ring isn't a perfect circle.** With the rooms' real shapes, a perfect circle of 6 fitted
  only 4 rooms of the 9 (the exhibits are in the way). So it's even angles round a middle, each
  guest at the clear spot nearest the ring's radius, each in sight of the middle. Even angles are
  what keeps targets apart for the aim. Measured on every room: 6 guests fit all 9 rooms; 12 guests
  fit 8 (not the Viking Hall's ship deck: there, 12 guests vote where they stand). It takes up to
  0.4 s in a crowded room, so it's worked out during the body shot, a frame at a time.
- **Places to stand are tested against real shapes** (GetPartsInPart with a guest-sized probe), not
  bounding boxes: the Foyer's decor is one room-wide mesh, and its bounding box blocked every spot.
- **The blackout goes back to the old dim look** (and the lamps to 0.78) while the lights are out,
  then the tuned tints go over it. A darker tint over the bright look blacked out the murderer's
  outlines too (seen in Play), so the tints that were tuned and checked stay as they were.
- **The lobby is untouched.** The bright look is a separate table (MuseumLayout.TourLighting) that
  goes over the night look inside the museum only. The lobby's festoon lamps had been reading the
  museum's lamp level, so the second pass's change to it (0.3 to 0.78) had brightened them by
  mistake; they have their own level now, back at 0.3.

### Tested in Studio (2026-12-06, third pass, 5 bots)
- **Lighting:** the Foyer and the Baths read bright and even with the lights on; the client was
  sampled every 0.25 s from the start of a round: the bright look is on from under a second after
  arriving. The guests' blackout is as dark as before; the murderer's white outlines show.
- **Kill:** the blackout's clock went from 16 s left to 3 s at the kill (server log: "ends in 3.0").
- **Body:** every camera cut to the bones and pulled back over the room; "FEMUR IS DEAD", Femur in
  its mint bone colour.
- **Ring:** 5 guests in the Foyer at 6.8 to 7.2 studs from the middle, 72 degrees apart, all facing
  in; the stork outside the ring; revolvers drawn. The aim camera starts looking across the ring.
- **Travel:** the map opened with NEXT STOP / ROMAN BATHS, the gold dotted line grew from the Foyer,
  the stork's face led and everyone's icons followed (YOU marked). Everyone landed in the Baths
  within 5 studs of each other, the stork 10 studs in front.
- **UI:** the tour bar sits level with Roblox's buttons, clear of them and of the corner map; the
  Curator's line is centred and wraps to two lines; the role card sits below it; the role badge
  (GUEST / MURDERER and your bone colour) is top left.
- **Errors:** none on the server or the client.
- **Not tested:** phones (the layout's phone rules are worked out but not seen on a device), real
  players together, a whole tour through every room.

## Fourth pass: the plan (the user's playtest notes, 2026-12-06 night)
The notes: 4 seconds after a kill, not 3; doors to other rooms still open as you pass them; being a
ghost doesn't work ("make a ghost model or just float above"); the role reveal should be more, like
the games that flip a card; the Curator shouldn't speak while roles are given; the big blue blocks
round the Curator's words are a lot of information; the minimap isn't used, remove it; the murderer
should keep seeing in the dark to make the kill.

### Seen first (Studio, as a ghost, before changing anything)
- Ghost flight works (WASD glides, Space rises 12 studs in 0.8 s), but: your own ghost is a big
  see-through skeleton in front of the camera; Space takes it up into the ceiling and the camera is
  squashed against it; moving rooms puts ghosts 7 studs up (by the ceiling); dying by the test
  panel left the badge on GUEST and opened the vote's aim for a ghost (the ghost flag lives on the
  player, but the screen only learnt of a death from the "killed"/"shot" messages).
- The top of the screen holds three dark plates (room + stage, clock, guests left), the Curator's
  dark plate under them with its "THE CURATOR" tag, the corner map with the room's name again and an
  "M FULL MAP" key, and the ghosts' BETS button: the room's name twice, five dark blocks.

### The changes, and why
1. **4 s after a kill** (Night.Stage.afterKill 3 -> 4).
2. **Doors stay shut for the whole tour.** Moving rooms is by map now, so nobody needs a door
   while the tour runs: every swing door stays shut and can't be walked through (a see-through stop
   in each doorway, solid only while the tour runs); no creaks. Outside the tour they work as
   before.
3. **Ghosts, rebuilt.** Among Us's ghosts are the model: see-through, they float through walls and
   see everything, and only other ghosts see them (Among Us wiki: Fix Lights, "impostors and ghosts
   are unaffected").
   - Your skeleton turns into a GHOST: pale blue, glowing, see-through, your clothes faded with it;
     your name floats over it in your bone colour; it bobs gently. Only ghosts see ghosts.
   - It FLOATS ABOVE the guests' heads at one height (no up/down keys, so phones need no extra
     buttons): you watch the room from above, through walls (the walls you're behind fade out
     instead of the camera jumping in).
   - Your own ghost is fainter on your screen, and hidden while you follow someone, so it never
     blocks the view.
   - The badge says GHOST and the vote's aim never opens the moment you're dead, however you died.
   - Moving rooms, the ghosts arrive with everyone, at their floating height.
   - Ghosts see the blackout clearly (a pale tint), as Among Us's ghosts do.
4. **The role card flips.** The screen dims; a face-down card rises into the middle and shivers;
   it flips with a snap and a sound; the face shows YOU ARE THE MURDERER (red) or YOU ARE A GUEST
   (gold), a portrait of your own skeleton, your bone colour and one line of what to do. Then the card shrinks into the role badge in the top-left corner, so you see where your role
   lives. Everyone gets theirs at once; the reveal has a fixed time (Werewolf Club's advice: a set
   window to read it, not one that ends early).
5. **The Curator is quiet while roles are given** (the "one of you is a murderer" line is cut).
6. **Less on top.** The Curator's words are plain subtitles: no plate, no tag, a dark outline to
   read over any room. The tour bar keeps its three plates (room and stage | clock | guests left)
   but in Society of Suspects' style from the user's screenshots: warm near-black, a thin brown edge,
   no blue.
7. **No minimap.** The corner map and the M full map are off (the controller isn't started). The
   travel map between rooms keeps using the same picture.
8. **The murderer sees in the dark.** In Among Us the impostor's vision is unaffected by the lights
   going out; here the murderer's screen stays lit, tinted red (so they know it's their night
   sight), with the others still outlined. The guests' dark is unchanged.

### Sounds (free, Creator Store)
- the flip: "card_flip" (3456145589, Freesound via the Creator Store)
- the murderer's reveal: Pro Sound Effects "Deep Hits Big Reverberant Booms Rumbling Tail 2"
  (9125484367, a Stings sound), cut short with a fade
- the guest's reveal: APM "Pocket Ghost - Sting 2" (9042321568)

### Added mid-way (the user's second note, same night)
"The murderer can only murder one person per night"; the body camera "zooms out to the murderer, so
it kind of tells you who it is, which is really bad"; "the bets make it look like secret society, I
gave you screenshots already"; "murder can't see in lights out, why" (item 8 above).
9. **One kill a blackout** was already the rule (`killedThisStop` in Night/init's `stab`); tested
   below.
10. **The body shot gives nobody away.** It looks straight down on the bones from above (17 studs
    easing to 10, kept under the ceiling, turning 25°), and for those 2.3 s every living skeleton,
    yours too, is hidden on every screen: only the bones are in the shot. Then your own camera comes
    back exactly where it was.
11. **Ghosts' bets look like Society of Suspects'** (the user's screenshots: a PREDICT panel with
    tabs, headshot tiles, "PAYS +5 • 1 in 5", "< FOLLOW A PLAYER >" and a PREDICT button bottom
    left). A ghost gets a PREDICT button (B on PC) that opens a panel, NEXT VICTIM | THE MURDERER,
    with a tile per guest (their headshot, a letter for bots) and what a right call pays and the
    odds; under it a follow bar: < FOLLOW A PLAYER > (Q/E on PC) steps the camera through the
    living guests and back to floating free. The panel opens by itself 2 s after you die.

## Tested in Studio (fourth pass, 2026-12-06 night, 5 bots)
- **Role card:** rises, flips to YOU ARE THE MURDERER with the skeleton's portrait, BROWN bones and
  the line; then flies into the MURDERER badge. At 80% of the screen's height it touched the top bar
  on a 16:9 screen, so it's 70% now.
- **4 s after a kill:** the clock went from 7.5 to 3.4 s left at the stab.
- **One kill a blackout:** the first stab killed Femur (6 -> 5 alive, clock to 4 s); a second stab
  on Tibia 2 s later, still in the dark, killed nobody (5 -> 5).
- **Murderer in the dark:** the room stays lit, tinted red, the others outlined.
- **Body shot:** sampled every 0.25 s: 2.3 s of the top-down shot with every living skeleton hidden
  (the bots and yours), then all shown again. Your camera used to carry on from the shot, looking
  steeply down from 13 studs up; it now comes back exactly as it was (look -0.26, 4.9 studs up, before
  and after).
- **Doors:** during the tour all 14 stops are solid; pushed at the Long Gallery door for 2 s, it never
  opened (Open 0) and stopped the skeleton 1.5 studs short. Outside the tour the stops are off.
- **Ghost:** after dying, the badge says GHOST, the ghost floats 8 studs over the floor, the PREDICT
  panel opened by itself (tiles for Femur, Patella, Radius, Tibia, Ulna; "PAYS +5 • 1 in 4"; the
  victim bet closed during mingle and saying when it opens), B closed it, E followed Femur (WATCHING
  FEMUR), Q went back to floating free. The ghost sees the blackout lit, pale blue.
- **Bugs found and fixed while testing:**
  - The ghost screen set the camera's wall-fading (DevCameraOcclusionMode) from the player's own
    script, which only the server may do: it errored every frame and stopped the rest of that
    frame's work (the ghosts' look, and the body shot's hiding). The server sets it now when someone
    becomes a ghost and puts it back when the tour ends.
  - Your own ghost sat in front of the camera while you followed someone: it's hidden then (and its
    mist off), and comes back faded when you float free.
- **Not covered:** phones (the PREDICT button sits on the left at 42% height there), and two real
  players (ghosts seeing each other's names and glow).

## Fifth pass (the user's playtest notes, 2026-12-06 late)

What they asked, and what was built:
- **Getaway after a kill: 2.5 s, not 4** ("it's too much"). `config/Night.afterKill = 2.5`.
- **No mouse pointer while pointing revolvers; tap a person on a phone.** Night/hands (client) hides
  the pointer (`MouseIconEnabled`) for the whole vote and gives it back after. On touch, a tap in the
  world aims at the nearest skeleton within 90 px (scaled) of the tap, measured on screen
  (Head/UpperTorso/Torso), and a drag frees the aim again. The hint reads TAP SOMEONE on a phone.
- **The maximum, 12 skeletons:** `Night.BotsInStudio = 11` (11 bots + the tester = `Tuning.MaxPlayers`).
  New bot name: Pelvis.
- **Bare skeletons from the start, like Among Us:** services/Outfit is no longer loaded (it stays in
  the repo, unloaded, for cosmetics later). Each skeleton keeps its own bone colour.
- **Weapons BARE, no holster or sheath** ("should be bare so skins are visible"): the revolver hangs
  on the right hip and the knife lies across the back of the belt as before, but the leather
  pieces are gone (Weapons.holster and Weapons.sheath were deleted).
- **An intro before every tour** (controllers/Night/intro, during the "welcome" stage, 14 s): black
  film bars; the Foyer from a high corner with THE MIDNIGHT TOUR in ransom letters; six showpiece
  rooms flash past with a camera-flash cut and their names (Dino Hall, Egypt, Space, Ocean Hall,
  Viking, Baths, Cafe as a spare); then the guests in the Foyer. The Curator speaks in the dialogue
  box with his live face (the boss stork's head, in a round ink frame):
  1. "Good evening, guests! Welcome to the museum's midnight tour."
  2. "Tonight the old bones step off their plinths... and you are my guests." (the reason everyone
     is a skeleton and he isn't: he runs the museum, the guests are its bones out for the night)
  3. "Stay together. And whatever you do... mind the lights."
  Each room's camera spot is picked once: a corner that is inside the room, under its ceiling, with
  a clear line to the middle (the first try put the camera inside exhibits and above roofs).
- **The UI redesigned as a CASE FILE** (their three references: a western detective game's cream
  parchment cards with ink borders and a dark name tab; MURDER MYSTERY in ransom-note letters; flat
  black-and-white icons). Research:
  - The DevForum thread they sent (devforum.roblox.com/t/unique-or-good-looking-ui/2914121): the
    UIs people call good are drawn for their genre and colours, not generic panels.
  - Creator Docs, UI and UX design (create.roblox.com/docs/production/game-design/ui-ux-design):
    one consistent set of shapes, colours and fonts; a clear order of what matters; easy reading
    before looks; colour never the only signal.
  - Creator Docs, 9-slice (create.roblox.com/docs/ui/9-slice), and the DevForum UI design guide
    (devforum.roblox.com/t/ui-design-guide/2975811): for later, when the user uploads paper
    textures, cards can become 9-sliced images without changing the layout.
  Built from plain frames (no uploads), all in controllers/Night/paper: `sheet` (cream card, ink
  outline, thin printed inner border), `board` (the dark version: the clock, the PREDICT button),
  `tab` (THE CURATOR name tab), `ransom` (every letter its own scrap, typeface and tilt, seeded by the
  word so a word always looks the same; murderous words get more red and black), `storkHead`.
  Colours: paper #EFE4CB, newsprint #C9C2B2, white #FBF7EE, ink #1C1713, blood #B3242F, mustard
  #D9A93A, faded ink #6B5E4E. Fonts: Oswald for labels, Merriweather for what people read.
  Restyled: the tour bar (room + ransom stage word | dark clock | guests left), the Curator's box
  with his face, the role badge (ransom GUEST / MURDERER / GHOST), the role card (a case file that
  flips to a crooked polaroid with tape), the vote's name tag and 3-2-1/LOCKED, "<NAME> IS DEAD",
  the travel map's NEXT STOP, the ghosts' PREDICT panel and FOLLOW bar.

### Tested in Studio (fifth pass, 11 bots)
- Intro: the Foyer shot with the title, rooms with ransom captions, the Curator box typing his lines
  with his face showing. Role card, bar, badge: as designed.
- Vote in Space: pointer hidden (MouseIconEnabled false during the vote), the cream tag "FEMUR
  (MAGENTA BONES)" over the aimed skeleton, ransom POINT!.
- Verdict: "COCCYX was innocent..." in the Curator box; 12 bare skeletons in the ring.
- Ghost: badge GHOST, the PREDICT panel and FOLLOW bar in the new look.
- Bug found and fixed: the PREDICT panel (it opens by itself when you die) covered "<NAME> IS DEAD".
  It now closes when a body is found.
- Bare weapons: each skeleton's Hands folder holds only Knife and Revolver; seen on the belt.
- Console: no errors from the tour.
- Not covered: a real phone (tap-to-aim was built but not tapped on a device), the 2.5 s getaway
  timed to the frame (only the config), the travel map's new title in a capture.

## Sixth pass (the user's playtest notes, 2026-12-06 late)

### The changes
- **Camera never behind a wall** ("the camera is like outside the wall... I'm seeing the wall
  instead of my character"). Cause: Roblox's camera only stops at parts that are solid AND
  visible. The museum's walls are a visible mesh that isn't solid over an invisible solid wall
  (62 of the 142 wall-sized parts are not solid), so it stopped at neither. Now after Roblox's
  camera each frame a 1.1-stud sphere is swept from the head to the camera through every solid
  part, seen or not, and the camera stops before the first (controllers/ThirdPerson,
  ThirdPerson.clear). The vote's aim camera uses the same check.
- **Two knife sounds**: every swing is a light whoosh ("fll whoosh5", 87236828574594, free); the
  old swing sound (102755180901852) now plays only when the knife kills (services/Night tells the
  murderer "stabHit").
- **Getaway after a kill: 3 s** (was 2.5).
- **Ransom letters that read**: the blackletter (GrenzeGotisch) and calligraphic (Fondamento) cuts
  are gone (the E was the worst). Letters fill 88-95% of their scrap (was 78-92% of a scrap
  80-100% tall). The bar's stage word is 32 px (was 26, and shrunk to fit). Its card now grows
  instead. The role badge's word is 30 px (was 24).
- **Two rooms without a murder**: the Curator says it first ("...The murderer lost their nerve!
  Guests, you win!"), and the result card follows 2.5 s later (Night.QuietWinPause). The reason
  now reads "Two rooms passed without a murder."
- **Knife and revolver worn in the lobby** ("that's what people are flexing"): services/Bodies
  arms every spawn. The survivors of a tour keep theirs, back on the belt.
- **Your murderer chance in the lobby** (services/Night/odds, controllers/RoundHud). This is
  Murder Mystery 2's kind of draw: every tour you aren't the murderer you hold more tickets,
  tickets = (tours waited + 1)^2, and the murderer's go back to one. Your percent is your tickets
  over everyone's, so it rolls: up while you wait, down when people join or others have waited
  longer. The number on the card counts to its new value. The cap: anyone who has waited 1.5 x the
  tour's size (rounded up) is drawn for sure. The guarantee cannot be shorter than the server size,
  because one murderer per tour means each player averages one tour in n. Simulated over 20,000
  tours (longest wait / usual wait, in tours):

  | draw | 6 players | 12 players |
  |---|---|---|
  | plain random | 59 / 4 | 114 / 8 |
  | (waited+1)^2, no cap | 15 / 6 | 28 / 12 |
  | (waited+1)^2, cap 1.5 n (built) | 9 / 6 | 18 / 12 |

  The count lives per server. In Studio the test bots are counted, so the card shows the real
  draw. "Buy: be the murderer next" (about 90 Robux) is for later, as the user said.
- **The Curator's words over the map**: his box is on its own layer above the map (DisplayOrder
  61). While the map is up, his line sits under it, and the map is made shorter to leave room.
- **The stork flies**: when the lights start to flicker it flaps straight up through the ceiling
  (Fly clip, 1.5 s). When the lights come back on (after a death, or a quiet room) it drops back
  onto its spot. When it is moved somewhere new behind a black screen, it just appears there.

### Tested in Studio (sixth pass, 11 bots)
- Lobby: the card read 8% at the start (1 in 12). After being the murderer it read 2%. The
  knife and revolver show on the belt in the courtyard, after a tour too.
- The stork was 22 studs up 0.9 s into the flicker and landed in place by the vote.
- Map: "Next stop: the DINO HALL!" fully clear under the map.
- The camera on arrival in the Dino Hall was inside the room. Sampling every third-person frame
  through a blackout, the map and the arrival found no solid wall between the camera and the head.
- Two quiet rooms: the Curator's line, then the tour ended 2.6 s later.
- Knife: a swing 26 studs from anyone sent no stab sound; a swing next to a bot killed it and sent
  exactly one.
- Console: no new errors.
- Not covered: listening to the two sounds by ear, a real phone, the 3 s getaway timed to the frame.

## Seventh pass (2026-12-06)

The user's notes after playing the sixth pass, and what was built:

- **Winners celebrate** (Night/finale, new): a ransom-letter banner slams down (THE GUESTS WIN! / THE MURDERER WINS!), a strip under it, 90 paper scraps fall for 4.5 s. Only the WINNERS hear the fanfare: guests get APM "1812 Overture (sting b)" (9045751375) over "Celebrate" (2789429656); the murderer gets APM "Wander Waltz (sting)" (9041915227). The Curator's line steps aside while the banner is up; the result card sits under the strip.
- **Role card back** (reveal): it "looked AI". It is now a manila case folder with a typed label (CASE No. 013 / SUBJECT: ONE OF YOU), a polaroid of the game's own skull (live 3D, arms hidden) under a paper clip, "WHO??" in marker, and SKULLDUGGERY rubber-stamped in red. The colour chip on the face says just the colour (BROWN), not "YOU ARE BROWN".
- **"THE MURDERER IS ON THE PROWL"** replaces "is watching you".
- **Revolver gunshot**: "Revolver Gunshot" 120771468205926. **All shooters fire together**: one shared moment plus up to 0.05 s spread (Config.Squad.spread); only the first 4 play the bang.
- **Stork**: rises and sinks in a breathing GOLD BEAM (Neon column + PointLight), standing in its idle, with no flying pose. 2.4 s each way; the light fades 0.7 s after.
- **Countdown**: a solid ink disc with a big white number, red on 1, then a red LOCKED stamp.
- **Side buttons** (controllers/SideMenu, new): SHOP / STYLE (top hat) / DAILY / CODES, a column of case-file cards mid-left, lobby only. PLACEHOLDERS: a press stamps SOON. (The Studio TEST tab moved low-left to clear them.)
- **Colours**: 12 simple rainbow names, no white, no magenta or lilac: Red, Orange, Yellow, Lime, Green, Cyan, Blue, Purple, Pink, Brown, Black, Gray. Labels drop "BONES".
- **Map route** follows real walkways: services/Night walkway() pathfinds each leg (door ends nudged 4 studs into the room), keeping bends only.
- **PREDICT board** (ghost): it "looked like AI". It is now a detective's suspect board: dark wood round cork, manila folder tabs, a polaroid per suspect pinned crooked (the tilt sits in a grid cell, because grid cells can't rotate), names in marker, the pick ringed in red marker, the payout on a price tag, rules on masking tape, CLOSED stamped over it when shut. The PREDICT button is a manila card with a red pin.
- **Ghosts**:
  - free flight (Space up, Ctrl/C down, between the floor and Ghost.ceiling = 60);
  - a limp floating pose (Motor6D.Transform, which the mirror copies);
  - silent: no running sounds (BoneSounds hush);
  - IN THE DARK during the blackout like guests, so a spectating ghost can't watch the kill;
  - the mirror shows ghost reflections only to ghosts.
- **Odds bug** ("100% yet not the murderer"): a test-panel DevRole persisted. DevRole is now one-shot (cleared after the draw), and the published chance honours it (Murderer 100% for that player and 0% for others; Innocent is out of the draw).
- **Lobby music**: "Mystery Crime Scene Creepy Horror Suspense" (129035818054365), 0.45.
- Gotcha: a UIScale on a GuiObject scales its Position offset too. Hud's "keep the card under X" maths now divides by the card's scale (it sat ~40% too high before).

Verified in Studio with 12 (11 bots):
- the lobby (music, side column, chance card);
- the card back;
- ghost silence, pose and darkness, and the board;
- the beam's height and light over time;
- the finale layout and the winners' sounds.

Not checked visually: the volley timing, the pathfound map line and the mirror.

## Eighth pass (the user's playtest notes, 2026-12-07)

**Win screen** (Night/finale)
- Confetti covers the whole screen. It used the gui's size, which was stale on the frame the gui switched on; it now uses the camera's ViewportSize.
- The two wins look different. A guest win has bright confetti. A murderer win has 26 blood drips from the top, a blood band and dark red rims.
- The murderer's sting plays for everyone. The guests' fanfare plays for the winners only.
- **Credits** roll up under the strip after the banner, one line per person, from services/Night `finish()`:
  - the murderer and their murder count;
  - pointed at COLOUR, the murderer (and how many times);
  - named COLOUR from beyond the grave;
  - called N victims;
  - survived / made it out alive.
- The credits and the strip are CREAM SLIPS with ink words, a colour chip per name and the name in blood red. Dark plates were "unreadable".
- The result card waits for the roll (`Finale.cardDelay`).

**Verdict** (Night/verdict, new)
- After the shot, the Curator draws it out and the edges dim: "NAME WAS...". Then a stamp: green THE MURDERER! or red INNOCENT, with the edges flashing that colour.
- SILENT except the murderer-caught sting. A drum roll and an innocent sting were tried and cut the same day ("removing the aura of creepiness").

**Weapons**
- The knife comes out 0.35 s AFTER the lights go out, with a reach-back draw. It is put away before the lights come back.
- A miss sounds like a sword swing (5789211405).
- WEAPONS LIVE IN workspace.SkeletonArms, welded to the body, so the players' Highlight never outlines them and the skins show. The body's ObjectValue "Arms" points at them.
- The revolver is 1.3x and is aimed at the chest, held ready low.
- The revolver moved from the right hip to THE BACK, slanted above the knife. At 1.3x its barrel hung through the thigh (measured).

**Tour route**
- The tour goes ROUND: each next room is one of the 2 nearest unvisited (by door walk). All rooms are visited before any repeats. A new lap marks the current room as seen.
- The intro pre-streams its rooms (fresh servers showed empty shots).

**Stork and wording**
- The stork shoots up in under half a second with its beam going with him. SILENT: the instant-transmission zip was tried and cut.
- Wording: "Tonight's midnight tour: the museum" (one map of many, `Config.Tonight.place`). The case folder reads SUBJECT: THE MUSEUM TOUR.

**Coins** (Night/coins, both sides)
- Your own floating doubloons, 6 a room, 3.2 studs up, SPREAD by farthest-point picks (about 25+ studs apart).
- Walk into one for 1 doubloon; the server checks reach.

**Colours**
- White bones in the lobby; colours are dealt per tour (Bodies.deal).
- Black is replaced by Teal #0E8088.

**Dressing room** (controllers + services/Wardrobe, config/Cosmetics, util/CosmeticModels)
- A glowing gold pad at the lobby mirror. Its rings are inlaid segments, not stacked discs, so nothing flickers.
- Step on it: you turn to face the courtyard, the camera frames you from the front, and a manila panel opens with HATS / PETS / KNIVES / REVOLVERS.
- Everything is bought once with doubloons, and one of each kind is free. Pets show in the lobby only.

**Lobby and menus**
- Side menu in Society of Suspects' order: purse, SHOP, REWARDS, ITEMS, INVITE, RECORDS, AFK.
- The side menu waits for the tour's screens to clear (a local "TourShown" flag).
- Lobby wind wisps.

**The eye**
- An almond with pointed corners, drawn as one-pixel columns.
- A cat's slit pupil pointed top and bottom; a narrow oval "looked like a text cursor".
- Forked red veins from both corners, drawn above the white.

**Verified in Studio** (12 with 11 bots)
- the eye;
- the verdict stamp;
- both finales and the credits timing (banner 0.1 s, roll 2.3 to 5.0 s);
- coins dealt, spread and paying;
- colours with Teal;
- the weapons outside the body;
- the pad, the panel, buy/equip/short, the hat on the skull, the pet;
- the wisps;
- the intro strip;
- the gun on the back while walking;
- the route picker over 3 simulated 12-stop tours.

**Not verified**
- the knife-draw timing by eye;
- fresh-server intro streaming (Studio can't make a fresh server);
- buying with real doubloons (the Studio profile had 0).

## Tenth pass (the user's playtest notes, 2026-12-07)

**Why the UI "looked AI", and the rules now (controllers/Night/gallery)**
- *Fuzzy:* tilted words. Roblox draws a rotated GuiObject's text without smoothing. Measured in Studio: a UIScale of 1.25 or 0.8 left text sharp, a 2-degree tilt blurred it. Every folder, card, title, ransom letter, slip and stamp was tilted. **Rule: nothing that holds words is ever rotated.** A coin or a card may spin while it moves, then it settles square.
- *One template for everything:* every box was the same cream card, black outline and hairline inner border. **Rule:** no outlines; parts are told apart by fill (night panel, darker wells, brass for what you press) and by size.
- *A gimmick on every title:* ransom letters were the headline of every panel. **Rule:** ransom letters only at the big moments (the role card, the intro title, the winners' banner); panels use one heavy serif (Merriweather Heavy), left-aligned like a museum plaque. Labels are Oswald and sentences Merriweather.
- *Nothing to look at:* skins were coloured dots. **Rule:** every item is shown as itself (a live 3D picture, Wardrobe/picture), lit in a display case tinted by its rarity (Wardrobe/card).
- **Palette ("the museum after dark"):** night #17120F / #221B17 / #2E2520, rule #3D322B, brass #C9A24A (hi #E9CB7E, lo #8A6A25), bone #EFE4CB (dim #A3957F), blood #B3242F (hi #D6404B), green #2E9E4E (hi #45BF66).
- **Buttons:** a button's words sit on their own child label. A UIGradient tints its object's own text, so red-on-red and green-on-green buttons came out unreadable.

**Panels rebuilt on the gallery kit**
- *The gift shop:* tabs TODAY'S STOCK and DOUBLOONS, a NEW STOCK IN clock, three display cases per row, a brass price button. One press asks BUY FOR (price) in red; a second press buys. OWNED is dark. Packs show a heap of coins, with R$ in green or SOON.
- *The inventory:* the same window and cases. WEAR is brass; WORN and TAKE OFF are dark with a brass ring round the card. The last case, The Gift Shop, takes you to the stall.
- *The ghosts' PREDICT:* a lineup panel. The question is in the serif, the payout sits in a brass well, and there are tabs NEXT VICTIM and THE MURDERER. Each guest is a frame lit by their bone colour; YOUR PICK is red; a red CLOSED bar covers the lineup while it is shut. The follow bar matches.
- *The result card:* a night panel with a coloured rule, a kicker (AS A GUEST / AS THE MURDERER / YOU WATCHED), then "You win." / "You lose." / "Tour over.", the murderer's name, and your doubloons. It shows for 4 s (was 8: "far too long"). A watcher who joined mid-tour is never told they won; the server sends `spectator`.
- *Leaderboards:* museum plaques: a walnut frame, a brass plate engraved in the serif, a dark board with ten striped lines. Names are in Oswald, numbers in brass; the plate has LightInfluence 1 and the lines 0.6. The old cream sheet bloomed under the lobby lights, and its round font was "too cartoony".

**Tour**
- Mingle is 8 s in every room, the foyer included (was 20 / 14 / 10). The next round starts after 16 s.
- The 3, 2, 1 lock ticks (a clock tick, deeper and louder as it counts down; LOCKED is the deepest).
- After the lock, the camera holds exactly where you aimed through the shot and the verdict.
- Bone colours appear when the role card flips (Opening.flipAt 1.55 s), not at the deal. The colour on the card's portrait copy is painted there too.
- A tie shows a gold coin toss: each face is a tied guest's colour dot and name. It turns by narrowing, not rotating, lands on the server's pick ("IT LANDS ON RED"), then is gone as the revolvers fire. It is capped at a quarter of the screen height so it never flies off a short screen.
- Murderer-win blood: an uneven band edge, then runs that flare at the root, keep their width and end in a narrow drop, with a wet highlight. The round blobs are gone.
- Coins: 9 a room, bigger (1.05), floating at 4 studs, better spread.
- Weapons: the gun on the back is raised 0.4 studs so it clears the knife, and the knife is 15 % bigger. The weapon models now live in shared/util/Weapons.

**Lobby**
- The museum moved to y 600, under the lobby at y 1000, so its white walls can't be seen from the courtyard. FallGuard triggers only below ~480.
- Trees: about 1,600 in three rings out to 1,300 studs, larger further out, with no hole where the museum was.
- The shop pad is bigger (radius 6). On the inventory pad you turn smoothly to face the camera whenever you stand still.

**Verified in Studio (12 players with 11 bots)**
- the shop (both tabs) and the inventory panels;
- the turning on the inventory pad;
- the plaque boards up close;
- the result card as a guest and as a watcher;
- the coin toss after the size fix;
- the PREDICT lineup;
- the camera hold through the shot and verdict;
- the 1 and LOCKED ticks;
- untilted HUD and intro;
- a clean console.

**Not verified**
- the 3 and 2 ticks (they fell before the listener started);
- the forest's frame cost on a real device;
- a real (not forced) tie;
- the blood by eye at full size;
- the leaderboards at night from across the courtyard.

## Eleventh pass (the user's playtest notes, 2026-12-07)

**Death cam (NAME IS DEAD)**
- The shot is wide now, so whoever stood near the body is caught in it. The camera sits 23 to 28 studs up and keeps the body in the middle. The FOV widens until everyone within 15 studs is in frame (capped at 110), then goes back after the shot.
- The living are no longer hidden during it.
- Being killed or shot fades your screen to black, then lifts it ("TourDeath": its own ScreenGui with ScreenInsets None). The look is the only idea taken from the imported Doors kit.

**Ghosts**
- A late joiner who is only watching is dealt no role card (it used to say GUEST). They keep the WATCHING badge.
- A watcher gets no aim selector in the vote.
- The PREDICT lineup shows each guest's own skull in their bone colour (a ViewportFrame with a still copy of the skull parts), not their Roblox avatar.
- Ghosts see the eye and THE MURDERER IS HUNTING through the blackout, without the heartbeat and red edges.
- The PREDICT panel no longer opens over the body shot; it waits until that stage is over.

**The tie**
- The coin toss animation is gone ("the coinflip anim looks bad just say it"). The Curator says "A tie between Red and Blue! I flip a coin...", then "...it lands on Red!" (config Night.Squad.coin).

**Result card**
- An overview of what you earned, one row per line: doubloons picked up, on the tour, the win, last guest standing, called victims, named the murderer. The total sits under it.
- It no longer sits over the finale strip. AbsolutePosition is measured below the top bar, so the placement adds the inset back, and the card's own UIScale does not move its position.

**Pads**
- Both pads are half circles that open out of the shop counter and the dressing alcove (Wardrobe/pad: 24 wedge slices, arc rings, a gold strip along the straight edge). They are bigger too: shop radius 7.4, inventory 5.6. The side menu's go-to puts you 0.45 of the radius out from the straight edge.
- On the inventory pad you see only yourself. Anyone within radius + 6 studs, with their weapons and pets, is hidden on your screen, then shown again when you step off.

**Pets and shop**
- Pets can wear hats. A hat card in the inventory has an ON PET chip once a pet is out, and it reads PET WEARS when the pet has it on. The hat sits on each pet's head (CosmeticModels.petHat) and is saved as Cosmetics.PetHat.
- The gift shop is split into sections by kind (HATS, PETS, KNIVES, REVOLVERS), each with a header and a brass rule. Packs are in a section of their own.

**Rewards and missions** (config/Rewards, services/Rewards, controllers/Rewards)
- DAILY REWARDS: claim once per UTC day. Days in a row walk a 7-day week, and a missed day starts it over.
  - Day 1 is the Mini Skull pet (the user's "sculpet"), free for everyone.
  - Days 2 to 6 are 40, 60, 80, 100 and 150 doubloons.
  - Day 7 is a reward-only skin: Knife "Midnight", then Revolver "Boneyard".
  - Once you own the item, its day pays doubloons instead (50 for day 1, 300 for day 7).
- RECORDS are missions: each record has four steps, and each step pays doubloons once you claim it. Reward pay never counts toward the Earned record.
- Both are one gallery window with DAILY REWARDS and RECORDS tabs, opened from the side menu. A red dot shows when something is waiting.

**Leaderboards**
- A gilt border, a bone crest (a skull on crossed bones), and a brass picture lamp.
- Medals for 1st to 3rd, with the 1st row in a gold wash.
- A footer reading EVERY SERVER · THE TOP TEN.

**Server**
- Max players is 10 (Tuning.MaxPlayers, with 9 bots in Studio). The live cap is the Server Size setting on the Creator Hub.

**The imported Doors GUI kit** (still in Workspace, not wired in)
- Scanned: no backdoors.
- Its Death screen's Leave teleports to place 6516141723, and Revive prompts product 1307120515. Neither belongs to this game, so neither is used.
- Its two sounds (11241623726 and 11241622611) fail with permission errors.
- Only the idea of the death fade was taken, rebuilt in our look.

**Verified in Studio (10 players with 9 bots)**
- the skull lineup;
- the ghost's eye and HUNTING;
- the wide death cam;
- a watcher's missing role card and aim selector;
- the result card's rows and placement after a restart;
- the shop's sections on the half pad;
- the inventory half pad;
- the Mini Skull claimed on day 1 and worn wearing the Top Hat (ON PET, then PET WEARS);
- the RECORDS tab with two CLAIM steps waiting;
- the red dots;
- the leaderboards.

**Not verified**
- hiding others on the inventory pad with a real second player standing there (every bot was on the tour);
- a real tie's spoken coin;
- a day-7 claim.
- The Studio claim wrote to the test account's real profile.

## Twelfth pass (the user's playtest notes, 2026-12-07)

**No late lighting** ("Just have it be dark. Don't add that delayed lighting")
- The warm flood that came in a few seconds after arriving was Roblox switching on the room lamps' PointLights and SurfaceLights late. Turning the lobby's lights off and on in Play reproduced screenshot 1 and then screenshot 2 exactly.
- Every lamp light in the lobby and museum is gone:
  - Museum.dress builds only the "Glow" shades and halos;
  - the festoon and lantern lights are gone, and so is the lantern flicker;
  - the leaderboard lamp's SpotLight is gone;
  - the MuseumLayout lamp levels are gone;
  - the blackout no longer dims lamps.
- The Lighting looks themselves stay: DayBright in the lobby, TourLighting in the museum.
- A side effect: FPS went up from about 25 to 36-51 in the lobby.

**Connected rooms.** Egypt's and Dino Hall's upper-floor openings (MuseumLayout Openings with `tourField = true`) get a pale blue ForceField wall (Doors: TourField1/2). It is solid while the doorway stops are up on a tour and gone otherwise.

**Ghost pet.** Once you are a ghost your pet is rebuilt ghostly: pale #BFE8FF Neon with no textures, and it fades with your own ghost transparency. Your hat on the pet turns ghostly too. It copies your ghost's own visibility, so whoever can't see your ghost can't see the pet.

**Pads** (Wardrobe/pad, after the Jungle Juice square pads, made half-round)
- A dark base, a coloured top (inventory blue #2D5FA8, shop red #B3242F), and white corner marks: L bars at the straight edge and an arc bracket.
- A cream badge with the icon: the doubloon for the shop, the top hat for the inventory.
- A low force field around the arc: four bands of chord-to-chord beams, 2.8 tall, with no gaps, fading upward.
  - Fixed: the Attachment must be parented before WorldCFrame is set, or the offset is applied twice and the beams streak across the courtyard.
- No label cards. Floating letters instead: GIFT SHOP above the stall, INVENTORY above the alcove (Pad.letters).
- On the inventory pad you are pivoted to the pad's spot, facing the camera, and the camera comes closer (5.8 studs).

**UI** (Wardrobe/locker, used by both panels): one dark window, not bright, in the style of the user's references.
- A title with a round red X.
- A tab pill: HATS, PETS, KNIVES, REVOLVERS, plus DOUBLOONS in the shop.
- A slot grid with a rarity strip.
- A "picked" column with a big picture, the rarity, the name, a line of text and one action.
- In the shop: BUY (price), then BUY FOR (price) to confirm, with the stock timer in the footer.
- In the inventory: owned items only, with WEAR, TAKE OFF, WEARING, and PUT ON YOUR PET for hats.

**Auto-equip.** A bought or won item is worn at once (Wardrobe.give now equips; buying already did). The message says so: "...is yours and equipped. Take it off in your Inventory."

**Leaderboards.** The bone crest is gone, along with the lamp's light. The lamp arms stay.

**Pricing research.** See research/monetization_pricing.md section 6 (Managed Pricing). The doubloon pack prices are hard-coded and should be read at runtime once the products exist.

**Verified in Studio (Play, 9 bots)**
- the shop pad's banded field, doubloon badge and GIFT SHOP letters;
- the new shop panel with its DOUBLOONS tab and stock timer;
- the inventory pad: centred, facing the camera, zoomed, with the new panel;
- the day 1 claim putting the Mini Skull out at once;
- the ghost pet, pale and see-through;
- the Egypt stair doorway's force field up on a tour;
- the foyer and Egypt staying evenly dark with no late flood;
- the leaderboards without the crest.

**Not verified**
- a real Robux pack purchase (the products don't exist);
- the force field with the doorway stops down mid-tour;
- the pads on a phone.

## Thirteenth pass (2026-12-07)

**Signs** (Wardrobe/pad `Pad.sign`, LobbyLayout `DressingPad.sign` / `ShopPad.sign`): readable from across the courtyard. Far off a sign is big and high; as your camera comes within about 16-34 studs of its pad it eases down and shrinks (smoothstep on distance). "When I move in, it can be closer."
- SHOP (was GIFT SHOP): floating letters only, over the stall's roof from afar, settling on the awning's top up close. It never sits over the stall's own SHOP board, because two SHOPs stacked were a muddle.
- INVENTORY: big floating letters on a velvet board with a gilt edge. The letters stand 0.5 studs in front and overhang the board's top and bottom ("a signboard, but the text on top of it floats").

**Pads** (Wardrobe/pad): they glow to draw you in.
- A Neon top in the pad's colour, pulsing slowly (about 3 s a beat).
- The ring of field round the arc glows the same colour (LightEmission 1) and firms up with the pulse.
- Motes of that colour rise off the pad.
- The badge (doubloon or top hat) and the white corner lines are gone. Still no light sources (they pop in late).

**Museum darker** (MuseumLayout.TourLighting/Effects): a step toward the lobby's eerie look.

| Setting | Before | Now |
| --- | --- | --- |
| Brightness | 1 | 0.8 |
| Ambient | 165,155,150 | 140,132,136 |
| Exposure | 0.5 | 0.3 |
| Haze | 0.03 | 0.12 |
| Grade | warm, almost neutral | cooler |

Compared in Play on one Viking Hall camera. A darker try (0.6, 118,112,118, exposure 0.2, haze 0.2) left the floor near black ("not like I'm blind").

**Vote ring in the Viking Hall** (services/Night ringLayout): the hall is mostly its longhouse deck, 6 studs up. The ring finder only took ground-floor places, so no ring fitted and the vote was "where they stand": a line down the aisle. Now it tries the ground floor first, then any other floor the room is mostly made of (a down-ray grid, at least 6 samples). Tested with the new Studio-only admin `Net.fire("NightAdmin", "ringHere", n)`, which marks the ring's places for 20 s: 8 places round the hearth on the deck.

**Stuck jumping in the Ocean Hall** (services/Museum): the wading floor added for the Roman Baths pool (1.8 studs under any "_Water" part) was also made for the Ocean Hall's tank water. That water is one thin sheet spanning every tank, so the result was an invisible slab across the whole hall, 7.7 studs over the walkway, which wedged a jumping player in the jump pose. A wading floor is now made only for a pool whose surface is at most 4.5 studs over the solid floor beneath it. Checked: only Baths.WadeFloor remains.

**Pets** (controllers/Wardrobe):
- Your own pet always shows: in the dark, while you're invisible, as the murderer.
- Others' pets: in a blackout only the murderer sees them; an invisible owner's pet is hidden from others (it would give them away); a ghost's pet is seen by ghosts.
- A pet is put straight where its owner is put whenever the owner moves faster than a run (the vote ring, a pin jump, a door teleport). Before, only moves of 25+ studs snapped, and the ring's shorter moves let it fly over from where you'd been. Checked: 3.5 studs off right after a 12-stud teleport.
- The lobby's pets no longer vanish during a museum blackout.

**Tour events only for those on the tour** (controllers/Night init): every NightEvent (vote counts, the body, blinks, screams, travel) went to every screen, so someone in the lobby saw vote-count bubbles under them, through the floor (the museum is under the lobby). They now reach only a screen with a role: a guest, a ghost or a watcher.

**Welcome back** (services/Rewards, Rewards/welcome; config Rewards.WelcomeBack):
- Back after 7+ days since you were last in (Rewards.Seen, saved on join and once a minute), a gift of 200 doubloons waits (Rewards.Back) until you claim it with "Rewards", "back".
- In the lobby, a gallery window over a dimmed screen says "Welcome back, NAME!" and shows the gift in a lit case, with one CLAIM.
- Studio starts every Play as a brand-new player, so the real trigger can't fire there. The window was checked by setting the WelcomeBack attribute.

**Currency on top** (SideMenu, RoundHud): your doubloons (coin, count, green +) sit top centre, level with Roblox's buttons, like the Rivals-style reference. In the lobby the tour status pill and WATCH go under them; on the tour (side menu hidden) the pill keeps the top bar.

**Shop and inventory laid out like MM2's** (Wardrobe/locker rewritten; Shop, Wardrobe): MM2's layout in our dark gallery colours.
- Header: a square X top left, the name beside it, doubloons top right in the shop.
- Category tiles: each with its thing (the item itself, live) popping out over its top, and its name on a darkened colour of its own (TODAY green, HATS red, PETS purple, KNIVES blue, REVOLVERS orange, DOUBLOONS gold). Shop: in a row, TODAY being all of the day's stock and there being no mystery boxes. Inventory: down the left.
- Item cards: the thing in a case lit by its rarity, the price with a doubloon on the case (shop), the name on a bar of its rarity's colour, OWNED/ON chips.
- A card pressed opens an item view (MM2's) over a dim: big, rarity, name, line, and BUY (press twice), R$ for packs, or WEAR / TAKE OFF / PUT ON YOUR PET.
- The inventory has MM2's equipped column, WEARING, down the right: one card per kind, which you press to open it.
- These ScreenGuis are ZIndexBehavior Sibling. Instance.new gives Global here, which drew the item view's dim over its own card.

**Verified in Studio (Play):**
- the glowing pads, the signs far and near, and the top-centre purse;
- the shop window and its item view, the inventory window, and the welcome window;
- the darker Viking Hall, and the Viking ring (8);
- Ocean's slab gone;
- the pet snapping on a 12-stud teleport.

**Not verified:**
- a full tour vote landing in the Viking Hall with real players;
- the murderer's own pet in a blackout and while invisible (the rule was read, not played);
- clicking through BUY and WEAR in the new windows (no clicks from the background: the item view was drawn from a scratch copy);
- a phone layout of the new windows.

## Fourteenth pass (2026-12-07)

The user: "the blood when murderer wins is so bad remove it, Move the coins back to where they used to be. I don't understand why my inventory and shop menu look cheap compared to the ones you're referencing from Madam Mystery... Please do the work and let me know. and then the cool texts we use for the guests win etc can we use in the inventory and shop as well, then instead of murder is huning have it say watch your back, even the you win prompt so shit looks ai".

**No blood** (Night/finale): the drips, the band, the lobes and the dark red rim are gone. A murderer's win is now the red-and-black ransom banner, the strip, the credits and the waltz for everyone. The guests keep their confetti.

**Doubloons back** (SideMenu, RoundHud): the purse is the top of the side-menu column again, and the tour's status pill is back in the top bar, level with Roblox's buttons.

**WATCH YOUR BACK** (Night/watched): replaces THE MURDERER IS HUNTING under the eye in a blackout.

**Why the shop and inventory looked cheap next to MM2's, and the fix** (Wardrobe/locker; the header of that file keeps this list):

| What made it cheap | Now |
|---|---|
| Flat: no outlines, shadows or highlights (the tenth pass took outlines out of the gallery kit) | Every tile and card has a dark edge, a hard shadow under it, and a shine across its top half. The window has a brass frame with a fine rim inside it and a deeper shadow. |
| Tiny words: labels at 11-16 px in a 780 px window, thin, with no outline | 17-19 px bold condensed capitals, each with a black outline. |
| No colour: near-black cards in a near-black window, with the rarity only a faint glow | Each card is filled with its rarity's colour, deepened rather than MM2's bright. A halo of it sits behind the item and a rim of it inside the edge. |
| A plain serif "Shop" | The ransom letters (see below). |
| Nothing reacted to the pointer | Tiles and cards grow a little under the pointer. The open category is ringed in brass and stands bigger, and the others are a shade dimmer. |

Also: the price sits top left on a dark pill with a doubloon, the name sits on a dark band along the foot, the item view has a rarity chip and its item big on its colour, and its buttons get the dark edge.

**Ransom letters in the shop and inventory**: the window's name (SHOP, INVENTORY), the item view's item name, and the WEARING heading. This overrides the tenth pass's rule of "ransom letters only at the big moments", because the user asked for it. Ransom words there shrink to fit their row, with a 6% margin.

**The result card** (Night/hud showCard; it was a dark gallery panel with a plain serif "You win.", which the user called "AI"): the title is in ransom letters, standing on its own (YOU WIN!, YOU LOSE, TOUR OVER, MURDERED!, SHOT!), with red and black scraps for a loss or a death. Under it is a typed slip torn off a roll:
- cream paper with a hard shadow and a jagged torn foot;
- a tab on its top edge saying who you were, green for a win, red for a loss, ink for watching;
- the murderer's line in the typewriter face (SpecialElite);
- the earnings as typed receipt lines;
- a double rule, then DOUBLOONS with a coin and a big green +N.

The ghost cards (MURDERED!, SHOT!) use the same slip. The slip's height follows its words in code: sized by AutomaticSize, it grew over its own torn foot.

**Tooling note:** `sed -i` inside `src` makes a temp file that crashes Rojo 7.7 (it canonicalizes a path that is already gone), and Studio's Rojo plugin then stays disconnected. Edit files with the editor tools, not `sed -i`. To get a change into Studio meanwhile, use the Studio MCP's multi_edit on the script. HttpService to localhost is blocked for the assistant.

**Verified in Studio (Play):**
- no blood on a murderer's win (a real tour, ended from the test panel);
- the YOU WIN! and YOU LOSE slips, with the torn foot (held on screen for the capture);
- WATCH YOUR BACK as the blackout label's text;
- the purse at the top of the side menu and the pill in the top bar;
- the new shop window, the item view (a scratch copy) and the inventory with WEARING;
- no new console errors.

**Not verified:**
- WATCH YOUR BACK seen on screen: the blackout ended within a second when a kill cut it short;
- hovering and pressing the cards (no clicks from the background);
- a phone layout.

## Fifteenth pass (2026-12-07)

The user sent screenshots of Murder Mystery 2's shop front, category grid and inventory beside ours. The asks: every window should look like the result slip ("I really like that one... do it for all the rest of these as well"); use MM2's structure; feature the bestselling doubloon packs on TODAY, and lay listings out like Rivals, Fortnite and Valorant do rather than in one straight line; make the side menu bigger and lower; give the currency a shine, on the map coins too; and replace the blood on a murderer's win.

**Every window is the result slip** (Night/paper `Paper.window`): the cream paper is graded a shade darker at its foot, with a hard shadow under it, a fine printed line inside its edge and a jagged torn foot. The window's name runs across its top edge in ransom letters, and an ink square closes it. This covers the shop, the inventory, Daily Rewards, Records and Welcome Back.

**MM2's structure, on paper** (Wardrobe/locker):
- Categories are tabs: coloured ink-edged blocks with an icon and a word. They sit in a row across the shop and in a column down the inventory's left. The open tab lifts and the others wash pale.
  - TODAY: green.
  - HATS: red.
  - PETS: purple.
  - KNIVES: blue.
  - REVOLVERS: orange.
  - DOUBLOONS: gold.
- Listings are dark photographs, not tabs. The item sits on a dark ground with a band in its rarity's colour along the foot, its name on the band and the price above it. Chips are kept for ON and TODAY. Ribbons appear on big cards only. A category and a listing now differ in size, shape and colour, which was the user's complaint.
- Sections have a ransom-free ink heading with a rule (BESTSELLERS, TODAY'S STOCK).

**Bento, not a straight line** (`Locker.bento`):
- One or two listings fill the page's height.
- Three or more: the first is featured at 2x2 and the rest pack beside it and then in rows.
- This holds for every kind, knives and revolvers included.

**TODAY:**
1. BESTSELLERS comes first. Chest (MOST POPULAR) and Hoard are stacked on the left, with the Vault (BEST VALUE) as a tall banner on the right.
2. TODAY'S STOCK follows in a bento.

The DOUBLOONS tab puts the Vault big on the left with the other three stacked beside it. Each pack's picture is a heap of coins sized by its value (Pouch 3, Chest 5, Hoard 7, Vault 10).

**Item view:** a slip with a tab in the rarity's colour, the photograph, the name in ransom letters, a typed line and ink-edged buttons. Its shadow must be a sibling behind it: under Sibling ZIndex a child shadow draws over its parent, and the whole slip looked dimmed.

**The purse shines** (`Paper.purse`, in the side menu and every window): a gold bar lit from above, with an ink edge and a gloss. A big doubloon sits over its left end and the count is in white with an ink outline. A green + opens the shop's DOUBLOONS tab. Every 3.6 s a glint runs along the bar and a star winks on the coin. Counts use comma grouping.

**Map coins shine** (Night/coins): every few seconds each coin brightens (VertexColor up to 1.7x) and a four-ray star winks beside it, each coin on its own phase.

**Side menu:** buttons 74 → 90 px. The column is centred a little below the middle of the screen and scales with the screen's height (0.55-1).

**A murderer's win is red, not bloody:** the title's ransom scraps are reds, the strip turns blood-red with white letters, and confetti falls in reds (it used to fall only for an innocent win). If the user uploads the image they mentioned, it goes in place of the strip.

**Rewards and Welcome Back on paper:**
- Daily: seven listing tiles. Coin days use the DOUBLOONS band, today's is green, and CLAIM is a green ink-edged button.
- Records: white slips with a progress bar and ink pips. A record turns green when it is reached.
- Welcome Back: a ransom WELCOME BACK! (shrunk to fit), a typed line, and the gift as a coin-heap listing with a green CLAIM.

**Verified in Studio (Play, clicking the windows' buttons from the background via the Studio MCP):**
- the murderer's red win, from a real tour ended from the test panel;
- the shop's TODAY, HATS, DOUBLOONS and item view;
- the inventory, with its tabs, the ON chip and WEARING;
- Daily Rewards, Records and Welcome Back;
- the bigger side menu with its shining purse;
- no new console errors.

**Not verified:**
- the map coins' shine seen on screen;
- a phone layout;
- buying something.

## Sixteenth pass (2026-12-08)

This pass came from the user's long voice note after a playtest. Pricing, rotation, daily rewards, invites and room gimmicks were researched online (sources at the end). Fan wikis supply most of the other-game numbers, so treat those as approximate.

**Inventory pad hysteresis** (Wardrobe/pad `Pad.still`): once you are on a pad, its whole spot counts. That is a wider half circle reaching back to the wall, so overshooting a step no longer shuts the window.

**Tiers are MM2's** (config/Cosmetics `Rarities`), at the user's word, in MM2's colours: COMMON grey, UNCOMMON blue, RARE green, LEGENDARY red, GODLY pink. MM2's ANCIENT is kept back for Robux-only limited skins. The research preferred the cross-game convention (green below blue, gold Legendary), but the user named MM2.

**Prices** (a tour pays about 60 doubloons, about 12 tours an hour):

| Tier | Doubloons | Tours | Time |
|---|---|---|---|
| Common | 250 | ~4 | ~20 min |
| Uncommon | 600 | ~10 | ~50 min |
| Rare | 1,200 | ~20 | ~1.7 h |
| Legendary | 2,500 | ~40 | ~3.5 h |
| Godly | 5,000 | ~80 | about a week at an hour a day, with missions and dailies |

The old 120-900 bought the whole shop in a few days. Roblox's economy guide says to plan sinks before sources.

**Doubloon packs** get more per Robux the bigger they are:

| Pack | Doubloons | Robux | Doubloons per R$ |
|---|---|---|---|
| Pouch | 400 | 49 | 8.2 |
| Chest | 900 | 99 | 9.1 |
| Hoard | 2,000 | 199 | 10.1 |
| Vault | 5,000 | 449 | 11.1 |
| Treasury | 12,000 | 999 | 12.0 |

A Vault is about a Godly, roughly $5. The products are not made yet (product 0 = SOON).

**The shop restocks in two parts** (Cosmetics `Shop`, services/Shop):
- TODAY'S STOCK: one of each kind, new at midnight UTC.
- THIS HOUR: two more of any kind, new on the hour.

Both are picked from the day's and the hour's numbers, so every server shows the same stock with no messaging. The research found that Fortnite, Valorant and Rivals rotate cosmetics daily and Blox Fruits every 4 h; 5-minute stocks are for things you use up. A purely hourly shop would cheapen "gone tomorrow".

**Shop layout:**
- DOUBLOONS sits straight after TODAY, before the kinds.
- A scroll groove runs the page's height, the page's foot fades, and an ink tag reading SCROLL FOR MORE with a bobbing arrow shows until you reach the bottom.
- The window titles' ransom scraps use the tab colours, so they are brighter.

**Daily rewards, something to wear every day** (config/Rewards):
- Day 1: a pet (MiniSkull).
- Day 2: a knife (Gravestone).
- Day 3: a hat (Candle).
- Day 4: a revolver (Boneyard).
- Day 5: a knife (Lantern).
- Day 6: 500 doubloons.
- Day 7: the week's best, a LEGENDARY knife (Midnight).

Every reward item is never sold. One you already own becomes doubloons. The day's reward unlocks after your first tour of the visit, and its window opens by itself back in the lobby. A missed day keeps your place, up to 3 days away (`Grace`); after that the week starts over. Research found that a reset after one miss reads as a punishment.

**Crew bonus for invites** (Night/crew, config/Night `Crew`): Roblox's Friend Referral System gives `GetJoinData().ReferredByPlayerId`.
- When a friend joins through your invite, you BOTH get x2 doubloons and x2 murderer chance for your next 3 tours.
- The inviter also gets 300 doubloons per new friend, at most 25 friends counted.
- An inviter who is offline is paid on their next join (DataStore "CrewOwed").
- Each invitee is counted once (`Crew.Counted`).

Roblox's rules reward a join, never the act of inviting (the Rules of Conduct count repetitive messaging as spam), so pressing INVITE pays nothing. The INVITE button carries a green x2 badge, and the prompt says what the bonus is. The odds card shows FRIEND BONUS x2 · N TOURS, and a thank-you slip appears when your gift lands. MM2's known problem with teaming friends is not handled yet (one of them could be the murderer).

**The Detective, the first room gimmick** (config/Night `Detective`):
- At the third standoff with at least 4 alive, a trust vote comes before the vote. Everyone points the revolver at who they trust for 9 s, the most-pointed becomes DETECTIVE, and ties go to a random guest.
- A paper card announces the rule (NEW RULE IN THIS ROOM), then who the Detective is. The Detective gets a gold outline.
- In that room's vote only the Detective's point counts. Everyone else sees "DETECTIVE NAME DECIDES".

The murderer can win the election, which is the point. The design follows Werewolf's elected Sheriff and MM2's Sheriff. One rule change per room, announced loudly: Nintendo's introduce-develop-twist, and Thue (CHI PLAY 2021) found players expect rules to change less often than the state. The test panel's NEXT VOTE: DETECTIVE sets it up.

**Other room gimmicks, proposed and not built:**

| Gimmick | Room | Rule | When |
|---|---|---|---|
| Rattle Bones | Dino Hall | every step in the dark rattles, standing still is silent | stop 2+ |
| Meteor Flash | Space | one 0.4 s flash in the blackout | stop 2+ |
| Glow Bones | Ocean Hall | bones glow faintly in their colour | stop 2+ |
| Dusty Prints | Storeroom | coloured footprints for the dark's last 3 s | stop 3+ |
| Last Orders | Cafe | a 6 s vote, and your first point locks | stop 3+ |
| Wet Tiles | Baths | slippery floor, slapstick | stop 3+ |
| Loose-Lipped Parrot | Viking ship | squawks one random innocent's colour | stop 3+ |

**The vote:**
- Two more seconds.
- A left click (or a tap) locks in your choice, with a lock's clunk and LOCKED IN on the name.
- The hovered person is outlined.
- A close-up cutscene of each pick plays at the end (Bordwell: a cut to a face is read before a wide shot).

**PREDICT on paper** (Night/ghost): the ghosts' panel uses the result slip's look, with ransom WHO DIES NEXT? / WHO DID IT?, filled tabs, white tiles and a paper CLOSED cover. A right bet gets a green YOU CALLED IT! stamp slapped over the PREDICT button (`betRight`, once per tour for the murderer).

**Smaller fixes:**
- The role badge is clickable and opens its info slip.
- The guest and murderer badge has no colour.
- The eye's pupil no longer has a thin upright bar that read as a text cursor.
- The case file's cover is a photograph of the first room (`Shot`), not a skeleton.
- Pet on and off are different colours with bigger text.
- WATCH YOUR BACK stays. Alternatives offered: SHHH..., YOU'RE NOT ALONE, DON'T. MOVE.

**Eyes beyond the gate** (controllers/GateEyes, LobbyLayout.GateEyes): stand at the gate looking out and yellow eyes open in the dark one pair at a time. They blink, scale with distance so they read from far, and turn to you. Stare for 13 s and they all snap shut for 7 s. They follow Dead by Daylight's terror radius (threat grows with proximity and time) and Alien: Isolation's "the threat you glimpse".

**Skeleton run** (controllers/RunPace): R15's Animate ignores ScaleDampeningPercent. The run track's speed is now set each frame from walk speed and hip height, so feet no longer skate: 1.43x → 1.12x.

**The loading screen opens with a graveyard** (replicatedfirst/LoadingScreen), all simple parts in a ViewportFrame with nothing to download:
- a moonlit graveyard;
- three skeletons clawing up out of their graves in a spray of dirt;
- each brushes the dust off, and top hats drop and bounce onto their skulls;
- the middle one holds up a scroll that unrolls into a map reading SKULLDUGGERY;
- the map zooms to fill the screen and becomes the loading screen, with LOADING ticking at its foot.

It takes 6.6 s and runs while the waits run. The waits had been holding every join to the 20 s limit, because the lobby is wider than what streams in round the spawn: 34 of its 40 lamps arrived. The lamp step now also ends once the count stops growing for 1.5 s. A join went from 20.9 s to 12.6 s.

**Room textures:** setting Material on the room meshes makes no visible difference under the flat painted look. Brick and stone detail has to be painted into the rooms' texture maps in Blender: TombTunnel and Storeroom "Blocks"; Egypt, Foyer, Baths and Viking "Walls"; Viking_Stone. The user imports them.

**Verified in Studio:**
- the role badge slip;
- vote close-ups and click-to-lock;
- the trust vote, card, announcement and Detective-only vote;
- the gate eyes;
- the run speed;
- the loading opening, recorded frame by frame;
- the 12.6 s join;
- PREDICT on paper.

**Not verified:**
- the YOU CALLED IT stamp, which needs a right bet;
- the case-file photo;
- the Detective's gold outline (code added after the test);
- the Crew referral flow, which needs a real invite join on a published place;
- a phone layout.

**Sources:**
- Roblox: https://create.roblox.com/docs/production/promotion/referral-system ; https://create.roblox.com/docs/production/promotion/invite-prompts ; https://devforum.roblox.com/t/announcing-the-new-friend-referral-system-for-your-experiences/3623795 ; https://create.roblox.com/docs/production/game-design/balance-virtual-economies ; https://create.roblox.com/docs/en-us/production/monetization/price-optimization ; https://en.help.roblox.com/hc/en-us/articles/203313410-Roblox-Rules-of-Conduct
- Tiers and prices: https://rblxguide.com/games/murder-mystery-2/updates/mm2-rarity-guide ; https://rblxguide.com/games/murder-mystery-2/updates/mm2-boxes-guide ; https://timesaver.gg/blog/how-to-get-keys-in-roblox-rivals ; https://www.supercheats.com/roblox-murder-mystery-2/how-to-farm-coins ; https://bloxodes.com/wiki/survive-the-killer/crates ; https://doors-game.fandom.com/wiki/Knobs ; https://www.pcgamer.com/games/battle-royale/epic-removes-the-item-rarity-system-from-fortnite-but-some-fans-aint-happy-and-think-its-trying-to-gouge-players
- Rotation: https://www.u7buy.com/blog/rivals-shop-guide-2/ ; https://bo3.gg/valorant/articles/when-does-valorant-shop-reset
- Gimmicks and the Detective: https://innersloth.zendesk.com/hc/en-us/articles/20214220893844-How-does-Mushroom-Mixup-work ; https://among-us.fandom.com/wiki/Mushroom_Mixup ; https://murder-mystery-2.fandom.com/wiki/Sheriff ; https://rulespal.com/the-werewolves-of-millers-hollow/rulebook ; https://devforum.roblox.com/t/flicker-player-guide/205201 ; https://mariowiki.com/Mario_Party_10 ; https://mediatonicgames.com/blog/behind-the-beans-the-story-of-snowball-survival ; Thue, CHI PLAY 2021 (players' expectations of rule change)
- Vote cutscene, eyes: https://www.davidbordwell.net/blog/2011/06/09/cognitive-scientists-1-screenplay-gurus-0/print/ ; https://deadbydaylight.wiki.gg/wiki/Terror_Radius ; https://blog.playstation.com/2014/03/26/first-look-behind-the-terror-of-alien-isolation/

## Seventeenth pass (2026-12-09 / 2026-12-10): the arrival

Story frame (in progress, the round rework is not built): you are an archaeologist who died; a
treasure map lands on your grave and brings you back. Everyone plays the same expedition skeleton.

- **Opening, real skeleton** (replicatedfirst/LoadingScreen). The map falls on the one grave and
  your own skeleton (StarterCharacter, posed in a ViewportFrame WorldModel) bursts out in a pith
  helmet, crouches, picks it up and unrolls it into the SKULLDUGGERY map. It didn't play before
  because the wall clock ran through the join's frame stall; the timeline now advances only once
  frames are steady.
- **The map holds at least 3.75 s** (`MAP_HOLD`) once it fills the screen with LOADING. The
  user: "it's too short. So the player should feel like it's actually loading... maybe 3.5 to 4
  seconds".
- **The run** (controllers/Arrival). Every join, a copy of your skeleton RUNS (the R15 run clip,
  22 studs/s) up the path and lane, z 2582 to 2497, then the screen cuts to black and you're
  inside. Your real body waits at the spawn, hidden again every frame: it showed through the gate
  bars as "a clone on the other side of the gate".
- **The treasure map is cut** (2026-12-10: "remove that the expedition part. I don't like it").
  MapSeen and the Rewards "map" action went with it.
- **No auto-ghost on join.** services/Rounds no longer floats a new arrival into a running tour,
  and doesn't count them for one until their screen says "Arrived" (90 s fallback). The user:
  "if there's a game, don't immediately throw me in. You have to first wait and tell me".
- **The curator's soft tutorial** (controllers/Arrival/guide). One lesson for the state as you
  arrive. Each is shown once ever (profile `Taught`, "Taught_<lesson>" attributes):
  - **on:** the spotlight on WATCH IT AS A GHOST, the note's only action.
  - **soon:** the spotlight on the countdown: you're going in.
  - **waiting:** the spotlight on WAITING FOR PLAYERS.

  The screen goes grey except a hole round the one thing to press, with a breathing gold ring.
  The note is on the end-of-tour slip's paper (Paper.window): the lesson's name in ransom
  letters, the typed line, signed "- The Curator" in marker, and the stork's live face pinned on
  its edge ("make the instructions look like our paper").
- **Sizing, researched** ("not so big that it's claustrophobic... maybe a bit of transparency"):
  - one short sentence on a 360 x 150 note, never over the target, always dismissable;
  - the grey at 50% so the game shows through, and a tap on the grey closes the note;
  - the note itself stays opaque, for legibility.
- **One decision per note** (the user: "only want to shovel the user to one decision at a time so
  that there's no like decision fatigue"). A note never offers two choices.
  - Where the lit thing is a button (WATCH IT AS A GHOST), the note has no button of its own.
  - Where it's only to be read (the countdown), GOT IT is the one action.
  - A tap on the grey closes any note quietly.

  Sources:
  - [NN/g, mobile instructional overlays](https://www.nngroup.com/articles/mobile-instructional-overlay/)
  - [Chameleon, coach marks](https://chameleon.io/patterns/coachmarks)
  - [Productboard, coach marks](https://design.productboard.com/latest/foundations/content/content-patterns/coachmarks-3ohOXqoO-3ohOXqoO)
  - [GameDev.net, game UX best practices](https://gamedev.net/tutorials/game-design/ux-for-games/game-design-user-experience-best-practices-ultimate-guide-r5204)
- **Pay per tour cut** (config/Night.Pay): played 5, survivor 15, innocents win 25, murderer wins
  40. Taking part plus surviving is about 20 to 30, not 50.
- **Gate eyes.**
  - 50% per visit to the gate, three pairs round tree trunks on alternate sides, plus one pair
    on the path.
  - Shown at true size, 45 to 130 studs out, within 40 degrees of straight out of the gate. At
    178 studs a pair was a 3 px speck.
- **Inventory pad:** its area ends at its edge.
- **One window at a time** (ui/Windows): shop, inventory, rewards/records and the guide close
  each other, and the daily rewards wait till nothing is open.

### Seventeenth pass, second round (2026-12-10)

- **Arrival run.**
  - The lobby's buttons are hidden for the whole run ("we should hide the lobby buttons until
    we're inside for sure"). Every ScreenGui is off except the loading screen and the run's black,
    and comes back after.
  - The night look is pinned from the first frame: player attribute `LookZone` = "lobby", read by
    MuseumLighting. The path is outside the lobby's box, so it was daylight until the camera
    crossed in.
  - Your real body is hidden with its weapons (SkeletonArms), pet and far outline. That outline is
    a Highlight, which ignores transparency: the "body" seen through the gate was its black
    silhouette. Wardrobe now switches it off every frame, because OutlineLod switches it back on.
- **Inventory re-entrancy loop fixed.** The ransom-title fit set a UIScale, which resized the
  words, which fitted again. Now it only writes on a real change (Wardrobe/locker,
  Rewards/welcome, Rewards title).
- **PREDICT taught** ("they can tell me you can watch as well and try and predict who the
  murderer is").
  - The late-guest line: "Float along as a ghost and guess who the murderer is. You're in the
    next tour."
  - The first time you float as a ghost, a curator note spotlights PREDICT. It is the next single
    decision, after WATCH.
  - It never opens during travel, the vote or its aftermath.
  - A lesson counts as taught only once it's answered, so one the tour cut short comes back.
  - A note sits over its target when it can't fit under, slid along towards it.
- **Ghost flight.**
  - Shift sinks (Ctrl and C still do), and "SPACE up / SHIFT down" sits over PREDICT. Phones get
    a DOWN button beside the jump button.
  - A held down sinks through roofs and solid blocks to the floor under them.
  - "Stuck on the roofs" was physics: a Humanoid switches CanCollide back on for its root, torso
    and head every step. Ghosts now have their own collision group ("Ghosts"), collidable with
    nothing.
- **The vote keeps its count secret.**
  - While pointing you see only your sight and whoever you're on, outlined. No numbers over
    skulls.
  - The close-ups go round the faces as before.
  - At the shot every pointed-at skull gets its count on a paper disc; the doomed one's is bigger,
    red and pulsing. The volley comes 2 s later (Squad.aim 0.8 → 2.0, shot stage 4.5 → 5.7 s).
  - The detective's trust vote hides its live counts too.

### Seventeenth pass, third round (2026-12-10)

- **The arrival runs YOUR body, not a copy** ("why not just have my body be the one that's
  running... why are we cloning"). On your screen the body is anchored and carried along the
  path, which isn't solid, playing the run clip. Then it's put back where it spawned; the server
  never sees it leave. The clone and its every-frame hiding are deleted.
- **Ghosts stay in the museum** ("don't let ghosts float outside the building"). Inside means
  under a museum roof: a ray down from above, against workspace.Museum. Out from under one, a
  ghost is drawn back to the last roofed spot. Under one, it's capped 2.5 studs below that roof's
  top.
- **Nobody points till the reveal.** Through the vote, arms are held ready (forward, low), bots
  don't turn, and your own skeleton doesn't turn with your aim. At the shot every arm comes up on
  its pick, bots and you turn to face it, and the counts come out. The volley follows 2 s later.
- **No pulse** on the doomed count ("it's already red").
- **A tie is unsaid**: the curator's coin lines and the coin's extra 2.4 s are gone ("you don't
  need to now have the curator be speaking. People will tell"). The counts show the tie; the
  doomed one's is red. "Nobody pointed at anybody?" stays, since there are no numbers then.
- **Arms 9° under the line to the chest** (Hands.aim, AIM_DIP). The revolver sits tilted up in
  the fist, so an arm on the chest held the barrel on the head while the bullet went to the
  chest.

## Eighteenth pass (2026-12-10): the Detective, Predict, aim

The user's notes, and what came of them:

- **No run to the lobby.** The loading screen fades straight onto you, standing in the lobby
  (controllers/Arrival).
- **THE DETECTIVE** is the museum's one twist (no others here; the Wild West map gets its own, a
  quick draw with its own music, later). At the tour's 3rd, 6th and 9th standoff, a separate roll:
  40%, 25%, 10% (config/Night.Detective). Two guests are drawn at random (the murderer can be one);
  everyone else votes on their two cards (Night/rule: paper cards, the skull's photo, the colour on
  tape); the winner's revolver is the only one that counts that room. A tie or no votes is a coin
  flip. Test panel: NEXT VOTE: DETECTIVE.
- **Guns at the side while everyone chooses.** Arms hang till the reveal; then every arm turns
  onto its pick, posed again and again till the volley so it stays on a moving body. The BARREL,
  not the arm, is put on the chest (services/Night/hands barrelFix: measured in Studio, under half
  a degree by the volley). No western music on this map.
- **Close-ups go round at random** and never end on the doomed on purpose; the counts show only at
  the reveal (the server no longer sends live counts).
- **PREDICT.** It no longer opens by itself. The curator's tip waits for the first murder you
  watch as a ghost, then the next calm moment. The panel is paper (Paper.window, the question in
  ransom letters), shows how many ghosts called each guest, stamps YOU CALLED IT! or MISSED!, keeps
  your tally, and outlines your pick in red in the dark. It shuts from WATCH YOUR BACK till the
  body's shown, and won't open then.
- **The case file looks like a file**: a manila folder with its tab (CONFIDENTIAL), the papers
  peeking over the front cover, the label, clipped photo and stamp on the front; it flips OPEN to
  the page inside (Night/reveal).

### Eighteenth pass, second round (2026-12-10)

- **No more arms juddering.** Aiming by feedback (pose, measure the barrel, correct) read the
  barrel a pose behind, so each correction overshot: arms flipped between two angles every 0.05 s.
  Now the shoulder's turn is worked out in one go from where the barrel sits in the shoulder's own
  frame (services/Night/hands aimC0): steady, and dead on the chest.
- **Sniper sights at the reveal** (Night/laser): a red dotted line down each raised barrel, its dots
  crawling toward the mark, and a pulsing red dot on the chest, till the volley. They follow the
  barrel itself, so they swing in as the arms come up.

### Eighteenth pass, third round (2026-12-10)

- **TARGETED BY** (Night/targets): at the reveal, once the red sights are up, a slip per guest
  someone pointed at slides in down the right: their name, and who targeted them (bone-coloured
  dots). Most-targeted first, the one about to be shot edged red, yours a dark YOU card. They stay
  through the volley and go with the verdict. The volley waits 3.5 s now (Squad.aim, was 2.0;
  the shot stage 7.2 s, was 5.7) so the slips can be read first.
- **The daily reward comes first** (controllers/Arrival, controllers/Rewards greet): claimable from
  the moment you're in (the first-tour gate is gone: with tours back to back it never came up),
  its window opens as the loading screen goes, and the Curator's guide waits for it to shut. A
  tour starting within 8 s goes first: the window shuts (or never opens) and comes back after it.

### Eighteenth pass, fourth round (2026-12-10)

- **TARGETED** is one sheet of the tour's paper now (Paper.window, the Predict panel's look):
  TARGETED in red ransom letters across its top, a torn foot, and a line per targeted guest: their
  skull's photo on their bone colour, their name, a SHOT stamp on the one about to be shot, and
  TARGETED BY as a strip of tape per shooter in the shooter's colour. Six lines at most (+n more).
- **The sights' dots are smaller** (Night/laser: DOT 0.13, was 0.22; the chest spot 0.45, was 0.75).
- **VOICE CHAT** (services/Voice, Night/voice): the server opens or shuts each player's
  AudioDeviceInput. The lobby and the talking stages (mingle, body, ring, vote, the Detective, the
  reveal and shot, the verdict): everyone heard by distance. Quiet for a living guest during roles,
  travel, settle and the dark (flicker, blackout), so the murderer can't give themselves away.
  Ghosts are heard by ghosts only and still hear the living. A paper tag top right says VOICE ON,
  VOICE OFF (and why) or GHOSTS ONLY, for players with voice. Can't be heard in Studio.
- **The daily reward** pops up 5 s after you're in the lobby (it slides up from below, never just
  there), and goes by itself 1.6 s after you claim it.
- **Then** (the user: "instead of the name, have smaller icons, just the picture"; "voice off, no
  need to write that... show when voice is on"): TARGETED BY is a row of small skull photos, one per
  shooter in their bone colour (yours ringed red), and the board hangs from under the voice tag,
  shrunk to fit the screen. The voice tag shows only while you can be heard (VOICE ON, GHOSTS ONLY).

### Eighteenth pass, fifth round (2026-12-10): launch readiness, bots, stamps

- **Ghosts** get no Detective cards (Predict only); YOUR PICK is a slammed stamp across the card;
  the SPACE/SHIFT words are gone (the controls stay). **INNOCENT / MURDERER** slam on like a stamp,
  with the stamp thud (Night/paper's `Paper.slam`, `Paper.thud`).
- **Aim**: one solver for the arm on the mark (shared/util/Aim), and the arm's animation is
  overridden each frame on the client and the server, so the gun arm no longer twitches.
- **Data**: Studio uses ProfileStore's Mock (it used to wipe the real save); a Robux receipt is
  only granted once the save holding it is written (Data.confirmPurchase). Audit: everything that
  matters is decided on the server (coins, rewards, the murderer draw, buying, stabbing); there are
  no codes or gamepasses to fake. Gap: AntiCheat is a stub (no speed/teleport checks).
- **Side menu**: cards 100 px (were 90), each label strip in its own colour with bigger words;
  REWARDS reads DAILY REWARDS.
- **Bots, live** (config/Night.Bots `fill` 8, `lobby` 4; services/Night/bots): tours fill to 8
  with bots, and the round never says WAITING FOR PLAYERS (it waits only for the first player to
  arrive, then counts down; it goes on even if everyone sits out). They have players' kinds of
  names, are set down standing (no fall at the start), and walk the room in welcome and mingle. In
  the lobby up to 4 (fewer as players come) live there like players: each has a personality
  (shopper, talker, runner, browser, quiet one) weighting a dozen things to do (the shop, the
  mirror, the boards, the tree or a lap of it, a wander, a run, hops, AFK, walking up to a player
  and waving, pairing up to talk, an emote), never the same twice running, with its own pace and
  mood changes. Some wear a hat, some have a pet (cheap things likelier), shown like players'
  (tag "BotGuest"). The murderer chance counts them. Not told apart from players (the user's call;
  research in the session report).
- **Economy** (the user: "those prices for buying those things are not enough... pushing people
  to... pay Robux. Like if I want to grind, yeah I can"; researched Valorant, Roblox's
  monetization guidance and the devforum): at about 400 doubloons an hour of tours, tiers are now
  COMMON 600 (~1.5 h), UNCOMMON 1,200, RARE 2,500, LEGENDARY 6,000, GODLY 15,000 (~40 h); packs
  800/49, 1,800/99, 4,000/199, 9,500/449, 22,000/999 R$ (16 to 22 a Robux). Daily week, missions
  and the welcome-back gift doubled. Fair, not oppressive: cosmetics only, no paid random boxes,
  prices always shown, grinding always possible. Robux-only exclusives (like Valorant's premium
  bundles) when there are items for them.
- **Anti-cheat** (services/AntiCheat): every 0.25 s the server checks how far each body moved
  against its speed (x1.5 + 6 studs for lag), how high it rose, and whether it's hung in the air
  over 3 s; a ghost may fly at its flying speed. Caught: put back where it last was fairly, a strike
  (fading 0.1 a second; 25 at once is a kick), and no stab for 2 s ("MovedBackAt"). The game's own
  moves call AntiCheat.allow (Night's place(), Rounds' moveAll, the Lobby pads, the ghost's lift);
  the inventory pad's snap and climbing are let be. Tested: a 60-stud teleport, a double-speed run
  and a hover all put back; four full rooms (rings, votes, the Detective, travel, back to the lobby)
  and a ghost's flight flagged nothing. Long term: Roblox's Server Authority.
- **Bots, again** (the user: "still move somewhat sus... still on the floor... sometimes 3 sometimes
  6... names sound fake"): they ran at 16 where players run at 25.6, and had only a walk and an
  idle; now the players' speed and Roblox's whole R15 set (run at RunPace's 1.12, jump, fall,
  climb). A soft AlignOrientation keeps each upright (two of nine tipped flat in the Foyer,
  measured; none since). The lobby drifts between 3 and 6 (someone comes in at the spawn, someone
  leaves), long walks bend and sometimes turn back halfway, each hops as much as its own
  jumpiness, and there are fidgets (spin, bounce, circle, strafe, follow, pace) and a sixth, hyper
  personality. 81 names in players' styles, made up, never real accounts (a real one would put a
  stranger's name on a bot).
- **Bug round** (the user, 2026-12-10): characters pass through each other (services/Bodies'
  "Guests" group: the Foyer's crowd shoved your camera about, and bots climbed over you; bots also
  can't climb); bot animations follow how fast the body really moves, ten times a second (they ran
  on the spot when a MoveTo gave up or the vote held them); bots stand beside the shop and mirror,
  never on a pad or before it, and are hidden from you at a pad like players; names are made at
  random in players' messy ways (no fixed list); the leaderboards are the top 50, ten in view,
  scrolled on your own screen (controllers/Boards copies each list into PlayerGui; its sheet is
  CanQuery, as a world GUI takes the wheel only where a ray finds its part). A backwards hand
  wasn't found: measured every hand against its forearm and every gun arm against its facing
  through a tour, its vote and the lobby (worst 39 and 33 degrees).
- **Anti-cheat research**: Roblox released Server Authority to all games in July 2026
  (Workspace.AuthorityMode = Server: the server simulates movement and rejects speed, fly and
  wall-clip cheats itself). It's the better method, but needs ghost flight and other client-driven
  movement rewritten (BindToSimulation, Input Action System): after the play-test. Till then the
  server check above.
- **Pad and names** (the user, 2026-12-11): on the inventory pad every other character, player or
  bot, near or far, vanishes from your screen (was only those within its reach). Bot names follow
  the shapes real usernames take (ava516, jxsh, emmaa, itzbella, zaneplays, NuggetTaco, Zyrex_YT,
  lily_2013) under Roblox's rules (3-20, one inner underscore); never a bare plain name, never a
  name and a two-digit year-ish number.
- **Foyer camera** (the user, 2026-12-11): the intro's last shot (the guests in the Foyer) aimed at
  the middle of everyone and worked it out every frame, so it swung after every bot and player
  walking about. Their middle is now taken once, as the shot starts; only its slow push-in moves.
- **Icons, scream, panel** (the user, 2026-12-11): every icon is now cropped from the user's sheet
  (image 122574014985463, 4x3: Shop, Daily Rewards, Inventory, Invite, Records, Sit Out, Today,
  Doubloons, Hats, Pets, Knives, Revolvers; controllers/SideMenu/icons) - the side menu, the SIT
  OUT card (a chair, its strip "SIT OUT: ON/OFF", red when on), the Rewards window's tabs, the
  Shop's and the Inventory's tabs. The kill's scream is cut dead at 0.5 s (of 1.1). The Studio
  test panel is off (config/Night.TestPanel). The anti-cheat stays the hand-made server check:
  the user doesn't want Server Authority.
- **Icons pop out** (the user, 2026-12-11: "i want them to have the 3d look like mm2... no dont
  remake them... just have them popping out"): the sheet's icons stay, drawn bigger than their box
  and lifted so they stand over their card's or tab's top edge, a soft shadow down and right, and
  on hover they grow and tip (controllers/SideMenu/icons).
- **Tilt and coin stacks** (the user, 2026-12-11): every icon is always tipped a little (-7 deg:
  "just have them like that tilted angle all the time"); hovered, or its tab the open one
  (Wardrobe/locker marks the open tab's button "Open"), it grows and tips further and stays so.
  The doubloon heaps are coin STACKS, not pyramids ("the pyramids looks kind of bad"): coins lying
  flat in up to three piles, the middle tallest, a coin stood on its edge in front of the bigger
  hoards (Locker.heap: the shop's packs, the bestsellers, the daily reward's coins, the welcome).

## Nineteenth pass (2026-12-16): sound, side menu, friends, bots

- **The kill's scream is heard again.** A fresh Sound downloads first: the scream took 1.24 s in
  Studio, and the 0.5 s cut started at the call, so it was stopped before it made a sound. The
  tour's sounds are preloaded (Night/blackout, Night/verdict), and the cut counts from when the
  scream is actually heard.
- **An innocent's letdown** (the user: "it's just so empty when it's an innocent and nothing
  happens... a short one... a sound of disappointment"): "sad_trombone_slump_02" (Creator Store
  87193628501201, 1.96 s) on the red INNOCENT stamp. The 2026-12-07 "no sting, it's not creepy"
  rule gives way to this.
- **Side menu colours** (the user: "that green is like way more like in my brain I'm thinking to
  press it more... make shop green"). SHOP is the one green card: a green strip on a green-tinted
  card, since green reads as go and the shop is where the money is. DAILY REWARDS is gold now (a
  prize), INVITE red.
- **NEW on the shop** whenever the stock has changed since you last had the shop open (hourly; a
  local "ShopSeen" that controllers/Shop sets). It pops in. The red dot on DAILY REWARDS was
  already there while a claim waits.
- **Invite** (the user: "it just says x2... every invite free something... rewards for the number
  of invites... they can see like the rewards"):
  - The card's badge is FREE PET.
  - The card opens BRING A FRIEND (SideMenu/invite), with what a friend is worth (both get x2
    doubloons and x2 murderer chance for 3 tours, you +300) and the milestone prizes as shop
    photographs: 1 friend BAT, 3 HALO, 5 WISP, 10 CROWN (config/Night.Crew.milestones).
  - It has one button, INVITE FRIENDS, which opens Roblox's prompt.
  - Only friends who really joined count (Crew.Brought). That's allowed: Roblox's Friend Referral
    System doc rewards inviters per friend who joins, with per-inviter limits as its own example.
  - Prizes are given and worn when reached, including for friends brought before (on load).
  - The screen says "INVITE MILESTONE! THE BAT IS YOURS".
  - The window shuts if a tour takes you.
- **Prices +10%, rounded up to the hundred**: 700 / 1,400 / 2,800 / 6,600 / 16,500. Robux packs
  unchanged.
- **Bots come back WITH you** (the user: "once it's over, they teleport way too fast, and then I'm
  left alone"). They were deleted the moment the tour ended, while survivors still stood in the
  museum, then reappeared at random lobby spots. Now they stay till endRound moves the players,
  then arrive round the lobby spawn alongside them, a few at a time (Night.backToLobby,
  Bots.lobbyReturn). Never more than the lobby's cap + 2, and the extras drift off one at a time
  (every 6-15 s while over).
- **Lobby bots go somewhere and face something** (the user: "they just sometimes run and stand in
  random locations... points of interest, like someone is trying to jump on the building... the
  tree... facing the leaderboard... jumping on the wall for no reason"):
  - Every wander, run and pace goes stop to stop (the shop, the mirror, a board, the tree), with a
    look at each.
  - AFK first walks somewhere: the tree, a board, back to a wall looking in, or near a player.
  - A new CLIMB: at a wall, the stall, the gate or the tree trunk (found by rays out from the
    tree's ring), jumping at it 3-9 times, sometimes a laugh. Often for the runner and hyper
    personalities.
  - They already faced boards when they stopped there (measured 0.94-1.0).
- **Back-flop at the tour's start**: not reproducible in Studio (every bot upright from the first
  frame, server and client). Bots are now streamed Atomic like player characters, so a live
  screen can't catch one in pieces.
- **Every gun up at the reveal** (the user: "all the hands should point... sometimes it's not all
  of them"). Those who never picked had kept the gun at their side; they now raise it at whoever's
  most in front of them (no sight line, not counted). Measured: 9 of 9 living guests aiming. In a
  Detective's vote only the Detective's comes up (nobody else's counts).
- **Gate eyes were always behind the wall** (the user: "I'm also not seeing them"). Measured: every
  open pair was behind the gate pillar (Box18) or the wall (Box14), since 40° either side is far
  wider than the gap through the gate.
  - Spots are now kept only if the camera can see them, through see-through parts like the gate's
    invisible keep-in wall.
  - A pair the wall hides as you move stays shut.
  - With no tree in sight, they crouch in the field straight through the gate.
  - Nearer and bigger: 30-75 studs (was 45-130), 1.3 studs wide (was 0.8).

## Nineteenth pass, second round (2026-12-16): clean-up, real weapons, voice

- **Foreign scripts out of the place** (the user: "look for other small stuff like that that could
  be messing with us"). A scan of every script not synced from src:
  - Deleted: Workspace.Death, a Toolbox death screen whose buttons teleported players to another
    game (place 6516141723) and prompted someone else's developer product (1307120515).
  - StarterPack.Balisong gave every player a working tool (5 damage on touch). Moved, with the
    user's other source models, to ServerStorage.Skullduggery.WeaponSources.
  - Nine leftover kits sat in Workspace (a Doors-style item shop and hotbar, a crouch system, a code
    door, Better First Person and more). Two of their server Scripts ran live (one an endless
    loop), and all of it replicated to every client. Moved to ServerStorage.Archive.ToolboxKits,
    where nothing runs.
  - Nothing foreign is left in ServerScriptService, StarterPlayer, ReplicatedFirst or
    ReplicatedStorage.
- **The user's weapon models are the base ones**:
  - The Dio knife is the basic knife (Steel).
  - The revolver is the basic revolver (Blued).
  - The karambit and the butterfly (balisong) are their own knives, daily rewards only.
  - Templates in ReplicatedStorage.WeaponModels (saved in the place: a mesh can't be made from a
    script), laid out like the built ones (Root in the fist, -Y the point, -Z the top). The
    revolver has an invisible Barrel down its bore for the aim and the shot.
  - A skin names its `model` (config/Cosmetics); one without is still built from parts and painted
    (the old paint skins, until the Blender ones replace them).
  - Night/hands swaps a body's weapon when its skin is another model. Bots and anyone unskinned get
    each kind's first (the basic ones), so a bot carries what a new player carries. Checked in a
    tour: 10 of 10 with the Dio knife and the revolver.
- **The balisong has no flip.** Its one animation (9207767149) is an R6 slash on click, and it isn't
  ours to load (fails in Studio). The skeleton is R15. An inspect flip would be ours to animate.
- **Gift items are never sold** (the user: "if a pet is an invite gift then [it] should not be in
  [the] shop, same to daily rewards"). The invite prizes (Bat, Halo, Wisp, Crown) are `invite`
  items now, kept out of the stock like `reward` ones. The shop has no pets until the new ones
  come.
- **The daily week** (the user: "add another pet day, rearrange"):
  1. Mini Skull
  2. Gravestone knife
  3. Candle
  4. PUMPKIN (a new jack-o'-lantern pet)
  5. Boneyard revolver
  6. Karambit
  7. Butterfly (then Midnight the next week)

  The doubloons day went, and Lantern moved to the shop (Rare).
- **Side menu calmer** (the user: "too many [colours]"):
  - The shop's NEW is green like the shop.
  - FREE PET is words on grey.
  - INVITE's strip is plain again.
  - Red is only for the waiting dots (daily rewards, records).
- **Voice only in private servers** (the user: "voice chat will only be available on private
  servers... in the normal lobbies, no voice chat"). Roblox switches voice per game, not per
  server, so services/Voice shuts every mic ("off") unless the server is a bought private one
  (PrivateServerOwnerId set). The VOICE ON / GHOSTS ONLY tag is gone.
  - Private servers: the creator sets the price (no minimum). Changing it cancels every active
    subscription. Roblox Plus members get paid private servers free, and the game earns up to
    100 R$ a month each for their time in them (create.roblox.com/docs/production/monetization/
    private-servers).

## Nineteenth pass, third round (2026-12-16)

- **Only the weapons are lit** (the user: "the map is dark, you can't really see the details on
  the revolver or the knives... add some lighting only to the weapons, nothing else"). Every
  modelled weapon (ReplicatedStorage.WeaponModels, util/Weapons) is a Part with a SpecialMesh
  whose VertexColor is 2.6, which brightens that mesh's own texture and nothing near it.
  - Tried first and dropped: SurfaceAppearance emissive (drew other creators' textures flat
    grey), Neon (doesn't brighten a texture), any Light (lights the room, and pops in late).
- **Revolver smaller (1.0, was 1.3) and a Dante carry** (the user: "place them better... in a
  cool way, maybe based on a character like Dante"). The knife hangs diagonally across the back,
  handle up over the right shoulder. The revolver lies across the small of the back, grip to the
  right (services/Night/hands, ON_BACK and ON_BACK_GUN).
- **Daily cards show every weapon whole.** Wardrobe/picture fits the camera to the model's
  corners for the card's real shape, and lays a weapon along the card's diagonal. Each card glows
  from below in its rarity's colour (Locker.card), so a rarer card reads warmer at a glance; the
  shop and inventory get the same.
- **A tour never waits for the daily window** (the user: "while I'm on the daily screen, it will
  always say match starting soon until I close it... if there's a real server, the match would
  start regardless"). The client says `Landed` when the loading screen is over; services/Rounds
  starts a tour once anyone has landed. You're still only put in one once Arrived (the window
  seen); the window shuts itself as the tour starts and comes back after.
- **Invite milestones give a sure turn as the murderer** (the user: "a guaranteed [murderer]
  chance... in case someone else has it and they play it before you, they'll just be told when it
  will come, like in this number of rounds... it shouldn't be for every invite. It should only be
  for those invite milestones"). Replaces x2 murderer tickets per friend.
  - Owed in the profile (Crew.Turns, "MurdererTurns"). Night/odds draws whoever is owed first,
    the longest owed first; the murderer's card in the lobby says YOUR SURE MURDERER TURN, NEXT
    TOUR or IN n TOURS. Used when you're drawn on it (Crew.turnTaken).
  - Kept: x2 doubloons for 3 tours for both, and +300 for the inviter, per friend.
- **Blender bases**: Desktop\Roblox Assets\Skullduggery\weapon bases.blend holds the Dio knife,
  the karambit and the butterfly (textures packed), each under a Base_ empty. The revolver wasn't
  in the export; it needs exporting from WeaponModels.Revolver too.

## Nineteenth pass, fourth round (2026-12-16)

- **Steel blades** (the user: the knives "kind of look just fake. Paste it on... the blade of the
  knife is [the] issue"). At the weapons' glow (2.6) a pale blade blew out to flat white. A mesh
  in a "Blade" part is tinted steel instead (0.95, 1.05, 1.3: a little under its own brightness,
  a touch blue), so its shading shows; a knife's other parts glow 1.8. The revolver keeps 2.6.
  The shop and daily cards keep the blade tint too (util/Weapons, Wardrobe/picture).
- **Revolver holstered muzzle down** (the user: "on the back with the muzzle looking down and the
  grip pointed towards the right"). It sits at the right of the lower back, clear of the knife's
  tip, the muzzle tipped 12 degrees in toward the spine (services/Night/hands, ON_BACK_GUN).
- **THE CLUE replaces the Detective** (the user: "it has to be in the previous room. Because if
  you do in the current room, it will immediately sell out the murderer... it pops up the minimap
  and it shows... it can start even from room 2... with this gimmick, we now also don't need the
  detective one because it's more a game of deduction"). config/Night.Clue.
  - The server notes where the murderer and everyone stand the moment each room's lights go out.
  - On the travel map into the next room (room 2 on, the murderer still on the tour), a red ring
    (6 studs round: a spot, not a skeleton) marks it in the room just left, with the slip "THE
    MURDERER STOOD HERE / WHEN THE LIGHTS WENT OUT IN THE <ROOM>". It holds 3.2 s before the queue
    moves (the icons wait: they start on that very spot) and stays the whole way. The Curator says
    it too.
  - Bots use it: about a third of their votes go to whoever stood nearest that spot.
  - The Detective's chances are none now. Its code (cards, badge, test panel's NEXT VOTE:
    DETECTIVE) is still there, switched off, until the user says to delete it.
- **Revolver base for Blender**: WeaponSources.Revolver is a MeshPart now (an old Part +
  SpecialMesh exports as a box). Export it from there.

## Nineteenth pass, fifth round (2026-12-16)

- **Revolver 10% smaller again** (the user: "reduce your gun size again by 10%"): GUN_SIZE 0.9.
- **Crossed in an X on the back** (the user: "can you make them do like an X? I think that would
  be cool on the back"). Both 35 degrees off upright, mirrored: the knife's handle over the right
  shoulder, its blade down to the left; the revolver over it where they cross, its grip over the
  left shoulder, the muzzle down to the right (still muzzle down, the grip's butt to the right).
  Each one's middle is measured on the weapon itself and set on the spine at y 1.9, so short
  skins (the ones built from parts, about 1 stud) cross there too, not just the 2.4-stud Steel
  knife. The draw reaches up over the shoulder now. (services/Night/hands)
- **Bots carry the knife and revolver** (the user: "the bots should also have the knife and
  revolver visible, just like they would hats and pets... Because then it's pretty obvious
  they're just bots"). Lobby walkers were unarmed (only the tour armed bots); now every bot is
  armed as it's set down. About a third roll a knife skin and a third a revolver skin, weighted
  like the hats; the rest carry the basic pair a new player has.
- **One look per bot name**: a bot keeps its hat, pet and weapon skins between the tour and the
  lobby. They were re-rolled each time a bot was set down, so a guest's knife changed skin on the
  way home.

## Nineteenth pass, sixth round (2026-12-16)

- **The Detective deleted** (the user: "yes delete the detective code"): the election, the
  Detective-only vote, its two cards (controllers/Night/rule), the stage labels, the test panel's
  NEXT VOTE: DETECTIVE and config/Night.Detective. The clue is the museum's twist.
- **Revolver 15% smaller again**, worn and held (the user: "Still a bit too big. Make sure to adjust
  it so when they hold it, it's also realistic"): GUN_SIZE 0.765, about 2 studs, a hand and a half,
  the grip in the fist. Checked at the side in the vote and raised at the shot.
- **Its grip turned left on the back** (the user: "turn the handle of the revolver facing left"):
  in the X the muzzle still points down to the right; the grip's butt now points down-left.
- **THE CLUE, close up** (the user: "how you're showing it right now is not that good. Can't
  tell"): a 12-stud ring on the whole museum's map was a speck. The travel map now opens on the
  room just left alone (its box and a margin, cropped from the map's picture), as big as the map
  may be, with WHEN THE LIGHTS WENT OUT IN / <ROOM> over it, a big red ring with a pulse and a
  cream-ringed dot, and the slip THE MURDERER STOOD HERE. It holds (hold 4 s), then zooms out into
  its place on the whole map (0.7 s) while NEXT STOP fades in; a small ring stays on the map for the
  walk. The server sends the room's id with the clue for the crop.
- **The place saved** (version 1002) with the revolver source as a MeshPart.

## Nineteenth pass, seventh round (2026-12-16)

- **THE CLUE, redone as a reenactment** (the user: "before the room transition, this is where the
  murderer was. And then a bigger map opens up... This just looks half-hearted, very sloppy"). One
  continuous shot, no cut:
  1. **The room alone, lit.** The map window opens in the room's own shape, as large as the map
     may be; everything outside the room is dark. Heading WHEN THE LIGHTS WENT OUT IN / <ROOM>.
  2. **The lights go out.** A flicker (off, on, off, low, off) with the light switch's click, and
     the room sinks to night.
  3. **The ghost.** In the dark, a red ring pops in where the murderer stood, the game's own
     skull turning inside it (Paper.skullView), a pulse round it, and the slip THE MURDERER STOOD
     HERE.
  4. **The pull-back.** The window grows from the room's shape into the whole map while the map
     zooms out, the darkness lifting; the clue heading is gone by halfway and NEXT STOP comes in
     after (never both). Then the route and the walk, as before; a small ring stays on the map.
  Timing in config/Night.Clue: hold 4.6 s, zoom 1.0 s. The zoom eases exponentially (scale
  interpolated in log space) so it reads as one camera move, not a jump.
  Research: Splinter Cell: Conviction's "last known position" (a ghost silhouette left where the
  enemy last saw you) is the idea of a ghost marking where someone was
  (https://en.wikipedia.org/wiki/Tom_Clancy%27s_Splinter_Cell:_Conviction,
  https://giantbomb.com/wiki/Concepts/Last_Known_Position); map transitions read best as one
  continuous zoom with the fade tied to the zoom
  (https://forums.unrealengine.com/t/map-transition-animation/1378664,
  https://gitlab.gnome.org/GNOME/libshumate/-/issues/39); evidence in red on a dark board
  (Shadows of Doubt devblog, https://colepowered.com/?p=33958).
- **Arms after the shot: everyone together** (the user: "everyone they drop or everyone they stay
  up"). The shot guest's arm goes with them; ARMS_DOWN (0.7 s) after the volley every living
  guest's revolver comes down in the same frame. Two bugs behind the stragglers:
  - a body copied mid-aim kept the guest's "Aiming" tag and AimAt target, so it stayed on every
    screen's list of raised arms (the body copy now strips its tags, AimAt and Holding);
  - an arm a screen stopped holding kept its last joint turns into the next room (the client now
    sets shoulder, elbow and wrist straight once when it lets go).
- **No arm twisted backwards** (the user: "Yellow's hands twisted back"): a mark behind the guest
  laid the arm straight back through the shoulder. shared/util/Aim now keeps the aim within a right
  arm's reach, 45 degrees across the chest to 100 degrees out to the right; past that it stops at
  the edge, pointing as near as it can.
- **Coins lit like the weapons** (the user: "The coins also look very flat"): the doubloon mesh's
  VertexColor 1.8 (past white, as util/Weapons does), the shine flashing to 2.7; reads gold in the
  darkest rooms.
- **The Curator's talking blips 20% louder** (BLIP_VOLUME 0.35 to 0.42, ui/StorkTalk; shared with
  Monster Delivery's stork).
- **The good revolver in Blender**: Desktop\goodrevolver.obj (Studio export, 4,239 faces, its
  1024 texture) is Base_Revolver in weapon bases.blend, beside Base_Knife, Base_Karambit and
  Base_Butterfly, levelled, texture packed into the .blend.
- **Emote wheel: proposed, not built.** A radial wheel of 8 emotes, opened the same way
  everywhere: hold V (keyboard) or D-pad down (gamepad), or tap an emote button (phone); point the
  mouse or right stick at a slice and let go, or tap a slice. Skeleton animations of our own (the
  rig is custom, so the player's Roblox emotes don't fit). Bindings through the Input controller.
  Shut during the vote, shot and verdict (the arm is held) and for ghosts.

## Nineteenth pass, eighth round (2026-12-17)

- **The bots rarely catch the murderer early** (the user: "The bot also usually gets the murderer
  like in the first round so fast... It should at least be on the second or the third... I'm not
  saying it shouldn't happen. I'm just saying like not as often"). The cause: each bot voted for
  whoever stood nearest the body 75% of the time, and the murderer stabbed from 6 studs, so eight
  bots made a majority on the first vote. Now, once a vote, all bots together either see through
  the murderer or don't (config/Night.BotRead: 5% the first vote, 35% the second, 60% from the
  third). When they don't, they leave the murderer out and suspect whoever else stood by the body.
  Players' own votes are untouched. Logged as "vote n= botsSee=".
- **The clue's ghost is a black silhouette with a question mark** (the user: "it shows like the
  base skeleton, and sometimes that color is on someone, so people will think that person is the
  murderer... maybe it should have like a blacked outline of a skeleton"). Paper.silhouette: the
  skeleton's head and shoulders (no arms) through a ViewportFrame tinted ink, on a cream disc in
  the red ring, a big cream "?" on the skull. No bone colour, so it points at nobody.
- **More time to read it** (the user: "give it time after showing, so people can actually read"):
  Clue.hold 7 s (was 4.6), about 4 s with the ghost up before the pull-back. The server waits for
  the hold before the walk.
- **The emote wheel is Roblox's own** (the user: "roblox emotes like idle already work... build
  emote wheel and put on a common key like other roblox games"). The skeleton is R15 on Roblox's
  Animate script, so Roblox emotes play on it; the menu was empty only because a StarterCharacter
  gets no HumanoidDescription. services/Emotes gives each spawn one holding only emotes (the bones'
  look is never applied): the player's own equipped Marketplace emotes, then Roblox's free ones
  (Hello, Point, Salute, Shrug, Tilt, Stadium) up to 8. "." opens it as in every game; D-pad down
  on a controller (Input action "Emotes"); an EMOTES tag at the top right on a phone
  (UserInputService.PreferredInput). Shut in the vote, shot and verdict, while the arm is held.
  https://create.roblox.com/docs/characters/emotes
- **Skins proposed for sign-off, not built**: 12 knives, 12 revolvers, 12 hats, 12 pets, themed
  on a grand museum and its guests, not Halloween (the user: "I don't want it to be like too...
  Halloween themed... more general. Skulls doesn't mean like Halloween"). Eight Halloween items
  are swapped in their same slots: knives BONE to WALNUT, GRAVESTONE to CAMO (daily day 2),
  LANTERN to TIGER; revolver BONEYARD to SAFARI (daily day 5); hat CANDLE to BERET (daily day 3);
  pets PUMPKIN to OWL (daily day 4), BAT to PUPPY (invite 1), WISP to DRAGON (invite 5). MINI
  SKULL stays. Shown as a catalogue page for the user to approve (an artifact, "Skullduggery
  skins").
- **Name, proposed**: a descriptive front for the title, "<what you do>: Skullduggery".
  Recommended "Catch the Murderer: Skullduggery"; others "Murder Mystery Museum: Skullduggery",
  "Find the Murderer: Skullduggery". The user decides.

## Nineteenth pass, ninth round (2026-12-17): skins take two (proposal)

The user's rules for the skins, decided this round (nothing built yet; the catalogue artifact
"Skullduggery skins" shows the proposal):
- **No plain colour swaps at any tier** (the user: "just changing the handle or something won't
  motivate someone to get it... even the common ones, they should still look cool... genuinely cool
  pattern designs, like if it's sakura, like actual sakura leaves... if it's camo, like it should
  look like a cool camo print, not on the blade alone").
- **A ladder by tier**: Common a real print over the whole item; Uncommon a print plus a detail
  (engraving, blossoms, carved vine); Rare shimmers (the user: "the rares, maybe... some
  shimmering"); Legendary has effects; Godly is animated (the user: "Maybe godlies will be having
  animations, legendaries have effects").
- **Extra pieces, not only paint** (the user: "for the glacier, maybe the muzzle is like an ice cube
  ... If it's like jungle kind, it has vines on it"): GLACIER's muzzle is an ice cube with icicles,
  JUNGLE (daily day 5, replacing SAFARI) is wrapped in a vine, ROSE has a rose vine, SOLAR's
  cylinder is a little sun.
- **A shape unlocks at its own tier** (the user: "how is the camo coming before the karambit?...
  How are you giving them a normal karambit after the camo one?"): the basic knife carries Common
  and Uncommon skins, the karambit starts at Rare (the plain KARAMBIT is daily day 6), the
  butterfly at Legendary. CAMO moved to the basic knife (daily day 2). Matching knife and revolver
  sets: CAMO, SAKURA, OBSIDIAN.
- **Hats**: BOWLER and DEERSTALKER out (the user: "Bowler, no need... The deer stalker doesn't make
  sense"); funny ones in (the user: "let's also have some funny ones"): TRAFFIC CONE (Common) and
  PROPELLER CAP (Uncommon). CROWN stays as the 10-friend prize and must look really good.
- **Pets**: the selection stands; commons simple but very detailed; the DRAGON coils round your
  neck (the user: "a dragon that floats around your neck... a small mini dragon"); the PHOENIX
  flies loops round you.
- **Name**: "Catch the Murderer" is too flat (the user: "kind of boring"). Shortlist shown as game
  tiles; recommended "Murder in the Dark: Skullduggery", then "Lights Out Murder", "Murder Mystery
  Museum", "Spot the Murderer".

## Nineteenth pass, tenth round (2026-12-17): any shape at any tier it has reached; name

- **A shape never means a rarity** (the user: "Frost can be the starter blade, but now with that
  like effect on it, just so people don't think like, oh, if it's this shape, it has to be like
  this. Midnight can also be a karambit"). A shape still first appears at its own tier (karambit at
  Rare, butterfly at Legendary), but higher tiers can use any shape already reached. FROST is a
  Legendary on the classic knife; MIDNIGHT a Legendary karambit; day 7 is a pick of BUTTERFLY or
  MIDNIGHT.
- **Legendary and Godly models must be intricate** (the user, on SOLAR: "we'll need the designs to
  actually be like really good, really nice, really intricate"); the catalogue drawings only set
  the idea.
- **Name direction**: the user likes "Lights Out" over "Murder in the Dark" (too on the nose) and
  proposed "Lights Out: Skeleton Murder Game", dropping Skullduggery, with LIGHTS OUT the big word on
  the loading screen. Research: several Roblox games are titled Lights Out, all monster-survival
  horror (3-40M visits each, mostly quiet now; one active 1-vs-all since Oct 2026), none a murder
  mystery; Roblox titles are not exclusive. Recommended "Lights Out: Skeleton Murder" (the subtitle
  carries the search words; "Game" adds length only). Awaiting the user's final call.
- **Next**: model the knives one by one once the discussion closes.

## Nineteenth pass, eleventh round (2026-12-17): the name is decided; knife skins modelled

- **Name: "Lights Out: Skeleton Murder"** (the user: "All right, agreed... That museum map will
  call it skullduggery as a reference"). LIGHTS OUT is the big word on the loading screen and lobby
  sign; the museum map is named Skullduggery inside the game. Renaming the in-game text is not done
  yet.
- **Knife skins built in Blender** (the user: "Let's start with the knives... show me pictures...
  and prove before we move on"); revolvers wait for approval. Desktop\Roblox Assets\Skullduggery\
  Knife skins\ holds the textures, renders, and the source (scripts + blends):
  - The bases' own UVs overlap ~95% (both sides of a blade share one patch), so a print would
    mirror and clash. Each shape got one re-unwrapped mesh (Knife, Karambit, Butterfly), its
    original painted look baked across; every skin is one 1024 texture on that mesh.
  - Each skin is drawn in the knife's side view (art.py), re-colouring the original drawing's own
    shading through a gradient so its bevels and grip slots survive, then projected and baked.
  - Extra pieces: FROST has ice crystals bursting from the guard; RUBY has a cut ruby in a gold
    bezel on each side of the grip.
  - Still to do after approval: export the three meshes + extra pieces as FBX and the textures
    (the user imports/uploads), then in Studio the Rare shimmer, Legendary effects (glints,
    snowflakes, stars) and Obsidian's flip (Godly).
- **Extras for Midnight and Obsidian** (the user: "do you see how you've done the icicle thing on
  point to the theme?... Could you do the same with the midnight and obsidian?... maybe the ring.
  It's like a crescent moon"): MIDNIGHT's finger ring is wrapped by a pale-gold crescent moon, a
  four-point star on the ring's spike and a small one off the upper horn. OBSIDIAN has jagged black
  volcanic-glass shards bursting from the guard (below the handles, clear of the flip), molten at
  their roots, with glowing magma knotted round the guard. TIGER stays as it is (the user: "tiger is
  ok dont touch").
- **Twelfth round of the knives** (the user: "that moon... should be welded in better"; "each stick
  of the butterfly knife, slightly different patterns"; "actual constellations on it, like a Big
  Dipper"): MIDNIGHT's finger ring, crescent and star are now ONE gold piece (a single outline built
  with shapely, extruded with rounded edges) that replaces the karambit's own ring, so Midnight uses
  the karambit mesh without its ring. Its blade carries the real Big Dipper and Cassiopeia (Orion
  didn't fit legibly). OBSIDIAN's two handles differ: one cooled lava crust (dark plates, glowing
  seams), one black glass with fine molten veins.
- **Knives approved and exported (2026-12-17)** (the user: "Approved, export them"). In
  Desktop\Roblox Assets\Skullduggery\Knife skins\to import\: three FBX files, parts named like
  WeaponModels so they map one to one ("Knife skins - Knife": Knife_Blade + Frost_Ice; "- Karambit":
  Karambit_Blade/Handle/Ring + Ruby_Gems, Ruby_Bezel, Midnight_Moon; "- Butterfly":
  Butterfly_Blade/Handle/BiteHandle + Obsidian_Shards, Obsidian_Magma), and 13 textures named
  Shape_Skin.png (12 skins + Obsidian's shard heat). Each mesh keeps ONE UV map (the old overlapping
  one removed: Roblox reads the first), loose points stripped, round-trip checked in a clean Blender
  (counts, bounds, camo on the reimported knife). Untextured extras take colour + material in Studio
  (ice Glass, gem Glass red, bezel/moon Metal gold, magma Neon). 13 meshes + 13 images = 26 uploads:
  the user imports them (never a bulk upload by Claude). Next, once imported: skin variants in
  WeaponModels (SpecialMesh, keeping the glow), the extras, Rare shimmer, Legendary effects,
  Obsidian's flip, then config/Cosmetics.Knife.
- **Knife skins in the game (2026-12-17, the user: "Imported them")**: WeaponModels holds one
  template a skin, "<Shape>_<Skin>" (Knife_Steel/Camo/Carbon/Gilded/Sakura/Frost,
  Karambit_Karambit/Ruby/Tiger/Midnight, Butterfly_Butterfly/Obsidian), each a clone of the old
  shape's Root (same scale) with the new meshes as Parts + SpecialMesh (so the VertexColor glow still
  works), welded "Hold" to the Root. Lined up with the old knives by overlaying both in Studio: new =
  Root * (0, 0, shape offset 0 / 1.1 / 2.2) * 180 deg about Y * the imported part's place (the bases
  were exported from WeaponModels, Blender's Y offset per base). Each texture slot waits on its ID
  (SpecialMesh attribute "Texture" = the file name).
  - util/Weapons: a template's "Glow" attribute (1.4 to start, tuned once textured) brightens all
    its meshes evenly; the steel blade tint went (it turned prints blue). The built-from-parts knife
    went: a missing model is held as Knife_Steel. The shop card draws painted knives at 1.1.
  - config/Cosmetics.Knife is the twelve (tier prices); BONE, GRAVESTONE, LANTERN removed (an owner
    holds STEEL, as for any unknown id). config/Rewards day 2 is CAMO. Day 7 still alternates
    BUTTERFLY then MIDNIGHT by week (the catalogue's "pick one" isn't built).
  - Effects in the templates: Rares (Karambit, Ruby, Tiger) a ForceField copy of the blade, 4%
    bigger, tinted (shimmer); BUTTERFLY glints, FROST drifting snow, MIDNIGHT twinkling stars
    (built-in sparkle texture); OBSIDIAN rising embers and the tag KnifeFlip:
    controllers/KnifeFlip turns the blade a full turn round the held handle's pin, the bite handle
    whirling round its own pin behind it, every 2-4 s while the knife's "Held" (set by
    Night/hands.hold) and within 70 studs. Client-side weld C0s, so smooth.
  - Still to do: the texture IDs, then Glow tuning and a Play check of every skin in the museum;
    then delete the old WeaponModels Knife/Karambit/Butterfly (unused now).
- **Textures in, checked in the museum (2026-12-17)**: the user's 13 image IDs are on the templates
  (all type Image, each named for its slot). In Play, under the Dino Hall's own light, all twelve read
  at held size at Glow 1.4; MIDNIGHT is 1.9 (its navy blade sank into the dark floor).
  - **Shimmer, not sparkles, on BUTTERFLY** (the user: "the sparkle on the butterfly knife should
    just be a shimmer. The particles right now look too much like the ice one"): its glint particles
    went; it has the Rares' shimmer. And every shimmer copy now carries the skin's own texture: an
    untextured ForceField drew face-on as a flat tinted sheet over the art; textured, a white glint
    sweeps along the blade over it (filmed in Play).
  - **The flip stays the first one** (the user: "I don't like the new butterfly animation. Just keep
    the old one"): a real balisong close-and-open (two half swings each way, clacks, wrist) was
    built and filmed, then dropped; the blade's full turn round the held handle's pin is back.
    Kept: the flip waits for the knife's parts to arrive (template attribute "Parts"; the templates
    stream atomically), which was why it first never played.
  - The old WeaponModels Knife/Karambit/Butterfly were deleted (nothing used them; the sources stay
    in weapon bases.blend). Place saved (v1019). Nothing committed.
- **Shop catalogue, locked inventory, knife level on the back (2026-12-17)**:
  - A kind's tab in the Shop (HATS, PETS, KNIVES, REVOLVERS) is IN STOCK NOW, then ALL <KIND>
    (the user: "like in a case you can see what you're going to get", then "like grow a garden where
    you see all of them, but only the ones in stock are the ones you currently buy... make it look
    cooler"): (at first a bar split by tier, each piece as long as that tier's share of the kind's stock picks;
    (taken out the same day: "make sure like people can't see the rates"), then every item of the kind (the free one, the sold ones commonest first, the daily rewards'
    last). In stock: a beating green outline, IN STOCK, its price, BUY. Not: the picture greyed and a
    rubber stamp, NO STOCK (red), OWNED (green) or REWARD (gold); pressed, how often it turns up
    ("in 9% of days' stock and 3% of hours'") and its price.
  - The Inventory's headings are plain ink words (were ransom letters: "very hard to read"): YOURS
    (no "1/7": "Don't write that 1 out of 7"), IN THE SHOP NOW. Those are dark shapes only, no name
    or price ("like in games when something is locked... you can see it behind there"), IN SHOP,
    SEE PRICE; pressed, its name and price and GO TO THE SHOP.
  - The knife is no longer the X's other stroke: level across the small of the back at y 0.85 (hips
    space, k 1), handle to the right, below the revolver (which stays), "in that space between the
    ribs and the hip bones". The draw reaches back and down to it.
- **Each player's own shop, secret odds; the item view fitted (2026-12-17, later)**:
  - The stock is picked per player on the server (services/Shop/stock: user id, day, hour and a
    server-only salt, MurmurHash3's finish to stir them), published on the player as "ShopStock" and
    "ShopDeals"; buying checks that player's stock. Same on any server, different per player, and
    nothing a client holds can work out the next one. Tier chances per pick (the user): Common 35,
    Uncommon 44.5, Rare 17, Legendary 3, Godly 0.5%, among the tiers a kind has; then any item of
    the tier evenly. config/Cosmetics lost `weight`, `stock` and `stockNow`; the Shop shows no odds.
  - Locked cards in the Inventory are grey statues (textures off, stone grey, lit) instead of black
    ("I actually can't tell what's there").
  - Wardrobe/inspect (an item pressed open, shown in the world): the hole's size and place come
    from the camera's own rays through its middle and edges (it was far too big and off to one side
    on the user's screen), and the thing is shrunk to 0.3 studs and held just before the lens with
    its backdrop squared to the camera (a lobby wall stood between camera and backdrop: a grey slab
    across the photograph), lit by its own small lamp.
- **One hourly stock, truly random and kept; grey-tinted locked cards; a bigger week (2026-12-17,
  last)**:
  - The user: "just have it reset every hour... the chances should be generally random... hopping
    servers should never reroll". services/Shop/stock now rolls 4 picks an hour with a plain Random
    the first time a player's shop is wanted that hour and keeps them in the profile (Shop.Hour,
    Shop.Stock; template + types/Profile), so another server reads the same back. Each pick: a tier
    (Common 44.5, Uncommon 35, Rare 17, Legendary 3, Godly 0.5%), then any item of that tier of any
    kind, never twice in an hour. The daily stock and config/Cosmetics.Shop are gone.
  - Simulation (200,000 hours, the 17 things sold today): with 4 picks a given COMMON turns up about
    every 2 hours looked at, a given RARE every 4.4, the one LEGENDARY every 9, any GODLY every 51,
    a given GODLY every 104; two players' stocks match about 1 time in 250. (3 picks: GODLY every 66
    hours; 6: every 33, and a third of the catalogue on show each hour.) 4 chosen.
  - Odds shown again (workspace "ShopOdds", chips under YOUR STOCK and under ALL <KIND>): research,
    Roblox's paid random items policy covers paying for a random outcome ("random items purchased
    directly or indirectly with Robux", and a paid shop refresh); a free rotation where you see
    exactly what you buy isn't one, so the odds aren't owed, and players like them.
  - Inventory IN THE SHOP NOW: the thing itself, in its colours, under a translucent grey sheet
    (were a black shape, then a grey statue).
  - Daily rewards: days 1-6 two rows of three, day 7 a tall WEEK'S PRIZE card on the right; the
    window 760 wide; each card's band names what it pays, the day on its chip.
  - Picture quality, researched: ViewportFrames don't anti-alias on their transparent edges and only
    anti-alias at higher graphics levels (DevForum); since mid-2026 Roblox draws all 3D at logical
    resolution and stretches it on screens scaled above 100% (DevForum thread 4731822; staff, Aug
    2026: a fix is coming). The user's Studio is at 150%. The cards already use the same models as
    the backs (util/Weapons); bigger cards are the lever we hold (Ruby's big card is sharp, the
    inventory's 70 px ones soft). Top games use pre-rendered images; the knife renders exist
    (Roblox Assets\Skullduggery\Knife skins\renders) and would need transparent re-renders and
    uploading by the user.
- 2026-12-17, every card live: each card's item is drawn in the world behind an opening in the
    window (Wardrobe/inspect, as the item view's), with the game's light, shine and particles; a
    ViewportFrame has no anti-aliasing and draws no particles. Roblox can't cut a 3D thing along a
    line (a piece shows whole or not at all), so the pages scroll as before: the window's paper
    round the page covers what pokes past its edge, and a thing fades out just before it could
    show past the window's own edge (the card's dark face in its place). Things are built as their
    cards first scroll into view, two a frame, for long pages. Every card the same dark; not
    buyable says itself with its stamp. A dark item (Bat, Top Hat) gets a lighter grey backdrop.
- 2026-12-17, later: FROST a Godly (16,500), MIDNIGHT sold as a Legendary (6,600; a blue
    ForceField shine in place of its stars, as the butterfly's), the plain KARAMBIT's shine gone; the
    butterfly the only week-7 prize. The shop's ALL list goes commonest to rarest, rewards among
    their tier. Odds: common 45, legendary 2.5 (uncommon 35, rare 17, godly 0.5). Bots go in a
    "Crowd" collision group on each screen so Roblox's camera no longer pulls in when one walks
    past (players were already excluded). The revolver on the back 0.3 nearer the bones. Loading
    screen title LIGHTS OUT. Live cards: a thing sits 0.6 studs out (nearer than any wall, the
    camera keeps 1.1 off them); anything small between the lens and it is hidden while it shows;
    a dark underlay behind the window fills the frame-late slivers when a page scrolls fast.
    The weapon models' edits are in the place file (ReplicatedStorage.WeaponModels): save it.
- 2026-12-17, the stock's clock (the user: "should it really be every hour... maintain the
    rarity... but also maximize our ability to push people to buy more coins"): KEPT HOURLY.
    A 30-day simulation of 10,000 players (the real catalogue: 4 common, 5 uncommon, 3 rare,
    1 legendary, 3 godly sold; 4 slots; the new odds; ~400 doubloons an hour; light 8-min /
    regular 20-min / core 37-min sessions, GameAnalytics' Roblox bands), refreshing every 1, 2,
    4, 8, 24 h: new stocks seen a week 8.7 / 7.5 / 6.7 / 6.0 / 4.3; moments a player sees the
    thing they want and can't afford it (where BUY now sends them to DOUBLOONS) 2.79 / 2.55 /
    2.42 / 2.29 / 2.19 each, so about 27% more Robux chances hourly than daily; godly owners
    after 30 days under 1 in 100 at every clock (0.64 hourly, 0.39 daily). Rarity is the odds'
    job (0.5% a slot), not the clock's: hourly makes nearly every visit a new stock without making
    a godly common. Daily rotation (Fortnite; Valorant's personal four, 24 h) suits long catalogues
    and once-a-day habits; 5-minute stocks (Grow a Garden's seeds) are for things used up.
  - Same day, the cards: things placed after every camera script (the wall check moved the camera
    after them: a dark band down a card's side); a thing's middle from its seen pieces (Roblox's
    bounding box pads tiny parts to 0.05); held 0.3 out, its backdrop paper-thin and its depth
    counting the near plane; anything in the half stud before the lens hidden while a thing shows
    (your own head, a wall); one shared lamp (the item view had been lit by one lamp, a page by
    eight); other guis' pieces over a hole hidden meanwhile. The item view's leaving runs at once
    (a redraw had put the shop back behind it). BUY you can't afford goes to DOUBLOONS. Every X red.


- **2026-12-17, later:**
  - The item view's knife is as bright as its card. The slip's drop shadow had lain over the live
    photo's hole; it's now two strips outside the slip.
  - Daily Rewards and Invite cards open the item view (`Locker.viewer`), with CLAIM DAY n and
    INVITE FRIENDS.
  - Every window's X is the same on-screen size and the same distance from its top-left corner
    (`Paper.CLOSE`, `Paper.CLOSE_IN`).

- **2026-12-17, second round:**
  - Shop stock 7 an hour (big card + 6).
  - FOR SALE NOW and BUY DOUBLOONS headings.
  - Coin piles grow with the pack (up to 6 piles).
  - FROST/OBSIDIAN particles drawn big enough on cards.
  - The camera behind you after GO TO THE SHOP.
  - The lobby's dressing is cleared in front of the lens.
  - The item view's photo starts lower under the X.
  - The knife on the back is 20% bigger.

- 2026-12-17 night: every item card and item view is grey (#555961->#292B2F), not black. FROST's
  and OBSIDIAN's sparkle now shows on cards (their emitters' ZOffset is scaled with the shrunken
  model). The ForceField shimmer hides while the camera turns, so cards no longer flicker.
- 2026-12-17 night: the shimmer sheen is on MIDNIGHT only (taken off BUTTERFLY, RUBY and TIGER).
- 2026-12-17 night: revolver skins. Each texture is painted per texel on a new unique UV, not
  projected from the side (source: Desktop\Roblox Assets\Skullduggery\Revolver skins\source,
  art.py + extras.py). The user approved the set with two changes. ROSE is simplified to one
  long-stemmed rose lying along each flank, with no wrapping vine, so it no longer looks like JUNGLE.
  The Legendary and Godly guns swap the revolver's own parts for themed pieces, the way MIDNIGHT's
  ring became its crescent (Valorant's premium skins do the same: a custom model that keeps the
  base gun's silhouette):
  - GLACIER: an ice guard with icicles, a crystal hammer, a crystal front sight, and crystals
    growing out of the muzzle block and the grip's butt.
  - SOLAR: the guard is a crescent of the sun's lower flame rays, the hammer is a flame, the front
    sight is a small sun, and a corona surrounds the muzzle.
  - OBSIDIAN: a knapped glass blade runs under the barrel with a molten seam, the guard is a glass
    crescent with three fangs, the hammer is a glass horn, spines run along the top strap, and
    shards burst from the butt.
  JADE gets a jade disc and tassel on a gold ring at the butt (my addition). The export cuts the
  swapped parts out of that skin's body.

- 2026-12-18: pets. Four looks were tried before one stuck:
  1. Melted-blob chibi bodies with fur noise: "look AI".
  2. Part-built heads with big shiny eyes and blush: "cute cookie".
  3. Detailed painted heads: "right direction" but too much.
  4. Accepted: like the user's Pet Escape 2 picture. Simple smooth shapes, a clear silhouette,
     flat colours and small plain dark eyes (Desktop\Roblox Assets\Skullduggery\Pets\source,
     simple.py). They must not look like Pet Simulator 99.
  Every pet moves: tails wag, ears flop and flick, legs step, wings flap, eyes blink. Eyes, noses
  and beaks move with the head. The user: "some floating, some walking".
  - Walkers (the puppy, the duckling, and other ground animals) walk on the ground beside you.
  - Floaters (the kitten's head, and the flyers) float at your shoulder.
  - Once you die, every pet floats next to you.
  The full set: eleven modelled pets, plus the MINI SKULL, which stays built from parts.
  - Walk: PUPPY, FOX, MINI T-REX.
  - Waddle: PENGUIN, DUCKLING.
  - Hop: BUNNY.
  - Float: KITTEN (head only), SPHINX CAT (head in a nemes), OWL (its head turns about).
  - DRAGON: coiled round your neck, head on your shoulder, with small bat wings and back spines.
  - PHOENIX: flies loops, with flame-gradient wings and long tail plumes.
  Exported to Pets\to import (one FBX per pet, a mesh per part, its texture, and pets.json with
  each part's hinge, the pieces that ride on the head, and the motion data the game will run).

2026-12-18, later: THE MODELLED PETS ARE DROPPED. The user: "I don't like how they look. Just do the
skeleton pet and the pumpkin pet". Asked about the invite prizes, they kept BAT and WISP too, so the pets
stay the four already in the game, built from parts (MINI SKULL and PUMPKIN from the daily rewards, BAT
for 1 friend, WISP for 5). No pet code changes.
THE HATS: six, modelled in Blender in the knives' and revolvers' painted style (the user chose this over
parts), the "more to buy" set:
  - TOP HAT: free.
  - FEZ: Common, its tassel swings.
  - PROPELLER CAP: Uncommon, the propeller spins as you walk.
  - VIKING HELMET: Rare, shimmers.
  - HALO: Legendary, 3 friends; floats and sparkles.
  - CROWN: Godly, 10 friends; gems orbit it, rubies glint.
  The CANDLE stays as the daily rewards' third day, built from parts as now. BOWLER and GRAD CAP leave.
  The six hats are modelled and exported to Hats\to import: an FBX per hat, with a mesh per part and
  each hat's origin at its Root. The moving parts are separate meshes: the FEZ's Tassel, the PROPELLER
  CAP's Propeller and the CROWN's OrbitGem, which the game copies four times and colours. hats.json holds
  each part's material, hinge and motion. Each hat is about 6k triangles or fewer, the HALO 1.6k.
  CANDLE remade in Blender too (the user: "why not build the candle here too?"): a brass chamberstick with a
  finger ring, a wax stub with drips and a pool, a wick, and its Flame as its own part that flickers.
  ALL SEVEN HATS NOW EXPORT AS ONE FILE, Hats\to import\Hats.fbx, set out in a row 2.5 studs apart. Each
  hat's texture is embedded, so the importer uploads it with the meshes and the TextureIDs can be read in
  Studio: no IDs to send. hats.json lists each hat's offset in the row.
  ONE IMPORT FOR EVERYTHING (the user: "how do I import the hats, the gun, and the pets all at once?...
  so that I don't have to redo the IDs"). The pets need nothing; they're built from parts. The seven hats and
  the twelve revolver skins are one file: Skullduggery\to import\Cosmetics.fbx, made by
  export_cosmetics.py. Its 62 meshes are named <Item>_<Part>: the hats are in a row at Y 0, the revolvers
  (each skin a whole gun) in a row at Y 5. All 19 textures are embedded, so the importer uploads them, and
  the TextureIDs are read in Studio. cosmetics.json lists the offsets, the materials, the hats' hinges and
  motion, and the revolver pieces' own colours. This replaces the separate Hats and Revolver skins exports.
- 2026-12-18: THE HATS AND REVOLVERS ARE IN THE GAME. The user imported Cosmetics.fbx once, and every part came in
  with its TextureID already set, so no IDs had to be collected.
  - ReplicatedStorage.WeaponModels "Revolver_<Skin>" (12): each is a clone of the user's revolver's Root and Barrel
    (scale 0.95), with the new body and cylinder as Part + SpecialMesh, so the Glow 1.4 still works. They are
    lined up with the old body by overlaying both in Studio. Extras are tagged "Extra": GLACIER's ice is Glass like
    FROST's, SOLAR's pieces are Neon gold, OBSIDIAN's magma is Neon.
  - The old WeaponModels.Revolver, the built-from-parts revolver, and the whole `paint` system are deleted (no skin
    used them any more).
  - config/Cosmetics.Revolver lists the twelve at tier prices. config/Rewards day 5 is now JUNGLE (it was
    BONEYARD); an owner of BONEYARD holds BLUED.
  - ReplicatedStorage.HatModels holds the seven hats as MeshParts welded to a Root (the middle of the underside).
    Each has a "Seat" attribute: services/Wardrobe sits the Root that far below the HatAttachment (the top of the
    skull, the same zero the hats were modelled on), square on. On a pet, the hat sinks half as deep. BOWLER and
    GRAD CAP are gone (an owner wears none). PROPELLER CAP is Uncommon 1,400 and the VIKING HELMET Rare 2,800.
  - controllers/CosmeticMotion (tag "CosmeticMotion", each piece's "Motion" attribute):
    - FEZ tassel: swings on a spring that starts and stops kick.
    - PROPELLER: spins faster with speed.
    - CANDLE flame: flickers.
    - HALO: bobs and turns.
    - CROWN: four coloured gems orbit it.
    - OBSIDIAN revolver: its cylinder rolls 1.5 turns every 3-5.5 s.
  - Effects:
    - VIKING and JADE: a ForceField "Shimmer" copy. Viking's is at 0.82, because 0.6 washed the steel white;
      Jade's is at 0.75.
    - HALO: sparkles. CROWN: glints. GLACIER: FROST's snow. SOLAR: gold glints. OBSIDIAN: embers.
  - Checked in Play: every hat worn and moving, the shop's HATS cards, the twelve revolvers under the lobby lights,
    the cylinder roll.


## 2026-12-18: GRIPS, SHOP ORDER, FIVE IN STOCK, AND WHERE THE FRAMES GO

- **The Gilded and Jade grips are repainted.** The user: "the handles... either black... or... the Jade one... a white handle".
  - Both matched the approved renders. In the game, though, Gilded's ebony grip read as a black hole on the dark card, and Glow 1.4 blew Jade's ivory out to flat white.
  - Gilded is now warm walnut with the gold inlay line and a gold medallion.
  - Jade is now cinnabar-red lacquer with a gold inlay line and a gold auspicious cloud, to go with its red tassel.
  - The source is `Revolver skins/source/art.py`. The render is `Revolver skins/renders/grips_fixed.png`.
  - Only those two bodies go out again, in `to import/Grips.fbx` (from `export_grips.py`), with their textures embedded.
  - Once the user imports it, `Revolver_Gilded` and `Revolver_Jade` Body take the new MeshId and TextureId.
- **TODAY tab: FOR SALE NOW comes first, BUY DOUBLOONS under it.** The user: "people should see the for sale now first... because doubloons also has its own tab".
- **The hourly stock is 5, was 7.** The user: "make them 5... the big one, which will be the main one... your highest one".
  - The rarest item is the big card. The other four sit two by two beside it (`Locker.bento`'s n == 5 case), so the block is even with no hole.
- **FPS: the shop's 3D cards are not the problem.** Measured in Play with Studio in front:
  - Shop shut: 15–16 fps.
  - REVOLVERS tab (12 live cards): 14–15 fps.
  - DOUBLOONS tab (same window, no cards): 16 fps.
  - So the cards cost about 1.5 fps, and only while the shop is open. The steady 15 everywhere comes from somewhere else.
  - Studio's Play reports `QualityLevel = Level21`, Studio's top quality.
  - The cards stay live unless the user still wants pictures.


## 2026-12-18: NO PETS, THE SWITCH INTRO, AND THE LOBBY EMPTIES FOR THE TOUR

- **The new grips are in.** The Grips.fbx import kept the same MeshId, so only the TextureId changed. `Revolver_Gilded` Body and Cylinder now use 137491922275525, and `Revolver_Jade` uses 115853849442340. The import itself is deleted. These are place-file changes, so the user has to save.
- **Pets are gone everywhere.** The user: "they're not adding anything, so you can remove them from the menu. Everywhere else, you can remove them."
  - Removed:
    - `Cosmetics.Pets` and the PETS kind, so the shop and inventory have no PETS tab.
    - The profile's `Pet` and `PetHat` fields.
    - The pet follow code in the client Wardrobe, and the pet/unpet actions.
    - The bots' pets.
    - The PETS builders in `util/CosmeticModels`, which now only builds hats.
  - Old profiles are cleaned when they load: `Pet` and `PetHat` are cleared, and the `Pets/<id>` Owned keys are removed.
  - The side menu's invite badge now says FREE HAT.
- **Pet rewards are now doubloons.** The user: "replace with 50 and 100 coin rewards". Daily reward day 1 (was the Mini Skull) is 50 doubloons, and day 4 (was the Pumpkin) is 100.
- **Invite milestones are now 1 friend → HALO and 5 friends → CROWN.** They were 1 Bat, 3 Halo, 5 Wisp, 10 Crown. With the pets gone, the two hats moved down to fill the gap. This was my call, not the user's.
- **The intro is a switch now.** The user: "since it's lights on, you can have like it's a switch. It pulls down, then lights out, and then the sign comes out. No need for the skeleton and everything."
  - The scene: a green museum wall and a lit sconce, with an old knife switch on a slate.
  - The beats:
    - 0.6 s: a tug at the handle, and it sticks.
    - 1.2 s: a harder, shaking pull.
    - 1.5 s: the blades snap out of their clips with sparks, and the lever bounces at the bottom.
    - 1.9 s: a beat with the lever down and the lamp still on, then the lamp flickers, using the blackout's power-down sound.
    - 2.45 s: dark.
    - 2.85 s: the LIGHTS OUT sign drops in on two chains, bounces up and down (never rotated), and is the loading screen, with LOADING at its foot.
  - The graveyard, the falling map and the archaeologist are deleted.
  - The camera looks along the wall from the side. Head-on, the lever's swing out of the wall barely read.
  - The opening's clock now counts a frame for at most 0.1 s, not 1/30 s. It treats any frame under 0.25 s as steady, not 0.12 s. The dark always runs. At 1/30 s and 0.12 s, a ~12 fps PC played it at half speed and held a black screen for seconds.
  - The sign is parked off the top until it drops. On the first frame it was shown, it drew at the top-left corner.
  - `PreviewAt` on the script still freezes a frame for checking.
- **Lobby skeletons go on the tour.** The user: "when a round starts, every other skeleton in the lobby should disappear if I'm staying, but they stay with me".
  - `Night.run` takes the lobby walkers out (`Bots.lobbyClear`), and the tour's bots reuse their names. `Night.backToLobby` already brought tour bots back to the lobby afterwards.
  - If a tour can't start (fewer than 2 players), the walkers go straight back.
  - Checked in Play: during a tour, `LobbyBots` is gone and the tour's bots carry the walkers' names. The return at tour end was not watched.

## 2026-12-18: PHOTOGRAPHS, NOT 3D, ON EVERY CARD; PACK PRICES; A MURDERER PASS

- **Every card is a still photograph now.** The user: "we stopped using the 3D models. I just use the old photos... that might be contributing to the low FPS... And also when I move and they flicker, I don't like that too... for the daily, everywhere else, let's redo."
  - Since 2026-12-17 each card had shown the thing itself, live in the world behind a hole in the page (`Wardrobe/inspect`). The models followed the camera a frame late, so they flickered whenever you moved. That code is deleted: `inspect.luau`, `model.luau`, Locker's holes in the page, `openPaper` and the item view's hole.
  - The shop, the inventory, the wearing column, the item view, the daily rewards and the invite prizes all use `Wardrobe/picture`. It is now one ImageLabel cut from a sheet (`config/ItemIcons`).
  - **How the photographs were made:**
    - Each one is the card's old ViewportFrame picture, the "old photo", taken in Play on black and again on white.
    - The difference between the two gives a clean see-through edge.
    - Each photo is trimmed and fitted 10 px inside a 256 px cell.
    - The Crown's frozen orbiting gem is cut out, and the Halo gets a soft glow.
  - All 31 photos fit on two 1024 sheets, `to import/Icons/ItemIcons1.png` and `ItemIcons2.png`, so the whole set is two uploads.
  - `ItemIcons.Sheets` holds their ids. While an id is 0, those cards show no picture.
- **Pack prices: the decoy.** The user: "drop treasury to 699 to have 499 as the decoy".
  - VAULT goes from 449 to 499 Robux (still 9,500). TREASURY goes from 999 to 699 (still 22,000).
  - Research (Forsaken, MM2 gem prices) put the old ladder in line to a little cheap.
- **Murderer pass: 99 Robux** (the user picked it). It's a developer product that guarantees you are the murderer.
  - How several buyers in one server are settled waits on deeper research ("what do the other games do research deeply").
  - Settling them at random among the buyers is ruled out: it would make the purchase a paid random item.
- **TREASURY: 17,500 doubloons at 699 Robux.** The user: "treasury 17,500 coins, right?". It was 22,000, which at 699 bought a Godly plus a Legendary. 17,500 is just over one Godly and still the best value per Robux by far.
- **Murderer pass research (2026-12-18), for the user to approve before it's built.**
  - The user's direction: buyers go in order, fastest first. Nobody is told who paid. When the next tour is already taken, the button says your booking would be for a later tour. It must be safe from exploiters. It must not get boring, and the price shouldn't rise to keep it in check.
  - What other games do:
    - Most sell chance boosts, which count as paid random items. Examples: Survive the Killer, Flee the Facility, BEAR, Flicker.
    - Forsaken and Pillar Chase use points: whoever has the most becomes the killer.
    - Among Us mods reset a player's chance after a turn to prevent back-to-back turns.
    - The GMod TTT pointshop caps passes per round and limits how often one player can buy.
    - No game publicly states what happens when several people buy a guaranteed role.
  - Proposed rules:
    - No two paid tours in a row: a normal tour comes between them.
    - At most 2 bookings waiting per server. With both taken, the button shows "BOOKINGS FULL".
    - One booking per player at a time.
    - A booking is a credit saved on the profile. It's spent only when that tour starts with the buyer as murderer, comes back if the tour is voided, and follows the player to another server.
    - The buyer's free chance resets after their tour.
  - Security:
    - Grant only in ProcessReceipt, keyed on the purchase id and saved before PurchaseGranted.
    - A receipt can't be refused, so a purchase that arrives after the slot is gone still becomes a saved credit.
    - The client sends one argument-free request. It's rate-limited, and the server checks eligibility and prompts with its own product id.
    - The murderer is picked only from server state.
- **Item effects on the picture cards, researched.**
  - Roblox released `ParticleEmitter2D` (UI particles) on 2026-12-09. It is present in this Studio.
  - Tested in Play: a tinted copy of an icon under a UIGradient stays inside the item's outline.
  - GUI images can't be brightened, so a white shine needs white silhouettes: one more 1024 sheet (`ItemMasks`, 128 px cells).
  - Plan:
    - Shimmer: VIKING and JADE get a shine sweeping over the silhouette.
    - Sparkles: HALO, CROWN and SOLAR get star sparkle particles.
    - GLACIER gets falling snow particles, and OBSIDIAN gets rising ember particles.
    - Rare items get a soft glow behind them.
    - The CROWN's gems orbit as small images.
    - The propeller and the candle flame use a few-frame flipbook.
    - Effects run only on cards that are on screen and stop when the window shuts.
  - Ruled out:
    - ViewportFrames: particles don't draw in them.
    - VideoFrame: no transparency, and at most 2 videos at once.
    - EditableImage: needs ID verification, plus a memory budget.
    - CanvasGroup: memory, and it goes blank on phones.
- **THE MURDERER BOOST, not a booked turn (2026-12-18).** The user: "Should we just solve the chance one still same price? This one is becoming a real problem." A boost has no queue to settle when several people buy.
  - It costs 99 Robux and gives **x5 your tickets in the draw, every tour until you are the murderer**. Then it's spent.
  - Simulated over 20,000 tours with 10 players: a buyer waits 3.5 tours on average instead of 6.4, with 25% on the first tour instead of 8%. Everyone else's wait barely moves, and rotation still guarantees every player a turn.
  - Only one boost can be held at a time.
  - It's saved on the profile (`KillerBoosts`, the old unused field), so it follows you between servers and through tours you sit out.
  - A sure turn from an invite milestone doesn't spend it.
  - Code: `services/Night/boost`, `Night/odds`, the Shop receipt, and `RoundHud/boost` for its window. Config: `config/Night.Boost`, where `product` stays 0 until it's made.
- **Roblox's paid random items rules, met.**
  - The odds are shown before buying: the window says "YOUR MURDERER CHANCE NEXT TOUR  11% -> 38%", live.
  - While a boost is held, the chance card shows the boosted chance, and a gold "x5 BOOST ON" chip.
  - Checked in Play: the 38% promised was exactly the chance once the boost was held.
  - The boost is offered only once PolicyService says paid random items are allowed for that player ("BoostOnSale"; unknown counts as restricted).
- **Cheat-proof.**
  - The client sends one argument-free ask, rate-limited to one every 2 s.
  - The server checks the product, the profile, the policy and one-at-a-time, then prompts its own product id.
  - It's granted only in the one ProcessReceipt, once per purchase id, and saved before PurchaseGranted.
  - A receipt can't be refused, so one that arrives anyway is kept.
- **Item effects on the cards, built (`Wardrobe/effects`).**
  - Shine sweeps over the item's own outline: VIKING, JADE, MIDNIGHT.
  - Snow (FROST, GLACIER), embers (both OBSIDIANs), glints (SOLAR, CROWN) and sparkles (HALO) are Roblox UI particles with the in-game sparkle and fire textures.
  - Glow behind SOLAR and behind the CANDLE's flame.
  - Moving pieces: the PROPELLER CAP's blades spin (narrowing and widening about the hub), the CANDLE's flame flickers and leans, the CROWN's four gems circle it and pass behind, the HALO floats.
  - The blades and flame are lifted out of the photographs, so ItemIcons1/2 were rebuilt (only those two cells changed). A third sheet, `to import/Icons/ItemFx.png`, holds the outlines, glow and pieces. **Upload all three together.**
  - Only cards you can see move. A shut window, a card scrolled away or a faded card stops, particles included. Particles stay clipped inside the scrolling lists (checked in Play).
- **Roblox ads (researched 2026-12-18; nothing built yet).**
  - Roblox is rolling out **pre-roll ads**: a skippable video while a game loads, for some phone players in free games, starting 2026-12-15. Creators can't opt out, and games get 70% of the revenue.
  - Games that drop joiners straight into live play get them from **2027-02-15**. A player still watching one has `Player.Presence == Loading`, so the server must not count them for a tour, the murderer draw, AFK, the intro or the daily popup until it's `Connected`.
  - **Decided 2026-12-19: no change.** The user: "because our game is round based, it's okay if they watch an ad and then land whenever." A player watching an ad simply joins the next tour, as any late joiner does.
  - Rewarded video (AdService) is optional. It needs 2,000 monthly visitors. The reward must be a developer product, never random, and it can't touch the boost.

### Robux products: regional pricing, no trading (2026-12-19)

- **No trading or gifting**, so on Creator Hub's "Protect your revenue" prompt the answer is "My experience does not allow trading or gifting". Regional pricing stays **on**. It's only risky in games where a cheaply bought item can be passed to someone in a dearer region. (`controllers/Gift` and `services/Monetization/gifts` are template leftovers that never start.)
- **Prices come from Roblox, not from the code** (`client/ui/Price`). Under regional pricing a player may pay less than the Creator Hub price (never more, never under 30% of it). So the shop and the boost window ask `MarketplaceService:GetProductInfoAsync(id, Enum.InfoType.Product).PriceInRobux` from the client once a session, and show the config price only until the answer arrives.
- **Pouch is 59 Robux** (the user's call), still 800 doubloons.
- **Free trials are for game passes only.** We have no passes, so there's nothing to turn on. A 2x doubloons pass is the one that would suit a trial; it was offered, not decided.



## Shop, inventory, rewards and invites: less friction (2026-12-19)

The user, on screenshots of the shop, item view, packs, daily rewards and inventory:

- **Packs open Roblox's prompt on the first press.** No in-game confirm page in between ("now you're giving people more time to think"). Pack Robux buttons are bigger (banner 210x64, rows 150x50 or 116x44); the packs' column is half the window so the amounts are never covered.
- **Item BUY is one press**, a big green `BUY 1,400` with the coin. The old "sure?" second press is gone.
- **The item view is a landscape window up to 820x540**: a square photograph down the left (up to ~450 across, twice the old one), the name, one line and the one button on the right. The words matter less than the picture. It sits 14 px low so its rarity tab clears the window title.
- **Effects play on the small grid cards** (snow, embers, shine), faded/not-owned ones too, "that's what's going to guide me to the intrigue to click it".
- **Daily rewards open after the player's first tour**, back in the lobby, never on join (players were joining as a round started). This follows the research: show the reward after the player has had the core loop (Roblox's Engagement Rewards package has `isHiddenOnJoin` for this; DevForum and RoWatcher say a reward shown at join is dismissed unread). The window is bigger (940 wide, 204-tall tiles).
- **Invite prizes count only friends who JOIN from your invite**, each claimed once (`Crew.Claimed`):
  1 friend: Halo; 3 friends: 1,500 doubloons; 5 friends: Crown; 15 friends: a x5 murder boost.
  The "sure murderer turn" is removed everywhere (odds, Night, HUD).
- **Inventory**: the column heading and the chip on a worn item say **EQUIPPED** (green, bigger chip); items not yet owned show greyed with a red **IN SHOP** chip, so they never read like the shop's own cards.
- **The inventory pad has an invisible wall at its back** (`InventoryBack`, Lobby service): walking backward on the pad no longer walks you off it and closes the inventory.
- **Coin heaps are renders**, not drawn piles: six heaps of the lobby's own doubloon in Blender (Handful, Pouch, Chest, Hoard, Vault, Treasury), each a clear step bigger, the top three with gold bars and gems, lit like the user's pick ("that realistic one... I like that lighting, how they're shaded"). Sheet: `Desktop/Roblox Assets/Skullduggery/to import/Icons/CoinPiles.png`, id in `config/ItemIcons.PilesSheet` (0 = the old drawn heap until uploaded). Used by packs, daily coin days (Handful), the invite's 1,500 card (Chest) and welcome back (Pouch).

- **Coin heap sheet uploaded** (2026-12-19): `ItemIcons.PilesSheet = 101049946521096`; the old drawn coin stacks (`Locker.heap`) are deleted.
- **Purchases tested by the user**: the Robux prompts come up and a murder boost raised the shown chance. Audit (2026-12-19), every path decided on the server: packs and the boost are granted only in `ProcessReceipt` by product id, once per PurchaseId, saved before granted; item buys check price (server config), the player's own stock and ownership; daily, mission and welcome-back claims use the server clock and saved state; coin pickups check the coin was dealt to you and is in reach; the test panel only listens in Studio. Known limit: invite milestones trust Roblox's referral (`ReferredByPlayerId`), so alt accounts could farm them, capped at `maxBrought` and each prize once.

## Loading screen: LIGHTS OUT and the running skeleton (2026-12-19)

The user: "just have it say lights out? And then it like dims in and out. Then a skeleton runs across the screen while it's loading... remove the switch going off"; then "use our real skeleton model... like the meme... smaller size as it runs, it gets bigger"; "from left, far left of the screen to right".

- Dark screen, **LIGHTS OUT** up top dimming and coming back every 1.6 s, LOADING ticking under it. The knife switch, sparks, sounds and hanging sign are gone.
- **The game's own skeleton** (`ReplicatedStorage.Characters.Skeleton`, copied by `services/Bodies` into `ReplicatedFirst.LoadingSkeleton` at server start, so a joining client gets it first) in a ViewportFrame, its run animation at 1.5x, sprinting out of the far distance at the screen's left edge, across and out past the right, getting huge as it passes in front of the words; then again. Its path moves steadily across the screen while closing in (a straight 3D line stayed at the left edge till the end).

## Shop and loading tweaks (2026-12-19, later)

- **Pack amounts are the headline**: the user, "the amount of doubloons you get here, they are so small, it looks and feels scammy". Each row: the name small, `+9,500` in big gold numbers with the coin. The TREASURY banner reads top to bottom: name, big heap, `+17,500` large, the button. The packs' column is 56% of the window.
- **TODAY has no doubloon packs** ("doubloons has its own page. Doesn't make sense to have them squeeze"): only FOR SALE NOW.
- **Closing the shop or inventory with X steps you just off its circle**, facing out ("it should kick me off the red circle... when I try click shop again to open, it doesn't work"). Pressing SHOP or INVENTORY while already on the circle with the window shut (say another window took over) opens it.
- **The loading skeleton runs both ways**: left to right, then right to left ("make it run also in the opposite order"), with the skeletons' own bone rattle (`rbxassetid://109913671094159`, controllers/BoneSounds' walking loop) getting louder as it nears, quiet between runs.
- **Invites**: kept on Roblox's own referral (`Player:GetJoinData().ReferredByPlayerId`, set by Roblox when a friend joins from your invite and not something a client can send to our server); our side already tracks it: each joining friend counts once ever (their `Crew.Counted`), at most 25 pay, each prize once (`Crew.Claimed`).

## Records, the clue's rhythm, the X (2026-12-19, later still)

- **53 record missions over 11 records** (config/Rewards.Missions; the user: "come up with really good records that make sense. About maybe 50 of them... do 1 tour, [claim], do 5 tours"): one step shows per record, and claiming it brings up the next. Go on tours (1, 5, 15, 40, 100, 250), Win tours, Make it out alive, Be the last guest standing, Shoot the murderer, Murder as the murderer, Win as the murderer, As a ghost call the victim, As a ghost name the murderer, Pick up doubloons on tours, Earn doubloons. Records you can claim sort to the top; finished ones go to the bottom. The six new records (Survived, LastGuest, MurderWins, Calls, Named, Picked) are kept in the profile but not written to the leaderboards' ordered stores.
- **The clue comes every other stop** ("if you're told in round 1 you're not told in round 2... again in round 3"): stops 2, 4, 6, each showing the room just left.
- **The clue finishes before the walk** ("let's have the Murderer stood over there finish first completely. Then we segue"): the close-up is held to its end, then dips to black (0.35 s each way) and comes up on the whole map. The old zoom-out is gone. The Curator says the clue alone, then "Next stop" as the walk starts.
- **X buttons**: the X keeps its size on screen however small the window is fitted, so the item view's photograph and the Rewards/Records tabs are now placed from the X's real size, not a fixed offset.

## The name, and a quiet Curator (2026-12-19)

- **The game is LIGHTS OUT AND MURDER** (the user: "name the game lights out and murder"). The loading screen shows it on two lines: LIGHTS OUT dims and comes back, while AND MURDER stays lit in blood red (#B3242F). The role card's back stamp reads the same, at 32 px to fit the card. The Roblox experience name itself is set on the Creator Dashboard by the user.
- **The Curator types silently** ("Don't play the text sound... on larger FPS it's just very annoying to hear that sound consistently"). This applies to his tour lines (Night/hud) and his lobby lessons (Arrival/guide).
- **The loading skeleton runs right to left only** (2026-12-19, the user: "remove the skeleton that runs from the left to the right, keep the one that runs from right to left, but just have it keep its timing"). The left-to-right lap is still counted, with the skeleton hidden and silent, so the right-to-left run comes 3.3 s in and every 6.6 s after.
- **The Curator's voice is back, sparing** (2026-12-19, the user: "it can beep every other time, not on every [letter]... It can beep where it's pleasant. You can research"). Researched: dialogue blips play every Nth letter, skip spaces and punctuation, and vary pitch a little. StorkTalk.voice beeps on every other letter, never on a space or a mark, and never within 0.11 s of the last beep. Beeps are timed on the typing's own clock (45 letters a second), not by frames, so a slow or a fast PC sounds the same: about 7 beeps a second, measured at 11 fps. This applies to the tour lines and the lobby lessons.

## The Skull Club and private servers (2026-12-19)

- **SKULL CLUB** (the user: "I want the subscription thing... Push Roblox subscription so we make cash"). The subscription is EXP-2391623157126660573: 199 Robux a month (you get 140), product type Currency, regional pricing on. Its Creator Hub description and config/Club must promise the same things:
  - +4,000 doubloons for every month paid. services/Club adds them only once Roblox's payment history says PAID, once per month. They wait in a Welcome-Back-style gift window (CLAIM).
  - x2 doubloons from every tour (services/Night, after the Crew bonus).
  - A gold [SKULL CLUB] tag before your name in chat (controllers/Club).
- **Where it's sold.** First card on the shop's TODAY page (the Bloxburg and Slap Battles way: the subscription is the first offer in the shop; it reads MEMBER once you are). A gold SKULL CLUB strip under the side menu, a strip rather than a seventh card because the icons are the user's 2x3 sheet. Once a visit, "SKULL CLUB MEMBERS GOT +N MORE" on the tour's pay card. Never popped up on arrival.
- **Testing in Studio.** Set workspace "ClubTestId" to "EXP-0" during Play (Roblox's test subscription: active, three paid months); clear it to go back.
- **Private servers.** The user turns them on in Creator Hub (Audience > Advanced Settings), at a low price ("10, so there can be many"). A quiet "OR GET A PRIVATE SERVER" link beside INVITE FRIENDS opens Roblox's own prompt (PromptVIPServerPurchase). Tours fill with bots, so a small private server plays.
- **Buttons that sell must shine** (the user, same day: the Skull Club strip "not attractive at all... I couldn't tell it was something that was supposed to be clickable"; the private server link "has to also glow"). Both are now Paper.shiny: the purse's gold bar with its glint, a soft gold glow, a ring of light pulsing out every 1.5 s, and a grow on hover. The side menu's has the doubloon on its end and a green JOIN badge. The invite window's is a gold PRIVATE SERVER button with "OR GET YOUR OWN" over it, beside INVITE FRIENDS.

- FPS readout live again FOR NOW (2026-12-20): DebugStats LIVE_TOO=true so the user can compare phone against PC in the published game; set it back to false before going public. Measured in Studio the same day: 3D weapons/hats cost nothing; Studio's test client is forced to quality 21 (Studio's saved settings), which explains Studio's choppiness; the Roblox app itself is on Automatic, so live FPS still needs measuring with the readout.
- 2026-12-20 (published playtest): **dead bots become ghosts too** ("Ghosts should be able to see other ghosts"). Tours fill to 8 with bots and a dead bot's body used to be deleted, so a player alone with bots never saw another ghost. Now services/Night/ghosts `makeBot` gives it the ghost look and moves it to workspace.NightGhosts (never NightBots, so nothing takes it for a guest); the server drifts it in a slow ring 7 studs round the guests, a ghost's height up, facing them, and jumps it along to the next room. Ghost screens show it like a player ghost (glow + name); the living never see it. The ghost look writes LocalTransparencyModifier only on change now (it wrote every body every frame). **SIT OUT is called LOBBY on screen** (card LOBBY, strip LOBBY: ON/OFF, pill "STAYING IN THE LOBBY"); behaviour unchanged. Night/hands no longer errors on a kit whose body was destroyed mid-tour. Skull Club hidden live because Roblox reports it IsForSale=false: switch it on in Creator Hub. Dev products (5 doubloon packs + Murder boost) all on sale.
- 2026-12-20: **matchmaking nudge only** (the user: "ideally, several people, and the game is about to start. Those are the ones we now want to fill. Then as more people join, we remove the bots"; no bot servers, no teleports). services/Matchmaking sets the Custom Matchmaking server attribute **TourSoon** (boolean) true while a joiner would land in time for the next tour: Waiting, Intermission with >= 8 s left, Ending, and Playing once the tour is Over or 4 or fewer guests are alive (its last stops; about 100 s before the next tour, measured over two tours in Play). Also on workspace for Studio. Bots already step aside: each tour takes 8 minus the players present. **Creator Hub settings** (Configurations > Custom matchmaking): server attribute `TourSoon`, Boolean, default false; custom signal "Tour starting soon", server categorical, compare to constant `true`, weight **8**; Occupancy **6** (fuller wins among starting servers; bots aren't players); Friends **30** (more than every other weight together, 26, so friends still land together); the rest default. Research report: Desktop/Roblox Assets/Skullduggery/Thumbnails/reports/Roblox round matchmaking and quick join.md.


- 2026-12-21 (after the 3-persona playtest review, docs/skeleton/research/playtest-2026-12-20/): the user's agreed list, built in this order.
  1. **VOTING**: only a click/tap counts (hovering no longer votes; reverses 2026-12-08). A very clear **SKIP VOTE** button; no pick at the lock = skipped. Prompt "POINT AT SOMEONE TO PICK THEM". The most-voted is still shot even if others skip (no minimum); a tie is still the coin flip. Only real votes count in the credits. ONE countdown: the big round 3-2-1 goes; the top timer counts to the lock and pulses red on 3-2-1 with the ticks. The sight picks the skeleton actually under the crosshair first.
  2. **BOTS VOTE ON THEIR OWN**, not as one group (BotRead rolled per bot, not once for all): biggest weight on whoever stood by the body, some clue, some random. Bots never vote a player on their first tour in rooms 1 and 2. Rarely (not every vote) one bot says its reason in chat.
  3. **TIMING**: blackout with no kill ends at 8 s (was 20); lobby 12 s (was 16); intro cutscene 10 s (was 14, keeps the rooms shot); role card 6 s (was 7).
  4. **GHOSTS**: no eye and no WATCH YOUR BACK for ghosts (reverses 2026-12-07); a funny ghost line instead. Ghosts get the top-down body shot. PREDICT says when it opens while shut. Ghosts follow the ring during the vote.
  5. **WORDS**: end card "THE MURDERER GOT AWAY... BUT YOU SURVIVED" (not YOU LOSE + survived); simpler room names DINOSAURS, EGYPT, SPACE, CAFE, STOREROOM, OCEAN, BATHS, VIKINGS, FOYER; "Next stop: SPACE!" with no "the".
  6. **CLUE WHEEL** (replaces the every-other-stop clue): at the start of every vote a wheel spins by itself (nobody presses), CLUE or NO CLUE, about 30% clue (the user: "clue should be rare"). On CLUE, a random one of those that can be given: THE MURDERER STOOD HERE (same look as now, a spot on the map, this room before its lights went off), THESE MOVED IN THE DARK (only when at least 3 moved), THE MURDERER WAS NEAR YOU / NOT NEAR YOU (each guest their own; the murderer a fake). Pinned for the rest of the vote. No flash photo, no colour chips, no other clue types. Bots wander in the dark sometimes (so "moved" works).
  7. **INSTRUCTION TEXT**: a plain bold font with a thick black outline (like the user's reference screenshot); ransom letters only for big moments.
  The user: "Don't touch anything we haven't talked on for sure."


## 2026-12-21 (later): the cylinder, before the vote; Play test of the agreed list

The user, on the first test: "The no clue or clue should be there before now voting opens. So people
start voting with a clue or without it. Also make it seem more like an actual barrel of a gun."
- THE CLUE CYLINDER spins in the STANDOFF (ring stage), once everyone is in the ring: ring now lasts
  0.6 + Clue.spin 3.2 + Clue.show 1.4 = 5.2 s. The clue card comes Clue.reveal 0.7 s after it lands,
  still in the standoff; the vote (17 s, unchanged) opens with CLUE / NO CLUE known. Each stop is about
  4.6 s longer than before. The Curator says the clue's line + "Revolvers out!" as the vote opens.
  Bots vote one second into the vote.
- It looks like a revolver's cylinder from behind (controllers/Night/clue): steel drum, six chambers,
  brass rounds with primers in the CLUE ones (2 of 6, in proportion to the 30% chance), the rest empty
  holes, stop notches on the rim, a centre pin, and a red hammer notch on top. The drum turns with a
  click each chamber and slows to a stop; the chamber under the notch jumps. The words under it
  (CLUE? -> CLUE! / NO CLUE, and BULLET = CLUE  EMPTY = NO CLUE) never turn.
- Bots' chat lines now match the clue they read (stood / moved / near each have their own lines; one
  had said "right where the clue said" for a MOVED clue).

Play test (Studio, 1 player + bots), checked: intro 10 s, role card 6 s, blackout ends early on a
kill, the plain bold stage words and Curator lines, SKIP VOTE (X turns it red, VOTE SKIPPED), click to
PICK (PICKED: NAME), the sight picks the skeleton under it, one clock to the lock, the shot fires with
skips around it, the cylinder spin + land (CLUE and NO CLUE), the MOVED and NEAR cards, a bot's chat
bubble, room names (VIKINGS, OCEAN), no new console errors. Not yet seen in Play: the ghost line,
ghosts moved along to the next room, the YOU SURVIVED end card, first-tour protection, bots keeping
still in the dark.

Ghost-side Play test, same day (the test panel's dieNow): in the dark a ghost gets "SHHH... THE
MURDERER'S AT WORK. A NEW GHOST FRIEND SOON?" and no eye; PREDICT reads AFTER THE LIGHTS in the dark
and PREDICT [B] again after; a ghost is moved along to the next room (checked: ghost and tour both in
DinoHall at the settle) and gets the top-down body shot there too (BATHS, stop 2: the black screen is
fixed); in the vote a ghost auto-follows a guest in the ring (WATCHING ...) and sees the cylinder. The
YOU SURVIVED end card checked with a result message sent to the one screen ("The murderer got
away... but you survived!"). Bots in the dark: 3 still / 6 moving one stop, 5 / 4 the next (the
murderer always moves): about 60% keep still, as set. First-tour protection not seen in Play (bots
only vote bots in a Studio test with one player on a later tour).

- 2026-12-21 launch: the user qualifies for all ages through the highly-engaged-players route ("I can pass the all ages by just having the highly engaged players. So don't push the premium plus gimmick"). Never suggest Premium/Plus for it again. Ads paid with their Safaricom M-PESA GlobalPay Visa (a debit card), budget about 2,700 KES.


## Analytics funnels, Premium and the 2X DOUBLOONS pass (2026-12-21)

- **Funnels before launch** (the user: "funnels to track the onboarding process... a separate funnel to track... stuff that they do in game... purchases, how many times they're opening, but why they're not purchasing"). services/Analytics sends everything from the server (Roblox counts no events from Studio or clients; Studio prints them as `[S:Analytics]` instead). 7 of Roblox's 10 funnels:
  - **First session** (onboarding, once per player, only for players with under 3 tours): Joined, Loaded (load time), In the lobby, First tour started (watched first / straight in), Intro, Role card, Mingle, First lights out, First vote, First tour finished, Result card, Back in the lobby, Second tour started/finished, Third tour started/finished. Device on every step.
  - **Tour** (each tour): Started, Role card, Mingle, Stop 1, Stop 2... How it ended is the TourFinished event, not a step: Roblox counts a skipped step as done, and tours vary in length.
  - **Shop**, **RobuxOffer** (Packs / SkullClub / MurderBoost / DoublePass / PrivateServer: Seen, Prompt opened, Bought), **Invite**, **Rewards**, **Inventory**.
  - **Why events**: Left (where: loading / lobby / tour stage; as alive / ghost / watching; tours this visit; value = minutes), PromptClosed, CantAfford, Died, Vote (murderer / wrong / no pick), TourFinished, WatchedTour, SitOut, Predict, Fps (device, lobby/tour, at 2 and 10 min), ShopTab, FriendJoined, JoinedFromInvite.
  - **Economy**: every doubloon in (Gameplay tour pay + pickups, TimedReward, Mission, WelcomeBack, Invite, SkullClub, IAP packs) and out (Shop, by item).
  - The client says only what the screen knows (ui/Track -> services/Analytics/track: checked against lists, 40 a minute at most). One hook in ui/Windows covers every lobby window's opening.
  - Tested in Play: the whole first tour in order, Shop Opened/tab/offer seen, pack Prompt opened, PromptClosed on Escape. Not tested live: Left, purchases going through, invites (Studio can't).
- **Premium x2 and the 2X DOUBLOONS pass** (the user: "premium players get X2 doubloons... we also make a game pass for it"). Each adds one more lot of the tour's pay on top of the others and of the Skull Club (superseded below: Premium x1.5, cap x3), lines "Premium x2" / "2X Doubloons pass" on the result card. config/Night.Double { pass = 0 till the user makes it, robux 199 shown till Roblox says, premium = true }. The pass's card heads the shop's DOUBLOONS page (the Skull Club card's look, the coin chest, OWNED once yours); hidden live while the id is 0. services/Shop/pass owns "DoublePass". Icon: Desktop/Roblox Assets/Skullduggery/Passes/2x Doubloons Pass.png (the game's own coin hoard render).
- Keep selling the Skull Club rather than giving it to Premium: a subscriber pays 140 R$ a month for sure; Premium payouts are small for a new game.

- 2026-12-21 (later) **Premium is x1.5, not x2, and nothing stacks past x3** (the user: "Premium players can get 1.5x... That's too much. So when they stack, it's only 3x"). config/Night.Double = { pass = 2129470545, robux = 999, premium = 0.5, most = 3 }. Pay: the Skull Club adds one lot, the 2X DOUBLOONS pass adds one lot, Premium adds half a lot but only up to 3x the base (so Club + pass + Premium = 3x, Premium alone = 1.5x). Result-card lines "Skull Club x2", "2X Doubloons pass", "Premium x1.5". The pass is "x2 doubloons", id 2129470545, 999 R$ (the user's price). Tested in Play: Club + pass paid 90 for a 30 tour.
- **Kills felt late in Studio**: Studio ran the server and the client on one PC (server 29 Hz, client 17-30 fps, ping about 250 ms). The real bug: client and server stab cooldowns were both 0.6 s, so network jitter bunched two swings and the server dropped the second. Server cooldown is now 0.6 of the client's, and the murderer hears the stab sound at once when the target is in range (the server's "stabHit" no longer plays it twice).
- **Skull Club chat tag checked in Play**: a member's chat lines read [SKULL CLUB] in gold before the name (TextChatService.OnIncomingMessage). It is chat only, no tag over the head, which is all the shop card promises ("[SKULL CLUB] TAG IN CHAT").
- New Skull Club subscription cover: Desktop/Roblox Assets/Skullduggery/Passes/Skull Club Cover.png (512x512, the skull doubloon on the coin hoard, crimson burst, LuckiestGuy gold title), made with the same PIL recipe as the pass icon.

- 2026-12-21 (night) **Second map: THE FOREST, and a map vote** (the user: "make everything outside... surrounded by buildings and stuff... hedges, boulders"; then "the tent designs are bad... check other stuff... for voting show two pictures and people click the map they want, the shape of the openings should not always be square or rectangle, and no water bodies if they are fake blue patches").
  - config/Maps registers each map (Museum, Forest): label, place line, layout, first room, intro rooms, travel-map image, vote `picture`. The workspace attribute "TourMap" picks tonight's map; Night, curator, Doubloons, Rounds, the intro, HUD, reveal, travel map and clue map all read Maps.current()/Maps.ofRoom(). Room names are unique across maps; util/MuseumAreas unions every map's rooms.
  - The forest (config/ForestLayout + services/Forest, built in code from the jungle kit, night-recoloured, at 4400,600,2300): 9 open-air clearings 3x3, Campfire first. Hedges (kit bushes in two rows), cave mouth (rock mound, dark mouth), giant tree (scale 1.5), stilt huts, watchtower (Lookout_01 at 1.35), cabins, gourds, ferns, the OLD WELL.
  - Clearings are organic, never boxes: a superellipse outline with lobes, full width at the gates; ground is a triangle fan, the invisible walls follow the outline edge.
  - No water anywhere: the stream became the OLD WELL (stone ring, dark shaft, roof, crank, bucket). Never fake blue patches for water.
  - Tents redone as A-frames: canvas sides, shaded back, dark inside, flaps, ridge and door poles, guy lines and stakes (red, olive, tan canvas).
  - Solid props a guest could be put in (fire pit, well) get an invisible CanCollide+CanQuery solid; the outer ground is CanQuery false so nobody is placed outside a clearing.
  - Lighting: MuseumLighting's "forest" zone applies TourLighting then ForestLayout.Lighting (brighter ambient, exposure +0.55) so the clearings read at night.
  - **The vote is two pictures to click**: in the lobby during the countdown a strip at the bottom shows a paper card per map (photo, name, vote count); click one (VoteMap remote, services/MapVote); yours gets a gold edge and YOUR VOTE; click the other to change. Most votes among the round's players win, a tie or no votes by coin toss. The lobby pads were removed. Photos: Desktop/Roblox Assets/Skullduggery/Maps/Museum.png and Forest.png (1280x720) for the user to upload; set config/Maps `picture` to the ids. Until then the card draws the map's plan (ui/TourMapArt).
  - Tested in Play: clicked THE FOREST, the round started at the Campfire with TourMap=Forest; a full forest tour (kill, ring, clue wheel, revolver vote, travel map) ran with no errors.
  - Vote photos uploaded by the user: Museum rbxassetid://116476950986392, Forest rbxassetid://103958286004477 (config/Maps picture); checked on the cards in Play.
  - The vote cards sit in the middle of the screen, not at the bottom (the user, 2026-12-21).
  - Vote heading is a full-width dark tab (text 28), and each photo carries a vote-count tab, always shown (0 VOTES, 1 VOTE) (the user, 2026-12-21).
  - **The yacht replaces the forest** as the second map (the user, 2026-12-21). Player feedback said the
    forest didn't feel like a murder mystery. The S.Y. NOCTURNE is a 1930s motor yacht sailing at night,
    with nine rooms and terrain-water sea. The sailing is faked on the client. See yacht-map.md.
  - The yacht's exterior is built from real references (Nahlin, Talitha, Shemara) after the first pass
    "looked a bit AI" (the user, 2026-12-21).

## 2026-12-22: clues 40%, a first-timer's clue, drifting bot ghosts

- **CLUE 40% of the time** (was 30%): `config/Night.Clue.chance = 0.4`.
- **A first-timer always gets a clue on their first vote** (the user: "if there's any player who it's
  like their first time in the game, the first round should always have a clue"). If anyone in the
  tour has no tour finished yet (`Records.Tours == 0`, read through `Analytics.tours`), the tour's
  FIRST clue wheel lands on CLUE. It is never THE MURDERER STOOD HERE (the user: "the clue that
  doesn't give the most, like where the murderer was standing"): it's THESE MOVED IN THE DARK or THE
  MURDERER WAS NEAR YOU. The wheel still spins, so it looks like luck. In Studio, the workspace
  attribute `DevFirstTimer = true` pretends there's a first-timer (tried: first wheel `land=true
  kind=near newcomer=true`, the next an ordinary spin).
- **Bot ghosts drift and watch** (the user: they were "just hovering there... very obvious bots. Some go
  farther away, but still watching. Some higher, some lower... not too fast"). services/Night/ghosts:
  each dead bot gets its own ways. Two in five keep their distance (12-18 studs from the guests; 18 at
  most, so they stay out of the yacht's smaller rooms' walls); the rest stay near (5-10). Each has its
  own height (about 2-9 over a guest's middle), its own pace (3.5-7 studs a second, not the 22 of a
  player's flight) and restlessness (moves every ~3-11 s, a third of the time only a few studs:
  lingering). It always faces the guests, or one guest it has picked to watch. It replaces the single
  slow ring they all shared.

## 2026-12-22 (later): ghosts drift apart; the map vote waits

- **Bot ghosts no longer drift together** (the user: "all of them are drifting... in the same
  direction together from time to time... should be more randomized"). Each ghost floated round the
  guests' LIVE middle, so whenever the group moved, every ghost slid the same way at the same moment.
  Now each floats round its own `home`: where the guests were when it last picked a spot. When the
  guests wander more than 14 studs from that, it follows after its own pause (0.4-3.5 s), to a new spot
  of its own. If they change rooms (more than 45 studs), it goes with them at once. Measured with two
  ghosts over 15 s: they never moved the same way (mean direction cosine -0.19; 1 would be lockstep).
- **The map vote waits 5 s** after you're back in the lobby (`config/Rounds.VoteAfter = 5`; the user:
  "give them a few seconds... to get their bearings... then pop up the maps. Then they vote just as
  they're about to get in"). The vote pops in (a quick scale-up). With the 12 s intermission that
  leaves about 7 s to vote. Measured: shown 5.08 s after the return, with 6 s on the countdown.
  The clock starts when you can vote, so sitting out and coming back gets the same wait.

## 2026-12-22 (later still): the bots vote

The user: "the bots don't vote... let the vote go wherever they've clicked... all the other bots vote
[with them], except maybe one or two... it goes with the majority human vote... 90% of the time if
I'm the only one... only apply when it's up to 4 human players... 5 and above, just let them vote."
services/MapVote:
- The bots that will fill the coming tour (config/Night.Bots.fill less the players) vote one by one
  through the voting window. They start 0.6 s after the vote shows (Rounds.VoteAfter) and the last one
  votes a second before the round starts, so the counts tick up like a full lobby's.
- **Up to 4 players:** the bots vote with the players' majority. A players' tie is settled once, at
  random, and the bots back that map. All but 1-2 of them do (never the first two to vote); the odd
  ones vote the other map so it looks real.
- **One player on their own:** gets their map 9 times in 10. The 10th, the bots back the other map
  (rolled once per intermission).
- **No player has voted:** the bots lean to a map picked at random.
- **5 or more players:** the bots don't vote; the players decide.
- A bot that voted before the players changed their minds switches over one at a time (every
  0.5-1.3 s), never all at once.
- The map played is always the one with the most votes on screen (bots included), so what everyone
  saw is what is played; a tie on screen is a coin toss.
Tried solo in Studio (9 test bots), over 9 intermissions:
- the bots followed my vote, or leaned to a random map when I didn't vote;
- the 1-in-10 other-map case came up 3 times (luck: about a 3% chance);
- voting late, against the bots' lean, they came round one at a time (Museum 5 → 2, Yacht 1 → 8),
  and my map won.
Two or more players can't be tried in a one-player Studio test.

## 2026-12-22: rooms weathered (Egypt first)

The user, on the room photos (`visual-review/`): "everything feels so flat... like the AI look... especially
in stuff with rooms, like bricks... the Egypt one... some detail is missing." Review: `visual-review/REVIEW.md`.
Their calls:
- **Keep the lighting as it is** ("I like it. I think it works for the game").
- Do the corner shading and grime, colour variation (not position jitter) and wall depth.
- They import the rooms one by one.

**How (no image upload):**
- `tools/blender/weathering.py` bakes ambient occlusion with Cycles and adds floor grime, a shade per
  piece (a block, a tile, a plank) and mottling on big pieces.
- All of it goes into each mesh's **vertex colours**. Roblox multiplies a MeshPart's texture by
  the vertex colours an FBX brings in, so the shared palette texture stays as it is.
- A bake into an image was ruled out: one 1024 image for 19 rooms gives a wall about 70 x 70 pixels.
- Rules learned:
  - Big faces are cut into a 2.4-stud grid first (finer near the floor) so there are vertices to carry
    the shading. It goes coarser on its own to keep every mesh under 19,500 triangles.
  - Glyphs, lamps and ropes cast no shade: a glyph near one corner of a block smeared the whole block
    dark.
  - The mortar behind blocks and thin decor are never cut into the grid.
- `tools/blender/room_weather.py -- <Room> before|after|export` builds a room and renders it as the game
  shows it at night (each surface its own colour, evenly lit) from the Play photos' camera. Renders go to
  `visual-review/weather/`. Export writes `Desktop/Roblox Assets/Skullduggery/to import/Weathered
  rooms/<Room>.fbx`.

**Egypt wall depth (build_egypt):**
- The two sandstone bands (4.3-21 and 21.7-43) are now **blocks** in courses of 1.4: 2.2-3.8 long, 0.14
  proud of a darker mortar bed (`Egypt_Mortar`), with 0.1 joints. They are in `Egypt_Blocks` and
  `Egypt_BlocksHigh`, both walk-through (the greybox collides).
- The tomb front under the summit is blocked the same way.
- No blocks where they are never seen: behind the summit and behind each stair step.
- The glyph columns, the winged sun and the tomb front's glyphs sit on the block faces. The block
  borders stand out to 0.44, so they stay proud of the blocks.
- 214k triangles in 21 meshes, the largest 19,036. Checked by re-importing the FBX: every mesh except
  the glass, glow and anchor carries its colours, with open faces near 1.0.
- **Not yet seen in Roblox.** Confirm the importer keeps vertex colours on the first import before
  weathering the other rooms.
- **First import checked in Play (2026-12-22):**
  - Roblox keeps the FBX vertex colours: EditableMesh reads the same values Blender wrote.
  - The blocks and shading show in game (`visual-review/weather/Egypt_ingame_v1_*.jpg`).
  - Under the night light, the full-strength shading made the floor muddy and the stair treads nearly
    black. Upward faces now get no height grime and lighter AO (`UP_AO_*` in weathering.py). Re-exported.
- **Precise collision set by script does not reach Play:** the property reads Precise in Edit and
  Default in Play, and services/Museum warns. Fix: `AssetService:CreateMeshPartAsync(meshId,
  {CollisionFidelity = PreciseConvexDecomposition})`, then `part:ApplyMesh(src)` (keep its CFrame and Size).
- The old Egypt is parked as `ServerStorage.Skullduggery.Egypt_PreWeather` until the re-import is
  checked; then it is deleted.
- **Second import checked (v2):**
  - The floor is fine: brightness 40 against 45 before the weathering.
  - From the summit the stair reads well. From below, the risers were pure black (0 against 44 before):
    each riser sits in a corner top and bottom, so all four of its corners were dark. Big faces (over
    1 sq stud, not the mortar) now have their brightest corner lifted to 0.78 (`LIFT_*`). Joints keep
    their darkness.
  - The tomb front's glyph columns and winged sun (`Egypt_PyramidDecor`) still smeared the blocks
    behind them; `NO_CAST` now includes "Decor".
  - Re-exported as v3. Photos: `visual-review/weather/Egypt_ingame_v2_*.jpg`.
- **Egypt v3 final** (checked in Play: risers read as steps, no decor smear). `Egypt_PreWeather` deleted.
- **All rooms weathered, 2026-12-22 night:** `tools/blender/rooms_weather_batch.py <Rooms...>` (museum,
  one Blender run for many rooms) and `tools/blender/yacht_weather.py` (the yacht). Exports in
  `Desktop/Roblox Assets/Skullduggery/to import/Weathered rooms/`. Renders: `visual-review/weather/<Room>_batch1.png`,
  `Yacht_sheet.jpg`. Foyer left out on purpose (FoyerMirror is a reflected copy and must match).
  Wall depth (blocks) is Egypt only; the rest got AO, grime and colour variation.
- **Weathering fixes found on the way** (`weathering.py`):
  - `BURIED`: a corner under an overlapping strip (the Baths' ashlar joint bands, the yacht's porthole
    rims) baked black and smeared diagonally; it now takes the mean of the face's open corners.
  - Loose boxes (<= 6 faces) and faces the grid could not cut (`FLAT_SPAN` 6) take one even shade.
  - A mesh the builder already made over 20k tris (DinoHall_Skeletons 21,128; Cafe, Storeroom,
    TombTunnel, Space have some) is let through as before: the importer trims it, as it always did.
- **Still to do:** import the 10 files, Claude places them (solids precise via ApplyMesh, rest Box,
  TextureID = PaletteTexture for museum rooms), check in Play, save the place with Play stopped.

### Weathered rooms placed (2026-12-22)
- All 9 museum rooms (DinoHall, Space, Cafe, OceanHall, Baths, Viking, Storeroom, TombTunnel, LongGallery) and the Yacht are in, replacing the flat versions. Egypt v3 was already in. Foyer untouched (mirror).
- Museum rooms: `MuseumLayout.Modelled[name].solid` parts made PreciseConvexDecomposition via `AssetService:CreateMeshPartAsync` + `ApplyMesh` (restore CFrame/Size), the rest Box, TextureID = palette 138974986179618. Precise collision takes 6-230 s per room: place ONE room per execute_luau call with timeout 900 (three in one call hit the 300 s limit).
- Imports land far from the old room (236-452 studs); harmless, Museum places rooms by `<Room>_Anchor`.
- Yacht: the new import matched the old model property-for-property (Default fidelity, YachtPalette texture), so it was a straight swap (33 meshes changed).
- Checked in Play: DinoHall, Baths (caldarium clean), Viking (as dark as before, by design), OceanHall, Yacht Saloon. Saved as version 1154.
- Studio's Import Queue needs **Start Import** pressed; a staged queue imports nothing.

### Next event: El Silbón & Krampus (2026-12-22)
- The user: "the next event should be El Sibon and Krampus... drop some El Sibon and Krampus hats, guns and knives". El Silbón = the Whistler of Venezuelan/Colombian llanos folklore (tall thin figure, wide sombrero, sack of bones, the whistle: "if it sounds far, he's close"). On TikTok both are favourites of the "X vs 15 nightmares" animated battles (#elsilbonvsallnightmares, "Krampus vs. 15 nightmares").
- Poster (the user: focus on the items, "black silhouettes... with question marks"): Gemini (Chrome, the user's Google profile) with the skeleton sheet + an items reference (our knife, karambit, butterfly, revolver, hats); text added by `tools/event_poster.py` (Luckiest Guy from Roblox's own fonts). Six silhouettes: Krampus horn-karambit, chained bell revolver, horns hat (red); El Silbón sombrero, flute-handle dagger, bone-grip sack-charm revolver (blue). Files: `Desktop\Roblox Assets\Skullduggery\Event\Event thumbnail.jpg` (with the date) and `Lobby board art.jpg`.
- Recommended start: Sat 26 Dec 2026, 12:00 New York / 9:00 LA / 20:00 Nairobi (17:00 UTC), running to Sun 4 Jan (US winter break). Boxing Day: Christmas gift cards, everyone off school, Saturday peak.
- Lobby: `controllers/EventBoard` + `config/Event`. A NEXT EVENT stand in the middle between the spawn and the tree (posts on the lamp posts' circle, the conga ring clear): slate roof, brass plate, poster in a gilt frame with chasing marquee bulbs, DAYS/HRS/MIN/SEC tiles and NOTIFY ME (SocialService:PromptRsvpToEventAsync). It reads the Creator Hub event itself (GetUpcomingExperienceEventsAsync: title, start, thumbnail); until one exists it counts to `Event.Fallback` with a drawn title card and no button. First try on the south wall's west bay was rejected: behind the spawn and under the ivy.

#### Event items, Godly pass (2026-12-22)
- All six items rebuilt to the teaser silhouettes (`visual-review/event/items_vs_poster.jpg`): S-curve Krampus horns (tips flick out), sombrero tilted back 11°, Krampus revolver spikes + scroll guard + chain wrap with two big bells, El Silbón revolver saw-blade top + bone scroll guard + money-bag sack under the barrel, El Silbón knife = plain blade + one metaball bone (crossguard, handle, femur knob), karambit chain + bell.
- Glowing lines are separate `_Glow` meshes (Neon in Studio): karambit red stripes + ring, Krampus revolver claw marks + muzzle, El Silbón wind line + notes on knife and revolver.
- Effects (particles, sway, trails) are authored in Studio, not Blender.
- Scripts: `Desktop\Roblox Assets\Skullduggery\` event_godly.py, Revolver skins/source/event_extras.py, Knife skins/source/event_knives.py, Hats/source/event_hats.py, export_event.py → `to import/Event/*.fbx`.

- **Event items in the game (2026-12-22, the user imported Event - Hats/Knives/Revolvers.fbx)**:
  - The first import timed out on Roblox's texture upload (HTTP -1, "Request timed out"); a retry worked.
  - ReplicatedStorage.WeaponModels: Revolver_Krampus, Revolver_Silbon (Blued's Root and Barrel, scale 0.95,
    lined up by the cylinder: same mesh as OBSIDIAN's, body lands within 0.0001 of OBSIDIAN's),
    Karambit_Krampus (shape offset 1.1 then a half turn, as the twelve knife skins: blade matches RUBY's
    exactly), Knife_Silbon (a half turn). Parts + SpecialMesh welded "Hold"; untextured pieces "Extra" with
    the export's colours; `_Glow` pieces Neon (red #FF3A1E, blue #22A8FF). Glow attribute 1.4.
  - HatModels "Krampus" (Seat 0.14) and "Sombrero" (Seat 0.2): MeshParts welded to a Root at the
    imported part's pivot (the hat's Blender origin = the middle of its underside).
  - Effects: Krampus revolver and karambit embers (OBSIDIAN's, redder); Silbon revolver and knife blue wisps.
    The Krampus revolver's glow mesh is 7% wider than imported: its claw inlays sat just under the
    barrel's surface in Roblox and showed only as red edges.
  - Motion (controllers/CosmeticMotion): the Silbon sack, its string and the bone swing as one (shared
    "Seed") about the knot; the karambit's chain and bell as one about the chain's top; the Krampus hat's
    bell. New "Hang" attribute: a weapon piece swings across its own hanging line (a held gun isn't
    upright in its Root's space). The Krampus REVOLVER's bells do NOT swing: its chain is one mesh with the
    drops, so swinging pulled the bells off the chain.
  - config/Cosmetics: the six with `event = true` (Godly weapons, Legendary hats, price 0): never in the
    hourly stock, never free (Cosmetics.free), never on a bot, not in the doubloon shop's catalogue; an owner
    wears them. The event shop (Candy Canes / Robux) that sells them is still to build.
  - Checked in Play under the night lobby's light; place saved (v1161). Nothing committed.
- **Board on the gate, items hidden till the start, a look at the items (2026-12-22)**:
  - Tiers confirmed by the user: the guns and knives Godly, the hats Legendary.
  - config/Event.live(): the event's items don't exist until the start (`Cosmetics.find` returns nil for an
    `event` item before then), so nobody can own or wear one early (the user: "the item shouldn't appear in
    the cosmetics list until the event has started"). They were already in no list (not sold, not free).
  - The NEXT EVENT board hangs ON THE GATE (the user: "put it on the gate... that makes much more sense"):
    Event.Board.mount "gate", bolted across the piers' fronts, poster 11-20 studs up, countdown under it
    ending above eye height, so the view out through the bars (GateEyes) stays open. No posts or roof.
  - controllers/EventPreview, STUDIO ONLY: the six in a row in front of the gate under the board (Krampus's
    three on the left as you face it, El Silbon's on the right, hats at the ends), turning and bobbing.
    Beside the gate first: the wall panels were too narrow. Goes when the tree launch display is built.
  - Particles to come (the user: Krampus "needs to like emit chains... small chains"; El Silbon "musical
    notes"): Event\particle_sheets.py + particle_chains.py drew two 2x2 flipbook sheets, to import/Event/
    particles/Event Chains.png and Event Notes.png. Once the user uploads them (Image), the embers and wisps
    become ParticleEmitters with FlipbookLayout Grid2x2, FlipbookMode Random.
  - Place saved v1164. Nothing committed.
- **Chains and notes in (2026-12-22, the user's ids: notes 127543212840099, chains 100586868368615)**: on the
  event weapons' Glow parts, replacing the embers and wisps. FlipbookLayout Grid2x2, Loop, FlipbookStartRandom
  with FlipbookFramerate 0, so each particle keeps one of the four pictures. KRAMPUS (revolver rate 4, karambit
  3): iron chain bits #E2D3C6 -> #9C8478, size 0.23 -> 0.19, unlit (LightInfluence 0: lit, they sank into the
  dark ground), tumbling (RotSpeed +-220) and falling (accel -2.6). EL SILBON (revolver 4, knife 3): glowing
  notes #BDE8FF -> #22A8FF, LightEmission 1, size up to 0.2, drifting up (accel 0.45) with a little sway.
  Checked on the gate display in Play.

## The event's items on show: a teaser at the gate, a ring round the tree (2026-12-22)

controllers/EventDisplay (replaces the Studio-only EventPreview row at the gate).
- **Before the start** (the user: "it's just one, but cycling through all of them with the question
  mark"): one black silhouette floats just in front of the gate bars under the board (Blender
  (0, -38.2), 2.9 up; moved in "closer to the gate" so nobody stands in it), rimmed red (Krampus)
  or blue (El Silbón). Every 2.6 s it flips like a card to the next of the six shapes. A "?" in the
  side's colour floats just over its top, a little toward you, kept under the countdown (the user
  said the first "?" sat behind the item).
- **At the start**, if you're there: the teaser bursts and goes. Round the courtyard tree the six
  flip in one by one, silhouette to real item, with sparkle and a flash.
- **During the event**: the real items, with their own chains, notes and swing, circle the tree
  (radius 9.5, 8.5 up, a 70 s lap), Krampus and El Silbón taking turns. Each bobs and turns to your
  camera; the hats tip toward you. If you join after the start, they're already there.
- In Studio, workspace attribute `EventLive` (true/false) overrides the clock to try both states.
- At the tree, a prompt opens the event shop (see "The event shop and Candy Canes", 2026-12-23).

## Filler names on the leaderboards (2026-12-22)

The user: "add some bots on the leaderboard so it doesn't feel empty... someone who's played maybe
around 4, 5 hours... once there are 10 actual players enough to put there, those are removed."
services/Records `FILL`: ten made-up players, from about 5 hours' play down to about 1 (top: 17 kills,
15 wins, 2,140 doubloons, 8 caught), names in the bots' style. None of the names is a Roblox account
(checked when they were added, and checked again as each server starts: a name someone has taken
since is dropped). Real players always show. Each one on a board pushes out its lowest filler, so
with 10 real players on a board, no fillers are left.

## Premium stacks with everything (2026-12-22)

The user: "if premium players also buy the double pass and the Skull Club... They should benefit from
all the benefits." config/Night.Double `most` went from 3 to 3.5. Skull Club (x2), the 2X DOUBLOONS
pass (+1) and Premium (+0.5) all stack, for x3.5 tour pay. Under the old x3 cap, Premium added
nothing on top of Club + pass.

## Pre-launch: the Yacht kicks checked, the camera's long cast fixed (2026-12-22)

The "Yacht kicks players" bug was found when the yacht really moved. The ship no longer moves
(controllers/YachtSail slides the sea and coast past it), and AntiCheat leaves it alone. Checked in
Play: a whole Yacht tour (3 stops, win, pay, back to the lobby) and a museum tour after it, walking
and jumping throughout. No put-backs, no errors.
controllers/ThirdPerson `clear()`: no cast when the camera is over 1,000 studs from the head. Right
after a teleport (lobby to yacht is 6,000 studs) it threw "shapecast distance" every frame, because
Roblox refuses casts past 1,024.

## The event shop and Candy Canes (2026-12-23)

The user: "build out the candy canes and stuff, but don't make them available obviously until the
event start... do the code side. We'll do the actual candies and stuff later." Every number is in
config/Event; everything asks `Event.phase()`, by the server's clock:

| phase | when (UTC) | earn | spend canes | Robux |
|---|---|---|---|---|
| before | until 26 Dec 18:00 | no | no | no |
| on | until 4 Jan 18:00 | yes | yes | yes |
| spend | 3 days more | no | yes | no |
| over | after | no | no | no |

What you bought stays yours, and leftover canes stay in the profile (`Events.Krampus2026`).
In Studio, workspace attribute `EventLive` = true / false / "spend" / "over" tries each. The player
attribute `DevCanes` = N (on the server) grants canes while it's on.

- **Earning:** 8 a tour, 6 more on the winning side, 3 floating in each room, 100 for the first tour
  finished each day. About 313 an hour (`python tools/cane_sim.py`): knife 15,000 = 48 h, revolver
  7,500 = 24 h, hat 2,000 = 6.4 h, less with the daily 100. Skull Club, the 2x pass, Premium and the
  Crew bonus don't multiply canes. The result card shows them
  beside the doubloons.
- **Doubloons** are untouched: canes are separate money, never exchanged either way.
- **The window** (controllers/Shop/event): it was a tab of the shop for an hour; the user: "Event
  should not look like that. Maybe when you open shop, on the side there's a button for switch to
  event... Can't be on the same page because how will it stand out?" Now a big EVENT button on the
  shop's right side swaps to a window of its own: night and snow, Krampus's half red, El Silbon's
  blue, the packs along the bottom, BACK TO SHOP where the button was.
- **Robux** (services/Shop/event, through services/Shop's one ProcessReceipt): packs 700/49, 1,500/99,
  3,300/199, 9,000/499, 20,000/999; items 799 knife, 449 revolver, 129 hat. All `product = 0`:
  players don't see them until the ids are in; Studio shows SOON. Someone who buys an item for Robux
  that they own by then gets its canes instead.

**To do before 26 Dec 18:00 UTC:** the cane's picture (`Event.CaneIcon`) and model (a Model
"CandyCane" in ReplicatedStorage), until then a drawn cane stands in; the six items' photographs
(config/ItemIcons), until then their kind's icon stands in; the 11 developer products' ids.

**The result card fits short screens** (controllers/Night/hud): on a phone-height screen its foot, the
doubloons total, ran off the bottom. It now shrinks to the room under the banner.

## The result card, after MM2's (2026-12-23)

The user, of the typed receipt: "it's now too many words. So it's not easy to read. Maybe it should be
bigger." Of one big number on a bare slip: "That one is too simple... Check [references]." The
reference is Murder Mystery 2's Round Ending Screen
(https://murder-mystery-2.fandom.com/wiki/Round_Ending_Screen): pictures of who did it and with what,
one big total, two or three short rows. controllers/Night/result, in our paper look:

- left, the murderer's skull in their colour (CAUGHT and a red cross if they were) and their knife;
- right, the total on a dark plate, counting up, with the event's canes beside it when it's on;
- under it at most four rows of a word or two, biggest first, the rest added up as OTHER; a lone row
  on a loss gets WINNERS GOT +N under it; first tour of the day's canes and (once a visit) what Skull
  Club gets take the last row. Fewer rows are bigger.
- 5 seconds (was 4). MURDERED! and SHOT! each say one short line now.
- A murderer whose time ran out was told YOU WERE CAUGHT; it now says YOU RAN OUT OF TIME.

## The first thing a new player saw was black (2026-12-23)

The lobby's event board stands 10.6 studs behind the spawn, where the camera starts, and Roblox's
camera only stops at solid parts: it ended up inside the board. The board's back and its plaque's
back are solid now (controllers/EventBoard), so the camera stops in front.

## A clean screen for filming (2026-12-23)

The user: "I now want to record the video... I don't want any UI... Just the screen. Maybe the timer in
the lobby it's okay... The instructor text can remain." controllers/Record: **R** hides all UI and
brings it back, in Studio and for the game's owner only. The Curator's box stays, and the lobby
countdown until a tour starts; so do the fades between rooms, the black of a death and the intro's
bars. The vote still works by clicking whoever is in the middle of the screen. A new screen is hidden
by default: to keep one on film, add it to `STAYS`.
The test panel (T, Studio only) also has RED MURDERER, EVERY TOUR: you're the murderer, in red, in
every tour until BE THE MURDERER or BE A GUEST is pressed.

## THE ROUND REBUILT: free roam, safes, tasks (agreed with the user, 2026-12-24)

Playtesters said there was no way to avoid the murderer and nothing to do. The user's decisions
(museum first, the yacht after they have tried it; the live game stays as it is until published):

- **Free roam.** Everyone walks the whole map. No locked rooms, no travel, and all the clues are gone.
- **Minimap** in the corner, opened with M or a tap. Guests see themselves, the tasks and the safes.
  The murderer sees everyone on it, in the dark too.
- **Lights on 45 s (35 at first), off 10 s**, with the flicker before. The murderer kills only in the dark, once a
  blackout at most.
- **Safe zones are safes** (coffins for a day; see below). One person each, the door hides who. They show on everyone's map when the
  lights come on, move every time, and open at the flicker. By players left (murderer included):
  6 or more 3, 5 has 2, 4 has 1, 3 has 0. The murderer may take one but can't kill from inside.
- **Tasks open the safes** (the user's idea). Not done when the lights go: they stay shut. There is
  no win by tasks. 4 tasks at 8+ players, 3 at 5 to 7, 2 at 4, none at 3, about 6 s each. The murderer
  can fake one, which doesn't count.
- **Bodies stay where they fall.** E reports one and calls the meeting; the reporter is the caller.
- **Emergency meetings:** 2 a round for the server, one a person, not in the dark; button on
  everyone's screen under the minimap (N), with how many are left.
- **A meeting:** 15 s to talk, when the caller may ACCUSE one person; 8 s to pick with the revolvers.
- **Guests win** by shooting the murderer or after three blackouts in a row without a kill.
  **The murderer wins** when one guest is left.
- **Ghosts** only predict WHO DIES NEXT. They are NOT told who the murderer is (see below).

Changed the same day, once the user saw it running:

- **EMERGENCY MEETING is on everyone's screen**, under the minimap, showing 2 / 2, then 1 / 2. The
  button in the Foyer is gone. Grey when the lights are out or you have called yours.
- **The coffins became safes** ("the save zones being coffins is just confusing. Mark them better"): a
  steel museum safe with a lit sign, red LOCKED, green SAFE, grey TAKEN. Green shield with a tick on
  the map and over an open one, grey shield with a padlock while locked.
- **The YOU mark** is your skull on your bone colour in a white ring, with a point the way you face.
- Every safe and task place was measured facing the wall at first. `at`'s quarter turn now faces the
  open floor, and none stands within 8 studs of a door (config/TourPlaces).
- Bots: half do a task each lights-on, no two at one station. In the rounds watched they did 2 to 4 of
  the tasks, so players mostly have to help. They ignore bodies for the first 4 to 7 s of light.
- Once the murderer kills, the dark ends 3 s later (Stage.afterKill), not at the full 10.
- The yacht was out of the map vote until it was rebuilt for this round (below).

After the user played it (2026-12-24):

- **Nothing tells a ghost who the murderer is** ("it shouldn't just blatantly write on the screen that
  this person is the murderer"). The red name, red ring and red map dot are gone. Ghosts see in the
  dark, so one in the right room sees it happen. The murderer is in the WHO DIES NEXT line-up and can be
  picked like anyone; leaving them out or refusing the pick would give them away.
- **An accused person's role** is only ever shown if they are actually shot.
- **Lights on is 45 s** ("the time for the task is too small").
- **One thing at a time when you die**: MURDERED! alone for 4.2 s (`S.hush`, controllers/Night/state),
  then the ghost's screen; PREDICT comes back only with the lights. No ghost line during your own card.
- **People missing from a meeting** (it said 7, 4 stood there): two bots that had been in safes had no
  body at all but still counted as alive. Unanchoring a body gives it to the nearest player's computer;
  most likely they fell through the floor there. That fall was never reproduced. Now the server keeps
  bots' bodies (`SetNetworkOwner(nil)`), and `keepIn` (services/Night) puts anyone living who drops
  20 studs under their last floor back on it, and counts out a bot with no body left.
- **Every ghost comes to a meeting**: only players' did; bots' ghosts stayed rooms away.
- **The nine task stations and the safe were remodelled** from soft shapes (Parts.kit `egg`, `beam`,
  `tube`, `ring`, `plaque`): a sulking toaster, a mummy down to spotted shorts, something purple in the
  crate, a brass padlock on a chain.
- **The mini-game card**: a big round button with your own key on it that squashes, a red-to-green
  gauge with a needle, ticked rings for each go, and NICE! / MISS!. Guests near the station are hidden
  from your camera while you work.
- **After a kill the Curator only says "Someone was murdered!"** "Find the body and report it" sounded
  like a new task in place of the real ones (the user).

### The yacht, for the same round (2026-12-24, "you can build the yacht")

The same rules on both maps; the yacht is back in the vote (`ready = true`).

- **Doorways are open** and the doors swing (services/Doors builds both maps' doors). The ship's model
  has the openings; the door leaves are their own meshes, `Yacht_LeafInside` and `Yacht_LeafDeck`.
  In since the user's import of 24 Dec (map picture 98245940130162).
- **Nothing on a wall may cross a doorway:** Rembrandt hung over the Suite's library door and a lamp in
  mid-air in the Bar's. Both are fixed and imported (24 Dec);
  yacht.py's `clear_of_doors` now stops the build if it happens again.
- **20 safe places over all nine rooms, 8 tasks**, one a room but the Library: flamingo (Sun Deck),
  clock (Saloon), lobster (Dining), cork (Bar), toaster (Galley), bath (Suite), horn (Bridge), anchor
  (Bow). config/TourPlaces.Yacht.
- **The corner minimap** zooms in and slides along with you: the ship is over four times as long as it
  is wide, a thin strip otherwise. Marks past its ends sit at its edge. M still shows the whole ship.
- **The pool:** bots walk round it, and no one is placed in it for a meeting.
- Ghosts can fly over the open decks but stay aboard.

### Triangles, 12 seconds, a phone's own layout (2026-12-24, after the user's first round on a phone)

- **Lights out is 12 s** (was 10: "a bit too short"). `config/Night` Stage.blackout.
- **White triangles to the tasks** (controllers/Night/pointers): one for each task still to do. Out of
  view, it sits on an oval inside the screen's edges and points the way to turn; in view, it floats over
  the task pointing down. The nearest is bigger. Only the living, only with the lights on; gone within
  12 studs, where the task's own button shows. The murderer sees them too, to fake with.
- **A phone lays out its own way** (`S.phone()`, controllers/Night/state: a screen under 500 px tall,
  whatever was last pressed). "The size of the UI on mobile, it's very big... it's blocking, and the
  minimap doesn't fit": everything is 0.7 (was 0.85), the bar sits in the row of Roblox's own buttons,
  the map is up in the corner, the Curator's words take the tasks line's place while he talks, and
  TARGETED BY starts at the top so it can be read. The smallest words are drawn bigger to make up.
- **40 floating coins each** every lights-on (was 18, from when a tour was one room at a time). Those
  over 90 studs from the camera stay still and unlit. No FPS cost measured in Studio.
- **Ghosts see the vote's face close-ups** (Night/hands `ghostCloseUps`): the living's faces only; their
  camera goes back to whoever they were watching as the shots go.
- **Checking a phone in Studio:** `StudioDeviceSimulatorService:SetDeviceAsync("samsung_galaxy_s22_ultra")`
  from a script, before Play.

## A phone's lobby, windows and the EMOTE button (2026-12-24)

The user, with a phone's lobby screenshot: "that side UI can also be fixed. And then I think there does need to be a
permanent emote button so that people can easily access it. You can research where the other games place theirs... Mobile
needs to be actively researched and resized." A phone is `S.phone()` (Night/state): a screen under 500 px tall.

- **Researched.** Murder Mystery 2 on phones: a few small cards up the left, the thumbstick's corner left alone, "Emotes"
  on the bottom edge in the lobby and the round alike. Roblox's guide (create.roblox.com/docs/ui/position-and-size): keep
  the bottom corners clear, and put a button used often beside the jump button.
- **EMOTE** (controllers/Emotes): a round button with a dancing figure, left of the jump button on touch, bottom right
  corner elsewhere (with its "." key). Lobby and round. Gone only while revolvers are out, in a task or a safe, for a
  ghost (DOWN has that spot) and under a phone's result card. It opens Roblox's own wheel.
- **Side menu**: still two across, running down, but small, in the middle of the gap between Roblox's buttons and the
  thumbstick. Two rows of three was tried and turned down ("I don't like the way they're like rows of three"); hung
  straight off Roblox's buttons it was "raised too high". REWARDS drops "DAILY"; FREE HAT's badge is off there.
- **Windows** (Gallery.fit, Gallery.tall): drawn 490 tall at most on a phone, so they shrink less and their words can be
  read; 82% of the screen's height (all of it was "too big of a menu"). The X is a thumb's size. The daily rewards' CLAIM
  sits on the foot. The inventory no longer shrinks to half the screen.
- **STAB** sits right over the jump button: the museum's tall map pushed the meeting button into its old place.
- **The end screen**: the lobby's countdown and murderer chance, and your role tag, no longer show over the winners.
- Studio only: the FPS chip moves to the foot on a phone, the TEST tab is off there (T still opens the panel).
- **The screen's size is waited for at boot** (init.client): it reads 1 x 1 for the first frames, which counted as a phone, so
  windows could be built in the wrong layout.

## The murderer's own lights, a set round, names, a tutorial (2026-12-24, evening)

The user's list, after more play: names over heads while the lights are on and never in the dark; a
way back to the lobby for a ghost; a round of a set time, as in Murder Mystery 2; the murderer
decides when the lights go; as many kills as they like while they're off; a tutorial and a rules
board; the murderer's part for sale outright.

**The plan**

1. **The round** lasts 3 minutes of walking about (`Night.RoundSeconds`); meetings stop the clock.
   Time up: the guests win. This replaces "three quiet blackouts". No official length for MM2 was
   found: fan pages say anything from 60 s to 3 minutes; what they agree on is that the innocents win
   if the clock runs out.
2. **LIGHTS OUT** is the murderer's button (F, ButtonY, a round button on a phone). The lights stutter
   2.5 s (the safes open then), are out for 10 s, and every kill in that time counts. The button is
   ready again 20 s after the lights went out; also 20 s after the round starts and after a meeting.
3. **Tasks** left undone wait for the next lights-on, with what was done kept. Once all are done the
   safes stay unlocked until the lights go; then new safes and new tasks.
4. **Names**: small, in the bone colour, only in sight and near, never over each other; none at all
   from the first stutter till the lights are back, for anyone.
5. **BACK TO LOBBY** for ghosts, with their pay kept and WATCH to come back.
6. **BE THE MURDERER** outright, 399 Robux (first 495, 5 x the 99 boost; 399 so a phone's 400 pack buys it), beside the boost in one window. Not a
   random item, so it can be sold where the boost can't. Several buyers take turns, first bought first
   served, and the window says how many tours before you buy.
7. **The tutorial**, asked for once, before a new player is put in any tour: a minute of playing the
   murderer, then a guest, in a private room. SKIP is always on screen.
8. **HOW TO PLAY**, a board in the lobby by the inventory.

**Built** (all of the above, both maps)

- **The tutorial** (services/Practice, controllers/Practice): "NEW HERE? PLAY THE TUTORIAL?" with a big
  green YES and red NO (Night/chunky; the first pop-up's buttons were "too long" and "not colorful",
  so it follows Pet Simulator 99's and the DevForum's cartoon kits: one word, two shades, a thick
  outline). A private copy of the Foyer for each player. As the murderer: LIGHTS OUT, two stabs, act
  innocent. As a guest: mend the clock, get in the safe, see who walks by with a knife, report the
  body, point at them. The last panel is three short lines and PLAY!. Not picked for a round
  meanwhile. Analytics funnel "Tutorial" has every step.
- **HOW TO PLAY** hangs beside the inventory, where MOST WINS was; its E / TAP plays the tutorial
  again. MOST WINS is now on the south wall's west bay.
- **A safe's slot** shows the room dimly in the dark (blackout SIGHT.Safe), in real rounds too: it was
  pitch black, and seeing who passes is a clue worth hiding for.
- **BOOST OR BUY** (RoundHud/boost): two bright cards, gold and red, with the same big buttons.
  `Night.Turn.product` is 0, so BE THE MURDERER says SOON and is never prompted, till its developer
  product (399 Robux) is made. The lobby card's button then reads GET 100%.
- Played through in Studio: the tutorial on a computer; its murderer half, the safe and SKIP on a
  phone's screen; a round as the murderer (two kills in one lights-out, a meeting that kept the clock
  and the open safes, the clock running out: the guests win).

**The vote: one tap** (the user, 2026-12-24: "it's very hard for them. So we should tell them tap
someone to select... don't have to let them lock in again"; Night/hands)

- TAP SOMEONE! (CLICK SOMEONE!, with a mouse) in big gold letters till you've picked, then PICKED: NAME.
  The pick is the vote; tap someone else to change it. A tap counts anywhere on a body, head to feet,
  and there's no sight in the middle of a phone's screen: it looked as if you had to aim.
- LOCK IN (E) is optional and can't be undone. Once every player still in has locked in, the vote
  goes straight to the close-ups. SKIP (X) as before.
- Names and the task triangles were drawn 47 px left of their place on a phone with a notch: the
  camera counts pixels from inside the notch (ScreenInsets.DeviceSafeInsets), their screens didn't.

**Tutorial, ghosts, and the body that blinked out** (the user, 2026-12-24, playing it)

- SIX NUMBERED STEPS with a dot each under the Curator's card. Step 1 is JOIN THE TUTORIAL, ticked as
  you arrive ("1 should always be marked as joining tutorial... so that they don't feel like it's going
  to take long"). Then: be the murderer, do a task, hide in a safe, report a murder, find the murderer.
- THE SAFE: the camera turns you round to it as it unlocks; the run to it has no clock and can't be
  failed; the dark is a dim blue there (Blackout's "Learner"), since in the real black even the gold
  line was gone. After 12 seconds beside it you're stood at its door. Real rounds are as black as ever.
- GHOSTS' BUTTONS are the tutorial's YES/NO shape (Night/chunky): red LOBBY, green PREDICT (dark CLOSE
  while it's open), under the WATCHING card on a phone.
- THE BODY VANISHED for half a second when the lights went out. Roblox draws a body with a Humanoid as
  one lump and builds it again when any piece changes; hiding the glowing eyes did that. RULE: never
  change a piece of a body (transparency, colour, size) at a moment people are looking. The eyes are
  covered by black balls outside the body (Night/lids), and controllers/OutlineLod leaves your own body
  alone while a scene has the camera. Keeping a spare copy of the meshes loaded did NOT help.
- THE TAB LIST is Roblox's own: it shows every real player, and bots can't be put in it. The bots are
  only in Studio.

## Phones never see a key; controllers and consoles play everything (2026-12-25)

The user: the tutorial said "press E" on the mobile emulator; make sure phones and consoles have no
problems, and show console players a picture of the controls in the tutorial and on a button.

- **Why the emulator said E**: Studio's phone admits to a keyboard once a real key is pressed.
  `Device.mode()` ("Touch" / "Pad" / "Keys") is now the one answer, with `Device.onMode`; a Studio
  session on an emulated phone stays one. A console (`IsTenFootInterface`) is always "Pad".
- **Words and pictures of buttons** come from `src/client/ui/Keys.luau`: Xbox or PlayStation names
  and pictures, by the controller in hand. Never write a key's name into a string.
- **The layout**: A jump (ghost: up), X use, Y LIGHTS OUT (ghost: PREDICT), B back (ghost: down), RT
  stab / pick (vote: X skip, Y lock in), LB meeting, LB/RB a ghost's players; D-pad up map, down
  emote, left MENU (VOTE while the map vote is up; ghost: LOBBY; tutorial: SKIP), right CONTROLS.
- **CONTROLS** (`controllers/Controls`): the pad drawn with every button named, first thing in the
  tutorial and on D-pad right, on a controller only.
- **Windows on a controller** (`src/client/ui/Focus.luau`): whatever comes up has a button lit, the
  stick stays in it, B shuts it. `Paper.close` adds its window by itself; others call `Focus.add`.
  Attribute `First` on a button = lit first. With nothing up, nothing may stay selected (Roblox picks
  one by itself and it eats the D-pad). The X is never selectable.
- Windows are drawn up to 1.4x bigger on a TV (`Gallery.fit`).
- **BE THE MURDERER** is on sale: product 3751654878, 399 Robux (`Night.Turn`).
- Checked in Studio as Xbox, PS5, phone and computer. Not on a real console or phone.
- **To test a pad**: Studio's Device Simulator on `xbox` or `ps5` plus the Controller Emulator window
  (reopen it each Play). Or the T panel's CONSOLE BUTTONS for the look alone.
- A phone's controller only counts once it's pressed (`Device`, `padUsed`): a phone, or Studio after
  its Controller Emulator, can list one nobody is holding, and the hints went by that.

## The guns that got them, a free gun, a welcome badge, and bots that think (2026-12-25)

- **THE WINNERS AND THEIR WEAPONS** (`controllers/Night/shooters`, called by `Night/finale`). A vote
  shot the murderer: each person who had their revolver on them gets the whole screen in their bone
  colour for a beat, on a gunshot (their skull with its hat, their own revolver kicking, their name),
  then all of them side by side, a stripe each, under the banner and THEY SHOT THE MURDERER. The
  murderer won: the same for them alone, their knife thrown forward on the stab's sound (the user:
  "we should also do something like that for them for the knife"). Then the credits, then the card.
  - Tried and dropped the same day: shop cards on a dark band ("so bad"), whole skeletons ("maybe just
    the name and the gun, or the face, the skeleton and the gun").
  - Two ViewportFrames, for these seconds only: one for the cuts, one for the group picture, both drawn
    unseen beforehand (skulls moved, or a camera thrown across a set, came up empty for a frame). On a
    ScreenGui of its own just under the finale's, whose ZIndex is global: inside it, it hid the banner.
- **WELCOME BADGE** 153976286046218 on joining (`services/Badges`).
- **THE FREE GUN: the GLACIER** for a favorite and a like (`controllers/FreeGun`, `config/Rewards.Free`).
  Out of the shop's stock; ALL REVOLVERS still shows it, FREE.
  - A stand in the courtyard, right in front of where you arrive (the user, of a tab in the rewards
    window: "it won't be easy to see"). Gone once it's yours.
  - It asks by itself after a round, never on joining; once a day, 3 times ever. The daily rewards wait
    for the next trip back.
  - FAVORITE is Roblox's own box, inside the game, and it tells us. A LIKE can't be asked for inside a
    game or seen by one: it's the player's word (I'LL LIKE IT!), so nobody has to leave for the gun.
  - `Rewards.Free.group`: a Roblox group's id turns on a JOIN GROUP step, which IS checked. 0 for now.
- **BOTS VOTE ON WHAT THEY'VE SEEN** (`services/Night/suspicion`, numbers in `config/Night.BotVotes`).
  The user: "the bots are very bad voters... not as instant as they were before. And blaming me so
  much if there's no evidence... the rest don't vote with you". The cause: `BotRead` made most bots
  leave the murderer out of their picks on purpose. Gone. Now each bot remembers, through the round,
  who was by the bones as the lights came on, who was in a safe at a kill (cleared), a rare glimpse of
  the knife, and who had an innocent shot; a player's accusation is followed by about two in three.
  Sure of nobody, it holds its fire. Nothing but the glimpse knows who the murderer is.
  Simulated with 8 guests: with no help from the player the murderer is shot at the first vote about
  20% of the time, at later ones about 29%, and the guests win about 55% of rounds; an innocent player
  is shot 1 or 2% of votes; if the player accuses the right one, about 81% the first time. Real rounds
  run a little sharper than that (a bot murderer often stays by the bones): four at slightly stronger
  settings were caught twice on the first vote and twice on the second. Turn `look` and `glance` in
  BotVotes down or up for duller or sharper bots. The log's "votes" line says how many were right.
- **THE TASKS' MARKS, where you're looking** (`controllers/Night/pointers`). The white triangles at the
  screen's edges are gone (the user: "very weird... they should only show [when] I'm looking straight
  so I can see them. Or maybe... a different color or highlighted better"). Now the minimap's yellow
  "!" floats over each task you're facing, through walls, the nearest one bigger; and that task itself
  has a yellow glow when it's in sight within 110 studs. Which way to turn is the minimap's to say.

## The event's light opening, and a coin fix (2026-12-25)

- **THE OPENING** (`controllers/EventDisplay`). The user: "since this is our first event, we'll do
  nothing crazy... have the guns go in the sky, spin around, appear, and then they all fly into the
  shop". The six appear one by one in front of wherever you're looking, circle and spin, fly into the
  stall with a chime each, then NEW IN THE SHOP!. Once a visit, the first time you're free in the
  lobby with the event on (it waits for the tutorial question, a window, a tour). The ring of items
  round the tree and its prompt are gone.
- **THE CANDY CANE** is a model: `ReplicatedStorage.CandyCane`, two unions built in Studio, IN THE
  PLACE FILE (Ctrl+S). Flat pictures of canes are still the drawn one (`Event.CaneIcon` 0).
- **ROBUX PRICES** as in `config/Event` (packs 49, 99, 199, 499, 999): the user makes the products
  just before the update. They publish at 20:30 Nairobi, 26 Dec; it opens at 21:00.
- **HALF THE COINS WERE ON THE OTHER MAP** since the yacht: `Doubloons.floorSpots` had every map's
  floor in one list. Now it's tonight's map only, so guests find about twice the doubloons.
- **ONE TASK MARK** (`Night/taskmark`): the round's yellow "!" and glow are the tutorial's too.
- **THE FREE GUN's X** has its own row over the card, their left edges in line.
- **THE EYE STAYS ALL THE DARK** (`Night/watched`): it opened every blackout for 3 s and then only
  within 22 studs of the murderer. The user: "should be there for the whole night if I'm not in a safe
  area. To keep the excitement up". Shut in a safe it goes. The heartbeat, the pupil and the red edges
  are still stronger the nearer the murderer is.
- **ROBLOX PLAYER LIST (Tab) IS OFF** (`controllers/RoundHud`, the user 2026-12-25). Roblox's menu (Esc > People) still lists the real players; a game cannot hide that.

## Cheaters (2026-12-25, before the ads)

The user: "hackers can hack and get all the guns or stuff, any crazy movements... or affect our
rollbacks", then "make sure none of these have adverse effects... just saying it was catching you
cheating and kicking you off". Every message the loaded services listen to was read.

- **ALREADY SAFE**: prices, stock, coins, rewards, receipts and saves are all decided by the server
  (one session per save; a purchase is recorded and saved before it's granted).
- **NOBODY IS KICKED FOR MOVING.** `services/AntiCheat` only puts back. A lagging player may catch up
  1.5 s of running in one leap; just after one, no stab and no coin for 1 s.
- **SPEED**: each check used to give a fresh 6 studs, so twice the speed passed. Now it's a budget
  that fills at 1.25 x their speed.
- **WALLS**: put back when the map's wall lies between two checks, a body's width either side too.
- **SECRETS** (`util/Own`): attributes on a Player go to every screen. The murderer's chance, queue,
  boost, turn and "Watched" are now on a gui only that player gets. Kills and tasks are counted in
  the round but shown on the player when it ends (`Records.add(..., true)`, `Records.tell`).
- **THE TUTORIAL** couldn't be left out of a tour while its room streamed in, which left the movement
  check off in the round: "PracticeSoon" holds the tours off.
- **REPORTING A BODY** needs you within 30 studs. **FLOODING**: 60 messages a second each (`net`).
- Not preventable: seeing through walls, or glowing players, on a cheat's own screen.

## The first ad's numbers, and rounds that left new players behind (2026-12-26)

- **THE NUMBERS** (Dec 26, 9:00, 73 new players): lobby 66, first round started 47, finished 23, second
  started 16, third started 9. Ad: 13,652 seen, 366 clicks (2.7%), 49 plays so far (up to 48 h late),
  5.52 USD. By picture: the skull with the title 3.4%, the red murderer 2.5%, the lantern 2.4%, the sofa
  2.4%, the eyes in the dark 1.6%.
- **AGES 16+ ONLY** till 100 "highly engaged" players (3 at 1:00) and a refundable 1,000 Robux fee:
  Creator Hub > Publish settings > Manage audience.
- **THE BUG**: a round started 12 s after a player landed, even while they were alone and still on "play
  the tutorial?" or in the tutorial. They then waited out a round of bots: 231 s, measured in Studio.
  Now a round waits if everyone here is still learning (`learning` in services/Rounds), and a round with
  only bots in it ends as soon as someone is ready (`Night.abandoned`). Tested alone in Studio on 2026-12-26, not with two players.
- **TRACKING**: the "Tour" funnel (Stop 1, 2, 3...) is replaced by "Round" (its steps: below).
- Roblox shows custom events ("Left") about a day or more late; funnels within hours.

### The same day: a new player's first turns, and tracking to the next round

- **A NEW PLAYER IS THE MURDERER IN THEIR FIRST ROUND** (the user: "if a new player joins, they always get
  murderer... to keep them hooked"), and again by their 7th if the draw hasn't picked them in between; then
  the draw like anyone's. `newcomer` in Night/odds, `NewPlayerAgain` in config/Night, `MurdererStart` in the
  save. Anyone who had finished a round before this isn't new. A bought turn still goes first; a new
  player's turn uses up no boost; several new players take turns.
- **IT NEVER SAYS SO**: the ordinary role card. The lobby's chance is hidden from everyone while a new
  player is waiting (100% would give it away), except from someone holding a boost: Roblox's paid random
  items rules want the true number shown.
- **A LEARNER IS WAITED FOR** if there's no other player ready, even with others sitting out.
- **A ROUND WITH ONLY BOTS LEFT** isn't cut off any more: its clock runs out in 10 to 20 s, and it ends like
  any round, by the time, a kill or a vote. A ghost who floats back in puts the clock back.
- **THE FUNNELS**: Onboarding 24 steps (+ Tutorial answered, Countdown seen, First thing done, First kill,
  First meeting, Second countdown seen, up to the 7th round); Round 10 steps, to "Next round started"; Tutorial 14 steps, to "Real round started". Roblox's
  filters read only a funnel's FIRST step, so role, which round and alone/with players go on "Started".
  "Left" says murderer, guest, or how long they'd been a ghost. "WaitedForRound" is the seconds waited.
  Look only at dates after the publish: the steps' numbers changed.
- **HOLES FOUND BY QUITTING ON PURPOSE** (the user: "make sure we understand exactly where people are
  leaving"): "Joined" waited up to 5 s, so whoever left at once was never counted; a living player who quit
  was told as a ghost, and a murderer quitting ended the round first, so they counted as having FINISHED it
  (old "Left" and "First tour finished" numbers carry both mistakes). Now each player's place is noted twice
  a second (`spot` in services/Analytics) and the last note is what "Left" says. It names the lobby window
  that was up ("window FreeGun"), and "server closed" for a publish or restart. The frame rate is measured
  in the first 15 s too: before, only of players who stayed 2 minutes.
- **PUBLISHED 26 Dec 2026, 14:11 Nairobi (11:11 UTC)** with all of the above. Read the funnels from 27 Dec on:
  earlier numbers are the old steps, the lobby bug and the wrong "Left". Ad pictures left alone until then.

## The pull-back bug, five minutes, and THE LAMPS (2026-12-26, afternoon)

- **NOBODY IS EVER MOVED BY THE MOVEMENT CHECK** (the user: "returning people, that's a very bad bug... we can
  just log it"). What pulled a player back up the Dino Hall balcony was `keepIn` (services/Night): it took 20
  studs of falling for falling out of the map, over and over, and out of the meeting's ring too. Now it acts
  only 16 studs under the ground floor. services/AntiCheat only logs: "OddMove", and a count in the save
  (`Suspicion`). After a leap a stab, a throw and a coin still wait a second.
- **ROUNDS 5 MINUTES, 20 S OF LIGHT** after each blackout (counted from the lights coming ON), **EASIER STABS**
  (8.5 studs all round you, live for 0.35 s). Published on their own first: v1274, 14:38 Nairobi.
- **THE THROW**: a second button beside STAB (Q, L2). One a second, straight ahead, into the first guest in the
  way; walls stop it; everyone sees and hears it.
- **LAMPS**: everyone, the murderer too, carries a lantern while the lights are on (`shared/util/Lamp`): its flame
  wavers, gutters in the flicker and is blown out, with a puff of smoke, as the dark comes. Only your own gives
  real light. The first one, built from plain parts, was rejected ("looks nothing like the one in the
  advertising thumbnail... trash"): it is now that picture's hurricane lantern, its outline traced from it
  (Desktop\Roblox Assets\Skullduggery\Lamp: lantern.py, then tone.py and finish.py), as `ReplicatedStorage.Lantern`.
  **The murderer's is only pretence** (the user): it's put down as the knife comes out and in hand again 0.4 s
  before the lights, so nothing shows who had none. The rooms stay almost as bright as before: dimmed properly,
  the dark-floored ones were lost ("don't make it too dark").
- **THE DARK IS A FIGHT** (`services/Night/darkfight`, `controllers/Night/fight`): every guest's revolver is out,
  and you see yours over the dark (`Night/darkview`): held up at the lower right in your own bony hand, kicking
  as you fire. (Drawn where the skeleton holds it, it pointed straight away from you, a grey smudge: "I don't
  understand what's happening with the gun".) **3 bullets each for the whole round**, three brass rounds by SHOOT.
  A hit stuns the murderer 3 s, never kills; they can't be stunned again for 3 s after. A guest hit isn't hurt.
  Every shot lights the room for half a second for whoever's near: a glimpse of the murderer's colour.
  The vote and the safes stay as they were.
- **THE MURDERER'S EYES** (`Night/eyes`) are the only thing that shows: from in front, not through walls, not to
  ghosts, and shut 1.2 s before the lights (or following them would name someone). Yellow and rolling while
  stunned; the stun is always lifted before the lights come on. **The drawn eye that watched you is gone**, so
  eyes always mean the murderer; the heartbeat, red edges and WATCH YOUR BACK stay.
- **THE TUTORIAL**: stab one guest, THROW at the other; then as a guest: the clock, glowing eyes, SHOOT, run to the
  safe while they're stunned, report, accuse.
- **BOTS** throw now and then, and fire at eyes they see at most once each a blackout, mostly missing.
- **THE SHOT**: the winners' muzzle star (`Paper.flash`), an orange streak over the dark, sparks where it lands.
  Neon shows yellower than its colour: the lantern's glass is #FF7A1E to come out amber.
- **PUBLISHED 26 Dec 2026, 17:12 Nairobi (14:12 UTC), v1287**, with everything in this section.

## The event becomes the shop's new things (2026-12-26, evening)

- **NO EVENT, NO CANDY CANES** (the user, half an hour after it opened: "I don't think I'll have time for the
  candy canes... just let people buy them with doubloons... you can get rid of the event stuff"). Gone: the
  board and countdown on the gate, the "?" teaser, the EVENT window, canes in the rooms and on the result
  card, the 11 Robux products that were never made (config/Event, Shop/event, ui/Cane, EventBoard,
  EventDisplay). Canes picked up in that half hour turn into doubloons one for one on the next join
  (services/Shop). The model `ReplicatedStorage.CandyCane` is still in the place, unused.
- **THE SIX ARE ALWAYS FOR SALE** (`new = true` in config/Cosmetics): NEW IN THE SHOP, first on TODAY, and in their
  kind's tab; never in the hourly picks, never on a bot. At their tier's price: knives and revolvers GODLY
  16,500, hats LEGENDARY 6,600.
- **IN THE SKY** (controllers/NewItems): they float in a ring over the stall from the moment you come in; once a
  visit, when you're free to look, they fly down, circle in front of you, fly back, and NEW IN THE SHOP! lands.
- **PHOTOS**: ItemIcons3 (Desktop\Roblox Assets\Skullduggery\to import\Icons), shot like the first two sheets.
- `player:SetAttribute("DevDoubloons", n)` on the server gives test doubloons in Studio.
- **BOTH NEW GUNS FREE** (the user, the same evening: "make the [Silbon] and the Krampus guns free for
  those who are in the update. Tell them you get all this free stuff"): config/Cosmetics.Gift. Everyone who
  joins before 4 Jan 2027 18:00 UTC (the end of the event on the game's Roblox page) gets the Krampus and El
  Silbon REVOLVERS for keeps as they come in (services/Wardrobe); the window FREE GUNS! says so once, with
  TAKE!, which puts the Krampus one on (controllers/UpdateGift). After that date they cost 16,500 each. The
  knives and hats are for doubloons all along.
- LIVE as v1294, 2026-12-26 18:55 UTC. Checked in Studio on the phone view: the window, TAKE, OWNED in the
  shop, the sky show after it, a knife bought (and refused with no doubloons), a round and its result card.

## How the lamp is held (2026-12-26, late evening)

- The user: "improve the holding animation for the lamps? It looks really shitty." It was a stiff straight arm
  raised 42 degrees (the shoulder's C0, on the server), the lamp down by the shin. Now every screen bends the
  arm itself over whatever it's playing (`Night/lamps`, PreSimulation): upper arm 36 ahead and 38 out, elbow
  84, wrist hooked 48 down over the handle, 14% of the step left in it. The server only gives the lamp.
- The lamp is a weight on a string (`swing`): it lags as you set off, trails about 30 degrees at a run and settles
  about 1.5 s after you stop (measured). Never past 38 degrees.
- **THE AD** (26 Dec, 19:25 UTC): 8.15 USD, 17,938 seen, 491 clicks (2.7%), 68 plays (0.12 USD each). By picture:
  skull with the title 3.5% (5,058 seen), red murderer 2.5% (9,385), lantern 2.5% (1,507), sofa 2.3% (1,414), eyes
  in the dark 1.6% (378), pointing at one guest 1% (196). The red murderer and the eyes show as paused.
  Where: create.roblox.com/advertise/manage, the campaign's name, scroll down.
- Checked: standing, running, a blackout (the murderer's goes down and comes back), the tutorial's guests.
- **UNDER-16s** (26 Dec, 19:00): 4 of 100 highly engaged players; needs 100 unique plays within 60 days, from
  age-checked 16+ accounts with play and spending history. Also the 1,000 Robux refundable fee. Page: Creator Hub >
  the game > Publish settings > Manage audience.
