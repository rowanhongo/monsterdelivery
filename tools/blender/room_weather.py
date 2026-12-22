"""Build one museum room, weather it (weathering.py), render it as the game shows it, export it.

  blender -b --factory-startup -P tools/blender/room_weather.py -- Egypt [before|after|export]

before: the room as it is now, flat (no weathering), from the in-game photo's camera.
after:  weathered, same camera, plus a second view.
export: weathered, written to Desktop/Roblox Assets/Skullduggery/to import/Weathered rooms/<Room>.fbx
Renders go to docs/skeleton/visual-review/weather/<Room>_<view>_<before|after>.png
"""
import os
import sys

import bpy

HERE = r"C:\Users\rowan\Desktop\Github\monster-delivery\tools\blender"
OUT = r"C:\Users\rowan\Desktop\Github\monster-delivery\docs\skeleton\visual-review\weather"
IMPORT = r"C:\Users\rowan\Desktop\Roblox Assets\Skullduggery\to import\Weathered rooms"

g = {"__name__": "museum_rooms"}
exec(open(os.path.join(HERE, "museum_rooms.py"), encoding="utf-8").read(), g)
exec(open(os.path.join(HERE, "weathering.py"), encoding="utf-8").read(), g)

# in-game photo cameras, in the room's Blender frame (centre at the origin, +Y = north = game -Z):
# corner views from 4 studs in, eye 9 up, looking at the far corner 4 up (as in the Play photos)
VIEWS = {
    "Egypt": {
        "corner1": ((-38.5, 23.5, 9.0), (38.5, -23.5, 4.0)),
        "corner3": ((38.5, -23.5, 9.0), (-38.5, 23.5, 4.0)),
        "wall": ((-8.0, -10.5, 8.0), (12.0, -24.5, 6.0)),
    },
}

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["Egypt", "after"]
room, mode = argv[0], (argv[1] if len(argv) > 1 else "after")
g["fresh_scene"]()
objs = g["build"](room)
os.makedirs(OUT, exist_ok=True)
if mode != "before":
    g["weather"](objs)
if mode in ("before", "after", "export"):  # export renders the "after" views too
    for view, (loc, tgt) in VIEWS.get(room, {}).items():
        label = "before" if mode == "before" else "after"
        path = os.path.join(OUT, "%s_%s_%s.png" % (room, view, label))
        g["flat_preview"](objs, label == "after", path, loc, tgt)
        print("RENDERED", path)
if mode == "export":
    g["restore_palette"](objs)
    os.makedirs(IMPORT, exist_ok=True)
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
    print("EXPORTED", path, "max tris", max(tris.values()), sorted(tris.items(), key=lambda kv: -kv[1])[:6])
