"""Cloud Post HQ greybox (D13, D15). 1 Blender unit = 1 Roblox stud. +Y is north, +Z is up.

Live Blender: exec(open(r"<repo>/tools/blender/hq_greybox.py").read())
  Rebuilds only the "HQ_Greybox" collection; nothing else in the scene is touched.
Headless: blender --background --factory-startup --python tools/blender/hq_greybox.py
  Also renders art/test/hq_outside.png and art/test/hq_pod.png.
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


def mat(hexcol):
    name = "HQ_" + hexcol
    m = bpy.data.materials.get(name)
    if m is None:
        m = bpy.data.materials.new(name)
        m.diffuse_color = srgb(hexcol)
        m.use_nodes = True
        b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        b.inputs["Base Color"].default_value = srgb(hexcol)
        b.inputs["Roughness"].default_value = 0.9
    return m


def place(o, hexcol, name):
    for c in o.users_collection:
        c.objects.unlink(o)
    COLL.objects.link(o)
    o.name = name
    o.data.materials.append(mat(hexcol))
    return o


def box(name, loc, size, hexcol, rz=0.0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=(0, 0, rz))
    o = bpy.context.object
    o.scale = size
    return place(o, hexcol, name)


def cyl(name, loc, r, h, hexcol, verts=32):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=r, depth=h, location=loc)
    return place(bpy.context.object, hexcol, name)


def blob(name, loc, scale, hexcol):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=8, location=loc)
    o = bpy.context.object
    o.scale = scale
    bpy.ops.object.shade_smooth()
    return place(o, hexcol, name)


KRAFT, RED, TEAL, CREAM, PLUM, BUTTER, PURPLE, PINK, CLOUD = (
    "#E8B67A", "#E8505B", "#2BB3A3", "#FFF4E0", "#3B2A4A", "#FFD45C", "#A877FF", "#FF9EC4", "#FFFFFF",
)

BASE = 200  # tower sits 200 studs above the cloud layer's top
FLOOR_H = 26
R_TOWER = 34
floors = [
    ("F1_Mailroom", TEAL),
    ("F2_Hatchery", PINK),
    ("F3_JobsGear", PURPLE),
    ("Roof_StorkPad", BUTTER),
]
for i, (name, accent) in enumerate(floors):
    z = BASE + i * FLOOR_H
    cyl(name + "_Deck", (0, 0, z), R_TOWER + (8 if i < 3 else 4), 2, CREAM, 48)  # walkable deck with balcony
    cyl(name + "_Trim", (0, 0, z + 1.2), R_TOWER + (8 if i < 3 else 4) + 0.6, 0.6, accent, 48)
    if i < 3:
        # open-sided floor: a few pillars and a ceiling, so you can see out
        for k in range(6):
            a = math.radians(k * 60)
            box(f"{name}_Pillar{k}", (R_TOWER * math.cos(a), R_TOWER * math.sin(a), z + FLOOR_H / 2), (2, 2, FLOOR_H - 2), KRAFT)
cyl("Roof_Cap", (0, 0, BASE + 3 * FLOOR_H + 12), 12, 4, RED, 32)

# Floor 1: hologram route table, drop chute, team egg, leaderboards
cyl("F1_HoloTable", (14, 10, BASE + 3), 7, 3, PLUM)
cyl("F1_HoloIsland", (14, 10, BASE + 6), 6, 0.4, TEAL)
cyl("F1_DropChute", (0, -(R_TOWER + 4), BASE + 4), 5, 8, RED)
blob("F1_TeamEgg", (-16, 10, BASE + 8), (5, 5, 6.5), BUTTER)
for k in range(4):
    box(f"F1_Leaderboard{k}", (-18 + k * 9, 24, BASE + 7), (7, 1, 10), PLUM)
# Floor 2: hatchery counter; Floor 3: job board + gear racks
box("F2_HatcheryCounter", (0, 14, BASE + FLOOR_H + 3), (26, 5, 5), PINK)
box("F3_JobBoard", (-12, 18, BASE + 2 * FLOOR_H + 6), (14, 1, 10), PLUM)
box("F3_GearRack", (14, 12, BASE + 2 * FLOOR_H + 4), (10, 4, 7), BUTTER)
# Roof: stork pad
cyl("Roof_StorkPad", (0, -18, BASE + 3 * FLOOR_H + 1.5), 10, 1, TEAL)

# Suck-up tube (centre) and spiral slide (outside, Floor 2 down to Floor 1)
cyl("Tube", (0, 0, BASE + 1.5 * FLOOR_H), 4, 3 * FLOOR_H + 6, "#9FE1CB", 24)
for s in range(28):
    t = s / 27
    a = math.radians(-90 + 360 * t)
    r = R_TOWER + 14
    box(f"Slide{s}", (r * math.cos(a), r * math.sin(a), BASE + FLOOR_H - FLOOR_H * t + 1), (6, 4, 1), RED, a + math.pi / 2)

# 12 Cloud Pods around Floor 2, at different heights; sizes show growth (S, M, L)
sizes = [1.0, 1.3, 1.6]
for p in range(12):
    a = math.radians(p * 30 + 15)
    r = 100 + (p % 3) * 12
    z = BASE + FLOOR_H + [-8, 0, 8, 4][p % 4]
    s = sizes[p % 3]
    x, y = r * math.cos(a), r * math.sin(a)
    blob(f"Pod{p + 1:02d}_Cloud", (x, y, z - 4 * s), (16 * s, 16 * s, 5 * s), CLOUD)
    cyl(f"Pod{p + 1:02d}_Floor", (x, y, z), 13 * s, 1.5, CREAM)
    for k in range(int(2 + 2 * s)):  # incubators
        ka = a + math.pi + (k - 1.5) * 0.35
        cyl(f"Pod{p + 1:02d}_Inc{k}", (x + 8 * s * math.cos(ka), y + 8 * s * math.sin(ka), z + 2.5), 1.6, 3.5, BUTTER, 16)
    box(f"Pod{p + 1:02d}_Crib", (x + 5 * math.cos(a), y + 5 * math.sin(a), z + 2), (7 * s, 4, 2.5), PINK, a)
    box(f"Pod{p + 1:02d}_Locker", (x - 6 * math.sin(a), y + 6 * math.cos(a), z + 3.5), (2.5, 2.5, 6), PURPLE, a)
    # cloud bridge to Floor 2's balcony
    d = r - (R_TOWER + 8) - 13 * s
    mid = R_TOWER + 8 + d / 2
    box(f"Pod{p + 1:02d}_Bridge", (mid * math.cos(a), mid * math.sin(a), (z + BASE + FLOOR_H) / 2), (d, 5, 1), CLOUD, a)

# Cloud layer far below (hides the swap to the island)
for k in range(40):
    a = k * 2.399
    r = 30 + (k * 37) % 330
    blob(f"CloudLayer{k}", (r * math.cos(a), r * math.sin(a), 0), (60, 45, 12), CLOUD)

# 5-stud scale figure standing in Pod 1
a = math.radians(15)
cyl("ScalePlayer", (100 * math.cos(a), 100 * math.sin(a), BASE + FLOOR_H - 8 + 3.3), 1, 5, PLUM, 12)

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

    def shoot(name, loc, rot, lens):
        bpy.ops.object.camera_add(location=loc, rotation=rot)
        scene.camera = bpy.context.object
        scene.camera.data.lens = lens
        scene.camera.data.clip_end = 5000
        scene.render.resolution_x, scene.render.resolution_y = 1280, 720
        scene.render.filepath = os.path.join(OUT, name)
        bpy.ops.render.render(write_still=True)

    shoot("hq_outside.png", (0, -330, 330), (math.radians(68), 0, 0), 30)
    # from behind a player in Pod 1, looking at the tower
    shoot("hq_pod.png", (128 * math.cos(a), 128 * math.sin(a), BASE + FLOOR_H + 6), (math.radians(84), 0, a + math.pi / 2), 22)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "hq_greybox.blend"))
    print("RESULT ok")
