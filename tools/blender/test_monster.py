"""Builds the style test: one Town baby and its giant parent in the "Gumdrop plush" style.

Run headless (does not touch the open Blender session):
    blender --background --factory-startup --python tools/blender/test_monster.py

Writes art/test/test_monster.blend and art/test/test_monster.png, and prints the triangle
count of each model. Colours come from docs/ART_DIRECTION.md.
"""

import math
import os

import bpy
from mathutils import Matrix, Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "art", "test")
os.makedirs(OUT, exist_ok=True)


def srgb(h):
    h = h.lstrip("#")
    c = [int(h[i : i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple((x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4) for x in c) + (1,)


def material(name, hexcol, rough=0.8):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = srgb(hexcol)
    b.inputs["Roughness"].default_value = rough
    return m


bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene

M = {
    "Body": material("Body", "#7FE0C4"),
    "Belly": material("Belly", "#FFF4E0"),
    "Blush": material("Blush", "#FF9EC4"),
    "Eye": material("Eye", "#3B2A4A", 0.3),
    "Shine": material("Shine", "#FFF4E0", 0.3),
    "Accent": material("Accent", "#2BB3A3"),
    "Horn": material("Horn", "#FFD45C"),
}
INK = material("Ink", "#3B2A4A", 1.0)
INK.use_backface_culling = True


def part(parts, kind, loc, scale, mat, seg=12, ring=8, rot=(0, 0, 0)):
    if kind == "sphere":
        bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=ring, location=loc, rotation=rot)
    else:
        bpy.ops.mesh.primitive_cone_add(vertices=seg, radius1=1, depth=2, location=loc, rotation=rot)
    o = bpy.context.object
    o.scale = scale
    o.data.materials.append(mat)
    parts.append(o)


def build(name, horns, body=1.0):
    parts = []
    face = []  # eyes, blush, belly: no outline, so overlaps do not draw ink lines
    part(parts, "sphere", (0, 0, 0.55 + 0.5 * (1 - body)), (0.55 * body, 0.5 * body, 0.5 * body), M["Body"], 16, 10)
    part(face, "sphere", (0, -0.33 * body, 0.5 + 0.5 * (1 - body)), (0.36 * body, 0.2 * body, 0.34 * body), M["Belly"], 20, 10)
    part(parts, "sphere", (0, -0.05, 1.25), (0.62, 0.55, 0.52), M["Body"], 16, 10)
    for s in (-1, 1):
        part(parts, "sphere", (0.28 * s * body, -0.05, 0.13 + 0.85 * (1 - body)), (0.17, 0.2, 0.14), M["Body"], 8, 5)
        part(parts, "sphere", (0.42 * s, 0.0, 1.72), (0.15, 0.1, 0.3), M["Accent"], 8, 5, (0, math.radians(-25 * s), 0))
        part(face, "sphere", (0.22 * s, -0.53, 1.18), (0.11, 0.05, 0.14), M["Eye"], 8, 6)
        part(face, "sphere", (0.19 * s, -0.575, 1.25), (0.035, 0.02, 0.04), M["Shine"], 6, 4)
        part(face, "sphere", (0.4 * s, -0.43, 1.02), (0.09, 0.03, 0.05), M["Blush"], 8, 4)
        if horns:
            part(parts, "cone", (0.2 * s, -0.05, 1.86), (0.09, 0.09, 0.18), M["Horn"], 8, 0, (math.radians(-12), math.radians(14 * s), 0))
    part(parts, "sphere", (0, 0.5, 0.45), (0.14, 0.14, 0.14), M["Accent"], 8, 5)

    def join(objs, objname):
        bpy.ops.object.select_all(action="DESELECT")
        for ob in objs:
            ob.select_set(True)
        bpy.context.view_layer.objects.active = objs[0]
        bpy.ops.object.join()
        ob = bpy.context.object
        ob.name = objname
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        bpy.ops.object.shade_smooth()
        return ob

    o = join(parts, name)
    f = join(face, name + "_Face")
    # Feet on the ground at the origin.
    drop = Matrix.Translation(Vector((0, 0, -min(v.co.z for v in o.data.vertices))))
    o.data.transform(drop)
    f.data.transform(drop)
    f.parent = o
    tris = sum(len(p.vertices) - 2 for m in (o, f) for p in m.data.polygons)
    # Preview-only ink outline (inverted hull) on the shell only. Not counted; in Roblox the
    # outline is a Highlight, which traces the silhouette.
    o.data.materials.append(INK)
    sol = o.modifiers.new("InkOutline", "SOLIDIFY")
    sol.thickness = -0.03
    sol.use_flip_normals = True
    sol.material_offset = len(o.data.materials) - 1
    return o, tris


baby, baby_tris = build("Town01_Baby", horns=False, body=0.75)
parent, parent_tris = build("Town01_Parent", horns=True)
baby.location = (-1.1, -0.6, 0)
baby.rotation_euler = (0, 0, math.radians(-15))
parent.location = (1.6, 1.0, 0)
parent.scale = (2.4, 2.4, 2.4)
parent.rotation_euler = (0, 0, math.radians(12))

bpy.ops.mesh.primitive_plane_add(size=60)
bpy.context.object.data.materials.append(material("Grass", "#9BDB7A", 1.0))

world = bpy.data.worlds.new("Sky")
scene.world = world
world.use_nodes = True
bg = world.node_tree.nodes["Background"]
bg.inputs[0].default_value = srgb("#FFD9B0")
bg.inputs[1].default_value = 1.6

bpy.ops.object.light_add(type="SUN", rotation=(math.radians(50), 0, math.radians(-35)))
sun = bpy.context.object.data
sun.energy = 2.2
sun.color = srgb("#FFE3A3")[:3]

bpy.ops.object.camera_add(location=(0.5, -14, 4.2), rotation=(math.radians(80), 0, 0))
scene.camera = bpy.context.object
scene.camera.data.lens = 38

engines = [i.identifier for i in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items]
scene.render.engine = next((e for e in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE") if e in engines), engines[0])
scene.render.resolution_x = 1280
scene.render.resolution_y = 720
scene.view_settings.view_transform = "Standard"
scene.render.filepath = os.path.join(OUT, "test_monster.png")
bpy.ops.render.render(write_still=True)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "test_monster.blend"))
print(f"RESULT baby_tris={baby_tris} parent_tris={parent_tris}")
