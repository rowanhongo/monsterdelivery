"""Parcel Plaza greybox (D11). 1 Blender unit = 1 Roblox stud. +Y is north.

    blender --background --factory-startup --python tools/blender/plaza_greybox.py

Writes art/test/plaza_top.png, art/test/plaza_eye.png and art/test/plaza_greybox.blend.
Walk speed is 18 studs/s, so the plaza (radius 150) is about 17 s edge to edge.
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

# Ground and paving. Radius 150: about 17 s edge to edge at walk speed 18.
R = 150
disc((0, 0, -0.5), 500, 1, GRASS, 64)
disc((0, 0, 0.1), R, 0.4, CREAM, 64)

# Low boundary kerb with a gap at the north gate
for i in range(48):
    a = math.radians(i * 7.5 + 3.75)
    if abs(math.degrees(a) - 90) < 9:
        continue
    box(((R + 2) * math.cos(a), (R + 2) * math.sin(a), 1.5), (20, 2, 3), KRAFT, a + math.pi / 2)

# North: plain gate. Route Board BESIDE it (east). Team Mission giant egg on the west side.
box((-14, R, 9), (3, 3, 18), KRAFT)
box((14, R, 9), (3, 3, 18), KRAFT)
box((0, R, 19), (32, 3, 3), RED)
box((36, R - 6, 7), (22, 2, 10), PLUM)  # route board
box((36, R - 5.4, 7), (20, 1, 8), CREAM)
disc((-38, R - 14, 0.5), 12, 0.6, TEAL)  # team mission pad
bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=12, radius=7, location=(-38, R - 14, 9))
egg = bpy.context.object
egg.scale = (1, 1, 1.3)
egg.data.materials.append(mat(BUTTER))  # the giant Team Egg

# Centre: three separate market stalls (egg north, gear south-west, job south-east)
def stall(x, y, face, counter, awning):
    box((x, y, 3), (16, 8, 6), KRAFT, face)  # counter block
    box((x, y, 6.5), (16, 8, 1), counter, face)  # counter top
    for dx in (-7, 7):
        px = x + dx * math.cos(face)
        py = y + dx * math.sin(face)
        box((px, py, 7), (1, 1, 14), KRAFT, face)  # posts
    box((x, y, 14.5), (20, 12, 1.5), awning, face)  # awning

stall(0, 26, 0.0, TEAL, TEAL)  # Egg Shop
stall(-24, -14, math.radians(120), BUTTER, RED)  # Gear Shop
stall(24, -14, math.radians(-120), PURPLE, RED)  # Job Shop

# South (old spawn spot): leaderboards
for i, lx in enumerate((-36, -18, 0, 18, 36)):
    box((lx, -R + 22, 8), (14, 2, 16), PLUM)
    box((lx, -R + 22.6, 9), (12, 1, 12), CREAM)

# Posts: 12 open square plots, 6 per side, open on the side facing the centre.
# Border is a low postal kerb with corner postbox posts (no wooden fence).
PLOT = 26
for side in (-1, 1):
    for i in range(6):
        ang = math.radians(135 + i * 18) if side < 0 else math.radians(45 - i * 18)
        cx, cy = 114 * math.cos(ang), 114 * math.sin(ang)
        face = math.atan2(-cy, -cx)  # direction to the centre
        ux, uy = math.cos(face), math.sin(face)  # toward centre
        vx, vy = -uy, ux  # along the front
        h = PLOT / 2
        box((cx, cy, 0.45), (PLOT, PLOT, 0.3), "#F3DFC1", face)  # plot floor
        # back and two sides (front stays open)
        box((cx - ux * h, cy - uy * h, 1), (1.2, PLOT, 2), RED, face)
        for s in (-1, 1):
            box((cx + vx * h * s, cy + vy * h * s, 1), (PLOT, 1.2, 2), RED, face)
        for a in (-1, 1):
            for b in (-1, 1):
                box((cx + ux * h * a + vx * h * b, cy + uy * h * a + vy * h * b, 2.5), (2, 2, 5), TEAL, face)
        # inside: spawn pad, incubators, crib (nursery), locker, station board at the entrance
        disc((cx, cy, 0.7), 3, 0.3, BUTTER, 24)
        for k in range(4):
            off = -6 + k * 4
            box((cx - ux * 9 + vx * off, cy - uy * 9 + vy * off, 1.5), (2.5, 2.5, 3), CREAM, face)
        box((cx + vx * 9 - ux * 2, cy + vy * 9 - uy * 2, 1.5), (6, 9, 3), "#FF9EC4", face)  # crib
        box((cx - vx * 10 - ux * 2, cy - vy * 10 - uy * 2, 3), (3, 4, 6), PURPLE, face)  # locker
        box((cx + ux * (h + 2) + vx * 10, cy + uy * (h + 2) + vy * 10, 4), (1, 6, 8), PLUM, face)  # board

# Scale figures (a 5-stud player) at a post and at the egg stall
for p in ((114 * math.cos(math.radians(135)), 114 * math.sin(math.radians(135))), (0, 34)):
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


shoot("plaza_top_v2.png", (0, 0, 300), (0, 0, 0), ortho=330, w=1000, h=1000)
# Third-person view from behind a player spawning in a post, looking at the stalls
shoot("plaza_eye_v2.png", (-101, 101, 16), (math.radians(76), 0, math.radians(-135)), lens=20)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "plaza_greybox_v2.blend"))
print("RESULT ok")
