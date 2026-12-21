# Vehicle display pad (pod back-left corner): one round pedestal like the user's car-select
# reference. Headless:
#   blender -b -P tools/blender/vehicle_pad.py -- <out_dir> [export]
# Writes preview.png, and VehiclePad.fbx only with "export". 1 Blender unit = 1 stud.
# The glow ring and the force field are NOT modelled: the game adds them as Neon and
# ForceField parts, which only Roblox can draw. The preview fakes them with emission.
import bpy, sys, math, os, bmesh
from mathutils import Vector

OUT = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else "."
EXPORT = "export" in sys.argv
bpy.ops.wm.read_factory_settings(use_empty=True)
S = bpy.context.scene

def mat(name, hexc, rough=0.4, emit=0.0):
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    h = hexc.lstrip("#"); c = [(int(h[i:i+2], 16) / 255) ** 2.2 for i in (0, 2, 4)]
    b.inputs["Base Color"].default_value = (*c, 1)
    b.inputs["Roughness"].default_value = rough
    if emit:
        b.inputs["Emission Color"].default_value = (*c, 1); b.inputs["Emission Strength"].default_value = emit
    return m

def lathe(name, prof, m, seg=96):
    # prof: (radius, z) bottom to top, spun round Z, smooth-shaded
    me = bpy.data.meshes.new(name); bm = bmesh.new(); rings = []
    for r, z in prof:
        rings.append([bm.verts.new((math.cos(i / seg * math.tau) * r, math.sin(i / seg * math.tau) * r, z)) for i in range(seg)])
    for k in range(len(rings) - 1):
        for i in range(seg):
            j = (i + 1) % seg
            bm.faces.new((rings[k][i], rings[k][j], rings[k + 1][j], rings[k + 1][i]))
    bm.faces.new(list(reversed(rings[0]))); bm.faces.new(rings[-1])
    bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(name, me); S.collection.objects.link(o)
    o.data.materials.append(m)
    for p in o.data.polygons: p.use_smooth = True
    return o

def arc(r0, z0, r1, z1, n=6):
    # a rounded edge: a quarter circle from (r0, z0) to (r1, z1)
    return [(r0 + (r1 - r0) * math.sin(t), z0 + (z1 - z0) * (1 - math.cos(t)))
            for t in (i / n * math.pi / 2 for i in range(1, n + 1))]

SIDE = mat("PadSide", "#F3DFC1", 0.45)   # PaperShade
TOP = mat("PadTop", "#FFF4E0", 0.35)     # CreamPaper
FOOT = mat("PadFoot", "#3B2A4A", 0.5)    # InkPlum

# one pedestal, 10 across, top at 2.6: a tucked-in dark foot, a pale drum with a soft
# rounded top edge, and a cream top set a hair proud
R = 5.0
foot = lathe("Foot", [(R - 0.9, 0.0), (R - 0.7, 0.0), *arc(R - 0.7, 0.0, R - 0.5, 0.2, 3), (R - 0.5, 0.45), (0.01, 0.45)], FOOT)
side = [(R - 0.5, 0.45), (R - 0.05, 0.6), (R, 0.75), (R, 2.2), *arc(R, 2.2, R - 0.35, 2.55, 5)]
drum = lathe("Drum", side + [(0.01, 2.55)], SIDE)
top = lathe("Top", [(R - 0.45, 2.54), *arc(R - 0.45, 2.54, R - 0.55, 2.6, 3), (0.01, 2.6)], TOP)
parts = [foot, drum, top]
root = bpy.data.objects.new("VehiclePad", None); S.collection.objects.link(root)
for o in parts: o.parent = root
print("PROP", len(parts), sum(len(o.data.polygons) for o in parts))

if EXPORT:
    bpy.ops.object.select_all(action="DESELECT")
    root.select_set(True)
    for o in parts: o.select_set(True)
    bpy.ops.export_scene.fbx(filepath=os.path.join(OUT, "VehiclePad.fbx"), use_selection=True,
                             apply_scale_options="FBX_SCALE_ALL", object_types={"EMPTY", "MESH"},
                             mesh_smooth_type="FACE", axis_forward="-Z", axis_up="Y")

# ---- preview only: the glow ring round the drum and the force field, as the game will add them
GLOW = mat("Glow", "#2BB3A3", 0.3, emit=6)   # PostboxTeal
lathe("PreviewRing", [(R + 0.02, 0.5), (R + 0.22, 0.55), (R + 0.22, 0.75), (R + 0.02, 0.8)], GLOW)
ff = bpy.data.materials.new("Field"); ff.use_nodes = True
nt = ff.node_tree; nt.nodes.clear()
out = nt.nodes.new("ShaderNodeOutputMaterial"); mix = nt.nodes.new("ShaderNodeMixShader")
tr = nt.nodes.new("ShaderNodeBsdfTransparent"); em = nt.nodes.new("ShaderNodeEmission")
em.inputs[0].default_value = (0.05, 0.6, 0.5, 1); em.inputs[1].default_value = 1.5
mix.inputs[0].default_value = 0.15
nt.links.new(tr.outputs[0], mix.inputs[1]); nt.links.new(em.outputs[0], mix.inputs[2]); nt.links.new(mix.outputs[0], out.inputs[0])
lathe("PreviewField", [(R - 0.6, 2.6), (R - 0.6, 8.6), (R - 0.61, 8.6)], ff)
bpy.ops.mesh.primitive_cube_add(location=(0, 0, 5.2)); car = bpy.context.object
car.scale = (0.9, 2.2, 0.5); car.data.materials.append(mat("StandIn", "#E8505B"))

world = bpy.data.worlds.new("W"); S.world = world; world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value = (0.2, 0.3, 0.33, 1)
sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN")); S.collection.objects.link(sun)
sun.data.energy = 3; sun.rotation_euler = (0.8, 0.2, -0.6)
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam")); S.collection.objects.link(cam)
S.camera = cam; cam.data.lens = 40
for e in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE"):
    try: S.render.engine = e; break
    except TypeError: pass
S.view_settings.view_transform = "Standard"
S.render.resolution_x, S.render.resolution_y = 1200, 800
cam.location = (-12, -18, 11)
cam.rotation_euler = (Vector((0, 0, 3.5)) - cam.location).to_track_quat("-Z", "Y").to_euler()
S.render.filepath = os.path.join(OUT, "preview.png"); bpy.ops.render.render(write_still=True)
print("DONE", OUT)
