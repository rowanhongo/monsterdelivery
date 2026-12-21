"""Skullduggery: the default skeleton, built from code (1 Blender unit = 1 stud, Z up, front = -Y).

Style: between a cartoon and a real skeleton, like a Halloween prop skeleton. Real anatomy
(true/false/floating ribs, sternum, clavicles, scapulae, vertebrae, pelvis, radius+ulna,
tibia+fibula, finger and toe bones, separate jaw), with a slightly big skull and slightly thick bones.
Each organic part is built from primitives, voxel-remeshed and smoothed so the joins read as moulded bone.

Sized to Roblox's R6 body: legs z 0-2, torso z 2-4, head above 4. Parts (cosmetic slots):
  Skull (+ Jaw, Teeth, SocketsDark, EyeGlow), RibCage, BackboneUpper/Lower, Hips, Scarf, and per side
  UpperArm, LowerArm, Hand, UpperLeg, LowerLeg, Foot. Rigged to an R15-layout armature plus a Jaw bone.
Scarf and EyeGlow carry the round colour; every bone is Bone Ivory.

Run in Blender: exec(open(r"<this file>").read())
"""
import math

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

IVORY = "#F4EBD9"
INK = "#1E1A33"
ROUND = "#3D7BFF"  # demo round colour: Blue
COLL = "Skeleton_Default"


# ------------------------------------------------------------------ helpers
def srgb(h):
    h = h.lstrip("#")
    c = [int(h[i : i + 2], 16) / 255 for i in (0, 2, 4)]
    return [x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c] + [1.0]


def material(name, hexcol, emit=0.0, rough=0.5):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    try:
        m.use_nodes = True
    except Exception:
        pass
    p = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    p.inputs["Base Color"].default_value = srgb(hexcol)
    p.inputs["Roughness"].default_value = rough
    if emit:
        p.inputs["Emission Color"].default_value = srgb(hexcol)
        p.inputs["Emission Strength"].default_value = emit
    m.diffuse_color = srgb(hexcol)
    return m


def rot(x=0, y=0, z=0):
    return Euler((math.radians(x), math.radians(y), math.radians(z))).to_matrix().to_4x4()


def place(loc, r=None, scale=(1, 1, 1)):
    M = Matrix.Translation(Vector(loc))
    if r is not None:
        M = M @ r
    return M @ Matrix.Diagonal(Vector((*scale, 1.0)))


def ball(bm, loc, r, scale=(1, 1, 1), rt=None, seg=20):
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=max(8, seg // 2 + 2), radius=r, matrix=place(loc, rt, scale))


def ell(bm, loc, radii, rt=None, seg=24):
    ball(bm, loc, 1.0, radii, rt, seg)


def cyl(bm, p1, p2, r1, r2=None, seg=14):
    p1, p2 = Vector(p1), Vector(p2)
    d = p2 - p1
    q = Vector((0, 0, 1)).rotation_difference(d).to_matrix().to_4x4()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r1, radius2=r2 if r2 is not None else r1,
                          depth=d.length, matrix=Matrix.Translation((p1 + p2) / 2) @ q)


def spline(ctrl, n=24):
    """Catmull-Rom through control points."""
    P = [Vector(c) for c in ctrl]
    P = [P[0] * 2 - P[1]] + P + [P[-1] * 2 - P[-2]]
    out = []
    for i in range(1, len(P) - 2):
        p0, p1, p2, p3 = P[i - 1], P[i], P[i + 1], P[i + 2]
        steps = max(2, n // (len(ctrl) - 1))
        for k in range(steps):
            t = k / steps
            out.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t
                              + (-p0 + 3 * p1 - 3 * p2 + p3) * t * t * t))
    out.append(P[-2])
    return out


def tube(bm, ctrl, r, r_end=None, n=24, seg=10, caps=True, flat=1.0):
    """Swept tube through control points, radius tapering r -> r_end. flat squashes along the normal."""
    pts = spline(ctrl, n) if len(ctrl) > 2 else [Vector(ctrl[0]).lerp(Vector(ctrl[1]), i / 8) for i in range(9)]
    r_end = r if r_end is None else r_end
    t_prev = (pts[1] - pts[0]).normalized()
    up = Vector((0, 0, 1)) if abs(t_prev.z) < 0.9 else Vector((1, 0, 0))
    nrm = t_prev.cross(up).normalized()
    rings = []
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        nrm = (t_prev.rotation_difference(t) @ nrm).normalized()
        bnm = t.cross(nrm).normalized()
        t_prev = t
        rr = r + (r_end - r) * i / (len(pts) - 1)
        ring = []
        for j in range(seg):
            a = 2 * math.pi * j / seg
            ring.append(bm.verts.new(p + nrm * math.cos(a) * rr * flat + bnm * math.sin(a) * rr))
        rings.append(ring)
    for a, b in zip(rings, rings[1:]):
        for j in range(seg):
            bm.faces.new((a[j], a[(j + 1) % seg], b[(j + 1) % seg], b[j]))
    for ring, c in ((rings[0], pts[0]), (rings[-1], pts[-1])):   # always closed, so the remesher keeps it
        cv = bm.verts.new(c)
        for j in range(seg):
            bm.faces.new((ring[j], ring[(j + 1) % seg], cv))
    if caps:
        ball(bm, pts[0], r * 1.02, seg=10)
        ball(bm, pts[-1], r_end * 1.02, seg=10)


def rbox(bm, loc, size, bevel=0.01, rt=None):
    res = bmesh.ops.create_cube(bm, size=1.0, matrix=place(loc, rt, size))
    vs = res["verts"]
    es = list({e for v in vs for e in v.link_edges})
    bmesh.ops.bevel(bm, geom=vs + es, offset=bevel, segments=2, affect="EDGES", profile=0.5)


def make(name, build, mat, coll):
    bm = bmesh.new()
    build(bm)
    me = bpy.data.meshes.new(name)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = True
    ob = bpy.data.objects.new(name, me)
    ob.data.materials.append(mat)
    coll.objects.link(ob)
    return ob


def apply_mod(ob, mod):
    with bpy.context.temp_override(object=ob, active_object=ob):
        bpy.ops.object.modifier_apply(modifier=mod.name)


def mould(ob, voxel, smooth=6, tris=None):
    """Fuse the primitives into one moulded surface, then thin it to a polygon budget."""
    m = ob.modifiers.new("remesh", "REMESH")
    m.mode = "VOXEL"
    m.voxel_size = voxel
    m.adaptivity = 0.0
    apply_mod(ob, m)
    outward(ob)
    if smooth:
        m = ob.modifiers.new("smooth", "SMOOTH")
        m.factor = 0.5
        m.iterations = smooth
        apply_mod(ob, m)
    if tris:
        decimate(ob, tris)
    for p in ob.data.polygons:
        p.use_smooth = True


def outward(ob):
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(ob.data)
    bm.free()


def decimate(ob, tris):
    now = sum(len(p.vertices) - 2 for p in ob.data.polygons)
    if now > tris:
        m = ob.modifiers.new("dec", "DECIMATE")
        m.ratio = tris / now
        apply_mod(ob, m)


def cut(target, cutter):
    m = target.modifiers.new("b", "BOOLEAN")
    m.operation = "DIFFERENCE"
    m.solver = "EXACT"
    m.use_self = True
    m.object = cutter
    apply_mod(target, m)
    bpy.data.objects.remove(cutter, do_unlink=True)


# ------------------------------------------------------------------ anatomy
def spine_y(z):
    """The S-curve of the spine: neck forward, upper back out, lower back in."""
    pts = [(2.15, 0.12), (2.6, 0.08), (3.0, 0.17), (3.45, 0.22), (3.9, 0.15), (4.3, 0.07)]
    for (z0, y0), (z1, y1) in zip(pts, pts[1:]):
        if z <= z1:
            t = max(0.0, (z - z0) / (z1 - z0))
            return y0 + (y1 - y0) * (3 * t * t - 2 * t * t * t)
    return pts[-1][1]


RIBS = [  # (z at the spine, half-width, how far round the rib goes as a fraction of pi)
    (3.70, 0.30, 0.80), (3.60, 0.40, 0.80), (3.50, 0.47, 0.80), (3.40, 0.52, 0.80), (3.30, 0.55, 0.80),
    (3.20, 0.56, 0.80), (3.10, 0.555, 0.79), (3.00, 0.54, 0.77), (2.90, 0.51, 0.75), (2.80, 0.47, 0.72),
    (2.70, 0.42, 0.45), (2.61, 0.34, 0.33),
]
STERNUM_TOP, STERNUM_BOT, CHEST_FRONT = 3.74, 3.16, -0.4


def rib_path(z, w, reach, s):
    yb = spine_y(z) - 0.02
    pts = []
    for k in range(13):
        a = math.pi * reach * k / 12
        x = s * (0.05 + w * math.sin(a) * (1.0 - 0.12 * a / math.pi))
        y = (yb + CHEST_FRONT) / 2 + (yb - CHEST_FRONT) / 2 * math.cos(a) - 0.06 * math.sin(a)
        zz = z + 0.03 * math.sin(a) - 0.3 * (a / math.pi) ** 1.4
        pts.append((x, y, zz))
    return pts


# The skull is authored in real centimetres (from adult skull measurements) and scaled to the R6 head:
# 23 cm from crown to chin becomes 0.85 studs, about 1.25x life size so it still reads on a phone.
K = 0.037
SKULL_O = Vector((0, 0.02, 4.5))


def C(x, y, z):
    return SKULL_O + Vector((x, y, z)) * K


def Cr(rx, ry, rz):
    return (rx * K, ry * K, rz * K)


def build_skull(bm):
    ell(bm, C(0, 0.4, 3.2), Cr(7.0, 9.2, 6.9), seg=56)                      # cranium: one smooth egg, 14 x 19 cm
    tube(bm, [C(-5.4, -6.4, 1.0), C(-2.6, -7.5, 1.6), C(0, -7.7, 1.4), C(2.6, -7.5, 1.6), C(5.4, -6.4, 1.0)],
         1.0 * K, 1.0 * K, flat=0.7)                                         # brow ridge
    ell(bm, C(0, -7.2, -0.4), Cr(1.0, 0.9, 1.9))                            # bridge of the nose
    ell(bm, C(0, -5.0, -4.0), Cr(4.4, 3.2, 3.0), seg=28)                    # upper jaw (maxilla)
    ell(bm, C(0, -3.2, -2.6), Cr(4.8, 3.0, 2.6), seg=24)                    # cheek mass behind the face
    tube(bm, [C(-3.3, -2.2, -6.6), C(-2.7, -5.6, -6.6), C(0, -7.2, -6.6), C(2.7, -5.6, -6.6), C(3.3, -2.2, -6.6)],
         1.0 * K, 1.0 * K)                                                   # tooth ridge
    for s in (-1, 1):
        ell(bm, C(s * 5.0, -4.8, -1.8), Cr(1.9, 1.9, 1.7))                  # cheekbone
        tube(bm, [C(s * 5.3, -4.4, -2.0), C(s * 6.3, -1.0, -2.2), C(s * 6.2, 1.8, -1.6)], 0.75 * K, 0.6 * K)  # arch
        ell(bm, C(s * 5.0, 2.6, -4.2), Cr(0.9, 1.0, 1.5))                   # mastoid


def skull_cutters(bm):
    for s in (-1, 1):
        ell(bm, C(s * 3.25, -8.6, -0.5), Cr(2.15, 4.6, 1.95), rt=rot(y=-s * 10), seg=28)   # eye sockets, 4 x 3.6 cm
    ell(bm, C(0, -8.6, -3.4), Cr(1.35, 3.0, 1.25), seg=20)                   # nose hole, wide at the bottom
    ell(bm, C(0, -8.8, -2.1), Cr(0.7, 3.0, 1.6), seg=16)                    # ... narrow at the top


def teeth(bm, z, h, up, rad):
    for i in range(14):
        a = math.radians(-80 + i * (160 / 13))
        x, y = math.sin(a) * rad, -4.3 - math.cos(a) * rad
        front = abs(i - 6.5) < 2.5
        w = 0.8 if front else 1.0
        rbox(bm, C(x, y, z + up * h / 2), (w * K, 0.75 * K, (h if front else h * 0.8) * K), 0.18 * K,
             rt=rot(z=-math.degrees(a)))


def build_jaw(bm):
    arc = [(-4.6, 0.6), (-4.2, -3.0), (-2.5, -6.0), (0, -7.0), (2.5, -6.0), (4.2, -3.0), (4.6, 0.6)]
    tube(bm, [C(x, y, -9.2) for x, y in arc], 0.95 * K, n=36)               # tooth-bearing edge
    tube(bm, [C(x * 0.97, y * 1.02, -10.4) for x, y in arc], 0.95 * K, n=36)  # lower edge
    ell(bm, C(0, -7.2, -10.6), Cr(1.7, 0.8, 1.0))                           # chin
    for s in (-1, 1):
        for dy in (-0.6, 0.6):                                              # ramus: one solid plate up to the hinge
            tube(bm, [C(s * 4.6, 0.4 + dy, -9.8), C(s * 4.8, 1.0 + dy, -7.0), C(s * 4.9, 1.4 + dy * 0.5, -4.6)],
                 0.9 * K, 0.75 * K, flat=0.5)
        ell(bm, C(s * 4.9, 1.6, -4.2), Cr(1.0, 0.8, 0.6))                   # hinge


def build_spine(bm, lo=2.0, hi=4.4):
    z = 2.22
    while z < 4.3:
        if z < 2.9:
            r, h, gap = 0.085, 0.085, 0.12
        elif z < 3.95:
            r, h, gap = 0.065, 0.065, 0.09
        else:
            r, h, gap = 0.05, 0.05, 0.075
        y = spine_y(z)
        if not lo <= z < hi:
            z += gap
            continue
        cyl(bm, (0, y, z - h / 2), (0, y, z + h / 2), r, seg=16)
        cyl(bm, (0, y, z - h / 2 - 0.012), (0, y, z - h / 2), r * 0.85, seg=12)          # disc lip
        tube(bm, [(0, y + r * 0.6, z), (0, y + r + 0.08, z - 0.03), (0, y + r + 0.12, z - 0.07)], 0.022, 0.014, caps=True)
        for s in (-1, 1):
            tube(bm, [(s * r * 0.5, y + r * 0.6, z), (s * (r + 0.07), y + r * 0.9, z + 0.005)], 0.017, 0.013)
        z += gap
    if lo < 2.2:
        ell(bm, (0, 0.14, 2.12), (0.11, 0.05, 0.13))                        # sacrum
        ell(bm, (0, 0.16, 1.98), (0.04, 0.03, 0.05))                        # tailbone


def build_ribcage(bm):
    sz = lambda i: STERNUM_TOP - 0.04 - i * (STERNUM_TOP - STERNUM_BOT - 0.08) / 6
    for i, (z, w, reach) in enumerate(RIBS):
        for s in (-1, 1):
            pts = rib_path(z, w, reach, s)
            tube(bm, pts[::2] + [pts[-1]], 0.03, 0.026, flat=0.55, n=30)
            end = Vector(pts[-1])
            if i < 7:                                                         # true ribs: cartilage to the sternum
                tube(bm, [end, (s * 0.07, CHEST_FRONT - 0.01, sz(i))], 0.024, 0.02, flat=0.6)
            elif i < 10:                                                      # false ribs: join the costal arch
                tube(bm, [end, ((end.x + s * 0.07) / 2, CHEST_FRONT + 0.02, (end.z + STERNUM_BOT) / 2),
                          (s * 0.06, CHEST_FRONT, STERNUM_BOT + 0.02)], 0.022, 0.018, flat=0.6)
    ell(bm, (0, CHEST_FRONT - 0.01, STERNUM_TOP - 0.05), (0.075, 0.028, 0.065))      # manubrium
    ell(bm, (0, CHEST_FRONT - 0.015, (STERNUM_TOP + STERNUM_BOT) / 2 - 0.05), (0.05, 0.026, 0.24))
    ell(bm, (0, CHEST_FRONT, STERNUM_BOT - 0.03), (0.022, 0.015, 0.05))               # xiphoid
    for s in (-1, 1):
        tube(bm, [(s * 0.07, CHEST_FRONT - 0.01, 3.76), (s * 0.3, CHEST_FRONT + 0.02, 3.83),
                  (s * 0.58, -0.22, 3.84), (s * 0.8, -0.06, 3.86)], 0.032, 0.03, flat=0.8)   # clavicle
        ell(bm, (s * 0.34, 0.29, 3.5), (0.13, 0.018, 0.18), rt=rot(z=-s * 28, y=s * 8), seg=24)  # scapula
        tube(bm, [(s * 0.22, 0.34, 3.62), (s * 0.5, 0.3, 3.74), (s * 0.8, 0.1, 3.86)], 0.025, 0.03)  # its spine
        ell(bm, (s * 0.86, 0.02, 3.8), (0.07, 0.07, 0.05))                   # shoulder socket


def build_hips(bm):
    for s in (-1, 1):
        crest = spline([(s * 0.1, 0.17, 2.38), (s * 0.3, 0.13, 2.44), (s * 0.42, -0.06, 2.33)], 14)
        tube(bm, [(s * 0.1, 0.17, 2.38), (s * 0.3, 0.13, 2.44), (s * 0.42, -0.06, 2.33)], 0.032, 0.03)  # crest
        for k in range(0, len(crest), 2):                                  # the wing: a curved fan of bone
            c = crest[k]
            mid = Vector((s * 0.2 + c.x * 0.35, c.y * 0.6 + 0.02, 2.2))
            tube(bm, [(s * 0.24, 0.02, 2.06), mid, c], 0.03, 0.03, flat=0.45)
        ell(bm, (s * 0.27, 0.0, 2.0), (0.075, 0.075, 0.075))               # hip socket
        tube(bm, [(s * 0.27, -0.02, 2.0), (s * 0.18, -0.13, 1.96), (s * 0.06, -0.17, 1.94),
                  (0, -0.17, 1.94)], 0.035, 0.03)                           # pubis
        tube(bm, [(s * 0.26, 0.04, 1.96), (s * 0.22, 0.04, 1.86), (s * 0.15, -0.05, 1.86),
                  (s * 0.1, -0.15, 1.92)], 0.035, 0.03)                     # ischium (leaves the hole)
        tube(bm, [(s * 0.08, 0.15, 2.22), (s * 0.2, 0.08, 2.08), (s * 0.27, 0.01, 2.02)], 0.035, 0.03)  # pelvic brim


def build_upper_arm(bm, s):
    x = s * 0.92
    ell(bm, (x, 0.02, 3.75), (0.08, 0.08, 0.08))                            # humerus head
    tube(bm, [(x, 0.02, 3.72), (x + s * 0.03, 0.0, 3.3), (x + s * 0.06, 0.0, 2.97)], 0.05, 0.045, caps=False)
    for d in (-1, 1):
        ell(bm, (x + s * 0.06 + d * 0.04, 0.0, 2.94), (0.045, 0.05, 0.04))  # elbow


def build_forearm(bm, s):
    x = s * 0.92
    ell(bm, (x + s * 0.06, 0.07, 2.96), (0.03, 0.035, 0.05))                # olecranon
    tube(bm, [(x + s * 0.08, 0.05, 2.92), (x + s * 0.09, 0.04, 2.6), (x + s * 0.1, 0.03, 2.34)], 0.03, 0.022)   # ulna
    tube(bm, [(x + s * 0.04, -0.03, 2.9), (x + s * 0.06, -0.05, 2.6), (x + s * 0.08, -0.06, 2.34)], 0.024, 0.034)  # radius


def build_hand(bm, s):
    x = s * 1.01
    ell(bm, (x, -0.01, 2.28), (0.04, 0.08, 0.05))                           # wrist bones
    for i, y in enumerate((-0.055, -0.02, 0.015, 0.05)):
        length = (0.0, 0.03, 0.02, -0.01)[i]
        a = Vector((x, y * 0.9, 2.25))
        b = Vector((x + s * 0.005, y * 1.15, 2.11))
        c = Vector((x + s * 0.01, y * 1.3, 1.99 - length))
        d = Vector((x + s * 0.012, y * 1.35, 1.91 - length * 1.4))
        e = Vector((x + s * 0.012, y * 1.38, 1.85 - length * 1.6))
        tube(bm, [a, b], 0.022, 0.018)
        tube(bm, [b, c], 0.019, 0.017)
        tube(bm, [c, d], 0.017, 0.015)
        tube(bm, [d, e], 0.015, 0.012)
    tube(bm, [(x, -0.07, 2.26), (x - s * 0.01, -0.12, 2.17), (x - s * 0.015, -0.16, 2.1), (x - s * 0.018, -0.19, 2.05)],
         0.022, 0.014)                                                       # thumb


def build_thigh(bm, s):
    x = s * 0.4
    ell(bm, (s * 0.28, 0.0, 2.0), (0.07, 0.07, 0.07))                       # femur head
    tube(bm, [(s * 0.29, 0.0, 2.0), (x, 0.0, 1.95)], 0.045, 0.05)           # femur neck
    ell(bm, (x + s * 0.04, 0.02, 1.96), (0.05, 0.05, 0.065))                # greater trochanter
    tube(bm, [(x, 0.0, 1.95), (x - s * 0.01, -0.02, 1.5), (x - s * 0.02, 0.0, 1.12)], 0.055, 0.05, caps=False)
    for d in (-1, 1):
        ell(bm, (x - s * 0.02 + d * 0.045, 0.02, 1.08), (0.05, 0.065, 0.05))  # knee condyles
    ell(bm, (x - s * 0.02, -0.08, 1.06), (0.04, 0.02, 0.05))                # kneecap


def build_shin(bm, s):
    xt = s * 0.4 - s * 0.02
    ell(bm, (xt, 0.01, 0.99), (0.085, 0.07, 0.035))                         # tibia plateau
    tube(bm, [(xt, 0.0, 0.98), (xt, -0.01, 0.6), (xt + s * 0.005, 0.0, 0.2)], 0.05, 0.042, caps=False)
    ell(bm, (xt - s * 0.04, 0.0, 0.18), (0.03, 0.035, 0.035))               # inner ankle
    tube(bm, [(xt + s * 0.07, 0.04, 0.96), (xt + s * 0.075, 0.035, 0.55), (xt + s * 0.07, 0.03, 0.2)], 0.02, 0.018)   # fibula
    ell(bm, (xt + s * 0.07, 0.03, 0.18), (0.028, 0.03, 0.035))              # outer ankle


def build_foot(bm, s):
    xt = s * 0.4 - s * 0.02
    ell(bm, (xt, 0.02, 0.12), (0.06, 0.08, 0.05))                           # ankle bones
    ell(bm, (xt, 0.1, 0.07), (0.05, 0.07, 0.05))                            # heel
    for i in range(5):
        xo = xt + s * (-0.06 + i * 0.03)
        base = Vector((xt + s * (-0.03 + i * 0.015), -0.06, 0.1))
        mid = Vector((xo, -0.28 + abs(i - 1) * 0.015, 0.04))
        tip = Vector((xo, -0.37 + abs(i - 1) * 0.02, 0.025))
        tube(bm, [base, mid], 0.018, 0.015)
        tube(bm, [mid, tip], 0.014, 0.011)


def build_scarf(bm):
    """A knotted neckerchief: a soft band round the neck, a knot at the front, two ribbon tails over the chest."""
    for dz in (0.0, 0.035, 0.07):                                            # the band, three wraps deep
        band = []
        for k in range(17):
            a = 2 * math.pi * k / 16
            band.append((math.sin(a) * 0.16, -math.cos(a) * 0.17 + 0.01, 3.9 + dz + 0.06 * (1 - math.cos(a)) / 2))
        tube(bm, band, 0.035, 0.035, n=48, seg=10, caps=False)
    ell(bm, (0.05, -0.2, 3.9), (0.06, 0.05, 0.055))                          # the knot
    tube(bm, [(0.04, -0.22, 3.87), (0.05, -0.35, 3.79), (0.06, -0.48, 3.66), (0.07, -0.5, 3.48)],
         0.075, 0.09, flat=0.28, seg=14)                                     # long tail
    tube(bm, [(0.07, -0.22, 3.87), (0.12, -0.35, 3.8), (0.17, -0.47, 3.68), (0.2, -0.49, 3.56)],
         0.065, 0.08, flat=0.28, seg=14)                                     # short tail


LIMBS = [  # (part name, builder, voxel, tris)
    ("UpperArm", build_upper_arm, 0.009, 1500), ("LowerArm", build_forearm, 0.008, 1500),
    ("Hand", build_hand, 0.0065, 3000), ("UpperLeg", build_thigh, 0.009, 2000),
    ("LowerLeg", build_shin, 0.009, 1800), ("Foot", build_foot, 0.008, 2000),
]


def build_limbs(side, s, ivory, coll, only=None):
    pre = ("Left" if s > 0 else "Right")   # facing -Y, the character's left is +X
    for name, fn, vox, tris in LIMBS:
        if only and name not in only:
            continue
        mould(make(pre + name, lambda bm, fn=fn: fn(bm, s), ivory, coll), vox, smooth=5, tris=tris)


# ------------------------------------------------------------------ rig (R15 joint layout + a jaw)
# Bone: (head joint, tail, parent). Joint positions are where the bones meet on this skeleton.
JOINTS = {
    "LowerTorso": ((0, 0.05, 2.1), (0, 0.1, 2.7), None),
    "UpperTorso": ((0, 0.1, 2.75), (0, 0.12, 4.2), "LowerTorso"),
    "Head": ((0, 0.06, 4.28), (0, 0.06, 4.9), "UpperTorso"),
    "Jaw": ((0, 0.08, 4.34), (0, -0.2, 4.12), "Head"),
}
for _side, _s in (("Left", 1), ("Right", -1)):
    JOINTS.update({
        _side + "UpperArm": ((_s * 0.92, 0.02, 3.75), (_s * 0.98, 0.0, 2.94), "UpperTorso"),
        _side + "LowerArm": ((_s * 0.98, 0.0, 2.94), (_s * 1.0, -0.01, 2.32), _side + "UpperArm"),
        _side + "Hand": ((_s * 1.0, -0.01, 2.32), (_s * 1.01, -0.02, 1.88), _side + "LowerArm"),
        _side + "UpperLeg": ((_s * 0.28, 0.0, 2.0), (_s * 0.38, 0.0, 1.05), "LowerTorso"),
        _side + "LowerLeg": ((_s * 0.38, 0.0, 1.05), (_s * 0.38, 0.02, 0.15), _side + "UpperLeg"),
        _side + "Foot": ((_s * 0.38, 0.02, 0.15), (_s * 0.38, -0.35, 0.05), _side + "LowerLeg"),
    })

# Which bone each mesh rides. Every bone is rigid, so each mesh is weighted 100% to one bone.
RIDES = {
    "Skull": "Head", "SocketsDark": "Head", "EyeGlow": "Head", "Teeth": "Head",
    "Jaw": "Jaw", "JawTeeth": "Jaw",
    "RibCage": "UpperTorso", "BackboneUpper": "UpperTorso", "Scarf": "UpperTorso",
    "BackboneLower": "LowerTorso", "Hips": "LowerTorso",
}
for _side in ("Left", "Right"):
    for _n in ("UpperArm", "LowerArm", "Hand", "UpperLeg", "LowerLeg", "Foot"):
        RIDES[_side + _n] = _side + _n


def rig(coll):
    old = bpy.data.objects.get("SkeletonRig")
    if old:
        bpy.data.objects.remove(old, do_unlink=True)
    arm = bpy.data.armatures.new("SkeletonRig")
    ob = bpy.data.objects.new("SkeletonRig", arm)
    coll.objects.link(ob)
    with bpy.context.temp_override(active_object=ob, object=ob, selected_objects=[ob]):
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.mode_set(mode="EDIT")
        eb = {}
        for name, (h, t, _) in JOINTS.items():
            b = arm.edit_bones.new(name)
            b.head, b.tail = Vector(h), Vector(t)
            eb[name] = b
        for name, (_, _, parent) in JOINTS.items():
            if parent:
                eb[name].parent = eb[parent]
        bpy.ops.object.mode_set(mode="OBJECT")
    for mesh_name, bone in RIDES.items():
        m = bpy.data.objects.get(mesh_name)
        if not m:
            continue
        m.vertex_groups.clear()
        vg = m.vertex_groups.new(name=bone)
        vg.add(range(len(m.data.vertices)), 1.0, "REPLACE")
        for mod in [x for x in m.modifiers if x.type == "ARMATURE"]:
            m.modifiers.remove(mod)
        m.modifiers.new("Rig", "ARMATURE").object = ob
        m.parent = ob
    return ob


# ------------------------------------------------------------------ build
def build():
    old = bpy.data.collections.get(COLL)
    if old:
        for o in list(old.objects):
            bpy.data.objects.remove(o, do_unlink=True)
        bpy.data.collections.remove(old)
    coll = bpy.data.collections.new(COLL)
    bpy.context.scene.collection.children.link(coll)

    ivory = material("Bone_Ivory", IVORY, rough=0.42)
    ink = material("Ink_Night", INK, rough=0.9)
    glow = material("Round_Glow", ROUND, emit=6.0)
    scarf_m = material("Round_Scarf", ROUND, rough=0.85)

    skull = make("Skull", build_skull, ivory, coll)
    mould(skull, 0.009, smooth=10)
    cut(skull, make("_cut", skull_cutters, ink, coll))
    decimate(skull, 8000)
    make("SocketsDark", lambda bm: [ell(bm, C(s * 3.2, -5.0, -0.4), Cr(1.85, 1.4, 1.65)) for s in (-1, 1)]
         + [ell(bm, C(0, -5.8, -2.8), Cr(1.0, 1.2, 1.4))], ink, coll)
    make("EyeGlow", lambda bm: [ball(bm, C(s * 3.2, -6.2, -0.5), 0.55 * K, seg=16) for s in (-1, 1)], glow, coll)
    make("Teeth", lambda bm: teeth(bm, -7.0, 1.1, -1, 3.0), ivory, coll)
    jaw = make("Jaw", build_jaw, ivory, coll)
    mould(jaw, 0.007, smooth=5, tris=3000)
    make("JawTeeth", lambda bm: teeth(bm, -9.0, 1.0, 1, 2.8), ivory, coll)

    decimate(make("BackboneUpper", lambda bm: build_spine(bm, 2.75, 4.4), ivory, coll), 6000)
    decimate(make("BackboneLower", lambda bm: build_spine(bm, 2.0, 2.75), ivory, coll), 3000)
    mould(make("RibCage", build_ribcage, ivory, coll), 0.0085, smooth=4, tris=12000)
    mould(make("Hips", build_hips, ivory, coll), 0.01, smooth=6, tris=4000)
    for side, s in (("L", -1), ("R", 1)):
        build_limbs(side, s, ivory, coll)
    mould(make("Scarf", build_scarf, scarf_m, coll), 0.012, smooth=6, tris=2000)
    for ob in coll.objects:
        fatten(ob, BONE_FAT.get(ob.name, 0.012))
    return coll


def setup_look():
    sc = bpy.context.scene
    for eng in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT"):
        try:
            sc.render.engine = eng
            break
        except TypeError:
            pass
    sc.render.use_freestyle = True
    sc.render.line_thickness_mode = "ABSOLUTE"
    sc.render.line_thickness = 1.0
    for ls in bpy.context.view_layer.freestyle_settings.linesets:
        ls.linestyle.color = srgb(INK)[:3]
        ls.select_by_visibility = True
        ls.select_silhouette = True
        ls.select_border = False
        ls.select_crease = False
    w = sc.world or bpy.data.worlds.new("World")
    sc.world = w
    try:
        w.use_nodes = True
    except Exception:
        pass
    bg = next((n for n in w.node_tree.nodes if n.type == "BACKGROUND"), None)
    if bg:
        bg.inputs["Color"].default_value = srgb("#2B2647")
        bg.inputs["Strength"].default_value = 1.0
    for name, kind, loc, r, col, power in (
        ("Key_Warm", "AREA", (2.5, -4.5, 6.5), (55, 0, 30), "#FFD9A0", 900),
        ("Rim_Moon", "AREA", (-3.5, 3.5, 6.0), (-50, 0, -140), "#9FB8FF", 700),
        ("Fill", "AREA", (-4, -3, 3), (75, 0, -50), "#FFFFFF", 450),
        ("Back", "AREA", (0, 5, 4), (-60, 0, 180), "#FFD9A0", 350),
    ):
        L = bpy.data.objects.get(name)
        if not L:
            L = bpy.data.objects.new(name, bpy.data.lights.new(name, kind))
            sc.collection.objects.link(L)
        L.location = loc
        L.rotation_euler = [math.radians(a) for a in r]
        L.data.color = srgb(col)[:3]
        L.data.energy = power
        L.data.size = 4
    old = bpy.data.objects.get("Light")
    if old:
        old.hide_render = True
        old.hide_viewport = True


# Ink outline: an inverted hull per bone (flipped, inflated copy in black).
# Roblox draws MeshParts single-sided, so only the hull's far side shows,
# as a thin rim behind each bone. Each hull exports as <Bone>_Outline and is
# welded to its bone in Studio at the same centre.
#
# Widths are set for play distance: the camera sits ~13 studs back and the character is
# scaled 1.6x, so one Blender unit is ~57 px on a 644 px-tall view. A line under ~1.2 px
# breaks into dots (the first pass, 0.012, was 0.7 px). Teeth are too small to outline.
OUTLINE_SKIP = {"EyeGlow", "SocketsDark", "Teeth", "JawTeeth"}
OUTLINE_THICK = {"RibCage": 0.018, "BackboneUpper": 0.018, "BackboneLower": 0.018,
                 "LeftHand": 0.014, "RightHand": 0.014, "LeftFoot": 0.018, "RightFoot": 0.018}

# Bones grow with the outline so ivory still outweighs black. Ribs sit 0.1 apart and fingers
# ~0.045 apart, so those grow less. The skull is big enough to keep as built.
BONE_FAT = {"Skull": 0.0, "Teeth": 0.0, "JawTeeth": 0.0, "EyeGlow": 0.0, "SocketsDark": 0.0,
            "Scarf": 0.0, "Jaw": 0.004, "RibCage": 0.008, "BackboneUpper": 0.008,
            "BackboneLower": 0.008, "Hips": 0.01, "LeftHand": 0.006, "RightHand": 0.006,
            "LeftFoot": 0.008, "RightFoot": 0.008}


def fatten(ob, d):
    """Thicken a moulded bone by pushing every vertex d along its normal."""
    if d <= 0:
        return
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bm.normal_update()
    for v in bm.verts:
        v.co += v.normal * d
    bm.to_mesh(ob.data)
    bm.free()


def build_outlines(rig_name="SkeletonRig", default=0.024):
    col = bpy.data.collections.get("Outlines") or bpy.data.collections.new("Outlines")
    if col.name not in bpy.context.scene.collection.children:
        bpy.context.scene.collection.children.link(col)
    for o in list(col.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    ink = material("OutlineInk", "#000000", rough=1.0)
    ink.use_backface_culling = True
    for src in [o for o in bpy.data.objects if o.type == "MESH" and o.parent
                and o.parent.name == rig_name and o.name not in OUTLINE_SKIP]:
        bm = bmesh.new()
        bm.from_mesh(src.data)
        bm.transform(src.matrix_world)
        bmesh.ops.triangulate(bm, faces=bm.faces)
        me = bpy.data.meshes.new(src.name + "_Outline")
        bm.to_mesh(me)
        bm.free()
        ob = bpy.data.objects.new(src.name + "_Outline", me)
        col.objects.link(ob)
        if len(me.polygons) > 1500:
            decimate(ob, int(len(me.polygons) * 0.4))
        bm = bmesh.new()
        bm.from_mesh(ob.data)
        bm.normal_update()
        t = OUTLINE_THICK.get(src.name, default)
        for v in bm.verts:
            v.co += v.normal * t
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
        bm.to_mesh(ob.data)
        bm.free()
        ob.data.materials.append(ink)
    return col


rig(build())
setup_look()
build_outlines()
print("built", [(o.name, sum(len(p.vertices) - 2 for p in o.data.polygons)) for o in bpy.data.collections[COLL].objects])
