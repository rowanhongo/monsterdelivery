"""Weather and export several museum rooms in one Blender run (see room_weather.py for one).

  blender -b --factory-startup -P tools/blender/rooms_weather_batch.py -- Baths Viking ...

Each room: build, weather, one corner render (docs/skeleton/visual-review/weather/<Room>_batch.png),
export to Desktop/Roblox Assets/Skullduggery/to import/Weathered rooms/<Room>.fbx.
The Foyer is left out: its mirror (FoyerMirror) is a reflected copy and would no longer match.
"""
import os
import sys
import time

import bpy

HERE = r"C:\\Users\\rowan\\Desktop\\Github\\monster-delivery\\tools\\blender"
OUT = r"C:\\Users\\rowan\\Desktop\\Github\\monster-delivery\\docs\\skeleton\\visual-review\\weather"
IMPORT = r"C:\\Users\\rowan\\Desktop\\Roblox Assets\\Skullduggery\\to import\\Weathered rooms"

g = {"__name__": "museum_rooms"}
exec(open(os.path.join(HERE, "museum_rooms.py"), encoding="utf-8").read(), g)
exec(open(os.path.join(HERE, "weathering.py"), encoding="utf-8").read(), g)
SCALE = g["SCALE"]

rooms = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
os.makedirs(OUT, exist_ok=True)
os.makedirs(IMPORT, exist_ok=True)
for room in rooms:
    t0 = time.time()
    g["fresh_scene"]()
    spec = g["ROOMS"][room][0]
    objs = g["build"](room)
    g["weather"](objs)
    W, D = spec["box"][2] * SCALE / 2, spec["box"][3] * SCALE / 2
    for k, (loc, tgt) in enumerate((((-W + 4, D - 4, 9.0), (W - 4, -D + 4, 4.0)), ((W - 4, -D + 4, 9.0), (-W + 4, D - 4, 4.0)))):
        g["flat_preview"](objs, True, os.path.join(OUT, "%s_batch%d.png" % (room, k + 1)), loc, tgt)
    g["restore_palette"](objs)
    meshes = [o for o in bpy.data.collections[room].objects if o.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for o in meshes:
        o.hide_set(False)
        o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    path = os.path.join(IMPORT, room + ".fbx")
    bpy.ops.export_scene.fbx(filepath=path, use_selection=True, object_types={"MESH"},
                             apply_unit_scale=True, global_scale=0.01, axis_forward="-Z", axis_up="Y",
                             mesh_smooth_type="FACE", bake_space_transform=True, path_mode="COPY",
                             embed_textures=True, colors_type="SRGB", prioritize_active_color=True)
    tris = {o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in meshes}
    print("EXPORTED", room, "objects", len(meshes), "max tris", max(tris.values()), "s", round(time.time() - t0), flush=True)
