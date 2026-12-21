# Playthrough log: Lights Out And Murder, 2026-12-20

Tester: automated playtester agent, driving the running Studio Play session as player `345kazekane` (PC, keyboard and mouse).
Method: screenshots of the Client view (real player camera), plus two read-only loggers: one on the server recording every `RoundState` / `NightStage` / `NightRoom` / `NightLiving` change, one on the client recording every new or changed text in PlayerGui. Times below are Studio wall clock (HH:MM:SS). Screenshots could not be saved to disk; each one is described in words.

`DevRole = "Innocent"` was set before each tour so I would be a guest. The game clears `DevRole` when a tour starts, so I set it again during tour B. `DevRole` was cleared (nil) and `SetAfk false` was sent at the end.

I played two tours:

- **Tour A** (03:58:20 to 04:00:48): the brief's "next tour". I was voted out in the first room and played the rest as a ghost. I missed several first-room screenshots because the stages move faster than one screenshot round trip.
- **Tour B** (04:01:05 to 04:06:22): played straight after, to get the screenshots Tour A missed (role card, flicker, blackout, body, vote as a living guest, the result slip). I survived to the end.

Each tour has 10 guests (1 player + 9 bots). The server log says `tour started ... players=10`, and the HUD's GUESTS LEFT starts at 10, not the 8 the brief describes.

---

## Before Tour A (lobby, tour already running)

- 03:57:44: a tour was already on (Foyer, vote stage, 9 guests). Screenshot of that vote: the stage plaque at top centre reads `FOYER + GIFT SHOP` over `POINT!` in ransom-note letters, timer `0:07`, `GUESTS LEFT 9`. Top left has a cream badge `GUEST` with a `?` button. A red circle sight is in the middle of the screen and a cream tag under it reads `JADE621 (GRAY)`. The guests stand in a loose ring in the dark foyer, each skeleton a different bone colour. My pink skeleton is seen from behind, holding a knife. FPS 38, ping 237 ms.
- I waited about 4 minutes for that tour to end (rooms Viking, Space, DinoHall).
- 03:58:00 to 03:58:20, **lobby countdown** (16 s). Screenshot: a night courtyard with a stone wall, string lights, a big tree with yellow lights, lanterns. Top centre: `NEXT ROUND IN 11`. Under it, a cream bar: `YOUR MURDERER CHANCE 0%` and a red `BOOST IT` button (0% because DevRole was set). Left side menu, top to bottom: doubloon purse `33` with a green `+`, `SHOP` (bag icon, green `NEW!` tag), `DAILY REWARDS` (gift icon, red dot), `INVENTORY` (top hat), `INVITE` (skull with green plus, tag `FREE HAT`), `RECORDS` (trophy, red dot), `LOBBY: OFF` (red chair), and a wide gold `SKULL CLUB` button with a green `JOIN` tag. All skeletons in the lobby are plain white. The camera sits close behind other skeletons. FPS 30.

## Tour A

### Welcome (03:58:20 to 03:58:34, about 14 s)
- Screenshot 2 (03:58:26): black letterbox bars top and bottom. A high camera flies over the foyer. A wall lamp glows in the foreground and white skeletons gather round the Curator in the distance. Bottom centre: a speech box with the Curator's round portrait (a stork with a green cap and a big moustache), tab `THE CURATOR`, line **"Good evening, guests! Tonight's midnight tour: the museum."** FPS **6** during this shot.
- Screenshot 3 (03:58:33): lower shot down the foyer, white skeletons walking in. Line: **"Stay together. And whatever you do... mind the lights."** FPS 24.
- From the client text log, the welcome also included: "Tonight the old bones step off their plinths... and you are my guests."

### Roles (03:58:34 to 03:58:41, about 7 s): MISSED in Tour A, see Tour B.
My bone colour this tour: **Cyan**.

### Mingle, Foyer (03:58:41 to about 03:58:49)
- Screenshot 4 (03:58:47): HUD bar at the top centre has three cream cards. Left: `FOYER + GIFT SHOP` / `MINGLE` (ransom letters). Middle (dark): timer `0:03` in red. Right: `GUESTS LEFT` / `10`. Top left: `GUEST ?` badge. Coloured skeletons (cyan in the centre is me, plus red, blue, green, brown, pink, grey) stand around a pedestal. Gold doubloon coins float at chest height around the room. FPS 42.

### Flicker, blackout, body (about 03:58:49 to 03:59:00): MISSED (my tool calls were too slow). From the server log, a guest died in the blackout (10 → 9).

### Ring, Foyer (about 03:59:00)
- Screenshot 5 (03:59:00): stage card `STANDOFF`, timer `0:00`, `GUESTS LEFT 9`. The Curator's box is now at the top, red text: **"Oh dear. Who did this?! Remember who stood where..."** A red blood splat is on the floor by the pedestal, right of my cyan skeleton.

### Vote, Foyer (03:59:00 to about 03:59:18): MISSED. I never clicked. When the vote locked, my revolver counted for whoever was under the sight (JADE621, per the TARGETED board).

### Shot: I was shot (03:59:19 to 03:59:25)
- Screenshot 6 (03:59:22): stage card `BANG!`, timer `0:01`, `GUESTS LEFT 8`. The top-left badge has changed to **`GHOST ?`**. Right side: a torn cream paper slip headed **`TARGETED`** (red ransom letters). Rows:
  - **YOU**, red-outlined `SHOT` stamp, TARGETED BY: six skull tiles (pink, lime, grey, green, blue, brown).
  - **JADE621**, TARGETED BY: cyan (me, red border) and teal.
  - **LAVATURBO**, TARGETED BY: purple.
- Bottom left: a gold button `PREDICT [B]`. Bottom centre: a dark bar `FOLLOW A PLAYER` / `FLOATING FREE` with `<` (Q) and `>` (E) buttons on either side.
- Two glowing pale-blue ghost skeletons float in front of the camera (one is my own ghost; another ghost with a hat floats higher up). **Ghosts can see other ghosts.**
- I was voted out with no warning and no chance to act. Six bots picked me in the first room.

### Verdict, Foyer (03:59:25 to 03:59:32)
- Screenshot 7 (03:59:27): stage card `VERDICT`. A red name `EMILY_2012` floats over a ghost (a ghost's name tag). The Curator stands among the guests. A sign reads `MUSEUM CLOSED / OPENS AT SUNRISE`. FPS **11**.
- Text log: Curator "And they were... let's see..." The middle text animated `345KAZEKANE WAS.` → `WAS..` → `WAS...` twice, then the Curator said **"345KAZEKANE was innocent... The murderer is still among you."**

### Travel, Foyer → Roman Baths (03:59:32 to 03:59:45, 13 s)
- Text log: Curator **"Before the lights went out in the FOYER + GIFT SHOP, the murderer stood... right there!"**, map header `WHEN THE LIGHTS WENT OUT IN / FOYER + GIFT SHOP`, slip `THE MURDERER STOOD HERE`. That clue part was over before my screenshot.
- Screenshot 8 (03:59:40): the screen is dimmed purple. Header `NEXT STOP` / `ROMAN BATHS` (ransom letters). A framed top-down map of the whole museum: about 10 rooms in different floor colours, joined by a red corridor. The Curator's round portrait sits on the Roman Baths room, bottom left. A cluster of coloured guest tokens with letters (C, A, J, S...) slides towards it. Bottom: Curator **"Next stop: the ROMAN BATHS! Stay together, guests."** Then `HERE WE ARE` at 03:59:43. FPS 21.

### Settle / mingle, Roman Baths (03:59:45 to 03:59:54)
- Screenshot 9: stage card `ROMAN BATHS` / `MINGLE` (the server stage is `settle`, the HUD says MINGLE), timer `0:06`, `GUESTS LEFT 8`. A red-walled room with framed dolphin pictures. Two glowing ghosts float in view (`EMILY_2012` tag in red top left). A grey living skeleton walks below. Curator: **"Stay close, guests. The wiring here is... old."**
- I pressed **B** (PREDICT). **Nothing opened.** (The client code says the PREDICT window opens per room "until the lights go out". The press was about 03:59:50, before the flicker, but no window appeared and no text was added to the GUI.)

### Flicker / blackout, Roman Baths (03:59:54 to 04:00:01)
- Screenshot 10 (about 03:59:57): almost fully black. Stage card `LIGHTS OUT`, timer `0:20`. In the centre a red almond-shaped eye with veins and the words **`WATCH YOUR BACK`** in red. My ghost is a faint silhouette. PREDICT and FOLLOW stay on screen. **The ghost is shown WATCH YOUR BACK even though a ghost cannot be stabbed.** The ghost view was also nearly black, though the code comments say ghosts see in the dark.
- I pressed B again. Nothing.

### Body, Roman Baths (04:00:01 to 04:00:05)
- Screenshot 11: a **completely black screen**. Only the Curator box is visible: **"Oh dear. Who did this?! Remember who stood where..."** No HUD, no body shot visible to the ghost.

### Vote, Roman Baths (04:00:05 to 04:00:22, 17 s), as a ghost
- Screenshot 12: stage card `POINT!`, `0:13`, `GUESTS LEFT 7`. My ghost floats alone in an empty corner of the room. **No guests are in view.** The ring was elsewhere and nothing points the ghost to it.
- Pressed **E** (follow next). Screenshot 13: the bar now reads `WATCHING` / `ELLA_GG`. The camera is behind the ring: blue, brown, lime and green skeletons standing round a pool, with another ghost floating above them. Follow works.
- Curator (text log): "Revolvers out! Point at the murderer!"

### Shot + verdict, Roman Baths (04:00:22 to 04:00:35)
- TARGETED board (text log): AUBREY277 `SHOT`, then CJ2321 and SADIE8293 rows.
- Curator: "Were you right? We shall see..." → **"AUBREY277 WAS THE MURDERER! Well done, guests!"**

### End of Tour A (04:00:35)
- Screenshot 14: the camera jumped back to "floating free" (follow was dropped). Coloured confetti. Big ransom header **`THE GUESTS WIN!`**. A cream strip reads `THE MURDERER WAS CAUGHT`. Credit rows, each with a coloured dot:
  - `AUBREY277 WAS THE MURDERER, WITH 2 MURDERS` (lime)
  - `LAVATURBO POINTED AT LIME, THE MURDERER AND MADE IT OUT ALIVE`
  - `CJ2321 MADE IT OUT ALIVE`
  - `JADE621 POINTED AT LIME, THE MURDERER AND MADE IT OUT ALIVE`
  - `SADIE8293 POINTED AT LIME, THE MURDERER AND MADE IT OUT ALIVE`
  - (text log also: `ITZLUNA42 MADE IT OUT ALIVE`, `ELLA_GG POINTED AT LIME...`)
  - My own name is not in the credits (I was shot in room 1).
- 04:00:43: `ROUND OVER`. Result slip (text log, no screenshot): tab `AS A GUEST`, "The murderer was **aubrey277** (lime).", `ON THE TOUR +5`, `THE GUESTS WIN +25`, total `+30`.
- **Tour A length: 2 min 22 s, two rooms** (Foyer, Roman Baths). I was a ghost for about 1 min 15 s of it.
- 04:00:48 lobby, screenshot 15: `NEXT ROUND IN 15`, `YOUR MURDERER CHANCE 14%` (DevRole had been cleared by the game), purse now `63`. White skeletons in the courtyard; `MOST KILLS` and `MOST WINS` boards on the wall, `INVENTORY` and `SHOP` signs over the stalls. FPS 17.

---

## Tour B

Bone colour: **Red**. Murderer: AIDEN22874 (green, a bot).

### Welcome (04:01:05 to 04:01:19, 14 s)
- Screenshot 16: letterbox, flyover of the SPACE room (rocket, return capsule, an orrery floor). The room name `SPACE` in ransom letters at top left. Curator: **"Tonight the old bones step off their plinths... and you are my guests."**
- Screenshot 17: the foyer, white skeletons, one with a gold revolver. Curator: "Stay together. And whatever you do... mind the lights."

### Roles (04:01:19 to 04:01:26, 7 s)
- Screenshot 18: stage card `YOUR ROLE`, timer `0:02`. Gold light rays behind a **case-file card** with a tab `CASE No. 013`. Text: `YOU ARE` / **`A GUEST`** (ransom letters). A framed picture of a red skeleton on a gold background, a red bar `RED`, and below: **"Watch who stands where. When the lights come back, POINT your revolver at the murderer!"** Skeletons behind are now in their colours (green with a revolver, blue).
- After the card closes, the top-left badge reads `GUEST ?` (the `?` repeats the role line).

### Mingle, Foyer (04:01:26 to 04:01:34, 8 s)
- Curator: **"Please, mingle! Remember who stands where."**
- Screenshot 19: `FOYER + GIFT SHOP` / `MINGLE`, `0:04`, `GUESTS LEFT 10`. My red skeleton is in the centre, with orange, lime, cyan, pink and yellow skeletons around. Gold doubloons float about the room. FPS **12**.
- I held W for 1.5 s. My skeleton walked forward.

### Flicker + blackout, Foyer (04:01:34 to 04:01:45)
- Screenshot 20 (blackout): totally black, stage card `LIGHTS OUT`, timer `0:15`, only the faint `MUSEUM CLOSED` sign readable. No eye graphic this time. FPS **6**.
- A guest died at 04:01:42 (10 → 9).

### Body + ring, Foyer (04:01:45 to 04:01:50): no screenshot. Curator: "Oh dear. Who did this?! Remember who stood where..."

### Vote, Foyer (04:01:50 to 04:02:07, 17 s)
- Screenshot 21: `POINT!`, `0:17`, `GUESTS LEFT 9`. The camera is over my right shoulder looking across the ring. A red ring sight with a dot sits above centre, and under it a cream tag `CJ2321 (YELLOW)`. The Curator box is typing out "Revolvers out! Point at the..." Every guest has a bone-coloured outline. The Curator stork stands right of the ring and a gold coin is in the foreground. FPS 10.
- I tried to turn the camera with the mouse (moveTo across the screen, and a right-button drag). **The view did not turn**, so the MCP mouse could not aim. This is a tool limit, not necessarily a game bug.
- Screenshot 22: a big white-ringed countdown circle showing **`3`** appears under the HUD while the timer card still says `0:06`.
- I left-clicked to lock in. Screenshot 23: `BANG!`, `GUESTS LEFT 8`. Skeletons have revolvers raised. TARGETED slip: **EMILY_2012** `SHOT`, TARGETED BY 7 tiles (orange, lime, blue, yellow, pink, green, cyan). **CJ2321**, TARGETED BY red (me). **JADE621**, TARGETED BY grey. (The tag said `CJ2321 (YELLOW)`, but the closest skeleton under the sight was orange, so it was not obvious who the sight was on.)
- Verdict, screenshot 24: the whole screen is tinted red. Stage card `VERDICT`. Black label **`EMILY_2012 WAS`** with a red rubber stamp **`INNOCENT`** under it. Curator: **"EMILY_2012 was innocent... The murderer is still among you."**

### Travel, Foyer → Viking Hall (04:02:20 to 04:02:33, 13 s), with clue
- Screenshot 25: dimmed purple. Header `WHEN THE LIGHTS WENT OUT IN` / `FOYER + GIFT SHOP`. A zoomed top-down map of the foyer with a red-ringed round token: a black skeleton silhouette with a white `?`, and a cream tag **`THE MURDERER STOOD HERE`**. It is in the upper-left part of the room, near the wall. Curator: **"Before the lights went out in the FOYER + GIFT SHOP, the murderer stood... right there!"**
- The clue marks a spot, not a person. Nothing on screen says who stood there, so to use it I had to remember where each colour stood during mingle.
- Screenshot 26: a fully black frame (fade). Then "Next stop: the VIKING HALL! Stay together, guests." and `HERE WE ARE`.

### Viking Hall (04:02:33 to 04:03:24)
- Settle, screenshot 27: `VIKING HALL` / `MINGLE`, `0:04`, `GUESTS LEFT 8`. A wooden hall with shields, a tapestry and a weapons case labelled `SWORD, AXES, SPEAR`. Me (red), lime, blue, and the Curator. Curator: **"Do mingle. Nothing to worry about."**
- Flicker 04:02:41, blackout 04:02:44, kill at 04:02:46.
- Body, screenshot 28: stage card **`A BODY!`**, `0:03`, `GUESTS LEFT 7`. A camera straight down from the ceiling over the hall. A yellow skeleton lies crumpled near the floor's centre. Over it, a big ransom line with a yellow dot: **`CJ2321 IS DEAD`**. **The Curator's portrait circle is blank grey** (image not yet loaded) while the text types "Oh dear. Who did this?! Rememb...". CJ2321 is the guest I had voted for in the Foyer, so my first vote had been wrong.
- Vote, screenshot 29: `POINT!`, `0:13`, `GUESTS LEFT 7`. The sight is on **`AIDEN22874 (GREEN)`**. The ring is in a narrow aisle, with the Curator's beak and cap filling the left of the frame. I could not turn the view and did not click.
- Shot, screenshot 30: `BANG!`. The room is suddenly lit bright gold. TARGETED: **SADIE8293** `SHOT` (orange, pink, green); **YOU**, by lime; **AIDEN22874**, by red (me; the sight's target counted without a click); **LAVATURBO**, by blue; **ITZLUNA42**, by cyan. FPS **8**.
- Verdict: "SADIE8293 was innocent... The murderer is still among you."
- Travel → Space (04:03:24 to 04:03:31): **no clue this time**. Curator just "Next stop: the SPACE! Stay together, guests." Screenshot 31: header `HERE WE ARE` / `SPACE`, the full map with a dotted gold path from Viking Hall up to Space, guest tokens, and my own token, my avatar's photo with a gold `YOU` tag. FPS **2**.

### Space (04:03:31 to 04:04:23)
- Settle/flicker, screenshot 32: stage card **`LIGHTS...`** (flicker), `0:01`, `GUESTS LEFT 6`. A star-field room with a rocket, `THE GRAND ORRERY` plaque, me in the foreground, orange, pink and cyan further back, and floating doubloons.
- Blackout, screenshot 33: black, `LIGHTS OUT`, `0:00`, `GUESTS LEFT 5`, a faded eye and `WATCH YOUR BACK` (fading out).
- Vote, screenshot 34: `POINT!`, `0:17`, `GUESTS LEFT 5`, tag **`ELLA_GG (CYAN)`**. Ring of pink, green, cyan, lime and me on the orrery floor, with a moon picture and an astronaut model behind.
- I left-clicked. Screenshot 35: the tag changed to **`LOCKED IN: ELLA_GG (CYAN)`**. The countdown circle shows **`2`** while the timer card shows `0:05`.
- Shot, screenshot 36: `BANG!`. TARGETED: **ELLA_GG** `SHOT` (red/me, pink, green); **YOU**, by lime; **AIDEN22874**, by cyan.
- Verdict, screenshot 37: Ella's cyan bones are scattered on the floor and her skull has rolled away. Curator: **"ELLA_GG was innocent... The murderer is still among you."** `GUESTS LEFT 4`.
- Travel → Dino Hall (04:04:23 to 04:04:37) **with a clue** ("Before the lights went out in the SPACE, the murderer stood... right there!"). I did not get a screenshot of it (black fade frame, screenshot 38).

### Dino Hall (04:04:37 to 04:05:11): no kill
- Screenshot 39: `DINO HALL` / `MINGLE`, `0:04`, `GUESTS LEFT 4`. A bright, tall hall with dinosaur skeletons and a staircase. Me, the Curator (stork with a cap, moustache, satchel, pocket watch), and green AIDEN22874 by the dinosaur. Curator: **"Admire the exhibits. And each other."**
- Blackout from 04:04:47. Screenshots 40 and 41: black screen, `LIGHTS OUT`, timer `0:12`, then `0:03`. I left-clicked once (knife swing). Nothing visible happened.
- **The lights stayed out for 24 s and nobody died.** At 04:05:08 the Curator said **"Lights on... everyone's still here? How dull. Moving on!"** There was no vote and it went straight to travel. That was the longest stretch where I could do nothing and see nothing.

### Egypt (04:05:11 to 04:06:08)
- Travel, screenshot 42: `HERE WE ARE` / `EGYPT`, map with tokens and `YOU`. Curator: **"Next stop: the EGYPT! Stay together, guests."** ("the EGYPT" reads oddly.)
- Settle, screenshot 43: `EGYPT` / `MINGLE`, `0:02`. Hieroglyph walls, a sarcophagus, the Curator beside me, lime and green skeletons at the right.
- Blackout, screenshot 44: `LIGHTS OUT`, `0:19`, the eye and `WATCH YOUR BACK`, plus a **red vignette** around the screen edges.
- Body, screenshot 45: `A BODY!`, `GUESTS LEFT 3`. Top-down view of the Egypt floor, lime bones scattered, **`JADE621 IS DEAD`** with a lime dot.
- Vote, screenshot 46: `POINT!`, `0:12`, `GUESTS LEFT 3`. A three-guest "ring" in a narrow corridor; the other two are only outlines through the wall. Tag `ITZLUNA42 (PINK)`. I clicked to lock in.
- Screenshot 47 (the last 2 s of the vote): the camera is suddenly right in front of green AIDEN22874's face, his blue eyes glowing, filling the screen.
- Shot, screenshot 48: `BANG!`, `GUESTS LEFT 2`. TARGETED: **ITZLUNA42** `SHOT` (red/me, green); **YOU**, by pink. Pink bones lie down the corridor.
- Verdict (text log): "And they were... let's see..." → "ITZLUNA42 was innocent... The murderer is still among you."

### End of Tour B (04:06:08)
- Screenshot 49: red confetti, big red ransom header **`THE MURDERER WINS!`**, red strip **`AIDEN22874 GOT AWAY WITH IT`**. My red skeleton stands in the corridor, with lime bones in the foreground.
- Credits (text log): `AIDEN22874 WAS THE MURDERER, WITH 4 MURDERS`, `345KAZEKANE POINTED AT GREEN, THE MURDERER AND SURVIVED TO THE END`, `ELLA_GG POINTED AT GREEN, THE MURDERER`. Only three lines.
- Screenshot 50 (04:06:14): `ROUND OVER` at top. Over the header, big ransom **`YOU LOSE`**. Below, a cream paper slip with a red tab `AS A GUEST`:
  - "The murderer was **Aiden22874** (green). 345kazekane survived the tour."
  - `DOUBLOONS PICKED UP +1`
  - `ON THE TOUR +5`
  - `LAST GUEST STANDING +15`
  - `DOUBLOONS +21` (with a coin icon)
- **Tour B length: 5 min 3 s, five rooms** (Foyer, Viking Hall, Space, Dino Hall, Egypt). Server reason: "Only one guest is left..." (2 alive: the murderer and me).

### Lobby after Tour B (04:06:22)
- Screenshot 51: `NEXT ROUND IN 6`, `YOUR MURDERER CHANCE 0%` / `BOOST IT` (DevRole was still set from my test), purse `84`, the same side menu with `SKULL CLUB` / `JOIN` at the bottom. A plain white skeleton (me) in the courtyard; others walking, with white streaks (thrown items or wisps) in the air. FPS 23.

---

## Stage timings (server log, Tour B)

| Stage | Length |
|---|---|
| Lobby countdown | 16 s |
| welcome | 14 s |
| roles | 7 s |
| mingle (first room) | 8 s |
| travel (between rooms) | 6.5 to 13.5 s |
| settle (HUD says MINGLE) | 6 to 8 s |
| flicker (`LIGHTS...`) | 2.5 to 3 s |
| blackout (`LIGHTS OUT`) | 6 to 9 s with a kill; **24 s with no kill** (Dino Hall) |
| body (`A BODY!`) | 3.5 to 4 s |
| ring (`STANDOFF`) | under 1 s |
| vote (`POINT!`) | 17 to 18 s |
| shot (`BANG!`) | 7 s |
| verdict | 5 to 7 s |
| finale + slip to lobby | about 14 s |

A room with a kill took about 51 to 64 s from arrival to leaving. Tour A ended after 2 rooms (murderer caught); Tour B ran 5 rooms.

## What a player can do

- **Living guest:** walk (WASD) during mingle/settle and in the dark; click swings the knife (only the murderer's swing kills); during POINT! turn the camera to put the sight on someone and left-click to lock in (`LOCKED IN: NAME (COLOUR)`). If you do nothing, whoever is under the sight when the vote ends gets your vote anyway. Doubloons float around the rooms to pick up (+1 shown on the slip).
- **Ghost:** fly free; follow a guest with Q/E (`WATCHING NAME`); `PREDICT [B]` button bottom left; see other ghosts (glowing pale-blue skeletons with their names in red). The `GHOST ?` badge replaces `GUEST ?`.

## Confusing or broken moments

1. **Voted out in the first room with no say.** In Tour A, six bots picked me in the Foyer. I had done nothing but stand there, and became a ghost about 1 minute into the tour.
2. **Votes are cast without the player acting.** In Tour A and in Viking Hall (Tour B) my vote counted for whoever was under the sight at the end, although I never clicked. A new player may not know they voted.
3. **The sight's name tag can mismatch the nearest body.** In the Foyer vote the tag said `CJ2321 (YELLOW)` while the skeleton right under the sight was orange; the yellow one was further back.
4. **The 3-2-1 circle disagrees with the timer card.** The circle showed `3` while the timer showed `0:06`, and `2` while it showed `0:05`. Two different countdowns on screen at once.
5. **PREDICT [B] did nothing.** I pressed B twice as a ghost in the Roman Baths, once during settle (before the lights went) and once during the blackout. No window opened and no GUI text appeared. The code says it should open per room until the lights go out. Possibly an input-focus problem with the MCP key press, but nothing on screen said why.
6. **Ghosts are told `WATCH YOUR BACK`.** The red eye warning showed on my ghost's screen during the blackout, but ghosts cannot be stabbed.
7. **The ghost's screen goes black when the body is found**: only the Curator's box shows, no body shot.
8. **The ghost is left far from the ring during the vote.** Floating free, my ghost was in an empty corner with no guests in view. I only saw the vote after pressing E to follow someone. When the tour ended, the camera dropped the follow and went back to floating free.
9. **24 s of black with nothing happening** (Dino Hall, murderer did not kill). The guest can only stand in the dark. Then "Lights on... everyone's still here? How dull."
10. **The clue alternates rooms.** There was a clue after Foyer and Space, but not after Viking Hall. The clue marks a floor spot (a `?` silhouette), not a person, so it only helps if you remember who stood where during an 8 s mingle.
11. **"YOU LOSE" next to "345kazekane survived the tour"** and `LAST GUEST STANDING +15` on the same slip. The tour ends with 2 alive (murderer + me) as "Only one guest is left".
12. **The credits list is short.** Tour B's credits had only 3 lines (the murderer, me, Ella_GG). My line says I "POINTED AT GREEN, THE MURDERER". That came from the Viking Hall vote, where I never clicked; the sight just happened to rest on him.
13. **The Curator's portrait was blank grey** in the Viking Hall body shot (image not loaded yet).
14. **Grammar:** "Next stop: the EGYPT!", "Next stop: the SPACE!"
15. **Frame rate dips at stage changes:** FPS 6 at the welcome flyover, 6 in the Foyer blackout, 8 when the Viking lights came back, **2** on the Space travel map, 11 during the Tour A verdict. Mostly 20 to 40 otherwise. Ping 240 to 290 ms throughout (Studio).
16. **Ten guests, not eight:** both tours started with `GUESTS LEFT 10`.
17. Console (from a tour before mine): `ReplicatedStorage.Client.controllers.Night.travel:508: invalid argument #3 to 'clamp' (max must be greater than or equal to min)` in `journey`. I did not see a visible effect during my tours.
18. HUD wording differs from the server: the server stage `settle` shows as `MINGLE`, `ring` as `STANDOFF`, `vote` as `POINT!`, `shot` as `BANG!`, `flicker` as `LIGHTS...`, `blackout` as `LIGHTS OUT`, `body` as `A BODY!`. Consistent, just noted.

## Test notes

- Mouse turning during the vote could not be driven through the MCP mouse tool (moveTo and right-drag did not turn the view), so I could only vote for whoever the camera already faced.
- Screenshot round trips (5 to 10 s each) were slower than several stages (ring under 1 s, flicker 3 s, body 4 s), so some stages have only text-log evidence.
- Doubloons: 13 → 33 (previous tour) → 63 (Tour A, +30) → 84 (Tour B, +21).
