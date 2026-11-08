# Art Direction — "Plush Post"

**One line:** every monster is a stitched plush toy, and the world is a toybox post office at
permanent golden hour.

The goal is the same strength of identity as games with a strict style (one shading rule, a
small palette, readable silhouettes) without borrowing anyone's look. Ours is soft, warm and
postal, where theirs is dark and survival.

## The four pillars

1. **Plush, not plastic.** Monsters read as stuffed toys: rounded and chubby, with
   no sharp corners on anything friendly. A visible stitch seam runs down the middle of
   every monster, and every monster has button eyes or dot eyes. Babies are the same plush
   at about 40% of the size, with bigger heads and lighter colours.
2. **Everything is mail.** The motifs come from the post office: stamps (the grade stamp is
   the hero moment), postmarks, parcels and string, kraft paper, wax seals and envelopes.
   The UI looks like cut paper and stamps, not glossy plastic.
3. **Teatime light.** Golden hour, all the time: a warm low sun, long soft shadows and
   peach haze at the horizon. Islands vary their colours, not the time of day. Lava glows
   orange, but it is still a friendly golden-hour world.
4. **Ink Plum lines, never black.** Outlines, text and shadows use Ink Plum `#3B2A4A`.
   Pure black (#000) and pure white (#FFF) are banned. The darkest colour is Ink Plum and
   the lightest is Cream Paper.

## Shapes

| Thing | Shape language |
|---|---|
| Monsters (friendly) | circles and soft ovals, stubby limbs, round feet |
| Giant parents | the baby, scaled up, with one extra feature (horns, mane, shell) |
| TUNG gang | the only lanky, angular silhouettes in the game: tall thin triangles, rectangular masks. They are mischievous, not scary |
| Hazards | chunky and toy-like (wind-up cars, fat logs, gumdrop rocks), readable at a glance |
| UI | rounded rectangles, stamp edges on reward cards, paper tags on buttons |

## Materials (Roblox)

- `SmoothPlastic` for most of the world. `Fabric` for monsters, cribs and cushions. `Wood`
  only on River props.
- No realistic textures. Colour carries the read; surface detail is stitches and decals.
- Monster colours follow a rule of three: one body colour, one lighter belly or face colour,
  and one accent (cheeks, horns, spots). Never more.
- Shiny adds a soft pale-yellow sparkle aura. Golden swaps the body colour for Golden and
  adds glints. Both stay plush; neither turns metallic.

## Colour bible

The code version of this table is `src/shared/config/Palette.luau`. Use only these colours.
Any new colour is added there first, with a reason.

### Core

| Token | Hex | Use |
|---|---|---|
| InkPlum | `#3B2A4A` | outlines, text, shadows: the "black" |
| CreamPaper | `#FFF4E0` | panels and UI backgrounds: the "white" |
| PaperShade | `#F3DFC1` | panel insets, disabled fills |
| ParcelKraft | `#E8B67A` | brand brown: parcels, crates, wooden UI |
| StampRed | `#E8505B` | brand red: stamps, the logo, the danger accent |
| PostboxTeal | `#2BB3A3` | primary buttons, the "go" colour |
| TealPressed | `#1F8C80` | pressed or hover state of teal |
| Butter | `#FFD45C` | Tips coins, highlights, stars |
| MutedPlum | `#8A7590` | secondary text, captions |
| Walnut | `#A8693F` | dark carved-wood trim on the HQ (D27) |

### Feedback

| Token | Hex | Use |
|---|---|---|
| Good | `#6CCB5F` | success, unlocked, S+ glow |
| Bad | `#E8505B` | errors, hits (same as StampRed) |
| Warn | `#FFB23F` | timers running low, the BURP window |

### Rarities

| Rarity | Hex |
|---|---|
| Common | `#B9C2C9` |
| Rare | `#5AA9FF` |
| Epic | `#A877FF` |
| Legendary | `#FFB23F` |
| Mythic | `#FF6FA8` |
| Cosmic | `#3FE0E8` |
| Secret | `#3B2A4A` + Butter shimmer |
| Shiny (variant) | `#FFF7A8` |
| Golden (variant) | `#F2C14E` |

### Grades (stamp ink)

| S+ | S | A | B | C | D |
|---|---|---|---|---|---|
| `#FF6FA8` | `#FFB23F` | `#6CCB5F` | `#5AA9FF` | `#A877FF` | `#8A7590` |

### Islands

| Island | Ground | Path/lane | Accent 1 | Accent 2 |
|---|---|---|---|---|
| Town | grass `#9BDB7A` | road `#6B6478` | brick `#E9967A` | roof `#E8505B` |
| River | reed `#7FC97F` | water `#6FD3E6` | log `#B07A4F` | lily `#FF9EC4` |
| Lava | ash `#A89BB0` | lava `#FF7A3D` | rock `#5A4A63` | glow `#FFD45C` |

### TUNG

| Token | Hex |
|---|---|
| TungPurple | `#7D5BA6` |
| TungSlime | `#B6E35A` |

### Sky (golden hour)

| Token | Hex |
|---|---|
| SkyTop | `#8FD3FF` |
| SkyHorizon | `#FFD9B0` |
| SunWarm | `#FFE3A3` |

## Readability rules

- Hazards must contrast with their lane: Town cars are bright toy colours on the grey-plum
  road, River logs are kraft brown on teal water, Lava rocks are dark plum on orange lava.
- Friendly things are round and warm. Dangerous things are hard-edged, or move.
- UI text is Ink Plum on Cream Paper, or Cream Paper on Teal, Red or Plum. Never put
  coloured text on a coloured background.
- Check every screen at phone size first.

## Monster style: "Gumdrop plush" (locked, D9)

Reference: `art/test/test_monster.png`, built by `tools/blender/test_monster.py`.

- **Built from a few blobs.** Each monster is two to five smooth-shaded low-poly blobs: a
  body, a head, stubby legs, and one or two signature features. Each species' silhouette
  comes from its signature feature.
- **Baby proportions.** A baby has the parent's head on a body scaled to 0.75, with big low
  eyes. The giant parent is the same model about 2.4 times bigger, with one extra feature
  (the test parent has horns).
- **Two pieces per model.** A shell (body, head, limbs, features) carries the outline. A
  face piece (eyes, eye shine, blush, belly patch) has no outline, so overlapping parts
  never draw ink lines.
- **Budget: under about 1,600 triangles per model.** The test pair is about 1,600 each and
  can be cut further.
- **Colour rule of three:** a candy body colour, a cream belly, and one accent (ears, tail).
  Horns and other extra features may use Butter.
- **The outline is preview-only in Blender** (an inverted hull). In Roblox it is a Highlight
  in Ink Plum.
