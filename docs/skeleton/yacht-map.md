# The yacht map (S.Y. NOCTURNE) — replaces the forest, 2026-12-21

**Why:** the forest "didn't feel like a murder mystery" (player feedback, the user 2026-12-21).
A 1930s motor yacht sailing at night is the second map in the vote, beside the museum.

## Look
- Based on real classic yachts the user asked me to check: **Nahlin** (1930), **Talitha** and
  **Shemara**, from Wikimedia Commons photos. The first exterior "looked a bit AI" (the user). It had a flat
  sheer, a snub bow, one white pole mast, a small funnel and a white box upper house.
- What the references gave it:
  - a white hull with a navy boot top and a gold cove line;
  - a sheer that sweeps up to the bow (in the bulwarks; the walkable deck stays flat);
  - a raked clipper stem with a bowsprit and gold-scrolled trailboards;
  - a counter stern with NOCTURNE in gold;
  - two varnished masts raked aft, with lamps strung along the stays (dressed overall at night);
  - a big buff funnel with a black top;
  - a long, low varnished-teak upper deckhouse;
  - launches with navy covers in davits;
  - open rails over the bulwarks.
- Murder-mystery tone, not cartoony. Rooms panelled and lit like the museum.

## Layout (config/YachtLayout, tools/blender/yacht.py)
- Origin (4400, 600, -1500). Plan x points to the bow (world +X), plan y points to starboard (world +Z).
  One walkable main deck, 28 studs above the water.
- Nine rooms: SunDeck (open, the pool, first room), Saloon, Dining, Bar, Library, Galley, Suite,
  Bridge, Bow (open). Free roam since 2026-12-24: open
  doorways with swinging doors, safes and tasks (the end of murder-tour.md).
- Arrival is forward on the sun deck by the saloon doors (Arrive 72,65). The middle of the deck is the pool.
- All collision is invisible code boxes (services/Yacht). The model never collides. Rail walls are
  40 high, so nobody goes overboard.
- The sea is terrain water. YachtSail fakes the sailing on the client:
  - a bow wave at the stem (Layout.Stem 501, where the clipper stem meets the water);
  - side wash and a stern fan under the counter (Layout.Counter 24);
  - buoys, rocks and islands (a village, a lighthouse) passing by;
  - a bow-wash sound.

## Pipeline
- `blender -b --factory-startup -P tools/blender/yacht.py -- <arg>`. The arg is one of:
  - none: everything;
  - a room name;
  - `previews`;
  - `profile`: daylight side views to compare with the reference photos;
  - `picture`: the vote photo;
  - `export`.
- The export writes `Desktop\Roblox Assets\Skullduggery\Yacht\Yacht.fbx` and YachtBlocks.luau. The
  blocks file is copied into src/shared/config with tools/patch.py. The user imports the FBX into
  ServerStorage.Skullduggery.Yacht. Until then a greybox stands in.
- The vote photo is `Desktop\Roblox Assets\Skullduggery\Maps\Yacht.png`: the ship at night, lit
  windows, a string of lamps, a moon path on the water. The user uploaded it as
  rbxassetid://114938208537880 (Maps `picture`). Checked on the vote card in Play, 2026-12-21.

## 2026-12-21 (later): real paintings, sea windows, the map picture

- **Paintings are real ones.** The user: the block-built painting "is so bad... redo it and add another
  one". Every canvas is now a public-domain old master from Wikimedia Commons (the user approved the
  downloads, "make it compliant with roblox"): Aivazovsky's *The Ninth Wave*, *Steamship on a Moonlit
  Night* and *Storm at Sea on a Moonlit Night*, Turner's *The Fighting Temeraire*, Friedrich's *Moonrise
  over the Sea*, Rembrandt's *Storm on the Sea of Galilee* and his 1659 *Self-Portrait*. Left out to
  stay safe with moderation: Sargent's *Madame X* (bare shoulders) and Turner's *Snow Storm* (reads as
  mush when small). Sources: `Desktop\Roblox Assets\Skullduggery\Yacht\paintings`.
  `tools/blender/paintings_atlas.py` packs them into ONE 1024 x 1024 JPG
  (`art/skullduggery/textures/yacht_paintings.jpg`, with a JSON of UV rects and aspect ratios); every
  canvas is one quad in ONE mesh, `Yacht_Paintings`, so the whole ship's art is one texture that comes
  in with the FBX import. Frames: moulded gilt rails, a darker slip, brass picture lights.
  `painting(R, wall, u, z, art, w=|h=)` hangs a painting at its true shape. The NEW one is Friedrich's
  *Moonrise* over the master-suite bed (no picture light: the cornice is right above it).
- **Big windows to the sea.** The user: "in some rooms there's like big windows that see the water".
  `BIG_WINDOWS` in yacht.py: the Grand Saloon both sides (97..171, 5 lights), the dining room's port
  side (188..244, 4), the master suite both sides (332..396, 4). Each is a wall of glass, sill 2.4 to
  head 20: slim mahogany mullions with brass beads, a transom, velvet drapes at the two ends under
  one pelmet; outside, the same opening is framed in teak with matching mullions. The saloon's side
  sconces went (no wall left for them). Bar, library and galley keep their small windows/portholes.
  Collision unchanged (YachtBlocks identical).
- **The map picture.** The corner minimap has been off since 2026-12-06, so "the minimap" is the
  trip map between rooms (Night/travel) and the clue card's map (Night/clue). Both use
  `Maps.current().image` and fall back to the plan drawing (ui/TourMapArt) while it's nil. The
  picture is made the user's way, "take each room individually from up and then put them":
  `blender ... yacht.py -- minimap` shoots every room straight down through an orthographic camera
  whose near clip cuts everything above head height (rooms at 14 studs, the open decks at 9, so
  festoons and rigging go), flat-lit in their own colours like the museum's, plus one whole-ship shot
  for the hull and side decks. Then `python -I tools/blender/yacht_map.py` cuts each room shot to its
  plan box and lays it on config/Maps' frame (rooms' span x 1.06, bow right, port at the top),
  2048 wide brought down to 1024: `Desktop\Roblox Assets\Skullduggery\Maps\YachtMap.png`, 1024 x 231.
  Uploaded as rbxassetid://98245940130162 (24 Dec, with the open doorways) (`YachtLayout.MapImage`, `MapImageSize = { 1024, 231 }`);
  verified in Play: the trip map shows it and the next room's gold outline sits exactly on its room.
  The new FBX (paintings, big windows) is in ServerStorage.Skullduggery.Yacht (saved, v1129).

## 2026-12-21 (later still): the sea shows through the windows

The user: "Yes, make it show" (the water was near-black through the big windows at night). From a window the
bulwark and rail hide the water within ~45-230 studs of the side, and the moon is nearly overhead (no
moon path to see), so the life is put out on the water itself, client-side in controllers/YachtSail
(`seaTops`): per side 110 white crests (Neon, soft, humped up 1.2-2.4 so they read edge-on, 20-44 long)
that swell, break and fade on 4-8 s cycles, and 50 moonlight glints that flash briefly, all streaming
aft at the ship's speed, spread evenly 45-480 studs out (config `YachtLayout.Sea.crests/glints/near/far`),
moved with one `BulkMoveTo` a frame. The water colour went from (14, 38, 52) to (22, 58, 78).
Verified in Play from the suite and saloon windows and from the sun deck; FPS A/B with and without
showed no measurable cost (36-40 vs 29-38, noise).

## 2026-12-22: the foam reshaped

The user: "The foam on the water can look better. Shape it better." Each crest was one smooth white
lozenge, so the sea read as rows of dashes. Now each whitecap (controllers/YachtSail `seaTops`) is:
- a **lip** of 3-4 overlapping lumps of white water, uneven in height and thinner at the ends, on a
  slight forward bow; it breaks from the middle out (each lump a little later the further out);
- two flat **foam** patches on the wave's back (a scalloped edge, not one ellipse) that spread and thin
  after the lip has gone;
- now and then a loose **fleck** further back, the last to fade.
Within 200 studs of the hull they get all of that. Further out they are 2 lumps only and drawn up to
1.8x longer (otherwise specks). 80 per side, 30 glints per side, over 300 studs past each end of the
ship. Everything rides on one anchored part, welded to it, and only that part moves each frame. A
weld is re-set only when its piece wraps round from the stern end to the bow end.
Measured in Play (median frame time, foam in vs out): the cost goes with the number of parts, not
how they're moved. About 5 ms at 1,000 parts, about 2.4 ms at the 600 used. Moving each part with
BulkMoveTo cost about 3 ms for 550 parts; the welded anchor about 0.8 ms. Drawing them is about 2 ms
of the total. NB: YachtSail switches itself off when the camera leaves the ship's area (`inLook`),
so look at the water from on board (zoom with FieldOfView), not with a camera out over the sea.
