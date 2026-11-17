# Runner port: Jungle Juice's run becomes the delivery (plan, 2026-11-17)

Snapshot before this work: commit `5f79774`, tag `pre-runner-port`.

## Why

Monster Delivery has the stronger concept (babies to collect, monster parents, the Boss, TUNG,
lore for every age). Its weakest part is the delivery itself: walking Crossy Road lanes. Jungle
Juice's runner is play-tested and fun. So the delivery becomes a run.

## The loop (agreed with the user)

Workshop: build the baby -> storks drop it at your pod -> pick it up -> Route Board: pick a house
-> **storks fly you out and drop you at the start of the route** (replaces the chute/tube drop)
-> **run the route carrying the baby** (Jungle Juice runner) -> the house door at the end ->
grade stamp + Tips -> stork home.

## What comes over from Jungle Juice (first pass, jungle art as placeholder)

- **Runner controller** (client/Runner): lanes, steer, jump, slide, T-junction choice, curved
  bends, stumble, phone buttons and swipes.
- **Course builder** (server/PathService + Segments + the MapKit pieces): a fixed course per house
  from the route seed already in the spec (`islandId*10000 + house*10 + routeIndex`).
- **The chase**: Jungle Juice's Guardian becomes TUNG chasing the baby (look swapped later).
- **The drop**: Jungle Juice's plane drop becomes the stork drop (two storks carry you, let go,
  you glide down onto the start; Monster Delivery already flies babies this way).
- **HUD pieces**: distance to the house, the race strip (for Server Delivery races), route map.
- **Phone controls during the run**: Jungle Juice's run buttons (left/right arrows, Jump, Slide)
  and swipes.

## What does not come over

Extraction gates and the bag (the house door is the natural end), juice, the temple picker
(the Route Board picks the house), Jungle Juice's lobby and shop.

## Decided 2026-11-17

- No ghost/bot runners: a delivery is not a race. You compete with yourself and the timer.
  Other players may run the same route at the same time, but nobody needs to be faked.

## Open (decide while building)

- Caught by TUNG: back to the last checkpoint with a stumble (kid-friendly) or the delivery fails?
- Grade: time to the door (as now) and/or hits taken.
- Course length per route type: Walking 60-75 s, Secret 75-90 s, Big Delivery ~120 s (spec).

## Needs from the user

- The Jungle Juice assets copied into the Monster Delivery place: ReplicatedStorage.Assets
  (MapKit, ForestMonster, TigerRig, DropPlane, ParachuteBag). Meshes are on the same account,
  so a copy and paste between the two Studio places works.
