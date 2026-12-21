> **Newer handoff: `HANDOFF-2026-12-17.md`. Read that first; this one is from 2026-11-24.**

# Skullduggery: where we are (handoff, 2026-11-24)

Read this first when picking the project up in a new session or from another account. It sums up a long working session. The design source of truth is still `draft-v2.md` (decisions block at the top) and `museum-layout.md`. This note says what is BUILT, where it lives, and what's next.

## The game in one paragraph

Skullduggery is a skeleton social-deduction game (Murder Mystery 2 meets Among Us), built inside the Monster Delivery (MD) Roblox place. One Bad Bone, one Detective who sees footprints on "mess" (floor patches like sand, puddles, spa mud), and innocents doing ~3 s museum jobs that a public job board logs. Comedy first. The setting is the Bone Museum at night. Rules: `rules-v2.md`, `draft-v2.md`.

## Where things are

- **Repo:** `C:\Users\rowan\Desktop\Github\monster-delivery` (Rojo project `default.project.json`, place id 71845290407003).
- **Run Rojo:** `rojo serve default.project.json --port 34873`. Rojo 7.7 **crashes on temporary files in watched folders**: editors that save via a temp file and rename (and `sed -i`) kill it. Write files directly (e.g. `cat new > file`), and restart Rojo if it dies. After a crash the Studio Rojo plugin must be reconnected by hand (Connect button).
- **Nothing for Skullduggery is committed yet.** The MD repo also has many uncommitted MD changes from earlier sessions (`git status`). Commit only when the user asks.

## What is built (all greybox, all checked in Play)

| Piece | File | Notes |
|---|---|---|
| The museum | `src/shared/config/MuseumLayout.luau` (data), `src/server/services/Museum/init.luau` (builder) | Built at server start from the data. ~300 x 215 studs. Change `MuseumLayout.Scale` and everything rebuilds to size. |
| Foyer spawn | same | Every spawn lands in the Foyer (`MuseumLayout.SpawnHere`); `services/Station` no longer moves people to the MD HQ/pod. BONE MUSEUM pad by the HQ spawn tube and BACK TO LOBBY pad in the Foyer. |
| First person | `src/client/controllers/FirstPerson/init.luau` | LockFirstPerson; your own body shows except the skull; eye point forward with a wall pull-back; arm swing damped on your own screen (shoulder 0.15, elbow 0.3), no camera bob. |
| Foyer mirror | `src/client/controllers/Mirror/init.luau` | A mirrored copy of the Foyer behind glass, and a FULL character clone per nearby skeleton, posed each frame from the opposite-side joints. This is the only way 3D clothing shows in a mirror. |
| Players' clothes | `src/server/services/Outfit/init.luau` | **OFF since 2026-11-25** (not in GameMode): everyone loads in as a plain skeleton; cosmetics will be made and sold in game. Kept as the worked method: each skeleton wore its player's **hats** and **3D shirts/t-shirts/sweaters/jackets only**. Works for any avatar: invisible stock-body cages scaled to the skeleton, lined up joint to joint, so layered clothing wraps the bones. Classic 2D shirts can't work on bones. Sleeves end mid-forearm, arm cages slim. |
| Outline LOD | `src/client/controllers/OutlineLod/init.luau` | Keeps the black bone outlines ≥1.5 px at any zoom; far away it swaps to a black Highlight silhouette. |
| The skeleton | `StarterPlayer.StarterCharacter` in the place; built by `tools/blender/skull_skeleton.py` | R15 joints + Jaw, scale 1.6 (~7.7 studs), black inverted-hull outlines. Default skeleton is final for now. |

## The museum layout (v4, built)

- 9 rooms, mostly sharing walls: Dino Hall (hub, Bell), Egypt, Space, Café, Storeroom (dead end), Ocean Hall, Bone Spa (thumbnail room) with the Sauna sub-room, Foyer + Gift Shop (lobby, front doors, mirror), Pirate Ship.
- 2 corridors: the Tomb Tunnel (zigzag, 16 wide) and the Long Gallery (20 wide, one bend before the Foyer, side doors to Café and Storeroom). The Dock Walk and the Bone Vault were removed by the user.
- Height: roofs everywhere. Dino Hall balcony at +25 joined by high doorways to Egypt's climbable pyramid and the Space deck. Staircases stay against walls and **turn** (two flights + a corner landing). Ocean pit −4, Spa tub −3, ship deck +6.
- Full detail and every user decision with its reason: `museum-layout.md`.

## Rules the user set (keep them)

- **Headroom 24 studs** above anything you stand on (a jump lifts the head ~21.5). The builder warns if broken.
- **Width:** corridors, doors and stairs ≥12 studs clear (2.5 skeletons); corridors were then widened again (tunnel 16, gallery 20).
- **No white floors** (ivory feet vanish): walkable colours ≤0.3 luminance (lighting renders ~2x brighter). For the greybox, **one floor colour everywhere** (`MuseumLayout.FloorColor`); each room gets its own floor when modelled, room by room.
- **Stairs turn** in corners; never a straight flight from a corner along a wall, never free-standing in the middle of a room.
- **Keep features simple: "remember still Roblox".**
- Player clothing: **none from players' avatars** (2026-11-25, the user: "we'll need to be selling cosmetics. So we won't be allowing people to load in with their clothes"). Everyone is a plain skeleton; in-game cosmetics (hats and the like) will be made for the skeleton. The old rule (only hats and 3D tops) is what services/Outfit proved can be fitted.
- Map size is MM2-like (150–225 studs square for normal avatars); WalkSpeed 42 stays (the user finds it funny). If rounds feel too fast, walk speed is the knob, not the map.

## The place runs Skullduggery only (2026-11-24)

- `src/shared/config/GameMode.luau` lists the services and controllers that load: Data, Policy, Analytics, Audio, AntiCheat, Museum, Outfit, Sky / Input, Audio, FirstPerson, Mirror, MuseumLighting, Music, OutlineLod. Monster Delivery's code stays in the repo but is never required.
- Monster Delivery's world assets are in **ServerStorage.Archive.MonsterDelivery** (Workspace: JungleTown, CloudPostHQ_shell, clouds, SkyPortal, the old desk and SpawnLocation; ServerStorage: PodProps, Vehicles, JungleKit, WorkshopMachines, Baseplate; ReplicatedStorage: StorkAssets, Assets). Kept for future maps (a jungle map). To bring a system back: add its name to GameMode and move its assets back.
- The loading screen is Skullduggery's (dark, "SKULLDUGGERY") and lifts once the Foyer has streamed in. Music is only the museum track.

## Decided 2026-11-24 (build later)

- **Every round starts in the Foyer**, with an intro **cutscene** of the skeleton players entering the museum; then they go off to do their jobs.
- **Every room is dark** like the Foyer's night look, and **players carry a torch** to find their way and do their jobs. The Foyer's lighting is the reference.
- **Museum music:** `rbxassetid://1840776993` (controllers/Music plays it while you're in the museum).

## Mouse, menus and sound in first person (2026-11-24)

- **No on-screen menu or hints** (the user: "breaks immersion"). A MENU button + panel was tried and removed.
- **Hold Left Alt** frees the mouse to click Roblox's top bar (menu, more, chat, mic); let go and it locks (`controllers/FirstPerson`, a zero-size `GuiButton.Modal` button shown while Alt is held). Roblox's own keys still work: Esc menu, / chat, Tab player list. Phones are never locked; controllers use Start/Select.
- **The cursor is hidden** unless the mouse is free (Alt held or Roblox's menu open). `UserInputService.MouseBehavior` keeps reading LockCenter while Modal frees the mouse, so don't use it to detect a free mouse.
- **Museum music** plays at Sound.Volume 1.8 (`controllers/Music`; 0.4 was inaudible). PlaybackLoudness ignores Volume, so judge it by ear.

## The torch, plaques, labels (2026-11-24)

- **Torch:** the user's `Flashlight` tool lives in `ServerStorage.Skullduggery.Flashlight` (moved out of Workspace; its scripts checked: safe; the arm-aim script's endless loop fixed). `services/Torch` gives every spawn a copy at **70% size** (the original is thicker than the bony hand) and adds a `RightGripAttachment` running through the middle of the hand from the wrist (the rigid hand can't curl; this reads as a grip). Hotbar slot 1; click toggles the light (server script, everyone sees it).
- **First person** keeps the torch arm's full hold pose (only the other arm is damped).
- **Mirror:** the clone mirrors joint C0/C1 as well as Transform (scripts aim by C0), holds a held tool in the OTHER hand (grip weld moved and turned mirror-wise; the tool becomes a plain model), and copies the tool's light on/off.
- **Founders' plaques** read HEAR / SPEAK / SEE (top hat / bonnet / monocle), the first clue of a cross-map mystery (what it unlocks is still to be planned).
- **Room labels** disappear while you're inside that room or corridor (`controllers/RoomLabels`).
- **Mirror peeker** now 70% chance per look, 10 s cooldown, 1.5 s look.

## Torch beam, minimap, Foyer glow (2026-11-24, later)

- **Torch light:** "Shadow" spotlight 2.4 / 40 studs / 40°, "Light" a soft short fill 0.45 / 12 / 85°. The torch's own parts cast no shadow. The tool as saved starts switched on.
- **Visible shaft** (`services/Torch`, `addShaft`): Roblox lights never light the air, so 24 flat Beams fan round the beam's axis (8 planes x 3 widths), nearly see-through, glowing, fading along 22 studs; they switch with the "Shadow" light. **No texture and TextureSpeed 0**: a Beam scrolls its texture by default, and `gradient.png` sent a bright band travelling from the torch to the wall every second (the user: "it should just be a steady one"). Checked steady by video.
- **Torch arm in first person** (`controllers/FirstPerson`): no run animation on it, and its turn is locked to the camera (taken on the first held frame; the shoulder turns whatever undoes the body's breathing and sway, rotation only so it stays on the shoulder). Others still see the full animation.
- **Minimap** (`controllers/Minimap`): a small rounded square (124 px, 100 on phones) at the **very top right, level with Roblox's buttons** (IgnoreGuiInset + `TopbarInset.Min.Y`; the user: not under Roblox's bar). It is a ViewportFrame with a copy of the museum minus ceilings, roofs, lamps and labels ("without the roof"), lit flat, camera straight down through a 12° lens, 80 studs across, **north-up, never rotating**. You are your own **Roblox headshot** in a gold ring (18 px, 15 on phones; 26 was "a bit too big") with a small gold pointer circling it for facing. No names inside; the room you're in is named under it. Only the building and you, never other players.
- **Foyer lamps** (`MuseumLayout` light kind `"Glow"`, placed by `services/Museum`): each wall lamp shade and the desk lamps and chandelier get a soft warm halo (a BillboardGui of 12 stacked faint circles; Roblox's `glow.png` is a dark disc and drew a smudge) and the wall lamps a faint warm wash (PointLight, no shadows). `GlowColor` #FFA856.
- **Lamp dimming** (`controllers/MuseumLighting`): a modelled room's lamps sit at 85% while you're in it and 30% from anywhere else (so the Foyer doesn't flood the rooms next to it), fading.
- **Room names** fade out over 0.7 s as you enter (`controllers/RoomLabels`).

## Doors, torch battery, round map (2026-11-24, later still)

- **Swing doors** (`services/Doors` builds and decides, `controllers/Doors` swings and creaks; `MuseumLayout.Doors` entries with `swing = true`, settings in `MuseumLayout.SwingDoor`): plain panelled wooden double doors, built in Roblox (not Blender), in the Foyer's three doorways (Spa, Pirate Ship, Long Gallery). Full doorway height (24): the doorways are that tall so a jump never hits a head, so no fixed panel above. Anyone within 9 studs opens them, swinging AWAY from whoever came first; they close 1.2 s after the last person goes. Every opening creaks from the doorway (Pro Sound Effects "Wood Door Creak Squeak 2", `rbxassetid://9120839010`), a 3D sound heard out to 90 studs, so the rooms next door hear it (the user's point). Doors don't collide (they always open first; a solid swinging door shoves people). Not shown in the mirror's reflected room.
- **Torch battery** (`services/Torch`): `TorchCharge` player attribute 0-100, full at each spawn, drains only while the torch is out AND on (a full charge = 180 s of light), at 0 the light goes out and clicks won't relight it. `Torch.charge(player, amount)` is for the jobs and puzzles to call (none do yet). The user's On/Off script is switched off in each copy; the service does on/off, keeping the as-made look (the soft fill starts off).
- **Torch slot** (`controllers/TorchSlot`): replaces Roblox's hotbar (CoreGui Backpack off). Bottom centre: the torch body drawn in 3D, "1" key, percentage, a battery bar under it (gold, red under 20%); gold rim while held. 1 / L1 / tap toggles. An icon for it is still to come (the user).
- **Minimap** is round: a UICorner on the ViewportFrame itself clips the 3D view to the circle.
- **Mirror** drops its copy when something leaves your body too, so a put-away torch leaves the reflection; the shaft's on/off is copied.
- Rojo crashed on a new folder's temp file; files written since were pushed into Studio by hand. **Reconnect the Rojo plugin** before more edits, or they won't reach Studio.

## Doors sooner, torch light where it lands, darker-but-readable rooms (2026-11-24, last)

- **Doors open on your own screen at once** (`controllers/Doors`): your approach opens the door locally by the server's own rule (`SwingDoor.nearStuds` 11 + `leadSeconds` 0.7 of your speed), with no network round trip; others' doors follow the server's `Open`. A door opened the server's way is never flipped in your face. Measured running (25.6): starts opening 27 studs out, fully open by 8.
- **Torch** (`controllers/TorchShaft`, new; every torch on every screen):
  - **The shaft** stops where its middle ray lands (it ran through stairs and walls), fading over its last 2 studs. A short shaft is fainter, since end-on it lay over its own spot.
  - **The spot** is drawn as well as lit (the real spot vanished close up and on stairs). It is projected like a slide: rays across the cone find the faces the light lands on (step fronts and treads, walls, floors), and the cone's cross-section is drawn on each, cut to that face and carried onto flush neighbouring blocks. Edgeless surfaces are bounded to where rays landed. In a modelled room it is lifted onto the skin (the floor mesh's top, the ceiling's underside, 0.7 off walls), because rays pass the room meshes and land on the greybox behind.
  - The rays skip parts with `LightPasses` (the stairs' invisible ramp).
- **Stairs:** the invisible `StairRamp` no longer casts shadows (it hid the torch on every step) and lets light pass. The visible `Step`s now take rays (`CanQuery`), still don't collide.
- **Music** volume 3 (was 1.8: "increase by a noticeable amount").
- **Darkness:** `Lighting.Ambient` 38,42,60 / Outdoor 24,28,42 (44,48,68 was "a bit too well, a tiny bit more").
- **Distance darkness:** the Sky service's Atmosphere goes black inside the museum (Density 0.4, Color/Decay black, Glare/Haze 0). Near you the room is at the Ambient level; further off it fades toward black, so the far end of a corridor is hard to read and the killer can creep up. A grey or blue colour makes the haze glow lighter instead, so it must stay black. The original 30,34,50 was "pitch dark"; 64,68,92 was "too light, no need for the torch". The user asked for "a balanced middle ground".

## Darkness middle ground, map arrow, torch ON/OFF (2026-11-24, later)

- Museum Ambient 41,45,64 / OutdoorAmbient 26,30,45: halfway between 44,48,68 ("I can still see a bit too well") and 38,42,60 ("a bit too dark"). The black distance fog (Atmosphere Density 0.4) is unchanged.
- Minimap: the facing pointer is now a gold arrow (18 px, 15 px on phones) just ahead of your headshot ring, with a dark edge, instead of a small tip on the ring ("really hard to know where I'm looking").
- TorchSlot: the word ON (gold) or OFF (ivory) above the slot; ON only while the torch is out and switched on. services/Torch keeps the tool's `On` attribute in `setOn`. The word pops when it changes.

## Loading screen waits for the Foyer's light; a touch brighter (2026-11-24, later)

- The Foyer stayed black for a while after the loading screen lifted. Measured in Play: it was NOT the lamps streaming (all there), NOT the Lighting values, shadows, Sky, Mirror or outfit. Roblox's own lighting builds up over the first ~255 frames after joining, then the room snaps lit (no API reports it).
- `replicatedfirst/LoadingScreen` now holds the cover until, on this device: game loaded + character; the Foyer with all its lamps (services/Museum writes `Lamps` on each modelled room); its content downloaded (ContentProvider); InMuseum set and faded in; `LIGHT_FRAMES` (320) frames drawn since joining; 10 smooth frames. 45 s cap. Then the cover fades out over 0.4 s. It prints `[LoadingScreen] ready in N s, F frames`.
- Counted in frames, so a slow device waits longer by itself. Background Studio (~14 fps) took ~26 s; at 60 fps it is ~5-6 s. If a device still shows the dark gap, raise LIGHT_FRAMES.
- Ambient 43,47,66 / OutdoorAmbient 27,31,46 ("just a bit more brighter again" from 41,45,64).

## Full map, bone sounds, mirror RUN, the case skull; Roman Baths modelled (2026-11-24, later)

- **Brighter:** museum Ambient 46,50,70 / OutdoorAmbient 29,33,49 ("brighten the dark rooms just a bit more" from 43,47,66).
- **Torch drains 60% faster:** a full charge lasts 112.5 s (was 180).
- **Full map** (`controllers/Minimap`): M (D-pad up; a tap on the corner map on phones) opens the whole museum in the middle of the screen, in its own ScreenGui at DisplayOrder 100 (over every other UI), dimmed behind, with room names and your headshot + facing arrow; M / tap closes. The corner map's 3D view is moved into it (one museum copy). A key-cap hint "M FULL MAP" (phones: "TAP FOR MAP") sits under the corner map. New input action `Map`. **No pings** (the user decided: unfair to the killer).
- **Bone sounds** (`controllers/BoneSounds`, new): every walking skeleton rattles softly (`rbxassetid://109913671094159`, 0.3, heard to 45 studs; Roblox's plastic footsteps muted). Every death plays the break-apart (`126181727887260`) from the body, replacing Roblox's "uuhhh". Your own death plays the kill sound (`112680636998289`) in your ears: there is no killer yet, so any death plays it; when the kill exists it should cue this instead.
- **Mirror:** the room's lettering is copied onto the reflection (readable, not reversed); the founders' HEAR / SPEAK / SEE read **RUN / RUN / RUN** in dark red, only in the mirror. **The case skull** (`MuseumLayout.MirrorSkull`): in the mirror only, the Skull of the Month whirls round twice when you look in (0.6 s), stops facing you, its eyes light red (neon + red light), and it follows you while you look; look away and it is back as it was. Needs `FoyerMirror.fbx` re-imported (it now has `FoyerMirror_CaseSkull` and `FoyerMirror_CaseEyes`, split out by `museum_rooms.py split_case_skull`); until then the console warns "no case skull" and nothing spins.
- **The Spa becomes the ROMAN BATHS** (the user: a spa makes no sense in a museum; "more museum themed because now we'll be making multiple maps"). Modelled in Blender (`build_baths` in `tools/blender/museum_rooms.py`), exported to `Desktop/Roblox Assets/Skullduggery/Museum/Baths.fbx`, previews in `.../Museum/previews/`. **Waiting for the user's approval before it goes into Studio.** What it is: an excavated Roman bath house shown in the museum: Pompeii-red painted walls (black dado, ochre-framed panels, dolphin vignettes, black frieze with dentils), a coffered barrel vault with a moonlit skylight, the Great Bath (the old tub: travertine coping, green-tiled lining, steps over the greybox ramp, a bronze dolphin fountain spilling into it), four excavated columns (two broken), the Memento Mori floor mosaic (skeleton with wine jugs, tile by tile) behind ropes, a bath-kit display case, an amphora rack, a hypocaust cut-away model, lead pipe with a stopcock, two marble skeleton "emperor" busts, lectern labels; the Sauna becomes the **CALDARIUM** (hot room): a temple front in travertine on the hall side (pilasters, pediment, CALDARIUM inscription), inside marble benches with towels and clogs, a labrum basin, a cold brazier, painted panels, flue tiles showing through broken plaster.
- **To move the Baths into Studio (after approval):** the user re-uploads `museum_palette.png` (10 new colours on its end: PompeiiRed, Ochre, Travertine, TravertineDark, BathWater, BathWaterDeep, Verdigris, Terracotta, Lead, TileRed) and gives the id for `PaletteTexture`, and imports `Baths.fbx` into `ServerStorage.Skullduggery.Rooms`. Then MuseumLayout: rename Spa -> Baths (label ROMAN BATHS), Sauna -> Caldarium (label CALDARIUM), SpaTub -> GreatBath, door names follow; Baths ceiling 24 -> **34** (the vault; nothing below 24), check the Caldarium's walls rise to 34 on the hall side; `Modelled.Baths` with solid = Columns, Fountain, Solid, CaldariumProps, Ropes (the rest walk-through), glass = Glass, water (Baths_Water) see-through, glow = LampGlow, the lamps' Glow lights and Moon panels under the skylight, and the signs table `build("Baths")` prints. Collision fidelity in Edit as for the Foyer.

## Roman Baths in Studio (2026-11-24, later still)

- The user approved and imported: palette re-uploaded as `rbxassetid://140327052322246` (`MuseumLayout.PaletteTexture`), `Baths` moved into `ServerStorage.Skullduggery.Rooms` (solid meshes PreciseConvexDecomposition, the rest Box), the new `FoyerMirror` (with the case skull) replaced the old one in `ReplicatedStorage.Skullduggery.Rooms`. Both had come in under Workspace.
- MuseumLayout: Spa -> **Baths** (ROMAN BATHS, ceiling 34), SpaTub -> **GreatBath**, Sauna -> **Caldarium**; doors follow. `Modelled.Baths`: solids, glass skylight, see-through water (new `water` field: Transparency 0.35, a little reflectance), seven lamp-shade Glows, three faint Moon panels under the skylight (0.55: at the Foyer's 1.4 the pale stone glared, "too bright"), five signs.
- `services/Museum`: greybox walls and ceilings wholly inside a modelled room are hidden (still collide), so the Caldarium's roof slab and lintel no longer show over its temple front, and the skylight sees the night sky; no greybox room label inside a modelled room (the floating "CALDARIUM").
- `controllers/TorchShaft`: no drawn spot on meshes (columns, the dolphin): a flat disc per facet broke into bright streaks on curves; the torch's real light shows there.
- Checked in Play: Baths placed, darker, no label, case skull in the mirror turns to face you with red eyes. Not yet seen: the torch on a column after the fix (the user's to try). The loading screen took 45 s on this start (it waits for every room's lamps): watch it.

- **Darker everywhere** (the user, with screenshots: inside the Baths was "still too bright"; it should look like it does from the Foyer's doorway, "that type of dark, where the torch actually makes a difference... I can't make out someone's silhouette until I have my torch out", and the same for every room): room lamps and moon panels no longer come up to 0.85 when you walk in; they burn at `MuseumLayout.LampLevel` (0.3, what they were from outside) everywhere, set once by `services/Museum`. The per-room dimming in `controllers/MuseumLighting` is gone. Ambient unchanged (46,50,70): the doorway look the user picked is ambient plus 0.3 lamps. Place saved (version 490) with the Baths and the new FoyerMirror in storage.

- **Approved darkness** (the user, 2026-11-24, of the Baths: "the whole look of the room, it's perfect"): this is the reference for every room. The middle under the skylight was a little lighter, so its moon panels went 0.55 -> 0.3 (0.09 after LampLevel). Checked in Play: the centre now matches the sides.

## Doors a bit closer; the Pirate Ship becomes the VIKING HALL (2026-11-24, later)

- **Foyer doors open closer:** `SwingDoor.nearStuds` 11 -> 8 and `leadSeconds` 0.7 -> 0.3 (the user: "they open when I'm a bit far... if I'm at the center of the room, the door isn't opening"). At a run that is ~16 studs out instead of ~27; your own screen still opens your door with no network wait, swinging in the time you need to reach it (0.2 s at the fastest).
- **The Pirate Ship is replaced by the VIKING HALL** (the user: pirate ship isn't museum-fitting; style it like the Roman Baths; picked from Medieval Armoury / Shipwreck Gallery / Viking Hall / Gems & Minerals). Modelled by `build_viking` in `tools/blender/museum_rooms.py` (run headless, since the Blender MCP link was down: `blender -b art/skullduggery/museum.blend -P <runner>`; the .blend is not saved, the script is the source). Exported to `Desktop/Roblox Assets/Skullduggery/Museum/Viking.fbx`, previews in `.../Museum/previews/viking/`. **Waiting for the user's look before it goes into Studio.**
  - A longhouse hall: field-stone footing, board-and-batten oak walls, a carved knotwork frieze, carved door frames; a pitched timber roof (tie beams at 30 = 24 over the platform, rafters, purlins, ridge 39.4, **ceiling 40**) with a smoke hole over the hearth for moonlight; slate flag floor.
  - The +6 platform is a reconstructed longhouse floor: oak planks, carved edge beam, timber steps with rope rails up the gangplank; roof posts, a long stone hearth with a cauldron on a tripod, sleeping benches with furs, bowls, a drinking horn and a tafl game mid-play, the high seat between carved pillars, a warp-weighted loom, a sea chest.
  - Floor exhibits: the dragon prow (clinker hull on a cradle, S-curved neck, snarling head, shields on the gunwale) roped off in the east; a painted rune stone (serpent band of runes, a ship) in the NE; the warrior's grave case (skull turned to look at you: "HE WAS FACING THE OTHER WAY"); a weapons wall case; the helmets case ("THE TRUTH ABOUT HORNS / VIKINGS NEVER WORE THEM"); the silver hoard; the voyages map; a ship tapestry with a bench; shields and spears on the walls; ten brass wall lamps.
  - Palette: 5 new colours on the end (Oak, OakLight, Slate, SlateLight, RuneStone): the user must re-upload `museum_palette.png` and give the id.
  - **To move it into Studio (after approval):** import `Viking.fbx` into `ServerStorage.Skullduggery.Rooms`; MuseumLayout: PirateShip -> **Viking** (label VIKING HALL, ceiling **40**), door names follow; `Modelled.Viking` with solid = Solid, Ropes; glass = Glass; glow = LampGlow (the ten lamps: x -46.5/-31.5/-10.5/31.5/46.5 at y +-22.9, z 15.55) and a Moon panel in the smoke hole; the signs table the build prints; services/Museum must also hide greybox `Step` parts inside a modelled room (the gangplank's own steps are modelled, 8 of them).

## Viking Hall in Studio (2026-11-24, later)

- The user re-uploaded the palette (`rbxassetid://109506178197233`, `MuseumLayout.PaletteTexture`) and imported `Viking.fbx`; moved into `ServerStorage.Skullduggery.Rooms.Viking` (Solid and Ropes PreciseConvexDecomposition, the rest Box). **Not saved yet** (the place must be saved with Play stopped).
- MuseumLayout: PirateShip -> **Viking** (VIKING HALL, ceiling 40), doors follow; `Modelled.Viking`: solid Solid + Ropes, Glass, LampGlow, ten wall-lamp Glows, one faint Moon panel in the smoke hole, eight signs.
- `services/Museum` also hides greybox `Step` parts inside a modelled room (they poked through the modelled gangplank steps); the invisible ramp still carries you up.
- Checked in Play: placed at (100, 1000, 2910), right way round, no builder warnings; at game darkness only the lamps and the smoke hole read, as approved for the Baths.

## Viking Hall fixes after the first look (2026-11-24, later)

- **Covered signs:** the map, its VIKING VOYAGES plaque, the tapestry and the wall cases sat behind the wall battens (their fronts stand 0.5 off the wall); all moved out in front of them, and the lamps' back plates (which z-fought the battens) moved out to 0.6. Re-exported `Viking.fbx`; MuseumLayout's MapPlaque and lamp Glows follow. **The user must re-import Viking.fbx** (replace `ServerStorage.Skullduggery.Rooms.Viking`, set Solid and Ropes to PreciseConvexDecomposition again).
- **Torch light through the roof** (the user: pointing up "the light just goes through it", and looking up the torch seemed not to work): a modelled room's meshes are unqueryable, so rays ran past the timbers to the hidden greybox ceiling. New `ModelledRoom.lightStops`: invisible queryable boxes (attribute StopsLight) built by services/Museum; the Viking Hall has 23 (tie beams, king posts, wall posts, ridge, the two roof slopes). TorchShaft's rays and shaft stop on them.
- **The drawn spot is back, on real surfaces** (the user missed the circle on walls and on the platform). The flicker had been the disc drawn on the greybox platform top at 6.0, under the planks (6.2), showing through their gaps. The Viking Hall's lightStops now also cover the platform top, each of the 8 steps and the walls at the battens' fronts (0.55 in, doorways left open), and a disc on a light stop sits right on it (SPOT.lift). Hidden greybox Steps are no longer queryable.
- **Torch taken out looking up or down** pointed nowhere you could see: FirstPerson took the arm's hold relative to the camera at that moment. It is now taken as if you were looking level, then follows the camera.
- **Side-door flicker:** a strip of the wall's top plate over each doorway shared the carved lintel's underside; the plate is left out over doorways. Re-exported `Viking.fbx` (needs re-importing again).

## Torch fix and the OCEAN HALL (2026-11-24)

- **Torch taken out looking up or down, the real cause:** the Animator writes every joint's `Transform` after the render step, so `FirstPerson`'s arm turn (set only on the render step) was thrown away; the arm took the walk/hold pose plus the torch's own `Turn` script's C0 aim, which is only right when taken out looking level (measured: 60 degrees off). `holdTorch` now also runs on `RunService.PreSimulation`, just after the animations, and the "level" hold is taken against the shoulder as `Turn` would set it for a level look. Measured in Play: arm within 1 degree of the view, taken out at 0, +60 or -60.
- **The Ocean Hall** ("just like an ocean themed room... use the colors we have", the user): a Victorian natural-history hall, built with the existing palette only (no re-upload). Cast-iron columns and arched ribs carry a dark vault up to a glazed lantern (moonlight); a blue whale skeleton hangs under it, never below 25. Walls: walnut skirting, sea-green tile dado, brass rail, deep blue plaster, a frieze of rolling waves, brass compass roses on the end walls, scallop shells over the doors. Four tanks (kelp forest, coral garden, the deep with an anglerfish, moon jellies), a diving suit in a case, a depth chart, a megalodon jaw, a coelacanth, a shell case, a narwhal tusk. In the pit: a round reef tank, a diving bell, an open giant clam, benches. Fourteen signs.
- **Ceiling 38** (was 30) for the vault (OceanHall and the OceanPit inset). The tank and case glass is solid. Light stops can now `roll` (turn about the room's y axis) for the vault's slopes (`services/Museum`).
- **To import:** `OceanHall.fbx` -> `ServerStorage.Skullduggery.Rooms.OceanHall`; `OceanHall_Solid`, `OceanHall_Glass` and `OceanHall_Ropes` PreciseConvexDecomposition, the rest Box.


### Torch up close (2026-11-24, after the user's Ocean Hall test)
- The lens hangs ~1.5 below and ~3 in front of the eye, so up close the beam passed under signs
  or the lens was already past them. Now (controllers/TorchShaft): your own torch's shaft turns
  to what the middle of the screen looks at; when that is nearer than the lens the shaft hides.
- Your own torch's light is a COPY on a local part (workspace.TorchLight) shining from just in
  front of your eye; the torch's own lights are turned to 0 brightness on your screen. Your own
  body casts no shadow on your screen. Others' torches still shine from the lens (pulled back
  before anything nearer than it, via a LightFrom attachment).
- Every sign now has an invisible SignStop (services/Museum), so the light spot lands on it.
- The Ocean Hall got floor light stops (walkway, kerb, thresholds, pit floor): before, the spot
  over the pit floor was lifted to the walkway height and floated 4 studs up.
- OPEN: right up against a glass case (the diving suit) the suit behind the glass still looks
  barely lit. Hiding the glass locally lit it a little, so the glass seems to dim the light
  even with CastShadow off. Not solved.
## Open / next

1. **The user is checking the feel** of first-person arm swing (just damped further) and the wider corridors.
2. **Build order continues:** greybox done → **lights** next → exhibits and job stations, room by room (each room's look, floor colour and mess modelled then).
3. Job board 15 s rounding (Option B) still undecided; balance sim assumed slower crossings (the user said not to re-run it).
4. Cosmetics later: bone-slot swaps (`ApplyMesh`), our own hats/face items, round colour on eye glow + name tag.
5. The mirror doesn't flip lopsided mesh details (a pocket, writing). No Roblox mirror can.
6. Mirror peeker rates (MuseumLayout.MirrorPeeker): raised to 70% / 10 s; the user to say if that is right.
7. Unverified: the shaft, halos, doors and torch slot on phones; battery length (180 s) and charge amounts per job are first guesses.
8. Unverified (old):  the shaft and halos on phones (both built-in, no uploads); the 30% lamp level seen from the rooms next to the Foyer.

## The Space room (2026-11-24, in Studio)

- Style (the user picked): **an old observatory with the space race on its floor**. `build_space` in `tools/blender/museum_rooms.py`, existing palette only (no re-upload; the PNG is unchanged). About 110k triangles.
- On the deck (+25): the great refractor telescope, a celestial globe, the astronomer's desk lamp, the return capsule. Floor: the lunar lander on a patch of moon dust (SW), the grand orrery in the middle (its sun glows), the BONE-1 rocket (SE), the astronaut skeleton (white helmet shell, brass rim, the skull seen through the glass), the alien skeleton in a specimen jar under the deck, meteorites. Stairs up to the deck along the east wall. A boarded vault with a moonlight slit along its crown.
- `MuseumLayout.Modelled.Space`: solid = Solid, Glass, Ropes; glass, glow (LampGlow), water (the jar), 69 light stops, 14 wall-shade Glows plus the orrery sun, the desk lamp, a cold light in the jar, three faint (0.3) Moon panels down the slit, 15 signs. New `hides` field: the greybox `Platform_SpaceDeck`, `Platform_LandingSpace`, `Rail` and `Step` inside the room are hidden (still collide), since the model draws them.
- Imported by the user, moved into `ServerStorage.Skullduggery.Rooms.Space` (Solid, Glass, Ropes PreciseConvexDecomposition, the rest Box); place saved v509. Checked in Play: placed (modelled=5, no warnings), no greybox deck/step/rail showing inside the room, the model's stairs and deck line up with the greybox, a walk up the stairs reaches the deck (+25), the darkness matches the Baths. Not yet seen: the torch on its exhibits, the signs' lettering up close.

## Day map and night map (decided 2026-11-24)

- Before each round players vote: **day map** or **night map**.
- **Night** = the current look (`MuseumLayout.Lighting`, `LightingEffects`, `LampLevel` 0.3): dark, the torch matters.
- **Day** = `MuseumLayout.DayLighting`: the night look with Ambient 170,170,185 and ExposureCompensation 0.6, the brightened view used for screenshots of the Space stairs, which the user picked as day mode. Eerie, no torch needed.
- Still to build: the vote and switching per round (controllers/MuseumLighting would apply DayLighting over Lighting).
- Fixes from the same pass: every greybox landing and deck now reaches the flight that arrives at it (they were inset half a wall on all sides, leaving a slit of light at each turn; `rampMeets` in services/Museum). The Space astronaut's flag is plain white (a `patches` part over the modelled red flag with a gold star, which looked like a real country's flag).

## The Dino Hall (2026-11-24, in Studio)

- Brief (the user): "skeletons still detailed but simpler than the other rooms and less cluttered, maybe trex and a few others but still visually beautiful". `build_dino` in `tools/blender/museum_rooms.py`, existing palette only (no re-upload). About 121k triangles.
- The hall: warm travertine, an arcade of round arches on dark granite columns with carved capitals carrying the balcony (north, west, east), an iron balustrade with a brass rail, a terracotta frieze of roundels, tall arched windows high on the south wall, round windows high on the end walls, a stone barrel vault on terracotta ribs with a glazed moonlit slot along its crown, stone stairs in the south corners.
- The exhibits, kept few: a T. rex striding at a Triceratops on one long plinth (slate bed, brass edge, steel armature), two Pteranodons hanging from the vault, an ichthyosaur fossil slab under the balcony, three framed ammonites above it, two benches below and two on the balcony. Six signs (THE AGE OF DINOSAURS over the south door). The bones are fossil tan, never ivory, so players' skeletons don't hide among them.
- Skeleton helpers (reusable for later rooms): `cr_path`, `spine_column` (centra, plate-like neural spines, chevrons, processes), `rib_cage`, `long_bone`, `digit`.
- `MuseumLayout.Modelled.DinoHall`: solid = Solid (plinth, columns, benches) and Skeletons; glass, glow, 132 light stops, 16 wall-lamp Glows, three faint (0.3) Moon panels down the slot, the signs; `hides` the greybox balconies, landings, rails and steps.
- Greybox: platforms of the same room and height that meet edge to edge are no longer inset (the Dino Hall's west and east balconies left a 1-stud slit against the north one); `roomOf`/`touches` in services/Museum.
- Imported by the user, moved into `ServerStorage.Skullduggery.Rooms.DinoHall` (Solid and Skeletons PreciseConvexDecomposition, the rest Box); place saved v515. Checked in Play: placed (modelled=6, no warnings), no greybox balcony, landing, rail or step showing inside, a walk up the west stairs reaches the west and north balconies (+25), dark at night with the lamps glowing, and in the day lighting the hall reads well. In day light the fossil-tan bones look pale grey. Not yet seen: the torch on the bones.

- **Glowing T. rex eyes** (the user: "have the eyes on the T-Rex glow when you shine on them", Studio only): `Modelled.DinoHall.glowEyes` puts two hidden neon balls in its sockets (services/Museum, tagged GlowEye); `controllers/GlowEyes` lights them red (with a little red light) while any switched-on torch's beam points at them with nothing in between, and fades them out after (`MuseumLayout.GlowEyes`). Checked in Play with my own torch: lit when aimed at, dark when aimed away. Not tested: another player's torch (it uses their lens's direction).

## Dino Hall flicker fix (2026-11-24)

- The user's screenshot: a white face flickering against a dark stone jamb on the balcony. The greybox doorway under each high opening has side walls reaching 2.5 studs into the hall; they straddle the room's edge, so they were never hidden, and the model's jambs sat inside them. services/Museum `trimToRoom` now cuts any greybox Wall or Ceiling that runs from outside a modelled room into it back to the room's inner wall face (every modelled room). Checked in Play: no greybox inside the Dino Hall's walls, both balconies and the west door clean.
- In the model (a coplanar audit in Blender): the balcony's floor joints lay flush on the flags (now inlaid), the plinth's top was 0.02 under its rim, the wall bands ended flush with the door jambs (now tucked 0.3 inside them), the high openings' sills were level with the balcony floor, balusters flush under the bottom rail, the fascia mouldings' ends flush with the fascia's, and the east door's south jamb shared its face with the stair's end. All fixed in `build_dino`; light stops unchanged (132). Re-imported by the user and swapped into Rooms (Solid and Skeletons PreciseConvexDecomposition); the balcony checked clean in Play.

## Egypt (2026-11-24, in Studio)

- From the layout brief (a crooked pyramid, the sneezing mummy's sarcophagus, deep sand floor, lapis, sand drifts over most of the floor). `build_egypt` in `tools/blender/museum_rooms.py`; four new palette colours (Sand, SandDark, Lapis, Faience; the palette is now full at 64), so Egypt's import brings the updated palette texture with it. About 147k triangles in 18 meshes, none over 18.8k.
- The greybox ramp (21 steps, x -32.5..12.5 along the north wall) is the Great Stair of a stepped pyramid: limestone treads, the flank in masonry courses. The summit (PyramidTop, +25) is a tomb front: a false door, the winged sun, glyph columns, a cavetto cornice in painted stripes, a parapet of rearing cobras over the greybox rail, and the gilded capstone knocked crooked in the far corner ("straighten the pyramid"). Two black jackals lie on gilded shrines before it.
- The sneezing mummy in an open lapis coffin on a lion bier, its gilded anthropoid lid standing behind, a puff of linen dust over its face, velvet ropes, two alabaster tripod lamps, under a glazed light well of moonlight; four papyrus-bundle columns round it carry beams with glyphs. A granite sarcophagus with its lid pushed open, two obelisks at the Tomb Tunnel, a framed papyrus of the weighing of the heart, canopic jars in a wall case and a black mummiform king in the nook behind the pyramid's foot, a sand rake.
- Walls: granite plinth, red dado, block borders, sandstone with hieroglyph columns, khekher frieze, torus and cavetto cornice; a lapis ceiling with gold five-pointed stars. Egyptian doorways (jambs lining the doorway through the wall, 0.1 inside the greybox's faces). Ten signs (TO THE TOMBS, ANCIENT EGYPT, cards). Paint never lies flat on another face; the coplanar audit is clean apart from hidden faces and the shared museum plaque.
- `MuseumLayout.Modelled.Egypt`: solid = Solid; glass, glow; hides PyramidTop, Rail, Step; 54 light stops; 18 Glow lights and one Moon panel at the well.
- Imported by the user, moved into `ServerStorage.Skullduggery.Rooms.Egypt` (Solid PreciseConvexDecomposition, the rest Box). The four new colours showed magenta because services/Museum puts `MuseumLayout.PaletteTexture` on every room; it now points at the texture Egypt's import brought (`rbxassetid://138974986179618`, the full 64-colour palette; earlier swatches unchanged, the Dino Hall checked). Checked in Play: placed (modelled=7, no warnings), no greybox showing inside, a walk up the Great Stair to the summit (+25) and through the high opening onto the Dino balcony, dark at night with the lamps glowing.
- Threshold stones in each doorway and a sill in the high opening (the greybox wall's white top showed there): re-imported by the user and swapped into `Rooms.Egypt` (Solid PreciseConvexDecomposition, the rest Box). Checked in Play: modelled=7, no warnings, no white strip on the opening's floor. Saved v521 (the HTTP 500 had cleared).
- **Shared walls darkened** (services/Museum, every modelled room): each room's door lining stops just short of the greybox wall's far face (so none is flush with it), which left a hairline where the wall's pale end face showed: a white line up the side of the Egypt / Dino Hall high opening. A greybox wall with a modelled room on both sides is now `SHARED_WALL_COLOR` (#141218), so the hairline reads as a dark joint (37 walls). Checked in Play; saved v522. Not yet seen: the torch on Egypt's exhibits.

## The Café (2026-11-25, a cafeteria, in Studio)

- First modelled as a Victorian tea room with the brief's giant milk bottle; the user turned it down ("this milk one not working") and asked for **"a simple cafeteria styled one with benches and tables and some stuff the killer can hide behind"**, dropping the milk bottle and the milk / pancake / broth props (and the chocolate-milk spills). `build_cafe` in `tools/blender/museum_rooms.py`, existing palette only. About 101k triangles in 8 meshes. Exported to `Desktop/Roblox Assets/Skullduggery/Museum/Cafe.fbx` (the tea-room export was overwritten), previews in `.../Museum/previews/cafe/`.
- The room: a steel serving line along the north wall (tray slide, closed food wells, a glass sneeze guard, the till, a stack of trays) before a kitchen wall of steel cabinets and dish shelves with a shuttered hatch and a CAFETERIA sign; eleven long tables with fixed teal benches in rows; a drop ceiling of tiles with fluorescent panels (all glow, one in four casts light); cream-tile dado with a teal stripe under institutional green walls; square green columns; a cream-and-teal vinyl floor. Plain cafeteria posters along the walls (HOT SOUP, WASH YOUR HANDS, FRESH BREAD, TODAY'S SPECIAL, COFFEE, AN APPLE A DAY, PLEASE QUEUE HERE, THANK YOU, COME AGAIN with a cupcake; the user, 2026-11-25: "dont put viking stuff again just normal", then swap the gallery posters too), a clock, a notice board, a mop bucket and a wet-floor sign.
- **Cover for the killer** (a skeleton stands ~7.8, so everything that hides you is 8.5+): behind the serving line; two planter-topped tiled dividers between the middle rows (a gap at the column between them); the tray-and-bin island on the Tomb Tunnel / Baths route; three vending machines; the tall tray-return rack.
- `MuseumLayout.Modelled.Cafe`: solid = Solid, Glass; glass; glow (LampGlow: the panels' diffusers); 11 light stops (walls, floor, ceiling, the dividers); 12 panel Glows; 11 signs. Checked: the module loads in Studio; the room is skipped until imported.
- Flicker: the coplanar audit (scratch script) is clean apart from hidden faces (column shafts resting on their bases, door kick plates at the floor).
- Imported by the user, moved into `ServerStorage.Skullduggery.Rooms.Cafe` (Cafe_Solid and Cafe_Glass PreciseConvexDecomposition, the rest Box; setting the precise hulls froze Studio for about a minute). Checked in Play: placed (modelled=8, no warnings), no greybox showing inside, a walk round the serving line's east end to behind it, dark at night with the panels glowing and the signs lettered. Saved v529. Not yet seen: the torch on its surfaces.
- Still open: the Café's jobs and mess (the brief's are dropped) need redesigning when jobs are built.

- **No flag-like designs** (the user, 2026-11-25: "I never want a controversy. They look like flags"): no star or emblem on a plain coloured field anywhere. The Café's THANK YOU poster (a gold star on red) is now a cupcake on teal; the Space astronaut's flag is now plain white cloth in the model itself (`build_space`), not a white `patches` part over the red-and-star one (a part over it can stream in later or be left out of copies). Both re-exported (`Cafe.fbx`, `Space.fbx`); **the user re-imports both**, then swap them into Rooms (fidelity again: Cafe_Solid, Cafe_Glass; Space_Solid, Space_Glass, Space_Ropes) and delete `Modelled.Space.patches` (and the `patches` code in services/Museum if nothing else uses it).

## The Storeroom and the security desk (2026-11-25, in Studio, saved v535)

- The last room. The user: "just a nice room with mops stuff like that", and picked **janitor + crates** and a **CCTV desk in the Storeroom** (monitors show how many skeletons are in each room, not who; Among Us style). `build_storeroom` in `tools/blender/museum_rooms.py`, existing palette only; about 75k triangles in 7 meshes. Exported to `Desktop/Roblox Assets/Skullduggery/Museum/Storeroom.fbx`, previews in `.../Museum/previews/storeroom/`.
- The room: concrete-block walls (painted green to 4.5 with a yellow course, bare block above), a bare concrete ceiling with three steel beams, pipes and conduit, five caged bulbs (the only lights, dim); concrete slab floor. The one door is on the west wall onto the Long Gallery (room-local y -5.5..6.5).
- **Cover for the killer** (8.6+ tall): three rows of steel shelving with solid back panels (stocked with boxes, cleaning bottles, paint tins, toilet rolls, rags) and three crate stacks on pallets (wooden crates under cardboard boxes); tall stock shelving on the south wall.
- The janitor's corner (north-west): a slop sink and floor drain, a wall rack of mops, a broom and a squeegee, two lockers, a cleaning cart, a mop bucket with its wringer. South-west: a shelf of paint tins, a tool board, a folded stepladder, two folded wet-floor signs. A water heater in the north-east corner, a fuse box by the door, a pallet jack, a KEEP AISLES CLEAR notice.
- **The security desk** (east wall, local y 0..14): a steel desk, a swivel chair, the guard's log, a phone, a mug, and a 4 x 3 bank of CRT monitors under a SECURITY sign. Each monitor has a label (sign `Cam1`..`Cam12`): DINO HALL, EGYPT, SPACE, CAFÉ / OCEAN HALL, ROMAN BATHS, FOYER, VIKING HALL / TOMB TUNNEL, LONG GALLERY, STOREROOM, and the 12th is dark, labelled NO SIGNAL. The screens are part of the LampGlow mesh (a dim green glow). **The live head counts are not coded yet** (the user: model now, code later). Screen centres for that code (room-local Blender coords; normal -x, each 2.45 x 1.6): TombTunnel (20.44, 12.25, 4.45); LongGallery (20.44, 8.75, 4.45); Storeroom (20.44, 5.25, 4.45); OceanHall (20.44, 12.25, 7.25); Baths (20.44, 8.75, 7.25); Foyer (20.44, 5.25, 7.25); Viking (20.44, 1.75, 7.25); DinoHall (20.44, 12.25, 10.05); Egypt (20.44, 8.75, 10.05); Space (20.44, 5.25, 10.05); Cafe (20.44, 1.75, 10.05).
- `MuseumLayout.Modelled.Storeroom`: solid = Solid; glow = LampGlow (bulbs and screens); 13 light stops; 5 bulb Glows; 16 signs.
- **In Studio** (2026-11-25): the user imported Storeroom, Space and Cafe; all three swapped into `ServerStorage.Skullduggery.Rooms` (fidelity: Storeroom_Solid, Cafe_Solid, Cafe_Glass, Space_Solid, Space_Glass, Space_Ropes PreciseConvexDecomposition, the rest Box). Play: modelled=9, no warnings, no greybox showing in the Storeroom. The Space flag cover (`patches`) is deleted from MuseumLayout and services/Museum: the plain flag is in the model now.
- **THE SECURITY DESK (built and checked in Play)**. The user's design: the screens glow yellow when idle; press E at the desk and they turn green and each shows its room's name and **only the head count** (EMPTY / 1 SKELETON / 3 SKELETONS); no picture of the room ("too much information", the user). While watching you can't walk, and you can look around freely ("look up and down and sideways"); the camera stands back at the spot where the whole bank fits, facing it at first.
  - `services/Cctv`: a ProximityPrompt (E / ButtonX / tap, "Watch cameras") on an invisible `CctvDesk` part in the Storeroom model; toggles watching; counts living skeletons per room and corridor once a second (`util/MuseumAreas`, rooms win over corridors, the Caldarium counts as the Roman Baths) and sends `CctvFeed`; out of reach (10 studs) or dead ends it; `CctvStop` from the client ends it.
  - `controllers/Cctv`: client-only green SurfaceGui screens in front of the modelled ones (name, blinking REC, the count; the 12th NO SIGNAL), the camera place, your own skeleton hidden from your view, walk and jump zeroed on your own humanoid (this place has no PlayerModule), a STOP WATCHING bar at the top (E / X / tap). The desk prompt is hidden while watching (it stops answering E once the camera turns from it).
  - Data: `MuseumLayout.Cctv` (room, desk, reach, every, screen face and size, the 12 screens with their areas, eye/look/bank for the camera).
  - Checked in Play: idle yellow; E turns all 12 green with counts (1 SKELETON on the Storeroom: me); a scripted camera turn holds; E stops and restores walk, FOV, view and the prompt; walking out of reach stops it. **Not checked: turning with a real mouse / thumb** (the MCP's mouse can't drive a locked mouse), and phones.
- **Rojo stopped syncing** during this work (two rojo.exe on port 34872; the plugin took no changes). Every change was mirrored into Studio with the MCP script edits and checked byte for byte against the repo. Reconnect Rojo before the next code change.
- Still open: the Storeroom's jobs (sort bones, stamp crates, catch the rat skeleton, dust the shelves) when jobs are built.

## Storeroom door, FPS/ping readout, no player clothes (2026-11-25)

- **Storeroom door:** one wide leaf of the same wooden swing door instead of a pair (the user: "one panel instead of 2, can even look like the others"; a steel tech-door design was turned down: "no need for all that, it's a simple door"). `MuseumLayout.Doors` entry LongGallery/Storeroom now has `swing = true, single = 1, height = 21.3` (hung at the south end; 21.3 keeps it under the Storeroom's lintel lining at 21.4). `services/Doors` builds one leaf when `single` is set; `controllers/Doors` already swung any number of leaves. Checked in Play: built, opens away from you into the Storeroom.
- **FPS and ping readout** (testing only): `controllers/DebugStats`, a small pill in the top bar just right of Roblox's buttons. FPS over half a second; ping is `Player:GetNetworkPing()` (round trip, ms). In Studio it reads ~245 ms, which is Studio's own test connection, not a real server. To remove it, drop "DebugStats" from `GameMode.controllers`.
- **No players' clothes:** "Outfit" is out of `GameMode.services` (see the rules above). `StarterPlayer.LoadCharacterAppearance` was already false, so nothing else dresses the skeleton. Checked in Play: 0 accessories.
- **Rojo** on port 34873 syncs again (every edit this time reached Studio by itself, byte counts checked).
- **Next:** the Long Gallery and the Tomb Tunnel (Egypt to the Café), simple (modelled the same day, below).

## The lobby courtyard and the doubloon (2026-11-25, code saved v563; model waits on the import)

The user picked, after turning down the first round of ideas as too complicated: "something simple like courtyard and maybe a gate in front of it. Nothing crazy because it's not the main thing. But it still looks nice and detailed", at night and lit up, with **no theatrics** (the gate is just there, no opening cutscene).
- **Currency: doubloons with a skeleton on them** (the user). Modelled: `tools/blender/lobby.py -- coin` exports `Desktop/Roblox Assets/Skullduggery/Lobby/Doubloon.fbx` (one mesh, front up, radius 1) and `DoubloonIcon.png` (a gold render for the GUI icon; the user uploads it). Front: the game's own skull over crossed bones, beaded rim, milled edge; back: a crescent moon and stars.
- **Centre: the tree's bed, for a Toolbox tree.** The modelled lantern tree was removed (the user, 2026-11-25: "remove the tree ill put one from the toolbox"), with its hanging lanterns and their lights, its trunk collision and the swing rope points (`LobbyLayout.Swings`). The round stone bed stays as its own mesh (`Lobby_TreeBed`, its curb still collides) and the clear cobbled ring to r 16 for congas. **The strings of lights are separate pieces** (the user: "make them individual pieces so when the tree is added they can be manipulated"): each strand is `Lobby_FestoonN` (wire) and `Lobby_FestoonNBulbs` (glows, `LobbyLayout.Model.glow`), and services/Lobby puts the strand's PointLight inside its bulbs (`LobbyLayout.Festoon`), so a moved strand takes its light along. Re-exported `Lobby.fbx` (no tree). Imported by the user and moved into `ServerStorage.Skullduggery.Rooms.Lobby`, with the user's Toolbox tree **`Tree3`** (an old SpecialMesh tree, no scripts) placed inside the model in the bed; its own parts don't collide (its mesh sits 3.6 studs off its collision box) and a layout cylinder is the trunk's collision (walk-tested from three sides). The strands' inner ends disappear into its canopy. Place saved v568.
- **Doubloon icon:** uploaded by the user, `LobbyLayout.DoubloonIcon = rbxassetid://75613452081989` (checked: an Image asset). Nothing shows it yet (no currency display). `Doubloon.fbx` was imported by the user into Workspace (not placed in the lobby).
- Fixed in passing: `Museum.dress` replaced the spec it was given with `Modelled[name]` (nil for the lobby), so the Lobby service crashed on start.

### Round 5 (2026-11-25)
- Intermission 45 s (30 felt too fast; forum examples run 10-30 s for short games, an 8-minute round affords more). P toggles SIT OUT on a keyboard (K/L are dead on the user's keyboard; E, Q, M, 1 taken); the button shows "(P)" when a keyboard is present; ignored during a round. Both checked in Play. The round timer sits in the top bar, level with the FPS readout.
- Economy research notes (Rivals, MM2, Blade Ball, Roblox crate policy): `docs/skeleton/research/Rivals economy and crate design/`.

### Round 4 (2026-11-25, place saved v578)
- New lobby model imported and swapped in (trees regrouped as CourtyardTree / OutsideTree1..28, RenderFidelity Precise on Lobby_Lanterns, Lobby_Lanterns_2, Lobby_Gate).
- A round is 8 minutes (Rounds.RoundSeconds 480) and every timer shows whole seconds ("ROUND 478", "NEXT ROUND IN 24"): the user feels minutes read longer. Checked in Play.
- Music: the museum keeps its song and the lobby its own (the Q test is gone); the lobby's song at 0.5 (1 was too loud).
- **Crates (researched; the user: crates, odds shown, doubloons the only currency, doubloons also sold for Robux):** with one currency that can be earned and bought, crates are paid random items for everyone (Roblox's Paid Random Items docs and the May 2026 "Clarifying Requirements" announcement); for players with ArePaidRandomItemsRestricted the game must apply one of the listed treatments. Recommended: hide crate buying for them and give them crates through free gameplay milestones (the "unpaid, earnable path"), not direct item sales; Rivals hides its cases in restricted regions and gives skins through other routes. Not built yet: waiting on the user.

### Rounds, music, lobby detail (2026-11-25, round 3)
- **Rounds (services/Rounds, controllers/RoundHud, config/Rounds):** the whole server plays each round (researched: MM2 and Flee the Facility run one match per server from an intermission; elevator/pad queues like Doors are for sending parties to their own servers). States on workspace attributes (RoundState Waiting/Intermission/Playing/Ending, RoundEndsAt, RoundNeed); players' InRound and Afk. A top-centre pill shows the countdown or the round's clock; a SIT OUT toggle (bottom right, SetAfk) keeps idle players out. When the countdown ends everyone not sitting out is moved to the museum's arrival point (torch filled), and back to the lobby when the round ends. **The round has no roles, jobs or win yet**: it lasts RoundSeconds (300). MinPlayers is 1 for testing: raise it for launch. The gate's stand-in "Go to the museum" prompt is gone. Fixed: moving players into the museum dropped them through its floor (the user saw it): it wasn't streamed in on their screen yet, so they died and respawned in the lobby; now each destination is streamed in (`RequestStreamAroundAsync`) before the move. Checked in Play: intermission, the move, 12 s standing in the Foyer, the HUD.
- **Music (controllers/Music):** the lobby plays the user's track 124070251933909 (volume 1, not judged by ear yet). **Testing: Q in the museum switches its music between the museum's track and the lobby's** (a note shows which).
- **Torch in the lobby:** kept (so players learn it before a round), and never runs down there: services/Torch holds it at 100 inside the lobby's box.
- **Loading:** it waited for the museum's Foyer lamps, which don't stream in from the lobby, so every join sat at the 45 s limit; it waits for the lobby model now (and the InLobby attribute). About 27 s in Studio.
- **The hall's doors are shut** while the game has one map (LobbyLayout.HallOpen = false; a collision box fills the doorway; the model draws them closed with a THE HALL / OPENS SOON sign).
- **Lobby detail pass (lobby.py details/window/drape; needs the import):** a raised terrace with steps before the lodge, moss along the walls' feet, weeds in the paving, fallen leaves under the tree and in the corners, four iron lamp posts round the cobbles, an old well, a notice board by the gate (TONIGHT / THE BONE MUSEUM), a loaded hand cart by the stall, a woodpile, crates and sacks; real glass windows with diamond leading, oak casements, shutters outside, oak-lined reveals, sills and tied-back velvet curtains inside; the dressing alcove on the west wall (tall gilt mirror, wardrobe, curtains, DRESSING ROOM / OPENS SOON) for the mirror customisation. Outside trees' leaves cut to pay for it (~333k triangles). Collision for all of it in LobbyLayout. controllers/LobbyLife (each screen): fireflies round the tree and over the beds, chimney smoke, lanterns flickering (LobbyLayout.Life).
- **Not decided yet (asked the user):** the shop (skins direct, crates, doubloons), the mirror customisation system itself (no cosmetics exist yet).

### Lobby round 2 (2026-11-25, imported, place saved v573)
- **Brighter:** the lobby gets the night look with `MuseumLayout.DayLighting` over it (`LobbyLayout.DayBright`; controllers/MuseumLighting now knows a "lobby" zone and a "museum" zone, and going straight from one to the other keeps the game's own values for leaving). The museum stays at night.
- **The lodge is a hall you walk into** (the user: inside is where the voting will be; outside is for chilling): a door 7 wide and 9.6 tall (a skeleton is 7.7), the doors swung open inside, an oak-floored hall open to its trusses (x -14..14, y 42..69, eaves at 20.9), panelled walls, two iron chandeliers, wall lanterns, a velvet runner, a detailed fireplace (coursed stone surround and arch, brick firebox, firedogs, flames, fender, mantel with candlesticks, clock, a skull and doubloons, a moon painting, fire irons, log basket; chimney stack outside), and at the back a stage with **three framed boards for the maps to vote on** under a CHOOSE THE NEXT MAP sign (`VoteSign`). **No voting is built**: only the room and its boards. Collision boxes for the hall's walls, floor, stage, steps and fireplace; the north wall's box is split round the door; `Extent` reaches the hall.
- **The tree is modelled again**, stylised with big leaves over leafy clumps (the Toolbox Tree3 was "too realistic"; it is kept in `ServerStorage.Skullduggery.SpareTrees`). **Every tree is its own pieces so any can be swapped:** `Lobby_Tree` + `Lobby_TreeLeaves*` (the courtyard tree), `Lobby_OutsideTree1..N` (each outside tree one mesh: trunk, branches, leaves; more detail now, no leaves below the wall top). The trunk's collision is the layout cylinder.
- **Fixed:** the shop's awning stripes sloped the wrong way (two roofs); the wall piers stopped a course short (a rounding slip), so their caps floated; lantern brackets' plates now sit 0.03 into the wall. The flickering brackets are most likely Roblox's automatic LOD on the one big `Lobby_Lanterns` mesh (RenderFidelity Automatic): **after the import set RenderFidelity Precise on Lobby_Lanterns* and Lobby_Gate** (Edit only).
- **Benches removed** (the user puts in Roblox's own), with their collision.
- Inside the hall the ground windows showed as two slits: band_pieces can't cut a window stacked over another; the hall uses `wall_pieces`.
- About 315k triangles (the leaves are ~84k). Imported by the user and swapped into `Rooms.Lobby`; each tree grouped into its own Model there (`CourtyardTree`, `OutsideTree1..28`, pivot at the trunk's foot), RenderFidelity Precise on Lobby_Lanterns, Lobby_Lanterns_2 and Lobby_Gate. **A re-import loses the grouping and the fidelity**: redo both. Checked in Play: lobby built, 8 strand lights, the hall's sign lettered, a walk from the courtyard through the door, down the runner and up onto the stage; the courtyard with the new tree looks right. Studio showed 12-15 FPS during captures (not measured properly).
- **Shop: a market stall "but with effort"** (the user: "simple but not as simple as slop games"): oak posts and brackets, a striped scalloped awning, a velvet hanging SHOP sign with doubloons, a counter with an open chest of coins, scales, ledger, bell, shelves of hats, hat boxes, jars of coins, cloth; barrels, a crate of coins, a hat tree. Only the model: no shop system yet (nothing to sell yet).
- **Leaderboards later**: the west wall between its two lamps is kept clear (`LobbyLayout.LeaderboardWall`).
- Also: a lodge front with warm lit windows on the north side, lanterns on the wall piers, string lights from over the bed to the walls, ivy, benches, urns, corner flower beds, a lane past the gate fading into the dark, tree tops over the walls. Existing palette only.
- **Code:** `config/LobbyLayout.luau` (centre in the world, spawn, collision boxes and cylinders, dressing), `services/Lobby` (places `ServerStorage.Skullduggery.Rooms.Lobby`, collision, spawn, and a **testing stand-in "Go to the museum" prompt at the gate**). `services/Museum` now exposes `Museum.dress` (palette, glow, lamps, signs) for it. `MuseumLayout.SpawnHere` is off; everyone spawns in the lobby. `controllers/MuseumLighting` gives the lobby the night look; the museum music stays museum-only.
- The model's meshes never collide (invisible boxes in the layout do), so an import needs no CollisionFidelity step.

## All maps at night; lobby next (2026-11-25, saved v560)

- **Every map is at night** (the user: "all maps should just be at night. I think they look way better"). No day/night vote; `MapMode = "Night"`, "Day" only for review walks.
- The museum won't be the only map (jungle and more to come), so the lobby moves out of the museum Foyer into a calm place of its own. Ideas offered to the user before any modelling; nothing built yet.

## Torch: close-up focus, steady hand, no lag (2026-11-25, saved v559)

The user liked the real-light torch ("Good work. Very nice") and asked for three more things:
- **Focus close to a surface** ("it should be a more concentrated light... if you do have to bring the circle, maybe just bring it back for when it's close to the wall"). Roblox's lights can't do it: pressed up to a wall a spotlight's spot is a speck, on the Long Gallery's walls a spotlight a few studs off lit nothing at all, and a point light by the wall lit it evenly, never a patch (all tried side by side in Play). So `controllers/TorchShaft` draws a faint warm glow of 14 stacked see-through rings (like the lamp halos) flat on the one surface the beam's middle lands on, only within 6 studs, fading in as you come closer; at most about a third opaque in the middle (the old disc was two thirds and hid what you lit). Rays to its rim check it lies on that surface and it fades by the share that runs off an edge, so it is never cut square. The spotlights also never stand nearer than 2.5 studs to what they light. On a modelled object in front of a light stop (a portrait's canvas) the glow sits on the stop behind it and doesn't show; the real light still lights the object.
- **The torch hand bobbed when running**: a fix went in (camera pinned to the body, torso held still) and was REMOVED the same day at the user's word: running, the hand was sometimes left behind and turning the view glitched. The bob stays (Roblox's own camera moves a third of a stud against the body when running).
- **Lag between the torch and the lit surface when looking up.** The light took its place and direction from the torch, which a joint pose only moves on Roblox's next update, so it trailed a turning view (5-17 degrees sweeping up at 60 a second); its direction was eased too. Now your own torch's light is worked out from the view this frame (the lens's place in the view, taken whenever the view holds still) and aimed at what the crosshair is on, not eased, and the whole update runs right after the arm is posed (render step Camera + 4). Sweeping up: within 0.4 degrees of the crosshair point every frame.
- The sign the light still sometimes passes: the user put it down to the angle the torch is held at; not changed.

## Torch: real light only, shaft cut per plane, signs lit (2026-11-25, saved v554)

The user, judging the torch at night: the far view down the Long Gallery was "perfect", but up close "the circles completely obstruct whatever I'm looking at", it showed "sharp squares and rectangles" on edges and columns, and a sign in front of the light stayed dark while the light went past it. All three came from the drawn parts of the torch, so (`controllers/TorchShaft`, `services/Torch`):
- **The painted spot is gone** (stacked see-through discs laid on the faces the cone met: it covered what you lit, was cut square at block edges, and missed signs). The torch's real light does it all: "Shadow" brightness 2.4 to 6, and a new "Core" (a copy of it, 18 degrees, brightness 4) for a bright middle. A real light only brightens, rounds over curves and stops at the first thing (shadows).
- **Your own torch's light shines from the lens, down the shaft**, turned to the middle of the screen. It used to shine from just in front of your eye, so a sign the shaft went into was skipped by the light. Your body casts no shadow on your own screen, and the copied light is outside your character, so the hand doesn't shadow it. Close up (what you look at nearer than the lens) it still shines from in front of your eye.
- **Each shaft plane is cut where its own edges meet something** (rays down both edges and halfway out) and fades over its last 2 studs, so no flat plane runs into a door, wall or column (that was the hard lines and wedges). Someone else's torch re-cuts every 3 frames.
- **Signs light up in the beam**: a sign is a SurfaceGui on an invisible part, which Roblox's lights hardly touch; one inside a torch's cone and range, facing it, with nothing between, has its LightInfluence eased toward 0 (up to 85% off), and back after.
- Checked in Play: Long Gallery from 18 studs (like the user's good screenshot), the founder portrait from 4 studs (skull lit, nothing covering it), the Triceratops card (lit and readable, back to normal when the beam leaves), a Baths column (no hard shapes; the column is dark marble, so it brightens only a little).

## Night again, camera prompt at eye level (2026-11-25)

- `MuseumLayout.MapMode = "Night"` again, so the user can judge the flashlight.
- The "Watch cameras" prompt (`MuseumLayout.Cctv.desk`) moved from desk height (3.4) to standing eye height (6.8) in the middle of the screen bank, so it shows where you look at the screens (the user: it sat "too low, on the chair"). Checked in Play: the prompt is enabled and lands mid-screen when you face the bank. Studio's screen capture leaves out billboard prompts, so it isn't in the captures.

## Map review fixes (2026-11-25, all in Studio, saved v550)

The user walked the whole museum in day mode ("Map looks great... no complaints") and asked for:
- **Flicker in the Roman Baths:** the bay trees' soil was flush with the pot's solid rim top; now a rolled rim (torus) with the soil sunk inside (top 2.67, over the pot's own 2.6). The dolphin vignettes' layers stood 0.02-0.04 apart (frame lines, ochre square, black field, dolphin); now 0.06+ apart (0.04 / 0.1 / 0.2 / 0.3 off the panel). **Baths.fbx re-exported; re-import.**
- **Long Gallery:** no ammonite plates ("that shell... doesn't make sense there") and no gallery card ("let people get what they want from it"); fewer pictures, spaced out: the two portraits, three silhouettes, a fern and two bone plates, each under a picture light that casts light. **LongGallery.fbx re-exported; re-import** (the MuseumLayout signs/lights/stops are updated already).
- **The mirror scares** (`controllers/Mirror`, `MuseumLayout.MirrorSkull`): one of three, in the reflection only: the case skull spins, the Founder's bust turns its head (both stop facing you with red eyes and follow you), or the three founders' portraits' eyes glow red (a red dot on each eye socket; positions from `museum_rooms.py portrait_eyes`, reflected by the code). One roll per look: the first look always, later looks 50%; a look only ends after 2 s of looking away (the skull used to spin again at every small step back and forth). Checked in Play: a short glance away holds it; 8 later looks gave 3 scares; the portraits' red eye shows in the mirror. **The bust needs FoyerMirror.fbx re-imported** (`split_founder_bust` adds `FoyerMirror_BustHead` and `_BustEyes`; the mirror copy is built with plane -20, cut 2.0); until then the console warns "missing a head that turns" and only the other two happen. The mirror's own flicker was not chased (the user: ignore it if it needs an export).
- **Storeroom door** never swings faster than 0.55 s (`fastestSeconds` per door, "Fastest" attribute): with its short reach it swung in 0.2 s and "looks like it teleports".
- **Stair rails are solid:** `DinoHall_Rails` and `Space_Rails` in their rooms' `solid` lists, PreciseConvexDecomposition. A full jump (10 studs) still clears them; an invisible guard above the rails was not added.
- **The minimap is one picture** (`MuseumLayout.MapImage`): `tools/blender/render_map.py` renders every room and corridor at its place, straight down, flat-lit, roofs/vaults/glass/lamp glows/hanging things left out, framed on the rooms' plan box x FULL_PAD (1024 x 734, `Desktop/Roblox Assets/Skullduggery/Museum/MuseumMap.png`). The corner map is a round CanvasGroup window on it, slid so you stay in the middle; the full map shows it whole. The ViewportFrame copy of the museum is gone (it re-drew on every open and cost frames). **The user uploads MuseumMap.png and the id goes in `MapImage`**; until then the map is blank. Re-render and re-upload when a room changes.
- **Fuzzy screen at low FPS:** Roblox's automatic graphics quality lowers detail when frames drop (Studio in the background ran 13-45 FPS here), so the picture softens; it isn't the map.

- **Done (v550):** Baths, LongGallery (ServerStorage.Skullduggery.Rooms) and FoyerMirror (ReplicatedStorage.Skullduggery.Rooms) re-imported and swapped in, solids PreciseConvexDecomposition, the rest Box. MapImage = rbxassetid://104981756910086 (an Image asset, `MapImageSize` 1024 x 734). Checked in Play: the bust turns to face you in the mirror with red eyes; the corner map and the full map show the picture, room names on their rooms, your marker where you stand. The corner map crops the picture itself (ImageRectOffset/Size on a rounded ImageLabel): a CanvasGroup didn't clip it in Studio and the whole picture showed outside the circle.

## Storeroom door reach, solid ceilings, day map on (2026-11-25, saved v545)

- **Storeroom door opens only when you're nearly at it** (the user: "should open when someone is a bit closer... so it doesn't allow someone to be alerted too fast"). Doors take their own `nearStuds` / `leadSeconds` (MuseumLayout.Doors); the Storeroom's are 3.5 + 0.1 s (about 7.7 studs off moving at full WalkSpeed 42), the Foyer's stay 8 + 0.3 s. `services/Doors` writes them on the door model ("Near", "Lead") and `controllers/Doors` uses them for your own screen's opening. Checked standing still: shut at 8, 6, 4.5 studs, open at 3.
- **Heads no longer go through the roof** (the user: climbing a cupboard and jumping, "my head can actually pass the roof"). Probing up from each area found no collidable ceiling at all over the Storeroom, Foyer and Viking Hall, and gaps in Egypt, the Baths, Space, the Café and the Ocean Hall (the greybox ceilings there don't collide where hidden). Each room's own ceiling mesh is now in its `solid` list (DinoHall/Space/Baths `Vault`, Viking/OceanHall `Roof`, the rest `Ceiling`), PreciseConvexDecomposition, so a head stops at the surface you see, beams and pipes included. Checked: on a Storeroom shelf (9.6) a jump's head top stops at the ceiling face (23.6; a one-frame overshoot to 23.97 is pushed straight back, the camera stays under it). Being solid, the ceilings are also queryable: the torch beam lands on them.
- **Day map on:** `MuseumLayout.MapMode = "Day"` (for reviewing the whole museum); `controllers/MuseumLighting` lays `DayLighting` over the night look when it is "Day". Set it to "Night" for the dark, torch-lit map. The round vote that should pick it is still to build.

## The corridors and the door leaves (2026-11-25; all in Studio, saved v543)

- The user: "let's do Blender" for the Long Gallery and the Tomb Tunnel ("something simple"), "and then use Blender for the doors too, because the door models I've just seen look pretty basic and bad". In `tools/blender/museum_rooms.py` (section THE CORRIDORS AND THE DOORS): `build_gallery`, `build_tomb`, `build_doors`; exported to `Desktop/Roblox Assets/Skullduggery/Museum/LongGallery.fbx`, `TombTunnel.fbx`, `Doors.fbx`, previews in `.../Museum/previews/longgallery|tombtunnel|doors/`. Palette colours only. Coplanar audit clean (what remains is frame backs facing the wall and black-on-black inside the silhouettes).
- **Corridors are placed at an anchor** (a corridor has no box): `MuseumLayout.Modelled.<Corridor>.anchor` in plan units; Blender (x, y, z) from it is world (x0 + x, z0 - y) like the rooms. Long Gallery anchor (360, 280) = world (10, 2840); Tomb Tunnel (120, 195) = world (-110, 2797.5). Each wall is listed with what its ends meet (open, concave, convex corner), so bands of different depths meet without gaps or shared faces.
- `services/Museum` places corridors too (`placements()`); for a corridor no greybox wall is hidden or cut back (they are the next rooms' walls), only its `hides` (the Long Gallery's greybox `Pillar`s, cased in walnut by the model; they still collide). A modelled corridor drops its floating name label (its signs name it).
- **Long Gallery:** a portrait gallery. Walnut skirting and panelled dado, green striped wallpaper to a gilt picture rail, a dark frieze, a stepped walnut cornice; walnut pilasters with gilt capitals over the 8 greybox pillars; dark plaster ceiling between walnut beams; parquet with a red runner. Portraits of a skeleton gentleman in a top hat (south wall, the end of the long view) and a lady in a bonnet (east wall of the bend, the end of that view), fossil plates (ammonite, fern, bone) and Victorian silhouettes (top hat, bonnet, monocle) under brass picture lights; two benches; the gallery's card at the Dino Hall end. Framed doorways (oak architrave, plinth blocks, gilt cornice) with brass CAFÉ and STOREROOM plates, a STAFF ONLY plate. ~32k triangles. 9 picture lights cast light.
- **Tomb Tunnel:** sandstone ashlar over a granite plinth, Egypt's block border, a painted band of glyph columns, a red/lapis/ochre cornice, lapis ceiling between stone beams, flagstones with drifted sand. A coffin lid on a stone block (card: COFFIN LID OF A TEMPLE SINGER), four canopic jars (Imsety, Hapy, Duamutef, Qebehsenuef) on a ledge, six brass museum lamps, painted TO THE CAFÉ / TO ANCIENT EGYPT plaques. ~45k triangles.
- **Door leaves:** in the Foyer front doors' manner: oak stiles and rails, raised walnut panels in a gilt bead, a carved rosette in each top panel, brass kick plate, finger plate and pull on both faces, brass hinge knuckles. `DoorLeaf_Pair` 5.9 x 23.9 (one panel column), `DoorLeaf_Single` 11.65 x 21.3 (two columns). `services/Doors` clones them from `ServerStorage.Skullduggery.Doors` (palette texture, no collision); until they are imported it builds the old part leaves. **Once the import is checked, delete the part-built leaf code.**
- **In Studio:** LongGallery and TombTunnel in `ServerStorage.Skullduggery.Rooms` (`*_Solid` PreciseConvexDecomposition, the rest Box), the door leaves in `ServerStorage.Skullduggery.Doors`. Checked in Play: both corridors sit on their greybox (floors at world (10, 2840) and (-110, 2797.5)), modelled=11, all 8 gallery pillars hidden inside the casings, picture lights and tunnel lamps lit, every swing door is the modelled leaf, the Storeroom leaf's pull is on its free edge.
- **White strips beside the side doorways:** the greybox jamb walls between a corridor and the room next door stand 0.5 into the doorway. `services/Museum` now counts modelled corridors in its shared-wall pass, so those walls are darkened like the ones between two modelled rooms.
- **The 20-wide Long Gallery / Foyer doorway** takes 9.9-wide leaves (the 12-wide ones 5.9): a third leaf, `DoorLeaf_Wide` (two panel columns). Doors.fbx re-imported with all three; checked in Play (both leaves fill the doorway, pulls meet in the middle). The old part-built leaves are deleted from `services/Doors` (and their colours from `MuseumLayout.SwingDoor`); a missing leaf now only logs a warning.

## Modelled rooms (Blender, room by room; Foyer done 2026-11-24)

- **Script:** `tools/blender/museum_rooms.py` (one `build_<room>` per room) builds into `art/skullduggery/museum.blend` and exports `Desktop/Roblox Assets/Skullduggery/Museum/<Room>.fbx`. Run in Blender: `exec(open(path).read()); build("Foyer"); export_room("Foyer")`.
- **How a room fits:** an interior skin (panels 0.5 inside the greybox wall line, carpet on the floor, ceiling under the roof) plus props, built around the room's centre at floor level. The greybox stays for collision and outside faces. Colour comes from one palette texture (`museum_palette.png`, its id is `MuseumLayout.PaletteTexture`). New colours go only on the end of the palette, and each palette change needs the user to re-upload the PNG and give the new id. The importer also uploads its own copy with each import: ignore it, the placer overwrites it).
- **Import:** the user imports the FBX and it goes in `ServerStorage.Skullduggery.Rooms.<Room>`. `services/Museum` places it (the export arrives turned 180 degrees and the placer turns it back), sets the palette, collisions from `MuseumLayout.Modelled`, glass transparency and sign lettering. **CollisionFidelity can only be set in Edit**: after each import set the solid meshes to PreciseConvexDecomposition and the rest to Box (the placer warns if not), then save.
- **The look (user rules):** a real museum at night, eerie but not Halloween (no cobwebs, skull decor, candles, chains); no boxy stand-ins for organic shapes (the sculpted skull `Mesh.skull`, `bone`, `leaf`, `ammonite`, `rosette`); quality always, with craft detail on every focal piece.
- **Signs:** lettering is never modelled. Each sign's face is recorded in the script as it is modelled (`sign_face`), and `build()` prints the Luau `signs` table to paste into `MuseumLayout.Modelled[room]`. The game puts the words on a flat panel lined up with that face (Merriweather), so they can't drift off a tilted sign.
- **The mirror:** a Roblox CFrame can't reflect a mesh, so the script exports a reflected copy of the room (`mirror_room`, `FoyerMirror.fbx`, imported into `ReplicatedStorage.Skullduggery.Rooms.FoyerMirror`; the mirror is drawn by each client). `MirrorPeeker.fbx` (`ReplicatedStorage.Skullduggery.MirrorPeeker`) is the top-hatted skull that floats up behind you after 2 s of looking in the mirror (`MuseumLayout.MirrorPeeker`, `controllers/Mirror`).
- **Next for the Foyer:** the museum lighting pass (in Play the MD HQ lighting makes it brighter and more saturated than the Blender preview), then the next room.

## Testing tips (Studio MCP)

- Start/stop Play with the MCP tool; it sometimes comes back in Edit, so check the state and start again.
- In first person the body turns to face the camera. To screenshot the front, set `CameraMode = Classic` and `Humanoid.AutoRotate = false` on the client, then restore `LockFirstPerson`.
- `screen_capture` needs Studio in the foreground. Walk tests: `Humanoid:MoveTo` re-issued every 0.7 s with a 2.5-stud arrival radius.
- Measure headroom by jumping on the real floor (short downward ray from just above it), never by raycasting down from above the roof.

## Torch out = on, interface sounds (2026-11-25)

- **Torch: out means on.** Taking it out (1 or its slot) switches it on with its click. Putting it away switches it off with the other click. Left-click does nothing. A flat battery leaves it out and dark; `Torch.charge` relights it. The put-away click plays from the HumanoidRootPart, so others hear it. Click volume is `CLICK_VOLUME` (1; it was 0.5). Code: `services/Torch` (`takenOut`, `putAway`).
- **Interface sounds:** `shared/util/UiSound`. It keeps one preloaded Sound per id on the SFX bus, because a Sound made at the press missed the first press.
  - Map open/close: `9125722939`, faded after 0.8 s.
  - SIT OUT (P or the button): `9119717529`, volume 1.3.
- **Lobby music:** `LOBBY_VOLUME` is 0.25.

## Mirror fix, doubloon spawns, sound swap (2026-11-25)

- **Mirror was empty (dark):** players now start in the lobby, so `MirrorGlass` hadn't streamed in, and `controllers/Mirror` gave up after 60 s.
  - It now polls for the glass with no time limit. `ChildAdded:Wait()` missed it inside a streamed batch.
  - Copies are keyed by name and position, so parts that stream out and back in each round aren't reflected twice.
  - Lamps and signs are copied as they stream in.
  - Checked in Play: the reflected Foyer shows.
- **Doubloons** (`config/Doubloons`, `services/Doubloons`, `controllers/Doubloons`):
  - 422 floor spots, found by raycast over every room's grid.
  - 8 + 2 per player lie out at once, up to 30. One respawns every max(1.5, 12/players) s, never within 20 studs of anyone.
  - Picked up within 3.5 studs. The bag holds 40 a round. Each doubloon is saved to `profile.Doubloons` at once.
  - None in private servers.
  - Shown as the "12/40" pill beside the round clock, with the soft gem chime (`UiSound.COIN`, MD's 80977935658780 at 0.9).
  - Checked in Play.
- **Sounds:** the switch (9119717529) is now the map's; P / SIT OUT is a plain click (88442833509532).
- Research for the next steps: `docs/skeleton/research/round_design_numbers.md`, `monetization_pricing.md`.

## Round, killer and economy design agreed (2026-11-25, not built yet)

Agreed with the user over three messages. Research: `research/round_design_numbers.md`, `research/monetization_pricing.md`.

**2–3 players: gun hunt.** One killer; every other player gets a gun. There are no meetings and no detective.
- Random spawn points far apart. The killer has no knife: the kill is whatever kill animation they own (kill animations will be sold, Valorant-style).
- The killer must kill everyone without getting shot. Otherwise the gunners win by shooting the killer or by lasting until sunrise.
- The same 5-minute night, 65 s stress timer and 25 s cooldown as every other size.
- Not in the sim (it has no guns), so it needs a playtest.
- No friendly fire: a bullet can only hurt the killer.
- After each shot the gun has an 8 s cooldown, so a miss gives the killer a window to attack (tune in playtest).

**Stress meter.** These numbers are for us only; the game never shows seconds.
- It fills only while the killer can kill, and empties on a kill.
- At 85% the killer pulses once. At 100% they glow for 20 s, only to players with line of sight.

**Night: a fixed 5 minutes at every lobby size, the duel included** (the user: one fixed time is easier to understand).

**The killer wins when 3 players are out, or 4 with 6+ players** (2–3 players: everyone).

**Stress timer 65 s and kill cooldown 25 s at every size** (the user's choice, for simplicity).

| Players | Killer win (sim) | Rounds with an exposure |
|---|---|---|
| 4 | 57% | 70% |
| 5 | 58% | 24% |
| 6–7 | 46–49% | 16–25% |
| 8–9 | 45–46% | 10–11% |
| 10–12 | 41–43% | 9–10% |

- Target 40–55%. This is closer than the per-size table tried before (4: 65%, 5: 61%, 6–12: 41–47%), and simpler.
- 4–5 players stay slightly killer-sided, which the user accepted.
- How the sim was run:
  - `sim/skeleton_sim_v3.py` now has the stress meter: DESIGN `stress`, BEHAVIOUR `p_glow6` and `p_glow_bell`.
  - 8,000 rounds per size, jobs 7.5 s.
  - DESIGN settings: night=300, cd=25, stress=65, out_to_win as above, floor_1v1=False.
- Earlier runs:
  - with an 8-minute night and 3 out at 4–9, the killer won 59–69%;
  - setting the stress timer exactly at pace exposed the killer in 50–70% of rounds.
- Comparable games: MM2 runs a 3-minute timer, Forsaken 3:00–4:00.

**Killer abilities.** One is drawn per night, and everyone is told which one (not who the killer is).
- **Wall crawl:** 15 s on the wall, then 30 s to recharge. No kills while on the wall; they drop off first. No dust.
- **Chameleon:** stand still for 1.5 s and go fully invisible. No shimmer and no penalty; moving breaks it.
- **Traps:** 3 traps. Each holds a player for 4 s, and they can't chat or report during those 4 s.
- **Spirit** (chosen over possessing exhibits):
  - the killer sends out a spirit that passes through walls to see into other rooms;
  - the body stays standing, frozen;
  - out for up to 10 s, then 30 s to recharge.
- **Killer vision:** the same light as everyone, but the killer sees glowing outlines of the players in their own room (not through walls).

**Detective.**
- A route check showing the last 90 s.
- The hearing perk.
- A new detective is picked secretly at the next meeting; they get the notes but not an unused route check.

**Torch.**
- The drain stays at 112.5 s for a full charge (`services/Torch`).
- Each task gives back 12%, and tasks take 6–9 s.

**Economy.**
- **Daily Shop prices (fixed):** Common 800–1,000 (by item), Rare 3,000, Epic 8,000, Legendary 20,000.
- **Shop rotation:** each player gets their own daily rotation, and items leave it. A featured Legendary is the same for everyone.
- **Doubloon packs, at about 30 per Robux:**
  - 49 Robux: 1,500
  - 99 Robux: 3,100
  - 249 Robux: 8,200
  - 499 Robux: 17,500
  - 999 Robux: 37,000
  - 1,999 Robux: 80,000
- **Crates:** 2 permanent crates, plus seasonal crates added often.
  - Robux price: 99 for one, 249 for three (the user said "259" once; to confirm).
  - Tickets: 2 per crate. The free season pass gives 10 tickets a season, so 5 crates.
  - Restricted regions: no Robux button. Doubloons never open crates.
- **Game passes:** Elite (bag 50, faster levelling), Emote Pack 1, Emote Pack 2, extra outfit slots. The user will add more. No radio.
- **Developer products (consumable):**
  - Double map vote.
  - 2× killer chance, copying Piggy. It adds one extra entry to the draw, so with N players your chance goes from 1/N to 2/(N+1).
  - Odds are shown as a number before buying, and it is hidden in restricted regions (it counts as a paid random item).
  - 15 R$ per boost, like Flee the Facility's. Before buying, show both the normal and the boosted chance, and keep them updated as players join or leave. For reference: Piggy sells 2× as a 150 R$ permanent pass, Survive the Killer 3× for 799, Flee the Facility a 15 R$ consumable, Forsaken +15 Malice for 199. MM2 sells none.
- **Private servers:** 10 Robux, no doubloons (MM2 reportedly charges 10).

**Coins.**
- Width goes from 1.5 to 2.5 studs.
- Pickup moves to the client: it spots the touch, and the server checks it with leeway. Today the server checks a lagged position every 0.1 s, and brushing past a coin misses.
- The counter becomes the bag icon with 12/40.
- `rules-v2.md` still says 4 players minimum; this needs updating to 2.

## The round core is built (2026-11-25, code only; checked in Play)

`config/Night` holds every number. `services/Night` runs the round: state, roles, tasks, meeting, detective, abilities, gun, bots. `controllers/Night` draws it: state, hud, tasks, meeting, abilities, vision, gun, admin. `services/Rounds` now calls `Night.run(players)` instead of waiting out a clock.

**Roles**
- The draw is server-only (`Random.new()`). Weight = 1 + `KillerPity`, doubled by a `KillerBoosts` boost. Nobody is the killer twice in a row.
- The detective is drawn from the innocents, players first.
- 2–3 players play the gun hunt. Everyone else is a Gunner, there are no meetings, and the flintlock has an 8 s reload and no friendly fire.
- The lobby shows each player's chance, both rates when they have a boost. Checked: 14% → 25% with 7 in the draw.
- New profile fields: `KillerPity`, `KillerBoosts`, `WasKiller`.

**The kill**
- F, or the KILL button, which turns red only when someone is within 3 studs and the 25 s cooldown is done. The server allows +2 studs for lag.
- First kill at 20 s.
- The victim's body collapses into a bone pile. Report it with R (held 0.3 s); the prompt only shows while the pile is on screen.
- The victim sees "YOU'RE OUT" and goes back to the lobby.
- Everyone gets "A SCREAM". The detective (unless they are the victim) also gets a red arrow toward it for 5 s.

**Win**
- 3 out, 4 with 6+ players, everyone in the gun hunt.
- Sunrise at 300 s; the clock stops in meetings.
- The killer voted out, shot or leaving ends it. Result card: winner, reason, who the killer was.

**Stress**
- 65 s, only while the killer can kill.
- Pulse at 85%, then a 20 s glow (an Occluded Highlight, so only seen by those who can see the killer), refilling from 50%.
- Placeholder bar on the killer's HUD.

**Meetings**
- Called by a report or the bell (one per night, in the Dino Hall).
- Everyone moves to a ring in the Foyer and is held still.
- A panel on the right shows tiles with headshots: 15 s TALK, then 45 s VOTE (it ends early once everyone has voted), then RESULT ("X was voted out. They WERE / were NOT the killer").
- Bots vote skip. The night resumes from the ring with a fresh kill cooldown.

**Detective**
- ROUTE button on each tile in a meeting, once a night. It draws that player's last 90 s, taken from a server-side path sampled once a second, on the museum map.
- The server reply was checked (69 points); the map drawing hasn't been seen on screen yet.
- A replacement detective is drawn secretly at the next meeting.

**Tasks**
- 2 stations per room (brass lectern with a gold lamp), on `Doubloons.floorSpots()`.
- 3 tasks each in different rooms, the killer included. Hold E for 6–9 s, +12% torch.
- The server checks the start→done time and that you stood at the station.
- List at the top left; gold "!" marks on your own map only (Among Us style; other players never shown).

**Abilities (Z X C V in Studio, all four)**
- **Wall crawl:** stick to a wall you walk into; W/S up/down, A/D sideways, Space pushes off. Uses LinearVelocity and AlignOrientation constraints; a per-frame velocity lost to gravity at a low frame rate. Climbs to the ceiling. No kills while it's on.
- **Chameleon:** server-side transparency after 1.5 s still, including a torch taken out while hidden.
- **Traps:** 3 a night. They hold a player 4 s and block their chat and reporting. Other players see them only in their own lit torch's cone.
- **Spirit:** the body stays anchored while the camera flies through walls (moved 42 studs through a wall in the test). Movement for both comes from Humanoid.MoveDirection; PlayerModule's GetMoveVector returned nothing.

**Killer vision:** a local red outline Highlight on everyone in the same room or corridor as the killer's camera, through exhibits.

**Bots (Studio):** 6 copies of StarterCharacter, R15 default walk and idle.
- They walk by PathfindingService. Door leaves get PathfindingModifier PassThrough, and Doors opens for anything tagged `DoorOpener`.
- They do their tasks and back off after a failed path (instant retries ate the frame rate).
- A bot killer hunts bots first.

**Test panel (Studio only):** a TEST tab at the left edge, or the ` key. The server refuses it outside Studio.
- This night: be killer, detective or innocent/gunner; kill ready; killer glows; call meeting; jump to vote; end with either side winning.
- Next night: start now; killer, detective or innocent with 6 bots, or the gun hunt as gunner or killer with 2 bots; +1 boost.

**Not done or not verified**
- **Placeholders:**
  - the gun sound (a built-in Roblox sound);
  - no kill animation, so the kill is instant;
  - the scream is text with no sound;
  - the 2× boost has no developer product yet (Studio grant only).
- **Not built:**
  - the coin changes (bigger coins, touch pickup on your screen, bag icon);
  - the detective's footprints on mess;
  - play dead, Bone Cannon, Big Rex;
  - ghosts (dead players go to the lobby).
- **Untested:**
  - the trap chat block;
  - phones;
  - the route map drawing on screen.
- **Studio ran at 13–15 FPS with 6 bots**, and the server at 24 Hz. Studio was probably in the background, so this is unprofiled.

## First playtest fixes (2026-11-26, checked in Play)

The user's notes after playing as the killer, and what changed.

**Decided (the user, 2026-11-26):**
- **Night: 8 minutes** (480 s) at every size. 5 minutes was too fast to learn the map.
- **Kill range: 6 studs** (was 3), with 4 studs of server leeway for lag. **Kill cooldown 35 s** (was 25). Stress stays 65 s.
- **Spirit reworked: a one-way teleport.** V opens the full map; click a room (not the one you're in) and you're there. 30 s recharge. A detective's route check shows a walk there at 16 studs/s, not a jump (`Detective.fakeWalk`).
- **Killer vision:** the old spirit view's cold tint (`Config.NightSight`) on the killer's screen all night, plus the red outlines in their room.
- **Wall crawl:** on all fours, belly to the surface, up walls, across ceilings and round corners. Hands and feet are planted with IKControl, elbows and knees bend out like a spider's, and the head snaps round to the nearest player within 40 studs, else glances about in twitches. Every screen poses the body itself (`controllers/Night/crawlpose`); the killer's screen tells the server when it's on a wall (`NightCrawl`), which marks the body `Crawling`.
- **Fonts:** Luckiest Guy for titles, Builder Sans (Roblox's own; Gotham is deprecated) for small text and buttons (`shared/util/UiFont`). The user asked me to pick from Luckiest Guy, Fredoka One and Builder Sans after research.

**Bugs fixed:**
- **Torch "sometimes not coming on":** chameleon switched the killer's light off while they stood still. Now their own screen keeps it lit (others still see nothing). The owner's screen also lights the torch the moment 1 is pressed instead of a server round trip later (Studio's own playtest ping is ~250 ms).
- **Torch 0% back in the lobby:** the lobby now refills everyone's battery, held or not.
- **Test panel:** it's on **T** now. The backquote key never reached the game, and P is Sit Out. The tab at the left edge only works once the mouse is free.

**Sim (8 minutes, 65 s stress, 35 s cooldown, 8,000 rounds a size):** killer wins 4p 64%, 5p 59%, 6p 47%, 7p 49%, 8p 46%, 9p 45%, 10–12p 42–43%. The old 25 s cooldown gives about 1–2 points more. The sim's killer rarely needs the full night (median round ~4 min), so the longer night changes little.

**Checked in Play:** the T panel; night sight; the torch lit while hidden (on the killer's screen only, dark on the server); spirit pick → teleport to the Ocean Hall; the crawl up a Foyer wall, belly-up across the ceiling, stop and hang (logged); the pose photographed on a bot pinned to the Foyer ceiling.

**Not checked:**
- The crawl's feet stepping while moving (it was photographed still, as asked).
- How the route map looks with a faked walk in it.
- Crawling over the whale and other things hung near ceilings: the body follows their shapes, which can look odd.
- The Night HUD's other cards in the new fonts (role card, result).

## Second playtest fixes (2026-11-26, checked in Play)

- **Third person for everyone** (controllers/ThirdPerson; "so people can clip and record"). Roblox's
  Classic camera, zoom 6-16 (starts at 10), mouse free (right-drag turns, shift lock allowed).
  With the torch or gun out you face where you look and the arm holds the torch to the view.
  controllers/FirstPerson is no longer loaded (kept on disk, never committed; GameMode lists
  ThirdPerson). The Alt "FreeMouse" input is gone.
- **Names over heads** (controllers/Nameplates): Luckiest Guy, bone on an ink edge, sized in
  studs (+ a pixel floor), fade 34-48 studs, hidden behind walls, not your own, red on a body
  left by a kill, hidden while the killer is invisible. Roblox's own name display is off.
- **Detective's scream guide** (controllers/Night/trail): ONE flat bone-white arrow with an ink
  edge, floating 2.6 studs out from the chest on the side it points, rolled to face the camera,
  pointing along the PathfindingService route (re-worked every 0.8 s; next turn within 5 studs
  is skipped). Shows 12 s (was 5) or until within 9 studs. A flowing line of red-gold arrows was
  rejected ("just one... too cartoony superhero").
- **Fonts**: museum and lobby signs (the SHOP sign) now Luckiest Guy title / Builder Sans lines
  (services/Museum signWords); debug pill, touch buttons, loading screen title too.
- **Killer: INVISIBLE replaces chameleon** (X, pad D-right): 10 s unseen (body, torch light,
  outline glows off server-side) and unheard (BoneSounds mutes the rattle on an `Invisible`
  model); X again ends it early; 30 s recharge; no kills while invisible nor 0.5 s after
  (server + KILL button). Your own screen shows you as a 0.8 ghost.
- **Spirit pick**: V opens the map; click/tap in a room drops a red HERE pin (click again to move
  it); GO / V again / A teleports; CANCEL or M closes. A stray tap off the rooms no longer closes
  the map while picking. The server lands you right on the pin if the floor there is clear
  (raycast from best spot + 4, floor within 1.5 studs, 2.5x5x2.5 box empty), else the nearest
  coin spot in the room. Pin coords: InputObject.Position matches AbsolutePosition;
  GetMouseLocation counts the top bar (put the pin 58 px low).
- **The mouse** (ui/Cursor): any open panel (map pick, meeting, test panel) calls
  Cursor.need(who, true): a Modal button frees the mouse and the icon is forced on. The old
  "no mouse" was FirstPerson hiding the cursor every frame. On a controller, Cursor.select puts
  Roblox's selection on the first room / first meeting tile.
- **Controller binds for the killer**: D-pad left wall crawl, right invisible, down traps, L2
  spirit (D-pad up is the map, R2 kill).
- **Wall crawl sideways** (logged in Play): A/D now go along the camera's right laid on the
  surface; on a wall beside you, the key toward it climbs. Attaching needs you to WALK into the
  wall (MoveDirection, 0.6 dot), not just look at it: strafing along a wall used to stick you on
  and off it. Checked: up a Foyer wall, D along it, round the inside corner, A back down to the
  floor.
- **Route check showed nothing**: the map picture had height 0 inside a UIAspectRatioConstraint
  (FitWithinMaxSize fits inside the given size). Now fills the box; checked showing Femur's walk.
- Not checked in Play: the controller selection, a phone tap on the map, gun aim in third
  person, the invisible killer seen from another client (only from the killer's own screen).
- Rojo: never `sed -i` under src/ while Rojo serves (its temp file crashes Rojo 7.7 and drops the
  plugin). Nothing committed.

## Third playtest fixes (2026-11-26 evening, checked in Play)

- **Coins are each player's own** (the user: "it should be individual so that I get to pick enough"). The server
  keeps a set per player (`services/Doubloons`) and tells only the owner (`DoubloonCoins` remote); the owner's
  screen draws them in `workspace.MyDoubloons`. 14 at once each, one back every 5 s, never within 20 studs of
  the owner. Bigger and higher: 2.2 wide at 2.6 up (was 1.5 at 1.6), with a small bob.
- **First person again, for everyone** (`controllers/FirstPerson` loaded; `ThirdPerson` kept but not loaded).
  The camera comes out 10 studs behind while the killer **crawls or is invisible** (the user picked those two),
  mouse still locked. On a wall or ceiling it centres 3.5 studs off the surface (centred on the body it went
  into the ceiling and the skeleton filled the screen). Alt still frees the mouse; panels free it (ui/Cursor).
- **The kill feels instant.** The press names who the killer's screen sees in reach; they vanish there at once
  with the kill sound. The server accepts that target if they were in reach any time in the last 0.6 s (lag),
  else answers "missed" and they come back. The server now sends the killer the real ready time every second
  (first 20 s, after meetings), so the screen never shows a kill the server would refuse.
- **The detective's arrow works room by room** (config/MuseumLayout.Doors): it points at the next doorway on the
  fewest-doors route, along a corridor's bends, then at the scream; pathfinding only for the walk to that
  doorway, aimed 14 studs along it. The room's name floats over it. In first person it floats low in the middle
  of the view. It shows for 25 s (was 12).
- **Meetings: the Mafia check** replaces the route check (the user: "can we just do it like proper mafia?").
  One CHECK a meeting on any living player but yourself; only the detective sees KILLER / NOT KILLER, kept on the
  tiles for the rest of the night. Route sampling and the spirit's fake walk are gone.
- **Stress 70 s** (was 65). **The scream plays the kill sound** for everyone; the one killed hears it too.
- **Wall crawl:** the body passes through things while crawling (held on by rays); a lip under 2 studs (portrait,
  frame, the mirror's recess) is ridden over, not climbed onto; the mirror world is ignored. Looking at the wall
  you're on, W/S/A/D are the screen's up/down/left/right (looking a little down, S used to climb). Round a corner
  you keep going the same way while you hold the same keys. Heading down a wall with the floor within 4 studs
  stands you up. When the ability ends on a wall or ceiling you're first moved clear so you can stand (no more
  stuck in the ceiling).
- **Killer vision:** left as it is (the user likes it; the killer still carries the torch to blend in).
- Checked in Play: own coins (14), invisibility camera out and back, the kill on a moving bot, climbing and S
  straight down to the floor, crossing the mirror sideways, round the Foyer's west wall, ending on the ceiling,
  the ceiling camera, the arrow from the Foyer and the Long Gallery to Space, a CHECK (NOT KILLER).
  Not checked: controller and phone, two real players (others' coins hidden, the invisible killer seen from another
  screen), the arrow followed all the way to a far room.
- One unexplained end in testing: a night ended "The killer left." after I teleported my test killer to a bot 70
  studs away; it did not happen again in three more nights.
- **Rojo:** the Edit and Write tools crash Rojo 7.7 like `sed -i` (temp file + rename). Use Python writes
  while it serves, or stop it for a batch.


## Untimed crawl and invisibility, the Baths double, two reviews (2026-11-26 night, checked in Play)

- **The double in the Roman Baths was the mirror.** `controllers/Mirror` reflects anyone inside the Foyer's box
  plus a 2-stud margin; that margin reached the Baths' wall shared with the Foyer, so a killer crawling there got a
  reflected clone just past the wall. Now a body is reflected only if `MuseumAreas.at` says Foyer and it is in front
  of the glass. An invisible killer has no reflection either (before, a clone built earlier kept showing).
  Checked: crawling 18 studs up that Baths wall (x -56.6, inside the old margin) builds no reflection.
- **Wall crawl, untimed** (the user: "when they go onto a wall, they can click it and then they walk around the
  wall"): Z at a wall (3.5 studs, the way you walk, else look, else face) sticks you on; Z again or SPACE drops you.
  No timer, no recharge, no more sticking on by walking into walls. The killer's screen decides it and tells the
  server (`NightCrawl`); the server only refuses or lets go at meetings/the end. Still no kills from a wall.
  Button reads DROP while on. Checked: Z on, W up the wall, Z off standing.
- **Invisible, untimed** (the user: "no timer... can be used while you're crawling... to attack you have to leave
  invisibility and then make like a screech sound or a quick pulse"): X in, X or the kill key (F) out. Coming out
  plays a spider screech (Pro Sound Effects 9125478014, heard to 70 studs) and a red ForceField shell swelling to
  14 studs, on every screen; no kill for 0.5 s after. Meetings/the end bring you out quietly. Button reads REVEAL.
- **Stress beats invisibility** (found by the review: hiding switched off the glow Highlight, so an untimed
  invisibility never glowed): full stress pulls the killer out (screeching) and X is refused while glowing.
  Checked both.
- Not checked: how the pulse looks (Studio's 3D view rendered blank in the background), the screech's loudness by
  ear, another player's view.
- **Reviews** (two agents, read-only): `research/review_gameplay_killer.md` and `research/review_round_structure.md`.
  Both put the innocents' side and dead players first: almost nothing to do (about 25 s of tasks a night), meetings
  with no evidence (votes are coin flips), the dead wait up to 7 minutes in the lobby. Acts: yes (90 s acts with a
  meeting each); "only the count, not who": no (the ring, tiles and nameplates give it away in seconds; suggest
  "FEMUR IS MISSING" for unfound bodies); the shield given by ghosts, Among Us Guardian Angel style. Not decided.

## Hunt mode, invisibility out, climbing kept inside (2026-11-26 late, checked in Play)

- **Invisibility is out of the killer's kit for now** (the user: "just have the whole climbing"). `config/Night`
  AbilityOrder no longer lists it; its code stays, to bring back by adding it there.
- **Hunt mode, Q** (the user: "hunt mode but it should be like Q on PC... you climb by walking into a wall...
  in hunt mode you go on all fours automatically too"; "the vision where I see everything... only when I press"):
  every killer, every night. On: camera out behind, night sight and red outlines (only in hunt mode now), on all
  fours on the floor at walking speed with the bones rattling; on a climbing night, walking into a wall climbs it
  (12 studs/s, silent, no kills from walls or ceilings). Off: upright, first person, normal vision. Ends with the
  night or a meeting. HUD: a HUNT button first in the row (Q); wall crawl has no button or key now. Controller:
  Y (the old unused MD "Burp" bind). The server marks the body `Crawling`, and `OnWall` off the floor
  (BoneSounds silences OnWall).
- **Climbing never leaves the museum** (the user climbed out onto the Café's roof): on all fours the body must be
  inside a room or corridor's plan and below its ceiling (MuseumLayout `ceiling`), and may not stand on anything
  facing up within 12 studs of that ceiling (the roof's outside); a step that breaks this is undone. A ray up
  for a roof was fooled by the gaps in the Baths' coffered vault, and the vault curves out of the wall so
  gradually that the climb went straight up behind it: the climb now bends with a surface curving ahead.
  Checked in the Baths: floor, north wall, onto the vault's underside, a drop at a gap, the south wall; never
  above 1032 (ceiling 1034).
- Checked: Q on/off, sight + outlines only in hunt mode, three buttons (HUNT, TRAPS, SPIRIT), rattle on the
  floor at 25.6 studs/s, none on walls. Not checked: a kill from all fours, the controller Y, how it looks.
- **Plan:** `gameplay-v3.md` (a full night in chapters, Chase Night for 2-3, evidence, the meeting table),
  built from the two reviews and `research/evidence_and_mystery_research.md`. Not decided.

## Idle in the ring, plan decisions (2026-11-26, late)

- **Meetings: everyone stands idle in the Foyer ring** (the user: "they're doing like the last animations, which
  should stop"). Anchoring alone left a walk or run playing on the spot. `services/Night/meeting` hold() now also
  sets walk speed 0 (kept in a `HeldWalk` attribute, put back after) and stops bots' walk; each screen stops its
  own body's non-idle tracks when the meeting opens (`controllers/Night/meeting`). Checked: holding W into a
  meeting plays only idle/Animation1; all six bots play the R15 idle; walk speed 25.6 is back after.
- **Plan decisions** (gameplay-v3.md "Decided"): Chase Night for 2-4 players, Mystery Night from 5; meetings stay
  in the Foyer ring; the shield is a ghost power; the trap is dropped; no separate scream card (news only says
  who/where or "X IS MISSING"). New proposal: per-player **sightings** (what you really saw, where, when) as the
  dinner-party "booklet". Open: the killer's number by size, sightings detail.

## Chapters, jobs per chapter, more coins, no going under stairs (2026-11-26, night, checked in Play)

- **Chapters** (`config/Night.Chapters`, `services/Night`): a deduction night is up to 4 chapters of 90 s. A
  meeting ends each one, at 90 s ("END OF CHAPTER n") or sooner on a report or the bell; sunrise after the 4th.
  The clock and the top pill show the chapter ("CHAPTER 1  82"), stopped in meetings. Each chapter opens with a
  card ("CHAPTER 2" and a title drawn from a list). The meeting's NEWS line lists this chapter's dead: "X was
  found in the CAFÉ" for a reported body, "X IS MISSING" for the rest (piles are cleared at every meeting).
- **Deduction from 5 players** (2-4 play the gun hunt). **The killer's number scales**: `outToWin` 3 at 5-7, 4 at
  8-10, 5 at 11-12; every role card says "The killer needs N out tonight."
- **Jobs**: 4 new ones every chapter (`Tasks.perChapter`), each in a different room and none in the room you
  stand in. The gun hunt keeps 3 for the night. Bots get the new lists too.
- **Coins**: 30 out at once per player, one back every 2 s (the bag of 40 is the limit), and spots on the
  platforms (balconies, landings, decks: `Layout.Platforms`, finer grid) as well as the floors. Tasks, the spirit
  and the gun hunt still use floor spots only (`Doubloons.floorSpots`).
- **Under the stairs**: a flight starting on a landing had a ramp floating at the landing's height over
  non-colliding steps, so anyone could walk under it. `services/Museum` now fills under each such flight with an
  unseen solid block (`UnderStairs<n>`, 3 of them).
- Checked in Play (7 players with bots): chapter 1 at 88 s, 4 jobs in 4 rooms, 30 coins (11 up high), the pill,
  END OF CHAPTER 1 with "ULNA IS MISSING / STERNUM IS MISSING", chapter 2 started with 4 new jobs.
  Not checked: the role card's "needs N" line on screen, walking into an UnderStairs block, a reported body's
  "found in" line, sunrise after chapter 4.
- **Designed, not built** (gameplay-v3.md): FACTS (one private, always-true fact per player per meeting, shared
  with a button; the killer's fake jobs as a fact kind; one forged fact a night for the killer) and GHOSTS voting
  the shield each chapter.

## One game, 5 players at least (2026-11-26, night)

- **Rounds need 5 players** (`config/Rounds.MinPlayers` = 5; the user: "so that we don't have 3 games in one"). In
  Studio the test bots count toward it (`services/Rounds` studioBots), so one tester plus bots still starts.
- **The gun hunt is gone**: `services/Night/gun.luau` and `controllers/Night/gun.luau` deleted, with the Gunner
  role, NightMode, NightShoot, the Gun input (2), the test panel's gun rows, Night.Seconds/DeductionFrom/gun
  numbers. Every night is the chapter night. `outToWin` caps at players-1 for Studio tests under 5.
- Checked in Play: a night started with me + 6 bots, chapter 1, no NightMode attribute, input actions 11, no
  errors from our code. Studio warned its Assistant plugin was updated and asks for a restart (MCP was flaky).
- Open: drop the detective? (recommended; gameplay-v3.md "Still to decide").

## Crawling no longer goes under staircases (2026-11-26, checked in Play)

- The crawl's rays skipped every unseen part (so the ceilings' light blockers didn't snag it), and a staircase
  is an unseen ramp plus, under a flight that starts on a landing, an unseen `UnderStairs` block, with steps drawn
  over them that don't collide. So the crawl saw nothing there and ran in under the flight.
- `controllers/Night/abilities` `cast` now stops on unseen parts marked `LightPasses` (only the stair ramps and
  the under-stairs blocks carry it: `services/Museum`).
- Checked in Play: crawling west into the Dino Hall's west flight from the floor now climbs its side, crosses
  the ramp and goes up the wall behind. Walking into the same spot stops at the flight's side.
- The design is moving to SAY CHEESE (`gameplay-v4-say-cheese.md`): cameras, clues in photos, optional meetings.

## The torch taken out while running (2026-11-26, checked in Play)

- Taken out mid-run, the torch stayed low for good: `controllers/FirstPerson` took the arm's hold from the
  torso as it was that frame, run lean and all (measured: the hand 0.7 lower than taken out standing still).
  It now takes it from the torso at rest (the root part and the Root and Waist joints without animation).
  Checked: after a run the hand sits where it does when taken out standing (-1.13 vs -1.13 below the eye).
- On your own screen the run's lean and twist (Root, Waist) are kept at 20% (`BODY_SWING`), like the arm swing.
  Others and the mirror see the full run. Checked: running, the torch stays in view.
- Not reproduced: the camera seen through the floor after a jump down. A jump off the Dino Hall balcony in hunt
  mode landed cleanly. Asked the user what they were doing.
- **Moderation (2026-11-26):** Roblox removed mesh 106979606079269 ("RightUpperArm", Sexual Content). It is the
  skeleton's LEFT upper-arm bone (`StarterCharacter.LeftUpperArm`, also bots and bone piles). Likely a false
  positive; the user can appeal, or re-upload a re-exported bone.

## Crawling under the museum, and the wall leap (2026-11-26, checked in Play)

- **Under the museum**: the museum stands in the air, and the crawl's "inside" test (`controllers/Night/abilities`
  `inside`) only checked a room's plan and ceiling. Under a room's floor is still inside its plan and under its
  ceiling, so a crawl pushed through the floor carried on along the museum's underside, outside (the user's two
  screenshots). It now also needs to be above the area's floor (`floor` in config/MuseumLayout, 0 if not set).
  Checked: a crawler dropped under the Tomb Tunnel's floor went straight back to its last spot. How the crawl
  got through the floor in the first place was not found; the guard stops it either way.
- **The leap**: SPACE on a wall or ceiling leaps toward where you look (away from the surface if you look into
  it), 50 studs/s and 10 up, in the humanoid's Physics state for up to 1.2 s. The old push (18 studs/s, with
  PlatformStand) was stopped by the humanoid's air control and by detach's Freefall clearing PlatformStand:
  you dropped by the wall you left. In hunt mode, the first wall or ceiling the flight meets catches you
  (`grabInAir`, 2.5 studs ahead along the flight), except the one you just left for 0.5 s. `detach` lost its
  unused `push`.
  Checked: across the 14-stud Tomb Tunnel in 0.4 s, caught on the far wall, then crawled on up onto the ceiling.

## The camera in place of the torch, boxy arm bones, the Say Cheese sim (2026-11-26)

- **The camera** (the user's model, inserted into Workspace): now `ServerStorage.Skullduggery.Camera`, a Tool built
  like the flashlight. Its parts: Handle (the body), Lens and Glass welded to it, a `Light` part at the lens
  (the flashlight's Shadow/Light spotlights and clicks, its Back face out of the lens), `Front`, Turn, and
  On/Off. Grip (0.5, -0.3, 0.05): the right side of the body, lens ahead.
  - `services/Torch` gives it in place of the flashlight; the flashlight stays in ServerStorage, unused.
  - `controllers/TorchSlot` looks for "Camera" and draws its body, lens and glass, from the front.
  - The loose model is gone from Workspace. Place saved (v636).
  - Checked in Play: in the backpack, taken out with 1, the beam shines from the lens, the slot shows the camera.
  - In first person it sits at the bottom right, dark against a dark room. Photos (right click) are not built yet.
- **Boxy upper arms**: Roblox removed both upper-arm meshes. `tools/blender/boxy_upper_arm.py` (headless) builds
  square-ended replacements with a flat elbow block, and their outline hulls, fitted to the old boxes.
  - Output: `Desktop/Roblox Assets/Skullduggery/UpperArmsBoxy.fbx`, with a preview PNG beside it.
  - **Waiting for the user to import it.** Then swap the meshes into StarterCharacter's
    Left/RightUpperArm(+Outline) with MeshPart:ApplyMesh, keeping each old Size. Those four parts are the only
    users.
- **Say Cheese sim**: `docs/skeleton/sim/say_cheese_sim.py` (`dealt` for the dealt-badge runs). Results are in
  gameplay-v4-say-cheese.md.

## Say Cheese, first build: photos, badges, the evidence board (2026-11-26, checked in Play)

The user's decisions:
- one photo per body, so each body can give one symbol;
- a badge of 4 symbols from a set of 10, dealt so fewer people share each further symbol and the 4th is certain;
- no photos of people;
- close monster photos only;
- a 6 s cooldown;
- right click takes a photo;
- the board in the Foyer, pinned automatically with a note;
- black and white with VHS marks;
- the camera in both hands, put away in hunt mode and back after.

### Server: `services/Night/photos`
- **Badges:** dealt at night start, on the `Badge` attribute of each body and player ("3,7,1,9"). Of the others,
  `shareOne/Two/Three` (0.3/0.2/0.15, at least one for three) start like the killer's, and none matches all 4.
  Checked: 6 bots against the killer's 9-1-7-2 gave 9-1-7-x, 9-1-x, and 9-x twice.
- **`PhotoSnap(from, look)`:** the server decides what's in the shot (a 30-degree cone, a line of sight).
  - A living killer with `Crawling` within `close` (15) reveals the next symbol; further away it's a blur.
  - A body under `bodyWindow` (15 s) old, not yet `Photographed`, within 25 studs reveals one.
  - The killer's own photos never count.
  - Cooldown 6 s.
  - Returns a record: room, clock, kind, symbol, camera CFrame, subjects. Pins with a symbol go to all screens
    (`PhotoPinned`); `PhotoBoard` gives the board to a late screen; `workspace.Evidence` = "1,4".
- Config in `config/Night.Photos`.
- `services/Night` gives each body pile `DiedAt`, and a red BillboardGui of the victim's name over the spot
  (MaxDistance 90, not through walls).

### Client: `controllers/Night/photos`
- **Hold right click (pad R1, phone SNAP button):** the viewfinder. A ColorCorrection in Lighting turns the view
  black and white, with scanlines, corner marks, a blinking REC dot, a clock, "FLASH CHARGING n", a 55 FOV,
  and the held camera hidden.
- **Let go:** a flash and a click, then the snap. A polaroid develops from black over 2 s, then goes into the
  album (the last 3, bottom left; G opens them big).
- **Polaroids** are rebuilt in a ViewportFrame: grey clones of StarterCharacter at the recorded spots (the monster
  near black), a floor and a back wall, scanlines, a "PLAY mm:ss" stamp, and the room plus the symbol written
  under them.
- **The board:** a client-made `EvidenceBoard` part on the Foyer's furthest wall from its middle, with a SurfaceGui
  showing "EVIDENCE" and the symbols, and the pinned polaroids marked "pinned by X". A toast says
  "X pinned a photo to the board".
- **"EVIDENCE"** with the symbols shows under the clock during a night.
- **Badge tags:** a small SurfaceGui plate welded to every UpperTorso's back.
- The symbols are placeholder emoji until the game's own 10 icons are drawn (the user's choice).

### The camera
- Held in both hands: `controllers/FirstPerson` adds `HOLD_IN` (13 degrees up, 20 in) to the right arm. `holdLeft`
  reaches the left hand to the camera's left side by two-bone IK (measured 0.16 studs off).
- The tool's Grip was re-solved so the lens faces the view (measured look (0, 0, -1)). Camera scale 0.55. Place
  saved (v642).
- A lit tape screen (grey, lined, REC) on the camera's back (`services/Torch`).
- Hunt mode puts the camera away and takes it out again after, if it was out (`Night/abilities` `setHunting`).
  Checked both ways.
- The slot's camera icon fills more of the slot.

### Other fixes
- **The arms:** the user imported UpperArmsBoxy. ApplyMesh onto StarterCharacter's Left/RightUpperArm(+Outline),
  sizes kept, checked on a clone. The imported model was removed.
- **Loading title:** hidden until its font is in (PreloadAsync on the label), then faded in. The old fallback-font
  flash is gone.

### Checked in Play
- Badges dealt.
- Hunt mode putting the camera away and back.
- The viewfinder look.
- A snap with nobody in it: a polaroid labelled DINO HALL.
- A bot's fresh body: kind "body", symbol 1 revealed, the next snap refused (ReadyIn 5.6).
- The red name over the body.
- EVIDENCE under the clock.
- The Foyer board with the pinned polaroid.
- Six badge tags made.

### Not checked
- A monster photo: it needs a second real player, since bots never hunt.
- Album thumbnails and the G view after a real right-click snap.
- The phone SNAP button.
- How the badge tags look from behind.
- What others see: the two-handed hold is only on your own screen. Others see Roblox's tool hold, as with the
  torch.

### Still from the old design
Chapters and their meetings still run; the optional meeting with photos isn't built.

## Say Cheese, second build: no meetings, digits, people photos, unmask (2026-11-26)

The user's calls this session:
- **Meetings, voting, the detective and chapters are gone.** There is one 6-minute night (`Config.Seconds = 360`).
- **The innocents win at sunrise, or by unmasking the killer.** Once all 4 of the killer's digits are on the board, a photo of the person with that number shows an **UNMASK** button, in your album or on the board. The server checks the photo, so a wrong accusation is impossible and teammates can't wreck the round.
- **Badges are 4 different digits, 0-9**, and they are no longer worn on backs. A photo of a person within `Photos.personReach` (20 studs) reads their name and number. The person nearest the middle of the frame is the one read.
- **Evidence photos** (a close monster, or a fresh body) go straight onto the board, not into your album.
- **Album of 3.** A 4th photo waits at the side with a red cross (throw it away), while the 3 slots show a ⇄ mark (click one to replace it). There are no words, as the user asked.
- **PIN:** from the album view (G, or a tap on the album), up to 2 pins each. The photo leaves your album and goes on the board for everyone, with "pinned by X".
- **The board** is on the inside of the museum's front doors, placed by the server (`photos.placeBoard`). Each screen draws it.
- **Left click** takes a photo, not right click.
- **The camera body is blue** (`Torch.CAMERA_BODY`) instead of its black texture. The user found the light grey looked like a placeholder. Skins will swap this. A recoloured texture that keeps the mesh's detail would look better, but the user would have to upload it.
- **Running shake:** with the camera in both hands, the body's sway is held at rest on your own screen (`FirstPerson`).
- **Tasks:** 4 at a time, and a fresh 4 once you've done them (`Tasks.assign`).
- **Slot icon:** redrawn when the lens arrives after the tool.
- **Test panel:** a REVEAL A DIGIT button, for trying the unmask alone.
- **Deleted:** `services/Night/meeting`, `services/Night/detective`, `controllers/Night/meeting`, `controllers/Night/trail`, the NightMeeting/NightVote/NightCheck remotes, and the bell and body reports.

Checked in Play:
- A person photo reads "FEMUR 9205".
- The swap: slot 2 was replaced.
- PIN: the photo went onto the board with its note.
- The album view sits above the HUD, with a drawn close cross.
- The board is visible on the doors.
- No errors at boot.

Not checked yet:
- The unmask: use REVEAL A DIGIT 4 times, then photograph the killer.
- The throw-away cross on a waiting photo since it was redrawn.
- The phone SNAP button.
- The killer's camera crawling along a wall from one room to another: it "brings me under instead of looking at it from the side". This hasn't been reproduced. In the test, forward on a wall climbed onto the ceiling, and the Studio view went white at 8 FPS. I need the user to say where it happens.

### Same day, third pass (the user's playtest notes)
- **Crawl camera behind walls:** in the modelled rooms, the walls that stop you are invisible stand-ins and the visible meshes aren't queryable, so Roblox's camera ignored both. `FirstPerson`'s `FirstPersonOutWalls` step now brings the camera in to your side of whatever collides between it and you, while you're out behind (crawling or invisible). Not yet checked at the Baths doorway.
- **Run bob:** the body's rest is now also set in `PreSimulation` (the run animation was writing over the render-step value). Measured: 1.3 studs up and down while running before, 0.04 after.
- **Turning glitch:** the held camera swung up to about 20° off while turning, because the body turns a frame or two after the view, worse at a low frame rate. On your own screen the arms and camera are now a **held view**, a copy locked to the view (`FirstPerson.stepView`), taken from the real pose once it has settled. The real ones are hidden on your screen only; others and the mirror see the real pose. The viewfinder hides the copy through the player's local "Aiming" attribute. Not yet checked in Play.
- **Camera look:** back to its own black texture. On your own screen only, it has a pale Highlight outline and a soft fill light a stud behind it (`TorchSlot.readable`).
- **Clues at the top:** the 4 digits as pinned mini polaroids ("1ST: 0"), with "?" cards for the missing ones (`photos.drawEvidence`).
- **Timings:** kill cooldown 45 s (was 35); body window 35 s (was 15).
- **Person photos:** a person beyond 20 studs now gets "TOO FAR TO READ THEIR NUMBER" (record.Far).
- **Shutter:** Pro Sound Effects "Camera Shutter 1", `rbxassetid://9113678227`, played on your own screen only.

### 2026-11-27: held view follow-ups, loading screen, FPS
- **The held view's leftovers:** the real camera's tape screen (a SurfaceGui) still drew at the hidden, lagging real camera, as a box floating in the view. It's now off while the held view is up. The light's beam lagged the same way: `ui/HeldView` now records where each real camera part shows (its copy, or for the invisible lens, where it would be), and `TorchShaft` draws your own beam and aims from there.
- **Loading screen:** every join sat at the 45 s limit on the user's PC. The last step wanted 10 frames in a row faster than 1/20 s, which a 15-22 FPS PC never does. Now each step has a short cap (light: 320 frames or 6 s; steady: judged against this device's own average frame, at most 2 s; everything: 20 s). It prints how long each step took ("joined, downloads, look, light, steady").
- **FPS (measured 2026-11-27):** the client's own render time is about 12 ms (room for 80+ FPS). Switching off the photo screens, the outline or the mirror changed nothing beyond the noise. Studio's 15-22 FPS is Studio running the server, the client and 6 bots in one program on the user's PC, and Studio measures low when it isn't the window in front. A test in the published game is the real number.
- Tidied: `Night.clearBodies` (unused since the meetings went), and the polaroid's skeleton strip.
- **Loading screen, measured after the change (Studio in the background, so few frames):** loaded 1.4-1.6, spawned 0.2-6.2, lamps 0-4.7, downloads now only the lobby's own files (capped at 4 s; it had waited 8 s for everything in the game), light capped at 3 s, steady at 2 s. With Studio in the background it draws about 1 FPS, so the frame-based steps still hit their caps; in front it should be about 5-8 s. Not yet seen in front.
- Checked in Play: the held view's real tape screen is off (no floating box), and the beam leaves the copy's lens. Turning not yet checked by the user.

### 2026-11-27, playtest round 2
- **Camera light:** it came from the lens at one side and was turned up to 50° toward the middle of the view, so it looked "too angled", worst looking up. Now the light is moved to the middle of the camera's front (`Torch.give`, the Light weld), and your own visible beam goes straight out of the held camera (`TorchShaft`). The light still lands where you look.
- **Tape screen:** a FixedSize SurfaceGui (it was sized in studs per pixel), with the glass at 50% by 48%, inside the body's outline.
- **Photo frame = viewfinder:** the photo is a square, `Photos.halfAngle` = 20° each way, and the viewfinder's corner marks show exactly that square. The polaroid is drawn at FOV 40. A person counts if their middle or their head is in the shot. The old 30° cone didn't match the marks, so people on screen were left out and the photo came out dark or just lines. The album and the clue strip hide while you aim.
- **Tasks:** one at a time on screen (the first not done), with its map mark and prompt only; the server still hands out 4.
- **Coins:** 50 at once (was 30), back every 1 s (was 2), each new one the loneliest of 12 random spots. Measured: 50 coins, at least 20 studs apart, median 28. The bag is still 40.
- **Volumes:** shutter 2.5 (was 0.8); take-out and put-away clicks 1.8 (were 1).
- Checked in Play: the light sits at the middle of the front; one task shows; the square marks match the polaroid ("FEMUR 3987"); the coins are spread out. The volumes are for the user to judge.

### 2026-11-27, playtest round 3 (camera, cooldown, body clues, lobby)
- **The same hold every time:** the held view's pose is now taken once (looking level, facing where you look, the camera in your hands still for 6 frames), moved 0.25 studs lower in the view (the user: level "blocks quite a lot of the screen"), and kept by part name for every later take-out. Measured: taken out looking straight up or straight down, the camera sits in the same place to 0.001 studs. Until the first pose is taken, the real arms show.
- **The light locked to the held camera:** `ui/HeldView` now keeps each part's place relative to the view and works it out from the view when read, so `TorchShaft` (also at Camera+4) can't get last frame's place. Your own light goes straight out of the held camera (no turn toward the middle of the view), and your own beam planes are redrawn every frame. Measured: during a 200°/s swing, the light and the held camera moved 0.000 studs in the view.
- **Cooldown in the viewfinder:** while the flash charges, the corner marks dim and a thin gold bar under the middle box fills; when it's ready, the marks pop bright. Pressed too early: the marks shake and flush red, and no photo is taken. Nothing covers the view. The "FLASH CHARGING" text is gone.
- **Body clues:** a photo counts the body if its middle, any of a dozen bones spread over the pile, or its red name tag is in the frame (`photos.bodyInShot`). `bodyReach` is now 40 (was 25). Checked: from 15 studs with only the edge of the pile in the frame, it gave "CLUE 1: 9", pinned at the top.
- **Lobby:** the scream card and the photo notes only show to those still in the night.

### 2026-11-27, playtest round 4 (the beam on quick turns)
- **The beam still trailed on quick turns:** its planes hung on the real, hidden lens and were moved across each frame, but the real arm was moved again after that step (the old torch's Turn script, still inside the camera tool, set the shoulder's C0 every frame). Two changes: the Turn script is removed from the camera at take-out (`Torch.give`; the two-handed hold in FirstPerson already aims it), and while the held view draws your camera, `TorchShaft.holdBeam` moves the beam's attachments onto an anchored part of the screen's own ("HeldBeam" under the camera), placed each frame on the copy's lens. They go back to the real lens when the copy goes. Measured: during a 240°/s swing, the beam's start and its direction moved 0.000 studs in the view.
- **Cooldown look:** the bar is now above the middle box (the light washed it out below), filling in red under the words WINDING FILM.


## Direction reset (2026-11-27, decided by the user, not built yet)

- After a design review and research (fear psychology, asymmetric horror, social deduction, Roblox virality),
  the user felt the night "sounds like an assignment": clues collected after kills, too many systems.
- **Decided:** a PLAYER is the monster (the crawling skeleton). **The monster can only see players whose camera
  (its light) is on**: light on = you can see and act, but the monster sees you; light off = invisible to it,
  nearly blind yourself.
- **Decided (the user, same day): the monster is KNOWN to everyone** — no hidden identity, no disguise, tags or
  deduction. The skullduggery is in the monster's tricks (luring lights, false noises).
- **Decided (the user, same day): TWO monsters, 2v8, 10-player servers, on every server** — the game's unique
  thing (no top Roblox asymmetric game has two killers as standard; Dead by Daylight's 2v8 event was popular and
  held back mainly by killer queues, which random roles on Roblox avoid). Needs more objectives. Open: map size
  (scale vs add a wing), what happens with fewer than 10 players.
- **Decided (the user, same day): monster count follows the server** — 1 monster below 6 players, 2 from 6 up;
  max server 10 or 12 (open). No waiting for a full server.
- **Decided (the user, same day): THE OBJECTIVES ARE PHOTOS.** A curator's list of haunted exhibits, each named
  with its room ("T-Rex rib, Dino Hall"); they glow only through the viewfinder; capture = hold the camera on it,
  light on, ~3 s. More on the list for bigger servers. All captured: the front doors open, everyone runs.
  At the round start the board shows how many are needed in which rooms ("1 in Egypt, 2 in Dino Hall...") so
  players call out "I'll take Egypt".
- **Decided: a clear photo of a monster shows it to every innocent for ~8 s** (outline through walls).
- **Echo: only the bones** (the user, after hearing it: "keep the echo for the bones. Remove for everything
  else"): BoneSounds puts a ReverbSoundEffect on the rattle and the breaking apart, on only while in the museum.
  The museum-wide ambient reverb and the shutter's echo were removed. Checked in Play.
- **Decided: the list names only ROOMS, not the exhibit** — you search the room with the camera (and clues) to
  find which exhibit is haunted.
- **Decided: caught = carried to a random corner of the museum and trapped there.** Freed by a teammate holding
  (their light) on the cage for 6 s (the user, 2026-11-28). How it differs from other Roblox games: open.
- **Decided: no alert when someone is caught** — only what you hear nearby. **Time runs out = monsters win.**
- **Decided: monsters get abilities** to keep rounds different (SCP: Secret Laboratory's SCPs as the model:
  teleport, sink into the floor and ambush, fog a room). Which, and chosen or random, still open.
- **Decided:** no voting (already). Still open: 
  innocents' objective is (keys/escape was the lead idea), what happens when you're caught (the user wants the
  death scare and possibly the kill alert reworked or removed).
- **Done:** no music in the museum (controllers/Music: museum track removed; lobby song kept). Checked in Play.

- **Decided (the user, 2026-11-28): the core, and the one test for every feature.**
  - Pitch: *Skeleton monsters hunt you through a dark museum, and they can only see you when your light is on.*
  - Tag line: *Your light lets you see, and lets them see you.*
  - Core emotion: nerve (switch it on or not), then the near-miss relief and laughing with friends.
  - Test: a feature stays only if it makes you choose whether to switch your light on.
  - **Cut from the round** (not yet removed from the code): coins, the album, pins, the old evidence-board jobs
    (digits/clues). Kept: photo objectives, the cage rescue, marking a monster, light-based monster abilities,
    two monsters from 6, the timer.
  - Open: innocents as their own Roblox avatars (only monsters skeletons); the game's name.
- **Decided (the user, 2026-11-28): innocents play as their own Roblox avatars; only the monsters are skeletons**,
  several different skeleton monsters. Money: monster skins and camera skins. Each monster has one unique ability
  on top of crawling/climbing. Name: leaning "Exposure" (checking it's free on Roblox). Open: can monsters sense
  lights in other rooms (glow / shadow figures)?
- **Decided (the user, 2026-11-29): camera battery** — drains only while the light is on (a bit faster than first
  proposed), recharges slowly while off; an empty battery flickers the light out and you're dark until it has
  charged a bit; capturing a correct exhibit tops it up. Overexposure is parked (add only if playtests need it).
- **Decided: the list is a row of polaroids at the top** ("?" + room; your photo develops in with a tick when
  captured); rooms drawn at random each round; an ~8 s intro fly-through drops each polaroid in; a quick-chat
  wheel (~8 phrases). Build order: 1 remove the old UI, 2 avatars for innocents (skeleton monsters only),
  3 the new loop.

## Step 1 done: the old UI cut (2026-11-29, checked in Play)

- **Removed:** the album (swap, G view), pins, the unmask, the evidence strip and the board on the front doors, the
  4-digit badges (server photos now only decide what's in a photo), tasks (server and client, remotes, config; bots
  just wander), the scream to everyone (only nearby breaking bones), coins in the museum (service keeps the balance
  and floor spots; client controller and DoubloonCoins gone), the test panel's REVEAL A DIGIT.
- **Kept:** the camera, viewfinder, shutter, WINDING FILM bar; a polaroid develops at the side then goes (to be
  reused for the list); the torch battery (Torch.charge) for step 3. Innocents win only at sunrise until step 3.
- **Fixed while checking:** through the viewfinder the beam came from the hidden camera low right: it now comes
  from your eye (TorchShaft `lensPlace`); the camera tool, its outline and fill light hide while aiming even before
  the held view's pose is taken (FirstPersonBody reset them each frame); a polaroid's scan lines no longer spill
  under the picture (a rotated card doesn't clip: only as many lines as fit).
- Checked in Play: a night starts with no errors, killer and innocent HUDs clean, aim, snap, polaroid.
- Not mine, still open: selene flags `leapUntil` undefined in controllers/Night/abilities.luau:650.

## Step 2 done: own avatars for innocents, skeletons for monsters (2026-11-29, checked in Play)

- **Studio (saved, v680):** the skeleton moved from StarterPlayer.StarterCharacter to
  `ReplicatedStorage.Characters.Skeleton`; StarterCharacter is now a plain R15 human.
- **`services/Bodies` (new):** every spawn is dressed in the player's own avatar (HumanoidDescription, body package
  removed, standard height/width/proportions), joints converted to Motor6Ds (`util/ClassicJoints`: dressed bodies
  now come with AnimationConstraints, which the camera hold can't pose), then scaled 1.5 (the skeletons' size the
  museum is built for). `becomeMonster` / `becomeHuman` swap the body where you stand ("BodySwap" so Rounds doesn't
  take it for a respawn). Night: the drawn killer becomes a skeleton (a bot too: `Bots.reskin`); back to a person at
  the night's end; the test panel's role swap swaps bodies. The night's body watches ignore a swapped-out body.
- **Monster:** no camera (Torch skips a "Monster" body). Bone rattle/echo only on monsters; people keep Roblox's
  footsteps. Photos record "person"/"monster"; the polaroid draws a person or the skeleton.
- **Held camera on avatars (FirstPerson):** it's placed at a fixed spot in the view (`HOLD_AT` 0.6, -1.3, -4.4)
  whatever the arms; the copy draws forearms and hands (upper arms hidden); layered clothing and arm accessories hide
  while it's held (they filled the screen as sleeves); the camera tool is bigger (Torch `CAMERA_SCALE` 1.4, was 0.55
  for finger bones). The view follows a swapped body (CameraSubject set on each body).
- Checked: dressed avatar (R15, Motor6Ds, 1.5), lobby and museum views holding the camera, killer swap (skeleton,
  no camera, view follows, still in the round), old killer bot back to a person, night end back to your avatar,
  no errors in the console.
- **Open / not yet:** the copied forearms show the body colour, not the shirt (classic clothing isn't drawn on the
  copy); before the hold settles (look level once) the real arms show; test bots are plain coloured people; the
  role card still has the old killer-ability lines (step 3); the monster's own view is dark (its vision is step 3).

## Arms and mirror (2026-11-29, checked in Play)

- **Held arms:** the copy now wears your shirt (an inert Humanoid plus your Shirt and BodyColors on the copy: Roblox
  draws clothing only on a model with a Humanoid) and its forearms and hands are drawn 0.62 as thick
  (`SLIM_ON_COPY`), length kept so the hands still meet the camera.
- **Mirror:** "I walk into the duplicate": the eye sits ~1 stud in front of the face, so nose to the glass the
  reflection's head was a stud away and filled the screen. `services/Museum` adds `MirrorKeepBack`, an unseen,
  unqueryable 2.2-stud rail on the room side of the glass; Mirror skips copying it. Checked: walking into it stops
  the eye 2.6 studs off the glass and the whole reflection shows.
- Step 3 (the new loop) is next: 3a exhibits + list + battery + escape, 3b monster sight + static + marking,
  3c cage + rescue, 3d two monsters + intro + chat wheel.

## Chest hold, and step 3a: haunted exhibits, battery, time, escape (2026-11-29, checked in Play)

- **The hold:** the real body now holds the camera at the chest, elbows bent (`FirstPerson` two-bone `reachTo`,
  right wrist at `WRIST_AT`, left hand on the camera): straight arms put the camera ~3 studs out, and its reflection
  came at your eye ("still walking into the mirror"). Your own screen keeps the drawn copy (upper arms hidden,
  forearms from the bottom edge). TRIED AND DROPPED: the real arms on your own screen too (the user asked "why not
  have my real arms hold it"): avatar arms are 1.5-stud blocks, and with a layered jacket they covered a third of
  the screen ("I can't see"). The copy's pose is now taken only looking level (`LEVEL` 0.06; at 0.2 a pose taken
  looking a little up put the arms over the camera).
- **Haunts** (`services/Night/haunts`, `controllers/Night/haunts`, `Config.Haunts`): each night 3-6 rooms (by
  player count; not the Foyer) each get one haunted exhibit, at a random exhibit card or plaque (the exhibit meshes
  are merged per room). Replicated as `ReplicatedStorage.Haunts` Configurations (Room, Exhibit, Spot, Captured, By).
  - Light on (camera out) within 45 studs: sparkles drift round the area. Through the viewfinder: a **skeleton
    hand** (the user: "it doesn't have to be a ghost... skeleton hands... floating or doing stuff"): the
    Skeleton's forearm and hand, x2.2, creeping round, beckoning or waving, glowing.
  - Skill check: a focus ring fills while the hand stays in the middle of the frame, light on (2 s); "IN FOCUS:
    LET GO" captures it (the server checks shot, reach, sight and light). Polaroids across the top under the clock
    ("?" + room) develop into a photo of the hand with a tick; everyone gets "HAUNT CAPTURED, +30 seconds".
  - All captured: `DoorsOpen`, moonlight in the front doors, a banner; reaching the doors (7 studs, along the
    floor) escapes you to the lobby. Every player still in out: the hunters win.
- **Time** (the user: "give everyone the most time possible, the 6 minutes. Unless everyone is caught"): every
  night is 6 minutes at any size, each capture +30 s. Time out: the monster wins. No kill count any more
  (`outToWin` removed): the monster wins early only when nobody is left (if anyone escaped, the hunters win).
- **Battery** (`services/Torch`): a full one lasts 90 s on; off it refills in 150 s; flat, the light stutters and
  dies and won't relight under 15%; below 12% it stutters now and then; a capture gives +35%.
- Role cards: "PHOTOGRAPH THE HAUNTS" / "YOU ARE THE MONSTER"; results "THE MONSTER WINS" / "THE HUNTERS WIN".
- Next: 3b monster sees lit players only + static + marking, 3c cage + rescue, 3d two monsters + intro + chat wheel.

## Haunts anywhere, real-scene photos, live camera screen, step 3b (2026-11-29, checked in Play)

- **Haunts anywhere in the room** (the user: "they don't have to be over exhibit cards... anywhere in the room.
  That's like the hard part"): `services/Night/haunts` picks a random open point inside the room's plan, finds the
  floor under it from just over the room's floor level (from high up it found the roofs), and puts the haunt 2-9
  studs up, under the ceiling, clear of anything solid for 2.5 studs.
- **The bones are the mirror's peeker** (the user meant the hand in the reflection): `Kind` "hand" (2 in 3) or
  "skull" (the top-hat skull). Hands creep round, beckon or wave; the skull turns to stare, tilts, now and then
  spins. Seen only through the viewfinder, glowing.
- **Photos are the real scene** (`ui/SceneView`): the museum, people and haunts in front of the lens are cloned into
  the polaroid's ViewportFrame when the shutter goes (260 parts; 450 stalled a frame). Lit evenly, like a flash. A
  captured haunt's card develops into a photo of it in its room, with a gold glow and tick. A monster photo says
  "MONSTER MARKED!".
- **Live camera screen** (`controllers/CameraScreen`; the user: "where it's looking currently... then when the monster
  comes... staticky"): a camcorder-tinted live picture with scan lines and REC, laid over the held camera's screen as
  a ScreenGui ViewportFrame (one on the camera's own SurfaceGui draws nothing, tried). A monster within 45 studs
  breaks it up; within 22, it's gone to the grey static.
- **Held camera**: real arms never show while the hold is being taken (were the "flicker to my hand"); the copy's
  forearms are 1.9x long so their ends are off the bottom; a soft light on each hand so your sleeves read.
- **3b**: on the monster's screen, people with their camera light off aren't drawn at all, nor their name tags
  (`controllers/Night/vision`, local "Unseen"). A photo of the monster sets its `MarkedUntil`: hunters see it
  outlined red through walls for 8 s (`Config.MarkSeconds`). Checked: an unlit bot vanished for the monster; a
  photo marked the monster bot.
- Next: 3c cage + rescue, 3d two monsters + intro + chat wheel.

## Mirror trimmed, just the hands, slot bottom left (2026-11-29, checked in Play)

- The mirror's top-hat peeker and the spinning Skull of the Month are gone (the peeker's bones are the haunts now);
  the mirror keeps the Founder's bust and the portraits' eyes. `MuseumLayout.MirrorPeeker` removed.
- Held view: just the hands (forearms hidden too; "it looks like arms, but I know my arms should be having my
  jacket"), camera closer at `HOLD_AT` (0.45, -1.3, -3.8). The hands carry your BodyColors.
- The camera slot (ON/OFF, battery) moved to the bottom left on a computer; the INNOCENT/KILLER badge is gone (the
  role card says it once). On a phone the slot stays bottom centre (the stick is bottom left).
- Camera screen panel: see-through where the picture drops out, so the static shows the camera's own lined screen
  (a flat grey square looked wrong); a solid dark backing under the picture stops a doubled REC.
- Open: the rescue design (3c) is being decided with the user.

## FPS fix and real pictures (2026-11-29, measured in Play)

- **What cost the frames**: A/B in Play with Studio in the foreground (camera out vs away, GPU and CPU ms per frame):
  camera out ran 23 fps vs 33 away, GPU the same (~15 ms), CPU +6 ms. The live ViewportFrame screen and the
  outline barely mattered; the beam did: `TorchShaft` cut your own beam's 24 planes with ~100 raycasts every
  frame. Now one ray per plane edge (`EDGE_SHARES = { 1 }`), your own shaft re-cut every 2nd frame (at once on a
  4-degree turn), signs relit every 3rd frame. After: camera out 35-45 fps vs away 38-41 (same within noise).
- **Real pictures** (`ui/Shot`; the user asked to research a better way): `CaptureService:TakeScreenshotCaptureAsync`
  with `UICaptureMode = None`, shown with `Content.fromObject(capture)`: the game's own render, no UI, ~0.5 s,
  no measurable cost at one a second (DevForum + Creator Docs + Play). Photos are taken through the viewfinder
  before it lowers (the shutter sounds at once, the flash when it's taken); the camera's back screen is a feed of
  them every ~0.35 s, cropped to the middle. `CaptureScreenshot` (old) includes the UI. Captures are only on the
  taker's screen, so a teammate's haunt card still uses `ui/SceneView` (a one-off copy, 120 parts).
  Roblox doesn't clip children of rotated frames: in a tilted polaroid the picture uses ScaleType Crop.
- **Hands**: held lower (`HOLD_AT` y -1.95) so the bottom of the screen cuts the wrists. A layered jacket can't go on
  the drawn hands (clothing only wraps a whole character); a classic Shirt does.
- **Haunts**: a faint green PointLight round each haunt's area with the shimmer, readable from across the room.
- **Flat battery**: the camera goes back in the bag (`Torch.putBack`); your screen no longer guesses "on" below 15%
  (it left the light on locally while the server had it off).
- Haunt list hides once you're out.

### Checked in Play, and two fixes (2026-11-29, later)
- Polaroid: the real picture sits cropped inside the tilted card's white border (ScaleType Crop). Seen.
- Flat battery: the light flickers out and the camera goes back in the bag; it then refills while away. Seen twice.
- Live back screen: the real feed shows over the held camera's glass and turns to static with the monster close. Seen.
- FIXED: taking the camera out while looking down showed nothing but your own chest until you looked level (the hold pose was only taken at LookVector.Y within 0.06). Now any pitch up to 0.6 works as long as the right wrist really reached WRIST_AT (`REACHED` 0.08 studs) (controllers/FirstPerson).
- FIXED: the test panel's INNOCENT next-night button did nothing; DevRole "Innocent" now makes a bot the monster (services/Night).
- Studio's screen_capture draws the 3D view at 2/3 size in the top-left while the UI is full size (display scaling): screen-space overlays look misplaced in captures only. Scale by 2/3 to compare.

### Caught = small skeleton; smooth feed; battery (2026-11-30)
Decisions (the user, 2026-11-29/30):
- **No rescue.** "Rescue once each" and "trapped in a portrait" were both rejected ("too complex… don't fit my theme").
  Caught hunters **become small skeletons** on the monster's side (`Config.Minions`).
- **The clock stays on the monster's side** (hunters can't hide and win); each capture still adds 30 s.
- **A capture tops the battery up 10%** (was 35: "gives back too much").
- Haunts are too easy solo (the user found the Globe alone in no time). They picked "something else": the fix is still open.

Built and checked in Play:
- Caught → 3 s later you get up where you fell as a skeleton at 0.6 of the monster's size (`Bodies.becomeMinion`). Seen: scale 0.96 vs the monster's 1.6.
- A small skeleton sees like the monster (only lit hunters). Any hunter within 14 studs of one, lit or not, is shown to the monster and the skeletons with a bone-white AlwaysOnTop outline (`Night/vision`, "Rattled"). Seen: the hunter 8 studs away was outlined; the dark ones 150+ studs off stayed hidden.
- That hunter's own screen says "RATTLING! THE MONSTER CAN SEE YOU" on a dark pill under the haunt cards (bare text mid-screen sat on nameplates, so it moved). Seen.
- Camera back screen: a picture every 0.2 s, each slid every frame to where you look now (it keeps the view it was taken from), the new one fading in over 0.3 s. Seen panning and fading; FPS is the same with the camera held or away.
- NOT checked: a hunter's photo scattering a small skeleton to another room (`Photos.onScatter`, 40 studs). It needs a second real player: bots don't become skeletons (only players do) and don't take photos.

### Reworked again (2026-11-30, later): skeletons cut, monster simplified
The user: small skeletons "not fun for the survivors at all": REMOVED (caught = out, as before). Also:
- Monster: hunt mode always on all night (no Q); traps, spirit and the stress glow cut ("not an imposter type of thing"); only wall crawl + the kill; speed x1.15 (`Night.MonsterSpeed`, 29.4). Jump on all fours fixed: Roblox doesn't fire JumpRequest while PlatformStanding, so the crawl reads Humanoid.Jump. Checked: 11.7-stud jump.
- Crawl: every unseen solid part counts as a surface except the `Ceiling_*` plates (it went through landings/decks); roof glass is skipped and the body can't go where roof glass is right above it (Space skylight wells: it stuck at 49.5, now stops at the rim, 46.7). Sunken floors (`MuseumLayout.Insets`: GreatBath -3, OceanPit -4) are the floor there: the Roman bath pool trapped the monster. All checked in Play.
- Sounds: no lobby song (Music's LOBBY_ID is nil until the user's new one), no bone echo, footsteps 1.3 heard 60 studs, rattle 0.6, break/kill 1.6, door creak 1.4.
- Flat battery: the camera stays in your hands, its screen black with LOW POWER / NEEDS TO CHARGE, the slot says LOW in red (tool attribute "Flat"); it relights by itself at 15%. Checked.
- Focus ring: a thin growing circle instead of a filled disc (the disc washed out the haunt).
- First-person feel ported from the user's "Better First Person" model (FirstPerson/feel: bob, roll, sway, speed FOV, turn blur; no blur or FOV change in the viewfinder). The model in Workspace is now unused.
- Not looked at in screenshots: the ring and the feel (Studio's capture timed out after a restart).

### Two lives, calmer camera (2026-11-30, later still)
- TWO LIVES (`Night.Lives = 2`, `Night.RespawnDelay = 3`): the first catch hides you; 3 s later you're up in another room at the furthest of 12 random floor spots from the monster, in a fresh body (camera back, battery full). The second catch is out. A LAST LIFE pill sits under the haunt cards. Bots get the same rule (moved, not respawned). Checked in Play: back up in Space, 154 studs from the monster in the Long Gallery, camera in the backpack; a second catch ended it.
- Camera feel toned down (the user): no head bob, no sway, no speed wobble; one lean into a turn, at most 1.5 degrees, easing at 3/s. FOV and turn blur kept.
- Research (agents, 2026-11-30): haunt unlock → recommended "Statue Hand" (crawls out only in the dark, freezes in any light, photograph it frozen ≥18 studs from its den; slaps your camera for 15 s of battery if it reaches you in the dark), with "Crossfire" (two beams) for the last haunts. The bell alone doesn't fix "easy to find solo". The troll-the-friends / director idea: proven as videos (Lethal Company's ControlCompany mod), but Roblox Deathrun (371M visits) and RE Resistance exist; suggested as a "Curator" mode on the museum, possessing exhibits only near lit players.

### Research round 2 + review (2026-11-30)
- Walking wobble restored in FirstPerson/feel (the user kept it); bob and sway stay off, turn lean max 1.5 deg.
- Haunt skill check, recommended after a review agent checked two research reports: "STEADY, THEN SNAP". Light on, haunt in a centre circle 30% of screen width, a charge fills over 1.5 s (drains 2x outside). Full: the viewfinder flashes and one ring shrinks over 0.8 s; tap in the last 0.35 s. Hit = captured. Miss = a loud shutter shriek that pings the monster within 150 studs, and the charge resets. No relocation, no camera lock, no perfect tier. Precedent: Dead by Daylight / Flee the Facility skill checks (a fail alerts the killer).
- Secret saboteur / director idea: not now. The secrecy is spent after round one (ControlCompany only works unknown; DbD players spot bots); a director role is hard on phones; every Roblox asymmetric hit gives the killer a body. Resident Evil Resistance's main failure was a thin survivor side, plus host lag, loot boxes and population collapse (38% positive on Steam). Kept for later as one monster ability: "haunt" a door or statue within 30 studs of a LIT hunter, 0.75 s telegraph, 20 s cooldown.

## The reel and the hearts (2026-12-01)

- **Haunt capture is now a Fisch-style reel** (the user: "make it exactly like the fish one"), tuned with them in a demo. Frame a haunt through the viewfinder with the light on and a bar comes up at the bottom of the screen. Hold (left click, R1, the SNAP button, or anywhere on a phone) and your bar slides right; let go and it falls left. Keep the ghost inside the bar: the meter fills in 6.3 s, drains in 12.5 s, starting at 40%. Full: the photo takes itself and captures. Empty, or broken off (camera down, light off, walked out of reach): the haunt shrieks for everyone within 90 studs, and the monster gets a red "!" where you are if it's within 150 studs. Numbers: `Config.Haunts.reel`.
- The server only accepts a haunt capture after a reel it was told about, begun at least 3.2 s earlier (`HauntReel` remote, services/Night/photos). Checked in Play: refused at 1 s, accepted at 3.5 s.
- No Fisch "shake" phase (the user agreed: it's doing too much).
- **Hearts above the camera** replace the LAST LIFE pill: one per life (`Config.Lives`), a lost one goes dark; hidden while aiming and on the monster's screen (controllers/CameraScreen).
- Not yet checked: winning a reel by hand in Play, and the shriek sound's loudness (APM "Time To Fall Back", rbxassetid://9040287971).

### Fixes after the user's first try (2026-12-01)
- A full bar said it shrieked: after a win the viewfinder stayed up while the photo was taken, so a second reel started at once and was counted as broken off when it came down; it also reset the server's reel timer, so the capture was refused. Now a won haunt can't be reeled again for 4 s, and a reeled-in photo skips the flash cooldown. Checked in Play: full bar gives CAPTURED!, no shriek.
- PC: Space holds as well as left click, and doesn't jump while the bar is up (ContextActionService sink); hint reads HOLD LEFT CLICK OR SPACE.
- Hearts moved above the camera slot (TorchSlot), over the ON/OFF word.
- A flat camera's screen shows a blinking empty battery instead of LOW POWER text; the slot still says LOW.
- Camera screen feed: pictures are kept inside their own edges (they slid off and left the screen half empty, then snapped back), and the overlay is placed after the held camera each frame (it trailed behind). Not yet seen in Play: Studio's screenshot service stopped answering.

### Round 3 (2026-12-01)
- Shriek (APM choir stab) now plays FROM THE MONSTER, louder (volume 3, heard to 160). The monster also shrieks walking into a room where someone's light is on (at most every 12 s; services/Night monsterEnters).
- Lost reel near the monster (150 studs): you're outlined for the monster through walls for 4 s (`HeardUntil`), plus the "!" ping.
- Light off: you stay visible to the monster for 1 s (`Config.LightLinger`, controllers/Night/vision).
- Reel: ghost speed 0.29 -> 0.24; the ghost keeps right of 0.24 (with nothing held the bar rests at the left end, and an idle reel was WON in Play); the bar's icon is the haunt's own part (hand or skull); the view eases onto the haunt while reeling so the photo shows it.
- A haunt photo whose real picture fails falls back to the rendered room copy (the list card's way). A reeled photo doesn't wind the film.
- Capture news is one small line under the list, not a big card. Night 6 -> 7 minutes.
- Lives: hearts in a pill that says LIVES over the camera slot; the intro and the CAUGHT card say hearts are lives.
- Camera screen feed: still depends on CaptureService, which stalls in Studio (callback never fires; DevForum reports the same). The feed backs off 3 s after a failed picture. Needs checking in a live server.

### The scream (2026-12-01)
- SCREAM is the monster's ability on every night (`Night.AlwaysAbilities`; Q, D-pad left, a button on phones): every hunter's camera comes out and lights wherever they are, and can't be put away for 4 s (services/Torch `forceOut`, player attribute `ForcedOutUntil`; TorchSlot refuses). Not before 30 s into the night, then every 45 s. Hunters see "THE MONSTER SCREAMED: YOUR LIGHT IS ON!".
- Its sound is the FERAL CRY the user built by ear (client/controllers/Night/cry.luau, `Config.Abilities.Scream.layers`): APM choir shout pitched up + gritty, Pro Sound Effects creature whine and throaty growl-shriek, each started 1 s in, hallway echo + slapback, falling pitch; heard to 600 studs from the monster.
- Gone: the shriek on a lost reel (silent now: the ping and the 4 s outline stay) and the automatic shriek entering a lit room. The 1/2/3/5/6 audition keys are removed.
- Lives: big hearts top left under Roblox's buttons with LIVES small under them; a lost heart swells and goes dark.
- Test panel (T): MONSTER SCREAMS makes the (bot) monster scream now. Checked in Play: camera forced out and lit, three layers playing, put-away bounced back during the 4 s, free after.

### Monster sight, hands, new model (2026-12-01)
- During a scream's 4 s the monster sees every hunter's outline in every room (hunters with `ForcedOutUntil` and their light on; controllers/Night/vision). Hunters don't see the monster.
- Light off: the 1 s linger keeps you drawn for the monster but no longer outlined.
- Real arms in first person were tried and reverted: the real camera sits at the chest (the hold others see), far closer than the drawn copy, filled the bottom of the view and covered its screen; it also trailed a turn by a frame. The drawn copy stays; its plain sleeves (no layered clothing) are the open complaint.
- Next: a new, scarier monster modelled in Blender with SQUARE bone joints (the user: rounded joints read as phallic), and its scream animation authored on that model.

### Monster information + research (2026-12-02)
- Research (agents, DBD/Flee the Facility/Identity V/Friday the 13th/Forsaken): the monster sees every uncaptured haunt through walls (location, never progress); lit hunters outlined in its room or within 45 studs (`Night.SeeLitWithin`), never map-wide (the scream is the one map-wide look); a capture flashes the haunt's spot 2 s for the monster.
- Test bots now carry a light (`LightOn` model attribute + a head spotlight): on ~70% while walking, off while waiting; the scream forces it on. (Bots never lit was why the monster "never sees anyone" in solo tests.)
- The scream's sound rides the monster's body; a 40-stud red pulse swells out of it. The monster's view is brighter (exposure +0.9, ambient lifted), same grade.
- Not yet checked in Play: Studio restarted onto a new instance that hadn't synced from Rojo.
- PROPOSED film economy (research, awaiting the user's go): a photo costs 1 film, hold 1; film from fixed station spots (8 around corridors/hubs, haunts+2 lit each night, 30 s cooldown, marked on map + arrow when you have no film); 3 station kinds (darkroom hold 8 s with one timing tap; fuse box tap 3 switches in order; film winder hold 10 s, loud); 2 free film pickups a night; using a station lights you for the monster; a capture uses the film, a lost reel doesn't; film drops where you're caught.

### Decisions 2026-12-05 (release in ~12 days)
- FILM ECONOMY DROPPED (the user: "no need for that. Let's just keep the minigame and the camera").
- Alerts to the monster only for lost reels (no capture flash).
- Lit hunters: outlined only while their light is on (in the monster's room or within 45 studs).
- Monster count: top left for the monster, "N HUNTERS LEFT / N CAUGHT" (workspace HuntersLeft / HuntersCaught, published by services/Night; participants keep `outWhy`).
- Icons: the reel's ghost and the monster's haunt marks are renders of the real hand/skull meshes in ViewportFrames (no emojis).
- Monster jump and wall leaps stay on all fours: still "Crawling" and PlatformStanding, body lying belly-down along the flight, caught by grabFloor/grabInAir (checked in Play: 12-stud jump, crawl pose throughout, no stand-up). `leapUntil` was read as an undeclared global in grabInAir before (fixed).
- CAMERA SCREEN is now a live ViewportFrame copy (ui/SceneView.sync, all round you, 40 studs, nearest 250 parts, camera moved 10x a second): no screenshot lag. Cost uncertain: Studio's fps is throttled whenever it's not in front (15 vs 34 fps), so A/B numbers were noise; one clean foreground run at 20x a second read 37 -> 28 fps while turning. MUST be measured on the Redmi in a live server before release.

### Release checklist (target ~2026-12-17)
1. UI declutter pass with screenshots, both roles, PC and phone.
2. Phone performance in a live server (camera screen live view on/off).
3. New monster model (Blender, square joints) + scream animation.
4. Full playtest of a night with real players (lives, reel, scream, escape).

### PROPOSED SIMPLER FLOW (2026-12-05, three-agent review; awaiting the user's approval)
Hunter: "Survive till sunrise. Photograph your haunts to bring sunrise sooner." Monster: "Catch everyone before sunrise. You only see them while their light is on."
1. 5-12 players, 1 monster. 2. Night 5:00, each capture -15 s, never ends before 3:00. 3. Hunters alive at sunrise each win; no doors/escape. 4. One life; caught = spectate (new). 5. Kill cooldown 30, first kill after 20 s. 6. Light on: seen in the monster's room or within 45 studs; 1 s linger. 7. Light off: seen only within 10 studs. 8. Scream as now. 9. Last 45 s: hunters with 0 captures visible map-wide. 10. One personal haunt at a time, in a room the monster isn't in; the camera screen shows a still picture of it + the room name. 11. The beam reveals the haunt (no viewfinder needed to see it). 12. Reel as now; win = capture + new haunt; lose = monster sees you 4 s within 150 studs. 13. Monster sees haunt marks, never progress. 14. Camera = light + reel only.
Cut: polaroid list, live feed, doors/escape, lives/hearts, battery, monster-mark photo, photo cooldown, +30 s.
Reverses 2026-11-30 decisions (two lives; clock on the monster's side).
Evidence: timer-survival Roblox games (MM2 ~181K avg CCU, Forsaken ~1.1M peak) far outdraw objective-escape ones (Flee the Facility ~19K, Bite by Night collapsed); top games are 1 life, 1 killer, 9-13 players, 3-4 min rounds.

### THE SIMPLER FLOW, BUILT (2026-12-05; approved by the user, minus the last-45-s reveal)
The user dropped rule 9 (0-capture hunters visible map-wide at the end): the 10-stud dark reveal is enough, and it must be a sphere (through floors, ceilings, walls), not a line.
- Night 300 s; a capture takes 15 s off (`Haunts.captureSeconds`), never below 180 s (`Night.MinSeconds`). Sunrise: every hunter still in wins. Everyone caught: the monster wins. No doors/escape.
- One life (`Lives`, `RespawnDelay`, getAway, hearts gone). Kill cooldown 30.
- Battery gone everywhere (services/Torch drain/charge/flat, TorchSlot bar/percent/LOW, CameraScreen flat screen, Rounds' top-up).
- Personal haunts (services/Night/haunts rewritten): one per hunter (`Owner` = "p"..UserId or bot id), drawn in a room the monster isn't in, re-drawn elsewhere 2.5 s after a capture; dropped when the owner is out. Only the owner sees/captures theirs; the monster sees all marks.
- Camera screen = a still render of YOUR haunt where it is + the room's name (CameraScreen rewritten; `Haunts.mine`, `Haunts.mineChanged`, `Haunts.drawScene`). The polaroid list at the top and the doors banner are gone. SceneView.sync deleted.
- Your light reveals your haunt (looking within 30 degrees, in reach, line of sight) without the viewfinder; the reel still starts through the viewfinder.
- Photos: only the reeled-in haunt photo exists (services/Night/photos rewritten: no free photos, no cooldown, no monster mark, no film winding).
- Monster sight: lit = own room or 45 studs through walls; dark = 10-stud sphere (`Night.DarkSeen`, controllers/Night/vision); scream as before.
- Spectate (new controllers/Spectate + `Spectate` remote): caught players in the lobby watch someone still in the night (behind and above, ◀ ▶ or Q/E); the server sets their ReplicationFocus so the museum streams in.
- Role cards are one line each: "SURVIVE TILL SUNRISE" / "Catch everyone before sunrise...".
- Checked in Play: haunts one per hunter, camera screen shows LONG GALLERY picture, light reveal without viewfinder, capture -> night -15 s + new haunt in another room + screen updated, spectate follows the monster in the museum, dark sphere sees a bot 9 studs below the floor and not one 16 studs away.
- Left: UI declutter pass (e.g. the camera slot and minimap still show while spectating), new monster model + scream animation, phone FPS, real-player playtest.

### 2026-12-05 later
- Wall climbing is a TOGGLE (C / gamepad Y / a CLIMB button), off by default; switched off on a wall you drop to the floor on all fours (client abilities `climbOn`, `dropOffWall`).
- The monster's head, standing still, stares at whoever's camera is looking (crawlpose: speed < 1.5 -> LookAt the local camera).
- Switching to hunter mid-night (test panel) now gives you a haunt (`Haunts.give`); becoming the monster drops yours.
- Roman Baths: the water part sits ON the room floor (surface 3.6 up), so you stood buried in it ("I'm just sinking"). services/Museum adds an unseen WadeFloor 1.8 under every "_Water" part's surface: a step up, then knee deep (checked: walked in, stands on it).
- Research (agent, Steam horror games): top picks for fun per effort: (1) proximity heartbeat + camcorder static as the monster nears (DBD terror radius / Alien Isolation tracker), (2) all lights flicker ~1 s before the scream (Phasmophobia hunts). Lost reel already pings. Rejected: battery, radar, hiding spots. Suggested maybe replacing the haunt picture with a warmer/colder beep (kids don't know room names): not decided.

### THE CORE MODE (2026-12-05, the user): capture a team total, then escape
- Every hunter keeps a personal haunt shown on their camera (the user liked finding "CAFÉ" that way); anyone captures as many as they can (`p.captures`). The team needs `Haunts.needed(hunters)` = hunters + 2 (4..12) in total; then workspace `DoorsOpen`, the doors glow, everyone's camera shows "EXIT: FRONT DOORS", and walking into the doors (`escapeReach` 8) escapes you (out "escaped", spectate). Night 6:00; time out = the monster wins unless someone escaped; nobody left inside ends it at once.
- Big top HUD (controllers/RoundHud) in the style of the user's reference screenshot: "5:54" / "0/8 Haunts Captured" (gold "THE DOORS ARE OPEN! ESCAPE!" once open) / "6 Hunters Remaining" in red, big outlined text, no pill. The monster's top-left count went (the top shows hunters left to everyone).
- End screen: winner, reason, the monster's name, then each hunter's captures, most first, with ESCAPED.
- Checked in Play: HUD, camera CAFÉ picture, doors open -> walked out -> escaped -> spectating, end ranking.
- Later (the user): three lobby-voted modes (infection, survive, flee); this capture-then-escape mode is the core one.
- Research (Scooby-Doo style): top picks are a chase music sting when the monster has you in sight (fires often, tells kids "run") and a cartoon unmask of the monster on the end screen. Skip snacks, flash-stun, disguises.

## 2026-12-05 (later): the monster spin, hunters + 1, smaller text, the limb in pictures
- **Monster spin** (`client/controllers/Night/spin.luau`, server in `Night.run` after `Roles.draw`): everyone already in the museum is frozen (root anchored) while a horizontal strip of faces (headshots; bots show their initial) races under a gold marker for `Night.SpinSeconds` (4.5), ticks, and lands with a punch: "NAME IS THE MONSTER!" / "YOU ARE THE MONSTER!". Then the skeleton swap and the role card. Verified in Play.
- **Buy to be the monster next** (straight purchase, no percentage): later, not built.
- **Haunts needed** = hunters + 1 (3..12): 7 with 6 hunters. Verified.
- **Text smaller**: big top 36/22/18; role card 30/15; the news line at y 104. The big top hides until NightPhase is Night (not during the spin).
- **Limb in pictures**: `Haunts.drawScene` poses its copy of the limb itself (a just-handed-out haunt was still at the world's centre, so the camera's picture showed an empty room), palm to the lens, from at most 6 studs. The polaroid uses the real screenshot only when the limb is inside its middle square, else the drawn picture (`Haunts.at`). The limb in the camera picture: verified present; the palm-to-lens pose was not seen (Studio's MCP dropped).

## 2026-12-05 (later still): THE MONSTER IS AI; you know when it sees you; music
- **Direction change (the user):** the monster is the game's own AI, like the 99 Nights deer; everyone is a hunter (play alone or with friends: `Rounds.MinPlayers = 1`). The monster spin, the lobby killer chance, `Night/roles.luau` and the test panel's role and boost buttons are gone. The player-monster code (`client/controllers/Night/abilities.luau`, `vision.luau`, the KILL button in `hud.luau`, `server/services/Night/abilities.luau` except the scream) is now unused: next cleanup.
- **`server/services/Night/monster.luau`:** a skeleton (`Bodies.skeleton`, given an Animator so the limb IK works) in `workspace.NightMonster`, low (`Monster.hipHeight`) with "Crawling" + "CrawlFloor": `crawlpose` lays its torso on its belly by the Root motor and plants the limbs. It sees lit hunters within 45 (and 1 s after) or anyone within 10, chases from 0.85 to 1.08 of a hunter's speed over 7 s, searches the last sighting, investigates lost reels, screams every 45-75 s when idle, is stunned by a light aimed at its head within 22 studs (1.6 s, each 0.8x shorter, 6 s immune), and catches with `kill`. Verified in Play: crawls on all fours, screams, catches bots and me.
- **Doors on all 14 doorways** (leaves stretched to the doorway width). Verified built.
- **IT SEES YOU** (`client/controllers/Night/watched.luau`): a slit eye top centre that opens red when the monster sees you (player attribute `MonsterSees`, set by monster.luau), red throbbing edges, a heartbeat within 70 studs (faster nearer). Verified the eye opens.
- **Music** (`client/controllers/Music`): lobby "Spooky Nursery Rhyme, Horror Music Box", museum "Forgotten Crypt Ambient" (quiet), chase "Horror Chase" while it sees you (+3 s). Roblox-licensed Creator Store tracks; not listened to yet.
- **Louder camera:** shutter 4.5, take-out click 3.5.

## 2026-12-05 (latest): grab not death, walls, bigger, tested
- **Flashlight stun cut** (the user: the grab replaces it). **Skeleton 1.45x** (`Monster.size`; crawlpose scales its distances by the model's "PoseScale").
- **Spot pause** 1.1 s before a chase; chase 0.75 -> 1.05 of hunter speed over 9 s.
- **Grab** (`Monster.grab`, `controllers/Night/struggle`): pinned, view dragged to its skull, red screen, BREAK FREE! mash Space/A/tap/click; 12 presses, 4 s, drain 0.15/s, each escape x1.25. Free: monster stunned 2.5 s, no hunting for 6 s. Verified in Play: grab screen, break free ("broke free" logged), caught when not mashing.
- **Walls only** (`Monster.climb`, chance 0.5): climbs ~9 up, creeps along, clings 8-16 s silent, drops when a hunter is within 14 below. Verified: climb/cling/drop cycle, gecko pose on the wall, bigger body crawling on the floor. Studio switch: workspace "DevClimb".
- **Red edge** glows on the monster's side (top = ahead). Verified numerically. **Music**: the chase track is the museum music, quiet (0.24) and up to 0.6 while seen (+3 s). Verified volumes. No lobby music for now.
