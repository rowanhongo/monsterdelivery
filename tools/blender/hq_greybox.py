"""Cloud Post HQ greybox v2 (D13, D15, D16). 1 Blender unit = 1 Roblox stud. +Y north, +Z up.

Live Blender: exec(open(r"<repo>/tools/blender/hq_greybox.py").read())
  Rebuilds only the "HQ_Greybox" collection; nothing else in the scene is touched.
Headless: blender --background --factory-startup --python tools/blender/hq_greybox.py
  Also renders art/test/hq_outside.png, art/test/hq_floor2.png, art/test/hq_pod.png.

Rules this layout follows (D16):
- One slide per floor pair (Roof->3, 3->2, 2->1), all on the EAST side, each a tight loop;
  pods keep out of the east sector so the slides have room.
- One wide glass tube in the centre (fits 6); riders pick a floor and are dropped in order.
- Floors are walled in one continuous glass (no panel lines); storks fly outside. Nobody can fall: railings plus invisible walls.
  The ONLY way off the HQ is the Drop chute.
- 12 pods sit level with Floor 2 (+-1.5 studs at most), on straight 12-stud bridges (4 players
  wide) that meet Floor 2's doorways exactly. Pods alternate near/far (staggered radius).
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
R = 44  # floor radius (glass wall)
TUBE_R = 9  # fits 6 players
SLIDE_DEG = 0  # east
POD_COUNT = 12
BRIDGE_W = 12  # 4 players abreast


def zf(i):
    return BASE + i * FH


names = ["F1_Mailroom", "F2_Hatchery", "F3_JobsGear", "Roof"]
accents = [TEAL, PINK, PURPLE, BUTTER]

for i in range(4):
    z = zf(i)
    cyl(f"{names[i]}_Deck", (0, 0, z), R, 2, CREAM, 64)
    cyl(f"{names[i]}_Trim", (0, 0, z + 1.1), R + 0.4, 0.4, accents[i], 64)
    # glass walls with doorways: slide exit/entry on the east; F2 also has 12 bridge doorways
    gaps = [(SLIDE_DEG + 20, 6), (SLIDE_DEG - 20, 6)]
    if i == 1:
        gaps += [(45 + p * 270 / (POD_COUNT - 1), 7) for p in range(POD_COUNT)]
    if i == 0:
        gaps += [(270, 7)]  # drop chute doorway (south)
    if i < 3:
        glass_wall(f"{names[i]}_Glass", z + 1, R, FH - 2, gaps)
    else:
        ring_wall("Roof_Railing", z + 1, R, 4, CREAM, gaps, thick=1)  # cute railing on the open roof

# Central glass tube, with a door on every floor (north side, facing the tube's queue)
cyl("Tube_Glass", (0, 0, BASE + 1.5 * FH + 2), TUBE_R, 3 * FH + 8, GLASS, 32, alpha=0.3)
for i in range(4):
    box(f"Tube_Door_F{i + 1}", (0, TUBE_R + 0.5, zf(i) + 5), (8, 1, 8), TEAL)
    box(f"Tube_Dial_F{i + 1}", (6, TUBE_R + 2, zf(i) + 4), (2, 1, 3), PLUM)  # floor picker

# Slides: Roof->F3, F3->F2, F2->F1. Each is its own ramp on the east side, outside the glass:
# enters through the upper floor's doorway at +20 deg, curls out and down, exits through the
# lower floor's doorway at -20 deg.
LOOP_C = (R + 8, 0)  # each slide is a tight loop tucked against the east side
LOOP_R = math.hypot(R + 8 - R * math.cos(math.radians(20)), R * math.sin(math.radians(20)))
th0 = math.atan2(R * math.sin(math.radians(20)), R * math.cos(math.radians(20)) - (R + 8))  # starts at the upper floor's +20 deg doorway
for i in (3, 2, 1):
    steps = 34
    for s in range(steps):
        t = s / (steps - 1)
        th = th0 - 2 * th0 * t  # sweeps round the far (east) side to the -20 deg doorway
        x = LOOP_C[0] + LOOP_R * math.cos(th)
        y = LOOP_C[1] + LOOP_R * math.sin(th)
        z = zf(i) - FH * t + 1.5
        box(f"Slide_{i + 1}to{i}_{s}", (x, y, z), (5, 8, 1), RED, th)
        ox, oy = LOOP_C[0] + (LOOP_R + 4) * math.cos(th), LOOP_C[1] + (LOOP_R + 4) * math.sin(th)
        box(f"Slide_{i + 1}to{i}_Rail{s}", (ox, oy, z + 2), (1, 5, 3), RED, th)

# Floor 1 (Mailroom): hologram table (centre-south), drop chute (south doorway), team egg (west),
# leaderboards (north, inside the glass)
cyl("F1_HoloTable", (0, -24, zf(0) + 2.5), 9, 3, PLUM)
cyl("F1_HoloIsland", (0, -24, zf(0) + 5.5), 8, 0.4, TEAL, alpha=0.6)
cyl("F1_DropChute", (0, -(R + 6), zf(0) + 6), 6, 10, RED)
blob("F1_TeamEgg", (-28, 0, zf(0) + 9), (6, 6, 8), BUTTER)
cyl("F1_TeamPad", (-28, 0, zf(0) + 1.3), 10, 0.6, TEAL)
for k in range(5):
    a = math.radians(70 + k * 10)
    box(f"F1_Leaderboard{k}", ((R - 3) * math.cos(a), (R - 3) * math.sin(a), zf(0) + 9), (1, 7, 12), PLUM, a)

# Floor 2 (Hatchery): the Egg Shop is a ring counter around the tube, reachable from every bridge
cyl("F2_HatcheryCounterRing", (0, 0, zf(1) + 2.5), TUBE_R + 9, 3, PINK, 48)
cyl("F2_HatcheryCounterHole", (0, 0, zf(1) + 2.6), TUBE_R + 5, 3.4, CREAM, 48)
for k in range(6):
    a = math.radians(k * 60)
    cyl(f"F2_EggDisplay{k}", ((TUBE_R + 7) * math.cos(a), (TUBE_R + 7) * math.sin(a), zf(1) + 5.5), 1.5, 3, BUTTER, 12)

# Floor 3: Job Board (west half), Gear Room (north-east, clear of the slide doorways)
box("F3_JobBoard", (-(R - 4), 0, zf(2) + 9), (1, 18, 12), PLUM)
for k in range(3):
    box(f"F3_JobDesk{k}", (-(R - 14), -12 + k * 12, zf(2) + 2.5), (6, 8, 3), PURPLE)
for k in range(3):
    a = math.radians(70 + k * 18)
    box(f"F3_GearRack{k}", ((R - 6) * math.cos(a), (R - 6) * math.sin(a), zf(2) + 5), (3, 8, 8), BUTTER, a)

# Roof: stork pad (south) where the stork drops you if you choose the roof; Air Race start later
cyl("Roof_StorkPad", (0, -24, zf(3) + 1.4), 12, 0.6, TEAL)
cyl("Roof_Cap", (0, 0, zf(3) + 12), 14, 3, RED, 32)

# Cloud Pods: level with Floor 2. Alternating near/far for a staggered ring, max +-1.5 studs.
for p in range(POD_COUNT):
    deg = 45 + p * 270 / (POD_COUNT - 1)  # 45..315 deg; east kept clear for slides
    a = math.radians(deg)
    near = p % 2 == 0
    pod_r = 16
    centre = (R + 20 + pod_r) if near else (R + 44 + pod_r)
    z = zf(1) + (0 if near else 1.5)
    x, y = centre * math.cos(a), centre * math.sin(a)
    tag = f"Pod{p + 1:02d}"
    blob(f"{tag}_Cloud", (x, y, z - 5), (pod_r + 4, pod_r + 4, 6), CLOUD)
    cyl(f"{tag}_Floor", (x, y, z), pod_r, 2, CREAM, 40)
    ring_wall(f"{tag}_Rail", z + 1, pod_r, 3, PINK, [(deg + 180, 22)], segs=24, thick=0.8)
    # inside a pod, from the entrance (facing the tower) to the back:
    # entrance -> station board -> spawn pad -> crib (left) / locker (right) -> incubator arc (back)
    ex, ey = math.cos(a), math.sin(a)  # outward
    px, py = -ey, ex  # sideways
    box(f"{tag}_StationBoard", (x - ex * (pod_r - 3) + px * 7, y - ey * (pod_r - 3) + py * 7, z + 4), (1, 5, 6), PLUM, a)
    cyl(f"{tag}_Spawn", (x - ex * 3, y - ey * 3, z + 1.2), 3, 0.4, BUTTER, 24)
    box(f"{tag}_Crib", (x + px * 9, y + py * 9, z + 2.5), (6, 9, 3), PINK, a)
    box(f"{tag}_Locker", (x - px * 10, y - py * 10, z + 4), (3, 3, 6), PURPLE, a)
    for k in range(4):
        ka = a + (k - 1.5) * 0.32
        cyl(f"{tag}_Inc{k}", (x + 10 * math.cos(ka), y + 10 * math.sin(ka), z + 2.5), 1.8, 3.5, BUTTER, 16)
    # bridge: straight and radial, from Floor 2's doorway to the pod's entrance, 12 wide
    r0, r1 = R, centre - pod_r
    length = r1 - r0
    mid = (r0 + r1) / 2
    bz = (zf(1) + z) / 2
    box(f"{tag}_Bridge", (mid * ex, mid * ey, bz), (length, BRIDGE_W, 1.5), CLOUD, a)
    for side in (-1, 1):
        box(f"{tag}_BridgeRail{side}", (mid * ex + px * side * BRIDGE_W / 2, mid * ey + py * side * BRIDGE_W / 2, bz + 2), (length, 0.6, 3), PINK, a)

# Storks flying outside the glass (placeholders): body, wings, beak
for k in range(5):
    a = math.radians(k * 72 + 40)
    r = 150 + 30 * (k % 2)
    z = BASE + 20 + 15 * k
    x, y = r * math.cos(a), r * math.sin(a)
    blob(f"Stork{k}_Body", (x, y, z), (4, 2, 2), CLOUD)
    box(f"Stork{k}_Wings", (x, y, z + 1), (2, 14, 0.5), CLOUD, a)
    box(f"Stork{k}_Beak", (x + 4.5 * math.cos(a + math.pi / 2), y + 4.5 * math.sin(a + math.pi / 2), z), (3, 0.6, 0.6), BUTTER, a + math.pi / 2)

# Cloud layer far below
for k in range(40):
    a = k * 2.399
    r = 30 + (k * 37) % 360
    blob(f"CloudLayer{k}", (r * math.cos(a), r * math.sin(a), 0), (60, 45, 12), CLOUD)

# Scale figures (5-stud players): one on a bridge, one at the hatchery counter
a = math.radians(45)
cyl("ScalePlayer_Bridge", ((R + 10) * math.cos(a), (R + 10) * math.sin(a), zf(1) + 3.3), 1, 5, PLUM, 12)
cyl("ScalePlayer_Shop", (TUBE_R + 12, 0, zf(1) + 3.6), 1, 5, PLUM, 12)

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

    shoot("hq_outside.png", (0, -360, 330), (math.radians(64), 0, 0), 30)
    # straight down onto Floor 2 with the floors above hidden: shows bridges meeting doorways
    hidden = [o for o in COLL.objects if o.name.startswith(("F3_", "Roof", "Tube", "Slide_4", "Slide_3", "Stork"))]
    for o in hidden:
        o.hide_render = True
    shoot("hq_floor2.png", (0, 0, zf(1) + 400), (0, 0, 0), 30, ortho=270)
    for o in hidden:
        o.hide_render = False
    a = math.radians(45)
    c = R + 20 + 16
    shoot("hq_pod.png", ((c + 22) * math.cos(a), (c + 22) * math.sin(a), zf(1) + 14), (math.radians(78), 0, a + math.pi / 2), 22)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "hq_greybox.blend"))
    print("RESULT ok")
