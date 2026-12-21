# Pod props, pass 2: the Baby Workshop bench and the souvenir cloud stand. Headless:
#   blender -b -P tools/blender/workshop_props.py -- <out_dir>
# Writes WorkshopBench.fbx, CloudStand.fbx and preview.png. 1 Blender unit = 1 stud.
# Front faces -Y. Colours are Palette hexes only.
import bpy, sys, math, os
from mathutils import Vector

OUT = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else "."
bpy.ops.wm.read_factory_settings(use_empty=True)
S = bpy.context.scene

def mat(name, hexc, rough=0.55):
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    h = hexc.lstrip("#"); c = [int(h[i:i+2], 16) / 255 for i in (0, 2, 4)]
    b.inputs["Base Color"].default_value = (*[x ** 2.2 for x in c], 1)
    b.inputs["Roughness"].default_value = rough
    return m

def finish(o, m, bevel=0.0, seg=3):
    o.data.materials.append(m)
    if bevel:
        mod = o.modifiers.new("b", "BEVEL"); mod.width = bevel; mod.segments = seg
        mod.limit_method = "ANGLE"
    bpy.context.view_layer.objects.active = o; o.select_set(True)
    try: bpy.ops.object.shade_auto_smooth()
    except Exception: bpy.ops.object.shade_smooth()
    o.select_set(False)
    return o

def box(name, size, loc, m, bevel=0.0, rot=(0, 0, 0), seg=3):
    bpy.ops.mesh.primitive_cube_add(location=loc, rotation=rot)
    o = bpy.context.object; o.name = name; o.scale = Vector(size) / 2
    bpy.ops.object.transform_apply(scale=True)
    return finish(o, m, bevel, seg)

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
                                     major_segments=48, minor_segments=12)
    o = bpy.context.object; o.name = name
    return finish(o, m)

def join(name, objs):
    # many tiny same-material bits become one MeshPart
    for o in objs:
        for md in list(o.modifiers):
            bpy.context.view_layer.objects.active = o; bpy.ops.object.modifier_apply(modifier=md.name)
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]; bpy.ops.object.join()
    o = bpy.context.object; o.name = name
    return o

def group(name, objs, at):
    for o in objs: o.location += Vector(at)
    root = bpy.data.objects.new(name, None); S.collection.objects.link(root); root.location = at
    for o in objs:
        o.parent = root; o.matrix_parent_inverse = root.matrix_world.inverted()
    return root

INK = mat("InkPlum", "#3B2A4A", 0.4)
CREAM = mat("CreamPaper", "#FFF4E0", 0.5)
SHADE = mat("PaperShade", "#F3DFC1", 0.55)
KRAFT = mat("ParcelKraft", "#E8B67A", 0.5)
WALNUT = mat("Walnut", "#A8693F", 0.45)
TEAL = mat("PostboxTeal", "#2BB3A3", 0.35)
TEAL_D = mat("TealPressed", "#1F8C80", 0.35)
BUTTER = mat("Butter", "#FFD45C", 0.3)
PINK = mat("Mythic", "#FF6FA8", 0.45)
RED = mat("StampRed", "#E8505B", 0.4)
SKY = mat("Cosmic", "#3FE0E8", 0.2)
GOLD = mat("Golden", "#F2C14E", 0.25)
roots = []

# ---------- Baby Workshop bench: a chunky retro craft counter (footprint 10.4 x 4.4, top at 3.5)
wb = []
# cabinet: walnut body with rounded corners on a dark plinth, slightly wider at the top
bpy.ops.mesh.primitive_cube_add(location=(0, 0.1, 1.85))
b = bpy.context.object; b.name = "Cabinet"; b.scale = (4.9, 1.95, 1.35)
bpy.ops.object.transform_apply(scale=True)
tp = b.modifiers.new("t", "SIMPLE_DEFORM"); tp.deform_method = "TAPER"; tp.factor = 0.06; tp.deform_axis = "Z"
wb.append(finish(b, WALNUT, bevel=0.4, seg=5))
wb.append(box("Plinth", (9.4, 3.6, 0.5), (0, 0.15, 0.25), INK, 0.15))
# three drawers with butter knobs, the middle one wider; inked seams round each
for name, x, w in (("DrawerL", -3.25, 2.7), ("DrawerM", 0, 3.3), ("DrawerR", 3.25, 2.7)):
    wb.append(box(name, (w, 0.3, 2.0), (x, -1.9, 1.85), KRAFT, 0.18, seg=4))
    wb.append(box(name + "Seam", (w + 0.2, 0.2, 2.2), (x, -1.8, 1.85), INK, 0.2, seg=4))
    wb.append(ball(name + "Knob", 0.28, (x, -2.15, 2.15), BUTTER, (1, 0.7, 1)))
    wb.append(box(name + "Label", (w * 0.45, 0.06, 0.4), (x, -2.07, 1.45), CREAM, 0.05))
# top: thick cream slab with a rolled teal edge, overhanging all round
wb.append(box("Bench", (10.4, 4.4, 0.35), (0, 0, 3.35), CREAM, 0.15, seg=4))
wb.append(box("TopEdge", (10.6, 4.6, 0.22), (0, 0, 3.12), TEAL, 0.11, seg=4))
# back hutch: two rounded posts, a pegboard and an arched sign crown
for sx in (-4.7, 4.7):
    wb.append(box("Post", (0.6, 0.6, 5.2), (sx, 1.85, 6.05), WALNUT, 0.25, seg=4))
    wb.append(ball("PostCap", 0.45, (sx, 1.85, 8.75), BUTTER))
wb.append(box("Pegboard", (8.8, 0.25, 3.4), (0, 1.95, 5.3), SHADE, 0.08))
holes = []
for i in range(11):
    for j in range(4):
        holes.append(cyl("h", 0.09, 0.08, (-3.75 + i * 0.75, 1.8, 4.05 + j * 0.8), INK, rot=(math.pi / 2, 0, 0), v=10))
wb.append(join("PegHoles", holes))
wb.append(box("Shelf", (9.0, 0.9, 0.22), (0, 1.6, 7.15), WALNUT, 0.08))
# the crown: a teal arch with a butter rim; the code puts "BABY WORKSHOP" on the SignFace
bpy.ops.mesh.primitive_cylinder_add(radius=4.8, depth=0.4, vertices=64, location=(0, 1.9, 8.6), rotation=(math.pi / 2, 0, 0))
arch = bpy.context.object; arch.name = "SignArch"
bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="DESELECT"); bpy.ops.object.mode_set(mode="OBJECT")
import bmesh
bm = bmesh.new(); bm.from_mesh(arch.data)
bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, 0), plane_no=(0, 1, 0), clear_inner=True)
bmesh.ops.contextual_create(bm, geom=[e for e in bm.edges if e.is_boundary])
for v in bm.verts: v.co.y *= 0.42
bm.to_mesh(arch.data); bm.free()
wb.append(finish(arch, TEAL, bevel=0.1))
wb.append(box("SignRim", (9.6, 0.5, 0.3), (0, 1.9, 8.65), BUTTER, 0.12))
wb.append(box("SignFace", (7.0, 0.1, 1.2), (0, 1.66, 9.05), CREAM, 0.05))
# craft bits on the top: gooseneck lamp, button jar, yarn ball, a stack of nappies, ruler
lx = -3.8
wb.append(cyl("LampBase", 0.65, 0.25, (lx, 1.2, 3.65), TEAL_D, v=32, bevel=0.06))
bpy.ops.curve.primitive_bezier_curve_add(location=(0, 0, 0))
cv = bpy.context.object; cv.name = "LampNeck"; p = cv.data.splines[0].bezier_points
p[0].co, p[0].handle_left, p[0].handle_right = (lx, 1.2, 3.7), (lx, 1.2, 3.0), (lx, 1.2, 5.6)
p[1].co, p[1].handle_left, p[1].handle_right = (lx + 1.6, 0.2, 5.9), (lx + 0.6, 0.6, 6.3), (lx + 2.2, 0, 5.6)
cv.data.bevel_depth = 0.09; cv.data.bevel_resolution = 4
bpy.ops.object.convert(target="MESH"); wb.append(finish(bpy.context.object, INK))
wb.append(cyl("LampShade", 0.8, 0.9, (lx + 1.75, 0.15, 5.55), BUTTER, rot=(0.5, 0, -0.3), v=32, r2=0.3, bevel=0.05))
wb.append(ball("LampBulb", 0.3, (lx + 1.85, 0.05, 5.2), CREAM))
wb.append(cyl("JarGlass", 0.5, 1.1, (1.9, 0.9, 4.05), SKY, v=32, bevel=0.08))
wb.append(cyl("JarLid", 0.55, 0.22, (1.9, 0.9, 4.68), RED, v=32, bevel=0.06))
for i, (dx, dz, m) in enumerate(((-0.2, -0.2, BUTTER), (0.2, 0.05, PINK), (0, 0.3, TEAL), (0.15, -0.35, RED))):
    wb.append(cyl("Button", 0.2, 0.08, (1.9 + dx, 0.48, 4.05 + dz), m, rot=(math.pi / 2, 0, 0), v=16))
wb.append(ball("Yarn", 0.55, (3.4, 0.6, 4.05), PINK))
wb.append(torus("YarnWrap", 0.5, 0.05, (3.4, 0.6, 4.05), RED, (0.6, 0.3, 0)))
bpy.ops.curve.primitive_bezier_curve_add(location=(0, 0, 0))
cv = bpy.context.object; cv.name = "YarnTail"; p = cv.data.splines[0].bezier_points
p[0].co, p[0].handle_left, p[0].handle_right = (3.2, 0.1, 3.6), (3.4, 0.3, 3.8), (3.0, -0.3, 3.55)
p[1].co, p[1].handle_left, p[1].handle_right = (2.3, -1.6, 3.54), (2.9, -1.2, 3.54), (1.8, -2.0, 3.54)
cv.data.bevel_depth = 0.04; bpy.ops.object.convert(target="MESH"); wb.append(finish(bpy.context.object, PINK))
for i, m in enumerate((CREAM, PINK, CREAM)):
    wb.append(box("Nappy", (1.3, 1.0, 0.28), (-1.3, 0.7, 3.67 + i * 0.3), m, 0.12, rot=(0, 0, 0.12 * (i - 1))))
wb.append(box("Ruler", (2.6, 0.45, 0.06), (0.4, -1.3, 3.56), BUTTER, 0.02, rot=(0, 0, 0.2)))
# jars and spools on the shelf
for i, (x, m) in enumerate(((-3.0, TEAL), (-2.2, RED), (2.4, BUTTER), (3.2, PINK))):
    wb.append(cyl("Spool", 0.3, 0.7, (x, 1.6, 7.6), m, v=24))
    wb.append(cyl("SpoolEnd", 0.38, 0.1, (x, 1.6, 7.98), WALNUT, v=24))
roots.append(group("WorkshopBench", wb, (-5, 0, 0)))

# ---------- souvenir cloud stand: one blobby metaball cloud, flat cream top with a gold rim
# middle about 4 above the deck, top face at 5.3 (as the greybox)
mb = bpy.data.metaballs.new("CloudMB"); mb.resolution = 0.18; mb.threshold = 0.6
co = bpy.data.objects.new("CloudBlob", mb); S.collection.objects.link(co)
def blob(x, y, z, r, sx=1, sy=1, sz=1):
    e = mb.elements.new(); e.co = (x, y, z); e.radius = r
    e.type = "ELLIPSOID"; e.size_x, e.size_y, e.size_z = r * sx, r * sy, r * sz
blob(0, 0, 4.1, 1.6, 1.15, 1.15, 0.7)
for i in range(7):
    a = i / 7 * math.tau + 0.3
    r = 2.2 + (i % 2) * 0.35
    blob(math.cos(a) * r, math.sin(a) * r, 3.9 + (i % 3) * 0.2, 1.2 + (i % 2) * 0.25, 1, 1, 1)
    blob(math.cos(a + 0.45) * 1.5, math.sin(a + 0.45) * 1.5, 4.6, 1.0)
for i in range(4):  # little puffs dripping under it
    a = i / 4 * math.tau + 0.8
    blob(math.cos(a) * 1.3, math.sin(a) * 1.3, 3.0, 0.75)
blob(0, 0, 2.7, 0.9)
bpy.context.view_layer.objects.active = co; co.select_set(True)
bpy.ops.object.convert(target="MESH"); cloud = bpy.context.object; cloud.name = "Cloud"
# flatten the crown so the plate sits on it
for v in cloud.data.vertices:
    if v.co.z > 5.0: v.co.z = 5.0 + (v.co.z - 5.0) * 0.25
dec = cloud.modifiers.new("d", "DECIMATE"); dec.ratio = 0.5
bpy.ops.object.modifier_apply(modifier="d")
cs = [finish(cloud, CREAM)]
cs.append(cyl("Top", 2.0, 0.3, (0, 0, 5.2), SHADE, v=64, bevel=0.1))
cs.append(torus("TopRim", 2.0, 0.12, (0, 0, 5.25), GOLD))
cs.append(cyl("TopStar", 0.35, 0.06, (0, -1.95, 5.15), BUTTER, rot=(math.pi / 2, 0, 0), v=5))
roots.append(group("CloudStand", cs, (6.5, 0, 0)))

for r in roots:
    tris = sum(len(c.data.polygons) for c in r.children if c.type == "MESH")
    print("PROP", r.name, len(r.children), "parts", tris, "faces")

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
world.node_tree.nodes["Background"].inputs[0].default_value = (0.72, 0.8, 0.95, 1)
sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN")); S.collection.objects.link(sun)
sun.data.energy = 3; sun.rotation_euler = (0.8, 0.2, -0.6)
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam")); S.collection.objects.link(cam)
cam.location = (0.5, -26, 9.5); cam.rotation_euler = (math.radians(80), 0, 0); cam.data.lens = 28
S.camera = cam
for e in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE"):
    try: S.render.engine = e; break
    except TypeError: pass
S.view_settings.view_transform = "Standard"
S.render.resolution_x, S.render.resolution_y = 1600, 900
S.render.filepath = os.path.join(OUT, "preview.png")
bpy.ops.render.render(write_still=True)
print("DONE", OUT)
