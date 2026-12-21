# Skullduggery handoff, 2026-12-17 night (read this first)

The user is moving to another account. This note says where the work stands, how it's done, and
what to watch for, so the next session carries on instead of guessing. It replaces
`HANDOFF-2026-12-17.md` (folded in here). Older notes `HANDOFF.md` and `NEXT_SESSION.md` describe
an older design: don't follow them. The design record is `docs/skeleton/murder-tour.md` (its last
bullets are today's).

## The project

- Roblox murder mystery "Skullduggery". Players see the name **LIGHTS OUT** on the loading screen.
  Skeletons go on a museum "tour" with a murderer among them, vote with revolvers, and the dead
  become ghosts.
- Repo `C:\Users\rowan\Desktop\Github\monster-delivery`, Rojo project `default.project.json`.
  Studio place "MD", placeId 71845290407003.
- Core code: `src/server/services/Night/*` and `src/client/controllers/Night/*`. Numbers are in
  `src/shared/config/Night.luau`, items in `src/shared/config/Cosmetics.luau`.
- Nothing from 2026-12-17 is committed (the whole `docs/skeleton/` folder is untracked too).

## How to work (the user's standing rules)

- **Rojo:** `rojo serve default.project.json --port 34873`. Check first whether one is already
  running (`netstat -ano | grep :34873`). The user connects the Studio plugin.
- **Never Edit/Write files under `src/` while Rojo serves** (Rojo 7.7 dies on temp-file saves).
  Patch with `python tools/patch.py edits.py`. `edits.py` holds
  `EDITS = [(relpath, old, new), ...]`, and each `old` must match exactly once. It can also hold
  `NEW = {relpath: content}`.
  - It formats with stylua and writes in place. If one edit fails, nothing is written.
  - stylua rewraps long lines, so copy `old` from the file as it is now.
  - It can't do `.md` files: write docs with plain Python.
  - Lint with `selene <path>`.
- Commit only when asked, and **never add a Co-Authored-By trailer**.
- Never bulk-upload assets. Don't use real usernames for bots.
- Keys K, L, 4, 7 are dead on the user's keyboard.
- Keep checks and sims under about 5 minutes. Delete unused code. Leave no scratch instances in the
  place.
- **Check visually before reporting.** At the end, leave Play running with sit-out off:
  `require(game.ReplicatedStorage.Shared.net).fire("SetAfk", false)`.
- The user wants research-backed, complete fixes ("no half solutions"), explained plainly, with
  their cause found and proven, not guessed. UI must not "look AI".
- **Weapon models live in the place file** (`ReplicatedStorage.WeaponModels`), not the repo. Edit
  them in Edit mode (stop Play first). Each edit needs the user to save the place (Ctrl+S).
- **Never touch Studio's graphics quality** (`settings().Rendering.QualityLevel`, or the Q button
  in the device bar). A test set it to 21 and it stuck in Studio's *Performance simulation* panel
  (Graphics Mode: Manual). That cut the user's FPS from about 30 to about 11. A script can't set it
  back; the user had to set Mode to Automatic in that panel.

### Studio testing tips

- Get the Studio id from `list_roblox_studios`. `screen_capture` needs `datamodel_type`.
- **`screen_capture` draws the 3D world white when Studio isn't in front.** To see the 3D cards,
  use computer-use: `request_access` for "Roblox Studio", then `open_application`, then
  `screenshot`/`zoom`. Brightness can be read from the saved jpgs with PIL.
- **ScreenRec takes focus on computer-use clicks and key presses.** Click through Studio MCP
  `user_mouse_input` with `instance_path`, and use computer-use only for screenshots.
- Useful `instance_path` clicks:
  - `LocalPlayer.PlayerGui.Shop.Window.Panel.Kinds.KNIVES` (or HATS, PETS, REVOLVERS, ...);
  - `LocalPlayer.PlayerGui.Shop.Window.Panel.Items.<NAME>` (a card);
  - `LocalPlayer.PlayerGui.Shop.Window.Panel.View.Item.Close` (the item view's X);
  - `LocalPlayer.PlayerGui.SideMenu.Column.Grid.REWARDS.TextButton`.
- Scroll a page from code: `PlayerGui.Shop.Window.Panel.Items.CanvasPosition = Vector2.new(0, y)`.
- To get to the shop or inventory, call `Net.fire("LobbyGo", "Shop" | "Inventory")`.
  - The shop only opens as you arrive, so step to the other pad first if you're already on it.
  - `require(...Shop).open("KNIVES")` from the command bar loses its tab: the command bar gets its
    own copy of the module.
- After starting Play, wait for `LocalPlayer:GetAttribute("LoadingOver")`. Then set sit-out on
  (`fire("SetAfk", true)`) so a tour doesn't take you. Turn it off at the end.
- The daily-rewards popup opens by itself at login.

## How the 3D item cards work (read before touching them)

The user rejected flat ViewportFrame pictures (no anti-aliasing, no particles). Every item card in
the Shop, Inventory, Daily Rewards and Invite shows the **real 3D model in the world**, behind a
transparent hole in the GUI. GUI always draws over the world, so each window's paper is built round
the holes.
- `src/client/controllers/Wardrobe/inspect.luau` is the 3D part.
- `Wardrobe/locker.luau` has the cards, pages, the item view, `Locker.viewer` and `Locker.heap`.
- `Wardrobe/model.luau` builds and poses an item.

### Placement

- `inspect(hole, kind, item, top, low, clip?, shown?)` holds the item about `FAR = 0.3` studs in
  front of the camera, fitted to the hole with the camera's own rays. A paper-thin backdrop
  (gradient `top` to `low`) sits just behind it. It returns a stop function.
- **It runs after every camera script** (`PLACED = RenderPriority.Last + 10`). Placed earlier, the
  ThirdPerson wall check moved the camera afterwards and left a dark band down one side of each
  card.
- **The backdrop's depth counts the near plane:** a camera ray starts about 0.1 studs out.
- **The item's middle comes from its visible pieces.** `GetBoundingBox` pads tiny parts to 0.05
  studs, which threw the fit off.
- **The backdrop is `OVER = 1.15` times its hole**, tucked under the paper and the name band. A
  page scrolled a frame ahead of its items then shows only the card's own grey at the edges.
- **Scrolling pages:**
  - items can't be cut along a line, so the window's paper covers whatever pokes past the page;
  - an item fades out over `EDGE` px before it could show past the window's edge;
  - items build lazily as cards scroll into view, `BUILDS = 2` a frame at most.

### The shared per-frame step (`InspectClear`)

- **Clears the lens.** It hides every part within about half a stud of the lens (your head, a wall,
  a skeleton), found with `GetPartsInPart` on a probe.
  - The lobby's decorations are `CanQuery = false`, and such parts skip every spatial query. Those
    near the lens are made queryable for that one query, then set back at once. The list is
    refreshed every 3 s from Lobby and Museum (about 6,500 descendants, about 9 ms per scan).
- **Draws an underlay** behind the whole window in the cards' top grey, so a fast scroll never
  shows the lobby or anything dark.
- **Places one shared lamp** (`LAMP = 9`). Lights add up, so one lamp per card made a page brighter
  than the item view.
- **Hides other ScreenGuis' pieces** that sit over a hole (for example the side menu under the
  inventory), then puts them back.

### Colours

All grey, the user's choice; black looked worse to them.
- Cards: `CARD_TOP #555961` / `CARD_LOW #292B2F`.
- The item view's photo: `PHOTO_TOP #5F5C5E` / `PHOTO_LOW #333132`.
- There's no special case for dark items any more.

### Effects

- **Particles' ZOffset is scaled with the model** (`nearer()`). FROST's Snow and OBSIDIAN's Embers
  have ZOffset 0.3, and ScaleTo doesn't scale ZOffset. Held 0.4 studs from the lens, a card's
  sparkle was drawn at the near plane and cut away. That's why it never showed on cards.
  - On top of that, particles are drawn at item-view size on cards, then grown by `SHOW = 1.5`, with
    `RATE = 2` times as many. This is display only.
- **The shimmer hides while the camera swings.** It's a ForceField "Shimmer" piece, now only on
  MIDNIGHT. Its pattern sits in world space, so turning the camera races it across the item:
  flicker.
  - The `InspectSwing` step hides it while the camera turns faster than 15°/s or slides faster than
    1 stud/s, and fades it back in over about 0.3 s.
  - Shimmer keeps its own transparency (MIDNIGHT's is 0.6, so its painted pattern shows). Other
    pieces are forced opaque, and Glass is drawn as SmoothPlastic.

### The item view and close buttons

- **The item view** is `Locker.open`. Its cleanup runs at once from the next
  `Locker.open`/`Locker.shut` via `l.unview`. `Locker.viewer(panel)` gives any window that layer:
  Rewards and Invite use it.
- **Every close X** is `Paper.close` (`controllers/Night/paper.luau`): 44 px, 18 px in from its
  window's top-left, sized in screen terms (each window's `Gallery.fit` shrink is undone).

## Done on 2026-12-17 (all checked in Play)

- **Item view as bright as the cards.** The cause was the slip's drop shadow, a slip-sized black
  panel at 45% transparency that lay over the live photo's hole. It's now two strips outside the
  slip. RUBY measured 161/70/91 on its card; in the view it was 75/21/34 before and 165/63/90
  after.
- **Daily Rewards and Invite cards open the item view.**
  - Today's day card shows a green CLAIM DAY n button. Other days show DAY n or CLAIMED. Doubloon
    days show the coin heap.
  - Invite prizes show "Bring N friends to get it." with INVITE FRIENDS (or GOT IT).
- **One X everywhere**, the same size and spot in every window.
- **Inventory to GO TO THE SHOP no longer shows the lobby through the cards.** If you've been moved
  off the inventory pad, the camera goes back behind you (`Wardrobe` `lookFromMirror`). The lens
  clear also sees the decorations (see above).
- **The shop sells 7 an hour** (`services/Shop/stock.luau` SLOTS; the big card plus 6 fill two
  rows). From `tools/shop_restock_sim.py`:

  | Items for sale | "Want it, can't afford it" moments per player | Robux buys per 1,000 players | Players owning a Godly |
  |---|---|---|---|
  | 4 | 2.8 | 107 | 0.6% |
  | 6 | 4.2 | 173 | 1.4% |
  | 8 | 5.9 | 243 | 1.6% |

  Odds per slot: Common 45%, Uncommon 35%, Rare 17%, Legendary 2.5%, Godly 0.5%.
- **The item view's X** has room: the photo starts at y 72 and is 252 tall.
- **Names:** BESTSELLERS became BUY DOUBLOONS. YOUR STOCK and IN STOCK NOW became FOR SALE NOW.
- **Coin packs:** Pouch 3, Chest 6, Hoard 11, Vault 20, Treasury 36 coins drawn, up to 6 piles in a
  mound (`Locker.heap`).
- **Knife on the back is 20% bigger** (`services/Night/hands.luau` BACK_GROW = 1.2). It doesn't
  overlap the revolver: checked from behind with OBSIDIAN.
- **FROST and OBSIDIAN effects show on cards**, and cards no longer flicker as the camera turns.
- **Grey backgrounds on every card and item view**, and on the underlay behind them.
- **Shimmer** was removed from Butterfly_Butterfly, Karambit_Ruby and Karambit_Tiger. MIDNIGHT keeps
  it at Transparency 0.6. These are place-file edits.
- Earlier the same day:
  - FROST became Godly (16,500); MIDNIGHT is a Legendary (6,600) with the blue shimmer.
  - The plain KARAMBIT has no shine. The week-7 daily prize is BUTTERFLY.
  - Bots are in a client-side "Crowd" collision group, so the camera doesn't zoom in when one walks
    past.
  - The revolver on the back sits 0.3 studs nearer the bones. Every X is red.
  - The shop restocks **hourly** (the user agreed). The sim showed rarity comes from the odds, not
    the clock; hourly gives about 27% more "want it, can't afford it" moments than daily.
  - Pressing BUY on something you can't afford jumps to the DOUBLOONS tab and says how many you
    need (`controllers/Shop/init.luau`). The shop's ALL lists go from commonest to rarest.

## Still to do / watch

- **The user must save the place (Ctrl+S)** if they haven't since these edits. It keeps the
  WeaponModels changes: Midnight and Karambit model edits, shimmer removals, Midnight's 0.6
  transparency.
- If the user reports low FPS, first ask whether the device bar shows **Q21** or **Auto**. Q21 means
  the Performance simulation is back on Manual. Measured in this session: about 12 FPS with every
  menu closed. Rendering took about 60 ms a frame on both CPU and GPU, scripts about 3 ms, so the
  item cards weren't the cost.
- Not raised by the user, seen once: a small white skeleton icon (another ScreenGui, likely the
  tour HUD) showed inside MIDNIGHT's item-view photo, top right. The hole-clearing sweep only hides
  guis with a DisplayOrder at or below the shop's. Check before changing anything.
- Nothing is committed. Commit only when asked, without a Co-Authored-By trailer.
