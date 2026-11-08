"""Export the Cloud Post HQ shell for Roblox: one FBX, one mesh per colour.

Run after hq_kit.py:
  blender --background art/hq/hq_shell.blend --python tools/blender/hq_export.py
  -> art/hq/hq_shell.fbx

Every placed piece is merged into one mesh per (colour, transparency). That keeps the import to
about 15 MeshParts (15 uploads). Each mesh is named HQ_<hex>_<alpha> so Studio can set the Color
and Transparency from the name (the importer drops plain material colours).
Roblox caps one mesh at 20,000 triangles; a bigger colour group is split in two.
"""

import os

import bpy

ROOT = r"C:\Users\rowan\Desktop\Github\monster-delivery"
LIMIT = 20000

shell = bpy.data.collections["HQ_Shell"]
out = bpy.data.collections.new("HQ_Export")
bpy.context.scene.collection.children.link(out)

groups = {}
for c in shell.children:
    for o in c.objects:
        if o.type != "MESH":
            continue
        m = o.material_slots[0].material
        groups.setdefault(m.name, []).append(o)


def tris(o):
    return sum(len(p.vertices) - 2 for p in o.data.polygons)


merged = []
for key, objs in sorted(groups.items()):
    chunks, cur, n = [], [], 0
    for o in objs:
        t = tris(o)
        if cur and n + t > LIMIT:
            chunks.append(cur)
            cur, n = [], 0
        cur.append(o)
        n += t
    chunks.append(cur)
    for k, chunk in enumerate(chunks):
        bpy.ops.object.select_all(action="DESELECT")
        copies = []
        for o in chunk:
            d = o.copy()
            d.data = o.data.copy()
            out.objects.link(d)
            d.material_slots[0].link = "DATA"
            d.data.materials[0] = o.material_slots[0].material
            copies.append(d)
        for d in copies:
            d.select_set(True)
        bpy.context.view_layer.objects.active = copies[0]
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
        bpy.ops.object.join()
        j = bpy.context.view_layer.objects.active
        j.name = key + (f"_{k}" if len(chunks) > 1 else "")
        j.data.name = j.name
        merged.append(j)

for c in bpy.data.collections:
    if c.name != "HQ_Export":
        c.hide_render = True
bpy.ops.object.select_all(action="DESELECT")
for j in merged:
    j.select_set(True)
path = os.path.join(ROOT, "art", "hq", "hq_shell.fbx")
bpy.ops.export_scene.fbx(filepath=path, use_selection=True, apply_unit_scale=True, global_scale=0.01, object_types={"MESH"}, mesh_smooth_type="FACE")
for j in merged:
    print("RESULT", j.name, tris(j))
print("RESULT meshes", len(merged), "tris", sum(tris(j) for j in merged))
