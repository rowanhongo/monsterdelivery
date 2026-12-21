"""Skullduggery: boxy upper-arm bones (2026-11-26).

Roblox's moderation removed both rounded upper-arm meshes (a ball head, a long shaft and a pair of
round knobs at the elbow) as Sexual Content. The user: "make one that's square or something, not
round shaped... we can be careful about such shapes moving forward". These are built from blocks,
with a flat elbow block (no pair of round knobs) and crisp edges (no voxel moulding or smoothing,
which would round them off again).

Run headless (no .blend needed):
  blender -b --factory-startup -P tools/blender/boxy_upper_arm.py

Writes Desktop/Roblox Assets/Skullduggery/UpperArmsBoxy.fbx (LeftUpperArm, RightUpperArm and their
_Outline hulls) and a preview PNG beside it. Each mesh is centred on its own box, the bone along
Blender Z (Roblox Y), the same proportions as the old bones' boxes (0.393 x 1.522 x 0.290 studs in
Studio), so in Studio they are swapped in with MeshPart:ApplyMesh and the old Size kept.
"""

import math
import os

import bmesh
import bpy
from mathutils import Matrix, Vector

OUT_DIR = os.path.join(os.path.expanduser("~"), "Desktop", "Roblox Assets", "Skullduggery")
FBX = os.path.join(OUT_DIR, "UpperArmsBoxy.fbx")
PREVIEW = os.path.join(OUT_DIR, "UpperArmsBoxy_preview.png")

# the old bone's box in Studio, studs (x across, y along the bone, z front to back)
STUDIO = Vector((0.393, 1.522, 0.290))
OUTLINE = 0.024 * 1.6  # the outline hull's push, studs (skull_skeleton.py's default, at 1.6x)


def srgb(h):
    h = h.lstrip("#")
    return [((int(h[i : i + 2], 16) / 255) ** 2.2) for i in (0, 2, 4)] + [1.0]


def material(name, hexcol):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Base Color"].default_value = srgb(hexcol)
    bsdf.inputs["Roughness"].default_value = 0.6
    return m


def block(bm, centre, size, bevel=0.012, tilt=0.0):
    """A box with lightly bevelled edges, turned `tilt` radians about the front-back axis."""
    m = Matrix.Translation(centre) @ Matrix.Rotation(tilt, 4, "Y") @ Matrix.Diagonal((*size, 1.0))
    res = bmesh.ops.create_cube(bm, size=1.0, matrix=m)
    vs = res["verts"]
    es = list({e for v in vs for e in v.link_edges})
    bmesh.ops.bevel(bm, geom=vs + es, offset=bevel, segments=1, affect="EDGES", profile=0.5)


def build_arm(bm, s):
    """Studs, centred later. s = +1 left, -1 right: the bone leans out a little toward the elbow."""
    lean = s * 0.06  # the elbow sits this much further out than the shoulder
    tilt = math.atan2(lean, 1.3)
    # the shoulder end: a squared head, wider than deep
    block(bm, Vector((0.0, 0.0, 0.66)), (0.30, 0.24, 0.22), bevel=0.03)
    # the shaft: one square length from the head to the elbow (two lengths showed a kink)
    block(bm, Vector((lean * 0.5, 0.0, 0.05)), (0.15, 0.14, 1.26), tilt=tilt)
    # the elbow: ONE flat, wide block (never a pair of knobs), a step under it
    block(bm, Vector((lean, 0.0, -0.58)), (0.36, 0.22, 0.16), bevel=0.025)
    block(bm, Vector((lean, 0.0, -0.69)), (0.24, 0.17, 0.08), bevel=0.015)


def make(name, s, mat):
    bm = bmesh.new()
    build_arm(bm, s)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    ob.data.materials.append(mat)
    bpy.context.scene.collection.objects.link(ob)
    # centre on its own box, then fit the old bone's box exactly
    lo = Vector((min(v.co[i] for v in me.vertices) for i in range(3)))
    hi = Vector((max(v.co[i] for v in me.vertices) for i in range(3)))
    mid, ext = (lo + hi) / 2, hi - lo
    want = Vector((STUDIO.x, STUDIO.z, STUDIO.y))  # Blender x, y (front-back), z (along)
    scale = Vector((want.x / ext.x, want.y / ext.y, want.z / ext.z))
    for v in me.vertices:
        v.co = Vector(((v.co.x - mid.x) * scale.x, (v.co.y - mid.y) * scale.y, (v.co.z - mid.z) * scale.z))
    for p in me.polygons:
        p.use_smooth = False  # crisp, flat faces
    return ob


def outline(src, ink):
    """The ink hull: every block pushed out along its face normals, faces flipped (as skull_skeleton.py)."""
    me = src.data.copy()
    me.name = src.name + "Outline"
    ob = bpy.data.objects.new(src.name + "Outline", me)
    bpy.context.scene.collection.objects.link(ob)
    bm = bmesh.new()
    bm.from_mesh(me)
    bm.normal_update()
    for v in bm.verts:
        v.co += v.normal * OUTLINE
    bmesh.ops.reverse_faces(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    ob.data.materials.clear()
    ob.data.materials.append(ink)
    return ob


def preview(objs):
    scene = bpy.context.scene
    for i, ob in enumerate(objs):
        ob.location.x = (i - (len(objs) - 1) / 2) * 0.8
        ob.location.y = 0.0 if "Outline" not in ob.name else 0.02
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    scene.collection.objects.link(cam)
    cam.location = (0.0, -4.2, 0.4)
    cam.rotation_euler = (math.radians(88), 0, 0)
    cam.data.lens = 50
    scene.camera = cam
    sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
    sun.data.energy = 4
    sun.rotation_euler = (math.radians(50), math.radians(20), math.radians(30))
    scene.collection.objects.link(sun)
    world = bpy.data.worlds.new("W")
    world.use_nodes = True
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (0.25, 0.25, 0.28, 1)
    scene.world = world
    try:
        scene.render.engine = "BLENDER_EEVEE_NEXT"
    except TypeError:
        scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x, scene.render.resolution_y = 900, 700
    scene.render.filepath = PREVIEW
    bpy.ops.render.render(write_still=True)
    for ob in objs:
        ob.location.x = 0.0


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    os.makedirs(OUT_DIR, exist_ok=True)
    ivory = material("BoneIvory", "#E9E1CF")
    ink = material("OutlineInk", "#000000")
    arms = [make("LeftUpperArm", 1, ivory), make("RightUpperArm", -1, ivory)]
    hulls = [outline(a, ink) for a in arms]
    preview([arms[0], hulls[0], arms[1]])
    bpy.ops.object.select_all(action="DESELECT")
    for ob in arms + hulls:
        ob.select_set(True)
    bpy.ops.export_scene.fbx(
        filepath=FBX,
        use_selection=True,
        object_types={"MESH"},
        axis_forward="-Z",
        axis_up="Y",
        apply_scale_options="FBX_SCALE_ALL",
        bake_space_transform=True,
        mesh_smooth_type="FACE",
        add_leaf_bones=False,
    )
    print("WROTE", FBX, [(o.name, len(o.data.polygons)) for o in arms + hulls])


main()
