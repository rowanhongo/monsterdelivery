"""Weathering for the modelled rooms (2026-12-22): corner shading, grime and colour variation
baked into each mesh's VERTEX COLOURS. Roblox multiplies a MeshPart's texture by the vertex
colours an FBX brings in, so the shared palette texture stays crisp and no image is uploaded.

Why: the rooms looked flat and "AI" (docs/skeleton/visual-review/REVIEW.md): one flat swatch per
face, every block identical, nothing darker where a wall meets the floor.

What each corner of each face gets (all multiplied, never above 1):
- AO: Cycles bakes ambient occlusion over `AO_DIST` studs, so joints, corners, the foot of a
  wall and the underside of a cornice darken. `AO_STRENGTH` of it is kept.
- Grime: a warm darkening that fades up from the floor over about `GRIME_RISE` studs.
- Variation: every separate piece (a block, a tile, a plank) takes its own shade, a little
  lighter or darker, a little warmer or cooler, so no two neighbours match.
- Mottling: big single pieces (a long band, a floor slab) get a slow noise so they are not one
  flat colour from end to end.
Big faces are cut into a grid first (`densify`) so there are vertices to carry the shading.

Use: exec this file (museum_rooms.py does), then weather(objs) after a room is built.
"""
import math

import bmesh
import bpy
from mathutils import Vector, noise

WEATHER_SKIP = ("Glow", "Glass", "Anchor", "Water", "Moon", "Paintings")  # glowing or see-through: left white
# small decor on the walls casts no shade on them: a glyph near one corner of a block darkened
# the whole block in a smear (a block face only has its four corners to carry the shading)
NO_CAST = ("Glyph", "Lamps", "Ropes", "Decor")
# never cut into a grid: thin decor (long rods would explode) and the mortar behind the blocks
NO_DENSIFY = ("Glyph", "Frieze", "Ropes", "Lamps", "Mortar")
MAX_TRIS = 19500  # Roblox takes up to 20,000 triangles a MeshPart
AO_DIST = 4.0
AO_STRENGTH = 0.72
AO_FLOOR = 0.34  # the darkest a corner gets
# faces pointing up (floors, treads, tops) get no height grime and lighter AO: at full strength
# the whole Egypt floor went muddy and the stair treads nearly black under the game's night light
# (each tread's four corners average its dark back edge across the whole tread)
UP_AO_STRENGTH = 0.38
UP_AO_FLOOR = 0.62
# a big face never goes wholly dark: its brightest corner is lifted to LIFT_TO (the rest scale with
# it, so the gradient stays). The Great Stair's risers sit in a corner top and bottom, so all four
# corners were dark and the risers rendered pure black in game. Small faces (block joints) and the
# mortar keep their full darkness, so the joints still read.
LIFT_TO = 0.78
BURIED = 0.2  # a baked AO below this is a corner hidden under other geometry (see shade)
FLAT_SPAN = 6.0  # studs: a face wider than this was not cut into the grid (see shade)
LIFT_AREA = 1.0
GRIME = 0.2  # how much darker the foot of a wall is
GRIME_RISE = 1.6
GRIME_TINT = (1.0, 0.9, 0.76)  # grime is brown, not grey
VARY = 0.12  # piece to piece, in brightness
MOTTLE = 0.1
MOTTLE_AREA = 12.0  # pieces bigger than this (square studs) get mottled
CELL = 2.4  # densify: the grid big faces are cut into
LONG = 3.2  # densify: faces longer than this along an axis get cut
Z_CUTS = (0.35, 0.8, 1.4, 2.2, 3.2, 4.5)  # extra cuts near the floor, where the grime changes


def _skip(ob):
    return ob.type != "MESH" or any(s in ob.name for s in WEATHER_SKIP)


def _tris(me):
    return sum(len(p.vertices) - 2 for p in me.polygons)


def densify(ob, floor_z=0.0):
    """Cut faces longer than LONG into a grid of about CELL, finer near the floor; a coarser
    grid if that would take the mesh over MAX_TRIS, none at all if even that would."""
    if any(s in ob.name for s in NO_DENSIFY):
        return
    keep = ob.data.copy()
    for grow in (1.0, 1.6, 2.6, 4.0):
        _cut(ob, floor_z, CELL * grow, LONG * grow, grow == 1.0)
        if _tris(ob.data) <= MAX_TRIS:
            bpy.data.meshes.remove(keep)
            return
        old = ob.data
        ob.data = keep.copy()
        bpy.data.meshes.remove(old)
    old = ob.data
    ob.data = keep
    bpy.data.meshes.remove(old)


def _cut(ob, floor_z, cell, long_, floor_cuts):
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    for axis in range(3):
        lo = min((v.co[axis] for v in bm.verts), default=0.0)
        hi = max((v.co[axis] for v in bm.verts), default=0.0)
        planes = [lo + cell * k for k in range(1, int((hi - lo) / cell) + 1)]
        if axis == 2 and floor_cuts:
            planes = sorted(set(planes + [floor_z + z for z in Z_CUTS]))
        n = Vector((0, 0, 0))
        n[axis] = 1.0
        for p in planes:
            faces = []
            for f in bm.faces:
                a = min(v.co[axis] for v in f.verts)
                b = max(v.co[axis] for v in f.verts)
                if b - a > long_ and a + 0.15 < p < b - 0.15:
                    faces.append(f)
            if not faces:
                continue
            edges = list({e for f in faces for e in f.edges})
            verts = list({v for f in faces for v in f.verts})
            co = Vector((0, 0, 0))
            co[axis] = p
            bmesh.ops.bisect_plane(bm, geom=faces + edges + verts, dist=1e-4, plane_co=co, plane_no=n)
    bm.to_mesh(ob.data)
    bm.free()
    ob.data.update()


def bake_ao(objs, samples=64):
    S = bpy.context.scene
    S.render.engine = "CYCLES"
    S.cycles.device = "CPU"
    S.cycles.samples = samples
    if S.world is None:
        S.world = bpy.data.worlds.new("WeatherWorld")
    S.world.light_settings.distance = AO_DIST
    for ob in objs:
        me = ob.data
        old = me.color_attributes.get("Weather")
        if old:
            me.color_attributes.remove(old)
        ca = me.color_attributes.new("Weather", "BYTE_COLOR", "CORNER")
        me.color_attributes.active_color = ca
    decor = [o for o in objs if any(s in o.name for s in NO_CAST)]
    rest = [o for o in objs if o not in decor]
    # first the room without its decor (so the decor shades nothing), then the decor in the room
    for group, hidden in ((rest, decor), (decor, [])):
        if not group:
            continue
        for ob in objs:
            ob.hide_render = ob in hidden
        bpy.ops.object.select_all(action="DESELECT")
        for ob in group:
            ob.hide_set(False)
            ob.select_set(True)
        bpy.context.view_layer.objects.active = group[0]
        bpy.ops.object.bake(type="AO", target="VERTEX_COLORS")
    for ob in objs:
        ob.hide_render = False


def _islands(bm):
    """Face index -> island id (pieces joined by shared edges), and each island's area."""
    island = [-1] * len(bm.faces)
    areas = []
    bm.faces.ensure_lookup_table()
    for f0 in bm.faces:
        if island[f0.index] >= 0:
            continue
        k = len(areas)
        area = 0.0
        stack = [f0]
        island[f0.index] = k
        while stack:
            f = stack.pop()
            area += f.calc_area()
            for e in f.edges:
                for g in e.link_faces:
                    if island[g.index] < 0:
                        island[g.index] = k
                        stack.append(g)
        areas.append(area)
    counts = [0] * len(areas)
    for k in island:
        counts[k] += 1
    return island, areas, counts


def _rand(k, salt):
    v = math.sin(k * 12.9898 + salt * 78.233) * 43758.5453
    return v - math.floor(v)


def shade(objs, floor_z=0.0, seed=1.0):
    """Turn the baked AO into the final multiplier: AO x grime x variation x mottling."""
    for oi, ob in enumerate(objs):
        me = ob.data
        ca = me.color_attributes["Weather"]
        bm = bmesh.new()
        bm.from_mesh(me)
        island, areas, counts = _islands(bm)
        bm.free()
        M = ob.matrix_world
        R = M.to_3x3()
        for poly in me.polygons:
            up = (R @ poly.normal).normalized().z > 0.7
            k = island[poly.index]
            r = _rand(k + 1, seed + oi * 3.7)
            vary = 1.0 - VARY * r * r  # mostly near full, a few clearly darker
            warm = (_rand(k + 1, seed + oi * 5.1) - 0.5) * 0.06
            big = areas[k] > MOTTLE_AREA
            # a corner buried under an overlapping strip (a course joint laid over a wall, a
            # porthole rim on a hull) bakes black and smears across the face: it takes the mean
            # of the face's open corners instead. A real concave corner bakes about 0.5, not 0.
            raw = [ca.data[li].color[0] for li in poly.loop_indices]
            open_ = [v for v in raw if v >= BURIED]
            if open_ and len(open_) < len(raw):
                fill = sum(open_) / len(open_)
                raw = [v if v >= BURIED else fill for v in raw]
            corners = []
            for ao in raw:
                if up:
                    corners.append(max(UP_AO_FLOOR, 1.0 - UP_AO_STRENGTH * (1.0 - ao)))
                else:
                    corners.append(max(AO_FLOOR, 1.0 - AO_STRENGTH * (1.0 - ao)))
            # a loose block (a box of <= 6 faces, like the Baths' stone courses) is one quad per
            # side: a dark corner shades it in a diagonal smear across the triangles. Each of its
            # faces takes one even shade instead (the mean of its corners).
            # a big face the grid could not cut (the mesh would have gone over the triangle
            # limit: the Baths' block wall, the yacht's hull) is two huge triangles: a dark corner
            # smears across it diagonally. It takes one even shade too.
            pts = [M @ me.vertices[me.loops[li].vertex_index].co for li in poly.loop_indices]
            span = max((a - b).length for a in pts for b in pts)
            if (counts[k] <= 6 and areas[k] < 20.0) or span > FLAT_SPAN:
                mean = sum(corners) / len(corners)
                corners = [mean] * len(corners)
            lift = 1.0
            if poly.area > LIFT_AREA and "Mortar" not in ob.name and max(corners) < LIFT_TO:
                lift = LIFT_TO / max(corners)
            for li, a in zip(poly.loop_indices, corners):
                p = M @ me.vertices[me.loops[li].vertex_index].co
                a = min(1.0, a * lift)
                # no grime on what is below the floor (a ship's hull)
                g = 0.0 if (up or p.z < floor_z - 0.5) else GRIME * math.exp(-max(0.0, p.z - floor_z) / GRIME_RISE)
                f = a * (1.0 - g) * vary
                if big:
                    f *= 1.0 - MOTTLE * (0.5 + 0.5 * noise.noise(p * 0.21 + Vector((seed, oi, 0))))
                tint = [1.0 - (1.0 - t) * min(1.0, g / GRIME * 0.9 + (1.0 - a) * 0.5) for t in GRIME_TINT]
                rgb = (f * tint[0] * (1.0 + warm), f * tint[1], f * tint[2] * (1.0 - warm))
                ca.data[li].color_srgb = (min(1.0, rgb[0]), min(1.0, rgb[1]), min(1.0, rgb[2]), 1.0)


def weather(objs, floor_z=0.0, seed=1.0):
    objs = [o for o in objs if not _skip(o)]
    before = {o.name: _tris(o.data) for o in objs}
    for ob in objs:
        densify(ob, floor_z)
    bake_ao(objs)
    shade(objs, floor_z, seed)
    tris = {o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in objs}
    # a mesh the builder already made too big (DinoHall_Skeletons, 21,128) is left as it was: the
    # importer trims it to 20,000, as it did before; weathering itself must never push one over
    over = {k: v for k, v in tris.items() if v > 20000 and before[k] <= 20000}
    assert not over, ("weathering took these over Roblox's triangle limit", over)
    print("WEATHERED", len(objs), "objects, tris", sum(tris.values()), "over 20k:", over)
    return tris


def flat_preview(objs, use_weather, path, cam_loc, cam_target, res=(1910, 662), fov_y=70.0, light=0.72,
                 palette="MuseumPalette"):
    """Render the room as the game shows it at night: each surface its own colour, evenly lit
    (emission only), with or without the weathering. Same camera rule as the in-game photos."""
    S = bpy.context.scene
    S.render.engine = "CYCLES"
    S.cycles.samples = 24
    S.cycles.use_denoising = False
    S.render.resolution_x, S.render.resolution_y = res
    S.render.resolution_percentage = 100
    try:
        S.view_settings.view_transform = "Standard"
    except TypeError:
        pass
    if S.world is None:
        S.world = bpy.data.worlds.new("WeatherWorld")
    S.world.use_nodes = True
    bg = next(n for n in S.world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value = (0, 0, 0, 1)
    for ob in list(S.objects):
        if ob.type == "LIGHT":
            ob.hide_render = True
    src = bpy.data.materials[palette]
    tex_img = next(n for n in src.node_tree.nodes if n.type == "TEX_IMAGE").image
    name = "PreviewWeather" if use_weather else "PreviewFlat"
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Strength"].default_value = light
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = tex_img
    tex.interpolation = "Closest"
    if use_weather:
        vc = nt.nodes.new("ShaderNodeVertexColor")
        vc.layer_name = "Weather"
        mix = nt.nodes.new("ShaderNodeMix")
        mix.data_type = "RGBA"
        mix.blend_type = "MULTIPLY"
        mix.inputs["Factor"].default_value = 1.0
        nt.links.new(tex.outputs["Color"], mix.inputs[6])
        nt.links.new(vc.outputs["Color"], mix.inputs[7])
        nt.links.new(mix.outputs[2], em.inputs["Color"])
    else:
        nt.links.new(tex.outputs["Color"], em.inputs["Color"])
    nt.links.new(em.outputs["Emission"], out.inputs["Surface"])
    for ob in objs:
        if ob.type == "MESH":
            ob.hide_render = False
            weathered = use_weather and ob.data.color_attributes.get("Weather") is not None
            want = m if weathered else _flat_copy(tex_img, light)
            ob.data.materials.clear()
            ob.data.materials.append(want)
    cam = bpy.data.objects.get("WeatherCam")
    if cam is None:
        cam = bpy.data.objects.new("WeatherCam", bpy.data.cameras.new("WeatherCam"))
        S.collection.objects.link(cam)
    cam.data.sensor_fit = "VERTICAL"
    cam.data.angle_y = math.radians(fov_y)
    cam.data.clip_start = 0.1
    cam.data.clip_end = 1000
    cam.location = cam_loc
    cam.rotation_euler = (Vector(cam_target) - Vector(cam_loc)).to_track_quat("-Z", "Y").to_euler()
    S.camera = cam
    S.render.filepath = path
    bpy.ops.render.render(write_still=True)


def _flat_copy(img, light):
    m = bpy.data.materials.get("PreviewFlatOnly")
    if m:
        return m
    m = bpy.data.materials.new("PreviewFlatOnly")
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Strength"].default_value = light
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = img
    tex.interpolation = "Closest"
    nt.links.new(tex.outputs["Color"], em.inputs["Color"])
    nt.links.new(em.outputs["Emission"], out.inputs["Surface"])
    return m


def restore_palette(objs, palette="MuseumPalette"):
    """Put the palette material back before export (the previews swap it)."""
    pal = bpy.data.materials[palette]
    for ob in objs:
        if ob.type == "MESH":
            ob.data.materials.clear()
            ob.data.materials.append(pal)
