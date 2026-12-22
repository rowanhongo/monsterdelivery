"""Weather the yacht and export it (yacht.py builds it).

  blender -b --factory-startup -P tools/blender/yacht_weather.py

Renders one view per room (docs/skeleton/visual-review/weather/Yacht_<Room>.png), exports
Desktop/Roblox Assets/Skullduggery/to import/Weathered rooms/Yacht.fbx.
"""
import os
import sys

import bpy

HERE = r"C:\\Users\\rowan\\Desktop\\Github\\monster-delivery\\tools\\blender"
OUT = r"C:\\Users\\rowan\\Desktop\\Github\\monster-delivery\\docs\\skeleton\\visual-review\\weather"
IMPORT = r"C:\\Users\\rowan\\Desktop\\Roblox Assets\\Skullduggery\\to import\\Weathered rooms"

sys.argv = [a for a in sys.argv if a != "--"] + ["--", "none"]
g = {"__name__": "yacht"}
exec(open(os.path.join(HERE, "yacht.py"), encoding="utf-8").read(), g)
exec(open(os.path.join(HERE, "weathering.py"), encoding="utf-8").read(), g)
g["main"]("none")  # builds the ship (no previews, no export)
coll = bpy.data.collections["Yacht"]
objs = [o for o in coll.objects if o.type == "MESH"]
g["weather"](objs, floor_z=0.0, seed=7.0)
shown = [o for o in objs if o.data.materials and o.data.materials[0].name == "YachtPalette"]  # not the paintings
for room, shots in g["SHOTS"].items():
    if room == "Overview":
        continue
    (lx, ly, lz), (tx, ty, tz), _ = shots[0]  # plan coords: Blender y is minus plan y (yacht.camera)
    g["flat_preview"](shown, True, os.path.join(OUT, "Yacht_%s.png" % room), (lx, -ly, lz), (tx, -ty, tz),
                      palette="YachtPalette")
# the paintings keep their own material; only the palette meshes go back to the palette
pal = bpy.data.materials["YachtPalette"]
for o in shown:
    o.data.materials.clear()
    o.data.materials.append(pal)
bpy.ops.object.select_all(action="DESELECT")
for o in objs:
    o.hide_set(False)
    o.select_set(True)
bpy.context.view_layer.objects.active = objs[0]
os.makedirs(IMPORT, exist_ok=True)
path = os.path.join(IMPORT, "Yacht.fbx")
bpy.ops.export_scene.fbx(filepath=path, use_selection=True, object_types={"MESH"},
                         apply_unit_scale=True, global_scale=0.01, axis_forward="-Z", axis_up="Y",
                         mesh_smooth_type="FACE", bake_space_transform=True, path_mode="COPY",
                         embed_textures=True, colors_type="SRGB", prioritize_active_color=True)
tris = {o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in objs}
print("EXPORTED Yacht objects", len(objs), "max tris", max(tris.values()), flush=True)
