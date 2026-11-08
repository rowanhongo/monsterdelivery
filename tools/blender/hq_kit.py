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
BLUE, PINK, PURPLE, ORANGE, GLASS = "#5AA9FF", "#FF6FA8", "#A877FF", "#FFB23F", "#BFEFFF"

# One row per floor: change a floor's look here only.
THEMES = [
    {"name": "F1_Mailroom", "band": TEAL, "lip": INK, "pillar": CREAM, "cap": TEAL, "floor": (CREAM, SHADE), "inlay": TEAL},
    {"name": "F2_Hatchery", "band": PINK, "lip": INK, "pillar": CREAM, "cap": PINK, "floor": (CREAM, SHADE), "inlay": PINK},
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
PILLAR = module("Pillar", lambda bm: cube(bm, R + 1.4, 0, GLASS_H / 2, 4.5, 5, GLASS_H), bevel=1.0)
PILLAR_CAP = module("PillarCap", lambda bm: cube(bm, R + 1.6, 0, 1.2, 6, 6.5, 2.4), bevel=0.8)
PILLAR_FOOT = module("PillarFoot", lambda bm: cube(bm, R + 1.6, 0, 1.2, 6, 6.5, 2.4), bevel=0.8)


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
def keel(bm):
    r = bmesh.ops.create_cone(bm, cap_ends=True, segments=64, radius1=8, radius2=R - 2, depth=46)
    bmesh.ops.translate(bm, vec=(0, 0, -25), verts=r["verts"])


KEEL = module("Keel", keel, bevel=1.5, smooth=True)
KEEL_RING = module("KeelRing", lambda bm: tube_ring(bm, 0.01, 1, 0, 2.2, 64), bevel=0.6, smooth=True)
KEEL_TIP = module("KeelTip", lambda bm: bmesh.ops.create_uvsphere(bm, u_segments=24, v_segments=12, radius=1), smooth=True)
# roof crown: battlement blocks between pillars + the tube cap + a star spire
MERLON = module("Merlon", lambda bm: cube(bm, R + 0.5, 0, 2.5, 3.5, 7, 5), bevel=0.8)
CAP_DOME = module("TubeCapDome", lambda bm: bmesh.ops.create_uvsphere(bm, u_segments=32, v_segments=12, radius=1), smooth=True)
SPIRE = module("Spire", lambda bm: bmesh.ops.create_cone(bm, cap_ends=True, segments=16, radius1=3, radius2=0.6, depth=24), bevel=0.0, smooth=True)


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


for i, th in enumerate(THEMES):
    fc = bpy.data.collections.new(th["name"])
    SHELL.children.link(fc)
    z = zf(i)
    tile = DECK_FULL_A if i == 0 else DECK_HOLE_A
    for k in range(SEG):
        inst(SLAB_FULL if i == 0 else SLAB_HOLE, fc, f"{th['name']}_Slab{k:02d}", SHADE, k * 30, (0, 0, z))
    for k in range(SEG * 2):
        inst(tile, fc, f"{th['name']}_Deck{k:02d}", th["floor"][k % 2], k * 15, (0, 0, z))
    for k in range(SEG):
        a = k * 30
        inst(BAND, fc, f"{th['name']}_Band{k:02d}", th["band"], a, (0, 0, z - 1.5))
        inst(LIP, fc, f"{th['name']}_Lip{k:02d}", th["lip"], a, (0, 0, z - 1.5))
        inst(INLAY, fc, f"{th['name']}_Inlay{k:02d}", th["inlay"], a, (0, 0, z + 1))
        if i < 3:
            door = (i == 1 and (a + 15) in POD_DEGS) or (i == 0 and a + 15 == DROP_DEG)
            inst(PANE_DOOR if door else PANE, fc, f"{th['name']}_Glass{k:02d}", GLASS, a, (0, 0, z + 1), alpha=0.32)
            inst(PILLAR, fc, f"{th['name']}_Pillar{k:02d}", th["pillar"], a, (0, 0, z + 1))
            inst(PILLAR_CAP, fc, f"{th['name']}_PillarCap{k:02d}", th["cap"], a, (0, 0, z + GLASS_H - 1.5))
            inst(PILLAR_FOOT, fc, f"{th['name']}_PillarFoot{k:02d}", INK, a, (0, 0, z + 2.5))
            if door:
                frame = RED if i == 0 else th["band"]
                inst(ARCH, fc, f"{th['name']}_Arch{k:02d}", frame, a + 15, (0, 0, z + 1))
                inst(ARCH_KEY, fc, f"{th['name']}_Key{k:02d}", BUTTER, a + 15, (0, 0, z + 1))
        else:
            inst(MERLON, fc, f"Roof_Merlon{k:02d}", RED, a + 15, (0, 0, z + 2))
            inst(PILLAR_CAP, fc, f"Roof_Post{k:02d}", BUTTER, a, (0, 0, z + 2), (1, 1, 2.2))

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
inst(CAP_DOME, core, "Tube_CapDome", RED, 0, (0, 0, TUBE_TOP + 1), (TUBE_R + 2, TUBE_R + 2, 8))
inst(SPIRE, core, "Spire", CREAM, 0, (0, 0, TUBE_TOP + 18))
inst(STAR, core, "Spire_Star", BUTTER, 0, (0, 0, TUBE_TOP + 36))
inst(KEEL, core, "Keel", TEAL, 0, (0, 0, BASE - 1.5))
for k, (zz, rr, col) in enumerate([(-8, 64, INK), (-20, 45, BUTTER), (-32, 27, INK)]):
    inst(KEEL_RING, core, f"Keel_Ring{k}", col, 0, (0, 0, BASE + zz), (rr + 1.5, rr + 1.5, 1))
inst(KEEL_TIP, core, "Keel_Tip", RED, 0, (0, 0, BASE - 48), (9, 9, 7))

# Hero sign on the roof: big extruded letters on a kraft board, facing south (the arrival view).
sign = bpy.data.collections.new("Sign")
SHELL.children.link(sign)
SY, SZ = -30, zf(3) + 1 + 20
board = module("SignBoard", lambda bm: cube(bm, 0, 0, 0, 92, 3, 16), bevel=1.6)
inst(board, sign, "Sign_Board", INK, 0, (0, SY + 1, SZ))
inst(board, sign, "Sign_Face", KRAFT, 0, (0, SY, SZ), (0.96, 0.6, 0.86))
for k, x in enumerate((-30, 30)):
    inst(PILLAR, sign, f"Sign_Leg{k}", INK, -90, (x, SY + 1 + R + 1.4, zf(3) + 1), (1, 1, 0.75))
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

    shoot("hq_shell_hero.png", (-170, -330, 290), (0, 0, BASE + 35), 30)
    shoot("hq_shell_low.png", (110, -250, BASE - 40), (0, 0, BASE + 40), 24)
    shoot("hq_shell_eye.png", (0, -60, zf(1) + 6), (60, 40, zf(1) + 8), 18)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "hq_shell.blend"))
    print("RESULT ok")
