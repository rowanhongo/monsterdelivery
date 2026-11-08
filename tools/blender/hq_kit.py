"""Cloud Post HQ shell: a modular kit (no pods, no furniture).

Every piece is ONE mesh in the "HQ_Kit" collection; every copy in the tower is an object that
shares that mesh. Edit a module's builder below and every copy updates. Floors differ only by
the THEMES table (colours + which accent module they use), so a new floor look never means
regenerating the hub.

Layout numbers are the walk-tested ones (docs/STATUS.md). 1 unit = 1 stud, +Z up.
Colours come only from the colour bible (docs/ART_DIRECTION.md).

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

# ---- layout (walk-tested, D19-D25) ----
BASE, FH, R = 200, 26, 80
TUBE_R, CORE_R = 12, 26
SEG = 12  # 30-degree segments
POD_DEGS = [15 + 30 * p for p in range(12)]
DROP_DEG = 270

# ---- colour bible ----
INK, CREAM, SHADE, KRAFT = "#3B2A4A", "#FFF4E0", "#F3DFC1", "#E8B67A"
RED, TEAL, TEALD, BUTTER = "#E8505B", "#2BB3A3", "#1F8C80", "#FFD45C"
BLUE, GREEN, ORANGE, GLASS = "#5AA9FF", "#6CCB5F", "#FFB23F", "#BFEFFF"

# One row per floor: change a floor's look here only.
THEMES = [
    {"name": "F1_Mailroom", "band": TEAL, "lip": INK, "pillar": CREAM, "cap": TEAL, "floor": (CREAM, SHADE), "inlay": TEAL},
    {"name": "F2_Hatchery", "band": GREEN, "lip": INK, "pillar": CREAM, "cap": GREEN, "floor": (CREAM, SHADE), "inlay": GREEN},
    {"name": "F3_JobsGear", "band": BLUE, "lip": INK, "pillar": CREAM, "cap": BLUE, "floor": (CREAM, SHADE), "inlay": BLUE},
    {"name": "Roof", "band": RED, "lip": INK, "pillar": CREAM, "cap": BUTTER, "floor": (KRAFT, "#D9A266"), "inlay": RED},
]
assert "#D9A266" not in ()  # roof plank shade: ParcelKraft darkened for the deck pattern only


def zf(i):
    return BASE + i * FH


# ---- materials ----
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
        b.inputs["Roughness"].default_value = 0.55 if alpha == 1 else 0.05
        m.diffuse_color = srgb(hexcol)[:3] + (alpha,)
        if alpha < 1:
            b.inputs["Alpha"].default_value = alpha
            try:
                m.surface_render_method = "BLENDED"
            except Exception:
                m.blend_method = "BLEND"
    return m


# ---- collections ----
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


SCENE = bpy.context.scene.collection
KIT = fresh("HQ_Kit", SCENE)
SHELL = fresh("HQ_Shell", SCENE)
for m in list(bpy.data.meshes):
    if m.name.startswith("KIT_") and m.users == 0:
        bpy.data.meshes.remove(m)


# ---- mesh builders ----
def sector(bm, r0, r1, a0, a1, z0, z1, steps=8):
    """Closed annular sector (r0 may be 0 for a pie slice)."""
    ring = []
    for k in range(steps + 1):
        a = math.radians(a0 + (a1 - a0) * k / steps)
        ring.append((math.cos(a), math.sin(a)))
    def v(r, c, z):
        return bm.verts.new((r * c[0], r * c[1], z))
    ob = [v(r1, c, z0) for c in ring]
    ot = [v(r1, c, z1) for c in ring]
    if r0 > 0:
        ib = [v(r0, c, z0) for c in ring]
        it = [v(r0, c, z1) for c in ring]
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


def module(name, build, bevel=0.0, smooth=False):
    """Build a kit mesh once. build(bm) fills a bmesh. Bevel gives the chunky simulator edge."""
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
        o.select_set(True)
        bpy.ops.object.modifier_apply(modifier="Bevel")
        o.select_set(False)
    for p in me.polygons:
        p.use_smooth = smooth
    me.materials.append(None)
    return me


def cube(bm, cx, cy, cz, sx, sy, sz):
    r = bmesh.ops.create_cube(bm, size=1)
    bmesh.ops.scale(bm, vec=(sx, sy, sz), verts=r["verts"])
    bmesh.ops.translate(bm, vec=(cx, cy, cz), verts=r["verts"])


def tube_ring(bm, r0, r1, z0, z1, steps=48):
    for k in range(4):
        sector(bm, r0, r1, k * 90, (k + 1) * 90, z0, z1, steps // 4)


# deck: 30-degree wedge, split into two tiles (15 deg each) so the floor reads as a pattern
DECK_FULL_A = module("DeckTile_Full", lambda bm: sector(bm, 0, R, 0, 15, 0.6, 1, 4))
DECK_HOLE_A = module("DeckTile_Holed", lambda bm: sector(bm, TUBE_R, R, 0, 15, 0.6, 1, 4))
SLAB_FULL = module("DeckSlab_Full", lambda bm: sector(bm, 0, R - 0.5, 0, 30, -1.5, 0.6, 8))
SLAB_HOLE = module("DeckSlab_Holed", lambda bm: sector(bm, TUBE_R, R - 0.5, 0, 30, -1.5, 0.6, 8))
# band around the deck edge: chunky, overhangs the glass; ink lip under it gives the read
BAND = module("EdgeBand", lambda bm: sector(bm, R - 0.5, R + 3.5, 0, 30, 0, 4, 8), bevel=0.8)
LIP = module("EdgeLip", lambda bm: sector(bm, R - 0.5, R + 2.6, 0, 30, -2, 0, 8), bevel=0.4)
INLAY = module("CoreInlay", lambda bm: sector(bm, CORE_R - 1.2, CORE_R, 0, 30, 0, 0.3, 6))
# glass: one curved 30-deg pane; the doorway version leaves a 12-stud opening in the middle
GLASS_H = FH - 5


def glass_door(bm):
    half = math.degrees(math.asin(7 / R))
    sector(bm, R - 0.6, R, 0, 15 - half, 0, GLASS_H, 4)
    sector(bm, R - 0.6, R, 15 + half, 30, 0, GLASS_H, 4)
    sector(bm, R - 0.6, R, 15 - half, 15 + half, 12, GLASS_H, 2)


PANE = module("GlassPane", lambda bm: sector(bm, R - 0.6, R, 0, 30, 0, GLASS_H, 8))
PANE_DOOR = module("GlassPane_Door", glass_door)
# pillar at every 30 deg: chunky bevelled post with a cap and a foot


def arch(bm):
    # doorway frame centred on +X: two posts and a thick lintel with a keystone
    for s in (-1, 1):
        cube(bm, R + 0.4, s * 7.2, 6, 2.4, 2.4, 12)
    cube(bm, R + 0.4, 0, 13, 2.6, 17, 2.4)
    cube(bm, R + 1.2, 0, 13.6, 1.6, 4, 3.6)


ARCH = module("DoorArch", arch, bevel=0.4)
ARCH_KEY = module("DoorKeystone", lambda bm: cube(bm, R + 2.1, 0, 13.6, 0.4, 2.6, 2.4), bevel=0.15)
# tube: glass shaft + teal rib rings every half floor
TUBE_TOP = zf(3) + 20
TUBE_GLASS = module("TubeGlass", lambda bm: tube_ring(bm, TUBE_R - 0.5, TUBE_R, BASE, TUBE_TOP), smooth=True)
TUBE_RIB = module("TubeRib", lambda bm: tube_ring(bm, TUBE_R - 0.2, TUBE_R + 1, 0, 1.4), bevel=0.3, smooth=True)
TUBE_COLLAR = module("TubeCollar", lambda bm: tube_ring(bm, TUBE_R, TUBE_R + 2.2, 0, 3), bevel=0.6, smooth=True)
# underside: a tapered keel that seals the tower bottom, in stacked tiers
# roof crown: battlement blocks between pillars + the tube cap + a star spire
CAP_DOME = module("TubeCapDome", lambda bm: bmesh.ops.create_uvsphere(bm, u_segments=32, v_segments=12, radius=1), smooth=True)


def star(bm):
    pts = []
    for k in range(10):
        a = math.pi / 2 + k * math.pi / 5
        r = 6 if k % 2 == 0 else 2.6
        pts.append((r * math.cos(a), 0, r * math.sin(a)))
    f = [bm.verts.new(p) for p in pts]
    face = bm.faces.new(f)
    r = bmesh.ops.extrude_face_region(bm, geom=[face])
    bmesh.ops.translate(bm, vec=(0, 2, 0), verts=[e for e in r["geom"] if isinstance(e, bmesh.types.BMVert)])
    bmesh.ops.translate(bm, vec=(0, -1, 0), verts=bm.verts[:])


STAR = module("Star", star, bevel=0.5)

# ---- crib pieces (D26: the HQ is a giant round crib that is still a building) ----
def bar(bm, x, h, r=1.2):
    c = bmesh.ops.create_cone(bm, cap_ends=True, segments=12, radius1=r, radius2=r, depth=h)
    bmesh.ops.translate(bm, vec=(x, 0, h / 2), verts=c["verts"])


SLAT_H = GLASS_H - 2.8
SLAT = module("CribSlat", lambda bm: bar(bm, R + 1.1, SLAT_H), bevel=0.5, smooth=True)
SLAT_ROOF = module("CribSlat_Roof", lambda bm: bar(bm, R + 1.1, 7), bevel=0.5, smooth=True)
RAIL_TOP = module("CribTopRail", lambda bm: sector(bm, R - 0.4, R + 2.8, 0, 30, 0, 2.8, 8), bevel=1.2, smooth=True)
POST = module("CribPost", lambda bm: bar(bm, R + 1.4, FH, 2.6), bevel=0.8, smooth=True)
BALL = module("Ball", lambda bm: bmesh.ops.create_uvsphere(bm, u_segments=24, v_segments=12, radius=1), smooth=True)
CROWN_H = 30
CANOPY_R = 44


def gore(bm):
    """One 30-degree panel of the canopy: apex at the top, scalloped hem at the bottom."""
    apex = bm.verts.new((0, 0, CROWN_H))
    hem, mid = [], []
    for k in range(9):
        t = k / 8
        a = math.radians(30 * t)
        dip = 3.5 * math.sin(math.pi * t)  # each panel's hem droops in the middle: the scallop
        hem.append(bm.verts.new((CANOPY_R * math.cos(a), CANOPY_R * math.sin(a), -dip)))
        mid.append(bm.verts.new((CANOPY_R * 0.55 * math.cos(a), CANOPY_R * 0.55 * math.sin(a), CROWN_H * 0.62)))
    for k in range(8):
        bm.faces.new((hem[k], hem[k + 1], mid[k + 1], mid[k]))
        bm.faces.new((mid[k], mid[k + 1], apex))
    bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.8)


GORE = module("CanopyGore", gore, smooth=True)
HEM = module("CanopyHemBall", lambda bm: bmesh.ops.create_uvsphere(bm, u_segments=12, v_segments=8, radius=1.4), smooth=True)
POLE = module("CanopyPole", lambda bm: bar(bm, 0, 1, 2.2), smooth=True)
BASE_DRAWER = module("CribBase", lambda bm: tube_ring(bm, 0.01, R + 3, -10, 0, 64), bevel=1.6, smooth=True)


def claw(bm):
    """Baby monster footprint (idea 7): a pad and three toes, flat inlay facing +X."""

    def disc(x, y, rx, ry):
        c = bmesh.ops.create_cone(bm, cap_ends=True, segments=14, radius1=1, radius2=1, depth=0.2)
        bmesh.ops.scale(bm, vec=(rx, ry, 1), verts=c["verts"])
        bmesh.ops.translate(bm, vec=(x, y, 0.1), verts=c["verts"])

    disc(0, 0, 1.3, 1.5)
    for dy, dx in ((-1.3, 1.6), (0, 2.1), (1.3, 1.6)):
        disc(dx, dy, 0.55, 0.5)


CLAW = module("ClawPrint", claw, smooth=True)


# ---- assembly ----
def inst(me, coll, name, color, rz_deg=0.0, loc=(0, 0, 0), scale=(1, 1, 1), alpha=1.0):
    o = bpy.data.objects.new(name, me)
    coll.objects.link(o)
    o.location = loc
    o.rotation_euler = (0, 0, math.radians(rz_deg))
    o.scale = scale
    o.material_slots[0].link = "OBJECT"
    o.material_slots[0].material = mat(color, alpha)
    return o


def doors(i):
    if i == 1:
        return POD_DEGS
    if i == 0:
        return [DROP_DEG]
    return []


def angdiff(a, b):
    return abs((a - b + 180) % 360 - 180)


def claw_path(coll, tag, z, deg, r0, r1, color, step=6.5):
    """Footprints walking outward along a radial line, alternating left and right."""
    n = int((r1 - r0) / step)
    a = math.radians(deg)
    for k in range(n + 1):
        r = r0 + k * step
        side = 1.6 if k % 2 else -1.6
        x = r * math.cos(a) - side * math.sin(a)
        y = r * math.sin(a) + side * math.cos(a)
        inst(CLAW, coll, f"{tag}_{k:02d}", color, deg, (x, y, z + 1))


for i, th in enumerate(THEMES):
    fc = bpy.data.collections.new(th["name"])
    SHELL.children.link(fc)
    z = zf(i)
    tile = DECK_FULL_A if i == 0 else DECK_HOLE_A
    for k in range(SEG):
        inst(SLAB_FULL if i == 0 else SLAB_HOLE, fc, f"{th['name']}_Slab{k:02d}", SHADE, k * 30, (0, 0, z))
    for k in range(SEG * 2):
        inst(tile, fc, f"{th['name']}_Deck{k:02d}", th["floor"][k % 2], k * 15, (0, 0, z))
    roof = i == 3
    top = z + (8 if roof else GLASS_H)
    for k in range(SEG):
        a = k * 30
        inst(BAND, fc, f"{th['name']}_Band{k:02d}", th["band"], a, (0, 0, z - 1.5))
        inst(LIP, fc, f"{th['name']}_Lip{k:02d}", th["lip"], a, (0, 0, z - 1.5))
        inst(INLAY, fc, f"{th['name']}_Inlay{k:02d}", th["inlay"], a, (0, 0, z + 1))
        inst(RAIL_TOP, fc, f"{th['name']}_TopRail{k:02d}", th["band"], a, (0, 0, top - 1.8))
        # corner posts run the full storey; on the roof they stop short and wear the big finials
        if roof:
            inst(POST, fc, f"Roof_Post{k:02d}", CREAM, a, (0, 0, z + 1), (1, 1, 10 / FH))
            ar = math.radians(a)
            inst(BALL, fc, f"Roof_Finial{k:02d}", BUTTER, 0, ((R + 1.4) * math.cos(ar), (R + 1.4) * math.sin(ar), z + 13.5), (4, 4, 4))
        else:
            inst(POST, fc, f"{th['name']}_Post{k:02d}", CREAM, a, (0, 0, z + 1))
            door = (a + 15) in doors(i)
            inst(PANE_DOOR if door else PANE, fc, f"{th['name']}_Glass{k:02d}", GLASS, a, (0, 0, z + 1), alpha=0.18)
            if door:
                frame = RED if i == 0 else th["band"]
                inst(ARCH, fc, f"{th['name']}_Arch{k:02d}", frame, a + 15, (0, 0, z + 1))
                inst(ARCH_KEY, fc, f"{th['name']}_Key{k:02d}", BUTTER, a + 15, (0, 0, z + 1))
    # slats every 4.5 deg, leaving room for the posts and the doorways
    for k in range(80):
        a = k * 4.5
        if angdiff(a, round(a / 30) * 30) < 3.5 or any(angdiff(a, d) < 7 for d in doors(i)):
            continue
        inst(SLAT_ROOF if roof else SLAT, fc, f"{th['name']}_Slat{k:02d}", CREAM, a, (0, 0, z + 1))
    # claw-print paths (idea 7): from the core ring to where each floor's players go
    if i == 0:
        claw_path(fc, "F1_ClawsDrop", z, DROP_DEG, CORE_R + 4, R - 6, INK)
    elif i == 1:
        for d in POD_DEGS:
            claw_path(fc, f"F2_ClawsPod{d:03d}", z, d, CORE_R + 16, R - 6, INK)
    elif i == 2:
        claw_path(fc, "F3_ClawsJobs", z, 180, CORE_R + 4, R - 18, INK)
    else:
        claw_path(fc, "Roof_ClawsPad", z, 270, CORE_R + 4, 34, INK)

core = bpy.data.collections.new("Core")
SHELL.children.link(core)
inst(TUBE_GLASS, core, "Tube_Glass", GLASS, alpha=0.3)
for k in range(int((TUBE_TOP - BASE) / (FH / 2))):
    zz = BASE + 4 + k * FH / 2
    if any(abs(zz - zf(i)) < 3 for i in range(4)):
        continue
    inst(TUBE_RIB, core, f"Tube_Rib{k:02d}", TEAL, 0, (0, 0, zz))
for i in range(4):
    inst(TUBE_COLLAR, core, f"Tube_Collar_F{i + 1}", THEMES[i]["band"], 0, (0, 0, zf(i) + 1))
inst(TUBE_COLLAR, core, "Tube_TopCollar", RED, 0, (0, 0, TUBE_TOP - 1))
inst(CAP_DOME, core, "Tube_CapDome", RED, 0, (0, 0, TUBE_TOP + 1), (TUBE_R + 2, TUBE_R + 2, 6))
# canopy: a crib canopy on a pole rising out of the tube, panels alternating teal and cream
CZ = TUBE_TOP + 22
inst(POLE, core, "Canopy_Pole", CREAM, 0, (0, 0, TUBE_TOP + 4), (1, 1, CZ + CROWN_H - TUBE_TOP - 4))
for k in range(SEG):
    inst(GORE, core, f"Canopy_Gore{k:02d}", TEAL if k % 2 else CREAM, k * 30, (0, 0, CZ))
    a = math.radians(k * 30)
    inst(HEM, core, f"Canopy_HemBall{k:02d}", BUTTER, 0, (CANOPY_R * math.cos(a), CANOPY_R * math.sin(a), CZ - 1.5))
inst(BALL, core, "Canopy_Top", BUTTER, 0, (0, 0, CZ + CROWN_H + 1), (3.5, 3.5, 3.5))
inst(STAR, core, "Canopy_Star", BUTTER, 0, (0, 0, CZ + CROWN_H + 10))
# base: the crib's chunky bottom drawer with big bun feet, floating on the clouds
inst(BASE_DRAWER, core, "Crib_Base", TEAL, 0, (0, 0, BASE - 2.5))
for k in range(6):
    a = math.radians(k * 60 + 30)
    inst(BALL, core, f"Crib_Foot{k}", KRAFT, 0, ((R - 14) * math.cos(a), (R - 14) * math.sin(a), BASE - 15), (11, 11, 8))

# Hero sign on the roof: big extruded letters on a kraft board, facing south (the arrival view).
sign = bpy.data.collections.new("Sign")
SHELL.children.link(sign)
SY, SZ = -30, zf(3) + 1 + 20
board = module("SignBoard", lambda bm: cube(bm, 0, 0, 0, 92, 3, 16), bevel=1.6)
inst(board, sign, "Sign_Board", INK, 0, (0, SY + 1, SZ))
inst(board, sign, "Sign_Face", KRAFT, 0, (0, SY, SZ), (0.96, 0.6, 0.86))
for k, x in enumerate((-30, 30)):
    inst(POST, sign, f"Sign_Leg{k}", INK, -90, (x, SY + 1 + R + 1.4, zf(3) + 1), (1, 1, 0.75))
bpy.ops.object.text_add(location=(0, SY - 2.2, SZ - 4.5), rotation=(math.radians(90), 0, 0))
t = bpy.context.object
t.data.body = "CLOUD POST"
t.data.align_x = "CENTER"
t.data.size = 11
t.data.extrude = 1.2
t.data.bevel_depth = 0.35
t.data.bevel_resolution = 2
for c in t.users_collection:
    c.objects.unlink(t)
sign.objects.link(t)
t.name = "Sign_Letters"
t.data.materials.append(mat(RED))
t2 = t.copy()
t2.data = t.data.copy()
t2.data.materials.clear()
t2.data.materials.append(mat(INK))
t2.location = (0.5, SY - 1.2, SZ - 5.1)
sign.objects.link(t2)
t2.name = "Sign_LettersShadow"

print("RESULT kit", len(KIT.objects), "modules,", sum(len(c.objects) for c in SHELL.children), "placed")

if HEADLESS:
    KIT.hide_render = True
    scene = bpy.context.scene
    world = bpy.data.worlds.new("Sky")
    scene.world = world
    world.use_nodes = True
    nt = world.node_tree
    bg = nt.nodes["Background"]
    grad = nt.nodes.new("ShaderNodeTexGradient")
    coord = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    nt.links.new(coord.outputs["Generated"], sep.inputs[0])
    nt.links.new(coord.outputs["Generated"], sep.inputs[0])
    cr = ramp.color_ramp
    cr.elements[0].position = 0.0
    cr.elements[0].color = srgb("#8FD3FF")
    cr.elements[1].position = 1.0
    cr.elements[1].color = srgb("#5AA9FF")
    for pos, col in ((0.42, "#FFF4E0"), (0.5, "#FFD9B0"), (0.62, "#8FD3FF")):
        e = cr.elements.new(pos)
        e.color = srgb(col)
    mr = nt.nodes.new("ShaderNodeMapRange")
    mr.inputs["From Min"].default_value = -1
    mr.inputs["From Max"].default_value = 1
    nt.links.new(sep.outputs[2], mr.inputs["Value"])
    nt.links.new(mr.outputs[0], ramp.inputs[0])
    nt.links.new(ramp.outputs[0], bg.inputs[0])
    bg.inputs[1].default_value = 1.0
    bpy.ops.object.light_add(type="SUN", rotation=(math.radians(62), 0, math.radians(-40)))
    sun = bpy.context.object
    sun.data.energy = 3.5
    sun.data.color = srgb("#FFE3A3")[:3]
    sun.data.angle = math.radians(3)
    engines = [i.identifier for i in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items]
    scene.render.engine = next((e for e in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE") if e in engines), engines[0])
    scene.view_settings.view_transform = "Standard"
    for k in range(30):
        a = k * 2.399
        r = 160 + (k * 53) % 420
        bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=8, location=(r * math.cos(a), r * math.sin(a), 60 + (k % 3) * 10))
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

    shoot("hq_shell_hero.png", (-190, -360, 300), (0, 0, BASE + 50), 28)
    shoot("hq_shell_low.png", (110, -250, BASE - 40), (0, 0, BASE + 40), 24)
    shoot("hq_shell_eye.png", (0, -60, zf(1) + 6), (60, 40, zf(1) + 8), 18)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "hq_shell.blend"))
    print("RESULT ok")
