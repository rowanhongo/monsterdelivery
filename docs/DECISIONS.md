# Decisions

Newest last. Each entry says what was decided and why. Record a decision when it is made,
not after.

## D1 — A new repo, not a conversion of Anime Nexus (2026-11-07)

Monster Delivery is its own repository. It does not fork or convert Anime Nexus Online.

**Why.** Anime Nexus is a 6v6 combat game. Almost all of its code is about characters,
abilities, VFX, mechs, maps and streaming, and none of that applies to an incubator and
delivery loop. Converting it would mean deleting most of a large codebase and keeping a
history and settings (streaming radii, lighting technology, terrain, place ids) that do not
fit. Instead, the general infrastructure was copied out and stripped of anything
Anime-specific:

| From Anime Nexus | To | Change |
|---|---|---|
| `rokit.toml`, `selene.toml`, `stylua.toml` | same | unchanged |
| `wally.toml` | same | renamed `rowanhongo/monster-delivery`; ProfileStore 1.0.3 kept |
| `shared/modules/core/Logger` | `shared/util/Logger` | dropped the `Config.isDevPlace` dependency (debug logs are Studio-only for now) |
| `shared/net/` | `shared/net/` | Logger path; added `Net.isInteger`; definitions emptied to the 4 remotes the copied infra needs plus a commented example |
| `shared/modules/Device` | `shared/util/Device` | unchanged |
| `shared/services/AudioBus` | `shared/util/AudioBus` | comments only |
| `server/services/Audio` | `server/services/Audio` | rewritten around a single `SoundCue` remote; Anime's version sent cues through its VFX pipeline |
| `server/services/ProfileService` | `server/services/Data` | kept the session lock, Reconcile, onLoaded and purchase-id parts; removed characters, locks, Aether and Fate; added `migrations.luau`; fresh `template.luau` |
| `server/services/ProfileReplicator` | `server/services/Data/replicator.luau` | explicit field list for this game's profile |
| `shared/services/ProfileMirror` | `client/state/ProfileMirror.luau` | trimmed to this game's fields. It is client-only, so it lives in the client tree |
| `server/services/PolicyCheck` | `server/services/Policy` | caches ArePaidRandomItemsRestricted, IsEligibleToPurchaseSubscription and IsPaidItemTradingAllowed instead of content sharing |
| `shared/services/InputService` | `client/controllers/Input` | removed the HUD state, ability, mech and key-override coupling; new action list |

**Left out:**

- `InputService/touch.luau` (1,875 lines). It is built around Anime's ability bar, mech
  controls, HUD layout and character theming. I wrote a small `Input/touch.luau` that builds
  one button per action instead.
- `HudState` and `Config`. Both are Anime-specific.

## D2 — One server Script, one client Script, RunContext scripts (2026-11-07)

`src/server/init.server.luau` becomes `ServerScriptService.Server` (RunContext Server).
`src/client/init.client.luau` becomes `ReplicatedStorage.Client` (RunContext Client), and
the loading screen in ReplicatedFirst is also RunContext Client. This works because
`default.project.json` sets `"emitLegacyScripts": false` (Rojo 7.4+). The built place
confirms it: Server has RunContext 1 (Server), and Client and LoadingScreen have
RunContext 2 (Client).

Each loader requires every ModuleScript in its folder. It runs `init()` on all of them
(wiring only, no yields) and then `start()` on each in its own thread. Modules in
`BOOT_ORDER` go first and the rest follow alphabetically. A RunContext Client Script runs
wherever the client can see it, so the client loader checks that it is a direct child of
ReplicatedStorage. `Packages` and `ServerPackages` are mapped with `optional` paths so the
build still works before `wally install`.

## D3 — Data loads players in start(), not init() (2026-11-07)

Every service registers its `Data.onLoaded` listener in its own `init()`. Data connects
`PlayerAdded` in `start()`, so all of those listeners exist before the first profile can
finish loading.

## D4 — Clock is the only time source (2026-11-07)

`shared/util/Clock` provides three things:

- `utcDay()`, which is `math.floor(t / 86400)`.
- `restockIndex()`, which is `math.floor(t / 300)`.
- Countdowns.

On the server it reads `os.time()`. On the client it reads `workspace:GetServerTimeNow()`,
so a countdown matches the server. A client's own clock never decides anything.

## D5 — Egg = island × rarity (2026-11-07)

An egg item is island × rarity, for example `town_rare`. It hatches a random species of
that rarity from that island's houses. With the house rarity spread (1–4 Common, 5–7 Rare,
8–10 Epic, 11–12 Legendary, 13 Mythic, 14 Cosmic, 15 Secret), each Mythic, Cosmic or Secret
egg of an island maps to exactly one species.

## D6 — Interpretations made while filling config (2026-11-07) — CONFIRM

1. **Job effects.** The spec gives two values per job, such as "+5% / +12%". I read them as
   job level 2 and level 3. Level 1 gives no passive and only enables the job's gear
   (`Jobs.EffectByLevel = {0, a, b}`).
2. **Crib slot 20 cost.** Exact ×2.5 steps from 200 give 186,264,514 Tips for slot 20, but
   the spec's summary says "170M". The config uses the exact curve, rounded down.
3. **Locker weights** (superseded by D7: the Locker is now a calendar). The spec fixes only Legendary 2%, Mythic 0.5%, Cosmic 0.1% and the
   patch 1%. The other 26 weights are placeholders that sum to 100% with those four.
4. **Gear effect sizes**, **Tips pack amounts**, the **TUNG bonus**, and the **Team and Big
   Delivery route lengths** are not in the spec. They are placeholders and marked as such in
   config.
5. **Secret route TUNG.** The spec says "always on Secret". This is set to 1 ambush.
6. **`;tiny` and `;giant`** change the body's size, and so its hitbox. They are treated as
   not cosmetic, which means they are off during runs.
7. **Big Delivery seed.** Big Delivery uses house 0, so its seed is `islandId*10000 + 9`.

## D7 — Open questions answered by the user (2026-11-07)

1. **The Egg Shop only sells eggs for unlocked islands.** The stock stays global, but the
   server refuses a purchase for an island the player has not unlocked, and the UI greys
   those eggs out.
2. **A restricted player's Mystery Parcel becomes Tips.** If the Locker's Mystery Parcel day
   comes up for a player restricted from paid random items, they get Tips instead.
   `LockerRewards.RestrictedParcelTips` is a placeholder of 2,500.
3. **Odds are shown wherever paid random items exist**, which means Mystery Parcels.
4. **The Shiny Legendary roll is Secret-only.** The 5% roll on a first S+ applies only to
   Secret routes, once per Secret route. Walking routes get no roll
   (`Grades.Rewards.FirstSecretSPlusShinyLegendaryChance`).
5. **The Locker is a 30-day calendar, not a weighted pick.** This replaces D6 item 3, so the
   Locker weights no longer exist.
   - Each new UTC login day unlocks the next calendar day, and that reward waits in the
     locker until collected.
   - A missed day pauses the calendar and never resets it. After Day 30 it loops to Day 1.
   - The big days are Day 7 Epic egg, Day 14 Legendary egg, Day 21 Mythic egg, and Day 30
     Cosmic egg plus the locker patch.
   - The other 26 days hold the rest of the old reward set, ordered small to big. Putting
     the patch on Day 30 freed one slot, which holds a second Tips 1,000 (Day 12).
   - Days Worked still counts every distinct UTC day.
   - The profile's `Locker` changed from `{ LastDay }` to
     `{ Unlocked, LastUnlockDay, Uncollected }`. I changed the template directly with no
     migration step, because no profile has been saved yet.

## Open questions

None open.

## D8 — Art direction "Plush Post" and the colour bible (2026-11-07)

Monsters are stitched plush toys in a toybox post-office world, lit by permanent golden hour. All UI is paper-and-stamp. Outlines and text use Ink Plum `#3B2A4A`; pure black and white are banned. Every colour comes from `src/shared/config/Palette.luau`; the full rules are in `docs/ART_DIRECTION.md`. The aim is an identity as strict as 99 Nights in the Forest (one shading rule, a small palette, readable silhouettes) while looking nothing like it: soft, warm and postal instead of dark survival.

## D9 — Monster style "Gumdrop plush" locked; Town 01 is the tutorial monster (2026-11-07)

The user approved the test render (`art/test/test_monster.png`). The rules are in
`docs/ART_DIRECTION.md` under "Monster style". The mint Town house 1 species, with a
horned giant parent, is the tutorial monster.

A first version drew squiggly ink lines where the eyes, blush and belly overlapped the
body. The fix is a two-piece build: a shell with the outline and a face piece without.

## D10 — Sweet Town, 39 species per island, rarity not tied to houses (2026-11-07)

The user decided:

- **Island themes.** Island 1 is Sweet Town (candy and dessert plushies). Islands 2 and 3
  are tentatively Jungle and Egypt; those themes will be decided later. Config ids stay
  `town`, `river` and `lava` until then.
- **Not gendered.** Monsters must not feel gendered: any kid can play.
- **Rarity is not tied to a house.** Houses are destinations only. Any baby from an island
  can be delivered to any of its 15 houses, so players don't have to grind houses in order,
  and the rarity of a run is a surprise. (This replaces "one species family per house".)
- **39 species per island**, three times the earlier counts for the lower rarities: 12
  Common, 9 Rare, 9 Epic, 6 Legendary, 1 Mythic, 1 Cosmic, 1 Secret.
- **Sweet Town names (final).**
  - Common: Minto, Puddin, Sprinkle, Gumdrop, Biscoo, Crumbs, Fudgy, Toffee, Pretzy, Nougat,
    Jammy, Sherbo.
  - Rare: Waffly, Jellybop, Mochi, Churro, Dunkle, Custy, Popkin, Cocoa, Crepey.
  - Epic: Cupcub, Marsh, Taffy, Tartle, Pavvy, Eclairo, Triffy, Parfy, Fizzle.
  - Legendary: Sundae, Macaroo, Tiramoo, Gelatoad, Sorbeast, Pralinx.
  - Mythic: Bonbon. Cosmic: Stardrop. Secret: Lollipoof.
- **Tutorial.** The first hatch is always Minto (the D9 test model), and the second egg the
  tutorial gives is a Rare.
- **Auras.** Mythic, Cosmic and Secret babies drop auras, to be ported from Anime Nexus later.
- **Species patches.** The first delivery of each species earns a patch shaped like that
  monster. Some special ones get extra-cool designs.
- **Interpretation:** the giant parent appears at whichever house the baby is delivered to.

## D11 — Parcel Plaza: one identical hub per island (2026-11-07)

Each island has its own Parcel Plaza. The plaza on the island you are working from is your
hub, and unlocking the next island moves you to that island's plaza. Every plaza has the
same layout on every island and in every server, so the shop, your locker and your station
are always in the same place.

The layout (approved; the Route Board sits beside the gate, not in front of it):

- **North:** a plain gate to the island's town (not ornate), with the Route Board beside it.
- **Centre:** one shop building. The Egg Shop faces north, the Gear Shop is on the west
  side and the Job Shop is on the east side.
- **East and west:** 12 stations in two arcs of six.
- **South:** the spawn, with the Locker wall to the west and the Team Mission pad to the east.
- **The Baby Book is a menu, not a place.** It opens from a HUD button anywhere, which freed
  its plaza spot for the Team Mission pad.
- **Greybox:** `tools/blender/plaza_greybox.py` (1 unit = 1 stud; plaza radius 120, about
  13 s across at walk speed 18). Renders: `art/test/plaza_top.png` and `art/test/plaza_eye.png`.

## D12 — Parcel Plaza revised: you spawn in your post (2026-11-07)

This replaces parts of D11.

- **You spawn in your own post.** Posts are open square plots, 26 × 26 studs: open toward the
  centre, with a low red postal kerb and teal corner posts. There is no wooden fence, so the
  plots don't copy grow-a-garden fences. Anyone can walk in and see your incubators, crib
  (nursery) and locker. Your Station Board stands at the entrance. The 12 posts sit in two arcs
  of six, at radius 114.
- **Your locker is in your post**, not on a shared wall.
- **The centre is three separate market stalls** (Egg north, Gear south-west, Job
  south-east), each a counter under an awning. It is no longer one building.
- **The south (the old spawn spot) holds the leaderboards:** Most Deliveries, Most Days
  Worked, Most S, Most S+ and Most Tips.
- **Team Missions:** a giant Team Egg on a pad, west of the gate, where everyone passes it.
- **The Route Board** stays beside the gate, on its east side.
- **Plaza radius is 150 studs** (about 17 s across at walk speed 18).
- **Greybox:** `tools/blender/plaza_greybox.py`. Renders: `art/test/plaza_top_v2.png` and
  `art/test/plaza_eye_v2.png`.

## D13 — Cloud Post HQ replaces the Parcel Plaza; the Drop; Special Instructions; procedural babies (2026-11-08)

The user rejected the ring-of-pens hub (D11 and D12): it is iteration on Grow a Garden and
Steal a Brainrot, not innovation.

**Hub: Cloud Post HQ.** A post-office tower floating above the clouds, with open floors,
balconies and cloud bridges. It must not copy Boss Baby (no suits, no business babies).

- **Your Cloud Pod is your home.** It is a floating nursery that docks to the tower, holding
  your incubators, crib and locker. It **grows as you buy incubators and crib slots**. It
  starts with simple customisation, with more added later so players want to show their pods
  off. Players visit each other's pods by cloud bridge.
- **Departments are on different floors:** Egg Hatchery, Gear Room, Job Board.
- **No elevator** (it would feel slow). A slide goes down and a pneumatic tube sucks you up;
  the tube may work in both directions. This is still to be tuned.
- **The Drop.** You start a delivery by jumping into a mail chute or onto a parachute and
  falling to the island. You come back on a fast stork ride.

**The islands below must not make the map huge.** Plan, held to a 40 fps floor on a
low-end phone:

- The island seen below the clouds is a cheap baked low-poly backdrop, not the playable map.
- The playable route lives in its own small zone. The cloud layer hides the swap during the
  Drop, and the stork ride hides it on the way back.
- Routes are just lanes, and only the current run's lanes are built.
- The world streams (StreamingEnabled).
- Performance budgets come before art: part count, no shadows on small props, and
  low-triangle meshes.

**Special Instructions are optional.** Each parcel carries a note driven by the baby's mood:
sleepy (3 jumps at most), hungry (grab 3 snacks), giggly (2 spring pads), scaredy (no hits),
curious (find the lost sock), show-off (wave at a neighbour).

- Completing one earns **Stars** (not just extra Tips).
- Stars buy **storks**, cosmetic rides for the return flight that players show off.
- The baby reacts at the door: a happy dance if it was done, a pout if not.

**Later: Air Race events.** Stork races in the sky, kart-racer style.

**Procedural babies** (a Fisch-style tip from the user). There is a kit of modular parts:
bodies, heads, ears, horns, tails, eyes, and patterns.

- Each of the 39 species per island is a fixed, recognisable combination from the kit, so
  the Baby Book still has 39 clear entries.
- Each hatch adds small seeded variation: size, colour shade, freckles or spots, and a rare
  accessory. Every Minto is a little different, but still clearly a Minto.

**Tone:** fun, competitive and relaxing, like Fisch.

## D14 — Rarity is per species; no per-hatch looks; Analytics is a core system; marketing plan (2026-11-08)

- **Rarity is per species.** Every species has one fixed rarity (Minto is always Common),
  the same as Adopt Me, Pet Simulator, Grow a Garden and Fisch. Variety comes from the
  Shiny and Golden variants.
- **No size or per-hatch look variation.** Babies are delivered, not kept, so variation would
  not matter. The modular part kit from D13 is now only a fast way to build the 39 species.
- **Analytics is a core system, built early.** It covers the funnel, D1 and D7 retention,
  session length, where players quit, and purchases.
- **The Drop, the stamp slam and the stork ride home must all be epic.** They are the
  clip moments.
- **Marketing plan:** `docs/MARKETING.md` (Hit Makers' five layers, including the Secret
  Monster Hunt).

## D15 — Cloud Post HQ details: carriers, landings, stork flight, hologram routes (2026-11-08)

- **12 Cloud Pods per server**, one per player.
- **Floors.** Floor 2 is the Egg Hatchery, level with the pods. A spiral slide goes down to
  Floor 1, the Mailroom.
- **The Route Board is a hologram table.** It shows a top-down view of the island, and you
  pick a house and route on it.
- **The Drop chute fires you out with the baby.** You see it launch.
- **Carriers.** The baby rides in a carrier (a basket, a backpack, and so on). Carriers are
  upgraded and swapped with Stars.
- **Runs feel alive.** Besides obstacles and TUNG, you pass other players who are
  delivering, and friendly NPC monsters greet you. *Implication:* route zones on an island
  are shared space where other runners are visible, likely without collision between them.
  This must stay inside the performance budget (D13).
- **Stork ride home.** The stork lands beside you and you mount it. Hold Jump (Space) or the
  mobile Fly button to fly. The ride is fast and must not take long.
- **Landing styles for the Drop.** Superhero, ballerina and more. Each is priced in Stars
  at its own cost. **Star packs** can be bought with Robux.
- **The suck-up tube.** Pick the destination floor at entry and go straight there, with no
  stops on the way.
- **Look.** The HQ is super cute, and each floor is unique without being over-designed.

## D16 — Cloud Post HQ layout rules (2026-11-08)

- **Slides.** There is one slide per floor pair (Roof→3, 3→2, 2→1), so you can stop at any
  floor. All three are on the east side, each its own loop. Pods keep out of the east sector.
- **The tube** is wide and glass and fits 6. Everyone inside picks a floor, and the tube
  drops each rider at their floor in order.
- **Floors** are glass-walled, so you can see storks flying outside. The roof has a cute
  railing.
- **No falling anywhere.** Bridges, pods and balconies have railings plus invisible walls.
  The only way off the HQ is the Drop chute.
- **Pods.** 12 Cloud Pods sit level with Floor 2, at most 1.5 studs higher, staggered near
  and far. Each is on a straight bridge 12 studs wide (four players) that meets a Floor 2
  doorway exactly.
- **Inside a pod,** from the entrance (which faces the tower): Station Board at the entrance,
  then the spawn pad, the crib on the left, the locker on the right, and the incubator arc at
  the back.
- **Floor layouts:**
  - **Floor 1:** hologram route table in the centre-south, Drop chute through the south
    doorway, Team Egg to the west, leaderboards to the north.
  - **Floor 2:** the Egg Shop is a ring counter around the tube, reachable from every
    bridge.
  - **Floor 3:** Job Board to the west, Gear Room to the north-east.
  - **Roof:** the stork pad.
- **Greybox:** `tools/blender/hq_greybox.py`.

## D17 — Art pipeline: finished pieces into Studio; riggable monsters; pod growth (2026-11-08)

- **Slides are tucked tight** against the tower. **Floor glass is one continuous wall** with
  no panel lines, with only the doorways cut out.
- **Studio gets finished pieces, not greyboxes** (the user's call). The HQ shell is
  finished in Blender first, without pods or furniture, then imported. Pods and furniture
  come after.
  - **Recommended, pending the user:** before the HQ art is finished, do one quick
    walk-test of the greybox in Studio. It is a throwaway import, never saved into the game,
    to check walk times, bridge length, tube and slide feel and phone fps with a real
    character. A distance that looks fine in Blender can feel long in play.
- **Monsters must be riggable.** Babies need simple idle and carried animations. Giant
  parents need a door-greeting animation, plus a body-type idle behind them: tentacles
  wriggle, a bat parent flies inside a cave house, and so on.
  - Build rule: each part of the Gumdrop plush kit is its own bone-friendly piece (body,
    head, ears, limbs, tail, tentacles, wings), so an R15-free custom rig can drive it with
    Roblox AnimationController and Bones. Parts are skinned to bones.
- **Pods grow in fixed tiers.** Each tier is a pre-built pod model:

  | Tier | Incubators | Crib slots | Pod radius |
  |---|---|---|---|
  | S | up to 2 | up to 6 | 16 |
  | M | up to 4 | up to 10 | 20 |
  | L | up to 6 | up to 15 | 24 |
  | XL | 7+ | 16+ | 28 |

  A pod grows outward, away from the tower, so its bridge entrance never moves. The pod
  slots are spaced to fit XL from the start, so nothing ever overlaps.

## D18 — Place published: servePlaceIds locked (2026-11-08)

The Monster Delivery place ID is **71845290407003**. `default.project.json` sets
`servePlaceIds` to it, so Rojo refuses to sync this project into any other place.

## D19 — Walk test 1 results: bigger floors and pods, slide moves inside, updraft tube (2026-11-08)

The user walked the parts-built greybox in Studio. The layout feel was good, but the pods were
squeezed.

- **Floors are 1.5× bigger:** radius 44 → 66.
- **Starter pods are 1.6× bigger:** 52 × 52 studs.
- **Pods grow outward only.** They get deeper, never wider (XL is 52 wide × 106 deep), so
  neighbours never get closer.
- **12 pods every 30° around the full circle.** The near edge is at radius 115, so bridges are
  about 49 studs long (about 3 s at walk speed 18).
- **The slides move inside the tower.** One helter-skelter spirals down the core around the
  tube, with a landing on every floor: step off or keep sliding. This freed the east side,
  which was the real cause of the squeeze.
- **Slides, not stairs.**
  - The updraft tube already goes up.
  - Stairs are slow and cause two-way jams.
  - Slides are hands-free on mobile and are clip moments.
  - The final slide must carry the player automatically (not a ramp to walk down), because
    steering a slide is fiddly on mobile.
- **The updraft tube:** you select your floor before entering, and you cannot step in until
  you have chosen. Then an updraft carries you up to that floor.
- **The walk test lives in Studio as `workspace.WalkTest_HQ`** (parts only, no upload). It is
  never saved into the game: delete it after testing and re-enable the original
  SpawnLocation.

## D20 — Walk test 2: pods must never touch; one slide per floor (2026-11-08)

- **Pods never touch.** Floors grow to radius 80, and pod near edges move to radius 140. The
  nearest corners of neighbouring starter pods are now 22 studs apart, and bridges are 60
  studs long (about 3.3 s at walk speed 18). An XL pod (52 × 106) still fits.
- **Each slide stops at its own floor.** It is not one continuous chute. Each slide is a half
  turn through the north half of the core's slide well. You enter at 5° on the upper floor and
  leave at 175° on the floor below, where it ends. To go further down, you walk round to that
  floor's own slide entrance. The south half of the core is solid floor.

## D21 — Greyboxes must feel like the final game; enclosed slides; working updraft (2026-11-08)

- **Standing rule: greyboxes are as close as possible to the final feel.** If a mechanic is
  part of the layout (the tube, the slides), the greybox makes it work, with a throwaway
  script in the test folder if needed. A hollow shaft that drops you through the building is
  not an acceptable greybox.
- **Updraft tube:**
  - A picker panel by the tube door offers every other floor (keys 1–4 on PC, a tap on mobile).
  - The doorway is blocked until you choose.
  - You are drawn in and lifted, then stepped out on your floor in about 1 s.
- **Enclosed slides** stop the jump-down shortcut.
  - Each floor's core is covered except one hatch, at 0–50°, which is that floor's own slide
    entrance. You reach it through a door in the slide channel's wall at 25°.
  - Each slide is a closed channel: the core wall outside, the tube glass inside, and the
    floor above as its ceiling.
  - It ends on the next floor down and exits through a door at 168°.
  - Slides carry you automatically.
  - Dropping into a hatch can only ever put you on that floor's slide.
- **Leaderboards are on every floor,** not only Floor 1.
- **Verified in Play:**
  - The updraft from Floor 2 to Floor 3 lands on Floor 3.
  - Dropping into Floor 3's hatch slides you to Floor 2's exit.

## D22 — Walk test 3: the tube is the main route; slides are a fun option; floor menu (2026-11-08)

- **The updraft tube is the main way between floors, in both directions.** The slides stay as
  a fun option going down.
- **No exit doors beside the slides.** A slide's mouth opens straight onto its floor, inside the
  core's open south half. The extra doorway beside it is closed. The entrance hatch stays,
  because it is how you get onto the slide.
- **The tube is sealed at the bottom** (Floor 1) as a safety net, even though nothing else
  should let you fall.
- **The floor selector is one prompt plus a menu.** Several prompts on one panel overlap and
  jumble on screen. Instead there is a single "Choose floor" prompt that opens a paper-style
  menu: four big buttons (one per floor, in that floor's colour, greyed "you are here" on the
  current floor) and an X. Walking away closes it. The big buttons work for touch.
- **Verified in Play:** the menu opens with 4 floor buttons, standing in the Floor 1 tube
  holds you, and the Floor 3 → Floor 2 slide lets you walk out onto Floor 2.

## D23 — Slide openings without door frames; floor menu with number keys and avatar headshot (2026-11-08)

- **No doors on the slides at all.** The core wall is simply open over each floor's slide
  hatch (0–50°, full height), and each slide mouth opens onto its floor below. There are no
  frames or lintels.
- **The floor menu shows its key in brackets,** for example `[2]  Floor 2  Hatchery`.
  - Keys 1–4 (or the numpad) pick a floor while the menu is open, and Esc closes it.
  - Mouse and tap still work.
- **"You are here" becomes the player's avatar headshot,** a round icon on the current floor's
  button (`Players:GetUserThumbnailAsync`, HeadShot).
- **Verified in Play:** the menu lists `[4] Roof … [1] Floor 1` and shows the headshot icon.

## D24 — Floor menu: the avatar sits beside the button, not on it (2026-11-08)

All floor buttons stay the same size (260 px), with their text in the same place. The panel
widens (300 → 350 px) to add a column on the right, and the avatar headshot sits there,
beside the current floor's button. A marker that sits on top of a button reads as part of it
and covers the label; beside it, it reads as "you are here" and keeps every tap target
identical.

Verified in Play: all four labels fit, and the icon starts 8 px right of the button, inside the
panel.

## D25 — Slides removed; the updraft tube is the only way between floors (2026-11-08)

This replaces the slide parts of D16 and D19–D23.

The user chose option 1. Reasons:

- The tube already works both ways, and players always take the fastest route.
- A slide needs a way in and a way out, so it can never be a clean full wall.
- The slide channel cluttered half of every floor's core.
- About 150 parts per hub for something players would mostly skip, against a 40 fps floor on
  phones.
- The Drop is already the game's thrill ride.

**What changed:**

- Each floor's core is a closed ring of floor around the glass tube, with no hatches,
  channels or doors.
- The Floor 2 egg counter is a full ring, open only at the tube door.

**Verified in Play:** standing where the hatches were holds you on Floors 2, 3 and the Roof,
and the updraft menu still opens.

## D26: Cloud Post HQ is a giant round crib that is still a building (2026-11-08)

- The HQ shell reads as a round crib from any island: cream slats all round each floor (glass
  behind them, so nobody falls), chunky top rails in each floor's colour, full-height corner posts
  with big butter ball finials on the roof, a teal-and-cream crib canopy on a pole rising out of
  the tube (star on top), and a teal crib base with kraft bun feet under the tower.
- Gender neutral: no pink anywhere on the HQ. Floor colours are Mailroom teal, Hatchery green
  (`#6CCB5F`), Jobs and Gear blue, Roof red.
- Inside: three-toed baby monster claw prints in Ink Plum lead from the core ring to where each
  floor's players go (Drop chute, pod bridges, Job Board, stork pad).
- No Baby Corp language (blocks, bottle tower, pacifier, rainbow arch).
- Built as a modular kit (`tools/blender/hq_kit.py`): every piece is one shared mesh; floor looks
  are one row in `THEMES`.

## D27: The HQ is an office in a cuckoo clock's silhouette (2026-11-08)

Supersedes the crib look in D26 (kept: no pink, gender neutral, claw-print paths, modular kit).

- The clock is only a shape and a vibe; inside it is an office. Outline: a house with a steep
  teal gable roof (red trim), a clock face on the front (decoration only, no gameplay), the
  cuckoo doors opening onto a balcony that is the stork pad, standing on a round carved shelf,
  with two chains, pinecone weights and a pendulum hanging below.
- Floor 2 keeps its walk-tested shape (round deck radius 80, tube, core ring, 12 bridges): it
  is the shelf, with the house (110 x 84) standing on it. Floor 3 is the house's upper storey,
  the Roof is the attic, and Floor 1 is a 96 x 76 box hanging under the shelf.
- The tube runs through the centre of every floor, sealed on Floor 1. The Drop is a hatch south
  of the tube on Floor 1; the chute leaves through the carved bottom beside the pendulum.
- Big real windows (15 x 17.5) in hollow walls. Painted wood (Kraft walls, new Walnut trim)
  is allowed on the HQ. Colours and the golden-hour sky are approved.
- Shell first: furniture, leaderboards, racks and counters come later.

## D28 — The core loop greyboxed end to end; the HQ sits 700 up (2026-11-08)

- **World height.** The HQ's pivot (its Blender origin) is at Y 500, so Floor 1 stands about
  700 studs up. The islands sit at Y 0, below the user's cloud sheets (about Y 320), so the
  Drop falls through the clouds. A sky-blue floor at Y -400 (5 x 5 tiles of 2048) means
  looking down shows sky, not a baseplate. The baseplate is parked in ServerStorage.
  Numbers: `config/WorldLayout`.
- **Clouds read the same from above and below.** The user's cloud Beams had
  LightInfluence 0.1 and showed the grey baseplate through them. They are now
  LightInfluence 0, a little LightEmission, cream white, over the sky floor.
- **The loop, as a first-time player plays it:**
  1. Spawn in your Cloud Pod.
  2. Walk the bridge to the Floor 2 egg counter; the first egg is free.
  3. Put it in your incubator and let it warm for 10 s.
  4. Press **E** to hatch: Minto, always, for the first hatch.
  5. Pick the baby up from the crib.
  6. Take the tube to Floor 1 and pick a house on the Route Board.
  7. On the Drop hatch, "Shout: Sweet Town!": a scripted fall to the island.
  8. Cross 15 lanes (safe lanes are the checkpoints; a car hit = 2 s dizzy and back to the
     last safe lane).
  9. Deliver at the door: grade = time / T, Tips = species Tips x grade.
  10. The stork flies you home to your pod.
  A guide banner and a line to the target lead every step (`config/IntroSteps`).
- **Greybox rules.** Parts only, but final bible colours (`util/Greybox`). Eggs and babies
  are spheres. Pods are part-built (52 x 52 deck, rim, bridge, incubator, crib, spawn pad,
  Station Board). State lives in `Session` for the visit only; the Data service takes it
  over when the loop is final.
- **One system per module.** The modules are Session, Carry, Station (pods), EggShop,
  Incubator, Crib, RouteZone (island and lanes), RouteRun (board, Drop, run, deliver,
  stork) and Sky on the server, plus Tutorial, Hud, RunHud and Stamp on the client.
- **Cars are data, driven on every client** from the shared server clock, so traffic agrees
  without server streaming. Car hits are reported by the client (greybox trust); AntiCheat
  checks them later.
- **Greybox shortcuts to replace.**
  - One fixed lane layout per island; the seeded generator replaces it.
  - Warm times are 10 s (tutorial) and 20 s (the rest).
  - The board lists 3 houses.
  - The Drop and the stork are tweens.
  - FallGuard skips runners, and RouteRun returns island fallers to the start lane.

## D29 — Routes are winding obby paths, one per house; hits stun with stars (2026-11-08)

- **Every house has its own route,** generated from its Walking A seed
  (`islandId*10000 + house*10 + 1`), so every level plays differently.
- **A route is a raised path over the island floor** that weaves left and right. It is made
  of safe pads (the checkpoints) and 7 sections. Each section is either:
  - a road group (1–3 lanes of traffic), or
  - an obby piece: gap hops, rising steps to a ledge, zig-zag beams, or pillar hops.
- **A car hit or a fall onto the island floor:**
  - stars spin round your head, and every client draws them (`Dizzy`);
  - you can't move for 2 s, but you are not frozen in the air;
  - then you land on the last pad before that obstacle.
- **Confetti** (client parts in the bible colours) bursts when an egg hatches and when a baby
  is delivered.
- **Tooling note:** never edit files under `src/` with `sed -i`. Its temp file crashes Rojo
  7.x mid-sync, and Studio silently keeps running old code.

## D30 — Obby reads like a Roblox obby; you only see your own route (2026-11-08)

- The first obby pass was not fun or intuitive (user playtest). The rules now:
  - **Every section runs dead straight.** The path only turns on the pads.
  - **One jump length everywhere:** a 4-stud gap, so you learn it once.
  - **Stairs go up and come back down.** There is no blind drop.
  - **Beams are 4 wide.**
  - **Bright goo** (Epic purple) lies under every jump section, so falling is obviously bad.
  - **Cream chevrons on every pad** point the way.
  - **A new Sweeper section:** a spinning bar on a big pad that you hop over.
  - **No section repeats** twice in a row.
- **Which route is mine:** each route lives in `Route_<house>`. During your run your client
  hides the other routes (look and collision), so only yours exists for you. They come back
  when you deliver.

## D31 — Routes are streets, not floating platforms (2026-11-08)

- **The look.** The user wants routes to feel like roads, rivers or lava rocks. Obby
  platforms become real things: dumpsters, bridges and so on, even in greybox. A route is
  now a ground-level street that bends at the sidewalk pads.
- **Hazards span 100 studs** so they cannot be walked round. Hedges line the path between
  them.
- **Sweet Town's sections:**
  - **Road:** cars.
  - **Logs:** a river crossed on drifting logs. The client carries you with the log.
  - **Bridge:** a narrow plank bridge over a river.
  - **Dumpsters:** a flooded street crossed on dumpster lids, with 4-stud gaps.
  - **Hurdles:** low fences across the street to jump.
  - **Spring:** a pad that bounces you over a wall.
- **The fall hazard is the water.** So is stepping off the street onto the grass, which sits
  2 lower. Either one means stars, then back to the sidewalk before that section.
- **Other islands** get their own hazard sets later: River with more logs, Lava with lava
  rocks.

## D32 — Walk speed +15%, egg prompt clears (2026-11-09)
- Playtest with a friend: base loop felt great. Base WalkSpeed is now 18.4 (Roblox default 16 + 15%), applied by Session on every spawn from Tuning.Movement.
- The "Again" banner ("Buy another egg") now moves on once you buy: from Again any step is accepted, so buying sets PlaceEgg.
- Open question: replace eggs (feel gimmicky) — brainstorm in progress, not decided.

## D33 — Cocoons replace eggs; guide ends; speed 21 (2026-11-09)
- Eggs felt gimmicky. Babies come from **cocoons** whose pattern matches the monster inside (so you can read what you will get). Cloud bubbles with a silhouette were the other option; cocoons chosen. Greybox: patterned capsule in place of the egg ball; same incubator timing.
- Floating guide (banner + beam) is removed for good once the player buys their next item after the first delivery (Session.IntroDone, IntroStep 0).
- Base WalkSpeed 21 (18.4 still felt slow in the friend playtest).
- Built (greybox): util/Cocoon makes a capsule; shell = rarity colour, pattern colour + kind (stripes/spots/rings) from the species id; the crib baby uses the same pattern colour. Each counter stand holds one species' cocoon, so the species is fixed at purchase (Session.Eggs now holds species). Free first cocoon is still Minto. Service/remote names still say Egg; rename when the real art lands.

## D34 — Cocoon naming everywhere; pod signs; owner icon (2026-11-09)
- Every internal Egg name is now Cocoon (CocoonShop, LostCocoon, config/Cocoons, remotes, profile keys like LostCocoonsFound, step ids GetCocoon/PlaceCocoon). No saved data exists yet, so no migration.
- Station Board faced into the pod; now faces out toward the bridge.
- Each claimed pod shows its owner's avatar headshot floating 26 studs above the spawn pad (BillboardGui, world-sized), so you can spot your pod from the HQ.

## Rejected (from the planning chat, added 2026-11-09)

Do not reintroduce any of these:

- stamina or sprint
- auto-run or runner lanes (Subway Surfers style)
- trading
- a promotion ladder
- weather in v1
- non-baby parcel deliveries
- streets that lock houses
- Clear Road (it removed everything)
- Auto-Burp
- a second premium currency
- selling rebirths
- ads
- pets (patches instead)
- vehicles at launch
- a company-name-change reveal
- TUNG actually taking the baby
- a "knock for your delivery" gag
- 10-minute runs
- Mythic or Cosmic Robux prices below 999 / 1,499

## D35: the HQ is the Aviary; first spawn in the core; pods and bridges get a parts pass (2026-11-09)

- **The name.** The office/HQ is now called **the Aviary**. We finish the Aviary, including its pods, before moving on to the rest of the build plan.
- **The first spawn.** Your first spawn in a visit is on Floor 2's blue core ring, facing the Cocoon Counter. The old walk from your pod to the counter was too long. Later spawns, and the stork, still put you at your pod. The tutorial text says your face floats above your pod.
- **Pods stay built from parts.** A single mesh couldn't be lengthened outward, and the pods have to grow outward later. The new pods have:
  - a balustrade round the deck: kickboard, posts with ball finials, spindles and a walnut handrail
  - corner towers with ball caps
  - an entrance arch whose beam carries the Station Board
  - rugs that sit on top of the deck
  - their own accent colour from a fixed list (teal, butter, blue, green, orange, purple), going round the ring (no pink)
- **The bridges** are made of alternating kraft and cream planks, with balustrades, lanterns at both ends, walnut stringers and ribs underneath.
- **The bridge flicker fix.** The bridge's top now sits 0.3 above both floors and overlaps each end by 2.5 studs. Its top never shares a plane with either floor, and there's no gap at the curved shelf edge.

## D36 (2026-11-09): Vibrant, not circus; sky floor follows you; the stork

- Colour target: close to the saturation of popular Roblox tycoons, one step under. Saturation 0.22 -> 0.32.
- Too many ball finials read as circus. Fence posts get flat walnut caps; tower tops are flat caps in the pod accent; arch balls removed. Each pod's accent shows only on its arch, tower tops, rug centre and lantern caps.
- Sky floor moved to the client (controllers/SkyFloor) and re-centres under the camera, so its edge is never in view.
- Stork (planned, not built): our own original delivery stork, not based on any existing character. No bow tie; suspenders and a mail-carrier look. Each player's stork lives on a perch in their pod where others can see it, and it can be customised (watches, clothes, shoes, hats, bags). A few NPC storks fly circuits around the Aviary. To be modelled in Blender as a detailed rigged mesh after the design is agreed.

## D37 (2026-11-09): Pods closer, old lighting back, the stork base

- Bridge lantern posts removed. Bridges 10% shorter (pod near edge 140 -> 134); pods still do not touch.
- Saturation back to 0.22 (the 0.32 look was too bright). Sky floor 11 x 11 tiles, built at load, so it is always wider than the cloud cover.
- The vertical lift in the HQ is called the Tube.
- Stork: one rigged BASE stork (walk + fly) used for every bird; the flying Aviary storks are the base. The boss stork (runs Monster Delivery) is the base plus accessories: a wacky multi-colour postal cap, suspenders, a mailbag, a pocket watch on a chain. Wacky, fun personality. Player storks = base + their own accessories.

## D38 (2026-11-09): Boss stork look; flyers are the stripped base

- Boss stork outfit: blue denim overalls (bib with pocket, puffy shorts with butter cuffs), cap in Aviary colours (teal crown, cream band, walnut brim, butter badge and pom), kraft mailbag, gold pocket watch on a link chain into the bib pocket.
- The flying Aviary storks are the same base stork with no accessories (no separate model).
- The rig's neck (2 bones) + head bend far enough that a flying stork, body level, looks straight ahead.
- Files: art/stork.blend (editable), art/stork/StorkBase.fbx (base, 14k tris), art/stork/StorkBoss.fbx (base + skinned accessory kit, 12k tris). The user uploads them; no animations yet.

## D39 (2026-11-09): Boss stork face; flying pose; size

- Boss stork: a twirly handlebar moustache about 4x normal size, and a red scar with stitches under his LEFT eye.
- Flying pose: the whole model is tilted level by code; bones then curve the neck and head so the beak points ahead, and the legs trail straight back.
- Size: the boss is 9 studs tall (a player is about 5). Exported at x1.27 so that 1 Blender unit = 1 stud. In game the model is still set to 9 studs with Model:ScaleTo after import, so import units can never make it the wrong size.

## D40 (2026-11-09): Stork animations

- Animations are made in Blender and exported as FBX (one file per clip): Walk (32 frames), Idle (90), Fly (30), at 30 fps.
- Walk and Idle: wings folded down at the sides; the walk has a head bob and a waddle. Fly: the Root bone levels the body (the animation itself tilts him, no code tilt needed), the hand bones roll 90 deg so the feather fans lie flat, the wings flap, the legs trail back and the tail lies flat.
- Every stork asset is also copied to Desktop/Roblox Assets/Stork so the user can find it.

## D41 (2026-11-09): Sky looking down; stork preview

- Looking down from the Aviary showed grey: the skybox's bottom face is grey cloud. Sky now sets SkyboxDn = SkyboxUp, and the sky floor follows the camera every frame (7 x 7 tiles) so it never pops.
- Imported storks + animations live in the place at ReplicatedStorage.StorkAssets (StorkBoss, StorkBase, Anims/Idle, Walk, Fly).
- Dev preview (Studio only, controllers/StorkPreview): both storks on Floor 2 beside the first spawn; keys 1 idle, 2 walk, 3 fly in place. Unpublished KeyframeSequences registered with KeyframeSequenceProvider loaded but never played (weight 0), so the preview samples the keys itself and sets Bone.Transform. Delete the preview once the storks are wired for real with published animation ids.

## D42 (2026-11-09): Boss office, intro, flying storks, stork colours

- Stork colours: the meshes are exported split by material (Base_Feather, Base_Leg, Kit_Denim, ...) and coloured by name from Palette.Stork, so no texture upload is needed. The user re-imports StorkBase.fbx and StorkBoss.fbx.
- util/StorkRig: one client module that clones, colours, stands up, places and animates a stork (samples the KeyframeSequences itself). The Studio-only StorkPreview is deleted.
- Boss office: services/BossDesk puts the user's "Old Fashioned Desk" on Floor 2 at (0, -30), just ahead of the first spawn (0, -24); the boss stands behind it at (0, -34.5).
- Intro (controllers/BossStork): on the tutorial's first step he waits in front of the desk, says "Oh good, another one is here!" then "Welcome to Monster Delivery Inc! I'm the Boss, as you can tell by my stylish moustache.", then walks round behind the desk. The tutorial banner waits for that (local attribute BossIntroDone) and now carries a round portrait of him.
- Sky storks (controllers/SkyStorks): 4 base storks circle 135-175 studs out, heights spread Floor 1 to above the roof. Every 2-6 min one lands on the roof deck (the top floor; read as the "upper basement" the user named), rides the tube to a random floor, wanders, rides back up and flies off. All client-side.

## D43 (2026-11-09): Jacked boss, flex idle, the Boss's sister
- The boss stork is redesigned as a jacked "chad" (collection StorkChad, rig ChadRig, art/stork.blend):
  - pec slab, thick neck, delt/bicep/forearm arms;
  - torn denim overalls with one strap snapped and a thigh hole;
  - mailbag strap across the chest, big gold pocket watch and chain;
  - cap, moustache and scar are kept; the hands are the standard black feather wingtips.
- The boss gets his own idle, Chad_FlexIdle: a 90-frame double-bicep flex loop. Walk and Fly are shared with all storks.
- New character: the Boss's sister (collection StorkSis, rig SisRig). In the lore she is the stork chad's sister.
  - She is built on the base stork, in a serious black business suit:
    - satin lapels, white shirt and collar, crimson tie;
    - silver buttons, white cuffs, wide-leg trousers, glossy black platform boots with silver buckles;
    - pinstripes on the blazer and trousers (art/stork/SisPinstripe.png, wrapped so the stripes run vertically).
  - Her look is whimsical goth:
    - choppy pigtails split-dyed black and deep violet (no pink);
    - heavy smoky lids and cat-eye lashes;
    - spiked choker with a cross, cross earrings, and skeletal-hand hairpins gripping the pigtails.
  - She uses the shared stork rig and clips.

## D44: Boss flexes, statues at the chute, the family photo

- **Boss:** he idles while standing, and flexes once about 5 s after he starts standing, then every 12-30 s at random.
  - His walk behind the desk follows a smooth curve round the desk's left end and turns gradually.
  - He greets you at (0, -26), in front of the desk's front edge (-28.35) instead of inside it; his wingtips stay at least 1.1 studs off the desk throughout (measured in Play).
- **Statues:** the boss and his sister stand in stone against Floor 1's back wall, across the room from the chute (`HqLayout.STATUES`), facing into the room. They lean forward like the live storks.
  - Each is a still, posed, one-colour copy of the imported model (`StorkRig.statue`): the boss mid-flex, the sister at idle.
  - They stand on 6x6x3 plinths with riveted bronze name plates in a serif face: "MONSTER INC" and "BABY INC".
- **Photo:** a framed photo of both their heads stands on the boss's desk, facing the new hire.
  - It is rendered in Blender (`art/stork/BossPhoto.png`). The user uploads it, and its id goes in `BossDesk`'s `PHOTO`.
- **Storks in general:**
  - The walk clip is played in reverse with the knee bend flipped, so the planted foot pushes back and the knees bend forward.
  - Every stork leans 8° forward about its feet.
  - Upper floors place things on the core ring surface, 0.45 above the tile top.
- **Sky storks:** 7 circle the HQ instead of 4. A visiting stork rides the tube as a player does: it stops at the doorway, drifts in, rides at 45 studs/s, and drifts out at the other floor's doorway.
- **Pods:** the entrance arch is 3 studs taller, and the name board has a walnut frame, a butter trim and butter-outlined lettering.

## D45 — Tutorial removed; the boss greets you from behind his desk (2026-11-10)
The guided intro (IntroSteps, the Tutorial banner/line, Session steps) is deleted pending a
rework built around the storyline. You spawn at HqLayout.FIRST_SPAWN, a few studs in front of
the boss's desk, facing it; he stays behind the desk and greets you in speech bubbles on every
spawn. The free first cocoon and the tutorial's Rare-second / Minto-first rules are kept.

## D46 — Rebirth grows the pod and reskins it (2026-11-10)
Each rebirth makes your pod bigger and gives it a new look, so progress shows in the world,
not only in a stat. Sizes and looks per rebirth tier are still to be designed.

## D47 — More sky storks, sky-blue haze, wind wisps (2026-11-10)
Storks: the main ring stays (7, Floor 1 to roof, the only ones that visit); 3 circle below the
HQ, 2 circle high near the portal, and 3 cross the sky in straight lines under the portal at
different heights so looking up one is usually crossing it. The client SkyFloor (D36/D41) is
removed: the Atmosphere is tuned sky blue instead, so the distance below reads as sky.
WindWisps: a pool of 7 Trail ribbons flown around the camera along the breeze, curling into a
loop (the DevForum wind-lines recipe).

## D48 — Pods all alike, incubator/crib cut for now, haze fixed (2026-11-10)
- Every pod uses the same accent (Butter yellow arch pillars, tower tops); only rebirth changes
  your own pod's look (D46). The HQ's pale-blue floor ring (mesh HQ_#BFEFFF_1.0) is recoloured
  Butter in code by Station, so it survives Play stops.
- The incubator, crib and the pod floor circles are removed for now (the new Crank hook replaces
  them). Their invisible anchor parts stay so services still load; both prompts are disabled.
- Haze: Sky_Atmosphere is the only Atmosphere (Sky removes any other; a grey one had been left in
  Lighting) and is sky blue with heavy Haze, so it meets the skybox with no seam.

## D49 — Route abilities (design, not built) (2026-11-10)
Each route offers one ability for the run, so new players get no choice to fatigue them: e.g.
route 1 gives Time Stop, route 2 gives an Extra Life. Later, Jobs unlock bringing any owned
ability to any route. Having two abilities on one run costs 15 Robux. (Considered instead: pick
1 of 3 abilities at spawn, with the rest unlocked by jobs and gear; rejected as a choice load on
brand-new players.)

## D50 — Crank Crate replaces cocoons (greybox) (2026-11-10)

How you get a baby. At your pod, Whistle (prompt): a stork drops a crate. Hold WIND (E / button) to
crank its handle: the meter climbs through rarity bands (Common, Rare 0.30, Epic 0.55,
Legendary 0.75, Mythic 0.92). Press POP (F / button) to open it and get a baby of the band you
reached. Every crate has a hidden burst point; wind past it and the crate bursts by itself and
gives a Common. The crate creaks and shudders as you near the burst point, with some fake
creaks, so the tell is honest but not exact (push-your-luck with a hidden threshold, the
Balloon Analogue Risk Task shape). The first 0.30 never bursts. The baby goes to the crib and
the loop from the crib on is unchanged. Numbers are in config/Crate (survival curve, wind
speed, 6 s cooldown, free in greybox). Shiny/Golden still roll on opening.
Removed: Cocoon Counter, Incubator, Hatch stub, util/Cocoon, Carry.holdCocoon. The saved
profile's cocoon/incubator fields and the cocoon/incubator products remain until the economy
pass.
Open: what a whistle costs (free + cooldown, Tips, or crate tiers), crate upgrades (steady
hands = later burst, Robux brace = survive one burst), the stork model and drop, sounds, and
the guide to your pod.

## D51 — Crank Crate v2: tap pace, timer, rotating crates, stork, red zone (2026-11-10)

Replaces D50's hold-to-wind meter and hidden burst point. Stand in your pod's red zone and
whistle; pick one of three crates; a stork flies it in from the portal's side at a stork's normal
pace (about 3 s, only you see the stork), lets go, and flies back. Then TAP to wind (C on PC, a
TAP button on touch). A timer (12 s, starts on the first tap) and a luck bar float above the crate.
Tap steadily (above 3 taps/s) and luck rises; slow down and it drains back toward Common; tap
faster than 4.5/s and the crate strains, with cracks spreading and the crate shuddering; full
strain bursts it for a Common. Ease off and the strain settles. POP (F) any time, or it opens
by itself when the timer ends. Luck tilts the roll toward the crate's rarer babies.
No rarity is shown before opening (no glow, no bands), so nobody knows a crate's best baby.
Three crates are on offer per 15-minute UTC window, the same in every server; each has 3
Commons plus a hidden mix up to a rolled top rarity (Rare 40%, Epic 35%, Legendary 20%,
Mythic 5%). Lucky boosts (later) slot into config/Crate. Pods get a simple crib (walnut, cream
mattress, butter rails). The boss's smoke ring bobs gently.

## D52 — Crank Crate v3: one crate, banded bar, 6 s, portal stork; boss holds the flex (2026-11-11)

No crate choice: a whistle brings the current crate (one per 15-minute UTC window, same in every
server). Every crate holds every rarity (3 Common, 2 Rare, 2 Epic, 1 Legendary, 1 Mythic);
the window changes WHICH babies are in it. Above the crate: a 6 s timer and a bar in rarity
bands with a marker, and the band's name, so you always know what you'd get; popping gives a
baby of the marker's band (a burst still gives a Common). The crate lands 8 studs in front of
you, handle facing you. The stork comes out of the sky portal on an arc that bottoms out just
above the drop point (3.5 s, fast out of the portal and slowing into the drop), lets go, does a
barrel roll and climbs back into the portal (2.6 s); only the owner sees it. The boss stork
holds the Flex clip as his default (replaces D44's now-and-then flex); his smoke ring is
tighter (width 0.62, depth 0.58) and bobs less (1.5% of his height).

## D53 — Crate timer 8 s, visible strain, wispy clouds (2026-11-11)

Crate timer 6 s -> 8 s. The burst risk was always there but hard to see, so the board above the
crate now has a red strain bar under the rarity bands, the band label turns to
"TOO FAST! CRACKING" while straining, and the board shudders with the strain like the crate.
Sky: Terrain Clouds (Cover 0.62, Density 0.35, white) give wispy light clouds overhead so the
sky beyond the Aviary is not empty; set by the Sky service.

## D54 — Send unwanted babies to Baby Inc; harsher crate tuning (2026-11-11)

Click a baby in your crib (or use the crib prompt for the first one) and choose: DELIVER (pick it
up as before) or SEND TO BABY INC, where you PAY double that baby's delivery Tips to have your
sister's company take it off your hands. At most 4 sends per 15-minute UTC window per player.
The panel shows the cost, what a delivery would pay, and sends left.
Crate tuning: strain builds faster (StrainGain 0.3 -> 0.55) and the marker drains faster when
you slow down or stop (LuckDrain 0.1 -> 0.18).

## D55 — First Baby Inc sends free; crate twice as harsh again (2026-11-11)

A new player's first 4 sends to Baby Inc cost nothing (still count toward the 4 per 15 minutes).
Greybox: counted per visit in the Crib service until the Data service saves it. Crate: the
marker drains twice as fast again (LuckDrain 0.36) and strain fills twice as fast again
(StrainGain 1.1).

## D56 — Free sends saved; crate meters glide (2026-11-11)

Free Baby Inc sends used are saved in the profile (BabyIncFreeUsed), so the 4 free sends are
once per player, not per visit. Crate: the tap pace is now a smoothed rate (each tap adds
1/TapSmoothing, decaying continuously, TapSmoothing 0.5 s) instead of a count over the last
second, so the marker and strain move without steps; the client also eases both bars toward
the server values every frame. The marker rises as fast as it drains (LuckGain = LuckDrain =
0.36) and strain eases off at half the old speed (StrainEase 0.1).

## D57 — Crate tuned for challenge: wide Common band, lasting cracks (2026-11-11)

Bands: Common 0-60%, Rare 60-80%, Epic 80-90%, Legendary 90-97%, Mythic 97-100%. Strain still
rises fast (1.1 per tap/s over Safe) but easing off never takes it below half its peak, and it
eases slowly (0.08/s): cracks stay. Sweet spot narrowed: the marker climbs only above 3.5 taps/s
(LuckGain 0.1) and the crate strains above 5 taps/s; drain stays 0.36. Picked by simulating
3,000 crates per pace with a realistic drifting tap rate: ~4/s -> 87% Common; ~4.5/s -> Common
37, Rare 31, Epic 11, Legendary 5, Mythic 2, burst 14%; ~4.8/s -> Mythic 8% but burst 34%.
Popping early at a good band is the safe play.

## D58 — Faster cracking; Legendary 5%, Mythic 1% of the bar (2026-11-11)

Strain climbs ~3x faster (StrainGain 3). Bands: Common 0-60, Rare 60-82, Epic 82-94, Legendary
94-99, Mythic 99-100. To keep the crate fair with the faster cracking, the safe pace rose to 5.3
taps/s, the marker climbs at 0.11 per tap/s over 3.5, and the climb slows near the top
(x (1 - 0.35 x marker)). Simulated (3,000 crates per pace, drifting tap rate): ~4.5/s -> Common
33, Rare 41, Epic 10, Legendary 1, Mythic 1, burst 13%; ~4.8/s -> Common 12, Rare 29, Epic 18,
Legendary 4, Mythic 4, burst 32%.

## D59 — Easier to leave Common: cracks at 6 taps/s, slower drain (2026-11-11)

Playtest: too hard to get past Common. The crate now strains only above 6 taps/s, and the
marker falls back at half the speed (LuckDrain 0.18). To keep the top bands rare with the
wider safe zone, the marker climbs faster (LuckGain 0.145) but slows harder near the top
(LuckTaper 0.85). Simulated: ~4.5/s -> Common 32, Rare 56, Epic 11, no bursts; ~5/s -> Rare 36,
Epic 46, Legendary 8, Mythic 1, burst 6%; ~5.3/s -> Legendary 22, Mythic 6, burst 16%.

## D60 — Crate cracks at 5.5 taps/s (2026-11-11)

Playtest: the top bands were too easy at 6. The crate now strains above 5.5 taps/s; nothing
else changed.

## D61 — Burst keeps your band; no POP; wider Rare and Epic (2026-11-11)

A burst no longer forces a Common: it opens the crate early and gives the band the marker was
in (a burst still costs you the rest of the timer, so pushing too hard stops your climb). The
POP button, F key and CratePop remote are removed: the timer was never long enough to use them,
so the crate opens when the timer ends or when it bursts. Bands: Common 0-55, Rare 55-75,
Epic 75-90, Legendary 90-99, Mythic 99-100.

## D62 — Legendary 90-97, Mythic 97-100; thin bands drawn wider (2026-11-11)

Bands: Legendary 90-97, Mythic 97-100. The bar draws no band thinner than 7% of its width
(others shrink to fit) and maps the marker band by band, so Mythic is easy to see while the
rules still use the real widths.
Odds (Roblox paid random items policy): crates got free by playing need no odds shown, but once
a Robux lucky potion (or Tips bought with Robux) can change crate odds, the outcomes and odds
must be shown before the purchase and update live while a boost is active; regions where
PolicyService says paid random items are restricted must be blocked from those purchases.

## D63 — Rates panel on every crate; paid random items rule (BIG NOTE) (2026-11-11)

From the whistle until the crate opens, a cream rates card (right side) shows the crate's name
and lid colour, and one row per rarity (Mythic at top): the rarity pill in its colour and the
babies of that rarity inside the crate as "1 in N each" (no percentages, by choice). Footer:
"Your band on the bar = your rarity". Shown on EVERY crate, free ones included.

STANDING RULE (user, BIG NOTE): never risk the game being taken down over Roblox's paid random
items policy. Before ANY Robux luck item (lucky potions), Robux-bought Tips spent on random
things, or anything that changes crate odds ships: (1) explain it before purchase, (2) update
the rates panel live with the player's true boosted odds while active, (3) gate every paid
random path server-side on Policy.arePaidRandomItemsRestricted(player), which fails CLOSED
(unknown = restricted); never trust the client. Re-read
https://create.roblox.com/docs/production/monetization/paid-random-items before shipping.

## D64 — Painted clouds above; rates only near your crate (2026-11-11)

The Roblox Terrain clouds (D53) looked unlike ours: removed. The Sky service now copies the
painted beam clouds below the Aviary (workspace.clouds, y 223) to y 1150, above the sky portal,
so the sky matches above and below. The crate rates card shows only while you are within 22
studs of your crate (not during the stork flight).

## D65 — HOME button, clouds clear of the portal, tap bar only near the crate (2026-11-11)

A sign-style top bar (Grow a Garden's SEEDS / GARDEN / SELL shape, our colours): HOME warps you
to your pod's entrance (GoHome; server-side, 2 s cooldown, not during a route run). Short single
words so Roblox's auto-translation keeps them readable. The mission-room button joins this row
once its room is chosen. The painted clouds above moved from y 1150 to y 1700 so they never
cover the portal. The tap bar above the crate shows only within 22 studs, like the rates card.

Design notes recorded, not built:
- Server luck boost copied from Throw Food for Animals: server-wide, 15 minutes, 2x / 4x / 8x
  / 16x for 19 / 39 / 79 / 159 Robux; also buyable with Tips at a steep price. No pity meter.
  It is a paid random item: before it ships, the D63 standing rule applies in full (explain
  before purchase, show boosted odds live, block restricted regions server-side).
- Gifting babies to friends: yes, like Grow a Garden. Policy: players in regions where paid
  random items are restricted must not trade or receive babies that came from paid luck.

## D66 — Jack-in-the-box crate, per-crate odds, top row, employee ID card, clear UI (2026-11-11)

- Jack-in-the-box: the crate swells up to 22% bigger as luck climbs while you crank; when it
  opens, everyone nearby sees the baby spring out of the lid on a coil (CratePopped).
- Each crate rolls its own band widths (seeded by the window, so every server and the client
  agree): Rare 14-24%, Epic 8-16%, Legendary 4-10%, Mythic 2-9%; Common takes the rest and never
  drops below 45% (the others shrink to fit). The bar and rates card redraw for each crate.
- Top row, small and centred so it clears Roblox's buttons, with a UIScale for phones: HOME
  (pod) | NEXT CRATE countdown | DEPLOY (warps in front of the Route Board on Floor 1).
- Employee ID card ("MONSTER DELIVERY · EMPLOYEE", headshot, name, Stars, Tips) replaces the
  Tips pill: bottom-left on PC, top-left on touch screens (the thumbstick owns bottom-left).
- Once you start tapping a crate, the top row, ID card and rates card hide; only the crate's own
  bar stays. They come back when it opens.

## D67 — Payouts cut to the economy plan (2026-11-11)

Adopted docs/ECONOMY.md's payouts. Every species' Tips is scaled per rarity, on all three
islands: Common ×0.92 (~90), Rare ×0.385 (~300), Epic ×0.2 (~1,200), Legendary ×0.124
(~5,500), Mythic, Cosmic and Secret ×0.1 (30k, 150k, 500k). config/Rarities TipsMin/TipsMax
are scaled to match. Target as modelled: a skilled free player earns ~1.4M in 5 hours and a
whale (2x Tips pass, Delivery Club, luck) ~4.7M. Islands stay near-equal side-grades as
already built; the x4-per-island option was rejected (30,000x whale/casual gap by 6 months
in the model).

## D68 — Phone layout pass, FPS/ping readout, wider clouds (2026-11-11)
- Top row reads HOME / CRATE RESTOCK / DEPLOY plus a testing FPS + ping tag; it centres in the free space beside Roblox's buttons (GuiService.TopbarInset) and scales to fit.
- No permanent touch buttons (Burp, gear 1/2, E removed from touch; keyboard keeps them). Phones only get context buttons when usable: the crate TAP button (now a centred 104 px circle) and Roblox prompts.
- ID card on phones: 0.72 scale, left edge at middle height.
- The painted cloud sheets (below and the copy above) are stretched 2x wider from their centre (Sky, CLOUDS_SPREAD).

## D69 — Basket restock shop replaces the Crank Crate (2026-11-11)
- Research: reports/Crate restock shop design.md (notes in research_notes/). The user picked: fixed price + fixed odds per tier, random stock; two clock-synced shelves (Quick 5 min, Big 30 min); per-player stock; no pity; no Robux-only anything.
- Players see BASKETS with a blanket, never crates ("a crate feels like gambling"); code keeps the Crate names.
- Tiers (config/Crate): Starter 160 / Common 480 / Uncommon 1.2k / Rare 2.5k (75% stocked) on Quick; Epic 5k x2 / Legendary 9k (60%) on Big. Price = 40% of expected delivery Tips at B grade (tools/econ_shop.py). Odds shown as % summing to 100 before buying; a LUCKY tier (15% per Quick restock) sells at the next tier's odds and shows them.
- Payouts doubled again (species + Rarities) so stock-capped earnings hit ~1.6M skilled / 5 h.
- Flow: BASKET RESTOCK ticket opens the shop -> buy -> stork flies it to your pod, levelling up mid-flight (Rare second stork, Epic balloons, Legendary golden stork + crown, Mythic rainbow trail; never the Boss Stork) -> basket lands and wiggles -> "Pull the blanket" -> baby springs out (jack-in-the-box) -> crib. Mythic is shouted to the server.
- Policy: server refuses baskets while Policy.arePaidRandomItemsRestricted (fails closed); the shop shows N/A.
- Removed: winding, bands, strain, tap button, rates billboard, red zone, whistle prompt.
- Known gap: stock is kept in memory, so leaving and rejoining refills it. Dev: player:SetAttribute("DevTips", n) in Studio grants Tips.

## D70 — Two storks on every basket, rarity reveal after landing, phone-first shop (2026-11-11)
- Every basket is flown in by TWO storks carrying it between them (buying is not the main game, so no flight level-ups). The blanket is cream in the air.
- After landing, the server cycles the blanket through the rarity colours, slowing like a prize wheel, and stops on the baby's rarity; confetti; then the basket wiggles and "Pull the blanket" appears.
- Shop rebuilt for phones: fixed text sizes (no UIScale shrink), panel fits the screen, tabs EVERY 5 MIN / SPECIAL with countdowns, scrolling cards with coloured odds chips (%), BUY/SAVING/SOLD OUT button, tap outside to close.

## D71 — Players are storks (greybox flight test) (2026-11-11)
- Direction (user): players are storks. Flying is ONLY for fetching babies' baskets in the portal (monster world); delivering to the monster house in the human world stays on foot, obby style. The Boss hands out a quota (Lethal Company style), e.g. 4 described babies. Portal-run ideas: research_notes/Stork player research/portal_run_design.md (not decided).
- Test build (controllers/StorkPlayer): your avatar is hidden on your own screen and a StorkBase rig plays Idle/Walk/Fly in its place. Fly = Q / FLY button / R1: lift off, hover in place; stick moves you, accelerating (28 studs/s^2) to 3x walk speed (63); let go to brake to a hover; camera pitch climbs/dives while moving. Fly again to land. Camera: third person, min zoom 18, offset up 3, to frame the taller bird.
- Burp moved from Q to F.
- Not yet: other players still see your avatar (needs a server-side morph).

## D72 — Everyone is a stork, normal camera, walk x2, bigger wing swing (2026-11-11)
- Every client draws EVERY player as a StorkBase rig (avatars hidden locally), so testers see each other as storks. Flying is mirrored by the server to the player's "Flying" attribute (StorkFly remote, services/Stork) so others see the Fly clip.
- Camera back to Roblox's default (D71's zoom/offset removed).
- Walk speed 21 -> 42 (Tuning). Flight cap stays 63 (what was tested). Route times shrink with faster walking; earnings are capped by basket stock, so no payout change.
- Walk clip wing rotations x2.2 (StorkRig WALK_WING_SWING).

## D73 — Stork players scrapped; busy aviary of NPC storks (2026-11-11)
- Players stay as their avatars (user: "people being the storks is a bad idea"). Removed StorkPlayer, services/Stork, the StorkFly remote and the Fly action; Burp is back on Q. Walk speed stays 42 (D72) unless the user says otherwise.
- controllers/AviaryStorks: 7 client-drawn worker storks walk the HQ's 4 floors (spots found by raycasting each floor), visit the Boss's desk to "talk", and ride the tube between floors.
- Baskets still read as gambling to the user; a non-random way to get babies is being pitched (D74 pending).

## D74 — Baby Workshop replaces baskets and the crib; Server Request event (2026-11-11)
- Research: research_notes/Baby workshop loop review/ (rubric: clarity, mastery, choice, social, variety, pacing, attachment, Roblox fit, kid-safe ethics; scored 1-10).
- Babies are BUILT, never rolled (user: baskets still felt like gambling). Solo, always on: your pod's BABY WORKSHOP bench holds a family's request; "Build a baby" pops a Workshop room up over the bench (client only, Purble Place Comfy Cakes style): the baby rides a conveyor under four machines, BODY / EYES & NOSE / COLOUR / ACCESSORY, the bottom panel shows the current machine's options and picking one stamps the press down. DONE -> 1..3 stars (never a fail) -> the baby goes straight into your arms (carried model of the look) -> deliver as before. Pay = species Tips x 1 / 1.25 / 1.5 by stars.
- Requests: Exact 50% (all rows), Partial 30% (two rows, rest free), Theme 20% ("a sleepy baby"; fitting rows score, never below 2 stars). Greybox rarity: Exact brings a Rare species, others Common (the collection book replaces this).
- Server Request every 10 min on the shared clock (top bar ticket counts down; tap to JOIN): Join 20s -> Build 60s in the same room -> Vote 20s (hearts, not your own) with the monster parents' match stars weighted 50% (alone below 4 players, so it works solo) -> Race 90s: everyone delivers their OWN baby to the same house, racers don't collide, finishing in time = sticker + 50% bonus; the winner's baby wears a crown -> Results: winner gets the "Star Builder" title. Studio: workspace:SetAttribute("RequestNow", true).
- Removed: the basket restock shop (Crate service/controllers, CrateShop, CrateLineup, config/Crate), the crib (Crib service, CribChoice, crib geometry). The profile's Crib field and the ExtraCrib product are left untouched (save data / monetization; decide later).
- Not yet: ghost racers for quiet servers, saved stickers/titles, collection book with named unlocks, thank-you gifts (offline Tips), public bases visitable from any server (snapshot copy, hearts, likes board).

## D75 — Stork drop, Server Delivery name, stars on the card, tutorial (2026-11-11)

- **Stork drop.** DONE at the workshop no longer puts the baby in your arms. The stars pop up first ("The storks are bringing your baby!"). Two storks then fly the baby in from outside the ring, slung between them, lower it over your pod and let go; it drops the last few studs with a puff (client `StorkDrop`, everyone sees it within 400 studs). The server sets the real baby down at the same moment (`workspace.DroppedBabies/<UserId>`). The owner sees a bouncing "YOUR BABY!" tag, and walking within 14 studs shows **DELIVER IT!**: that picks it up (`WorkshopPickup`, checked within 24 studs) and goes to the Route Board (`GoDeploy`). You can't build again while a baby waits. Remotes: `StorkDrop`, `BabyLanded`, `WorkshopPickup`.
- **Stars on the ID card.** Workshop stars (1–3 per build, and per Server Delivery entry) add to the player's `Stars` attribute (Session.addStars). Not saved yet, like Tips.
- **"Server Request" is now "Server Delivery"** on screen (ticket, banner, toasts). The code names stay.
- **Top bar centred on the screen.** HOME / ticket / DELIVER are centred on the viewport; only narrow screens shrink and nudge right of Roblox's buttons. The FPS tag sits outside the row.
- **Studio practice round.** In Studio the first Server Delivery starts 40 s after Play, and the vote adds three "Practice" builders so a solo test sees a full vote (they can't win, race or take hearts). The ticket reads `workspace.NextServerDelivery`.
- **Aviary storks walk round the tube** (a corner beside the tube for any leg passing within tube radius + 4).
- **More storks in the far sky:** two more rings (6 at 280–420 studs, 7 at 520–800 studs, varied heights).
- **Tutorial** (client `Tutorial`): the Boss's floating head (portrait at the left edge, 112 px, FredokaOne 21 px bubble, SKIP) and a trail of 9 chevrons on the ground from your feet to the goal, with a wave running along it. Steps: to your pod (out along its bridge, round the tube) → build a baby → walk to the dropped baby, DELIVER IT → pick a house → shout at the hatch → deliver at the door → "Now go explore the Aviary!". Arrows aim at the nearest ProximityPrompt by ActionText. Runs every join until saving lands.

## D76 — Fixed guide arrows, Boss explains the ticket, stork LOD (2026-11-11)

- **Guide arrows are laid once and stay put.** The trail is placed along the whole way (an arrow every 6 studs, up to 60), grounded once, and never slides with the player. Arrows you've passed vanish; a soft shine runs along the rest toward the goal (colour only, no movement). It is laid again only when the goal moves more than 6 studs or you wander more than 20 studs off it. New chevron: two 45° arms meeting at a diamond tip, with a plum rim.
- **The Boss steps aside in the workshop room**, and the guide arrows clear while it's open (`Workshop.isOpen()`).
- **The Server Delivery ticket, first tap while it counts down:** the Boss explains it ("when the timer hits zero... tap JOIN, build, vote, race"), once per visit (`Tutorial.tip`). During the join window the tap joins, as before.
- **Stork animation level of detail.** Every bone write re-skins the mesh, and ~36 storks did it every frame. Now storks within 120 studs pose every frame, up to 300 every 3rd frame, further every 6th, and behind the camera every 12th. Their clocks still run, so the motion stays in time.
- **Frame skips measured in Studio:** irregular 50–270 ms client stalls, not periodic, not on the server, with steady memory and instance count. That points at Play-in-Studio (server, client and editor in one process) rather than the game. To be checked in the real Roblox player.

## D77 — First order is exact, wind and storks past the pods, upright babies (2026-11-11)

- **The first order of a visit is always Exact** (every row spelled out), so the tutorial's baby teaches matching. Partial and Theme orders come after the first build (`Config.request(rng, force)`, forced while the player's Stars are 0).
- **Wind past the pods:** WindWisps adds a far band (240–520 studs out, at eye level from a pod) with ribbons 3× wider and longer-lived, so they read at a distance. 26 wisps alive (was 10).
- **Storks past the pods:** a ring of 8 at 230–360 studs out, at pod eye level.
- **Babies stay upright.** The Tall body is a cylinder turned on its side, and PivotTo used the body's turn, so dropped (and carried) Tall babies lay down. BabyLook now sets the body's PivotOffset so the model's pivot is upright at the body's centre.

## D78 — Plan: runs, medals, base, HQ floors, inventory (2026-11-18)

- **Order boards (built):** a personal board per island, 6 orders each, all boards renew every 5 min. Levels from XP (150 + 150 x L) unlock islands (Ocean 5, Lava 12). Stars no longer gate anything.
- **Order card shows gems, not stars.** Gems are visible so the choice means something; stars (2-4) are a surprise revealed after the baby is made. New batches arrive face down; one tap flips them all.
- **Gems follow difficulty, not a rarity label:** more tubes used = more gems. Rarity stays for collectibles (babies, vehicles).
- **Star display:** show exactly the stars earned (2, 3 or 4 filled), never a 3-bar with blanks.
- **Countdown run:** clock counts down; time and gem pickups on the course; at 0 the package is late (still deliverable, much lower reward); ticking speeds up the last 10 s. Medals Gold / Silver / Bronze / Delivered, worded about the run ("Super speedy delivery!"), never the player. "So close" popup when within 10 s of gold.
- **Padlock:** each of the 3 taps shakes harder; the 3rd explodes in a poof.
- **Pod contents:** order chute, Baby Workshop with 6 tubes always present (an order lights 3-6, unused stay dark), vehicle pad (floating hologram, equipped vehicle hovers and turns slowly; colour later), display cases around the pod edge (Netafish-style, mixed sizes) for souvenirs from deliveries.
- **Base upgrades from the pod itself** (a button/sign there, not an HQ floor): 6 cases to start, +2 per upgrade, max 14 (4 upgrades); each step grows the pod one fixed size.
- **HQ floors:** 1 Mailroom (Drop, route table, leaderboards, daily gift); 2 Hatchery (spawn, boss, main gem shop in the ring counter); 3 Star Shop + Garage (vehicles, pad colour); 4 Rebirth Station.
- **Inventory** (like Jungle Juice's): auras, skins, trails, etc. Sources mixed: gems, stars, rebirth-only.
- **Music** volume 0.25 -> 0.15.
- **Order of work:** countdown run + medals + padlock + vehicle pad + star display -> pod layout (cases, 6-tube bench) -> model pod pieces -> souvenirs -> shops/inventory/rebirth -> other islands -> babies last (~100 first batch).
- **Base upgrade animation:** the pod puffs up, pops a couple of times ("boop boop"), then grows to the new size.
- **Shops are office-desk stalls** with a stork clerk and stock on display, spread around the HQ floors (no ring counter). The old Floor 2 egg counter goes.

## D79 — Playtest fixes to D78 (2026-11-18)

- **Vehicle pad = the Jungle Juice pad**, square, not glowing or round. The skateboard floats and turns over it.
- **Pod layout:** orders chute in the front-right corner by the entrance, Baby Workshop in the front-left corner by the entrance, vehicle pad in a back corner, souvenir stands in an L round the other back corner (more as the base grows).
- **Souvenir stands have no glass:** open stands (or small floating clouds) that hold the item.
- **Stars are given when the baby is made**, and show on the HUD at once (not after delivery). XP still comes on delivery.
- **No "YOUR BABY! DELIVER IT" prompt** at the dropped baby: an arrow points at the DELIVER button instead.
- **Result card breaks down the gems:** base (order), medal multiplier, picked up, total.
- **The delivery countdown needs its own timer** (not the NEW ORDERS ticket). Noted; to build.
- **Orders arrive face down;** opening the board after a new batch flips them over.
- A strong glow over the whole map was reported: check Bloom / Neon.

## D80 — Route Board becomes the island map; deliveries go deeper (2026-11-20)

- **Route Board opens an island map** (like PvZ2's world maps): an angled, top-down "hologram" of the island with a chain of numbered stops. Each stop is one delivery. The map is a presentation, not the real run route.
- **Zoomed out, islands are stylised floating-island renders**, not plain cards.
- **Stops are unlocked with gems at the Route Board**, in order. Stars are not used (they come from babies). Later stops cost more.
- **12 stops per island** (16 houses is too many for kids). Run length by band, varied within each band: stops 1-4 short, 5-9 medium, 10-12 long and stricter (tighter gold time).
- **The stork drops you where you left off.** A barrier marks the end of your last stop; on the drop for a newly unlocked stop the stork smashes that barrier, then the run starts.
- **100% of stops unlocks the next island.** "Island X% done" lives on the map, not the HUD.
- **Rebirth rewards:** to be designed by the user later.

## D81 — One progression loop; cocoon-era systems cut (2026-11-21)
- **The loop is docs/PROGRESSION_LOOP.md.** Workshop -> stars; run -> gems and ? boxes (kept only if you deliver); Unboxer at home; gems buy stops (rising prices); stars buy box slots and rebirths.
- **Rebirth costs stars** (20, 30, 45, 70), resets gems only, and raises the box-slot cap (1 -> 3 -> 5 -> 7 -> 10). Rebirth 1 opens pod level 2 and vehicles. Never sold for Robux; star packs are the paid shortcut.
- **Money is direct sales only** (limited skins, passes, packs, boosts). Boxes, opens and luck are never sold.
- **Cut:** Souvenirs (and the Displays stands, CloudBob), Cocoons, Upgrades (incubators, crib), Jobs, Gear, Islands.luau, LostCocoon, Island/Job/Gear stub services, the Jobs controller, the cocoon-era products, boosts, patches and locker rewards (locker days now pay gems). Saved profiles drop those fields (migration v2).
- **Still to rewire:** the Order Board's islands are gated by XP level (Orders config + Progress.Level/Xp). D80 says stops are the only gate; that change comes with the second island.
