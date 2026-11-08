"""Cloud Post HQ shell, SHAPE PASS (D27): an office that borrows a cuckoo clock's silhouette.

The clock is only a shape (like a feeding bottle is only a shape for another game's tower):
a carved house with a steep gable roof, a clock face on the front, the cuckoo door and balcony
under the apex, standing on a round carved shelf, with chains, weights and a pendulum hanging
below. Inside it is still an office.

Floor 2 keeps its walk-tested shape exactly: round deck radius 80, tube, core ring, 12 bridge
openings at 15 + 30k deg. Everything else is free.

Modular: every repeated piece is one shared mesh in "HQ_Kit"; placed copies link to it.
Headless: blender --background --factory-startup --python tools/blender/hq_kit.py
  -> art/hq/hq_shell.blend, art/hq/hq_shell_*.png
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
TUBE_R, CORE_R = 12, 26
POD_DEGS = [15 + 30 * p for p in range(12)]


def zf(i):
    return BASE + i * FH


HW, HD = 50, 40  # clock house half-width (x) and half-depth (y); front faces -y
WALL_TOP = zf(3) + 1  # the house walls run Floor 2 -> Roof (attic floor)
PITCH = 0.8  # roof rise per stud
EAVE = 9  # roof overhang
RIDGE = WALL_TOP + HW * PITCH
F1W, F1D = 34, 26  # Floor 1 hangs below the shelf as the clock's lower box

# ---- colour bible (+ Walnut, D27: the dark carved-wood trim) ----
INK, CREAM, SHADE, KRAFT = "#3B2A4A", "#FFF4E0", "#F3DFC1", "#E8B67A"
WALNUT = "#A8693F"
RED, TEAL, TEALD, BUTTER = "#E8505B", "#2BB3A3", "#1F8C80", "#FFD45C"
BLUE, ORANGE, GLASS = "#5AA9FF", "#FFB23F", "#BFEFFF"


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
    ring_ = [(math.cos(math.radians(a0 + (a1 - a0) * k / steps)), math.sin(math.radians(a0 + (a1 - a0) * k / steps))) for k in range(steps + 1)]

    def v(r, c, z):
        return bm.verts.new((r * c[0], r * c[1], z))

    ob = [v(r1, c, z0) for c in ring_]
    ot = [v(r1, c, z1) for c in ring_]
    if r0 > 0:
        ib = [v(r0, c, z0) for c in ring_]
        it = [v(r0, c, z1) for c in ring_]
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


def ring(bm, r0, r1, z0, z1, steps=64):
    for k in range(4):
        sector(bm, r0, r1, k * 90, (k + 1) * 90, z0, z1, steps // 4)


def cube(bm, cx, cy, cz, sx, sy, sz):
    r = bmesh.ops.create_cube(bm, size=1)
    bmesh.ops.scale(bm, vec=(sx, sy, sz), verts=r["verts"])
    bmesh.ops.translate(bm, vec=(cx, cy, cz), verts=r["verts"])


def prism(bm, pts, y0, y1):
    """Extrude a polygon given in the XZ plane between y0 and y1."""
    a = [bm.verts.new((x, y0, z)) for x, z in pts]
    b = [bm.verts.new((x, y1, z)) for x, z in pts]
    n = len(pts)
    bm.faces.new(a[::-1])
    bm.faces.new(b)
    for k in range(n):
        bm.faces.new((a[k], a[(k + 1) % n], b[(k + 1) % n], b[k]))


def bar(bm, x, y, z0, h, r, segs=12):
    c = bmesh.ops.create_cone(bm, cap_ends=True, segments=segs, radius1=r, radius2=r, depth=h)
    bmesh.ops.translate(bm, vec=(x, y, z0 + h / 2), verts=c["verts"])


def ball(bm, r=1.0, u=24, v=12):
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
        bv.segments = 2
        bv.limit_method = "ANGLE"
        bv.angle_limit = math.radians(40)
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.modifier_apply(modifier="Bevel")
    for p in me.polygons:
        p.use_smooth = smooth
    me.materials.append(None)
    return me


def inst(me, coll, name, color, rz=0.0, loc=(0, 0, 0), scale=(1, 1, 1), alpha=1.0, rot=None):
    o = bpy.data.objects.new(name, me)
    coll.objects.link(o)
    o.location = loc
    o.rotation_euler = rot if rot else (0, 0, math.radians(rz))
    o.scale = scale
    o.material_slots[0].link = "OBJECT"
    o.material_slots[0].material = mat(color, alpha)
    return o


def group(name):
    c = bpy.data.collections.new(name)
    SHELL.children.link(c)
    return c


# ---- kit ----
SHELF_DECK = module("ShelfDeck", lambda bm: sector(bm, TUBE_R, R, 0, 30, -1, 1, 8))
SHELF_RIM = module("ShelfRim", lambda bm: sector(bm, R - 1, R + 3, 0, 30, -5, 1.5, 8), bevel=0.8)
SHELF_LIP = module("ShelfLip", lambda bm: sector(bm, R - 1, R + 4.2, 0, 30, -7, -4.6, 8), bevel=0.6)
CORBEL = module("Corbel", lambda bm: prism(bm, [(F1W - 2, 0), (R - 2, 0), (R - 8, -6), (F1W + 2, -26)], -2.5, 2.5), bevel=0.8)
RAIL_SPAN = 30 - 2 * 6  # balcony rail between two bridge openings
BAL_GLASS = module("BalconyGlass", lambda bm: sector(bm, R - 0.4, R + 0.2, 0, RAIL_SPAN, 0, 4.5, 6))
BAL_RAIL = module("BalconyRail", lambda bm: sector(bm, R - 1, R + 1.2, 0, RAIL_SPAN, 0, 1.6, 6), bevel=0.5, smooth=True)
POST = module("Post", lambda bm: cube(bm, 0, 0, 3.5, 2.6, 2.6, 7), bevel=0.5)
FINIAL = module("Finial", lambda bm: ball(bm, 1.6), smooth=True)
WALL = module("Block", lambda bm: cube(bm, 0, 0, 0, 1, 1, 1))


def window_frame(bm):
    cube(bm, 0, 0, 0, 10, 1.6, 1.4)
    cube(bm, 0, 0, 13, 11, 1.8, 1.8)
    cube(bm, -5, 0, 6.5, 1.4, 1.6, 13)
    cube(bm, 5, 0, 6.5, 1.4, 1.6, 13)
    cube(bm, 0, -0.2, 7.5, 0.8, 1.4, 11)


WINDOW_FRAME = module("WindowFrame", window_frame, bevel=0.3)
WINDOW_GLASS = module("WindowGlass", lambda bm: cube(bm, 0, 0, 6.5, 9, 0.3, 12))
SHUTTER = module("Shutter", lambda bm: cube(bm, 0, 0, 6.5, 4.6, 0.8, 13), bevel=0.3)


def roof_slab(bm):
    # one side of the gable: from the ridge (x=0) down past the wall to the eave, pitched
    L = HW + EAVE
    prism(bm, [(0, 0), (-L, -L * PITCH), (-L, -L * PITCH - 3), (0, -3)], -(HD + EAVE), HD + EAVE)


ROOF = module("RoofSlab", roof_slab, bevel=0.6)
GABLE = module("Gable", lambda bm: prism(bm, [(-HW, 0), (HW, 0), (0, HW * PITCH)], -1, 1))
L_B = HW + EAVE
BARGE = module("Bargeboard", lambda bm: prism(bm, [(0, 0.6), (-L_B, -L_B * PITCH + 0.6), (-L_B, -L_B * PITCH - 3.4), (0, -3.4)], -1.2, 1.2), bevel=0.4)
RIDGE_CAP = module("RidgeCap", lambda bm: bar(bm, 0, 0, -(HD + EAVE + 1), 2 * (HD + EAVE + 1), 2.2, 16), smooth=True)
DIAL = module("Dial", lambda bm: bar(bm, 0, 0, -0.5, 1, 1, 48), bevel=0.15, smooth=True)
TICK = module("Tick", lambda bm: cube(bm, 0, 0, 0, 1.6, 0.8, 4), bevel=0.2)


def star(bm):
    pts = []
    for k in range(10):
        a = math.pi / 2 + k * math.pi / 5
        r = 6 if k % 2 == 0 else 2.6
        pts.append((r * math.cos(a), r * math.sin(a)))
    prism(bm, pts, -1, 1)


def link(bm):
    cube(bm, 0, 0, 0, 0.9, 2.8, 4.2)


STAR = module("Star", star, bevel=0.5)
LINK = module("ChainLink", link, bevel=0.35)
CONE_WEIGHT = module("PineconeWeight", lambda bm: ball(bm, 1, 16, 10), smooth=True)
SCALE_RING = module("WeightRing", lambda bm: ring(bm, 0.01, 1, 0, 1, 32), bevel=0.15, smooth=True)
TUBE_GLASS = module("TubeGlass", lambda bm: ring(bm, TUBE_R - 0.5, TUBE_R, BASE, WALL_TOP + 1, 48), smooth=True)
F1_BOTTOM = module("F1_Bottom", lambda bm: prism(bm, [(-F1W, 0), (F1W, 0), (F1W * 0.45, -16), (-F1W * 0.45, -16)], -F1D, F1D), bevel=0.8)

# ---- assembly ----
# Floor 2: the round carved shelf the clock stands on (walk-tested shape, untouched)
g = group("F2_Shelf")
for k in range(12):
    a = k * 30
    inst(SHELF_DECK, g, f"Shelf_Deck{k:02d}", CREAM if k % 2 else SHADE, a, (0, 0, zf(1)))
    inst(SHELF_RIM, g, f"Shelf_Rim{k:02d}", KRAFT, a, (0, 0, zf(1)))
    inst(SHELF_LIP, g, f"Shelf_Lip{k:02d}", WALNUT, a, (0, 0, zf(1)))
    inst(CORBEL, g, f"Shelf_Corbel{k:02d}", WALNUT, a, (0, 0, zf(1) - 1))
    inst(BAL_GLASS, g, f"Balcony_Glass{k:02d}", GLASS, a + 21, (0, 0, zf(1) + 1), alpha=0.25)
    inst(BAL_RAIL, g, f"Balcony_Rail{k:02d}", KRAFT, a + 21, (0, 0, zf(1) + 5.5))
    for side in (-1, 1):
        d = math.radians(15 + a + side * 6)
        inst(POST, g, f"Balcony_Post{k:02d}{side}", WALNUT, 0, (R * math.cos(d), R * math.sin(d), zf(1) + 1))
        inst(FINIAL, g, f"Balcony_Finial{k:02d}{side}", BUTTER, 0, (R * math.cos(d), R * math.sin(d), zf(1) + 9))

# The clock house: Floor 2 + Floor 3 storeys, office windows with shutters
g = group("House")
H = WALL_TOP - zf(1)
inst(WALL, g, "House_Walls", KRAFT, 0, (0, 0, zf(1) + H / 2), (2 * HW, 2 * HD, H))
for zz in (zf(1) + 1, zf(2) - 1.5):
    inst(WALL, g, f"House_Belt{zz}", WALNUT, 0, (0, 0, zz + 1), (2 * HW + 2.4, 2 * HD + 2.4, 3))
for k in range(4):  # corner pilasters
    sx, sy = (-1 if k < 2 else 1), (-1 if k % 2 else 1)
    inst(WALL, g, f"House_Corner{k}", WALNUT, 0, (sx * HW, sy * HD, zf(1) + H / 2), (4, 4, H))


def windows(storey_z, face, count, skip=()):
    """face: ('x', sign) or ('y', sign). Windows centred along the face."""
    axis, sgn = face
    span = 2 * (HD if axis == "x" else HW)
    for n in range(count):
        if n in skip:
            continue
        t = -span / 2 + span * (n + 0.5) / count
        if axis == "y":
            loc, rz = (t, sgn * (HD + 0.6), storey_z), 0
        else:
            loc, rz = (sgn * (HW + 0.6), t, storey_z), 90
        tag = f"Win_{axis}{sgn}_{storey_z}_{n}"
        inst(WINDOW_GLASS, g, tag + "_G", GLASS, rz, loc, alpha=0.45)
        inst(WINDOW_FRAME, g, tag + "_F", WALNUT, rz, loc)
        for s in (-1, 1):
            off = 8 * s
            sl = (loc[0] + (off if axis == "y" else 0), loc[1] + (off if axis == "x" else 0), loc[2])
            inst(SHUTTER, g, f"{tag}_S{s}", TEAL, rz, sl)


for zz in (zf(1) + 6, zf(2) + 6):
    windows(zz, ("y", 1), 5)
    windows(zz, ("x", -1), 4)
    windows(zz, ("x", 1), 4)
windows(zf(1) + 6, ("y", -1), 5, skip=(2,))  # front: main doors in the middle on Floor 2
inst(WALL, g, "House_FrontDoor", TEALD, 0, (0, -(HD + 0.8), zf(1) + 9), (14, 1, 16))
inst(WALL, g, "House_FrontDoorFrame", WALNUT, 0, (0, -(HD + 1), zf(1) + 17.5), (18, 1.6, 2.4))

# Clock face on the front, Floor 3 storey
CZ = zf(2) + 13
FRONT = -(HD)
inst(DIAL, g, "Clock_Bezel", WALNUT, rot=(math.radians(90), 0, 0), loc=(0, FRONT - 1, CZ), scale=(21, 21, 2))
inst(DIAL, g, "Clock_Face", CREAM, rot=(math.radians(90), 0, 0), loc=(0, FRONT - 2.4, CZ), scale=(18, 18, 1))
for k in range(12):
    a = math.radians(k * 30)
    big = k % 3 == 0
    inst(TICK, g, f"Clock_Tick{k:02d}", INK, rot=(0, a, 0), loc=(15 * math.sin(a), FRONT - 3.1, CZ + 15 * math.cos(a)), scale=(1.6 if big else 1, 1, 1.2 if big else 0.7))
inst(WALL, g, "Clock_HandHour", INK, rot=(0, math.radians(60), 0), loc=(4.3, FRONT - 3.5, CZ + 2.5), scale=(1.8, 0.6, 10))
inst(WALL, g, "Clock_HandMinute", INK, rot=(0, math.radians(-10), 0), loc=(-1.1, FRONT - 3.9, CZ + 6.5), scale=(1.2, 0.6, 14))
inst(DIAL, g, "Clock_Pin", BUTTER, rot=(math.radians(90), 0, 0), loc=(0, FRONT - 4.3, CZ), scale=(1.8, 1.8, 1.2))

# Roof: steep gable, ridge front-to-back, carved bargeboards, cuckoo door + stork balcony
g = group("Roof")
inst(ROOF, g, "Roof_Left", TEAL, 0, (0, 0, RIDGE + 3))
inst(ROOF, g, "Roof_Right", TEAL, 180, (0, 0, RIDGE + 3))
inst(RIDGE_CAP, g, "Roof_Ridge", RED, rot=(math.radians(90), 0, 0), loc=(0, 0, RIDGE + 2.5))
for yy, tag in ((-HD, "Front"), (HD, "Back")):
    inst(GABLE, g, f"Gable_{tag}", KRAFT, 0, (0, yy, WALL_TOP))
    out = -1 if yy < 0 else 1
    for side in (0, 180):
        inst(BARGE, g, f"Barge_{tag}{side}", RED, side, (0, yy + out * (EAVE + 0.5), RIDGE + 3.4))
inst(WALL, g, "Gable_Beam", WALNUT, 0, (0, FRONT - 1, WALL_TOP + 1), (2 * HW + 4, 2.2, 3))
DZ = WALL_TOP + 9
inst(WALL, g, "Cuckoo_Door", TEALD, 0, (0, FRONT - 1.2, DZ + 7), (14, 1, 14))
for s in (-1, 1):
    inst(WALL, g, f"Cuckoo_DoorLeaf{s}", BUTTER, s * 25, (s * 9.5, FRONT - 4, DZ + 7), (6.5, 0.8, 13))
inst(WALL, g, "Cuckoo_Balcony", WALNUT, 0, (0, FRONT - 9, DZ - 0.5), (30, 18, 2.4))
inst(WALL, g, "Cuckoo_BalconyRail", KRAFT, 0, (0, FRONT - 17.5, DZ + 3), (30, 1.4, 1.4))
for k in range(7):
    inst(POST, g, f"Cuckoo_Spindle{k}", KRAFT, 0, (-14 + k * 28 / 6, FRONT - 17.5, DZ + 0.7), (0.5, 0.5, 0.33))
inst(STAR, g, "Roof_Star", BUTTER, 0, loc=(0, FRONT - EAVE - 2, RIDGE + 11))

# Floor 1: the clock's lower box, hanging under the shelf, tapering into a carved bottom
g = group("F1_Box")
inst(WALL, g, "F1_Walls", KRAFT, 0, (0, 0, zf(0) + 12), (2 * F1W, 2 * F1D, 26))
inst(WALL, g, "F1_Belt", WALNUT, 0, (0, 0, zf(0) + 1), (2 * F1W + 2.4, 2 * F1D + 2.4, 3))
inst(F1_BOTTOM, g, "F1_TaperedBottom", WALNUT, 0, (0, 0, zf(0) - 0.5))
for n in range(4):
    x = -F1W + 2 * F1W * (n + 0.5) / 4
    for sgn in (-1, 1):
        loc = (x, sgn * (F1D + 0.6), zf(0) + 4)
        inst(WINDOW_GLASS, g, f"F1_Win{n}{sgn}_G", GLASS, 0, loc, alpha=0.45)
        inst(WINDOW_FRAME, g, f"F1_Win{n}{sgn}_F", WALNUT, 0, loc)

# Hanging below: two chains with pinecone weights + the pendulum
g = group("Hangers")
HZ = zf(0) - 16.5
for x, length in ((-16, 62), (16, 88)):
    n = int(length / 3.6)
    for k in range(n):
        inst(LINK, g, f"Chain{x}_{k:02d}", BUTTER if k % 2 else ORANGE, 90 * (k % 2), (x, 0, HZ - 2.1 - k * 3.6))
    wz = HZ - length - 13
    inst(CONE_WEIGHT, g, f"Weight{x}", WALNUT, 0, (x, 0, wz), (5.5, 5.5, 13))
    for j, (dz, rr) in enumerate(((7, 5.2), (0, 6), (-7, 4.6))):
        inst(SCALE_RING, g, f"Weight{x}_Ring{j}", ORANGE, 0, (x, 0, wz + dz), (rr, rr, 1.4))
    inst(FINIAL, g, f"Weight{x}_Cap", ORANGE, 0, (x, 0, wz + 13.5), (1.4, 1.4, 1.2))
inst(WALL, g, "Pendulum_Rod", ORANGE, 0, (0, 0, HZ - 26), (1.4, 1.4, 52))
inst(DIAL, g, "Pendulum_Bob", ORANGE, rot=(math.radians(90), 0, 0), loc=(0, 0, HZ - 58), scale=(11, 11, 2))
inst(DIAL, g, "Pendulum_BobInset", BUTTER, rot=(math.radians(90), 0, 0), loc=(0, -1.2, HZ - 58), scale=(8, 8, 1))

g = group("Core")
inst(TUBE_GLASS, g, "Tube_Glass", GLASS, alpha=0.3)

print("RESULT kit", len(KIT.objects), "modules,", sum(len(c.objects) for c in SHELL.children), "placed")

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

    shoot("hq_shell_hero.png", (-230, -440, 330), (0, 0, 225), 28)
    shoot("hq_shell_low.png", (140, -300, 170), (0, 0, 235), 24)
    shoot("hq_shell_front.png", (0, -420, 240), (0, 0, 225), 26)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "hq_shell.blend"))
    print("RESULT ok")
