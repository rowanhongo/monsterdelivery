"""Cloud Post HQ shell (D27): an office that borrows a cuckoo clock's silhouette.

The clock is only a shape: a carved house with a steep gable roof, a clock face on the front,
the cuckoo door and balcony under the apex, standing on a round carved shelf, with chains,
weights and a pendulum hanging below. Inside it is an office.

What this builds: the building only (walls with real window openings, floors with their tile
pattern and claw-print paths, the updraft tube, the Drop hatch and chute). No furniture.

Floors (studs; inside sizes):
  F1 Mailroom   96 x 76 box hanging under the shelf. Drop hatch south of the tube, chute out
                the carved bottom past the pendulum. Tube sealed here.
  F2 Hatchery   round shelf radius 80 (walk-tested, untouched) + the house 110 x 84 on it.
                Doors on all four sides to the balcony and the 12 bridges.
  F3 Jobs+Gear  the house's upper storey, clock face on the front.
  Roof          the attic under the gable; the cuckoo door opens onto the stork balcony.
  The updraft tube (radius 12) is the only way between floors.

Modular: every repeated piece is one shared mesh in "HQ_Kit"; placed copies link to it.
Headless: blender --background --factory-startup --python tools/blender/hq_kit.py
  -> art/hq/hq_shell.blend, art/hq/hq_*.png (outside views + one cutaway per floor)
"""

import math
import os

import bmesh
import bpy

ROOT = r"C:\Users\rowan\Desktop\Github\monster-delivery"
OUT = os.path.join(ROOT, "art", "hq")
os.makedirs(OUT, exist_ok=True)
HEADLESS = bpy.app.background
if HEADLESS:
    bpy.ops.wm.read_factory_settings(use_empty=True)

# ---- layout ----
BASE, FH, R = 200, 26, 80
TUBE_R, CORE_R = 12, 29
POD_DEGS = [15 + 30 * p for p in range(12)]


def zf(i):
    return BASE + i * FH


T = 2  # wall thickness
HW, HD = 55, 42  # house half-width (x) / half-depth (y), outer faces; front faces -y
F1W, F1D = 48, 38  # Floor 1 box half sizes
WALL_H = FH - 2  # storey wall: from floor top (z+1) to the next slab's underside (z+FH-1)
WALL_TOP = zf(3) + 1
PITCH = 0.8
EAVE = 9
RIDGE = WALL_TOP + HW * PITCH
TILE = 8  # floor tile pitch
TILE_TOP = 1.4  # tile surface above a floor's z
HATCH = (0, -29, 6)  # Drop hatch on Floor 1: x, y, radius

# ---- colour bible (+ Walnut, D27: the dark carved-wood trim) ----
INK, CREAM, SHADE, KRAFT = "#3B2A4A", "#FFF4E0", "#F3DFC1", "#E8B67A"
WALNUT = "#A8693F"
RED, TEAL, TEALD, BUTTER = "#E8505B", "#2BB3A3", "#1F8C80", "#FFD45C"
BLUE, ORANGE, GLASS = "#5AA9FF", "#FFB23F", "#BFEFFF"
GREEN = "#9BDB7A"
FLOOR_TILES = {"F1": (SHADE, KRAFT), "F2": (CREAM, GLASS), "F3": (CREAM, BUTTER), "Attic": (CREAM, GREEN)}
FLOOR_RING = {"F1": TEAL, "F2": BLUE, "F3": ORANGE, "Attic": TEAL}


def srgb(h):
    h = h.lstrip("#")
    c = [int(h[i : i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple((x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4) for x in c) + (1,)


def mat(hexcol, alpha=1.0):
    name = f"HQ_{hexcol}_{alpha}"
    m = bpy.data.materials.get(name)
    if m is None:
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        b.inputs["Base Color"].default_value = srgb(hexcol)
        b.inputs["Roughness"].default_value = 0.6 if alpha == 1 else 0.05
        m.diffuse_color = srgb(hexcol)[:3] + (alpha,)
        if alpha < 1:
            b.inputs["Alpha"].default_value = alpha
            try:
                m.surface_render_method = "BLENDED"
            except Exception:
                m.blend_method = "BLEND"
    return m


def fresh(name, parent):
    old = bpy.data.collections.get(name)
    if old:
        for c in list(old.children):
            for o in list(c.objects):
                bpy.data.objects.remove(o, do_unlink=True)
            bpy.data.collections.remove(c)
        for o in list(old.objects):
            bpy.data.objects.remove(o, do_unlink=True)
        bpy.data.collections.remove(old)
    c = bpy.data.collections.new(name)
    parent.children.link(c)
    return c


KIT = fresh("HQ_Kit", bpy.context.scene.collection)
SHELL = fresh("HQ_Shell", bpy.context.scene.collection)


# ---- mesh helpers ----
def sector(bm, r0, r1, a0, a1, z0, z1, steps=8):
    pts = [(math.cos(math.radians(a0 + (a1 - a0) * k / steps)), math.sin(math.radians(a0 + (a1 - a0) * k / steps))) for k in range(steps + 1)]

    def v(r, c, z):
        return bm.verts.new((r * c[0], r * c[1], z))

    ob = [v(r1, c, z0) for c in pts]
    ot = [v(r1, c, z1) for c in pts]
    if r0 > 0:
        ib = [v(r0, c, z0) for c in pts]
        it = [v(r0, c, z1) for c in pts]
    else:
        cb, ct = bm.verts.new((0, 0, z0)), bm.verts.new((0, 0, z1))
    for k in range(steps):
        bm.faces.new((ob[k], ob[k + 1], ot[k + 1], ot[k]))
        if r0 > 0:
            bm.faces.new((ib[k + 1], ib[k], it[k], it[k + 1]))
            bm.faces.new((ot[k], ot[k + 1], it[k + 1], it[k]))
            bm.faces.new((ib[k], ib[k + 1], ob[k + 1], ob[k]))
        else:
            bm.faces.new((ct, ot[k], ot[k + 1]))
            bm.faces.new((cb, ob[k + 1], ob[k]))
    if r0 > 0:
        bm.faces.new((ib[0], ob[0], ot[0], it[0]))
        bm.faces.new((ob[-1], ib[-1], it[-1], ot[-1]))
    else:
        bm.faces.new((cb, ob[0], ot[0], ct))
        bm.faces.new((ob[-1], cb, ct, ot[-1]))


def ring(bm, r0, r1, z0, z1, steps=32):
    steps = min(steps, 32)
    for k in range(4):
        sector(bm, r0, r1, k * 90, (k + 1) * 90, z0, z1, steps // 4)


def cube(bm, cx, cy, cz, sx, sy, sz):
    r = bmesh.ops.create_cube(bm, size=1)
    bmesh.ops.scale(bm, vec=(sx, sy, sz), verts=r["verts"])
    bmesh.ops.translate(bm, vec=(cx, cy, cz), verts=r["verts"])


def box(bm, x0, x1, y0, y1, z0, z1):
    cube(bm, (x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2, x1 - x0, y1 - y0, z1 - z0)


def prism(bm, pts, y0, y1):
    """Extrude a polygon given in the XZ plane between y0 and y1."""
    a = [bm.verts.new((x, y0, z)) for x, z in pts]
    b = [bm.verts.new((x, y1, z)) for x, z in pts]
    n = len(pts)
    bm.faces.new(a[::-1])
    bm.faces.new(b)
    for k in range(n):
        bm.faces.new((a[k], a[(k + 1) % n], b[(k + 1) % n], b[k]))


def bar(bm, x, y, z0, h, r, segs=10):
    c = bmesh.ops.create_cone(bm, cap_ends=True, segments=segs, radius1=r, radius2=r, depth=h)
    bmesh.ops.translate(bm, vec=(x, y, z0 + h / 2), verts=c["verts"])


def ball(bm, r=1.0, u=12, v=8):
    bmesh.ops.create_uvsphere(bm, u_segments=u, v_segments=v, radius=r)


def module(name, build, bevel=0.0, smooth=False):
    me = bpy.data.meshes.new(f"KIT_{name}")
    bm = bmesh.new()
    build(bm)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(f"KIT_{name}", me)
    KIT.objects.link(o)
    if bevel > 0:
        bv = o.modifiers.new("Bevel", "BEVEL")
        bv.width = bevel
        bv.segments = 1
        bv.limit_method = "ANGLE"
        bv.angle_limit = math.radians(40)
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.modifier_apply(modifier="Bevel")
    for p in me.polygons:
        p.use_smooth = smooth
    me.materials.append(None)
    return me


def cut(me, cutters, name):
    """One-off piece: copy a module mesh and boolean-subtract cylinders (x, y, r, z0, z1)."""
    o = bpy.data.objects.new(f"KIT_{name}", me.copy())
    KIT.objects.link(o)
    for x, y, r, z0, z1 in cutters:
        bpy.ops.mesh.primitive_cylinder_add(vertices=48, radius=r, depth=z1 - z0, location=(x, y, (z0 + z1) / 2))
        c = bpy.context.object
        bm_ = o.modifiers.new("Cut", "BOOLEAN")
        bm_.operation = "DIFFERENCE"
        bm_.object = c
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.modifier_apply(modifier=bm_.name)
        bpy.data.objects.remove(c, do_unlink=True)
    return o.data


def inst(me, coll, name, color, rz=0.0, loc=(0, 0, 0), scale=(1, 1, 1), alpha=1.0, rot=None):
    o = bpy.data.objects.new(name, me)
    coll.objects.link(o)
    o.location = loc
    o.rotation_euler = rot if rot else (0, 0, math.radians(rz))
    o.scale = scale
    o.material_slots[0].link = "OBJECT"
    o.material_slots[0].material = mat(color, alpha)
    return o


GROUPS = {}


def group(name):
    if name not in GROUPS:
        c = bpy.data.collections.new(name)
        SHELL.children.link(c)
        GROUPS[name] = c
    return GROUPS[name]


# ---- kit: shelf (Floor 2's walk-tested ring) ----
SHELF_DECK = module("ShelfDeck", lambda bm: sector(bm, TUBE_R, R, 0, 30, -1, 1, 8))
SHELF_RIM = module("ShelfRim", lambda bm: sector(bm, R - 1, R + 3, 0, 30, -5, 1.5, 8), bevel=0.8)
SHELF_LIP = module("ShelfLip", lambda bm: sector(bm, R - 1, R + 4.2, 0, 30, -7, -4.6, 8), bevel=0.6)
def corbel(r0):
    """A strut from Floor 1's outer face (r0) up to the shelf rim: always bolted to the box."""
    return lambda bm: prism(bm, [(r0, 0), (R - 2, 0), (R - 6, -5), (r0, -20)], -2.5, 2.5)


# angle -> where Floor 1's outside face is along that line (wall middles + the four corners)
CORNER_DEG = math.degrees(math.atan2(F1D, F1W))
CORBELS = {0: F1W + 1.4, 180: F1W + 1.4, 90: F1D + 1.4, 270: F1D + 1.4}
for c in (CORNER_DEG, 180 - CORNER_DEG, 180 + CORNER_DEG, 360 - CORNER_DEG):
    CORBELS[c] = math.hypot(F1W, F1D) + 1.6
CORBEL_ME = {r0: module(f"Corbel_{int(r0)}", corbel(r0), bevel=0.8) for r0 in set(CORBELS.values())}
RAIL_SPAN = 30 - 2 * 6
BAL_GLASS = module("BalconyGlass", lambda bm: sector(bm, R - 0.4, R + 0.2, 0, RAIL_SPAN, 0, 4.5, 6))
BAL_RAIL = module("BalconyRail", lambda bm: sector(bm, R - 1, R + 1.2, 0, RAIL_SPAN, 0, 1.6, 6), bevel=0.5, smooth=True)
POST = module("Post", lambda bm: cube(bm, 0, 0, 3.5, 2.6, 2.6, 7), bevel=0.5)
FINIAL = module("Finial", lambda bm: ball(bm, 1.6), smooth=True)
BLOCK = module("Block", lambda bm: cube(bm, 0, 0, 0, 1, 1, 1))


# ---- kit: walls with real openings ----
def wall_face(length, openings):
    """A wall along local X (centred), thickness T, height WALL_H, base at z=0.
    openings: list of (centre_x, width, sill, height). Returns the builder."""

    def build(bm):
        ops = sorted(openings)
        x = -length / 2
        for cx, w, sill, h in ops:
            a, b = cx - w / 2, cx + w / 2
            if a > x:
                box(bm, x, a, -T / 2, T / 2, 0, WALL_H)
            if sill > 0:
                box(bm, a, b, -T / 2, T / 2, 0, sill)
            box(bm, a, b, -T / 2, T / 2, sill + h, WALL_H)
            x = b
        if x < length / 2:
            box(bm, x, length / 2, -T / 2, T / 2, 0, WALL_H)

    return build


WIN_W, WIN_SILL, WIN_H = 15, 2.5, 17.5


def win(cx):
    return (cx, WIN_W, WIN_SILL, WIN_H)


LONG, SHORT = 2 * HW, 2 * HD - 2 * T
F1LONG, F1SHORT = 2 * F1W, 2 * F1D - 2 * T
FACES = {
    "Long": [win(x) for x in (-42, -21, 0, 21, 42)],
    "Long_Clock": [win(x) for x in (-42, 42)],
    "Short": [win(x) for x in (-24, 0, 24)],
    "F1Long": [win(x) for x in (-36, -12, 12, 36)],
    "F1Short": [win(x) for x in (-21, 0, 21)],
}
FACE = {k: module(f"Wall_{k}", wall_face(LONG if k.startswith("Long") else SHORT if k.startswith("Short") else F1LONG if k == "F1Long" else F1SHORT, v)) for k, v in FACES.items()}


def frame(w, h, sill):
    def build(bm):
        d = T + 1.2
        box(bm, -w / 2 - 1.2, w / 2 + 1.2, -d / 2, d / 2, sill + h - 0.15, sill + h + 1.4)  # head
        for s in (-1, 1):
            x0, x1 = (-w / 2 - 1.2, -w / 2 + 0.15) if s < 0 else (w / 2 - 0.15, w / 2 + 1.2)
            box(bm, x0, x1, -d / 2, d / 2, max(sill - 0.6, 0) + 0.15, sill + h)
        if sill > 0:
            box(bm, -w / 2 - 1.6, w / 2 + 1.6, -d / 2 - 0.6, d / 2 + 0.6, sill - 0.8, sill + 0.2)  # sill ledge
            box(bm, -0.4, 0.4, -0.3, 0.3, sill, sill + h)  # one slim mullion

    return build


WIN_FRAME = module("WindowFrame", frame(WIN_W, WIN_H, WIN_SILL), bevel=0.25)
WIN_GLASS = module("WindowGlass", lambda bm: box(bm, -WIN_W / 2, WIN_W / 2, -0.1, 0.1, WIN_SILL, WIN_SILL + WIN_H))


def place_walls(coll, tag, z, hw, hd, faces):
    """faces: dict side -> face key. Long faces run full width at y=+-hd; short faces fit between."""
    sides = {
        "front": ((0, -(hd - T / 2)), 0),
        "back": ((0, hd - T / 2), 180),
        "west": ((-(hw - T / 2), 0), 90),
        "east": ((hw - T / 2, 0), -90),
    }
    for side, key in faces.items():
        (x, y), rz = sides[side]
        inst(FACE[key], coll, f"{tag}_Wall_{side}", KRAFT, rz, (x, y, z + 1))
        for cx, w, sill, h in FACES[key]:
            a = math.radians(rz)
            px, py = x + cx * math.cos(a), y + cx * math.sin(a)
            inst(WIN_FRAME, coll, f"{tag}_Frame_{side}{cx}", WALNUT, rz, (px, py, z + 1))
            inst(WIN_GLASS, coll, f"{tag}_Glass_{side}{cx}", GLASS, rz, (px, py, z + 1), alpha=0.22)


# ---- kit: floors ----
TILE_PIECE = module("FloorTile", lambda bm: box(bm, -TILE / 2 + 0.3, TILE / 2 - 0.3, -TILE / 2 + 0.3, TILE / 2 - 0.3, 1, TILE_TOP))


def slab(hw, hd, holes, name):
    """The grout layer under the tiles (and the ceiling of the floor below)."""
    me = module(f"Slab_{name}", lambda bm: box(bm, -hw, hw, -hd, hd, -1, 1))
    return cut(me, holes, f"Slab_{name}_Cut") if holes else me


def tiles(coll, tag, z, hw, hd, skip):
    """Two-tone tile grid inside the walls; skip(x, y) leaves room for the core ring and hatch."""
    nx, ny = int((2 * (hw - T)) // TILE), int((2 * (hd - T)) // TILE)
    x0, y0 = -nx * TILE / 2 + TILE / 2, -ny * TILE / 2 + TILE / 2
    for i in range(nx):
        for j in range(ny):
            x, y = x0 + i * TILE, y0 + j * TILE
            if skip(x, y):
                continue
            a, b = FLOOR_TILES[tag]
            inst(TILE_PIECE, coll, f"{tag}_Tile{i:02d}_{j:02d}", a if (i + j) % 2 else b, 0, (x, y, z))


def near_core(x, y, r=CORE_R - 2):
    return math.hypot(x, y) < r


CORE_RING = module("CoreRing", lambda bm: ring(bm, TUBE_R, CORE_R + 1, 1, TILE_TOP + 0.45, 64), bevel=0.2, smooth=True)
CORE_EDGE = module("CoreEdge", lambda bm: ring(bm, CORE_R, CORE_R + 1.6, 1, TILE_TOP + 0.65, 64), bevel=0.25, smooth=True)


def claw(bm):
    """Baby monster footprint: pad + three toes, inlaid (just proud of the tile)."""

    def disc(x, y, rx, ry):
        c = bmesh.ops.create_cone(bm, cap_ends=True, segments=8, radius1=1, radius2=1, depth=0.4)
        bmesh.ops.scale(bm, vec=(rx, ry, 1), verts=c["verts"])
        bmesh.ops.translate(bm, vec=(x, y, 0.05), verts=c["verts"])

    disc(0, 0, 1.5, 1.7)
    for dy, dx in ((-1.5, 1.9), (0, 2.4), (1.5, 1.9)):
        disc(dx, dy, 0.6, 0.55)


CLAW = module("ClawPrint", claw, smooth=True)


def claw_walk(coll, tag, z, pts, color=WALNUT, stride=6.5):
    """Footprints along a polyline: left/right steps, toes pointing the way, a little turn-out."""
    seq = []
    for (ax, ay), (bx, by) in zip(pts, pts[1:]):
        L = math.hypot(bx - ax, by - ay)
        n = max(1, int(L / stride))
        for k in range(n):
            t = k / n
            seq.append((ax + (bx - ax) * t, ay + (by - ay) * t, math.atan2(by - ay, bx - ax)))
    for k, (x, y, h) in enumerate(seq):
        s = 1 if k % 2 else -1
        ox, oy = -math.sin(h) * s * 1.7, math.cos(h) * s * 1.7
        inst(CLAW, coll, f"{tag}_{k:02d}", color, math.degrees(h) + s * 8, (x + ox, y + oy, z + TILE_TOP), (1.4, 1.4, 1))


# ---- kit: tube, hatch, chute ----
DOOR_DEG, DOOR_GAP, TDOOR_H = -90, 44, 15  # tube doorway: faces the front, 44 deg (~9 studs) wide


def tube_glass(bm):
    a0 = DOOR_DEG + DOOR_GAP / 2
    sector(bm, TUBE_R - 0.5, TUBE_R, a0, a0 + 360 - DOOR_GAP, 0, WALL_H, 22)
    sector(bm, TUBE_R - 0.5, TUBE_R, DOOR_DEG - DOOR_GAP / 2, a0, TDOOR_H, WALL_H, 3)


TUBE_GLASS = module("TubeGlass", tube_glass, smooth=True)


def tube_door(bm):
    for s in (-1, 1):
        a = math.radians(DOOR_DEG + s * DOOR_GAP / 2)
        cube(bm, (TUBE_R + 0.2) * math.cos(a), (TUBE_R + 0.2) * math.sin(a), TDOOR_H / 2, 1.6, 1.6, TDOOR_H)
    cube(bm, 0, -(TUBE_R + 0.2) * math.cos(math.radians(DOOR_GAP / 2)), TDOOR_H + 0.7, 2 * TUBE_R * math.sin(math.radians(DOOR_GAP / 2)) + 1.6, 1.6, 1.4)


TUBE_DOOR = module("TubeDoorFrame", tube_door)
TUBE_COLLAR = module("TubeCollar", lambda bm: ring(bm, TUBE_R - 0.6, TUBE_R + 1.8, -1.2, 2.3, 48), bevel=0.5, smooth=True)
TUBE_PAD = module("TubePad", lambda bm: sector(bm, 0, TUBE_R - 0.5, 0, 360, 1, TILE_TOP + 0.75, 48))
HATCH_RIM = module("HatchRim", lambda bm: ring(bm, HATCH[2], HATCH[2] + 2.2, 1, TILE_TOP + 0.5, 48), bevel=0.4, smooth=True)
CHUTE = module("Chute", lambda bm: ring(bm, HATCH[2], HATCH[2] + 1.4, -18, -1, 48), smooth=True)
CHUTE_LIP = module("ChuteLip", lambda bm: ring(bm, HATCH[2] - 0.2, HATCH[2] + 2.6, -20, -17, 48), bevel=0.5, smooth=True)

# ---- kit: roof, clock, hangers ----


def roof_slab(bm):
    L = HW + EAVE
    prism(bm, [(0, 0), (-L, -L * PITCH), (-L, -L * PITCH - 3), (0, -3)], -(HD + EAVE), HD + EAVE)


SKY_XS, SKY_YS = (24,), (-24, 0, 24)  # distance down the slope from the ridge / along the ridge
SKY_A = math.atan(PITCH)
SKY_L, SKY_W = 16, 11  # opening: along the slope / across


def sky_centre(xd, y):
    return (-xd, y, -xd * PITCH - 1.5)


def roof_with_skylights():
    me = module("RoofSlab", roof_slab, bevel=0.6)
    o = next(ob for ob in KIT.objects if ob.data == me)
    for xd in SKY_XS:
        for y in SKY_YS:
            bpy.ops.mesh.primitive_cube_add(size=1, location=sky_centre(xd, y), rotation=(0, -SKY_A, 0))
            c = bpy.context.object
            c.scale = (SKY_L, SKY_W, 12)
            md = o.modifiers.new("Cut", "BOOLEAN")
            md.operation = "DIFFERENCE"
            md.object = c
            bpy.context.view_layer.objects.active = o
            bpy.ops.object.modifier_apply(modifier=md.name)
            bpy.data.objects.remove(c, do_unlink=True)
    return me


ROOF = roof_with_skylights()


def sky_frame(bm):
    hl, hw = SKY_L / 2, SKY_W / 2
    for sx in (-1, 1):
        cube(bm, sx * (hl + 0.55), 0, 0.6, 1.4, SKY_W + 2.5, 5.2)
    for sy in (-1, 1):
        cube(bm, 0, sy * (hw + 0.55), 0.6, SKY_L - 0.3, 1.4, 5.2)
    cube(bm, 0, 0, 0, 0.6, SKY_W, 1.2)  # one muntin


SKY_FRAME = module("SkylightFrame", sky_frame, bevel=0.3)
SKY_GLASS = module("SkylightGlass", lambda bm: cube(bm, 0, 0, 0, SKY_L, SKY_W, 0.3))
GABLE = module("Gable", lambda bm: prism(bm, [(-HW, 0), (HW, 0), (0, HW * PITCH)], -T / 2, T / 2))
L_B = HW + EAVE
BARGE = module("Bargeboard", lambda bm: prism(bm, [(0, 0.6), (-L_B, -L_B * PITCH + 0.6), (-L_B, -L_B * PITCH - 3.4), (0, -3.4)], -1.2, 1.2), bevel=0.4)
RIDGE_CAP = module("RidgeCap", lambda bm: bar(bm, 0, 0, -(HD + EAVE + 1), 2 * (HD + EAVE + 1), 2.2, 16), smooth=True)
DIAL = module("Dial", lambda bm: bar(bm, 0, 0, -0.5, 1, 1, 32), bevel=0.15, smooth=True)
TICK = module("Tick", lambda bm: cube(bm, 0, 0, 0, 1.6, 0.8, 4), bevel=0.2)


def star(bm):
    pts = []
    for k in range(10):
        a = math.pi / 2 + k * math.pi / 5
        r = 6 if k % 2 == 0 else 2.6
        pts.append((r * math.cos(a), r * math.sin(a)))
    prism(bm, pts, -1, 1)


STAR = module("Star", star, bevel=0.5)
LINK = module("ChainLink", lambda bm: cube(bm, 0, 0, 0, 0.9, 2.8, 4.2))
WEIGHT = module("PineconeWeight", lambda bm: ball(bm, 1, 16, 10), smooth=True)
WEIGHT_RING = module("WeightRing", lambda bm: ring(bm, 0.01, 1, 0, 1, 32), bevel=0.15, smooth=True)
F1_BOTTOM = module("F1_Bottom", lambda bm: prism(bm, [(-F1W, 0), (F1W, 0), (F1W * 0.45, -16), (-F1W * 0.45, -16)], -F1D, F1D), bevel=0.8)
F1_BOTTOM = cut(F1_BOTTOM, [(HATCH[0], HATCH[1], HATCH[2] + 1.4, -20, 2)], "F1_Bottom_Chute")

# =================== assembly ===================

# ---- Floor 2: the round carved shelf (walk-tested shape, untouched) ----
g = group("F2")
for k in range(12):
    a = k * 30
    inst(SHELF_DECK, g, f"Shelf_Deck{k:02d}", SHADE, a, (0, 0, zf(1)))
    inst(SHELF_RIM, g, f"Shelf_Rim{k:02d}", KRAFT, a, (0, 0, zf(1)))
    inst(SHELF_LIP, g, f"Shelf_Lip{k:02d}", WALNUT, a, (0, 0, zf(1)))
    inst(BAL_GLASS, g, f"Balcony_Glass{k:02d}", GLASS, a + 21, (0, 0, zf(1) + 1), alpha=0.25)
    inst(BAL_RAIL, g, f"Balcony_Rail{k:02d}", KRAFT, a + 21, (0, 0, zf(1) + 5.5))
    for side in (-1, 1):
        d = math.radians(15 + a + side * 6)
        inst(POST, g, f"Balcony_Post{k:02d}{side}", WALNUT, 0, (R * math.cos(d), R * math.sin(d), zf(1) + 1))
        inst(FINIAL, g, f"Balcony_Finial{k:02d}{side}", BUTTER, 0, (R * math.cos(d), R * math.sin(d), zf(1) + 9))

for n, (a, r0) in enumerate(sorted(CORBELS.items())):
    inst(CORBEL_ME[r0], g, f"Shelf_Corbel{n:02d}", WALNUT, a, (0, 0, zf(1) - 1))

# ---- the house storeys: Floor 2 and Floor 3 ----
# Floor 2 is open on all sides (only support columns), so the bridges and pods flow straight in
COLUMN = module("Column", lambda bm: (bar(bm, 0, 0, 0, WALL_H, 1.8), bar(bm, 0, 0, 0, 2.2, 2.8), bar(bm, 0, 0, WALL_H - 2.6, 2.6, 3)), smooth=True)
for i, faces in ((1, None),
                 (2, {"front": "Long_Clock", "back": "Long", "west": "Short", "east": "Short"})):
    g = group(f"F{i + 1}")
    z = zf(i)
    tag = f"F{i + 1}"
    if i == 2:  # Floor 3's own slab; Floor 2 stands on the shelf deck
        inst(slab(HW, HD, [(0, 0, TUBE_R, -3, 3)], "F3"), g, "F3_Slab", WALNUT, 0, (0, 0, z))
    if faces:
        place_walls(g, tag, z, HW, HD, faces)
    else:
        xs = [-HW + 3 + k * (2 * HW - 6) / 4 for k in range(5)]
        ys = [-HD + 3 + k * (2 * HD - 6) / 3 for k in range(4)]
        spots = {(x, sy * (HD - 3)) for x in xs for sy in (-1, 1)} | {(sx * (HW - 3), y) for y in ys for sx in (-1, 1)}
        for n, (x, y) in enumerate(sorted(spots)):
            inst(COLUMN, g, f"{tag}_Column{n:02d}", KRAFT, 0, (x, y, z + 1))
        for s_ in (-1, 1):  # walnut header beams under Floor 3's slab edge
            inst(BLOCK, g, f"{tag}_HeaderFB{s_}", WALNUT, 0, (0, s_ * (HD - 1.5), z + FH - 2.6), (2 * HW - 1, 3, 3.2))
            inst(BLOCK, g, f"{tag}_HeaderWE{s_}", WALNUT, 0, (s_ * (HW - 1.5), 0, z + FH - 2.6), (3, 2 * HD - 6.4, 3.2))
    tiles(g, tag, z, HW, HD, lambda x, y: near_core(x, y))
    inst(CORE_RING, g, f"{tag}_CoreRing", FLOOR_RING[tag], 0, (0, 0, z))
    inst(CORE_EDGE, g, f"{tag}_CoreEdge", WALNUT, 0, (0, 0, z))
    inst(TUBE_GLASS, g, f"{tag}_TubeGlass", GLASS, 0, (0, 0, z + 1), alpha=0.28)
    inst(TUBE_DOOR, g, f"{tag}_TubeDoor", WALNUT, 0, (0, 0, z + 1))
    inst(TUBE_COLLAR, g, f"{tag}_TubeCollar", ORANGE, 0, (0, 0, z))
    # walnut skirting belt outside at floor level + corner pilasters
    for s in (-1, 1):
        inst(BLOCK, g, f"{tag}_BeltFB{s}", WALNUT, 0, (0, s * (HD + 0.6), z + 1.2), (2 * HW + 2.6, 1.4, 2.4))
        inst(BLOCK, g, f"{tag}_BeltWE{s}", WALNUT, 0, (s * (HW + 0.6), 0, z + 1.2), (1.4, 2 * HD - 0.2, 2.4))
    for k in range(4 if faces else 0):  # pilasters sit outside: inner faces hide in the wall
        sx, sy = (-1 if k < 2 else 1), (-1 if k % 2 else 1)
        inst(BLOCK, g, f"{tag}_Corner{k}", WALNUT, 0, (sx * (HW + 0.5), sy * (HD + 0.5), z + 1 + WALL_H / 2), (3, 3, WALL_H))

g = group("F2")
claw_walk(g, "F2_ClawsFront", zf(1), [(0, -(HD - 4)), (0, -(CORE_R + 6))], TEAL)
claw_walk(g, "F2_ClawsBack", zf(1), [(0, HD - 4), (0, CORE_R + 3)], WALNUT)
claw_walk(g, "F2_ClawsWest", zf(1), [(-(HW - 4), 0), (-(CORE_R + 6), 0)], ORANGE)
claw_walk(g, "F2_ClawsEast", zf(1), [(HW - 4, 0), (CORE_R + 6, 0)], BLUE)
claw_walk(g, "F2_ClawsWander", zf(1), [(-(HW - 8), -(HD - 8)), (-36, -22), (-22, -34)], RED)
claw_walk(g, "F2_ClawsWander2", zf(1), [(HW - 8, HD - 8), (36, 22), (22, 34)], TEAL)
g = group("F3")
claw_walk(g, "F3_ClawsWest", zf(2), [(-(CORE_R + 6), 4), (-(HW - 6), 4)], TEAL)
claw_walk(g, "F3_ClawsEast", zf(2), [(CORE_R + 6, -4), (HW - 6, -4)], BLUE)
claw_walk(g, "F3_ClawsBack", zf(2), [(-6, CORE_R + 3), (-14, HD - 6)], RED)
claw_walk(g, "F3_ClawsFront", zf(2), [(10, -(CORE_R + 6)), (30, -(HD - 8))], WALNUT)

# Clock face on the front of Floor 3 (below the cuckoo balcony)
CZ = zf(2) + 9
FRONT = -HD
inst(DIAL, g, "Clock_Bezel", WALNUT, rot=(math.radians(90), 0, 0), loc=(0, FRONT - 1.6, CZ), scale=(18, 18, 2))
inst(DIAL, g, "Clock_Face", CREAM, rot=(math.radians(90), 0, 0), loc=(0, FRONT - 3.0, CZ), scale=(15.5, 15.5, 1))
for k in range(12):
    a = math.radians(k * 30)
    big = k % 3 == 0
    inst(TICK, g, f"Clock_Tick{k:02d}", INK, rot=(0, a, 0), loc=(12.5 * math.sin(a), FRONT - 3.7, CZ + 12.5 * math.cos(a)), scale=(1.5 if big else 1, 1, 1.1 if big else 0.65))
inst(BLOCK, g, "Clock_HandHour", INK, rot=(0, math.radians(60), 0), loc=(3.6, FRONT - 4.1, CZ + 2.1), scale=(1.6, 0.6, 8.5))
inst(BLOCK, g, "Clock_HandMinute", INK, rot=(0, math.radians(-10), 0), loc=(-0.95, FRONT - 4.5, CZ + 5.4), scale=(1.1, 0.6, 12))
inst(DIAL, g, "Clock_Pin", BUTTER, rot=(math.radians(90), 0, 0), loc=(0, FRONT - 5.2, CZ), scale=(1.6, 1.6, 1.2))

# ---- Roof: the attic under the gable + cuckoo door + stork balcony ----
g = group("Attic")
z = zf(3)
inst(slab(HW, HD, [(0, 0, TUBE_R, -3, 3)], "Attic"), g, "Attic_Slab", WALNUT, 0, (0, 0, z))
tiles(g, "Attic", z, HW, HD, lambda x, y: near_core(x, y) or abs(x) > HW - 14)
inst(CORE_RING, g, "Attic_CoreRing", FLOOR_RING["Attic"], 0, (0, 0, z))
inst(CORE_EDGE, g, "Attic_CoreEdge", WALNUT, 0, (0, 0, z))
inst(TUBE_GLASS, g, "Attic_TubeGlass", GLASS, 0, (0, 0, z + 1), (1, 1, 0.75), alpha=0.28)
inst(TUBE_DOOR, g, "Attic_TubeDoor", WALNUT, 0, (0, 0, z + 1), (1, 1, 0.75))
inst(TUBE_COLLAR, g, "Attic_TubeCollar", ORANGE, 0, (0, 0, z))
inst(TUBE_COLLAR, g, "Attic_TubeTopCollar", ORANGE, 0, (0, 0, z + 1 + WALL_H * 0.75))
inst(BALL_ := module("Dome", lambda bm: ball(bm, 1, 16, 8), smooth=True), g, "Attic_TubeCap", ORANGE, 0, (0, 0, z + 2 + WALL_H * 0.75), (TUBE_R + 1, TUBE_R + 1, 5))
DOOR_HW, DOOR_TOP = 8, 16
gable_front = cut(GABLE, [], "GableFront")
inst(module("GableFrontCut", lambda bm: (
    prism(bm, [(-HW, 0), (-DOOR_HW, 0), (-DOOR_HW, DOOR_TOP), (DOOR_HW, DOOR_TOP), (DOOR_HW, 0), (HW, 0), (0, HW * PITCH)], -T / 2, T / 2)
)), g, "Gable_Front", KRAFT, 0, (0, FRONT + T / 2, WALL_TOP))
inst(module("GableBackCut", lambda bm: prism(bm, [(-HW, 0), (HW, 0), (0, HW * PITCH)], -T / 2, T / 2)), g, "Gable_Back", KRAFT, 0, (0, HD - T / 2, WALL_TOP))
bpy.data.meshes.remove(gable_front)
inst(module("CuckooDoorFrame", frame(2 * DOOR_HW, DOOR_TOP, 0), bevel=0.25), g, "Cuckoo_DoorFrame", WALNUT, 0, (0, FRONT + T / 2, WALL_TOP))
for s in (-1, 1):
    inst(BLOCK, g, f"Cuckoo_DoorLeaf{s}", BUTTER, -s * 35, (s * (DOOR_HW + 2.5), FRONT - 3.5, WALL_TOP + DOOR_TOP / 2), (7, 0.8, DOOR_TOP - 1))
BAL_W, BAL_D = 40, 26
inst(BLOCK, g, "Cuckoo_Balcony", WALNUT, 0, (0, FRONT - BAL_D / 2, WALL_TOP - 1), (BAL_W, BAL_D, 2.4))
inst(BLOCK, g, "Cuckoo_BalconyDeck", KRAFT, 0, (0, FRONT - BAL_D / 2, WALL_TOP + 0.4), (BAL_W - 2, BAL_D - 2, 0.4))
for s in (-1, 1):
    inst(BLOCK, g, f"Cuckoo_RailSide{s}", KRAFT, 0, (s * (BAL_W / 2 - 0.7), FRONT - BAL_D / 2, WALL_TOP + 4.5), (1.4, BAL_D, 1.4))
inst(BLOCK, g, "Cuckoo_RailFront", KRAFT, 0, (0, FRONT - BAL_D + 0.7, WALL_TOP + 4.5), (BAL_W + 0.4, 1.8, 1.8))
for k in range(9):
    inst(POST, g, f"Cuckoo_Spindle{k}", KRAFT, 0, (-BAL_W / 2 + 2.5 + k * (BAL_W - 5) / 8, FRONT - BAL_D + 0.7, WALL_TOP + 0.6), (0.4, 0.4, 0.55))
claw_walk(g, "Attic_Claws", z, [(0, -(CORE_R + 6)), (0, -(HD - 3))], ORANGE)
claw_walk(g, "Attic_ClawsSide", z, [(-(CORE_R + 6), 6), (-(HW - 16), 18)], BLUE)
claw_walk(g, "Attic_ClawsSide2", z, [(CORE_R + 6, -6), (HW - 16, -18)], WALNUT)

g = group("Roof")
inst(ROOF, g, "Roof_Left", TEAL, 0, (0, 0, RIDGE + 3))
inst(ROOF, g, "Roof_Right", TEAL, 180, (0, 0, RIDGE + 3))
for side in (0, 180):
    ca, sa = math.cos(math.radians(side)), math.sin(math.radians(side))
    for xd in SKY_XS:
        for y in SKY_YS:
            lx, ly, lz = sky_centre(xd, y)
            loc = (lx * ca - ly * sa, lx * sa + ly * ca, lz + RIDGE + 3)
            rot = (0, -SKY_A, math.radians(side))
            inst(SKY_FRAME, g, f"Skylight_Frame{side}_{y}", WALNUT, loc=loc, rot=rot)
            inst(SKY_GLASS, g, f"Skylight_Glass{side}_{y}", GLASS, loc=loc, rot=rot, alpha=0.25)
inst(RIDGE_CAP, g, "Roof_Ridge", RED, rot=(math.radians(90), 0, 0), loc=(0, 0, RIDGE + 2.5))
for yy, tag in ((-HD, "Front"), (HD, "Back")):
    out = -1 if yy < 0 else 1
    for side in (0, 180):
        inst(BARGE, g, f"Barge_{tag}{side}", RED, side, (0, yy + out * (EAVE + 0.5), RIDGE + 3.4))
BEAM_Z = DOOR_TOP + 2
inst(BLOCK, g, "Gable_Beam", WALNUT, 0, (0, FRONT - 0.6, WALL_TOP + BEAM_Z), (2 * (HW - BEAM_Z / PITCH) - 2, 1.6, 2.4))
inst(STAR, g, "Roof_Star", BUTTER, 0, (0, FRONT - EAVE - 2, RIDGE + 11))

# ---- Floor 1: the lower box hanging under the shelf ----
g = group("F1")
z = zf(0)
inst(slab(F1W, F1D, [(HATCH[0], HATCH[1], HATCH[2], -3, 3)], "F1"), g, "F1_Slab", WALNUT, 0, (0, 0, z))
place_walls(g, "F1", z, F1W, F1D, {"front": "F1Long", "back": "F1Long", "west": "F1Short", "east": "F1Short"})
tiles(g, "F1", z, F1W, F1D, lambda x, y: near_core(x, y, 18) or math.hypot(x - HATCH[0], y - HATCH[1]) < HATCH[2] + 5)
inst(module("F1CoreRing", lambda bm: ring(bm, TUBE_R, 20, 1, TILE_TOP + 0.45, 64), bevel=0.2, smooth=True), g, "F1_CoreRing", FLOOR_RING["F1"], 0, (0, 0, z))
inst(module("F1CoreEdge", lambda bm: ring(bm, 19.6, 21.2, 1, TILE_TOP + 0.65, 64), bevel=0.25, smooth=True), g, "F1_CoreEdge", WALNUT, 0, (0, 0, z))
inst(TUBE_PAD, g, "F1_TubeSeal", TEAL, 0, (0, 0, z))  # the tube is sealed here: the updraft starts on this pad
inst(TUBE_GLASS, g, "F1_TubeGlass", GLASS, 0, (0, 0, z + 1), alpha=0.28)
inst(TUBE_DOOR, g, "F1_TubeDoor", WALNUT, 0, (0, 0, z + 1))
inst(TUBE_COLLAR, g, "F1_TubeCollar", ORANGE, 0, (0, 0, z))
inst(HATCH_RIM, g, "F1_HatchRim", RED, 0, (HATCH[0], HATCH[1], z))
inst(CHUTE, g, "F1_Chute", WALNUT, 0, (HATCH[0], HATCH[1], z))
inst(CHUTE_LIP, g, "F1_ChuteLip", RED, 0, (HATCH[0], HATCH[1], z))
inst(F1_BOTTOM, g, "F1_TaperedBottom", WALNUT, 0, (0, 0, z - 0.5))
claw_walk(g, "F1_Claws", z, [(-14, 16), (-27, 4), (-24, -14), (-10, -24)], TEAL)
claw_walk(g, "F1_Claws2", z, [(20, 26), (32, 8), (26, -14), (10, -24)], BLUE)
claw_walk(g, "F1_Claws3", z, [(-F1W + 6, F1D - 6), (-6, F1D - 6)], RED)
for s in (-1, 1):
    inst(BLOCK, g, f"F1_BeltFB{s}", WALNUT, 0, (0, s * (F1D + 0.6), z + 1.2), (2 * F1W + 2.6, 1.4, 2.4))
    inst(BLOCK, g, f"F1_BeltWE{s}", WALNUT, 0, (s * (F1W + 0.6), 0, z + 1.2), (1.4, 2 * F1D - 0.8, 2.4))
for k in range(4):
    sx, sy = (-1 if k < 2 else 1), (-1 if k % 2 else 1)
    inst(BLOCK, g, f"F1_Corner{k}", WALNUT, 0, (sx * (F1W + 0.5), sy * (F1D + 0.5), z + 1 + WALL_H / 2), (3, 3, WALL_H))

# ---- hanging below: chains, pinecone weights, pendulum ----
g = group("Hangers")
HZ = zf(0) - 16.5
for x, length in ((-16, 62), (16, 88)):
    n = int(length / 3.6)
    for k in range(n):
        inst(LINK, g, f"Chain{x}_{k:02d}", BUTTER if k % 2 else ORANGE, 90 * (k % 2), (x, 0, HZ - 2.1 - k * 3.6))
    wz = HZ - length - 13
    inst(WEIGHT, g, f"Weight{x}", WALNUT, 0, (x, 0, wz), (5.5, 5.5, 13))
    for j, (dz, rr) in enumerate(((7, 5.2), (0, 6), (-7, 4.6))):
        inst(WEIGHT_RING, g, f"Weight{x}_Ring{j}", ORANGE, 0, (x, 0, wz + dz), (rr, rr, 1.4))
    inst(FINIAL, g, f"Weight{x}_Cap", ORANGE, 0, (x, 0, wz + 13.5), (1.4, 1.4, 1.2))
inst(BLOCK, g, "Pendulum_Rod", ORANGE, 0, (0, 0, HZ - 26), (1.4, 1.4, 52))
inst(DIAL, g, "Pendulum_Bob", ORANGE, rot=(math.radians(90), 0, 0), loc=(0, 0, HZ - 58), scale=(11, 11, 2))
inst(DIAL, g, "Pendulum_BobInset", BUTTER, rot=(math.radians(90), 0, 0), loc=(0, -1.2, HZ - 58), scale=(8, 8, 1))

print("RESULT kit", len(KIT.objects), "modules,", sum(len(c.objects) for c in SHELL.children), "placed")


def tris(me):
    return sum(len(p.vertices) - 2 for p in me.polygons)


placed = [o for c in SHELL.children for o in c.objects]
print("RESULT tris placed", sum(tris(o.data) for o in placed if o.type == "MESH"))
print("RESULT tris unique", sum(tris(m) for m in {o.data for o in placed if o.type == "MESH"}), "in", len({o.data for o in placed}), "meshes")
for c in SHELL.children:
    print("RESULT tris", c.name, sum(tris(o.data) for o in c.objects if o.type == "MESH"), "objects", len(c.objects))

if HEADLESS:
    KIT.hide_render = True
    scene = bpy.context.scene
    world = bpy.data.worlds.new("Sky")
    scene.world = world
    world.use_nodes = True
    nt = world.node_tree
    bg = nt.nodes["Background"]
    coord = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    mr = nt.nodes.new("ShaderNodeMapRange")
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    nt.links.new(coord.outputs["Generated"], sep.inputs[0])
    mr.inputs["From Min"].default_value = -1
    mr.inputs["From Max"].default_value = 1
    nt.links.new(sep.outputs[2], mr.inputs["Value"])
    nt.links.new(mr.outputs[0], ramp.inputs[0])
    cr = ramp.color_ramp
    cr.elements[0].position = 0.0
    cr.elements[0].color = srgb("#8FD3FF")
    cr.elements[1].position = 1.0
    cr.elements[1].color = srgb("#5AA9FF")
    for pos, col in ((0.42, "#FFF4E0"), (0.5, "#FFD9B0"), (0.62, "#8FD3FF")):
        cr.elements.new(pos).color = srgb(col)
    nt.links.new(ramp.outputs[0], bg.inputs[0])
    bpy.ops.object.light_add(type="SUN", rotation=(math.radians(58), 0, math.radians(-35)))
    sun = bpy.context.object
    sun.data.energy = 3.5
    sun.data.color = srgb("#FFE3A3")[:3]
    sun.data.angle = math.radians(3)
    engines = [i.identifier for i in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items]
    scene.render.engine = next((e for e in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE") if e in engines), engines[0])
    scene.view_settings.view_transform = "Standard"
    try:
        scene.eevee.taa_render_samples = 16
    except Exception:
        pass
    # interior fill so rooms read like a lit office (Roblox ambient does this in game)
    for i in range(4):
        bpy.ops.object.light_add(type="AREA", location=(0, 0, zf(i) + WALL_H - 1))
        lt = bpy.context.object
        lt.data.shape = "RECTANGLE"
        lt.data.size, lt.data.size_y = 2 * HW - 8, 2 * HD - 8
        lt.data.energy = 60000
        lt.data.color = srgb("#FFE3A3")[:3]
    for k in range(30):
        a = k * 2.399
        r = 170 + (k * 53) % 420
        bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=8, location=(r * math.cos(a), r * math.sin(a), 40 + (k % 3) * 10))
        c = bpy.context.object
        c.scale = (55, 40, 14)
        bpy.ops.object.shade_smooth()
        c.data.materials.append(mat(CREAM))

    def shoot(name, loc, look_at, lens):
        bpy.ops.object.camera_add(location=loc)
        cam = bpy.context.object
        d = [look_at[j] - loc[j] for j in range(3)]
        cam.rotation_euler = (math.atan2(math.hypot(d[0], d[1]), -d[2]), 0, math.atan2(d[1], d[0]) - math.pi / 2)
        cam.data.lens = lens
        cam.data.clip_end = 5000
        scene.camera = cam
        scene.render.resolution_x, scene.render.resolution_y = 1280, 720
        scene.render.filepath = os.path.join(OUT, name)
        bpy.ops.render.render(write_still=True)

    def show_only_up_to(name):
        order = ["Hangers", "F1", "F2", "F3", "Attic", "Roof"]
        cutoff = order.index(name)
        for k, c in GROUPS.items():
            c.hide_render = order.index(k) > cutoff

    shoot("hq_out_hero.png", (-230, -440, 330), (0, 0, 225), 28)
    shoot("hq_out_front.png", (0, -420, 240), (0, 0, 225), 26)
    shoot("hq_out_low.png", (140, -300, 170), (0, 0, 235), 24)
    for name, z in (("F1", zf(0)), ("F2", zf(1)), ("F3", zf(2)), ("Attic", zf(3))):
        show_only_up_to(name)
        shoot(f"hq_in_{name}_cutaway.png", (-110, -150, z + 140), (0, 0, z), 26)
    show_only_up_to("Roof")
    for name, z, loc, at in (
        ("F1", zf(0), (38, 28, zf(0) + 7), (-20, -30, zf(0) + 6)),
        ("F2", zf(1), (46, 32, zf(1) + 7), (-20, -10, zf(1) + 6)),
        ("F3", zf(2), (46, 32, zf(2) + 7), (-20, -10, zf(2) + 6)),
        ("Attic", zf(3), (22, 28, zf(3) + 9), (0, -50, zf(3) + 6)),
    ):
        shoot(f"hq_in_{name}_eye.png", loc, at, 16)
    for c in GROUPS.values():
        c.hide_render = False
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "hq_shell.blend"))
    print("RESULT ok")
