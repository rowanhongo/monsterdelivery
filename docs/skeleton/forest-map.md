> **REPLACED by the yacht (yacht-map.md), 2026-12-21.** Player feedback said the forest didn't feel like a
> murder mystery. Its code (services/Forest, config/ForestLayout) is no longer loaded.

# Map 2: The Night Forest (BUILT 2026-12-21; the plan below is the first draft)

## As built
- All outdoors: 9 clearings walled by forest, hedges and boulders (the user: "make everything outside"). No huts to walk into; the cabins, gourd and stilt huts are scenery round the clearing.
- Clearings are organic shapes (superellipse with lobes), never squares (the user: "the shape of the openings should not always be square or rectangle").
- No water: the Rope Bridge/stream stop is now the OLD WELL (the user: "no water bodies if they are fake blue patches").
- Stops: Campfire (first), Cabins, Ferns, Gourds, Giant Tree, Stilt Huts, Cave Mouth, Old Well, Watchtower.
- Built in code: config/ForestLayout (layout, lighting) + services/Forest (builder). Registered in config/Maps.
- The lobby votes the map by clicking one of two picture cards (controllers/MapVote, services/MapVote).

## First draft

The user (2026-12-21): "instead of [the jungle town] we can do like the forests where they walk around
that clearing... with the assets you can look at it and see what's there... we can do the [huts and
a cave]. We can build those." Picture: `forest-map-plan.png`.

## Why not the jungle town as it is
- No rooms. The tour needs closed stops: doors shut, lights out, a kill in the dark, a vote ring.
- Too big: about 1,000 x 940 studs of delivery streets. The museum is about 300 x 215.
- It lives in the Monster Delivery place, so it has to be brought over anyway.

## The idea
A forest at night. Each tour stop is a clearing (or a hut, or the cave), and the thick forest
between them works as the walls: tree meshes plus invisible walls, so nobody cuts through. Paths
join the clearings and every path has a gate that shuts on tour, like the museum's doors. Same
size as the museum (300 x 225 studs), 9 stops, laid out 3 x 3 with the Giant Tree in the middle.

| # | Stop | Kind | What's there |
|---|------|------|--------------|
| 1 | Trailhead Camp | clearing | the start: campfire, tents, the guide's lantern |
| 2 | Log Cabin | inside | the kit's log cabin made big and hollow: bunks, stove, trophy wall |
| 3 | Fern Hollow | clearing, sunken | a ring of giant ferns |
| 4 | Gourd House | inside | the kit's gourd hut, big and hollow |
| 5 | Giant Tree | clearing | the kit's GiantTree, roots to climb, vines |
| 6 | Stilt Huts | raised deck | the kit's stilt huts round a deck |
| 7 | The Cave | inside | a rock chamber, the darkest stop |
| 8 | Rope Bridge | clearing | a stream and a bridge over it |
| 9 | Watchtower | clearing | the kit's watchtower, ladder to a look-out |

## Assets we already have
- Monster Delivery jungle kit (`Desktop/Roblox Assets/monster-delivery/jungle_town`,
  `art/jungle_town/jungle_town.blend`): 8 hut types x 2 (cabin, gourd, stilt, stone, stripes, tower,
  burrow, house), giant tree, ferns, bushes, ear plants, banana plants, logs, roots, bridge.
  They are outside shells only, so the 2 huts you go into need insides built in Blender.
- The lobby's darker painted trees (already in this game's night look).
- Jungle Juice map kit: parkour pieces (stairs, bridge, logs, river bank). The river bank and the
  bridge suit stop 8.
- Colours: the bright daytime kit gets repainted to the lobby's darker night greens and browns.

## Work
1. The tour code reads the museum directly (config/MuseumLayout, Areas). Make it read "the map
   this tour is on" so a second map can be added, then any later map is only data.
2. Build the forest in Blender (tools/blender, like museum_rooms.py): a few FBX files the user
   imports, no bulk uploads.
3. Per-stop data, as the museum has: gates, arrival spots, ring space, clues, the dark.
4. The map vote in the lodge hall (config/LobbyLayout keeps a place for it).
5. Play-test every stop: ring fits, gates shut, nobody gets through the trees, headroom.

About 3 to 5 days. Suggested: launch with the museum, ship the forest as the first update.
