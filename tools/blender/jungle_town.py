"""Jungle island town (plan agreed 2026-11-19, sketch v3): a 1,000 x 1,000 stud street grid.

Six north-south streets (x = 0..1000) and six east-west streets (y = 0..940), 32 studs wide.
A river crosses between y = 410 and 470; only x = 200 and x = 800 cross it, on log bridges.
The stork landing is south of (500, 0); the plaza with the giant tree fills block (400-600, 140-340).
16 houses, each with its door facing a street. Every street segment carries at most one fixed
hazard: a jungle pit (jump), a fallen log (slide) or a root hump (hop). Barricades are one kit
piece the game places per route.

Modular like the Jungle Juice map kit: every distinct piece (each house, each tree type, each
street length, each hazard, each ground tile) is its own collection in "TownKit", built at the
origin, one mesh per palette colour. "Town" holds linked copies (shared meshes) placed by the
layout, so editing one kit piece changes every copy. Look inspired by a cartoon jungle village:
gourd huts with leaf-thatch domes, pale tree-tower homes, striped domes, stilt huts, ringed
palms. No signs or text.

1 Blender unit = 1 stud. +X east, +Y north, +Z up. A house's door faces its local +Y.
Headless: blender -b --factory-startup -P tools/blender/jungle_town.py
  -> art/jungle_town/jungle_town.blend, layout.json, render_*.png
  -> Desktop/Roblox Assets/monster-delivery/jungle_town/<piece>.fbx (pivot = piece origin)
"""

import json
import math
import os
import random

import bmesh
import bpy
from mathutils import Matrix, Vector

ROOT = r"C:\Users\rowan\Desktop\Github\monster-delivery"
OUT = os.path.join(ROOT, "art", "jungle_town")
EXPORT = r"C:\Users\rowan\Desktop\Roblox Assets\monster-delivery\jungle_town"
os.makedirs(OUT, exist_ok=True)
if bpy.app.background:
    bpy.ops.wm.read_factory_settings(use_empty=True)

# ---------------------------------------------------------------- palette and helpers
PAL = {
    "Grass": "4C9A36", "GrassDark": "3A7D2B", "Moss": "6E9E36", "Vine": "3E7A2A",
    "Sand": "D9B07A", "SandDark": "BA8D57", "Stone": "CFC2A0", "StoneLight": "E2D8BC",
    "StoneDark": "9C8B66", "StoneMoss": "9DB27A", "Soil": "6B4A2E", "SoilDark": "3E2A1A",
    "Trunk": "C8955C", "PalmRing": "8E6238", "TrunkBark": "8A5A32", "TrunkBarkDark": "694226",
    "TrunkDark": "694226", "LeafLime": "B4D94A", "LeafBright": "86C440", "LeafMid": "4F9A32",
    "LeafDeep": "2E6A28", "Water": "4FC3E0", "WaterDeep": "2E9CC0", "HouseCream": "F4E7C8",
    "HouseOrange": "F2963B", "HouseYellow": "F7C948", "HouseWhite": "F1EEE4", "HousePink": "F6B7C4",
    "Stripe": "2F5A26", "Thatch": "B98E4A", "Wood": "B9783E", "WoodLight": "D29A5A",
    "WoodDark": "8C5628", "Rope": "8A6A3E", "Door": "7A4527", "DoorRound": "3F8FC0",
    "Window": "4A3020", "DoorDark": "2A1A10", "Red": "D8402F", "White": "F6F1E7", "Flower": "FF7FA8",
    "FlowerYellow": "FFD23F", "Coconut": "7A4B26",
}


def hx(h):
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple((x / 12.92) if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c) + (1,)


def mat(name):
    m = bpy.data.materials.get("JT_" + name)
    if m:
        return m
    m = bpy.data.materials.new("JT_" + name)
    m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = hx(PAL[name])
    b.inputs["Roughness"].default_value = 0.85
    m.diffuse_color = hx(PAL[name])
    return m


def coll(name, parent=None):
    c = bpy.data.collections.get(name)
    if not c:
        c = bpy.data.collections.new(name)
        (parent or bpy.context.scene.collection).children.link(c)
    return c


class Acc:
    """Accumulates geometry per material, then emits one object per material."""

    def __init__(s, name, col):
        s.name, s.col, s.bms = name, col, {}

    def _put(s, m, bm, M):
        bmesh.ops.transform(bm, matrix=M, verts=bm.verts)
        me = bpy.data.meshes.new("t")
        bm.to_mesh(me)
        bm.free()
        s.bms.setdefault(m, bmesh.new()).from_mesh(me)
        bpy.data.meshes.remove(me)

    def box(s, m, c, size, rot=(0, 0, 0), bevel=0.0):
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0)
        for v in bm.verts:
            v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
        if bevel > 0:
            bmesh.ops.bevel(bm, geom=list(bm.edges), offset=min(bevel, min(size) * 0.45),
                            segments=1, affect="EDGES", profile=0.5)
        M = (Matrix.Translation(Vector(c)) @ Matrix.Rotation(rot[2], 4, "Z")
             @ Matrix.Rotation(rot[1], 4, "Y") @ Matrix.Rotation(rot[0], 4, "X"))
        s._put(m, bm, M)

    def cyl(s, m, a, b, r, n=10, r2=None):
        bm = bmesh.new()
        a, b = Vector(a), Vector(b)
        d = b - a
        bmesh.ops.create_cone(bm, cap_ends=True, segments=n, radius1=r,
                              radius2=r if r2 is None else r2, depth=d.length)
        q = Vector((0, 0, 1)).rotation_difference(d.normalized())
        s._put(m, bm, Matrix.Translation((a + b) / 2) @ q.to_matrix().to_4x4())

    def ball(s, m, c, r, sc=(1, 1, 1), sub=2, cut=None):
        """Icosphere; cut = z (local, before scale) below which verts are flattened."""
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=r)
        for v in bm.verts:
            if cut is not None and v.co.z < cut:
                v.co.z = cut
            v.co = Vector((v.co.x * sc[0], v.co.y * sc[1], v.co.z * sc[2]))
        s._put(m, bm, Matrix.Translation(Vector(c)))

    def leaf(s, m, base, yaw, length, width, droop=0.5, lift=0.35, parts=3):
        """A drooping blade from `base`: `parts` flat boxes along a falling arc."""
        x, y, z = base
        pitch = lift
        for i in range(parts):
            seg = length / parts
            w = width * (1 - 0.25 * i)
            dx, dz = math.cos(pitch) * seg, math.sin(pitch) * seg
            cx = x + math.cos(yaw) * dx / 2
            cy = y + math.sin(yaw) * dx / 2
            s.box(m, (cx, cy, z + dz / 2), (seg * 1.08, w, 0.35), rot=(0, -pitch, yaw))
            x += math.cos(yaw) * dx
            y += math.sin(yaw) * dx
            z += dz
            pitch -= droop

    def done(s):
        objs = []
        for m, bm in s.bms.items():
            me = bpy.data.meshes.new(s.name + "_" + m)
            bm.normal_update()
            bm.to_mesh(me)
            bm.free()
            me.materials.append(mat(m))
            o = bpy.data.objects.new(s.name + "_" + m, me)
            s.col.objects.link(o)
            objs.append(o)
        return objs


KIT = coll("TownKit")
TOWN = coll("Town")
kit_objs = {}


def piece(name, seed=0):
    A = Acc(name, coll(name, KIT))
    return A, random.Random(seed)


def finish(name, A):
    kit_objs[name] = A.done()


# ---------------------------------------------------------------- town plan
W, H = 32, 16  # street width, half width
XS = [0, 200, 400, 600, 800, 1000]
YS = [0, 140, 340, 540, 740, 940]
RIVER = (410, 470)
BRIDGES = (200, 800)
LANDING = (500, -84)
PLAZA = (500, 240)
STREET_TOP = 0.15

HOUSES = [  # (number, x, y, facing street side: N/S/E/W)
    (1, 100, 894, "N"), (2, 300, 786, "S"), (3, 700, 894, "N"), (4, 954, 840, "E"),
    (5, 46, 640, "W"), (6, 500, 694, "N"), (7, 954, 640, "E"), (8, 300, 586, "S"),
    (9, 700, 586, "S"), (10, 46, 240, "W"), (11, 900, 294, "N"), (12, 900, 186, "S"),
    (13, 100, 46, "S"), (14, 300, 94, "N"), (15, 700, 46, "S"), (16, 500, 786, "S"),
]
FACE = {"N": 0.0, "S": math.pi, "E": -math.pi / 2, "W": math.pi / 2}

# hazards per segment (no pits since 2026-11-22: runs only bump, never fall): ("V", x, y0) runs north from junction (x, y0); ("H", y, x0) runs east
HAZ = {
    ("V", 0, 140): "Log", ("V", 200, 540): "Log", ("V", 600, 140): "Log", ("V", 800, 740): "Log",
    ("V", 1000, 540): "Log", ("V", 600, 740): "Log", ("H", 940, 400): "Log", ("H", 540, 800): "Log",
    ("H", 340, 0): "Log",
    ("V", 200, 740): "Root", ("V", 400, 540): "Root", ("V", 800, 140): "Root", ("V", 1000, 0): "Root",
    ("H", 740, 600): "Root", ("H", 140, 200): "Root", ("H", 0, 800): "Root", ("H", 540, 0): "Root",
}


# ---------------------------------------------------------------- kit: ground and streets
def ground(name, sx, sy, seed):
    A, rng = piece(name, seed)
    A.box("Grass", (0, 0, -1.5), (sx, sy, 3), bevel=0.8)
    for _ in range(int(sx * sy / 500)):
        x, y = rng.uniform(-sx / 2 + 4, sx / 2 - 4), rng.uniform(-sy / 2 + 4, sy / 2 - 4)
        roll = rng.random()
        if roll < 0.3:
            A.box("Moss", (x, y, 0.05), (rng.uniform(5, 12), rng.uniform(4, 9), 0.3), rot=(0, 0, rng.uniform(0, 3)), bevel=0.12)
        elif roll < 0.5:  # a big flat jungle leaf on the floor
            A.leaf(rng.choice(["LeafDeep", "LeafMid"]), (x, y, 0.2), rng.uniform(0, math.tau), 5, 3.2, droop=0.25, lift=0.25, parts=2)
        elif roll < 0.8:
            A.ball("GrassDark", (x, y, 0), rng.uniform(1.5, 3.5), sc=(1.4, 1, 0.35), sub=1, cut=0)
        else:
            col = rng.choice(["Flower", "FlowerYellow", "White"])
            for k in range(3):
                A.ball(col, (x + rng.uniform(-1, 1), y + rng.uniform(-1, 1), 0.4), 0.45, sub=1)
    finish(name, A)


def street_slab(A, rng, y0, y1):
    """Sand slab along local Y from y0 to y1, stone kerbs on both sides."""
    if y1 - y0 < 0.5:
        return
    A.box("Sand", (0, (y0 + y1) / 2, STREET_TOP - 1), (W, y1 - y0, 2))
    for sx in (-1, 1):
        y = y0
        while y < y1 - 0.5:
            l = min(rng.uniform(5, 8), y1 - y)
            A.box(rng.choice(["Stone", "Stone", "StoneDark"]), (sx * (H - 1.2), y + l / 2, STREET_TOP + 0.05),
                  (2.4, l - 0.3, 0.9), bevel=0.35)
            y += l
    for _ in range(int((y1 - y0) / 18)):
        sx = rng.choice((-1, 1))
        A.box("Moss", (sx * rng.uniform(9, 13), rng.uniform(y0 + 2, y1 - 2), STREET_TOP + 0.02),
              (rng.uniform(3, 6), rng.uniform(4, 9), 0.25), rot=(0, 0, rng.uniform(-0.3, 0.3)), bevel=0.1)
    for _ in range(int((y1 - y0) / 14)):
        A.box("SandDark", (rng.uniform(-10, 10), rng.uniform(y0 + 2, y1 - 2), STREET_TOP),
              (rng.uniform(2, 5), rng.uniform(2, 4), 0.25), rot=(0, 0, rng.uniform(0, 3)), bevel=0.1)


def street(name, L, seed, pit=False):
    """Segment of length L centred on the origin along Y; a pit (12 long, 18 deep) at the centre."""
    A, rng = piece(name, seed)
    if not pit:
        street_slab(A, rng, -L / 2, L / 2)
    else:
        g = 6
        street_slab(A, rng, -L / 2, -g)
        street_slab(A, rng, g, L / 2)
        # pit walls and floor
        A.box("SoilDark", (0, 0, -18), (W, 2 * g, 1))
        for sy in (-1, 1):
            A.box("Soil", (0, sy * (g + 0.6), -8.5), (W, 1.2, 17.5))
            for k in range(5):  # roots poking out of the lips
                x = rng.uniform(-13, 13)
                A.cyl("TrunkDark", (x, sy * g, STREET_TOP - 0.4), (x + rng.uniform(-2, 2), sy * (g - 2.2), -3), 0.45, n=6)
            A.box("LeafMid", (0, sy * (g + 0.2), STREET_TOP + 0.1), (W - 2, 0.6, 0.5))
        for sx in (-1, 1):
            A.box("Soil", (sx * (H + 0.6), 0, -8.5), (1.2, 2 * g + 2.4, 17.5))
    finish(name, A)


def junction(name, seed):
    A, rng = piece(name, seed)
    A.box("Sand", (0, 0, STREET_TOP - 1), (W, W, 2))
    for cx in (-1, 1):
        for cy in (-1, 1):
            A.box("Stone", (cx * (H - 1.2), cy * (H - 1.2), STREET_TOP + 0.05), (2.4, 2.4, 0.9), bevel=0.4)
    finish(name, A)


def log_bridge(name, seed, L=60):
    A, rng = piece(name, seed)
    y = -L / 2
    while y < L / 2 - 0.5:
        A.cyl(rng.choice(["Wood", "WoodDark"]), (-H, y + 1, STREET_TOP - 0.9), (H, y + 1, STREET_TOP - 0.9), 1.0, n=8)
        y += 2.05
    for sx in (-1, 1):
        A.cyl("TrunkDark", (sx * (H + 1), -L / 2, -0.5), (sx * (H + 1), L / 2, -0.5), 1.3, n=8)
        for py in (-L / 2 + 2, 0, L / 2 - 2):
            A.cyl("Trunk", (sx * (H + 1), py, -8), (sx * (H + 1), py, 5), 0.8, n=8)
        A.cyl("Rope", (sx * (H + 1), -L / 2 + 2, 4.6), (sx * (H + 1), L / 2 - 2, 4.6), 0.3, n=6)
    finish(name, A)


def river(name, seed, L=200):
    """River strip along X, centred on the origin, banks at y = +-30."""
    A, rng = piece(name, seed)
    A.box("WaterDeep", (0, 0, -9), (L, 60, 2))
    A.box("Water", (0, 0, -4.3), (L, 58, 0.6))
    for sy in (-1, 1):
        bm_verts = [(-L / 2, sy * 30, 0), (L / 2, sy * 30, 0), (L / 2, sy * 20, -9), (-L / 2, sy * 20, -9)]
        bm = bmesh.new()
        vs = [bm.verts.new(v) for v in bm_verts]
        bm.faces.new(vs if sy < 0 else list(reversed(vs)))
        A._put("Soil", bm, Matrix.Identity(4))
        for _ in range(int(L / 9)):
            x = rng.uniform(-L / 2 + 2, L / 2 - 2)
            t = rng.uniform(0.2, 0.8)
            if rng.random() < 0.5:
                A.ball("StoneDark", (x, sy * (30 - 10 * t), -9 * t), rng.uniform(1.2, 2.6), sc=(1.3, 1, 0.7), sub=1)
            else:
                for k in range(4):  # reeds
                    A.cyl("LeafMid", (x + k * 0.5, sy * (30 - 10 * t), -9 * t), (x + k * 0.6, sy * (30 - 10 * t), -9 * t + rng.uniform(3, 5)), 0.15, n=4)
    finish(name, A)


def river_rail(name, seed):
    """Log rail where a street stops at the river bank."""
    A, rng = piece(name, seed)
    for sx in (-1, 1):
        A.cyl("Trunk", (sx * (H - 2), 0, 0), (sx * (H - 2), 0, 5), 1.0, n=8)
    A.cyl("WoodDark", (-H - 1, 0, 3.6), (H + 1, 0, 3.6), 0.9, n=8)
    A.cyl("WoodDark", (-H - 1, 0, 1.6), (H + 1, 0, 1.6), 0.7, n=8)
    finish(name, A)


# ---------------------------------------------------------------- kit: hazards
def log_duck(name, seed):
    """Fallen log across the street: bottom 4.2 studs up (standing hits it, sliding clears it)."""
    A, rng = piece(name, seed)
    A.cyl("Trunk", (-H - 4, 0, 5.6), (H + 4, 0, 5.6), 1.4, n=12)
    for sx in (-1, 1):  # forked posts it rests on
        A.cyl("TrunkDark", (sx * (H + 2), 0, 0), (sx * (H + 2), 0, 4.6), 1.1, n=8)
        A.cyl("TrunkDark", (sx * (H + 2), 0, 4.2), (sx * (H + 3.4), 0, 7.4), 0.5, n=6)
        A.cyl("TrunkDark", (sx * (H + 2), 0, 4.2), (sx * (H + 0.6), 0, 7.4), 0.5, n=6)
    for _ in range(6):
        x = rng.uniform(-H, H)
        A.ball(rng.choice(["LeafMid", "LeafBright"]), (x, 0, 7.0), rng.uniform(0.9, 1.5), sc=(1.4, 1, 0.6), sub=1)
    for _ in range(4):  # vines hanging off the front and back, above head-clearance
        x = rng.uniform(-H + 2, H - 2)
        A.box("LeafMid", (x, rng.choice([-1.3, 1.3]), 4.8), (0.3, 0.3, 1.8))
    finish(name, A)


def root_hop(name, seed):
    """Thick roots humped across the street, about 2.6 studs high: hop over."""
    A, rng = piece(name, seed)
    for k, (dy, r) in enumerate(((0, 1.3), (-1.6, 0.8), (1.5, 0.7))):
        pts = [(-H - 3 + i * (W + 6) / 6, dy + rng.uniform(-0.4, 0.4), STREET_TOP + r * 0.9 + (0.5 if i % 2 else 0)) for i in range(7)]
        for a, b in zip(pts, pts[1:]):
            A.cyl("TrunkDark" if k else "Trunk", a, b, r, n=8)
    for _ in range(5):
        A.ball("LeafBright", (rng.uniform(-H, H), rng.uniform(-1, 1), 2.2), rng.uniform(0.6, 1.0), sub=1)
    finish(name, A)


def barricade(name):
    A, rng = piece(name, 0)
    for sx in (-1, 1):
        A.cyl("Trunk", (sx * (H - 1), 0, 0), (sx * (H - 1), 0, 7), 1.0, n=8)
    for z in (2.4, 5.0):
        n = 8
        for i in range(n):
            x0 = -H + 1 + i * (W - 2) / n
            A.box("Red" if i % 2 == 0 else "White", (x0 + (W - 2) / n / 2, 0, z), ((W - 2) / n, 0.8, 1.6))
    A.ball("LeafMid", (-H + 1, 0, 7.3), 1.6, sub=1)
    A.ball("LeafBright", (H - 1, 0, 7.3), 1.6, sub=1)
    finish(name, A)


def landing_pad(name):
    A, rng = piece(name, 0)
    A.cyl("WoodDark", (0, 0, -2), (0, 0, STREET_TOP + 0.4), 30, n=32)
    A.cyl("Wood", (0, 0, STREET_TOP + 0.3), (0, 0, STREET_TOP + 0.6), 27, n=32)
    A.cyl("HousePink", (0, 0, STREET_TOP + 0.55), (0, 0, STREET_TOP + 0.75), 12, n=32)
    for i in range(16):
        a = i / 16 * math.tau
        A.leaf("LeafMid", (math.cos(a) * 29, math.sin(a) * 29, STREET_TOP + 0.3), a, 5, 2.4, droop=0.5, lift=0.1, parts=2)
    finish(name, A)


def plaza(name):
    A, rng = piece(name, 3)
    A.box("Grass", (0, 0, -1.5), (168, 168, 3), bevel=0.8)
    A.cyl("Sand", (0, 0, -1), (0, 0, STREET_TOP), 72, n=48)
    for i in range(36):  # stone ring
        a = i / 36 * math.tau
        A.box(rng.choice(["Stone", "StoneDark"]), (math.cos(a) * 72, math.sin(a) * 72, STREET_TOP),
              (11, 3, 1.0), rot=(0, 0, a + math.pi / 2), bevel=0.4)
    for i in range(6):  # log benches facing the tree
        a = i / 6 * math.tau + 0.5
        c = (math.cos(a) * 46, math.sin(a) * 46, 1.2)
        d = Vector((-math.sin(a), math.cos(a), 0)) * 6
        A.cyl("Wood", Vector(c) - d, Vector(c) + d, 1.2, n=8)
    finish(name, A)


# ---------------------------------------------------------------- art (trees, houses, buildings)
exec(open(os.path.join(ROOT, "tools", "blender", "jungle_town_art.py"), encoding="utf-8").read())

HOUSE_AT = {}
HOUSE_FRONT = {}  # house number -> door distance from centre (for the layout)
HOUSE_KINDS = ["gourd", "stone", "tower", "cabin", "burrow", "stripes", "stilt"]
BODIES = ["HouseOrange", "HouseCream", "HousePink", "HouseYellow"]


def build_home(name, kind, seed, mail):
    rng = random.Random(seed)
    if kind == "gourd":
        return house_gourd(name, seed, BODIES[seed % 4], rng.uniform(17, 20), mail)
    if kind == "stone":
        return house_stone(name, seed, rng.uniform(24, 30), rng.uniform(18, 21), mail)
    if kind == "tower":
        return house_tower(name, seed, rng.uniform(36, 44), rng.uniform(10, 12), mail)
    if kind == "cabin":
        return house_cabin(name, seed, rng.uniform(22, 26), rng.uniform(16, 19), mail)
    if kind == "burrow":
        return house_burrow(name, seed, rng.uniform(15, 18), mail)
    if kind == "stripes":
        return house_stripes(name, seed, rng.uniform(16, 19), mail)
    return house_stilt(name, seed, rng.uniform(20, 23), mail)


def build_houses():
    for n, _, _, _ in HOUSES:
        HOUSE_FRONT[n] = build_home("House_%02d" % n, HOUSE_KINDS[n % len(HOUSE_KINDS)], 100 + n, True)


# ---------------------------------------------------------------- build the kit
ground("Ground_168x168", 168, 168, 1)
ground("Ground_168x108", 168, 108, 2)
ground("Ground_168x54", 168, 54, 3)
ground("Border_200x184", 200, 184, 4)
ground("Border_184x242", 184, 242, 5)
ground("Border_184x244", 184, 244, 6)
ground("Border_184x184", 184, 184, 7)
street("Street_168", 168, 11)
street("Street_108", 108, 12)
street("Street_54", 54, 13)
street("Street_34", 34, 14)
street("StreetPit_168", 168, 15, pit=True)
street("StreetPit_108", 108, 16, pit=True)
junction("Junction", 17)
log_bridge("Bridge", 18)
river("River_200", 19)
river_rail("RiverRail", 20)
log_duck("Hazard_Log", 21)
root_hop("Hazard_Root", 22)
barricade("Barricade")
landing_pad("LandingPad")
plaza("Plaza")
giant_tree("GiantTree")
TREES = []  # (kind, keep-clear radius)
for i, (h, lean, f, fl) in enumerate(((30, 4, 12, 15), (40, 8, 13, 18), (24, 3, 11, 13), (46, 10, 14, 19))):
    palm("Palm_%02d" % (i + 1), 30 + i, h, lean, f, fl)
    TREES.append(("Palm_%02d" % (i + 1), 8))
for i, (h, r) in enumerate(((26, 18), (32, 22), (22, 15))):
    finish_tree("JungleTree_%02d" % (i + 1), 40 + i, h, r, vines=3)
    TREES.append(("JungleTree_%02d" % (i + 1), r * 0.6))
UNDER = []  # undergrowth (no keep-clear needed beyond its size)
for i in range(2):
    banana("Banana_%02d" % (i + 1), 50 + i)
    UNDER.append(("Banana_%02d" % (i + 1), 6))
    elephant_ear("EarPlant_%02d" % (i + 1), 55 + i)
    UNDER.append(("EarPlant_%02d" % (i + 1), 4))
    fern("Fern_%02d" % (i + 1), 70 + i)
    UNDER.append(("Fern_%02d" % (i + 1), 4))
for i, r in enumerate((4, 5.5, 7)):
    bush("Bush_%02d" % (i + 1), 60 + i, r)
    UNDER.append(("Bush_%02d" % (i + 1), r * 0.8))
build_houses()
HOMES = []  # decor homes (no deliveries): a few of each kind, reused round town
HOME_FRONT = {}
for i, kind in enumerate(HOUSE_KINDS * 2):
    name = "Home_%s_%d" % (kind.capitalize(), i // len(HOUSE_KINDS) + 1)
    HOME_FRONT[name] = build_home(name, kind, 300 + i, False)
    HOMES.append(name)
for i, (h, r) in enumerate(((62, 34), (76, 40), (54, 30))):
    mega_tree("MegaTree_%02d" % (i + 1), 80 + i, h, r)
mega_tree("Treehouse_01", 90, 66, 34, hut=True)
mega_tree("Treehouse_02", 91, 72, 36, hut=True)
market_stall("Market_01", 92, "HouseOrange")
market_stall("Market_02", 93, "HousePink")
lookout("Lookout_01", 94)
VINES = [30, 45, 60]
for L in VINES:
    vine_span("Vine_%d" % L, L, 95 + L)
MEGA = [("MegaTree_01", 20, 62), ("MegaTree_02", 24, 76), ("MegaTree_03", 18, 54)]
TOP = {"MegaTree_01": 50, "MegaTree_02": 62, "MegaTree_03": 44, "Treehouse_01": 54, "Treehouse_02": 60,
       "Palm_02": 38, "Palm_04": 44, "JungleTree_02": 26}

# ---------------------------------------------------------------- place the town
layout = {"units": "studs; roblox position = (x, z, -y); rotY = yaw", "pieces": [], "houses": [],
          "junctions": [], "segments": [], "landing": None}
placed_count = {}


def place(kind, x, y, yaw=0.0, z=0.0, group="Misc"):
    placed_count[kind] = placed_count.get(kind, 0) + 1
    label = "%s_%03d" % (kind, placed_count[kind])
    g = coll(group, TOWN)
    c = coll(label, g)
    M = Matrix.Translation((x, y, z)) @ Matrix.Rotation(yaw, 4, "Z")
    for src in kit_objs[kind]:
        o = bpy.data.objects.new(label + "_" + src.name.split("_")[-1], src.data)
        o.matrix_world = M
        c.objects.link(o)
    entry = {"name": label, "kind": kind, "pos": [round(x, 2), round(z, 2), round(-y, 2)],
             "rotY": round(yaw, 4), "group": group}
    door = DOORS.get(kind)
    if door:  # the opening door: its own objects at the hinge, same turn as the house
        H_ = M @ Matrix.Translation(door["hinge"])
        for src in kit_objs[door["piece"]]:
            o = bpy.data.objects.new(label + "_Door_" + src.name.split("_")[-1], src.data)
            o.matrix_world = H_
            c.objects.link(o)
        hp = H_.translation
        entry["door"] = {"kind": door["piece"], "hinge": [round(hp.x, 2), round(hp.z, 2), round(-hp.y, 2)],
                         "rotY": round(yaw, 4)}
    layout["pieces"].append(entry)
    return label


occupied = []  # (x, y, r): houses, plaza ring, etc. trees keep clear


def free(x, y, r):
    return all(math.hypot(x - a, y - b) > r + c for a, b, c in occupied)


# junctions
for x in XS:
    for y in YS:
        place("Junction", x, y, group="Streets")
        layout["junctions"].append([x, y])
# vertical segments
for x in XS:
    for y0, y1 in zip(YS, YS[1:]):
        haz = HAZ.get(("V", x, y0))
        seg = {"dir": "V", "x": x, "from": [x, y0], "to": [x, y1], "hazard": haz}
        if y0 == 340:  # river row
            place("Street_54", x, 383, group="Streets")
            place("Street_54", x, 497, group="Streets")
            if x in BRIDGES:
                place("Bridge", x, 440, group="Streets")
                seg["bridge"] = True
            else:
                place("RiverRail", x, 408, group="Streets")
                place("RiverRail", x, 472, math.pi, group="Streets")
                seg["blocked"] = "river"
        else:
            L = y1 - y0 - W
            kind = ("StreetPit_%d" if haz == "Pit" else "Street_%d") % L
            cy = (y0 + y1) / 2
            place(kind, x, cy, group="Streets")
            if haz in ("Log", "Root"):
                place("Hazard_" + haz, x, cy, group="Hazards")
        layout["segments"].append(seg)
# horizontal segments
for y in YS:
    for x0, x1 in zip(XS, XS[1:]):
        haz = HAZ.get(("H", y, x0))
        cx = (x0 + x1) / 2
        place("StreetPit_168" if haz == "Pit" else "Street_168", cx, y, -math.pi / 2, group="Streets")
        if haz in ("Log", "Root"):
            place("Hazard_" + haz, cx, y, -math.pi / 2, group="Hazards")
        layout["segments"].append({"dir": "H", "y": y, "from": [x0, y], "to": [x1, y], "hazard": haz})
# landing spur and pad
place("Street_34", 500, -33, group="Streets")
place("LandingPad", LANDING[0], LANDING[1], group="Streets")
layout["landing"] = [LANDING[0], 0, -LANDING[1]]
occupied.append((LANDING[0], LANDING[1], 34))
# river
for i in range(7):
    place("River_200", -100 + i * 200, 440, group="River")

# ground blocks
bx = [(a + H, b - H) for a, b in zip(XS, XS[1:])]
for x0, x1 in bx:
    cx = (x0 + x1) / 2
    for y0, y1 in zip(YS, YS[1:]):
        if y0 == 340:
            place("Ground_168x54", cx, 383, group="Ground")
            place("Ground_168x54", cx, 497, group="Ground")
        elif cx == PLAZA[0] and (y0 + y1) / 2 == PLAZA[1]:
            place("Plaza", cx, PLAZA[1], group="PlazaArea")
            place("GiantTree", cx, PLAZA[1], group="PlazaArea")
            occupied.append((cx, PLAZA[1], 84))
        else:
            place("Ground_168x168" if y1 - y0 == 200 else "Ground_168x108", cx, (y0 + y1) / 2, group="Ground")
# border ring
for i in range(7):
    place("Border_200x184", -100 + i * 200, -H - 92, group="Border")
    place("Border_200x184", -100 + i * 200, 940 + H + 92, group="Border")
for sx, xc in ((-1, -H - 92), (1, 1000 + H + 92)):
    for (y0, y1), kind in (((-H, 226), "Border_184x242"), ((226, 410), "Border_184x184"),
                           ((470, 714), "Border_184x244"), ((714, 958), "Border_184x244")):
        place(kind, xc, (y0 + y1) / 2, group="Border")
# the border's south strip has the landing on it: keep trees off the spur
occupied.append((500, -60, 40))

# houses
SET_BACK = 64  # house centre to street centre


def set_back(x, y, side):
    """Move a house to SET_BACK from the street its door faces (the sketch had 46)."""
    if side == "N":
        return x, y + 46 - SET_BACK
    if side == "S":
        return x, y - 46 + SET_BACK
    if side == "E":
        return x + 46 - SET_BACK, y
    return x - 46 + SET_BACK, y


for n, x, y, side in HOUSES:
    x, y = set_back(x, y, side)
    yaw = FACE[side]
    place("House_%02d" % n, x, y, yaw, group="Houses")
    f = HOUSE_FRONT[n]
    dx, dy = -math.sin(yaw) * f, math.cos(yaw) * f
    layout["houses"].append({"house": n, "kind": "House_%02d" % n, "door": [round(x + dx, 2), 0, round(-(y + dy), 2)],
                             "street": side})
    occupied.append((x, y, 40))
    HOUSE_AT[n] = (x, y, side)

rng = random.Random(2026)

# decor homes: up to three per free block edge, doors to the street, set back 46
DECOR_BACK = 46
for x0, x1 in bx:
    for y0, y1 in zip(YS, YS[1:]):
        if y0 == 340 or ((x0 + x1) / 2 == PLAZA[0] and (y0 + y1) / 2 == PLAZA[1]):
            continue
        cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
        slots = []
        for off in (-52, 0, 52):
            slots.append((cx + off, y1 - DECOR_BACK, "N"))
            slots.append((cx + off, y0 + DECOR_BACK, "S"))
            if y1 - y0 == 200:
                slots.append((x1 + H - DECOR_BACK, cy + off, "E"))
                slots.append((x0 - H + DECOR_BACK, cy + off, "W"))
        rng.shuffle(slots)
        for x, y, side in slots:
            if free(x, y, 30) and rng.random() < 0.7:
                kind = rng.choice(HOMES)
                place(kind, x, y, FACE[side], group="Homes")
                occupied.append((x, y, 28))
                HOUSE_AT[("decor", x, y)] = (x, y, side)

# trees: block interiors and the border ring (dense: the town's jungle wall)


def scatter(x0, x1, y0, y1, n, pool=None, clear=True):
    tries = 0
    pool = pool or TREES
    while n > 0 and tries < n * 40:
        tries += 1
        kind, r = rng.choice(pool)
        x, y = rng.uniform(x0 + r, x1 - r), rng.uniform(y0 + r, y1 - r)
        if free(x, y, r):
            place(kind, x, y, rng.uniform(0, math.tau), group="Trees" if pool is TREES else "Undergrowth")
            if clear:
                occupied.append((x, y, r * 0.8))
            n -= 1


for x0, x1 in bx:
    for y0, y1 in zip(YS, YS[1:]):
        if y0 == 340:
            scatter(x0 + 4, x1 - 4, y0 + H + 4, 404, 6)
            scatter(x0 + 4, x1 - 4, 476, y1 - H - 4, 6)
            scatter(x0 + 4, x1 - 4, y0 + H + 4, 404, 10, UNDER, False)
            scatter(x0 + 4, x1 - 4, 476, y1 - H - 4, 10, UNDER, False)
        else:
            scatter(x0 + 6, x1 - 6, y0 + H + 6, y1 - H - 6, 14 if y1 - y0 == 200 else 8)
            scatter(x0 + 6, x1 - 6, y0 + H + 6, y1 - H - 6, 30 if y1 - y0 == 200 else 18, UNDER, False)
for (ax, bx_), (ay, by) in (((-200, -H - 4), (-200, 1140)), ((1000 + H + 4, 1200), (-200, 1140)),
                            ((-200, 1200), (-200, -H - 4)), ((-200, 1200), (940 + H + 4, 1140))):
    scatter(ax, bx_, ay, by, 130)
    scatter(ax, bx_, ay, by, 160, UNDER, False)

# hedges: bushes and ferns along every block edge, a gap where a house's path meets the street
hedge = ["Bush_01", "Bush_02", "Fern_01", "Fern_02", "EarPlant_01", "Banana_01"]
for x0, x1 in bx:
    for y0, y1 in zip(YS, YS[1:]):
        rows = [(y0 + H, y1 - H)] if y0 != 340 else [(y0 + H, 410), (470, y1 - H)]
        for ya, yb in rows:
            edges = [((x0 + 6, ya + 6), (x1 - 6, ya + 6)), ((x0 + 6, yb - 6), (x1 - 6, yb - 6)),
                     ((x0 + 6, ya + 6), (x0 + 6, yb - 6)), ((x1 - 6, ya + 6), (x1 - 6, yb - 6))]
            for (ax, ay), (bx_, by) in edges:
                L = math.hypot(bx_ - ax, by - ay)
                k = 0
                while k * 13 < L:
                    t = k * 13 / L
                    x, y = ax + (bx_ - ax) * t, ay + (by - ay) * t
                    k += 1
                    near = any(abs(x - hx_) < 18 and abs(y - hy) < 70 or abs(y - hy) < 18 and abs(x - hx_) < 70
                               for hx_, hy, _ in HOUSE_AT.values())
                    if near or rng.random() < 0.15 or math.hypot(x - PLAZA[0], y - PLAZA[1]) < 95:
                        continue
                    place(rng.choice(hedge), x, y, rng.uniform(0, math.tau), group="Hedges")

# extra buildings (no deliveries): treehouses, market stalls, lookouts, in blocks without houses
EXTRA = [("Treehouse_01", 300, 240), ("Market_01", 700, 640), ("Lookout_01", 100, 580),
         ("Treehouse_02", 700, 240), ("Market_02", 300, 690), ("Lookout_01", 900, 690),
         ("Market_01", 500, 70), ("Treehouse_01", 100, 790), ("Market_02", 900, 880),
         ("Lookout_01", 500, 900)]
for kind, x, y in EXTRA:
    if free(x, y, 22):
        place(kind, x, y, rng.uniform(0, math.tau), group="Buildings")
        occupied.append((x, y, 28))
# jungle giants: the border wall, and one per block where it fits
for _ in range(70):
    kind, r, h = rng.choice(MEGA)
    side = rng.randrange(4)
    if side == 0:
        x, y = rng.uniform(-190, 1190), rng.uniform(-190, -40)
    elif side == 1:
        x, y = rng.uniform(-190, 1190), rng.uniform(980, 1130)
    elif side == 2:
        x, y = rng.uniform(-190, -40), rng.uniform(-40, 980)
    else:
        x, y = rng.uniform(1040, 1190), rng.uniform(-40, 980)
    if free(x, y, r * 0.6) and abs(y - 440) > 40:
        place(kind, x, y, rng.uniform(0, math.tau), group="Trees")
        occupied.append((x, y, r * 0.5))
for x0, x1 in bx:
    for y0, y1 in zip(YS, YS[1:]):
        if y0 == 340:
            continue
        kind, r, h = rng.choice(MEGA)
        for _ in range(20):
            x, y = rng.uniform(x0 + 30, x1 - 30), rng.uniform(y0 + H + 30, y1 - H - 30)
            if free(x, y, r * 0.6):
                place(kind, x, y, rng.uniform(0, math.tau), group="Trees")
                occupied.append((x, y, r * 0.5))
                break
# vines strung tree to tree: pairs of tall trees 25-65 apart, kept high (above 20 studs)
tall = []
for pc in layout["pieces"]:
    if pc["kind"] in TOP:
        tall.append((pc["pos"][0], -pc["pos"][2], TOP[pc["kind"]]))
used = 0
for i, (ax, ay, ah) in enumerate(tall):
    for bx2, by2, bh in tall[i + 1:]:
        d = math.hypot(bx2 - ax, by2 - ay)
        if 25 < d < 66 and rng.random() < 0.55:
            L = min(VINES, key=lambda v: abs(v - d))
            z = min(ah, bh) - 2
            if z - L * 0.12 < 20:
                continue
            place("Vine_%d" % L, ax, ay, math.atan2(by2 - ay, bx2 - ax), z=z, group="Vines")
            used += 1
print("VINES", used)

# hide the kit (kept for editing; the town links its meshes)
bpy.context.view_layer.layer_collection.children["TownKit"].exclude = True

with open(os.path.join(OUT, "layout.json"), "w") as f:
    json.dump(layout, f, indent=1)

# ---------------------------------------------------------------- renders
scene = bpy.context.scene
for eng in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE"):
    try:
        scene.render.engine = eng
        break
    except TypeError:
        pass
try:
    scene.view_settings.view_transform = "Standard"
except TypeError:
    pass
world = bpy.data.worlds.new("Sky")
scene.world = world
world.use_nodes = True
bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
bg.inputs[0].default_value = hx("A9DCEB")
bg.inputs[1].default_value = 1.0
sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
sun.data.energy = 3.2
sun.data.color = hx("FFEFD0")[:3]
sun.rotation_euler = (math.radians(40), math.radians(15), math.radians(30))
scene.collection.objects.link(sun)
scene.render.resolution_x, scene.render.resolution_y = 1600, 1600
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
scene.collection.objects.link(cam)
scene.camera = cam


def shot(fname, loc, target, lens=35, ortho=None, res=(1600, 1600)):
    scene.render.resolution_x, scene.render.resolution_y = res
    cam.location = loc
    d = Vector(target) - Vector(loc)
    cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    cam.data.clip_end = 6000
    if ortho:
        cam.data.type = "ORTHO"
        cam.data.ortho_scale = ortho
    else:
        cam.data.type = "PERSP"
        cam.data.lens = lens
    scene.render.filepath = os.path.join(OUT, fname)
    bpy.ops.render.render(write_still=True)


shot("render_top.png", (500, 470, 1500), (500, 470.01, 0), ortho=1460)
shot("render_landing.png", (500, -40, 22), (500, 200, 4), lens=24, res=(1600, 900))
shot("render_aerial.png", (-250, -350, 420), (500, 470, 0), lens=30, res=(1600, 900))
shot("render_houses.png", (300, 742, 12), (300, 806, 10), lens=24, res=(1600, 900))
shot("render_street.png", (600, 150, 9), (600, 330, 6), lens=24, res=(1600, 900))

# preview: every home kind in a row, off the map, removed before saving
prev = coll("Preview")
kinds = ["House_%02d" % n for n, _, _, _ in HOUSES[:7]] + ["Market_01", "Lookout_01", "Treehouse_01"]
for i, kind in enumerate(kinds):
    for src in kit_objs[kind]:
        o = bpy.data.objects.new("prev_" + src.name, src.data)
        o.location = (i * 70, -2000, 0)
        prev.objects.link(o)
    door = DOORS.get(kind)
    if door:  # every other door shown swung open
        hx_, hy, hz = door["hinge"]
        for src in kit_objs[door["piece"]]:
            o = bpy.data.objects.new("prev_" + src.name, src.data)
            o.location = (i * 70 + hx_, -2000 + hy, hz)
            o.rotation_euler = (0, 0, -1.3 if i % 2 else 0)
            prev.objects.link(o)
gr = bpy.data.objects.new("prev_ground", bpy.data.meshes["Ground_168x168_Grass"])
gr.scale = (5, 1, 1)
gr.location = (315, -2000, 0)
prev.objects.link(gr)
bpy.context.view_layer.layer_collection.children["Town"].exclude = True
shot("render_lineup.png", (315, -1640, 40), (315, -2000, 14), lens=24, res=(2400, 800))
bpy.context.view_layer.layer_collection.children["Town"].exclude = False
for o in list(prev.objects):
    bpy.data.objects.remove(o)
bpy.data.collections.remove(prev)

bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "jungle_town.blend"))


# ---------------------------------------------------------------- export: one FBX per kit piece
def export_kit():
    os.makedirs(EXPORT, exist_ok=True)
    for f in os.listdir(EXPORT):
        if f.endswith(".fbx"):
            os.remove(os.path.join(EXPORT, f))
    bpy.context.view_layer.layer_collection.children["TownKit"].exclude = False
    for c in KIT.children:
        objs = list(c.objects)
        bpy.ops.object.select_all(action="DESELECT")
        for o in objs:
            o.select_set(True)
        bpy.context.view_layer.objects.active = objs[0]
        bpy.ops.export_scene.fbx(filepath=os.path.join(EXPORT, c.name + ".fbx"), use_selection=True,
                                 object_types={"MESH"}, apply_unit_scale=True, global_scale=0.01,
                                 axis_forward="-Z", axis_up="Y", mesh_smooth_type="FACE", bake_space_transform=True)
    bpy.context.view_layer.layer_collection.children["TownKit"].exclude = True


export_kit()
tris = {c.name: sum(len(o.data.polygons) for o in c.objects) for c in KIT.children}
print("KIT FACES", json.dumps(tris))
print("PLACED", sum(placed_count.values()))
