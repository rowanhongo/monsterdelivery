"""Cloud Post HQ greybox v3: the final walk-tested layout (D19-D25, docs/STATUS.md).
1 Blender unit = 1 Roblox stud. +Y north, +Z up. Roblox position = (x, z, -y).

Live Blender: exec(open(r"<repo>/tools/blender/hq_greybox.py").read())
  Rebuilds only the "HQ_Greybox" collection; nothing else in the scene is touched.
Headless: blender --background --factory-startup --python tools/blender/hq_greybox.py
  Also renders art/test/hq_outside.png, art/test/hq_floor2.png, art/test/hq_pod.png.

Layout:
- 4 floors, radius 80, continuous glass walls. Nobody can fall; the Drop chute is the only way off.
- The updraft tube (radius 12) in the centre is the only way between floors, both directions,
  sealed at the bottom. A solid core ring (radius 12-26) surrounds it on every floor. No slides (D25).
- 12 square pods level with Floor 2, every 30 deg (centred at 15, 45, ...), near edge at radius 140.
  Starter 52 x 52, growing outward only to XL 52 x 106. Straight bridges 12 wide, 60 long.
- Leaderboards on every floor.
"""

import math
import os

import bpy

ROOT = r"C:\Users\rowan\Desktop\Github\monster-delivery"
OUT = os.path.join(ROOT, "art", "test")
HEADLESS = bpy.app.background

if HEADLESS:
    bpy.ops.wm.read_factory_settings(use_empty=True)

old = bpy.data.collections.get("HQ_Greybox")
if old:
    for o in list(old.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    bpy.data.collections.remove(old)
COLL = bpy.data.collections.new("HQ_Greybox")
bpy.context.scene.collection.children.link(COLL)


def srgb(h):
    h = h.lstrip("#")
    c = [int(h[i : i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple((x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4) for x in c) + (1,)


def mat(hexcol, alpha=1.0):
    name = f"HQ_{hexcol}_{alpha}"
    m = bpy.data.materials.get(name)
    if m is None:
        m = bpy.data.materials.new(name)
        m.diffuse_color = srgb(hexcol)[:3] + (alpha,)
        m.use_nodes = True
        b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        b.inputs["Base Color"].default_value = srgb(hexcol)
        b.inputs["Roughness"].default_value = 0.9 if alpha == 1 else 0.05
        if alpha < 1:
            b.inputs["Alpha"].default_value = alpha
            try:
                m.surface_render_method = "BLENDED"
            except Exception:
                m.blend_method = "BLEND"
    return m


def place(o, hexcol, name, alpha=1.0):
    for c in o.users_collection:
        c.objects.unlink(o)
    COLL.objects.link(o)
    o.name = name
    o.data.materials.append(mat(hexcol, alpha))
    return o


def box(name, loc, size, hexcol, rz=0.0, alpha=1.0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=(0, 0, rz))
    o = bpy.context.object
    o.scale = size
    return place(o, hexcol, name, alpha)


def cyl(name, loc, r, h, hexcol, verts=32, alpha=1.0):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=r, depth=h, location=loc)
    return place(bpy.context.object, hexcol, name, alpha)


def blob(name, loc, scale, hexcol):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=8, location=loc)
    o = bpy.context.object
    o.scale = scale
    bpy.ops.object.shade_smooth()
    return place(o, hexcol, name)


def glass_wall(name, z, r, h, gaps=()):
    """One continuous glass cylinder (no panel lines) with doorways cut out."""
    bpy.ops.mesh.primitive_cylinder_add(vertices=96, radius=r, depth=h, end_fill_type="NOTHING", location=(0, 0, z + h / 2))
    wall = place(bpy.context.object, GLASS, name, 0.25)
    sol = wall.modifiers.new("Thick", "SOLIDIFY")
    sol.thickness = 0.6
    cutters = []
    for g, w in gaps:
        ar = math.radians(g)
        width = 2 * r * math.sin(math.radians(w))
        bpy.ops.mesh.primitive_cube_add(size=1, location=(r * math.cos(ar), r * math.sin(ar), z + 6), rotation=(0, 0, ar))
        c = bpy.context.object
        c.scale = (6, width, 12)
        cutters.append(c)
    for c in cutters:
        bm = wall.modifiers.new("Door", "BOOLEAN")
        bm.operation = "DIFFERENCE"
        bm.object = c
    bpy.context.view_layer.objects.active = wall
    for m in list(wall.modifiers):
        bpy.ops.object.modifier_apply(modifier=m.name)
    for c in cutters:
        bpy.data.objects.remove(c, do_unlink=True)
    return wall


def ring_wall(name, z, r, h, hexcol, gaps=(), segs=48, alpha=1.0, thick=0.6):
    """A circle of wall panels at radius r, skipping panels whose centre angle (deg) is within
    a gap (centre_deg, half_width_deg)."""
    for k in range(segs):
        a = 360 * (k + 0.5) / segs
        if any(abs(((a - g + 180) % 360) - 180) < w for g, w in gaps):
            continue
        ar = math.radians(a)
        L = 2 * math.pi * r / segs + 0.2
        box(f"{name}{k}", (r * math.cos(ar), r * math.sin(ar), z + h / 2), (thick, L, h), hexcol, ar, alpha)


KRAFT, RED, TEAL, CREAM, PLUM, BUTTER, PURPLE, PINK, CLOUD, GLASS = (
    "#E8B67A", "#E8505B", "#2BB3A3", "#FFF4E0", "#3B2A4A", "#FFD45C", "#A877FF", "#FF9EC4",
    "#FFFFFF", "#BFEFFF",
)

BASE = 200
FH = 26  # floor-to-floor height
R = 80  # floor radius (glass wall)
TUBE_R = 12  # updraft tube, fits 6 players
CORE_R = 26  # solid core ring around the tube
POD_COUNT = 12
POD_NEAR = 140  # pod near edge radius
POD_W = 52  # starter pod is 52 x 52; XL grows outward to 52 x 106
BRIDGE_W = 12  # 4 players abreast
POD_DEGS = [15 + 30 * p for p in range(POD_COUNT)]


def zf(i):
    return BASE + i * FH


def polar(r, deg):
    a = math.radians(deg)
    return r * math.cos(a), r * math.sin(a)


names = ["F1_Mailroom", "F2_Hatchery", "F3_JobsGear", "Roof"]
accents = [TEAL, PINK, PURPLE, BUTTER]

for i in range(4):
    z = zf(i)
    # deck is an annulus: the tube passes through every floor except it is sealed below Floor 1
    bpy.ops.mesh.primitive_cylinder_add(vertices=64, radius=R, depth=2, location=(0, 0, z))
    deck = place(bpy.context.object, CREAM, f"{names[i]}_Deck")
    if i > 0:
        bpy.ops.mesh.primitive_cylinder_add(vertices=32, radius=TUBE_R, depth=4, location=(0, 0, z))
        hole = bpy.context.object
        bm = deck.modifiers.new("TubeHole", "BOOLEAN")
        bm.operation = "DIFFERENCE"
        bm.object = hole
        bpy.context.view_layer.objects.active = deck
        bpy.ops.object.modifier_apply(modifier=bm.name)
        bpy.data.objects.remove(hole, do_unlink=True)
    cyl(f"{names[i]}_Trim", (0, 0, z + 1.1), R + 0.4, 0.4, accents[i], 64)
    cyl(f"{names[i]}_CoreRing", (0, 0, z + 1.15), CORE_R, 0.3, accents[i], 48)
    gaps = []
    if i == 1:
        gaps = [(d, 4.5) for d in POD_DEGS]  # one bridge doorway per pod
    if i == 0:
        gaps = [(270, 5)]  # Drop chute doorway (south)
    if i < 3:
        glass_wall(f"{names[i]}_Glass", z + 1, R, FH - 2, gaps)
    else:
        ring_wall("Roof_Railing", z + 1, R, 4, CREAM, gaps, segs=64, thick=1)
    # leaderboards on every floor (north wall, inside the glass)
    for k in range(3):
        d = 80 + k * 10
        x, y = polar(R - 3, d)
        box(f"{names[i]}_Leaderboard{k}", (x, y, z + 9), (1, 12, 12), PLUM, math.radians(d))

# Updraft tube: one glass shaft from Floor 1 to the roof, sealed at the bottom, open doorway
# on every floor facing south; "Choose floor" prompt pad beside each doorway.
cyl("Tube_Glass", (0, 0, BASE + 1.5 * FH + 2), TUBE_R, 3 * FH + 8, GLASS, 32, alpha=0.3)
cyl("Tube_Seal", (0, 0, BASE + 0.4), TUBE_R, 1.2, TEAL, 32)
for i in range(4):
    x, y = polar(TUBE_R + 2, 300)
    box(f"Tube_FloorPrompt_F{i + 1}", (x, y, zf(i) + 3), (2, 2, 4), PLUM)

# Floor 1 (Mailroom): hologram route table (south), Drop chute (south doorway), Team Egg (west)
cyl("F1_HoloTable", (0, -48, zf(0) + 2.5), 12, 3, PLUM)
cyl("F1_HoloIsland", (0, -48, zf(0) + 5.5), 11, 0.4, TEAL, alpha=0.6)
cyl("F1_DropChute", (0, -(R + 8), zf(0) + 6), 7, 10, RED)
blob("F1_TeamEgg", (-50, 0, zf(0) + 9), (6, 6, 8), BUTTER)
cyl("F1_TeamPad", (-50, 0, zf(0) + 1.3), 10, 0.6, TEAL)

# Floor 2 (Hatchery): egg counter ring at radius 38 around the tube
cyl("F2_EggCounterRing", (0, 0, zf(1) + 2.5), 40, 3, PINK, 64)
cyl("F2_EggCounterHole", (0, 0, zf(1) + 2.6), 36, 3.4, CREAM, 64)
for k in range(8):
    x, y = polar(38, k * 45 + 22.5)
    cyl(f"F2_EggDisplay{k}", (x, y, zf(1) + 5.5), 1.5, 3, BUTTER, 12)

# Floor 3: Job Board (west), Gear racks (east)
box("F3_JobBoard", (-(R - 4), 0, zf(2) + 9), (1, 24, 12), PLUM)
for k in range(3):
    box(f"F3_JobDesk{k}", (-(R - 18), -16 + k * 16, zf(2) + 2.5), (6, 10, 3), PURPLE)
for k in range(4):
    d = -30 + k * 20
    x, y = polar(R - 8, d)
    box(f"F3_GearRack{k}", (x, y, zf(2) + 5), (3, 10, 8), BUTTER, math.radians(d))

# Roof: stork pad (south)
cyl("Roof_StorkPad", (0, -48, zf(3) + 1.4), 14, 0.6, TEAL)

# Cloud Pods: square, level with Floor 2, near edge at POD_NEAR; XL outline shows the growth room
for p, deg in enumerate(POD_DEGS):
    a = math.radians(deg)
    ex, ey = math.cos(a), math.sin(a)  # outward
    px, py = -ey, ex  # sideways
    z = zf(1)
    c = POD_NEAR + POD_W / 2
    x, y = c * ex, c * ey
    tag = f"Pod{p + 1:02d}"
    blob(f"{tag}_Cloud", (x, y, z - 5), (POD_W * 0.65, POD_W * 0.65, 6), CLOUD)
    box(f"{tag}_Floor", (x, y, z), (POD_W, POD_W, 2), CREAM, a)
    xl = POD_NEAR + 106 / 2
    box(f"{tag}_XLOutline", (xl * ex, xl * ey, z - 1.2), (106, POD_W, 0.2), CLOUD, a, alpha=0.35)
    h = POD_W / 2
    # rails: back and sides full, front split around the bridge
    box(f"{tag}_RailBack", (x + ex * h, y + ey * h, z + 2.5), (0.8, POD_W, 3), PINK, a)
    for side in (-1, 1):
        box(f"{tag}_RailSide{side}", (x + px * side * h, y + py * side * h, z + 2.5), (POD_W, 0.8, 3), PINK, a)
        seg = (POD_W - BRIDGE_W) / 2
        o = BRIDGE_W / 2 + seg / 2
        box(f"{tag}_RailFront{side}", (x - ex * h + px * side * o, y - ey * h + py * side * o, z + 2.5), (0.8, seg, 3), PINK, a)
    box(f"{tag}_StationBoard", (x - ex * (h - 4) + px * 10, y - ey * (h - 4) + py * 10, z + 4), (1, 6, 6), PLUM, a)
    cyl(f"{tag}_Spawn", (x - ex * (h - 10), y - ey * (h - 10), z + 1.2), 3, 0.4, BUTTER, 24)
    box(f"{tag}_Crib", (x + px * 16, y + py * 16, z + 2.5), (8, 10, 3), PINK, a)
    box(f"{tag}_Locker", (x - px * 18, y - py * 18, z + 4), (3, 4, 6), PURPLE, a)
    for k in range(4):
        o = (k - 1.5) * 9
        cyl(f"{tag}_Inc{k}", (x + ex * (h - 8) + px * o, y + ey * (h - 8) + py * o, z + 2.5), 2, 3.5, BUTTER, 16)
    length = POD_NEAR - R
    mid = (R + POD_NEAR) / 2
    box(f"{tag}_Bridge", (mid * ex, mid * ey, z), (length, BRIDGE_W, 1.5), CLOUD, a)
    for side in (-1, 1):
        box(f"{tag}_BridgeRail{side}", (mid * ex + px * side * BRIDGE_W / 2, mid * ey + py * side * BRIDGE_W / 2, z + 2), (length, 0.6, 3), PINK, a)

# Storks flying outside (placeholders)
for k in range(5):
    a = math.radians(k * 72 + 40)
    r = 300 + 30 * (k % 2)
    z = BASE + 20 + 15 * k
    x, y = r * math.cos(a), r * math.sin(a)
    blob(f"Stork{k}_Body", (x, y, z), (4, 2, 2), CLOUD)
    box(f"Stork{k}_Wings", (x, y, z + 1), (2, 14, 0.5), CLOUD, a)

# Cloud layer far below
for k in range(40):
    a = k * 2.399
    r = 30 + (k * 37) % 500
    blob(f"CloudLayer{k}", (r * math.cos(a), r * math.sin(a), 0), (60, 45, 12), CLOUD)

# Scale figures (5-stud players)
x, y = polar(110, 45)
cyl("ScalePlayer_Bridge", (x, y, zf(1) + 3.3), 1, 5, PLUM, 12)
cyl("ScalePlayer_Shop", (44, 0, zf(1) + 3.6), 1, 5, PLUM, 12)

if HEADLESS:
    scene = bpy.context.scene
    world = bpy.data.worlds.new("Sky")
    scene.world = world
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = srgb("#8FD3FF")
    world.node_tree.nodes["Background"].inputs[1].default_value = 1.2
    bpy.ops.object.light_add(type="SUN", rotation=(math.radians(55), 0, math.radians(-35)))
    bpy.context.object.data.energy = 3
    bpy.context.object.data.color = srgb("#FFE3A3")[:3]
    engines = [i.identifier for i in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items]
    scene.render.engine = next((e for e in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE") if e in engines), engines[0])
    scene.view_settings.view_transform = "Standard"

    def shoot(name, loc, rot, lens, ortho=None):
        bpy.ops.object.camera_add(location=loc, rotation=rot)
        cam = bpy.context.object
        scene.camera = cam
        cam.data.clip_end = 5000
        if ortho:
            cam.data.type = "ORTHO"
            cam.data.ortho_scale = ortho
        else:
            cam.data.lens = lens
        scene.render.resolution_x, scene.render.resolution_y = 1280, 720
        scene.render.filepath = os.path.join(OUT, name)
        bpy.ops.render.render(write_still=True)

    shoot("hq_outside.png", (0, -620, 520), (math.radians(64), 0, 0), 30)
    # straight down onto Floor 2 with the floors above hidden: shows bridges meeting doorways
    hidden = [o for o in COLL.objects if o.name.startswith(("F3_", "Roof", "Tube", "Stork"))]
    for o in hidden:
        o.hide_render = True
    shoot("hq_floor2.png", (0, 0, zf(1) + 400), (0, 0, 0), 30, ortho=480)
    for o in hidden:
        o.hide_render = False
    a = math.radians(45)
    c = POD_NEAR + POD_W / 2
    shoot("hq_pod.png", ((c + 70) * math.cos(a), (c + 70) * math.sin(a), zf(1) + 40), (math.radians(65), 0, a + math.pi / 2), 24)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "hq_greybox.blend"))
    print("RESULT ok")
