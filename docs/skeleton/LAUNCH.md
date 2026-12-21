# Skullduggery: what's left before publishing (2026-12-16)

The user wants to publish today. Gameplay, UI, economy, bots, voice and anti-cheat are in
(murder-tour.md, passes 17 to 19). This is what stands between here and a public game, in order.

## 1. Must do before publishing

| # | What | Who | Notes |
|---|---|---|---|
| 1 | **Commit the work** | Claude, when asked | Nothing for Skullduggery is committed: about 190 changed files on the MD repo. One crash or a bad sync loses weeks. |
| 2 | **Real knives, revolvers, hats, pets** | Claude in Blender, user uploads | The base Dio knife, karambit, butterfly and revolver are in-game (ReplicatedStorage.WeaponModels, lit). All four bases (Base_Knife, Base_Karambit, Base_Butterfly, Base_Revolver, textures packed) are in Desktop\Roblox Assets\Skullduggery\weapon bases.blend (revolver added 2026-12-16). The skins (Gilded, Ruby, Pearl...) are still built from parts. Plan below. |
| 3 | ~~Loading screen and opening~~ | done (sixteenth pass) | The graveyard opening; the map holds 3.75 s. |
| 4 | **Doubloon packs on sale** | User, Creator Dashboard | Each pack needs a developer product (config/Cosmetics.Packs `product`, 0 = shows SOON). Five products: 49, 99, 199, 449 and 999 R$. Send the ids and Claude wires them in. |
| 5 | **Experience Questionnaire** | User, Creator Hub | Needed for the maturity label. The game shows violence (stabbing, shooting), no blood since the fourteenth pass; answer it honestly. |
| 6 | **Voice chat on, private servers on** | User, Game Settings | Voice is heard only in bought private servers (services/Voice), so allow voice AND private servers. Pick the price once: changing it cancels every subscription. |
| 7 | **Icon, thumbnails, description** | User (Claude can draft the text) | Thumbnails from Play captures; the trailer idea is in TRAILER.md. |
| 8 | **Play it on a phone** | User | The Redmi: side menu, invite window, vote, ghost DOWN button. |
| 9 | ~~Delete Workspace.Death~~ | done 2026-12-16 | With the Toolbox kits moved out of Workspace and the balisong out of StarterPack. Saved (version 1002). |

## 2. Can wait until after launch

- **Referral reward banner** (Creator Hub, Engagement, Referral Rewards). Roblox only allows it
  once a game has been live for a day. It shows the friend rewards at the top of Roblox's invite
  window ("Free pet for your first friend"). The rewards already work without it.
- Server Authority: the user prefers the hand-made server check (eighteenth pass).

## 3. The loading screen and opening: plan (done in the sixteenth pass; kept for the research)

Research: Roblox's [Loading screens guide](https://create.roblox.com/docs/players/loading-screens)
(ReplicatedFirst, RemoveDefaultLoadingScreen, hold until `game.Loaded`); DevForum
([a workflow](https://devforum.roblox.com/t/2617876),
[tips](https://devforum.roblox.com/t/tips-on-making-a-loading-screen/269976),
[a cutscene loading screen](https://devforum.roblox.com/t/cutscene-loading-screen/811214)):
- Never show the world before it has streamed (people walk on invisible parts, grey avatars).
- Preload the first things seen with ContentProvider.
- A camera intro is the camera tweened between waypoint CFrames; any blur gets cleaned up after.

The plan, in Skullduggery's look (paper, ransom letters, night):

1. **Under 1 s**: the paper title card (what's there now, but drawn art: the user's loading art,
   image id in loading-screen-d320 memory, not shapes).
2. **While the lobby streams** (3.5-4 s, the floor already decided): a short opening shot over
   the world. A slow push through the lobby's gate at night, the lantern tree, the museum's
   silhouette, the eyes opening past the gate. It runs on the client's own copy of what's
   streamed so far (RequestStreamAroundAsync on each shot first), on fixed waypoints.
3. **Fade to you** standing in the lobby (the eighteenth pass's rule: no run to the lobby).
4. Skippable with any key or tap after the first second. Seen in full on a first visit only;
   returning players get only the card.

## 4. Real items: plan

The user: "we'll need like good gun models... gun packs out there... download and we edit it
properly, not just built off of Roblox parts."

**Sources (free to use in a sold game):**
- [Quaternius, 50 low-poly guns](https://quaternius.itch.io/50-lowpoly-guns), CC0 (no credit
  needed), plus the [Ultimate Gun Pack](https://opengameart.org/content/low-poly-guns-pack), CC0.
- [Low Poly Firearms](https://chilly-durango.itch.io/low-poly-firearms), CC0, has a detective
  revolver.
- Knives: Quaternius' [low-poly medieval weapons](https://opengameart.org/content/low-poly-medieval-weapons)
  (CC0, daggers) and [this melee pack](https://drxwat.itch.io/melee-weapon-pack).
- Kenney's weapon packs (CC0).
- Poly Pizza through the Blender MCP (CC0 or CC-BY with credit), for hats and pets.
- Avoid CGTrader's "free" models: their licences vary and some forbid games.

**The pipeline** (docs/architecture/asset-intake.md method; memory: Blender to Roblox FBX
pitfalls):
1. Download each pack into its own folder (untrusted data), and open it in Blender.
2. Keep each model's own shape and fix it to fit the bony hand: the grip at the origin, the
   barrel along -Z, scaled to the skeleton, and under about 2k triangles.
3. Re-colour to the game's palette, flat, with the black outline look the skeletons have.
4. Export FBX to Desktop\Roblox Assets\Skullduggery\, one file per item. The user imports them
   (never a bulk upload).
5. util/CosmeticModels swaps the part-built model for the MeshPart. The skins' `paint` maps are
   redone to the mesh's materials.

**How many**: 9 knives, 7 revolvers, 7 hats, 3 pets (config/Cosmetics). The revolvers and knives
are held in every tour, so they come first.

(The Blender MCP works again since 2026-12-16: the knife bases were imported through it.)

## 5. Store page text (2026-12-19)

Set in Creator Dashboard: the game > Publish Settings > Game Details (genre changes allowed once every 30 days).

- **Name:** Lights Out and Murder
- **Genre:** Survival
- **Subgenre:** 1 vs All (Roblox: "players have different roles and a win condition. Typically one
  player is 'it'". Murder Mystery 2 sits here too. Roblox has no social-deduction subgenre.)
- **Name:** Lights Out and Murder 🔪 (50 characters at most; a tag like [NEW] in front is what
  the big games do for updates)
- **Promotional line** (ads, the group's shout, anywhere one line is asked for):
  Lights out. Someone dies. Point your revolver at the murderer before it happens again.
- **Description** (the 2026-12-19 second version, in the big games' style: a hook, the roles
  with emoji, the rewards, then like and favourite; under 1,000 characters):

(2026-12-21: "bet on" became "guess": the content questionnaire says the game has no gambling, and a
reviewer reading "bet" might think otherwise.)

```
🔦 LIGHTS OUT AND MURDER 🔪

A night tour of a haunted museum. One guest is the MURDERER. Nobody knows who.

💡 The lights go out... someone dies.
🔫 The lights come back on, and every guest points a revolver at a suspect. Most revolvers? They get shot!

🔪 MURDERER: Kill in the dark. Blend in when the lights come back.
🕵️ GUESTS: Watch who stood where, follow the curator's clues and vote together.
👻 GHOSTS: Died? Float on, predict the next victim and guess the murderer.

💰 Earn doubloons every tour
🎩 Hats, knives and revolvers in the shop, new stock every hour
🎁 Daily rewards, records and free prizes for inviting friends

💀 SKULL CLUB: 4,000 doubloons every month, x2 doubloons from tours and a gold chat tag!

👍 Like and ⭐ Favorite for updates!
```
