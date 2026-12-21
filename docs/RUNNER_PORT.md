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

## First pass built (2026-11-17)

- client/runner (Runner, ActionButton, Sfx, Settings stub) + controllers/DeliveryRun: the run,
  phone arrows/Jump/Slide and swipes. shared/runner: Jungle Juice Config/Palette/BoxLook/Floors.
- server/runner (PathService, Segments): one course per route from the route seed, built 6000+
  studs east of the islands (one 5000-stud lane per course), shared by everyone on that route.
- RouteRun: hatch -> greybox stork carries you to the course start -> State "Running" -> server
  tracks progress; the house door at 650 m (65 s at start speed) delivers; T = 65 s x 1.05.
  Falls: dizzy 2 s, back 25 studs. Studio hook: player:SetAttribute("DevDrop", house).
- Removed: the Crossy Road car-hit check and the RouteHit remote.
- Verified in Play: drop, landing, running, fall + recovery, a T-junction and a corner.
- Verified later: the door delivers (grade, Tips), the stork takes you home. Falls restart you
  on the last spot you stood on. Studio hook: player:SetAttribute("DevWarp", studsBeforeDoor).
- Not yet: TUNG chase, phone test, pickups (bottles/gems still on the course, they give nothing).

## Decided 2026-11-17 (later)

- Course length = the old island route's time T (~32-36 s), not 65 s.
- Kids' courses: simple pieces only (lanes, ducks, small gaps, stairs, slides, turns). Off: wind,
  tiger, ziplines, planks, vines, boulders, spikes, T-junctions (PathService SIMPLE / OFF).
- Focus is the core loop only: build the baby -> run -> deliver -> home.
- Paused (planned, coming back): Server Delivery (Workshop SERVER_DELIVERY_ON) and the
  tutorial (Tutorial TUTORIAL_ON). The top bar's Server Delivery ticket is now DELIVERY TIME,
  the run clock.
- Wanted next: Crossy Road traffic inside the runner (cars crossing the course that you dodge
  by lane), and the courses set ON the island (each island its own theme; jungle for now), with
  a delivery map, instead of floating far east.
