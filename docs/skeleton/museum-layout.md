# The Bone Museum: layout plan v4 (2026-11-24)

Status: **v4 is built as the greybox** (`services/Museum` from `config/MuseumLayout`, ~300 x 215 studs) and walk-tested on every route, upstairs included (2026-11-24). Build order stays: greybox walls and floors, then lights, then exhibits and job stations.

- v1 was a 3 x 3 grid of rooms sharing doorways. The user rejected the grid: it should play like an Among Us map, with places to lurk and winding routes.
- v2 joined every room by a hallway (11 of them). The user said that was too many: **just a few, really well placed corridors** (2026-11-24).
- v3: rooms of different sizes, most joined by a doorway in a shared wall, plus **three corridors**, each with a job to do. Built and walk-tested at MM2 size.
- v4: the user walked v3: "a good start but is lacking elevation and the apprehensiveness of tight spaces", with MM2 maps as the reference: routes on several levels, one or two sub-rooms, and spaces that feel eerie even though the setting isn't creepy.

## v4: height and tight spaces (built 2026-11-24)

What the MM2 reference shots show, and what v4 takes from each:
- **Floors stacked and overlapping**, not one flat slab → an upper level over part of the museum.
- **Ramps and stairs as routes**, not decoration → every level change is part of a loop, so a chase can go up and come down somewhere else.
- **Roofed rooms with different ceiling heights** → v3 has no ceilings at all; v4 roofs everything, so tall halls and low corridors feel different.
- **Places you look down from, and places you can't see into** → balconies over the big rooms; low, dark sub-rooms.

Skeleton height for scale: 7.8 studs.

**Headroom rule (the user, 2026-11-24: "too many places I can jump and hit my head", then "on top of the pirate ship I still hit my head"):** measured in Play, a jump puts the skeleton's head **~21.5 studs** above what it stands on (JumpPower 63; an earlier 16-stud figure was measured wrongly). So every ceiling, doorway and balcony underside is at least **24 studs** above the floor below it (`MuseumLayout.Clearance`; the builder warns about any space that breaks it). Re-checked by jumping in 11 places: highest head 21.7, lowest overhead 24.

**No white floors (the user, 2026-11-24: "no white floors in any rooms, my feet disappear"):** the bones are ivory, so every floor, platform and stair is clearly darker. The lighting renders surfaces about twice as bright as their colour, so a walkable colour may have at most **0.3 luminance** (`MuseumLayout.MaxFloorLuminance`; the builder warns about any that's brighter). Light colours stay on walls and props.

**Width rule (the user, 2026-11-24: "wide enough to fit 2.5 people"):** a skeleton is 4.2 studs wide with its arms, so every corridor, doorway and stair is at least **12 studs** clear. The Tomb Tunnel is 12 wide, with its legs spread further apart so it still zigzags. The Long Gallery is 16, with its pillars against the walls, and the Storeroom moved 2 studs east to make room.

| Space | Floor | Ceiling | What changes |
|---|---|---|---|
| Dino Hall | 0 | 50 | Double height. A **balcony at +25** runs along the north, west and east walls. A staircase in each south corner climbs to it with a turn: the bottom flight runs along the south wall toward the corner, a landing in the corner (+12.5), then the top flight along the side wall up to the balcony. From the balcony, high doorways lead onto the pyramid (west) and the Space deck (east). |
| Egypt | 0 | 50 | A **stepped pyramid** you can climb to a top platform at +25, joined to the balcony through the high doorway. |
| Space | 0 | 50 | An **observatory deck at +25** joined to the balcony. Its staircase turns in the north-east corner: down along the north wall to a landing, then down along the east wall into the room. |
| Pirate Ship | 0 | 30 | Simplified (the user: "remember still Roblox"): one **raised deck at +6** and one gangplank. The Bone Cannon sits on the deck. |
| Ocean Hall | -4 | 30 | A **sunken pit** under the whale, ramps down from both doors. Stretched south to share a wall and a door with the Pirate Ship, since the Dock Walk is gone. |
| Spa | 0 | 24 | The hot tub is sunk 3 studs into the floor. |
| **The Sauna** (sub-room) | 0 | 24 | A small steam room in the Spa's corner, one door. Steam will hide who is inside. |
| Café, Storeroom | 0 | 24 | |
| Foyer | 0 | 26 | Holds the **mirror** (below). |
| Tomb Tunnel | 0 | 24 | 12 studs wide, a dim zigzag with a blind corner at each turn. |
| Long Gallery | 0 | 24 | Roofed, and bent once before the Foyer. |

**Stairs (the user, 2026-11-24):** stairs stay against the walls where they were, but like real stairs they **turn**: two flights and a landing in the corner, so you never walk into a wall at the top or bottom ("a real staircase has a turn", "I shouldn't bump into a wall"). Turning them out into the middle of the room was tried and rejected. They show solid steps (1.2-stud rises) down to the floor, but you walk on an invisible ramp under them, so a run up them is smooth.

**First person (the user, 2026-11-24):** the game is played in first person. Looking down you see your own ribs, arms, hips and feet; only the skull is hidden on your own screen. Everyone else sees you as normal. (`controllers/FirstPerson`; the eye point is pulled back whenever a wall is between it and the skull, so you can never see through a wall.)
- **Arm motion:** the run animation swung the arms through the view. Following accessibility guidance (Xbox Accessibility Guideline 117 counts repetitive side-to-side or bobbing motion as a motion-sickness risk), there is **no camera bob**, and on your own screen the arm swing is damped (shoulders 40%, elbows 60%) and smoothed. A bony hand comes into view now and then instead of flapping across it. Others and the mirror see the full swing.
- **Sleeves end partway down the forearm** (shorter forearm cages in `services/Outfit`), so when an arm does swing into view you see the hand and fingers, not a sleeve.

**The Foyer mirror:** a gold-framed mirror in the Foyer's south wall, west of the front doors. In it you see your whole skeleton, your hat and 3D clothes, and the room behind you (`controllers/Mirror`, each screen draws its own).
- How Roblox mirror games do it (DevForum research, 2026-11-24): either a **ViewportFrame** camera feed on the mirror, or a **clone of the character behind the glass**. 3D clothing never shows in a ViewportFrame: the engine wraps it only on real characters in the world, with no API to do it by hand.
- So the reflection is a **full clone** of each nearby skeleton (joints, Humanoid, cages, clothes) behind the glass. Each frame its root is the real root reflected through the glass, and each joint copies the pose of the joint on the other side of the body, turned mirror-wise. A copy made of loose parts showed the jacket unwrapped; the full clone wraps it.
- Like every Roblox mirror, asymmetric mesh details (a pocket, writing) don't flip.

**Players' own clothes (the user, 2026-11-24: "funny if the skeletons wore the shirts, jackets and hats of players ... but only those", and "make it work for all characters"):** `services/Outfit` dresses every skeleton on spawn in its player's own **hats** and **3D (layered) shirts, t-shirts, sweaters and jackets**, and nothing else. It works for any avatar, by the same rules Roblox uses for every body:
- 3D clothing fits any avatar because each body part carries an invisible cage (`WrapTarget`) and the garment its own (`WrapLayer`); Roblox stretches one onto the other (Creator Docs, layered clothing and character appearance). The skeleton gets a stock body's caged parts as invisible copies, scaled to its height, lined up joint to joint with its bones, with thinner arm cages so sleeves hang slim. Then every player's top wraps round the bones, hands out of the cuffs.
- Hats sit on the skull the way they sit on a stock head, in proportion to the skull's shape.
- **Classic 2D shirts can't be worn**: they are a picture painted onto a body's UV template, which bones don't have (the docs note many custom avatars don't support them either).
- Checked in Play on the user's avatar (cowboy hat + hooded jacket) and on three other accounts' hats (builderman, Shedletsky, Roblox).

The new loop this makes:
- **The high loop:** Dino Hall floor → stair → balcony → Egypt's pyramid or the Space deck → down → back through a ground door.

Removed by the user (2026-11-24): **the Bone Vault** basement crawl, **the Dock Walk** and **the Ship's Hold**. The Sauna is the one sub-room. The Bone Cannon now fires from the deck through the Ocean-Pirate doorway into the whale.

Walk test (Play, WalkSpeed 42): every ground route, the high loop both ways, the pit, the gangplank, the tub and the Sauna; heights read back as +14 (balcony, pyramid top, Space deck), +6 (ship's deck), -4 (pit).

Footprint and room positions are v3's, except the Ocean Hall reaching the Pirate Ship.

## Shape: 9 rooms, 3 corridors

The floor plan is drawn on a 600 x 430 plan grid (north up). Rooms are boxes; most neighbours share a wall with a doorway in it.

| Room | Plan box (x, y, w, h) | Exits |
|---|---|---|
| Dino Hall (hub, the Bell) | 210, 40, 240, 140 | door to Egypt, door to Space, the Long Gallery |
| Egypt (NW) | 40, 50, 170, 110 | door to Dino Hall, the Tomb Tunnel |
| Space (NE) | 450, 50, 190, 120 | door to Dino Hall, door to the Ocean Hall |
| Café (W, long counter) | 40, 230, 275, 100 | the Tomb Tunnel, the Long Gallery, door to the Spa |
| Storeroom (centre, **dead end**) | 345, 230, 105, 90 | the Long Gallery only |
| Ocean Hall (E) | 480, 170, 160, 200 | door to Space, door to the Pirate Ship |
| Spa (SW, thumbnail room) | 40, 330, 190, 120 | door to the Café, door to the Foyer |
| Foyer + Gift Shop (S, lobby) | 230, 380, 210, 80 | the Long Gallery, door to the Spa, door to the Pirate Ship, front doors |
| Pirate Ship (SE) | 440, 370, 200, 100 | door to the Foyer, door to the Ocean Hall |

The corridors (the Dock Walk was removed in v4):

| Corridor | Joins | Shape | Its job |
|---|---|---|---|
| **The Tomb Tunnel** | Egypt, Café | narrow zigzag, dim torchlight, sand spilling in | the lurk corridor: two blind corners, and nobody can see in from either room |
| **The Long Gallery** | Dino Hall, Foyer; side doors into the Café and the Storeroom | long, pillars and display cases down both sides, and **one bend** below the side doors (the user, 2026-11-24): it jogs east before the Foyer, so there is no straight sight line from Dino Hall to the lobby | the main road through the middle. Pillars give cover, and the Storeroom door opens off it |

- **Three loops**, so a chased skeleton can always run in circles:
  - west: Dino Hall, Egypt, the Tomb Tunnel, the Café, the Long Gallery
  - south-west: the Café, the Spa, the Foyer, the Long Gallery
  - the big east loop: Dino Hall, Space, the Ocean Hall, the Pirate Ship, the Foyer, the Long Gallery
- **One dead end: the Storeroom.** A maze of crate towers inside, with one door onto the Long Gallery. Risky to do jobs in, which is the point.
- **Dino Hall is the hub** (like the Cafeteria in Among Us): Big Rex in the middle, the one Bell at his feet, three exits. No mess, so people bunch up there.
- **The Foyer is the lobby** (round start, ≤15 s) and holds the gift shop. Its south wall is the front doors, which open at sunrise.
- **The corridors have no jobs.** They are for walking, lurking and getting caught.

## Size: a Roblox murder-mystery map (changed 2026-11-24)

- The first greybox followed walk time (28 s to cross at WalkSpeed 42) and came out **~1,190 x 850 studs**. The user: "map too huge for a roblox game", and asked for MM2's size.
- **Reference sizes (no official MM2 numbers are published):**
  - A DevForum guide for an MM2-style murder game ("Project: Foshes Map Design Guide") sets its classic murderer/sheriff maps at **150 x 150 to 225 x 225 studs**.
  - Mad Studio's map layout guidebook gives **~200 x 200 studs per 16 players** as the "magic number".
- **Our skeleton is ~1.5x a default avatar** (7.8 studs tall at scale 1.6), so in body lengths the top of that range is about 340 studs.
- **Built: Scale 0.5 studs per plan unit, so the museum is ~300 x 215 studs.** Rooms are ~50-140 studs across (Dino Hall 120 x 70).
- Corridors: the Tomb Tunnel is 6 studs wide (v4), the Long Gallery 14 (with pillars). Doorways are 10 studs (side doors 8). Walls are 16 studs, about two skeletons.
- **Walk test (Play, 2026-11-24, WalkSpeed 42):** every doorway and corridor walked. Spa to Space, the longest walk, takes **~9 s**; one room to the next takes 2-4 s.
- That is faster than MM2 (its maps take ~10-14 s to cross at speed 16). If rounds feel too frantic, **walk speed is the knob**, not the map. The balance sim assumed 25-30 s crossings, so kills and witnesses happen faster than it modelled; the user said not to re-run the sim.

## Footprint mess (about a third of the floor)

"Mess" is any floor patch where footprints show: sand, puddles, dust, spilled chocolate milk, spa mud. Only the Detective sees prints, and only on mess, so mess is where clues come from. Everyone sees the mess itself.


Prints are bone-white (the Bad Bone's are a lime drag-scrape), so **every mess must be darker or more coloured than ivory**. That changes two messes from the old draft:
- The Café's spilled **milk** becomes spilled **chocolate milk**. White prints don't show on white milk.
- The Spa's mess is **mud-mask mud** (green-brown), not white foam, for the same reason.

| Room | Mess | Share of room |
|---|---|---|
| Egypt | sand drifts | about 60% |
| Storeroom | dust | about 60% |
| Space | grey moon dust round a crater | about 40% |
| Ocean Hall | teal puddles under the dripping whale | about 40% |
| Café | chocolate-milk spills | about 35% |
| Spa | mud-mask mud by the mud bath | about 35% |
| Pirate Ship | spilled grog on the deck | about 30% |
| Dino Hall | none (bone dust from clonks only) | 0% |
| Foyer | none (lobby) | 0% |

That comes to about a third of the room floor overall.

**The Long Gallery is clean**, so it is the Bad Bone's quiet route. Egypt's sand spills into the Tomb Tunnel, so that corridor does show prints. A clonk anywhere still spills bone dust (`draft-v2.md`), so a corridor kill still leaves a trail.

## Rooms: landmark, colours, jobs

Each room has one landmark you can read from above and on the minimap, plus its own floor colour. No room uses lime (`#A6FF00`), which only the Bad Bone's prints use.

Every job is about 3 s with one button, logged on the job board with the zone and time. There are 4 stations per room, 36 in all, which covers 12 players x 3 jobs.

| Room | Landmark | Colours | Jobs |
|---|---|---|---|
| **Dino Hall** (centre) | Big Rex, the T-Rex skeleton host; the Bell | dark sandstone floor `#B08D57`, Museum Gold `#FFC94A` trim, moonlight skylight | put Rex's skull back on; polish the Bell; untangle the raptor's tail; sweep up stray bones |
| **Egypt** (NW) | a crooked pyramid, the sneezing mummy's sarcophagus | deep sand floor `#B8862F`, lapis `#2B4C9B` | dust the sneezing mummy; re-wrap the mummy's bandages; straighten the pyramid; rake the sand |
| **Space** (N) | a rocket and a giant planet mobile | Ink Night `#1E1A33` starry walls, Moonlight `#9FB8FF` | launch the toy rocket; line the planets back up; fix the astronaut skeleton's helmet; calm the alien skeleton |
| **Storeroom** (centre, dead end) | a maze of crate towers and a forklift | cardboard `#B98B5A`, dim dust grey | sort the loose bones; stamp the crates; catch the escaped rat skeleton; dust the shelves |
| **Café** (W) | a giant milk bottle on the counter | cherry floor `#B23A48`, cream `#FFF1D6` walls and counter | pour the bone broth; restock the milk; flip the skull pancakes; wipe the tables |
| **Ocean Hall** (E) | the whale skeleton (cannon target) | deep sea `#1F6F8B`, Gallery Teal `#2FB8A8` | feed the skeleton fish; brush the shark's teeth; re-hang the whale's tail bone; mop under the whale |
| **Spa** (SW) | a bubbling bone hot tub and a "BONE SPA" sign | deep spa-teal floor `#3E8C7E`, mint `#BFEBD9` and lavender `#C9B8F0` walls, towel white | fold the towels; slice the cucumbers; top up the bubble bath; fix the rattling massage chair |
| **Foyer + Gift Shop** (S) | ticket desk, front doors, skull-mug shelves | velvet-red carpet floor `#7A2E3A`, gold, velvet rope | restock the skull mugs; fix the wonky sign; stamp the tickets; spin the postcard rack |
| **Pirate Ship** (SE) | the ship and the Bone Cannon | dark wood `#6B4226`, red sails | feed the parrot skeleton a cracker; swab the deck; polish the cannon; turn the ship's wheel |

## The Spa is the thumbnail room

- Hot tub front and centre, with skeletons in towel turbans and cucumber eyes (the Hat and Face cosmetics), steam, potted palms and the BONE SPA sign.
- Built so a thumbnail camera can frame the tub with the sign behind it.

## Lighting and look

- **Eerie but comedic (the user, 2026-11-24, on the first modelled Foyer: "looks too child like, should be eerie but comedic").** This replaces "bright and readable, not scary". The reference is Luigi's Mansion and the Addams Family: tarnished brass instead of bright gold, dusty and desaturated walls, dark wood, worn oxblood carpet, cobwebs, dust sheets, crooked portraits, cracked plaster and drippy candles. Cold moonlight with small warm pools of candlelight. The jokes come from props and gags, not from candy colours. The dark rooms also make the ivory skeletons stand out.
- **A museum, not Halloween (the user, 2026-11-24: "don't theme it so spooky and halloween, should be museum just eerie cause its not a seasonal game").** It reads as a real natural-history museum after closing. The eeriness comes from neglect and night: dust, dust sheets, cracked plaster, a stopped clock, cold moonlight. There are no cobwebs, spiders, skull lamps, skull door knockers, crossed bones, drippy candles or chains. Skulls and bones appear only where a museum would show them (exhibits) or as a gag (a stray bone under a bench, a femur in the umbrella stand). The decorative motifs are brass, fossils, dinosaur footprints, laurels and proper museum signage.
- **No boxy shortcuts (the user, 2026-11-24).** Organic shapes are modelled properly (the sculpted skull from the skeleton, round bones, leaf shapes), never sphere-and-slot stand-ins.
- Room colours in the table above are greybox notes; each room's real colours are set when it is modelled (`tools/blender/museum_rooms.py`).

## Open after approval

- Walk speed: the greybox crosses in ~9 s at 42; decide by playing it.
- The door widths and the doorway positions along each wall are set in the greybox, not here.
