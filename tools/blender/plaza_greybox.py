"""Parcel Plaza greybox (D11). 1 Blender unit = 1 Roblox stud. +Y is north.

    blender --background --factory-startup --python tools/blender/plaza_greybox.py

Writes art/test/plaza_top.png, art/test/plaza_eye.png and art/test/plaza_greybox.blend.
Walk speed is 18 studs/s, so the plaza (radius 120) is about 13 s edge to edge.
"""

import math
import os

import bpy

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "art", "test")
os.makedirs(OUT, exist_ok=True)

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene


def srgb(h):
    h = h.lstrip("#")
    c = [int(h[i : i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple((x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4) for x in c) + (1,)


MATS = {}


def mat(hexcol):
    if hexcol not in MATS:
        m = bpy.data.materials.new(hexcol)
        m.diffuse_color = srgb(hexcol)
        m.use_nodes = True
        b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        b.inputs["Base Color"].default_value = srgb(hexcol)
        b.inputs["Roughness"].default_value = 0.9
        MATS[hexcol] = m
    return MATS[hexcol]


def box(loc, size, hexcol, rot_z=0.0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=(0, 0, rot_z))
    o = bpy.context.object
    o.scale = size
    o.data.materials.append(mat(hexcol))
    return o


def disc(loc, r, h, hexcol, verts=48):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=r, depth=h, location=loc)
    bpy.context.object.data.materials.append(mat(hexcol))
    return bpy.context.object


KRAFT, RED, TEAL, CREAM, PLUM, BUTTER, PURPLE, GRASS = (
    "#E8B67A", "#E8505B", "#2BB3A3", "#FFF4E0", "#3B2A4A", "#FFD45C", "#A877FF", "#9BDB7A",
)

# Ground and paving
disc((0, 0, -0.5), 400, 1, GRASS, 64)
disc((0, 0, 0.1), 120, 0.4, CREAM, 64)

# Low boundary wall with a gap at the north gate
for i in range(36):
    a = math.radians(i * 10 + 5)
    if abs(math.degrees(a) - 90) < 12:
        continue
    box((122 * math.cos(a), 122 * math.sin(a), 1.5), (21, 2, 3), KRAFT, a + math.pi / 2)

# North: plain gate, route board BESIDE it (east side, set back into the wall line)
box((-14, 120, 9), (3, 3, 18), KRAFT)
box((14, 120, 9), (3, 3, 18), KRAFT)
box((0, 120, 19), (32, 3, 3), RED)
box((34, 116, 7), (20, 2, 10), PLUM)  # route board face
box((34, 116.6, 7), (18, 1, 8), CREAM)

# Centre: shop building
box((0, 0, 11), (54, 40, 22), KRAFT)
box((0, 0, 23.5), (58, 44, 3), RED)  # roof
box((0, 21.5, 9), (30, 3, 3), TEAL)  # egg shop counter, north face
box((0, 23, 15), (34, 4, 1), TEAL)  # egg shop awning
box((-28.5, 0, 9), (3, 22, 3), BUTTER)  # gear shop counter, west
box((28.5, 0, 9), (3, 22, 3), PURPLE)  # job shop counter, east

# Stations: six per side on an arc, counters facing the centre
for side in (-1, 1):
    for i in range(6):
        ang = math.radians(130 + i * 20) if side < 0 else math.radians(50 - i * 20)
        x, y = 88 * math.cos(ang), 88 * math.sin(ang)
        face = math.atan2(-y, -x) - math.pi / 2
        box((x, y, 5), (18, 12, 10), KRAFT, face)
        box((x, y, 11), (20, 14, 2), RED, face)
        cx, cy = 80 * math.cos(ang), 80 * math.sin(ang)
        box((cx, cy, 2), (14, 3, 4), TEAL, face)

# South: spawn between the Locker wall (west) and the Team Mission pad (east)
disc((0, -108, 0.5), 8, 0.6, BUTTER)
box((-34, -104, 7), (24, 4, 14), PURPLE)  # locker wall
disc((34, -104, 0.5), 11, 0.6, TEAL)  # team mission pad

# Scale figures (a 5-stud player) at spawn and at the egg shop
for p in ((0, -108), (0, 28)):
    bpy.ops.mesh.primitive_cylinder_add(radius=1, depth=5, location=(p[0], p[1], 3.3))
    bpy.context.object.data.materials.append(mat(PLUM))

world = bpy.data.worlds.new("Sky")
scene.world = world
world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value = srgb("#FFD9B0")
world.node_tree.nodes["Background"].inputs[1].default_value = 1.4
bpy.ops.object.light_add(type="SUN", rotation=(math.radians(50), 0, math.radians(-35)))
bpy.context.object.data.energy = 2.5

engines = [i.identifier for i in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items]
scene.render.engine = next((e for e in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE") if e in engines), engines[0])
scene.view_settings.view_transform = "Standard"


def shoot(name, loc, rot, ortho=None, w=1280, h=720, lens=24):
    bpy.ops.object.camera_add(location=loc, rotation=rot)
    cam = bpy.context.object
    if ortho:
        cam.data.type = "ORTHO"
        cam.data.ortho_scale = ortho
    else:
        cam.data.lens = lens
    scene.camera = cam
    scene.render.resolution_x, scene.render.resolution_y = w, h
    scene.render.filepath = os.path.join(OUT, name)
    bpy.ops.render.render(write_still=True)


shoot("plaza_top.png", (0, 0, 300), (0, 0, 0), ortho=285, w=1000, h=1000)
# Third-person view from behind a player at the spawn, looking north at the shop
shoot("plaza_eye.png", (0, -126, 13), (math.radians(80), 0, 0), lens=22)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "plaza_greybox.blend"))
print("RESULT ok")
