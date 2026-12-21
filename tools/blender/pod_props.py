# Pod props (D78 modelling pass): cartoon mail chute, six googly-eyed letters,
# red mailbox, one-legged pedestal table. Headless:
#   blender -b -P tools/blender/pod_props.py -- <out_dir>
# Writes one FBX per prop plus preview.png. 1 Blender unit = 1 stud.
import bpy, sys, math, os
from mathutils import Vector

OUT = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else "."
bpy.ops.wm.read_factory_settings(use_empty=True)
S = bpy.context.scene

def mat(name, hexc, rough=0.55):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    h = hexc.lstrip("#")
    c = [int(h[i:i+2], 16) / 255 for i in (0, 2, 4)]
    b.inputs["Base Color"].default_value = (*[x ** 2.2 for x in c], 1)
    b.inputs["Roughness"].default_value = rough
    return m

def finish(o, m, bevel=0.0, seg=3, smooth=True):
    o.data.materials.append(m)
    if bevel:
        mod = o.modifiers.new("b", "BEVEL"); mod.width = bevel; mod.segments = seg
        mod.limit_method = "ANGLE"
    if smooth:
        bpy.context.view_layer.objects.active = o
        o.select_set(True)
        try: bpy.ops.object.shade_auto_smooth()
        except Exception: bpy.ops.object.shade_smooth()
        o.select_set(False)
    return o

def box(name, size, loc, m, bevel=0.0, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(location=loc, rotation=rot)
    o = bpy.context.object; o.name = name; o.scale = Vector(size) / 2
    bpy.ops.object.transform_apply(scale=True)
    return finish(o, m, bevel)

def cyl(name, r, d, loc, m, rot=(0, 0, 0), v=40, bevel=0.0, r2=None):
    if r2 is None:
        bpy.ops.mesh.primitive_cylinder_add(radius=r, depth=d, location=loc, rotation=rot, vertices=v)
    else:
        bpy.ops.mesh.primitive_cone_add(radius1=r, radius2=r2, depth=d, location=loc, rotation=rot, vertices=v)
    o = bpy.context.object; o.name = name
    return finish(o, m, bevel)

def ball(name, r, loc, m, scale=(1, 1, 1)):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=r, location=loc, segments=32, ring_count=16)
    o = bpy.context.object; o.name = name; o.scale = scale
    bpy.ops.object.transform_apply(scale=True)
    return finish(o, m)

def torus(name, R, r, loc, m, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_torus_add(major_radius=R, minor_radius=r, location=loc, rotation=rot,
                                     major_segments=40, minor_segments=12)
    o = bpy.context.object; o.name = name
    return finish(o, m)

def group(name, objs, at):
    for o in objs:
        o.location += Vector(at)
    root = bpy.data.objects.new(name, None); S.collection.objects.link(root)
    root.location = at
    for o in objs:
        o.parent = root; o.matrix_parent_inverse = root.matrix_world.inverted()
    return root

INK = mat("Ink", "#2B1E2E", 0.4)
WHITE = mat("EyeWhite", "#F7FBFF", 0.25)
IRIS_B = mat("IrisBlue", "#2E7BD6", 0.3)
IRIS_G = mat("IrisGreen", "#2F9C5A", 0.3)
TONGUE = mat("Tongue", "#E2343C", 0.35)
TEETH = mat("Teeth", "#FFFFFF", 0.3)
BRASS = mat("Brass", "#E2A93B", 0.35)

# ---------- letters (reference 1): puffy envelope, big eyes peeking over the top
def letter(name, paper, flap_hex, iris, mouth, brows=False):
    P, F = mat(name + "Paper", paper), mat(name + "Flap", flap_hex)
    parts = [box(name + "Body", (2.6, 0.4, 1.6), (0, 0, 0.8), P, bevel=0.16)]
    # the flap is drawn like the reference: ink lines, a V from the top corners, two from the bottom
    def line(a, c):
        a, c = Vector(a), Vector(c); d = c - a
        ang = math.atan2(d.z, d.x)
        parts.append(box(name + "Line", (d.length, 0.05, 0.06), (a + c) / 2, INK, 0.02, rot=(0, -ang, 0)))
    y = -0.215
    line((-1.15, y, 1.45), (0, y, 0.65)); line((0, y, 0.65), (1.15, y, 1.45))
    line((-1.15, y, 0.15), (-0.35, y, 0.85)); line((1.15, y, 0.15), (0.35, y, 0.85))
    parts.append(box(name + "Fold", (2.2, 0.02, 0.75), (0, -0.205, 1.12), F, 0.02))
    for sx in (-0.55, 0.55):  # big googly eyes perched on the top edge, as tall as the envelope
        parts.append(ball(name + "Eye", 0.68, (sx, -0.1, 1.75), WHITE, (1, 0.75, 1.1)))
        parts.append(torus(name + "Rim", 0.66, 0.05, (sx, -0.2, 1.75), INK, (math.pi / 2 - 0.2, 0, 0)))
        parts.append(ball(name + "Iris", 0.22, (sx * 0.8, -0.6, 1.68), iris, (1, 0.45, 1)))
        parts.append(ball(name + "Pupil", 0.12, (sx * 0.8, -0.68, 1.68), INK, (1, 0.45, 1)))
        parts.append(ball(name + "Shine", 0.06, (sx * 0.8 + 0.08, -0.73, 1.77), WHITE))
        if brows:
            parts.append(box(name + "Brow", (0.8, 0.14, 0.16), (sx, -0.45, 2.42), INK, 0.05,
                             rot=(0, 0.4 if sx < 0 else -0.4, 0)))
    if mouth == "smile":
        parts.append(ball(name + "Mouth", 0.45, (0, -0.25, 0.55), TONGUE, (1.5, 0.3, 0.5)))
    elif mouth == "tongue":
        parts.append(ball(name + "Tongue", 0.3, (-1.1, -0.35, 1.15), TONGUE, (1.4, 0.4, 0.8)))
    elif mouth == "grin":
        parts.append(ball(name + "Mouth", 0.5, (0, -0.25, 0.55), INK, (1.8, 0.3, 0.55)))
        for i in range(-3, 4):
            parts.append(box(name + "Tooth", (0.2, 0.06, 0.26), (i * 0.22, -0.4, 0.62), TEETH, 0.03))
    return parts

LETTERS = [
    ("LetterCream", "#F5DDB0", "#EBCB94", IRIS_B, "none", False),
    ("LetterGrey", "#E3E6EA", "#CDD2D8", IRIS_B, "tongue", False),
    ("LetterGreen", "#CFEAB8", "#B5DC97", IRIS_G, "none", False),
    ("LetterPeach", "#F8E2BE", "#EFCF9E", IRIS_B, "none", False),
    ("LetterWhite", "#FBFBFB", "#E7E7E7", IRIS_B, "smile", False),
    ("LetterPink", "#F9D3C6", "#F0BBAA", IRIS_G, "grin", True),
]
roots = []
for i, spec in enumerate(LETTERS):
    roots.append(group(spec[0], letter(*spec), (-14 + (i % 3) * 3.0, 0, (1 - i // 3) * 3.2)))

# ---------- mail chute (reference 2): tall leaning orange box, slot window, hatch, padlock, pipe
ORANGE, ORANGE_D = mat("ChuteOrange", "#E2622C"), mat("ChuteShade", "#B8481E")
ch = []
bpy.ops.mesh.primitive_cube_add(location=(0, 0, 3.5))
b = bpy.context.object; b.name = "ChuteBody"; b.scale = (1.5, 1.3, 3.5)
bpy.ops.object.transform_apply(scale=True)
tp = b.modifiers.new("t", "SIMPLE_DEFORM"); tp.deform_method = "TAPER"; tp.factor = -0.12
tp.deform_axis = "Z"
ch.append(finish(b, ORANGE, bevel=0.35, seg=5))
ch.append(box("ChuteCap", (3.3, 2.9, 0.4), (0, 0, 7.15), ORANGE_D, 0.18))
ch.append(box("SlotFrame", (2.0, 0.25, 1.5), (0, -1.32, 5.5), ORANGE_D, 0.12))
ch.append(box("Slot", (1.6, 0.2, 1.1), (0, -1.38, 5.5), INK, 0.08))
ch.append(box("SlotLip", (2.1, 0.5, 0.22), (0, -1.5, 4.7), ORANGE_D, 0.08))
ch.append(box("Ledge", (3.3, 0.7, 0.25), (0, -1.45, 3.4), ORANGE_D, 0.1))
ch.append(box("Hatch", (2.3, 0.15, 2.0), (0, -1.33, 2.0), ORANGE_D, 0.1))
ch.append(box("HatchKnob", (0.4, 0.15, 0.4), (0, -1.45, 2.1), INK, 0.05))
ch.append(torus("LockShackle", 0.2, 0.05, (1.0, -1.5, 1.85), INK, (math.pi / 2, 0, 0)))
ch.append(box("LockBody", (0.45, 0.2, 0.42), (1.0, -1.55, 1.6), BRASS, 0.08))
# a pipe rising out of the cap and curving back: orders drop in from above
bpy.ops.curve.primitive_bezier_curve_add(location=(0, 0, 0))
cv = bpy.context.object; cv.name = "ChutePipe"
p = cv.data.splines[0].bezier_points
p[0].co, p[0].handle_left, p[0].handle_right = (0, 0.3, 7.2), (0, 0.3, 6.5), (0, 0.3, 9.5)
p[1].co, p[1].handle_left, p[1].handle_right = (0, 3.0, 11), (0, 1.0, 11), (0, 5, 11)
cv.data.bevel_depth = 0.75; cv.data.bevel_resolution = 6; cv.data.use_fill_caps = True
bpy.ops.object.convert(target="MESH"); cv = bpy.context.object
ch.append(finish(cv, ORANGE))
ch.append(torus("PipeBand", 0.8, 0.12, (0, 0.3, 7.6), ORANGE_D))
roots.append(group("MailChute", ch, (5, 0, 0)))

# ---------- red mailbox: rounded-top box on a post, little flag
RED, RED_D, POST, FLAG = mat("BoxRed", "#D8323A"), mat("BoxRedShade", "#A82230"), mat("Post", "#7A5236"), mat("Flag", "#FFC83D")
mb = []
mb.append(box("Post", (0.45, 0.45, 3.2), (0, 0, 1.6), POST, 0.08))
mb.append(box("Body", (1.5, 2.6, 1.0), (0, 0, 3.7), RED, 0.1))
mb.append(cyl("Roof", 0.75, 2.6, (0, 0, 4.2), RED, rot=(math.pi / 2, 0, 0), bevel=0.06))
mb.append(cyl("Door", 0.8, 0.15, (0, -1.33, 3.95), RED_D, rot=(math.pi / 2, 0, 0)))
mb.append(box("DoorFoot", (1.6, 0.15, 0.6), (0, -1.33, 3.5), RED_D, 0.05))
mb.append(box("Handle", (0.35, 0.18, 0.15), (0, -1.45, 4.5), INK, 0.04))
mb.append(box("FlagArm", (0.12, 0.12, 1.4), (0.82, 0.4, 4.3), FLAG, 0.04))
mb.append(box("Flag", (0.1, 0.7, 0.45), (0.82, 0.7, 4.85), FLAG, 0.04))
roots.append(group("Mailbox", mb, (10, 0, 0)))

# ---------- pedestal table: chunky retro tulip table, Monsters-Inc office colours
TOP, EDGE, STEM = mat("TableTop", "#5FC4C0", 0.4), mat("TableEdge", "#3B8F8C", 0.4), mat("TableStem", "#F2E6CF", 0.45)
tb = []
tb.append(cyl("Top", 3.0, 0.3, (0, 0, 3.6), TOP, v=64, bevel=0.1))
tb.append(torus("Rim", 3.0, 0.22, (0, 0, 3.45), EDGE))
tb.append(cyl("Collar", 0.8, 0.35, (0, 0, 3.25), EDGE, v=48, r2=0.45, bevel=0.06))
tb.append(cyl("Stem", 0.32, 2.6, (0, 0, 1.8), STEM, v=48, r2=0.42))
tb.append(torus("StemRing", 0.42, 0.1, (0, 0, 1.3), EDGE))
tb.append(cyl("Foot", 1.9, 0.5, (0, 0, 0.3), STEM, v=64, r2=0.55, bevel=0.12))
tb.append(cyl("FootPad", 1.95, 0.12, (0, 0, 0.06), EDGE, v=64, bevel=0.04))
roots.append(group("PedestalTable", tb, (-2, 0, 0)))

# ---------- export each prop
for r in roots:
    bpy.ops.object.select_all(action="DESELECT")
    r.select_set(True)
    for c in r.children: c.select_set(True)
    keep = r.location.copy(); r.location = (0, 0, 0)
    bpy.ops.export_scene.fbx(filepath=os.path.join(OUT, r.name + ".fbx"), use_selection=True,
                             apply_scale_options="FBX_SCALE_ALL", object_types={"EMPTY", "MESH"},
                             mesh_smooth_type="FACE", use_mesh_modifiers=True, axis_forward="-Z", axis_up="Y")
    r.location = keep

# ---------- preview render
world = bpy.data.worlds.new("W"); S.world = world; world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value = (0.85, 0.88, 0.95, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 1.0
sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN")); S.collection.objects.link(sun)
sun.data.energy = 3; sun.rotation_euler = (0.8, 0.2, -0.6)
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam")); S.collection.objects.link(cam)
cam.location = (-2, -40, 5.5); cam.rotation_euler = (math.radians(89), 0, 0); cam.data.lens = 25
S.camera = cam
for e in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE"):
    try: S.render.engine = e; break
    except TypeError: pass
S.render.resolution_x, S.render.resolution_y = 1600, 900
S.render.filepath = os.path.join(OUT, "preview.png")
bpy.ops.render.render(write_still=True)
print("DONE", OUT)
