"""blender -b art/skullduggery/museum.blend -P tools/blender/render_map.py
Headless: every modelled room and corridor at its place in the museum, seen straight down,
flat-lit, roofs and overhead things left out: the minimap's picture (the user, 2026-11-25: "take
one snapshot of the minimap"). Framed on the rooms' plan box times FULL_PAD (controllers/Minimap's
full map), north (-Z in the game) at the top. Writes MuseumMap.png to the Roblox Assets folder."""
import math
import os
import sys
import traceback

import bpy

SCR = os.path.dirname(os.path.abspath(__file__))
OUT = r"C:\Users\rowan\Desktop\Roblox Assets\Skullduggery\Museum\MuseumMap.png"
log = open(os.path.join(os.environ.get("TEMP", SCR), "render_map.log"), "w", encoding="utf-8")


def say(*a):
    log.write(" ".join(str(x) for x in a) + "\n")
    log.flush()


S = 0.5
ORIGIN_X, ORIGIN_Z = -170.0, 2700.0
FULL_PAD = 1.06
# plan boxes (MuseumLayout.Rooms) and corridor anchors
BOXES = {
    "DinoHall": (210, 40, 240, 140), "Egypt": (40, 50, 170, 110), "Space": (450, 50, 190, 120),
    "Cafe": (40, 230, 272, 100), "Storeroom": (356, 230, 94, 90), "OceanHall": (480, 170, 160, 200),
    "Baths": (40, 330, 190, 120), "Foyer": (230, 380, 210, 80), "Viking": (440, 370, 200, 100),
}
ANCHORS = {"LongGallery": (360, 280), "TombTunnel": (120, 195)}
# overhead: never on the map
SKIP = ("_Anchor", "_Ceiling", "_Vault", "_Roof", "_LampGlow", "_Glass", "_Hanging", "_Whale", "_Orrery")

try:
    g = {"__name__": "museum_rooms"}
    exec(open(os.path.join(SCR, "museum_rooms.py"), encoding="utf-8").read(), g)
    names = list(BOXES) + list(ANCHORS)
    keep = []
    for name in names:
        objs = g["build"](name)
        if name in BOXES:
            b = BOXES[name]
            cx, cz = ORIGIN_X + (b[0] + b[2] / 2) * S, ORIGIN_Z + (b[1] + b[3] / 2) * S
        else:
            a = ANCHORS[name]
            cx, cz = ORIGIN_X + a[0] * S, ORIGIN_Z + a[1] * S
        for o in objs:
            if o.name.endswith(SKIP):
                o.hide_render = True
                continue
            o.location = (cx, -cz, 0)  # room (x, y) -> world (cx + x, cz - y) -> map (wx, -wz)
            o.hide_render = False
            keep.append(o)
        say("placed", name, cx, cz, len(objs))
    names_kept = {o.name for o in keep}
    for o in bpy.data.objects:
        if o.type in ("MESH", "LIGHT") and o.name not in names_kept:
            o.hide_render = True
    for coll in bpy.data.collections:
        coll.hide_render = False
    for lc in bpy.context.view_layer.layer_collection.children:
        lc.exclude = False
        lc.hide_viewport = False
    # the frame: the rooms' plan box, padded like the full map
    xs0 = min(b[0] for b in BOXES.values()) * S
    zs0 = min(b[1] for b in BOXES.values()) * S
    xs1 = max(b[0] + b[2] for b in BOXES.values()) * S
    zs1 = max(b[1] + b[3] for b in BOXES.values()) * S
    cx, cz = ORIGIN_X + (xs0 + xs1) / 2, ORIGIN_Z + (zs0 + zs1) / 2
    span_x, span_z = (xs1 - xs0) * FULL_PAD, (zs1 - zs0) * FULL_PAD
    say("frame", xs0, zs0, xs1, zs1, "span", span_x, span_z)
    scene = bpy.context.scene
    cam = bpy.data.objects.get("MapCam") or bpy.data.objects.new("MapCam", bpy.data.cameras.new("MapCam"))
    if cam.name not in scene.collection.objects:
        scene.collection.objects.link(cam)
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = max(span_x, span_z)
    cam.data.clip_start = 1
    cam.data.clip_end = 400
    cam.location = (cx, -cz, 200)
    cam.rotation_euler = (0, 0, 0)  # straight down, +Y (north in the game) at the top
    scene.camera = cam
    try:
        scene.render.engine = "BLENDER_WORKBENCH"
    except TypeError as e:
        say("engine", e)
    sh = scene.display.shading
    sh.light = "FLAT"
    sh.color_type = "TEXTURE"
    sh.show_shadows = False
    sh.show_cavity = False
    sh.show_object_outline = False
    scene.render.film_transparent = True
    try:
        scene.view_settings.view_transform = "Standard"
    except TypeError:
        pass
    W = 1024
    scene.render.resolution_x = W
    scene.render.resolution_y = int(round(W * span_z / span_x))
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.filepath = OUT
    bpy.ops.render.render(write_still=True)
    say("RENDERED", OUT, scene.render.resolution_x, scene.render.resolution_y)
except Exception:
    say("ERROR", traceback.format_exc())
log.close()
