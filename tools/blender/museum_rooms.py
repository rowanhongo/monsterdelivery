"""Skullduggery: the Bone Museum, modelled room by room (1 Blender unit = 1 stud, Z up, +Y = north).

HOW A ROOM FITS THE GAME
- The greybox (services/Museum, from config/MuseumLayout) stays: its walls, floors and roofs keep
  doing the collision and the outside faces. A modelled room is an INTERIOR SKIN that sits just
  inside the greybox (wall panels from 0.5 off the wall line inward, carpet on top of the floor,
  ceiling just under the roof) plus the room's props. Nothing is coplanar with the greybox, so
  nothing flickers, and the greybox never has to be rebuilt to match a mesh.
- Coordinates: each room is built around its own centre at floor level (from the plan box in
  MuseumLayout), so the game places it with one PivotTo. Plan units x0.5 = studs; plan y (south)
  becomes Blender -Y.
- Colour: one shared palette texture (museum_palette.png, 8x8 swatches). Every face's UVs sit on
  its swatch, so every MeshPart has a real image texture (flat colours can import grey) and the
  whole museum shares one texture.
- Export: one FBX per room to Desktop/Roblox Assets/Skullduggery/Museum/<Room>.fbx. Each object is
  one MeshPart; '<Room>_Anchor' is a tiny cube at the room centre for placing it.

Run in Blender:  exec(open(r"<this file>").read())   then  build("Foyer")
"""
import math
import os

import bmesh
import bpy
from mathutils import Matrix, Vector

REPO = r"C:\Users\rowan\Desktop\Github\monster-delivery"
EXPORT = r"C:\Users\rowan\Desktop\Roblox Assets\Skullduggery\Museum"
SCALE = 0.5  # studs per plan unit (MuseumLayout.Scale)

# ------------------------------------------------------------------ palette
# name -> hex. Walkable colours stay <= 0.3 luminance (MuseumLayout.MaxFloorLuminance).
PAL = {
    # eerie but comedic (the user, 2026-11-24: "too child like, should be eerie but comedic"):
    # tarnished brass, dusty walls, dark wood, worn oxblood. Ivory stays bright for the skulls.
    "Ink": "#1E1A33", "Ivory": "#F4EBD9", "Gold": "#9C7A3C", "GoldDark": "#6B5228",
    "Velvet": "#6E1E2A", "Carpet": "#4A1A22", "CarpetDark": "#2E1015", "Teal": "#2F6E68",
    "Moon": "#9FB8FF", "Lime": "#A6FF00", "Walnut": "#2E2019", "WalnutDark": "#1C130F",
    "Parquet": "#2A211C", "Wallpaper": "#34433D", "WallpaperDark": "#27332E", "Cream": "#8E8778",
    "Plum": "#1A1520", "Brass": "#A88A4E", "Glass": "#5E7480", "MirrorDark": "#2A3540",
    "Paper": "#D8CDB0", "CardRed": "#8E3B3B", "CardBlue": "#3D5A8A", "CardGreen": "#4A7A4E",
    "CardYellow": "#B39A4A", "Leaf": "#3E5A3A", "LeafDark": "#2B3D28", "Pot": "#6E4630",
    "Stone": "#8C8070", "Black": "#141218",
    "Brick": "#5A3A30", "BrickDark": "#3E2822", "Sheet": "#B9B4A6", "SheetShade": "#8F8A7E", "ClockFace": "#CFC4A4",
    "BankerGreen": "#2F5A3A", "Fossil": "#9A8F7A", "FossilDark": "#6E6452",
    "Coir": "#8A6A3E", "CoirDark": "#5E4626", "Marble": "#D8D2C4", "MarbleVein": "#A9A293",
    "Amethyst": "#6E4F9E", "AmethystLight": "#A68AD0", "GeodeRim": "#CFC6B8",
    # the Roman Baths (2026-11-24): Pompeii red and ochre, travertine, bath water, bronze, lead
    "PompeiiRed": "#7A2A22", "Ochre": "#A07A36", "Travertine": "#9A8C72", "TravertineDark": "#7E715A",
    "BathWater": "#2E5A50", "BathWaterDeep": "#1E3E38", "Verdigris": "#4E8070", "Terracotta": "#8A4A2E",
    "Lead": "#5A5C60", "TileRed": "#7A2E22",
    # the Viking Hall (2026-11-24): oak timbers, slate flags, a grey rune stone
    "Oak": "#5E4430", "OakLight": "#7E5E3E", "Slate": "#2C2F33", "SlateLight": "#383B3F", "RuneStone": "#77726A",
    # Egypt (2026-11-24): the deep sand floor and lapis of the brief, faience; the palette is full
    "Sand": "#B8862F", "SandDark": "#8E6A2E", "Lapis": "#2B4C9B", "Faience": "#2E8A84",
}
NAMES = list(PAL)
GRID = 8  # swatches per side


def _write_png(path, size, rows):
    """Plain RGBA PNG writer (Blender's image buffer assignment proved unreliable here)."""
    import struct
    import zlib
    raw = b"".join(bytes([0]) + bytes(r) for r in rows)
    def chunk(t, d):
        c = struct.pack(">I", len(d)) + t + d
        return c + struct.pack(">I", zlib.crc32(t + d) & 0xFFFFFFFF)
    png = bytes([137, 80, 78, 71, 13, 10, 26, 10]) + chunk(b"IHDR", struct.pack(">IIBBBBB", size, size, 8, 6, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b"")
    with open(path, "wb") as f:
        f.write(png)


def palette_image():
    px = 8
    size = GRID * px
    rows = []
    for y in range(size):  # PNG rows run top-down; UV v runs bottom-up
        cy = (size - 1 - y) // px
        row = []
        for x in range(size):
            i = cy * GRID + x // px
            h = PAL[NAMES[i]] if i < len(NAMES) else "#FF00FF"
            row += [int(h[1:3], 16), int(h[3:5], 16), int(h[5:7], 16), 255]
        rows.append(row)
    path = os.path.join(REPO, "art", "skullduggery", "textures", "museum_palette.png")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    os.makedirs(EXPORT, exist_ok=True)
    _write_png(path, size, rows)
    _write_png(os.path.join(EXPORT, "museum_palette.png"), size, rows)
    old = bpy.data.images.get("museum_palette.png")
    if old:
        bpy.data.images.remove(old)
    img = bpy.data.images.load(path)
    img.name = "museum_palette.png"
    img.pack()
    return img


def palette_material():
    m = bpy.data.materials.get("MuseumPalette")
    if m:
        tex = next(n for n in m.node_tree.nodes if n.type == "TEX_IMAGE")
        tex.image = palette_image()
        return m
    m = bpy.data.materials.new("MuseumPalette")
    try:
        m.use_nodes = True
    except Exception:
        pass
    nt = m.node_tree
    p = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    p.inputs["Roughness"].default_value = 0.7
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = palette_image()
    tex.interpolation = "Closest"
    nt.links.new(tex.outputs["Color"], p.inputs["Base Color"])
    return m


def uv_of(colour):
    i = NAMES.index(colour)
    return ((i % GRID + 0.5) / GRID, (i // GRID + 0.5) / GRID)


# ------------------------------------------------------------------ the sculpted skull
# Every skull in the museum is the game's own skeleton skull (skull_skeleton.py), reduced, so
# decor never falls back to boxy sphere-and-slot skulls (the user, 2026-11-24: "those boxy
# looks ... AI low effort"). Normalised: 1 stud tall jaw to crown, centred, facing -Y.
SKULL_PARTS = ("Skull", "Jaw", "Teeth", "JawTeeth", "SocketsDark")


def skull_source(detail="hi"):
    name = "_SkullProp_" + detail
    me = bpy.data.meshes.get(name)
    if me:
        return me
    path = os.path.join(REPO, "art", "skullduggery", "skeleton_base.blend")
    with bpy.data.libraries.load(path, link=False) as (src, dst):
        dst.objects = [n for n in SKULL_PARTS if n in src.objects]
    bm = bmesh.new()
    tmp = bpy.data.meshes.new("_tmp")
    for o in dst.objects:
        m = o.data.copy()
        m.transform(o.matrix_world)
        dark = o.name.startswith("SocketsDark")
        flags = []
        for poly in m.polygons:
            mat = m.materials[poly.material_index] if m.materials else None
            flags.append(1 if (dark or (mat and "Ink" in mat.name)) else 0)
        # swap in two placeholder slots first (clearing slots resets every face's index), then
        # mark each face bone (0) or socket (1)
        m.materials.clear()
        for slot in ("_bone", "_socket"):
            m.materials.append(bpy.data.materials.get(slot) or bpy.data.materials.new(slot))
        for poly, f in zip(m.polygons, flags):
            poly.material_index = f
        bm.from_mesh(m)
        bpy.data.meshes.remove(m)
    for o in dst.objects:
        bpy.data.objects.remove(o, do_unlink=True)
    lo = Vector([min(v.co[i] for v in bm.verts) for i in range(3)])
    hi = Vector([max(v.co[i] for v in bm.verts) for i in range(3)])
    c = (lo + hi) / 2
    k = 1.0 / (hi.z - lo.z)
    bmesh.ops.transform(bm, matrix=Matrix.Diagonal((k, k, k, 1)) @ Matrix.Translation(-c), verts=bm.verts)
    bm.to_mesh(tmp)
    bm.free()
    # two placeholder slots so each face's bone/socket index survives the decimate
    for slot in ("_bone", "_socket"):
        tmp.materials.append(bpy.data.materials.get(slot) or bpy.data.materials.new(slot))
    ob = bpy.data.objects.new("_tmpob", tmp)
    bpy.context.scene.collection.objects.link(ob)
    dec = ob.modifiers.new("d", "DECIMATE")
    dec.ratio = {"max": 0.2, "hi": 0.07, "lo": 0.025}[detail]  # max: a skull you walk right up to
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
    me.name = name
    bpy.data.objects.remove(ob, do_unlink=True)
    bpy.data.meshes.remove(tmp)
    me.use_fake_user = True
    return me


# ------------------------------------------------------------------ mesh builder
class Mesh:
    """Collects coloured primitives into one bmesh -> one object (one MeshPart in Roblox).

    Each primitive is built in its own small bmesh (bmesh operators like bevel reuse the
    element tag flags, so tagging 'done' geometry in a shared bmesh is unsafe), transformed,
    painted, and appended to the room part through a scratch mesh."""

    def __init__(self, name):
        self.name = name
        self.bm = bmesh.new()
        self.bm.loops.layers.uv.new("UVMap")
        self._scratch = bpy.data.meshes.new("_scratch")

    def _commit(self, t, colour, M):
        bmesh.ops.transform(t, matrix=M, verts=t.verts)
        uv = t.loops.layers.uv.new("UVMap")
        u = uv_of(colour)
        for f in t.faces:
            for l in f.loops:
                l[uv].uv = u
        t.to_mesh(self._scratch)
        t.free()
        self.bm.from_mesh(self._scratch)

    @staticmethod
    def _rot(rz=0.0, ry=0.0, rx=0.0):
        return (Matrix.Rotation(math.radians(rz), 4, "Z") @ Matrix.Rotation(math.radians(ry), 4, "Y")
                @ Matrix.Rotation(math.radians(rx), 4, "X"))

    def box(self, c, s, colour, rz=0.0, rx=0.0, ry=0.0, bevel=0.0):
        """Box centred at c with size s, rotated (degrees) about its centre."""
        t = bmesh.new()
        bmesh.ops.create_cube(t, size=1.0)
        bmesh.ops.scale(t, vec=Vector(s), verts=t.verts)
        if bevel > 0:
            bmesh.ops.bevel(t, geom=list(t.edges), offset=min(bevel, min(s) * 0.45),
                            segments=1, affect="EDGES", profile=0.5)
        self._commit(t, colour, Matrix.Translation(Vector(c)) @ self._rot(rz, ry, rx))

    def cyl(self, c, r, h, colour, seg=12, r2=None, axis="Z", rz=0.0):
        """Cylinder (or cone if r2) centred at c, height h along axis."""
        t = bmesh.new()
        bmesh.ops.create_cone(t, cap_ends=True, cap_tris=False, segments=seg,
                              radius1=r, radius2=r if r2 is None else r2, depth=h)
        R = Matrix.Identity(4)
        if axis == "X":
            R = Matrix.Rotation(math.radians(90), 4, "Y")
        elif axis == "Y":
            R = Matrix.Rotation(math.radians(90), 4, "X")
        self._commit(t, colour, Matrix.Translation(Vector(c)) @ Matrix.Rotation(math.radians(rz), 4, "Z") @ R)

    def sphere(self, c, r, colour, seg=10, sz=1.0):
        t = bmesh.new()
        bmesh.ops.create_uvsphere(t, u_segments=seg, v_segments=max(4, seg // 2), radius=r)
        self._commit(t, colour, Matrix.Translation(Vector(c)) @ Matrix.Diagonal((1, 1, sz, 1)))

    def prism(self, pts, y0, y1, colour):
        """A flat slab: polygon pts given as (x, z) pairs, extruded from y0 to y1."""
        t = bmesh.new()
        vs0 = [t.verts.new((x, y0, z)) for x, z in pts]
        vs1 = [t.verts.new((x, y1, z)) for x, z in pts]
        t.faces.new(list(reversed(vs0)))
        t.faces.new(vs1)
        n = len(pts)
        for k in range(n):
            t.faces.new((vs0[k], vs0[(k + 1) % n], vs1[(k + 1) % n], vs1[k]))
        bmesh.ops.recalc_face_normals(t, faces=t.faces)
        self._commit(t, colour, Matrix.Identity(4))

    def skull(self, c, h, colour, rz=0.0, rx=0.0, ry=0.0, socket="Black", detail="hi"):
        """The sculpted skull, h studs tall, centred at c; faces -Y before rotating (rz=180 faces +Y)."""
        t = bmesh.new()
        t.from_mesh(skull_source(detail))
        M = Matrix.Translation(Vector(c)) @ self._rot(rz, ry, rx) @ Matrix.Diagonal((h, h, h, 1))
        bmesh.ops.transform(t, matrix=M, verts=t.verts)
        uv = t.loops.layers.uv.get("UVMap") or t.loops.layers.uv.new("UVMap")
        ub, us = uv_of(colour), uv_of(socket)
        for f in t.faces:
            u = us if f.material_index == 1 else ub
            f.material_index = 0
            for l in f.loops:
                l[uv].uv = u
        t.to_mesh(self._scratch)
        t.free()
        self.bm.from_mesh(self._scratch)

    def torus(self, c, R, r, colour, axis="Y", seg=24, ring=8):
        """A solid ring: radius R, tube radius r, its hole along `axis`."""
        t = bmesh.new()
        rows = []
        for i in range(seg):
            u = 2 * math.pi * i / seg
            row = []
            for j in range(ring):
                v = 2 * math.pi * j / ring
                d = R + r * math.cos(v)
                row.append(t.verts.new((d * math.cos(u), d * math.sin(u), r * math.sin(v))))
            rows.append(row)
        for i in range(seg):
            for j in range(ring):
                a, b = rows[i][j], rows[(i + 1) % seg][j]
                cc, d = rows[(i + 1) % seg][(j + 1) % ring], rows[i][(j + 1) % ring]
                t.faces.new((a, b, cc, d))
        bmesh.ops.recalc_face_normals(t, faces=t.faces)
        Rm = Matrix.Identity(4)
        if axis == "Y":
            Rm = Matrix.Rotation(math.radians(90), 4, "X")
        elif axis == "X":
            Rm = Matrix.Rotation(math.radians(90), 4, "Y")
        self._commit(t, colour, Matrix.Translation(Vector(c)) @ Rm)

    def rod(self, a, b, r, colour, seg=8, r2=None):
        """A cylinder (or taper) from point a to point b."""
        a, b = Vector(a), Vector(b)
        d = b - a
        t = bmesh.new()
        bmesh.ops.create_cone(t, cap_ends=True, cap_tris=False, segments=seg,
                              radius1=r, radius2=r if r2 is None else r2, depth=d.length)
        R = d.normalized().to_track_quat("Z", "Y").to_matrix().to_4x4()
        self._commit(t, colour, Matrix.Translation((a + b) / 2) @ R)

    def blade(self, pts, thick, colour, M):
        """A thin shape: 2D outline pts (x, y) in its own plane, thickness along z, placed by M."""
        t = bmesh.new()
        v0 = [t.verts.new((x, y, -thick / 2)) for x, y in pts]
        v1 = [t.verts.new((x, y, thick / 2)) for x, y in pts]
        t.faces.new(list(reversed(v0)))
        t.faces.new(v1)
        n = len(pts)
        for k in range(n):
            t.faces.new((v0[k], v0[(k + 1) % n], v1[(k + 1) % n], v1[k]))
        bmesh.ops.recalc_face_normals(t, faces=t.faces)
        # concave outlines (a skull profile) must be split into triangles here, not left to
        # the importer, which can fill a concave n-gon wrongly
        bmesh.ops.triangulate(t, faces=[f for f in t.faces if len(f.verts) > 4])
        self._commit(t, colour, M)

    def finish(self, coll, mat):
        bpy.data.meshes.remove(self._scratch)
        me = bpy.data.meshes.new(self.name)
        self.bm.to_mesh(me)
        self.bm.free()
        me.materials.append(mat)
        ob = bpy.data.objects.new(self.name, me)
        coll.objects.link(ob)
        return ob


# ------------------------------------------------------------------ sign lettering
# Lettering is not modelled: the game puts it on a flat panel (services/Museum) lined up with a
# sign's face. Each sign's face is recorded here as it is modelled (centre, outward normal, up,
# size, in the room's Blender coordinates), and build() prints them as the Luau table for
# MuseumLayout.Modelled[room].signs, so the words can never drift off a tilted sign again (the
# user, 2026-11-24: the CLOSED and GIFT SHOP words overlapped their signs).
SIGNS = {}


def sign_face(key, lines, centre, normal, up, w, h, style):
    SIGNS[key] = {"lines": lines, "at": tuple(round(v, 3) for v in centre),
                  "normal": tuple(round(v, 4) for v in normal), "up": tuple(round(v, 4) for v in up),
                  "size": (round(w, 3), round(h, 3)), "style": style}


def signs_luau():
    out = ["\t\tsigns = {"]
    for k, v in SIGNS.items():
        lines = ", ".join('"%s"' % l for l in v["lines"])
        out.append("\t\t\t%s = { lines = { %s }, at = { %s }, normal = { %s }, up = { %s }, size = { %s }, style = \"%s\" }," % (
            k, lines, ", ".join(str(x) for x in v["at"]), ", ".join(str(x) for x in v["normal"]),
            ", ".join(str(x) for x in v["up"]), ", ".join(str(x) for x in v["size"]), v["style"]))
    out.append("\t\t},")
    return "\n".join(out)


# ------------------------------------------------------------------ walls with openings
def band_pieces(u0, u1, a, b, openings):
    """Pieces (u0, u1, z0, z1) of a horizontal band [a, b] along a wall from u0 to u1,
    with openings (ou0, ou1, oz0, oz1) cut out."""
    pieces = []
    cuts = sorted([o for o in openings if o[2] < b and o[3] > a], key=lambda o: o[0])
    cur = u0
    for ou0, ou1, oz0, oz1 in cuts:
        if ou0 > cur:
            pieces.append((cur, ou0, a, b))
        if oz0 > a:
            pieces.append((ou0, ou1, a, min(oz0, b)))
        if oz1 < b:
            pieces.append((ou0, ou1, max(oz1, a), b))
        cur = max(cur, ou1)
    if cur < u1:
        pieces.append((cur, u1, a, b))
    return [p for p in pieces if p[1] - p[0] > 0.01 and p[3] - p[2] > 0.01]


def wall_band(mesh, wall, a, b, depth, colour, openings):
    """wall = (axis 'x'|'y', fixed coordinate of the INNER face, inward sign, u0, u1)."""
    axis, face, inward, u0, u1 = wall
    for pu0, pu1, z0, z1 in band_pieces(u0, u1, a, b, openings):
        uc, zc = (pu0 + pu1) / 2, (z0 + z1) / 2
        d = face + inward * depth / 2
        if axis == "x":  # wall runs along X (north/south wall)
            mesh.box((uc, d, zc), (pu1 - pu0, depth, z1 - z0), colour)
        else:
            mesh.box((d, uc, zc), (depth, pu1 - pu0, z1 - z0), colour)


# ------------------------------------------------------------------ scene helpers
def fresh_scene():
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob, do_unlink=True)
    for c in list(bpy.data.collections):
        bpy.data.collections.remove(c)
    S = bpy.context.scene
    S.unit_settings.system = "METRIC"
    S.unit_settings.scale_length = 1.0
    return S


def collection(name, parent=None):
    c = bpy.data.collections.get(name) or bpy.data.collections.new(name)
    if c.name not in (parent or bpy.context.scene.collection).children:
        (parent or bpy.context.scene.collection).children.link(c)
    return c


def scale_skeleton(coll, at):
    """A default skeleton for scale (preview only, never exported)."""
    path = os.path.join(REPO, "art", "skullduggery", "skeleton_base.blend")
    with bpy.data.libraries.load(path, link=False) as (src, dst):
        dst.collections = [n for n in src.collections if n == "Skeleton_Default"]
    for c in dst.collections:
        for ob in c.objects:
            if ob.parent is None:
                ob.location = Vector(at)
                ob.scale = (1.6, 1.6, 1.6)
        coll.children.link(c)
        c.name = "ScaleSkeleton"


# ------------------------------------------------------------------ THE FOYER
# Plan box (230, 380, 210, 80) -> 105 x 40 studs, ceiling 26. Centre = Blender origin.
# Walls (inner faces): north y +19.5, south y -19.5, west x -52, east x +52.
# Openings from MuseumLayout: north door to the Long Gallery x 15..35 (20 wide, 24 high);
# west door to the Spa y -2.5..9.5; east door to the Pirate Ship y -5..7; front doors on the
# south wall x -10..10 (closed until sunrise); the mirror window south wall x -47..-33, z 1..15.
FOYER = {
    "box": (230, 380, 210, 80), "ceiling": 26,
    "arrive": (0, 5),
    "candles": [(-29, 6.8, 6.0), (41.5, 11.8, 6.0)],
}


def build_foyer(coll, mat):
    W, D, H = 105 / 2, 40 / 2, 26
    IN = 0.5  # greybox walls are 1 thick on the wall line: our skin starts half a stud in
    north = ("x", D - IN, -1, -W + IN, W - IN)
    south = ("x", -D + IN, 1, -W + IN, W - IN)
    west = ("y", -W + IN, 1, -D + IN, D - IN)
    east = ("y", W - IN, -1, -D + IN, D - IN)
    DOOR = 24
    open_n = [(15, 35, 0, DOOR)]
    open_s = [(-47, -33, 1, 15), (-10.5, 10.5, 0, 17.5)]  # mirror window, front doors (in a frame)
    open_w = [(-2.5, 9.5, 0, DOOR)]
    open_e = [(-5, 7, 0, DOOR)]
    walls = [(north, open_n), (south, open_s), (west, open_w), (east, open_e)]

    # --- wall skin: walnut wainscot, gold chair rail, teal wallpaper, cream crown moulding
    skin = Mesh("Foyer_Walls")
    trim = Mesh("Foyer_Trim")
    for wall, ops in walls:
        wall_band(skin, wall, 0, 7, 0.4, "Walnut", ops)
        wall_band(trim, wall, 0, 0.8, 0.55, "WalnutDark", ops)  # skirting
        wall_band(trim, wall, 7, 7.6, 0.6, "Gold", ops)  # chair rail
        wall_band(skin, wall, 7.6, 23.6, 0.25, "Wallpaper", ops)
        wall_band(trim, wall, 23.6, 24.4, 0.5, "Gold", ops)
        wall_band(trim, wall, 24.4, H - 0.3, 0.9, "Cream", ops)  # crown moulding
    # wallpaper stripes (raised 0.05 so the paper reads as striped, not flat)
    for wall, ops in walls:
        axis, face, inward, u0, u1 = wall
        u = u0 + 3
        while u < u1 - 2:
            blocked = any(o[0] - 1 < u < o[1] + 1 and o[2] < 23 for o in ops)
            if not blocked:
                d = face + inward * 0.27
                if axis == "x":
                    skin.box((u, d, 15.6), (0.8, 0.05, 15.8), "WallpaperDark")
                else:
                    skin.box((d, u, 15.6), (0.05, 0.8, 15.8), "WallpaperDark")
            u += 3
    # pilasters: walnut columns with gold capitals, between the openings
    pil = Mesh("Foyer_Pilasters")
    spots = {"north": [-48, -30, -12, 4.5, 40, 48], "south": [-50, -29, -14, 14, 30, 48],
             "west": [-15, 15], "east": [-15, 15]}
    for key, wall in (("north", north), ("south", south), ("west", west), ("east", east)):
        axis, face, inward, u0, u1 = wall
        for u in spots[key]:
            d = face + inward * 0.6
            if axis == "x":
                pil.box((u, d, 12), (2.2, 1.2, 24), "Walnut", bevel=0.15)
                pil.box((u, face + inward * 0.75, 23.2), (2.8, 1.5, 1.2), "Gold", bevel=0.1)
                pil.box((u, face + inward * 0.75, 0.6), (2.8, 1.5, 1.2), "GoldDark", bevel=0.1)
            else:
                pil.box((d, u, 12), (1.2, 2.2, 24), "Walnut", bevel=0.15)
                pil.box((face + inward * 0.75, u, 23.2), (1.5, 2.8, 1.2), "Gold", bevel=0.1)
                pil.box((face + inward * 0.75, u, 0.6), (1.5, 2.8, 1.2), "GoldDark", bevel=0.1)

    # --- door frames: walnut architrave with a gold edge round every doorway
    frames = Mesh("Foyer_DoorFrames")
    def frame(wall, u0, u1, top):
        axis, face, inward, _, _ = wall
        d = face + inward * 0.7
        for u in (u0 - 0.9, u1 + 0.9):
            if axis == "x":
                frames.box((u, d, top / 2), (1.8, 1.4, top), "WalnutDark", bevel=0.12)
            else:
                frames.box((d, u, top / 2), (1.4, 1.8, top), "WalnutDark", bevel=0.12)
        if axis == "x":
            frames.box(((u0 + u1) / 2, d, top + 0.9), (u1 - u0 + 3.6, 1.4, 1.8), "WalnutDark", bevel=0.12)
            frames.box(((u0 + u1) / 2, face + inward * 1.45, top + 0.9), (u1 - u0 + 3.0, 0.1, 0.5), "Gold")
        else:
            frames.box((d, (u0 + u1) / 2, top + 0.9), (1.4, u1 - u0 + 3.6, 1.8), "WalnutDark", bevel=0.12)
            frames.box((face + inward * 1.45, (u0 + u1) / 2, top + 0.9), (0.1, u1 - u0 + 3.0, 0.5), "Gold")
    frame(north, 15, 35, 22)
    frame(west, -2.5, 9.5, 22)
    frame(east, -5, 7, 22)

    # --- the front doors: a pair of heavy panelled doors under a fanlight, closed until
    #     sunrise (polish pass, the user 2026-11-24: "too empty, just two panels and two knobs")
    fd = Mesh("Foyer_FrontDoors")
    signs = {"ClosedSign": Mesh("Foyer_ClosedSign"), "Plaque": Mesh("Foyer_Plaque"),
             "SignStand": Mesh("Foyer_SignStand")}
    front_doors(fd, -D + IN, signs)

    # --- the mirror: a heavy gilt frame round the window, an ammonite medallion on top
    mr = Mesh("Foyer_MirrorFrame")
    y = -D + IN
    x0, x1, z0, z1 = -47, -33, 1, 15
    mr.box(((x0 + x1) / 2, y + 0.6, z0 - 0.6), (x1 - x0 + 2.4, 1.2, 1.2), "Gold", bevel=0.2)
    mr.box(((x0 + x1) / 2, y + 0.6, z1 + 0.6), (x1 - x0 + 2.4, 1.2, 1.2), "Gold", bevel=0.2)
    for x in (x0 - 0.6, x1 + 0.6):
        mr.box((x, y + 0.6, (z0 + z1) / 2), (1.2, 1.2, z1 - z0 + 2.4), "Gold", bevel=0.2)
    mr.box(((x0 + x1) / 2, y + 1.05, z1 + 0.6), (x1 - x0 + 1.4, 0.2, 0.3), "GoldDark")
    mr.cyl(((x0 + x1) / 2, y + 0.75, z1 + 2.4), 1.55, 0.5, "Gold", seg=28, axis="Y")  # oval-ish medallion
    ammonite(mr, ((x0 + x1) / 2, y + 1.05, z1 + 2.4), 1.25, shell="GoldDark", ridge="Gold")
    for sgn in (-1, 1):  # gilded laurel sprays either side of the crest
        for k in range(4):
            leaf(mr, ((x0 + x1) / 2 + sgn * (1.3 + k * 0.9), y + 0.9, z1 + 1.6 + k * 0.25),
                 90 - sgn * 90, 1.1, 0.45, 0, "GoldDark")

    # --- floor: dark parquet, a velvet carpet runner front doors -> gallery door, a round rug
    fl = Mesh("Foyer_Floor")
    T = 0.05
    fl.box((0, 0, T / 2), (2 * W - 2 * IN, 2 * D - 2 * IN, T), "Parquet")
    # parquet strips (a touch higher, so they read without z-fighting)
    x = -W + IN + 1.5
    while x < W - IN - 1:
        fl.box((x, 0, T + 0.01), (0.12, 2 * D - 2 * IN - 0.2, 0.02), "WalnutDark")
        x += 3
    def runner(cx, cy, sx, sy):
        fl.box((cx, cy, T + 0.04), (sx + 1.2, sy + 1.2, 0.06), "Gold")
        fl.box((cx, cy, T + 0.07), (sx, sy, 0.06), "Carpet")
    runner(0, -10.5, 18, 17)  # from the front doors
    runner(12.5, 0, 43, 6)  # east along the middle
    runner(25, 10, 18, 18.5)  # up to the Long Gallery door
    # round rug where everyone spawns, with the museum's emblem
    fl.cyl((0, 5, T + 0.11), 7.2, 0.06, "Gold", seg=32)
    fl.cyl((0, 5, T + 0.14), 6.6, 0.06, "CarpetDark", seg=32)
    # the museum's emblem woven in: a three-toed dinosaur footprint, toes to the Long Gallery
    dino_footprint(fl, 0, 3.6, T + 0.19, 2.8, "Gold")

    # --- ceiling: plum coffers between gold beams (beams stay above 24, the jump headroom)
    ce = Mesh("Foyer_Ceiling")
    ce.box((0, 0, H - 0.15), (2 * W - 1, 2 * D - 1, 0.3), "Plum")
    for x in range(-45, 46, 15):
        ce.box((x, 0, H - 0.75), (1.2, 2 * D - 1.2, 0.9), "Gold", bevel=0.1)
    for yy in (-8, 8):
        ce.box((0, yy, H - 0.75), (2 * W - 1.2, 1.2, 0.9), "Gold", bevel=0.1)

    # --- the ticket desk (job: stamp the tickets), west of the spawn rug
    dk = Mesh("Foyer_TicketDesk")
    cx, cy = -24, 6
    dk.box((cx, cy, 1.9), (14, 3.2, 3.8), "Walnut", bevel=0.2)
    dk.box((cx, cy - 1.65, 1.9), (12.4, 0.2, 2.6), "Velvet")
    dk.box((cx, cy, 3.95), (14.6, 3.8, 0.35), "Gold", bevel=0.1)
    for sx in (-7, 7):  # rounded ends
        dk.cyl((cx + sx, cy, 1.9), 1.6, 3.8, "Walnut", seg=12)
        dk.cyl((cx + sx, cy, 3.95), 1.9, 0.35, "Gold", seg=12)
    dk.box((cx - 3, cy + 0.4, 4.5), (2.4, 1.6, 0.8), "Paper")  # ticket stack
    dk.box((cx + 2, cy + 0.2, 4.4), (1.0, 1.0, 0.6), "Ink")  # the stamper
    dk.cyl((cx + 2, cy + 0.2, 5.3), 0.18, 1.2, "WalnutDark", seg=8)
    dk.sphere((cx + 2, cy + 0.2, 6.0), 0.45, "Velvet", seg=10)
    dk.sphere((cx + 5, cy + 0.5, 4.5), 0.6, "Gold", seg=10, sz=0.7)  # the bell
    # a TICKETS sign on a brass post
    dk.cyl((cx - 6, cy + 1.2, 6.2), 0.15, 4.4, "Brass", seg=8)
    ts = Mesh("Foyer_TicketSign")
    ts.box((cx - 6, cy + 1.2, 9.0), (4.2, 0.3, 1.6), "Gold", bevel=0.08)
    ts.box((cx - 6, cy + 1.0, 9.0), (3.8, 0.1, 1.2), "Velvet")
    sign_face("TicketSign", ["TICKETS"], (cx - 6, cy + 0.94, 9.0), (0, -1, 0), (0, 0, 1), 3.5, 1.0, "velvet")

    # --- velvet ropes from the front doors to the desk (posts collide, ropes don't)
    ro = Mesh("Foyer_Ropes")
    posts = [(-13, -16), (-13, -9), (-13, -2), (13, -16), (13, -9)]
    for x, yy in posts:
        ro.cyl((x, yy, 0.15), 0.9, 0.3, "Brass", seg=14)
        ro.cyl((x, yy, 1.9), 0.22, 3.4, "Brass", seg=10)
        ro.sphere((x, yy, 3.8), 0.45, "Gold", seg=10)
    for (x0, y0), (x1, y1) in [(posts[0], posts[1]), (posts[1], posts[2]), (posts[3], posts[4])]:
        n = 6
        for i in range(n):
            t0, t1 = i / n, (i + 1) / n
            z0 = 3.5 - 1.0 * math.sin(math.pi * t0)
            z1 = 3.5 - 1.0 * math.sin(math.pi * t1)
            a = Vector((x0 + (x1 - x0) * t0, y0 + (y1 - y0) * t0, z0))
            b = Vector((x0 + (x1 - x0) * t1, y0 + (y1 - y0) * t1, z1))
            mid, d = (a + b) / 2, b - a
            ang = math.degrees(math.atan2(d.z, math.hypot(d.x, d.y)))
            rz = math.degrees(math.atan2(d.y, d.x))
            ro.box(tuple(mid), (d.length + 0.15, 0.32, 0.32), "Velvet", rz=rz, ry=-ang)

    # --- the gift shop, east of the runner
    gs = Mesh("Foyer_GiftShop")
    # a long shelf unit against the south wall, x 17..47 (job: restock the museum mugs)
    y = -D + IN
    # an open shelf unit standing just clear of the wainscot (the old solid block hid the mugs
    # and its back panel sat on its own face and flickered, the user 2026-11-24)
    yb, yf = y + 0.5, y + 3.3  # back and front of the unit
    ym = (yb + yf) / 2
    gs.box((32, yb + 0.1, 5.6), (29.6, 0.2, 10.6), "Walnut")  # back panel
    for sx in (17.2, 46.8):
        gs.box((sx, ym, 5.75), (0.5, yf - yb, 11.5), "WalnutDark", bevel=0.08)  # sides
    gs.box((32, ym, 0.3), (30.1, yf - yb, 0.6), "WalnutDark", bevel=0.06)  # plinth
    gs.box((32, ym + 0.1, 11.7), (30.8, yf - yb + 0.4, 0.5), "Gold", bevel=0.08)  # cornice
    for zz in (2.4, 5.2, 8.0):
        gs.box((32, ym, zz), (29.1, yf - yb - 0.2, 0.25), "Walnut")
        gs.box((32, yf - 0.05, zz), (29.1, 0.1, 0.4), "Gold")  # brass shelf edge
        xx = 18.5
        k = 0
        shelf = int(zz)
        while xx < 46:
            # museum mugs, stocked by a tired night guard: bands in three colours, gaps where
            # some sold, a stacked pair, one knocked over (never a perfect machine row)
            h = (k * 13 + shelf * 7) % 17
            if h in (3, 11):
                xx += 1.9
                k += 1
                continue
            band = ("Teal", "Velvet", "Gold")[(k + shelf) % 3]
            my = yb + 1.4 + (0.25 if h % 3 == 0 else -0.15 if h % 3 == 1 else 0)
            mx = xx + (0.12 if h % 4 == 0 else -0.1 if h % 4 == 1 else 0)
            ha = math.radians(-90 + 40 * ((k * 7) % 5 - 2))
            if h == 7:  # knocked over, handle up
                M = Matrix.Translation((mx, my, zz + 0.725)) @ Matrix.Rotation(math.radians(90), 4, "X")
                t = bmesh.new()
                bmesh.ops.create_cone(t, cap_ends=True, cap_tris=False, segments=14, radius1=0.6, radius2=0.6, depth=1.2)
                gs._commit(t, "Ivory", M)
                gs.cyl((mx, my + 0.615, zz + 0.725), 0.5, 0.02, "WalnutDark", seg=12, axis="Y")
            else:
                stack = 2 if h == 14 else 1
                for st_ in range(stack):
                    zb = zz + 0.725 + st_ * 1.05
                    gs.cyl((mx, my, zb), 0.6, 1.2, "Ivory", seg=14, r2=0.64)
                    gs.cyl((mx, my, zb + 0.23), 0.63, 0.25, band, seg=14)
                    gs.cyl((mx, my, zb + 0.61), 0.52, 0.02, "WalnutDark", seg=12)  # the dark inside, clear of the rim
                    gs.rod((mx + math.cos(ha) * 0.6, my + math.sin(ha) * 0.6, zb + 0.33),
                           (mx + math.cos(ha) * 0.9, my + math.sin(ha) * 0.9, zb), 0.08, "Ivory", seg=6)
                    gs.rod((mx + math.cos(ha) * 0.9, my + math.sin(ha) * 0.9, zb),
                           (mx + math.cos(ha) * 0.6, my + math.sin(ha) * 0.6, zb - 0.32), 0.08, "Ivory", seg=6)
                    ha += math.radians(70)
            k += 1
            xx += 1.9
    # a gift counter with a till by the east door
    gs.box((44, 11, 1.9), (10, 3, 3.8), "Walnut", bevel=0.2)
    gs.box((44, 11, 3.95), (10.6, 3.6, 0.35), "Gold", bevel=0.1)
    gs.box((44, 9.45, 1.9), (8.6, 0.2, 2.6), "Teal")
    gs.box((46, 11.4, 4.8), (2.4, 1.8, 1.4), "Brass", bevel=0.1)  # the till
    gs.box((46, 10.6, 5.7), (2.0, 0.6, 0.6), "Ink")
    # a slatted crate of split geodes, crystals catching the light (the user 2026-11-24 asked
    # what the poster rolls were meant to be: everything here has to read at a glance)
    gx, gy = 36, 8
    s_ = 4.4
    for side in (-1, 1):  # slatted sides and ends
        for k in range(3):
            gs.box((gx, gy + side * (s_ / 2 - 0.15), 0.5 + k * 0.85), (s_, 0.3, 0.6), "Walnut", bevel=0.05)
            gs.box((gx + side * (s_ / 2 - 0.15), gy, 0.5 + k * 0.85), (0.3, s_ - 0.6, 0.6), "Walnut", bevel=0.05)
    for ex in (-1, 1):
        for ey in (-1, 1):
            gs.box((gx + ex * (s_ / 2 - 0.2), gy + ey * (s_ / 2 - 0.2), 1.3), (0.45, 0.45, 2.6), "WalnutDark")
    gs.box((gx, gy, 2.0), (s_ - 0.6, s_ - 0.6, 0.2), "WalnutDark")  # a false floor under the pile
    # split geodes tipped up to show their faces, and a couple of whole uncut ones
    for k, (ox, oy, r, tx, tz) in enumerate([(-1.0, -0.8, 0.62, 55, 20), (0.7, -0.9, 0.55, 60, -25),
                                             (-0.1, 0.4, 0.7, 40, 5), (1.2, 0.6, 0.5, 65, -35),
                                             (-1.2, 1.0, 0.5, 50, 40)]):
        R = (Matrix.Translation((gx + ox, gy + oy, 2.1 + r * 0.7)) @ Matrix.Rotation(math.radians(tz), 4, "Z")
             @ Matrix.Rotation(math.radians(tx), 4, "X"))  # faces tipped toward the walkway (south)
        geode(gs, R, r, k)
    for k, (ox, oy, r) in enumerate([(0.9, 1.4, 0.38), (-0.6, -1.5, 0.34)]):
        rock(gs, (gx + ox, gy + oy, 2.1 + r * 0.8), r, k + 7)
    gs.box((gx, gy - s_ / 2 - 0.02, 1.4), (1.8, 0.06, 0.8), "Paper", rx=-4)  # its price card
    sign_face("GeodeCard", ["GEODES"], (gx, gy - s_ / 2 - 0.06, 1.4), (0, -1, 0), (0, 0, 1), 1.6, 0.6, "paper")
    # fossil replicas on the counter
    ammonite(gs, (41.0, 10.6, 4.6), 0.55)

    # --- the postcard rack (job: spin it), a four-sided tower that spins on its post
    pr = Mesh("Foyer_PostcardRack")
    cx, cy = 28, -6
    pr.cyl((cx, cy, 0.2), 1.4, 0.4, "Brass", seg=14)
    pr.cyl((cx, cy, 4.5), 0.2, 8.6, "Brass", seg=8)
    colours = ["CardRed", "CardBlue", "CardGreen", "CardYellow"]
    for side in range(4):
        a = math.radians(side * 90)
        dx, dy = math.cos(a), math.sin(a)
        for row in range(4):
            zz = 2.6 + row * 1.6
            for col in (-0.55, 0.55):
                px_ = cx + dx * 0.9 - dy * col
                py_ = cy + dy * 0.9 + dx * col
                size = (0.06, 1.0, 1.3) if abs(dx) > 0.5 else (1.0, 0.06, 1.3)
                inner = (0.12, 0.8, 0.95) if abs(dx) > 0.5 else (0.8, 0.12, 0.95)  # proud of the card both sides
                pr.box((px_, py_, zz), size, "Paper")  # a white-bordered postcard...
                pr.box((px_, py_, zz + 0.08), inner, colours[(side + row + (col > 0)) % 4])  # ...and its picture
    pr.cyl((cx, cy, 9.0), 0.9, 0.3, "Gold", seg=12)

    # --- the wonky GIFT SHOP sign (job: straighten it), hung from the ceiling beam at x 30
    sg = Mesh("Foyer_WonkySign")
    sg.box((30, -1, 21.5), (10, 0.5, 2.6), "Gold", ry=8, bevel=0.1)
    sg.box((30, -1.3, 21.5), (9.2, 0.1, 1.9), "Velvet", ry=8)
    sg.box((30, -0.7, 21.5), (9.2, 0.1, 1.9), "Velvet", ry=8)  # both faces are painted
    wup = (math.sin(math.radians(8)), 0, math.cos(math.radians(8)))
    sign_face("WonkySignS", ["GIFT SHOP"], (30, -1.36, 21.5), (0, -1, 0), wup, 8.6, 1.6, "velvet")
    sign_face("WonkySignN", ["GIFT SHOP"], (30, -0.64, 21.5), (0, 1, 0), wup, 8.6, 1.6, "velvet")
    for sx, ln in ((-4, 3.6), (4, 2.4)):  # two chains of different length: that's why it's wonky
        sg.cyl((30 + sx, -1, 25.2 - ln / 2), 0.08, ln, "Brass", seg=6)

    # every lamp shade goes in one glowing mesh (Neon in game): the shades look lit, so the
    # wall lamps need no light of their own (the user, 2026-11-24)
    lg = Mesh("Foyer_LampGlow")
    LAMPGLOW["mesh"] = lg

    # --- decor: a bench and a potted palm by the mirror, portraits of the founders
    dc = Mesh("Foyer_Decor")
    dc.box((-40, -14.5, 1.3), (10, 2.6, 0.5), "Velvet", bevel=0.15)
    for sx in (-4.4, 4.4):
        dc.box((-40 + sx, -14.5, 0.6), (0.6, 2.2, 1.2), "Gold")
    for px_ in (-50, -26):
        dc.cyl((px_, -17, 1.4), 1.3, 2.8, "Pot", seg=12, r2=1.6)
        dc.cyl((px_, -17, 3.8), 0.25, 4.0, "WalnutDark", seg=6)
        for k in range(9):
            a = k * 40 + (13 if px_ < -30 else 0)
            leaf(dc, (px_, -17, 5.7 + 0.1 * (k % 3)), a, 3.2 - 0.25 * (k % 3), 0.95, 20 + 12 * (k % 3),
                 "Leaf" if k % 2 else "LeafDark")
        leaf(dc, (px_, -17, 5.9), 200, 1.6, 0.6, 72, "Pot")  # one dead brown leaf hanging
    # three founders' portraits on the north wall (pictures go on as decals later)
    y = D - IN
    for px_, tilt, who in ((-39, 7, "tophat"), (-21, -4, "bonnet"), (-3, 12, "monocle")):
        dc.box((px_, y - 0.35, 14.5), (7.4, 0.7, 9.4), "Gold", ry=tilt, bevel=0.15)
        dc.box((px_, y - 0.72, 14.5), (6.0, 0.05, 8.0), "WalnutDark", ry=tilt)
        silhouette(dc, (px_, y - 0.78, 14.5), tilt, who)
        dc.box((px_, y - 0.4, 8.6), (3.0, 0.6, 0.9), "GoldDark")  # name plaque
        # its words: hear / speak / see no evil, the first clue of the cross-map mystery
        word = {"tophat": "HEAR", "bonnet": "SPEAK", "monocle": "SEE"}[who]
        sign_face("Founder" + word.capitalize(), [word], (px_, y - 0.7, 8.6), (0, -1, 0), (0, 0, 1), 2.6, 0.7, "brass")
    # brass museum wall lamps between the pilasters (the light itself is added in Roblox)
    # (north: on the faces of the pilasters either side of the middle portrait, never on a
    # picture - the user 2026-11-24 saw a lamp hanging in front of one)
    for x, yy, face, out in [(-21, -19.5, 1, 0.5), (21, -19.5, 1, 0.5), (-30, 19.5, -1, 1.2),
                             (-12, 19.5, -1, 1.2), (45, 19.5, -1, 0.5)]:
        wall_lamp(dc, x, yy + face * out, 15.6, face)

    ee = Mesh("Foyer_Eerie")  # plaster, loose boards, small things: walk-through
    so = Mesh("Foyer_Solid")  # the clock, the Founder's bust, lamps, the display case: solid
    gl = Mesh("Foyer_Glass")  # see-through glass (Transparency set in Roblox)
    eerie_foyer(ee, so, W, D, H, IN)
    life_foyer(ee, so, gl, W, D, H, IN)
    objs = [m.finish(coll, mat) for m in (skin, trim, pil, frames, fd, mr, fl, ce, dk, ro, gs, pr, sg, dc, ee, so,
                                          signs["ClosedSign"], signs["Plaque"], signs["SignStand"], ts, gl, lg)]
    LAMPGLOW.clear()
    anchor = Mesh("Foyer_Anchor")
    anchor.box((0, 0, 0), (0.2, 0.2, 0.2), "Ink")
    objs.append(anchor.finish(coll, mat))
    return objs


def iron_strap(m, x0, x1, y, z, curl_left):
    """A wrought-iron strap hinge from x0 to x1 at height z: strap, studs and a curled tip."""
    m.box(((x0 + x1) / 2, y, z), (abs(x1 - x0), 0.16, 0.55), "Black")
    n = int(abs(x1 - x0) / 1.6)
    for k in range(n + 1):
        m.sphere((x0 + (x1 - x0) * k / max(n, 1), y + 0.12, z), 0.14, "Black", seg=6)
    tip = x1
    d = 1 if x1 > x0 else -1
    m.cyl((tip + d * 0.35, y, z + 0.35), 0.38, 0.16, "Black", seg=10, axis="Y")  # the curl
    m.cyl((tip + d * 0.35, y + 0.02, z + 0.35), 0.22, 0.18, "Walnut", seg=10, axis="Y")


def front_doors(fd, y, signs):
    """The museum's front doors, seen from inside. y = the wall's inner face; +y is into the room."""
    for side in (-1, 1):
        x = side * 5.2  # leaf centre; the leaves meet at x 0
        inner, outer = x - side * 5.1, x + side * 5.1
        fd.box((x, y + 0.3, 8.6), (10.2, 0.6, 17.2), "Walnut")  # the leaf
        # stiles and rails, raised, with panels between them
        for sx in (outer - side * 0.7, inner + side * 0.6):
            fd.box((sx, y + 0.75, 8.6), (1.3, 0.35, 17.2), "WalnutDark", bevel=0.08)
        for z, h in ((0.7, 1.4), (6.3, 1.1), (11.6, 1.1), (16.5, 1.4)):
            fd.box((x, y + 0.75, z), (8.0, 0.35, h), "WalnutDark", bevel=0.08)
        for z0, z1 in ((1.4, 5.75), (6.85, 11.05), (12.15, 15.8)):
            zc, hh = (z0 + z1) / 2, z1 - z0
            fd.box((x, y + 0.72, zc), (7.4, 0.12, hh), "GoldDark")  # a thin bead round the panel
            fd.box((x, y + 0.8, zc), (7.0, 0.18, hh - 0.4), "Walnut", bevel=0.1)  # raised field
            fd.box((x, y + 0.95, zc), (5.6, 0.12, hh - 1.6), "WalnutDark", bevel=0.06)  # its centre
        # a carved rosette in each top panel
        rosette(fd, (x, y + 1.05, 14.0), 1.35, "Walnut", boss="GoldDark")
        # iron strap hinges on the outer edge, studs along the middle rail
        for z in (2.2, 16.4):
            iron_strap(fd, outer - side * 0.2, outer - side * 6.4, y + 1.0, z, side < 0)
        for k in range(5):
            fd.sphere((x - 3.2 + k * 1.6, y + 0.98, 6.3), 0.16, "Black", seg=6)
        # a brass kick plate along the bottom, held by a row of screws
        fd.box((x, y + 0.98, 0.75), (8.6, 0.08, 1.1), "Brass")
        for k in range(6):
            fd.cyl((x - 3.9 + k * 1.56, y + 1.04, 1.12), 0.07, 0.05, "GoldDark", seg=6, axis="Y")
        # a lever handle, an escutcheon and keyhole, and a brass ring knocker on a rosette
        hx = inner + side * 1.3
        fd.box((hx, y + 1.0, 8.4), (0.7, 0.12, 2.4), "Brass", bevel=0.05)
        fd.box((hx + side * 0.6, y + 1.45, 8.9), (1.5, 0.35, 0.35), "Brass")
        fd.box((hx, y + 1.08, 7.7), (0.18, 0.06, 0.45), "Black")
        kx = x
        rosette(fd, (kx, y + 1.05, 10.1), 0.8, "Brass", petals=10, boss="GoldDark")
        ring = 0.75
        rp = [Vector((kx + math.sin(math.radians(k * 15)) * ring, y + 1.35,
                      9.35 - ring + math.cos(math.radians(k * 15)) * ring)) for k in range(25)]
        for a_, b_ in zip(rp, rp[1:]):  # the knocker ring hanging from the rosette, round
            fd.rod(a_, b_, 0.11, "Brass", seg=8)
    # the threshold: a worn stone sill and a heavy coir doormat with a bound edge
    fd.box((0, y + 1.2, 0.1), (22.0, 2.4, 0.2), "Stone", bevel=0.05)
    fd.box((0, y + 4.4, 0.16), (8.4, 3.8, 0.14), "CoirDark", bevel=0.05)  # the bound edge
    fd.box((0, y + 4.4, 0.2), (7.6, 3.0, 0.12), "Coir", bevel=0.03)
    for k in range(7):  # pressed rows in the coir
        fd.box((0, y + 3.2 + k * 0.4, 0.265), (7.2, 0.08, 0.02), "CoirDark")
    # a museum CLOSED sign on a brass stand in front of the doors (the words: SurfaceGui in Roblox;
    # the stand is its own solid mesh so nobody walks through it)
    st, cs = signs["SignStand"], signs["ClosedSign"]
    sx_, sy_ = 7.5, y + 7.0
    st.cyl((sx_, sy_, 0.15), 1.1, 0.3, "Brass", seg=16)
    st.cyl((sx_, sy_, 2.3), 0.12, 4.2, "Brass", seg=8)
    tilt = math.radians(12)  # leaning back: its face looks up toward people a little
    st.box((sx_, sy_ - 0.05, 4.9), (4.2, 0.3, 2.9), "Brass", rx=12, bevel=0.08)  # its frame
    cs.box((sx_, sy_ + 0.02, 4.9), (3.8, 0.2, 2.5), "Ink", rx=12)  # the sign card
    nrm = Vector((0, math.cos(tilt), math.sin(tilt)))
    up_ = Vector((0, -math.sin(tilt), math.cos(tilt)))
    sign_face("ClosedSign", ["MUSEUM CLOSED", "OPENS AT SUNRISE"], Vector((sx_, sy_ + 0.02, 4.9)) + nrm * 0.11,
              nrm, up_, 3.5, 2.2, "card")
    # the fanlight over the doors: a half-moon of glass, radiating glazing bars, a stone arch and
    # a carved ammonite keystone; the BONE MUSEUM plaque sits on the transom bar
    R = 10.5
    fd.box((0, y + 0.5, 17.85), (22.6, 1.0, 1.3), "WalnutDark", bevel=0.08)  # transom bar
    signs["Plaque"].box((0, y + 1.1, 17.85), (11.0, 0.24, 1.05), "Brass", bevel=0.06)  # THE BONE MUSEUM
    for sx in (-5.1, 5.1):
        signs["Plaque"].cyl((sx, y + 1.25, 17.85), 0.1, 0.06, "GoldDark", seg=8, axis="Y")  # its screws
    sign_face("Plaque", ["THE BONE MUSEUM"], (0, y + 1.235, 17.85), (0, 1, 0), (0, 0, 1), 9.6, 0.85, "brass")
    segs = 14
    # the glass: one half-ellipse slab
    fd.prism([(math.cos(math.pi * k / 28) * R, 18.5 + math.sin(math.pi * k / 28) * R * 0.55) for k in range(29)],
             y + 0.1, y + 0.3, "Glass")
    for k in range(segs + 1):  # glazing bars radiating from the hub
        a = math.pi * k / segs
        L = R - 0.4
        fd.box((math.cos(a) * L / 2, y + 0.35, 18.5 + math.sin(a) * L / 2 * 0.55), (L, 0.2, 0.16), "WalnutDark",
               ry=-math.degrees(math.atan2(math.sin(a) * 0.55, math.cos(a))))
    fd.cyl((0, y + 0.4, 18.5), 1.4, 0.3, "WalnutDark", seg=16, axis="Y")  # the hub
    # the stone archivolt: a smooth elliptical band (it fits under the crown moulding), with a
    # thin moulded edge on its inside and joints scored every few stones
    def arc(r0, r1, y0, y1, colour, n=32, sq=0.55):
        for k in range(n):
            a0, a1 = math.pi * k / n, math.pi * (k + 1) / n
            pts = [(math.cos(a0) * r1, 18.5 + math.sin(a0) * r1 * sq), (math.cos(a1) * r1, 18.5 + math.sin(a1) * r1 * sq),
                   (math.cos(a1) * r0, 18.5 + math.sin(a1) * r0 * sq), (math.cos(a0) * r0, 18.5 + math.sin(a0) * r0 * sq)]
            fd.prism(pts, y0, y1, colour)
    arc(R - 0.1, R + 1.6, y + 0.05, y + 1.0, "Stone")
    arc(R - 0.25, R + 0.15, y + 0.05, y + 1.15, "Cream")
    for k in range(1, 9):  # joints between the voussoirs
        a = math.pi * k / 9
        p0 = Vector((math.cos(a) * (R + 0.15), y + 1.02, 18.5 + math.sin(a) * (R + 0.15) * 0.55))
        p1 = Vector((math.cos(a) * (R + 1.6), y + 1.02, 18.5 + math.sin(a) * (R + 1.6) * 0.55))
        fd.rod(p0, p1, 0.05, "SheetShade", seg=4)
    fd.box((0, y + 1.0, 24.05), (2.2, 1.6, 1.6), "Stone", bevel=0.1)  # the keystone
    ammonite(fd, (0, y + 1.85, 24.05), 0.7, shell="Stone", ridge="Fossil", back=False)
    # a coat rack with a forgotten top hat and scarf, and an umbrella stand with a femur cane
    cx_, cy_ = -16.5, y + 2.2
    fd.cyl((cx_, cy_, 0.15), 1.0, 0.3, "WalnutDark", seg=12)
    fd.cyl((cx_, cy_, 4.0), 0.18, 7.8, "WalnutDark", seg=8)
    for k in range(4):
        a = math.radians(45 + k * 90)
        fd.box((cx_ + math.cos(a) * 0.5, cy_ + math.sin(a) * 0.5, 7.3), (1.1, 0.14, 0.14), "Brass",
               rz=math.degrees(a), ry=-30)
    fd.cyl((cx_ + 0.55, cy_ + 0.55, 7.45), 0.65, 0.12, "Black", seg=12)  # the hat's brim
    fd.cyl((cx_ + 0.55, cy_ + 0.55, 8.0), 0.42, 1.1, "Black", seg=12)
    fd.cyl((cx_ + 0.55, cy_ + 0.55, 7.6), 0.44, 0.18, "Velvet", seg=12)  # hat band
    fd.box((cx_ - 0.6, cy_ - 0.2, 5.6), (0.25, 0.7, 3.2), "Teal", ry=6)  # the scarf hanging down
    ux, uy = 16.5, y + 2.0
    fd.cyl((ux, uy, 1.3), 0.9, 2.6, "Brass", seg=12)
    fd.cyl((ux, uy, 2.65), 1.0, 0.15, "GoldDark", seg=12)
    fd.cyl((ux - 0.3, uy, 3.6), 0.09, 3.6, "Black", seg=6, rz=0)  # an umbrella
    fd.cyl((ux - 0.3, uy, 2.8), 0.32, 1.8, "Black", seg=8, r2=0.1)
    bone(fd, (ux + 0.3, uy + 0.25, 1.6), (ux + 0.55, uy + 0.1, 5.0), r=0.17, side=(1, 0, 0))  # a femur cane


def bone(m, a, b, r=0.18, colour="Ivory", side=None):
    """A cartoon bone from a to b: a waisted round shaft and two rounded knobs at each end.
    side: the direction the knobs spread (default: sideways in the floor plane)."""
    a, b = Vector(a), Vector(b)
    d = b - a
    mid = (a + b) / 2
    m.rod(a, mid, r * 1.15, colour, seg=10, r2=r * 0.85)  # thinner in the middle, like a femur
    m.rod(mid, b, r * 0.85, colour, seg=10, r2=r * 1.15)
    sv = Vector(side) if side else Vector((-d.y, d.x, 0))
    if sv.length < 1e-6:
        sv = Vector((1, 0, 0))
    sv = sv.normalized() * r * 0.95
    for e in (a, b):
        for sgn in (-1, 1):
            m.sphere(tuple(e + sv * sgn - d.normalized() * r * 0.3), r * 1.35, colour, seg=12)


def face_plane(c, angle=0.0):
    """Matrix placing a blade's local XY plane upright in the world XZ plane, facing +Y,
    turned by angle (degrees) within that plane."""
    return (Matrix.Translation(Vector(c)) @ Matrix.Rotation(math.radians(angle), 4, "Y")
            @ Matrix.Rotation(math.radians(90), 4, "X"))


def ammonite(m, c, r, shell="Fossil", ridge="FossilDark", back=True):
    """A fossil ammonite relief facing +Y: a coiled shell with ribs (the museum's emblem)."""
    c = Vector(c)
    if back:
        m.cyl(tuple(c), r, 0.3, shell, seg=24, axis="Y")
    pts = []
    turns, n = 2.6, 60
    for k in range(n + 1):
        t = k / n
        a = 2 * math.pi * turns * t
        rr = r * 0.9 * (0.12 ** t)
        pts.append((c + Vector((math.cos(a) * rr, 0.2, math.sin(a) * rr)), rr))
    for (a, ra), (b, rb) in zip(pts, pts[1:]):
        m.rod(a, b, max(0.05, ra * 0.09), ridge, seg=5)
    for k in range(0, n, 3):  # ribs across the outer whorl
        p, rr = pts[k]
        q = c + (p - c) * 0.62
        q.y = p.y
        if rr > r * 0.25:
            m.rod(q, p, max(0.03, rr * 0.05), ridge, seg=4)


def rosette(m, c, r, colour, petals=8, boss="Brass"):
    """A carved rosette facing +Y: a ring of petals round a round boss."""
    for k in range(petals):
        M = face_plane(c, k * 360 / petals) @ Matrix.Translation((r * 0.18, 0, 0))
        m.blade(leaf_outline(r * 0.82, r * 0.42), 0.18, colour, M)
    m.cyl((c[0], c[1] + 0.12, c[2]), r * 0.28, 0.3, boss, seg=14, axis="Y")


LAMPGLOW = {}  # "mesh": the room's glowing-shade Mesh while a room is being built


def glow_mesh(m):
    return LAMPGLOW.get("mesh") or m


def wall_lamp(m, x, y, z, face):
    """A brass museum wall lamp: oval backplate, swan-neck arm, frosted tulip shade."""
    m.cyl((x, y + face * 0.05, z), 0.55, 0.12, "Brass", seg=14, axis="Y")
    a = Vector((x, y + face * 0.1, z))
    b = Vector((x, y + face * 0.8, z + 0.35))
    c = Vector((x, y + face * 1.2, z + 1.0))
    m.rod(a, b, 0.09, "Brass", seg=6)
    m.rod(b, c, 0.09, "Brass", seg=6)
    m.cyl((c.x, c.y, c.z + 0.2), 0.18, 0.35, "Brass", seg=10)
    glow_mesh(m).cyl((c.x, c.y, c.z + 0.75), 0.25, 0.8, "Cream", seg=12, r2=0.48)  # the frosted tulip (glows)
    m.cyl((c.x, c.y, c.z + 1.17), 0.5, 0.06, "GoldDark", seg=12)


def bankers_lamp(m, x, y, z, rz=0.0):
    """A green-shaded banker's lamp (museum desks)."""
    m.cyl((x, y, z + 0.1), 0.6, 0.2, "Brass", seg=14)
    m.cyl((x, y, z + 0.9), 0.08, 1.6, "Brass", seg=6)
    m.cyl((x, y, z + 1.75), 0.32, 1.6, "BankerGreen", seg=12, axis="X", rz=rz, r2=0.32)
    glow_mesh(m).cyl((x, y, z + 1.6), 0.26, 1.55, "Cream", seg=12, axis="X", rz=rz)  # the glow underneath
    m.sphere((x, y, z + 1.95), 0.1, "Brass", seg=6)


def dino_footprint(m, cx, cy, z, size, colour):
    """A three-toed dinosaur footprint on the floor, toes pointing +Y (to the Long Gallery)."""
    heel = [(math.cos(2 * math.pi * k / 16) * size * 0.55, math.sin(2 * math.pi * k / 16) * size * 0.62)
            for k in range(16)]
    m.blade(heel, 0.04, colour, Matrix.Translation((cx, cy, z)))
    for ang, ln in ((90, 1.45), (52, 1.15), (128, 1.15)):
        M = (Matrix.Translation((cx, cy + size * 0.25, z)) @ Matrix.Rotation(math.radians(ang), 4, "Z"))
        m.blade(leaf_outline(size * ln, size * 0.5, 9), 0.04, colour, M)


# a skull in profile facing +x, about 1 unit tall (chin to crown), for silhouettes
SKULL_PROFILE = [(-0.45, -0.02), (-0.5, 0.15), (-0.47, 0.38), (-0.36, 0.55), (-0.16, 0.66), (0.08, 0.64),
                 (0.26, 0.54), (0.35, 0.40), (0.36, 0.31), (0.32, 0.27), (0.39, 0.19), (0.33, 0.12),
                 (0.37, 0.05), (0.38, -0.03), (0.33, -0.06), (0.36, -0.09), (0.34, -0.2), (0.15, -0.26),
                 (-0.05, -0.2), (-0.13, -0.06), (-0.3, -0.07)]


def silhouette(m, c, tilt, who):
    """A Victorian silhouette portrait: a cream oval, a black profile of a skull and its finery."""
    M = face_plane(c, tilt)
    oval = [(math.cos(2 * math.pi * k / 28) * 2.3, math.sin(2 * math.pi * k / 28) * 3.1) for k in range(28)]
    m.blade(oval, 0.04, "Paper", M)
    m.blade([(x, y) for x, y in reversed([(-x, y) for x, y in oval])], 0.02, "GoldDark",
            M @ Matrix.Translation((0, 0, -0.015)) @ Matrix.Diagonal((1.06, 1.05, 1, 1)))
    sc = 3.0  # skull height in the frame
    prof = [(x * sc + 0.1, y * sc - 0.6) for x, y in SKULL_PROFILE]
    m.blade(prof, 0.05, "Black", M @ Matrix.Translation((0, 0, 0.03)))
    eye = [(0.17 * sc + 0.1 + math.cos(2 * math.pi * k / 10) * 0.28, 0.33 * sc - 0.6 + math.sin(2 * math.pi * k / 10) * 0.25)
           for k in range(10)]
    m.blade(eye, 0.05, "Paper", M @ Matrix.Translation((0, 0, 0.05)))  # the eye socket, light through it
    top = 0.65 * sc - 0.6
    if who == "tophat":
        m.blade([(-0.95, top - 0.1), (0.85, top - 0.1), (0.85, top + 0.05), (-0.95, top + 0.05)], 0.05, "Black",
                M @ Matrix.Translation((0, 0, 0.03)))
        m.blade([(-0.6, top), (0.5, top), (0.45, top + 1.2), (-0.55, top + 1.2)], 0.05, "Black",
                M @ Matrix.Translation((0, 0, 0.03)))
    elif who == "bonnet":
        bon = [(math.cos(math.radians(a)) * 1.25 - 0.15, math.sin(math.radians(a)) * 1.15 + top - 0.55)
               for a in range(20, 200, 12)]
        m.blade(bon, 0.05, "Black", M @ Matrix.Translation((0, 0, 0.03)))
        for sgn in (-1, 1):  # the ribbon bow under the chin
            m.blade([(0.25, -1.3), (0.25 + sgn * 0.5, -1.05), (0.25 + sgn * 0.5, -1.55)], 0.05, "Black",
                    M @ Matrix.Translation((0, 0, 0.03)))
    elif who == "monocle":
        ring = [(0.17 * sc + 0.1 + math.cos(2 * math.pi * k / 14) * 0.36, 0.33 * sc - 0.6 + math.sin(2 * math.pi * k / 14) * 0.36)
                for k in range(14)]
        for a, b in zip(ring, ring[1:] + ring[:1]):
            m.rod(M @ Vector((a[0], a[1], 0.07)), M @ Vector((b[0], b[1], 0.07)), 0.04, "GoldDark", seg=4)
        m.rod(M @ Vector((0.62, -0.05, 0.07)), M @ Vector((0.9, -1.6, 0.07)), 0.025, "GoldDark", seg=4)  # its chain
        m.blade([(0.6, -0.42), (1.25, -0.25), (1.2, -0.48), (0.62, -0.55)], 0.05, "Black",
                M @ Matrix.Translation((0, 0, 0.03)))  # a waxed moustache, grown somehow


def _bump(v, seed):
    """A repeatable lumpiness factor for a point (no random module: builds stay identical)."""
    return 1 + 0.13 * math.sin(v.x * 7.1 + seed) * math.cos(v.y * 6.3 - seed * 0.7) + 0.07 * math.sin(v.z * 9.7 + seed * 1.3)


def rock(m, c, r, seed):
    """A whole, uncut geode: a lumpy grey-brown stone."""
    t = bmesh.new()
    bmesh.ops.create_icosphere(t, subdivisions=2, radius=r)
    for v in t.verts:
        v.co *= _bump(v.co / r, seed)
    v_scale = Matrix.Diagonal((1.0, 0.9, 0.8, 1))
    m._commit(t, "FossilDark", Matrix.Translation(Vector(c)) @ v_scale)


def geode(m, R, r, seed):
    """A split geode: a lumpy rock shell, a white quartz rim, a hollow lined with crystals
    pointing in. R places it; its open face looks along local +z."""
    t = bmesh.new()  # the outer shell, lower half, lumpy
    bmesh.ops.create_uvsphere(t, u_segments=14, v_segments=8, radius=r)
    bmesh.ops.delete(t, geom=[v for v in t.verts if v.co.z > 0.01], context="VERTS")
    for v in t.verts:
        if v.co.z < -0.01:
            v.co *= _bump(v.co / r, seed)
    m._commit(t, "FossilDark", R)
    ring = []  # the quartz rim: an uneven band
    for k in range(18):
        a = 2 * math.pi * k / 18
        ring.append((math.cos(a) * r * (1.0 + 0.05 * math.sin(a * 3 + seed)), math.sin(a) * r))
    inner = [(x * 0.8, y * 0.8) for x, y in ring]
    for (a0, a1), (b0, b1) in zip(zip(ring, ring[1:] + ring[:1]), zip(inner, inner[1:] + inner[:1])):
        m.blade([a0, a1, b1, b0], 0.05, "GeodeRim", R @ Matrix.Translation((0, 0, 0.01)))
    t = bmesh.new()  # the hollow: a smaller half bowl, faces turned inward
    bmesh.ops.create_uvsphere(t, u_segments=14, v_segments=8, radius=r * 0.8)
    bmesh.ops.delete(t, geom=[v for v in t.verts if v.co.z > 0.01], context="VERTS")
    bmesh.ops.reverse_faces(t, faces=t.faces)
    m._commit(t, "Amethyst", R)
    for q in range(16):  # crystals growing from the hollow's walls toward its middle
        a = q * 2.4 + seed
        el = -0.25 - 0.6 * ((q * 7 + seed) % 10) / 10
        d = Vector((math.cos(a) * math.cos(el * math.pi / 2), math.sin(a) * math.cos(el * math.pi / 2),
                    math.sin(el * math.pi / 2)))
        base = R @ (d * r * 0.78)
        tip = R @ (d * r * (0.42 + 0.12 * (q % 3)))
        m.rod(base, tip, r * 0.1, "AmethystLight" if q % 3 else "Amethyst", seg=5, r2=0.0)


def leaf_outline(length, width, n=7):
    """A pointed leaf outline along +x: rounded belly, sharp tip."""
    top = [(length * k / n, width * math.sin(math.pi * k / n) ** 0.8 / 2) for k in range(n + 1)]
    bot = [(x, -y) for x, y in reversed(top[1:-1])]
    return top + bot


def leaf(m, base, angle, length, width, droop, colour):
    """A drooping leaf from base, pointing at angle (degrees, around Z), bent down by droop."""
    M = (Matrix.Translation(Vector(base)) @ Matrix.Rotation(math.radians(angle), 4, "Z")
         @ Matrix.Rotation(math.radians(droop), 4, "Y"))
    m.blade(leaf_outline(length, width), 0.08, colour, M)


def life_foyer(m, solid, glass, W, D, H, IN):
    """Small lived-in details (polish pass, the user 2026-11-24: no empty, unfinished surfaces)."""
    # the ticket desk: an open guest book with a quill and inkwell, leaflets, stubs on the floor
    cx, cy, top = -24, 6, 4.12
    m.box((cx - 0.4, cy - 0.3, top + 0.08), (1.6, 2.0, 0.14), "Paper", ry=-4, rz=8)
    m.box((cx + 1.2, cy - 0.2, top + 0.08), (1.6, 2.0, 0.14), "Paper", ry=4, rz=8)
    m.box((cx + 0.4, cy - 0.25, top + 0.03), (3.4, 2.2, 0.06), "Velvet", rz=8)  # its cover
    m.cyl((cx + 2.9, cy + 0.9, top + 0.3), 0.32, 0.6, "Black", seg=10)  # inkwell
    q = (Matrix.Translation(Vector((cx + 2.85, cy + 0.85, top + 0.45))) @ Matrix.Rotation(math.radians(30), 4, "Z")
         @ Matrix.Rotation(math.radians(-62), 4, "Y"))
    m.blade(leaf_outline(2.2, 0.45, 9), 0.04, "Ivory", q)  # the quill, a real feather shape
    m.rod((cx + 2.88, cy + 0.85, top + 0.4), (cx + 3.7, cy + 1.3, top + 2.0), 0.03, "Paper", seg=4)
    for k, col in enumerate(("CardRed", "CardBlue", "CardGreen")):
        m.box((cx + 4.6 + k * 0.05, cy - 0.9 + k * 0.55, top + 0.5), (0.9, 0.12, 1.0), col, rx=-12)
    for k, (sx, sy, rz) in enumerate(((-20.5, 3.2, 20), (-22.0, 2.4, 70), (-27.5, 3.0, 140))):
        m.box((sx, sy, 0.13), (0.9, 0.45, 0.03), "Paper", rz=rz)  # dropped ticket stubs
    # a tall stool behind the desk
    solid.cyl((cx + 1, cy + 3.4, 2.8), 0.9, 0.3, "Velvet", seg=12)
    for k in range(3):
        a = math.radians(k * 120)
        solid.cyl((cx + 1 + math.cos(a) * 0.6, cy + 3.4 + math.sin(a) * 0.6, 1.3), 0.1, 2.7, "Brass", seg=6)
    # SKULL OF THE MONTH: a display case on a plinth, a skull on a velvet cushion, a brass label
    dx_, dy_ = -36.5, -1.0
    solid.box((dx_, dy_, 1.8), (3.0, 3.0, 3.6), "Walnut", bevel=0.15)
    solid.box((dx_, dy_, 3.7), (3.4, 3.4, 0.25), "GoldDark", bevel=0.06)
    solid.box((dx_, dy_, 0.15), (3.4, 3.4, 0.3), "WalnutDark", bevel=0.06)
    solid.box((dx_, dy_ - 1.55, 2.2), (1.6, 0.06, 0.6), "Brass")  # the label
    m.box((dx_, dy_, 4.0), (1.7, 1.7, 0.45), "Velvet", bevel=0.18)  # the cushion
    m.skull((dx_, dy_ - 0.05, 4.85), 1.3, "Ivory", rz=200, rx=-6, detail="max")
    for ex in (-1.45, 1.45):  # the case's brass corner posts and lid frame
        for ey in (-1.45, 1.45):
            solid.cyl((dx_ + ex, dy_ + ey, 5.4), 0.07, 3.2, "Brass", seg=6)
    solid.box((dx_, dy_, 7.05), (3.1, 3.1, 0.15), "Brass")
    glass.box((dx_, dy_, 5.4), (2.85, 2.85, 3.2), "Glass")
    # a stray bone under the bench (somebody's missing it)
    bone(m, (-42.5, -15.0, 0.3), (-39.6, -14.2, 0.3))
    # a brass ring chandelier with frosted tulip shades, flush under the ceiling over the spawn
    # rug (its bottom stays above 24, the jump headroom)
    ccx, ccy, cz = 0, 5, 24.5
    for k in range(12):
        a = math.radians(k * 30)
        m.box((ccx + math.sin(a) * 3.0, ccy + math.cos(a) * 3.0, cz), (1.65, 0.25, 0.25), "Brass",
              rz=-math.degrees(a))
    for k in range(6):
        a = math.radians(k * 60 + 15)
        px_, py_ = ccx + math.sin(a) * 3.0, ccy + math.cos(a) * 3.0
        m.cyl((px_, py_, cz + 0.2), 0.16, 0.2, "Brass", seg=8)
        glow_mesh(m).cyl((px_, py_, cz + 0.6), 0.2, 0.65, "Cream", seg=12, r2=0.42)
    for k in range(3):
        a = math.radians(k * 120)
        m.cyl((ccx + math.sin(a) * 1.5, ccy + math.cos(a) * 1.5, cz + 0.55), 0.05, 1.0, "Black", seg=4)
    m.cyl((ccx, ccy, cz + 1.2), 1.0, 0.25, "GoldDark", seg=16)  # the ceiling rose
    m.sphere((ccx, ccy, cz + 0.6), 0.45, "Brass", seg=12, sz=0.8)  # the hub
    # the gift shop's top shelf: pyramid snow globes and a SALE tag
    y = -D + IN
    for k, xx in enumerate((20, 24.5, 29, 33.5, 38, 42.5)):
        m.cyl((xx, y + 1.4, 12.0), 0.55, 0.3, "WalnutDark", seg=10)
        glass.sphere((xx, y + 1.4, 12.75), 0.65, "Glass", seg=14)
        m.cyl((xx, y + 1.4, 12.5), 0.36, 0.45, "CardYellow", seg=4, r2=0.02, rz=45 + k * 9)
    m.box((46.5, y + 3.0, 10.6), (1.4, 0.06, 0.9), "Velvet", ry=14)
    m.cyl((46.2, y + 2.95, 11.3), 0.02, 0.6, "Paper", seg=4)


def eerie_foyer(m, solid, W, D, H, IN):
    """Eerie, not Halloween (the user, 2026-11-24): a museum after closing - dust, cracked
    plaster, a stopped clock, a covered statue. No cobwebs, skulls-as-decor or candles."""
    # cracked plaster: patches of bare brick through the wallpaper
    for (cx, cz, w, h, wall) in ((-30, 19.5, 4.5, 3.2, "n"), (40, 12.0, 3.2, 2.6, "s"),
                                  (-14, 18.5, 3.6, 2.4, "w"), (9, 10.5, 2.8, 2.2, "e")):
        if wall in "ns":
            yy = (D - IN - 0.3) if wall == "n" else (-D + IN + 0.3)
            m.box((cx, yy, cz), (w, 0.12, h), "Brick")
            for r in range(3):
                m.box((cx, yy + (-0.07 if wall == "n" else 0.07), cz - h / 2 + 0.6 + r * 0.9), (w - 0.2, 0.04, 0.12), "BrickDark")
        else:
            xx = (-W + IN + 0.3) if wall == "w" else (W - IN - 0.3)
            m.box((xx, cx, cz), (0.12, w, h), "Brick")
            for r in range(3):
                m.box((xx + (0.07 if wall == "w" else -0.07), cx, cz - h / 2 + 0.6 + r * 0.9), (0.04, w - 0.2, 0.12), "BrickDark")
    # banker's lamps on the ticket desk and the gift counter
    bankers_lamp(solid, -29, 6.8, 4.1)
    bankers_lamp(solid, 41.5, 11.8, 4.1, rz=20)
    # a grandfather clock on the north wall, stopped at midnight
    y = D - IN - 1.4
    solid.box((10, y, 6.5), (3.0, 2.4, 13), "WalnutDark", bevel=0.15)
    solid.box((10, y, 13.6), (3.6, 2.6, 1.2), "Walnut", bevel=0.15)
    solid.cyl((10, y - 1.25, 11.0), 1.15, 0.15, "Gold", seg=20, axis="Y")
    solid.cyl((10, y - 1.33, 11.0), 0.95, 0.06, "ClockFace", seg=20, axis="Y")
    solid.box((10, y - 1.4, 11.4), (0.12, 0.05, 0.8), "Black")  # both hands up: midnight
    solid.box((10.08, y - 1.42, 11.3), (0.1, 0.05, 0.6), "Black")
    solid.box((10, y - 1.22, 6.0), (1.8, 0.1, 6.0), "Glass")  # pendulum window
    solid.cyl((10, y - 1.1, 4.0), 0.5, 0.1, "Brass", seg=12, axis="Y")
    solid.box((10, y - 1.1, 6.2), (0.1, 0.1, 4.2), "Brass")
    # THE FOUNDER: a marble bust of a skeleton on a fluted column, a laurel wreath on its brow,
    # turned to look across the Foyer (it replaced a covered statue that read as nothing,
    # the user 2026-11-24)
    bx_, by_ = -47.5, 13.5
    solid.box((bx_, by_, 0.3), (3.4, 3.4, 0.6), "Marble", bevel=0.1)  # plinth
    solid.box((bx_, by_, 0.75), (2.9, 2.9, 0.3), "MarbleVein", bevel=0.08)
    solid.cyl((bx_, by_, 3.4), 1.05, 5.0, "Marble", seg=20)  # the column
    for k in range(12):  # flutes
        a = 2 * math.pi * k / 12
        solid.rod((bx_ + math.cos(a) * 1.02, by_ + math.sin(a) * 1.02, 1.1),
                  (bx_ + math.cos(a) * 1.02, by_ + math.sin(a) * 1.02, 5.7), 0.09, "MarbleVein", seg=4)
    solid.cyl((bx_, by_, 6.05), 1.35, 0.3, "MarbleVein", seg=20)
    solid.box((bx_, by_, 6.4), (3.0, 3.0, 0.4), "Marble", bevel=0.08)  # the capital
    # the bust: a round socle, shoulders draped in a marble toga (a classical bust, worn by a
    # skeleton), the neck bones rising out of it, the skull
    solid.cyl((bx_, by_, 6.85), 0.8, 0.5, "Marble", seg=20, r2=0.55)
    t = bmesh.new()  # the draped shoulders: half a squashed ball, cut flat underneath
    bmesh.ops.create_uvsphere(t, u_segments=24, v_segments=12, radius=1.0)
    bmesh.ops.delete(t, geom=[v for v in t.verts if v.co.z < -0.05], context="VERTS")
    solid._commit(t, "Marble", Matrix.Translation((bx_, by_, 7.1)) @ Matrix.Diagonal((0.85, 1.55, 1.05, 1)))
    solid.cyl((bx_ + 0.62, by_ - 0.75, 7.75), 0.22, 0.12, "Gold", seg=12, axis="X")  # the toga's brooch
    solid.sphere((bx_ + 0.7, by_ - 0.75, 7.75), 0.1, "GoldDark", seg=8)
    for k in range(3):  # neck bones rising out of the drape
        solid.cyl((bx_, by_, 8.15 + k * 0.32), 0.27 - k * 0.02, 0.2, "Marble", seg=12)
        solid.cyl((bx_, by_, 8.31 + k * 0.32), 0.15, 0.12, "MarbleVein", seg=10)
    solid.skull((bx_ + 0.05, by_, 9.55), 2.1, "Marble", rz=90, rx=-4, socket="MarbleVein", detail="max")
    # the laurel wreath round its crown: a band with two rows of leaves sweeping forward to meet
    # over the brow
    for k in range(20):
        a = 2 * math.pi * k / 20
        nxt = 2 * math.pi * (k + 1) / 20
        p0 = Vector((bx_ + math.cos(a) * 0.9, by_ + math.sin(a) * 0.98, 10.15))
        p1 = Vector((bx_ + math.cos(nxt) * 0.9, by_ + math.sin(nxt) * 0.98, 10.15))
        solid.rod(p0, p1, 0.03, "GoldDark", seg=4)
        if abs(math.sin(a)) < 0.2 and math.cos(a) > 0:
            continue  # the two sprays don't quite meet over the brow
        # leaves lie along the band, tips toward the front on both sides, standing up a little
        toward = math.degrees(a) + (90 if math.sin(a) < 0 else -90)
        leaf(solid, tuple(p0), toward, 0.62, 0.24, -30, "Gold")
    # the plaque stands off the column on two pins: the flutes reach 1.11 out, the plaque
    # starts at 1.17 (it used to sit at 1.05 and the flutes poked through, the user 2026-11-24)
    solid.box((bx_ + 1.21, by_, 4.3), (0.08, 2.1, 0.7), "Brass", bevel=0.02)
    for sy in (-0.75, 0.75):
        solid.cyl((bx_ + 1.1, by_ + sy, 4.3), 0.05, 0.14, "GoldDark", seg=8, axis="X")
    sign_face("FounderPlaque", ["THE FOUNDER"], (bx_ + 1.26, by_, 4.3), (1, 0, 0), (0, 0, 1), 1.9, 0.5, "brass")
    # a knocked-over rope post lying across the runner (comedy)
    m.cyl((-4.0, -12.5, 0.45), 0.22, 3.4, "Brass", seg=10, axis="X", rz=20)
    m.cyl((-5.6, -13.1, 0.9), 0.9, 0.3, "Brass", seg=14, axis="X", rz=20)
    m.sphere((-2.3, -11.9, 0.45), 0.45, "Gold", seg=10)
    # loose, warped floorboards (visual only; the walkable floor stays flat)
    for (bx, by, rz) in ((-31, -7, 0), (-31, 14, 0), (44, -9, 0)):
        m.box((bx, by, 0.14), (3.0, 0.9, 0.12), "Walnut", rz=rz, ry=3)
    # a moth-eaten hole in the runner
    m.cyl((3.5, -15.0, 0.19), 0.9, 0.03, "Parquet", seg=10)
    m.cyl((4.4, -14.6, 0.19), 0.5, 0.03, "Parquet", seg=8)



# ------------------------------------------------------------------ THE ROMAN BATHS
# (the user, 2026-11-24: "the room that was called the spa... doesn't make sense to have a spa in
# a museum... the water room or something... super high quality... more museum themed")
# The old Bone Spa becomes a museum gallery: an excavated Roman bath house, rebuilt indoors.
# Plan box (40, 330, 190, 120) -> 95 x 60 studs, centre plan (135, 390). Blender x = (px-135)/2,
# y = -(py-390)/2. Walls (inner faces): north y 29.5, south y -29.5, east x 47, west x -47.
# THE CALDARIUM (the old Sauna, plan 40,395,55,55): the SW corner block x -47.5..-20, y -30..-2.5,
# its greybox walls on x -20 and y -2.5; the hall sees its outside as a temple front.
# Openings: north door to the Cafe x -13.5..-1.5; east (swing) door to the Foyer y -17.5..-5.5;
# the Caldarium door on x -20, y -23.5..-11.5. All 24 high.
# THE GREAT BATH (the old tub inset, plan 130,370,40,40): x -2.5..17.5, y -10..10, floor -3; steps
# down on its west side over the greybox ramp (x -2.5..2.5, y -6..6, 0 at the west end).
# HEIGHT: the hall's ceiling goes up to 34 for a coffered barrel vault (MuseumLayout must match:
# ceiling 34). Nothing hangs below 24 (jump headroom); the Caldarium keeps its 24 ceiling.
BATHS = {
    "box": (40, 330, 190, 120), "ceiling": 34,
    "candles": [(20, 26.5, 4.5), (-33.75, -16.25, 6.0), (30, -22, 5.0)],
}


def lathe(m, c, profile, colour, seg=18, M=None):
    """A turned shape (a vase, a basin): profile [(radius, z)] bottom to top, revolved about Z."""
    t = bmesh.new()
    rings = []
    for r, z in profile:
        if r < 1e-4:
            rings.append([t.verts.new((0, 0, z))])
            continue
        rings.append([t.verts.new((r * math.cos(2 * math.pi * k / seg), r * math.sin(2 * math.pi * k / seg), z))
                      for k in range(seg)])
    for a, b in zip(rings, rings[1:]):
        if len(a) == 1 and len(b) == 1:
            continue
        if len(a) == 1:
            for k in range(seg):
                t.faces.new((a[0], b[k], b[(k + 1) % seg]))
        elif len(b) == 1:
            for k in range(seg):
                t.faces.new((a[(k + 1) % seg], a[k], b[0]))
        else:
            for k in range(seg):
                t.faces.new((a[k], a[(k + 1) % seg], b[(k + 1) % seg], b[k]))
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    m._commit(t, colour, Matrix.Translation(Vector(c)) @ (M or Matrix.Identity(4)))


def sweep(m, pts, radii, colour, seg=10, squash=1.0):
    """An organic tube: rings of `radii` along the curve `pts` (a body, a limb), ends closed.
    `squash` flattens the rings sideways (a dolphin's body is deeper than it is wide)."""
    pts = [Vector(p) for p in pts]
    t = bmesh.new()
    ref = Vector((0, 1, 0))
    rings = []
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        side = d.cross(ref)
        if side.length < 1e-4:
            side = d.cross(Vector((1, 0, 0)))
        side.normalize()
        up = side.cross(d).normalized()
        r = radii[i]
        rings.append([t.verts.new(p + side * (r * squash * math.cos(2 * math.pi * k / seg))
                                  + up * (r * math.sin(2 * math.pi * k / seg))) for k in range(seg)])
    for a, b in zip(rings, rings[1:]):
        for k in range(seg):
            t.faces.new((a[k], a[(k + 1) % seg], b[(k + 1) % seg], b[k]))
    t.faces.new(list(reversed(rings[0])))
    t.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    m._commit(t, colour, Matrix.Identity(4))


def fluted_column(m, x, y, z0, h, r, colour, flute_colour, flutes=16, top=None):
    """A Roman column shaft: a slight taper, flutes cut as raised fillets between them.
    `top` (seed) breaks it off with a jagged top instead of a flat one."""
    m.cyl((x, y, z0 + h / 2), r, h, colour, seg=flutes * 2, r2=r * 0.92)
    for k in range(flutes):
        a = 2 * math.pi * (k + 0.5) / flutes
        ca, sa = math.cos(a), math.sin(a)
        m.rod((x + ca * r * 0.99, y + sa * r * 0.99, z0 + 0.4),
              (x + ca * r * 0.91, y + sa * r * 0.91, z0 + h - (0.4 if top is None else 0.9)), 0.07, flute_colour, seg=4)
    if top is not None:  # broken: a jagged cap of stone shards
        for k in range(7):
            a = 2 * math.pi * k / 7 + top
            hh = 0.35 + 0.5 * abs(math.sin(top * 3 + k * 1.7))
            m.box((x + math.cos(a) * r * 0.45, y + math.sin(a) * r * 0.45, z0 + h + hh / 2 - 0.05),
                  (r * 0.85, r * 0.6, hh), colour, rz=math.degrees(a) + 20, rx=8 * math.sin(k + top))


def tuscan_capital(m, x, y, z, r, colour, dark):
    """The Roman (Tuscan) capital and base: a ring, a cushion (echinus), a square slab (abacus)."""
    m.cyl((x, y, z + 0.15), r * 1.02, 0.3, dark, seg=24)
    m.cyl((x, y, z + 0.55), r * 1.0, 0.5, colour, seg=24, r2=r * 1.32)
    m.box((x, y, z + 1.05), (r * 2.9, r * 2.9, 0.5), colour, bevel=0.06)


def column_base(m, x, y, r, colour, dark):
    m.box((x, y, 0.25), (r * 2.9, r * 2.9, 0.5), dark, bevel=0.06)  # plinth
    m.cyl((x, y, 0.7), r * 1.3, 0.4, colour, seg=24, r2=r * 1.05)  # torus-ish moulding
    m.cyl((x, y, 1.0), r * 1.05, 0.2, dark, seg=24)


def marble_bust(solid, bx_, by_, rz, wreath=True):
    """A marble skeleton 'emperor' on a herm pillar, laurel on its brow (the Foyer's Founder,
    as a Roman piece). rz turns it to face its room (0 = facing -Y)."""
    R = Matrix.Translation((bx_, by_, 0)) @ Matrix.Rotation(math.radians(rz), 4, "Z")
    def at(x, y, z):
        return tuple(R @ Vector((x, y, z)))
    solid.box(at(0, 0, 0.3), (3.0, 3.0, 0.6), "Marble", bevel=0.1, rz=rz)
    solid.box(at(0, 0, 3.6), (2.0, 2.0, 6.0), "Marble", bevel=0.08, rz=rz)  # the herm: a square pillar
    solid.box(at(0, -1.02, 3.9), (1.3, 0.05, 3.6), "MarbleVein", rz=rz)  # its sunk front panel
    solid.box(at(0, 0, 6.75), (2.5, 2.5, 0.3), "MarbleVein", bevel=0.06, rz=rz)
    solid.cyl(at(0, 0, 7.15), 0.8, 0.5, "Marble", seg=20, r2=0.55)
    t = bmesh.new()  # the draped shoulders
    bmesh.ops.create_uvsphere(t, u_segments=24, v_segments=12, radius=1.0)
    bmesh.ops.delete(t, geom=[v for v in t.verts if v.co.z < -0.05], context="VERTS")
    solid._commit(t, "Marble", Matrix.Translation(at(0, 0, 7.4)) @ Matrix.Rotation(math.radians(rz), 4, "Z")
                  @ Matrix.Diagonal((1.55, 0.85, 1.05, 1)))
    # the toga's folds: three ridges sweeping over the left shoulder
    for k in range(3):
        solid.rod(at(-1.2 + k * 0.35, -0.55, 7.55 + k * 0.12), at(0.4 + k * 0.3, -0.75, 8.2 - k * 0.05), 0.09,
                  "MarbleVein", seg=6)
    solid.sphere(at(0.75, -0.62, 8.0), 0.13, "GoldDark", seg=8)  # the brooch
    for k in range(3):  # neck bones
        solid.cyl(at(0, 0, 8.45 + k * 0.32), 0.27 - k * 0.02, 0.2, "Marble", seg=12)
        solid.cyl(at(0, 0, 8.61 + k * 0.32), 0.15, 0.12, "MarbleVein", seg=10)
    solid.skull(at(0, -0.05, 9.85), 2.1, "Marble", rz=rz, rx=-4, socket="MarbleVein", detail="max")
    if wreath:
        for k in range(20):
            a = 2 * math.pi * k / 20
            nxt = 2 * math.pi * (k + 1) / 20
            p0 = Vector(at(math.sin(a) * 0.98, -math.cos(a) * 0.9, 10.45))
            p1 = Vector(at(math.sin(nxt) * 0.98, -math.cos(nxt) * 0.9, 10.45))
            solid.rod(p0, p1, 0.03, "GoldDark", seg=4)
            if abs(math.sin(a)) < 0.2 and math.cos(a) > 0:
                continue  # the sprays part over the brow
            toward = math.degrees(math.atan2(-math.cos(a), math.sin(a))) + rz + (90 if math.sin(a) > 0 else -90)
            leaf(solid, tuple(p0), toward, 0.62, 0.24, -30, "Gold")


# the Pompeii floor mosaic (memento mori: a skeleton carrying two wine jugs, after the real one
# from Pompeii), drawn tile by tile like the original: a black figure on a pale ground.
# X bone, R jug, O jug highlight, . ground
MOSAIC = [
    "........XXXXXXXX........",
    ".......XXXXXXXXXX.......",
    "......XXXXXXXXXXXX......",
    "......XX..XXXX..XX......",
    "......XX..XXXX..XX......",
    "......XXXXX..XXXXX......",
    ".......XXXXXXXXXX.......",
    ".......X.X.XX.X.X.......",
    "........XXXXXXXX........",
    "..........XXXX..........",
    "....XXXXXXXXXXXXXXXX....",
    "...XX....X.XX.X....XX...",
    "...X.....XXXXXX.....X...",
    "..XX.....X.XX.X.....XX..",
    "..X......XXXXXX......X..",
    ".XX.......XXXX.......XX.",
    ".RRRR......XX......RRRR.",
    "O.RR.....XXXXXX.....RR.O",
    "ORRRR...XX.XX.XX...RRRRO",
    "ORRRRR..XXXXXXXX..RRRRRO",
    ".RRRRR...X....X...RRRRR.",
    "..RRR....X....X....RRR..",
    ".........X....X.........",
    "........XX....XX........",
    "........X......X........",
    ".......XX......XX.......",
]


def mosaic(m, cx, cy, z, tile=0.4):
    """A Roman floor mosaic: a ground of tesserae, a black rim, a checked red-and-black band and
    an ochre line round it, and the skeleton with its jugs in the middle. Every tessera is its
    own little tile (top and sides only) over a grout slab, so it reads as a mosaic, not a print."""
    n = 32
    half = n * tile / 2
    m.box((cx, cy, z + 0.02), (n * tile + 0.3, n * tile + 0.3, 0.04), "TravertineDark")  # grout
    fig_w, fig_h = len(MOSAIC[0]), len(MOSAIC)
    ox, oy = (n - fig_w) // 2, (n - fig_h) // 2
    for i in range(n):
        for j in range(n):
            ring = min(i, j, n - 1 - i, n - 1 - j)
            if ring == 0:
                colour = "Black"
            elif ring == 1:
                colour = "TileRed" if (i + j) % 2 else "Black"
            elif ring == 2:
                colour = "Ochre"
            else:
                colour = "Cream"
                fi, fj = i - ox, (n - 1 - j) - oy  # row 0 of the drawing is the top (north)
                if 0 <= fi < fig_w and 0 <= fj < fig_h:
                    colour = {"X": "Black", "R": "TileRed", "O": "Ochre"}.get(MOSAIC[fj][fi], "Cream")
            jitter = 0.025 * math.sin(i * 12.9898 + j * 78.233)
            t_ = bmesh.new()
            bmesh.ops.create_cube(t_, size=1.0)
            bmesh.ops.delete(t_, geom=[f for f in t_.faces if f.normal.z < -0.5], context="FACES")
            bmesh.ops.scale(t_, vec=Vector((tile * 0.86, tile * 0.86, 0.05)), verts=t_.verts)
            m._commit(t_, colour, Matrix.Translation((cx - half + (i + 0.5) * tile + jitter,
                                                      cy - half + (j + 0.5) * tile - jitter, z + 0.06))
                      @ Matrix.Rotation(jitter * 0.7, 4, "Z"))


def dolphin(m, base, face_deg, scale=1.0):
    """A bronze fountain dolphin standing on its head, tail curled up over its back - the classic
    Roman fountain figure. Built in its own frame (u: the way its back bows, v: sideways, w: up)
    with its snout at `base`, then turned by face_deg; seen side-on along v it is in profile."""
    R = (Matrix.Translation(Vector(base)) @ Matrix.Rotation(math.radians(face_deg), 4, "Z")
         @ Matrix.Diagonal((scale, scale, scale, 1)))
    spine = [(0.0, 0.0), (0.05, 0.25), (0.15, 0.55), (0.3, 0.95), (0.42, 1.45), (0.45, 1.95),
             (0.35, 2.45), (0.1, 2.85), (-0.25, 3.1), (-0.6, 3.15), (-0.85, 3.05)]
    radii = [0.08, 0.17, 0.33, 0.46, 0.55, 0.55, 0.48, 0.36, 0.24, 0.14, 0.1]
    sweep(m, [tuple(R @ Vector((u, 0, w))) for u, w in spine], [r * scale for r in radii], "Verdigris",
          seg=14, squash=0.85)

    def plane(origin, ex, ey):
        """A local frame for a fin: its outline's x along ex, y along ey (in the dolphin's own
        u, v, w), its thickness across them."""
        ex = Vector(ex).normalized()
        ey = (Vector(ey) - ex * ex.dot(Vector(ey))).normalized()
        ez = ex.cross(ey)
        B = Matrix((ex, ey, ez)).transposed().to_4x4()
        return R @ Matrix.Translation(origin) @ B
    # the dorsal fin, on the outside of the bow, swept back toward the tail
    m.blade([(-0.15, -0.35), (0.35, 0.05), (0.62, 0.6), (0.3, 0.38), (-0.05, 0.42)], 0.07, "Verdigris",
            plane((0.92, 0, 1.95), (1, 0, 0), (0, 0, 1)))
    # the tail flukes: a crescent spread sideways at the end of the tail
    m.blade([(0, 0), (-0.35, 0.25), (-0.78, 0.62), (-0.58, 0.16), (-0.62, 0), (-0.58, -0.16),
             (-0.78, -0.62), (-0.35, -0.25)], 0.07, "Verdigris", plane((-0.8, 0, 3.05), (1, 0, -0.2), (0, 0.6, 1)))
    # the flippers, out to each side behind the head
    for s in (-1, 1):
        m.blade([(0, -0.15), (0.55, -0.05), (0.78, 0.18), (0.3, 0.16), (0, 0.12)], 0.06, "Verdigris",
                plane((0.12, s * 0.3, 0.85), (-0.25, s * 0.95, 0.2), (0, 0, 1)))
        # an eye, and the line of the mouth along the beak
        m.sphere(tuple(R @ Vector((0.16, s * 0.27, 0.62))), 0.07 * scale, "Black", seg=8)
        m.rod(R @ Vector((0.02, s * 0.1, 0.05)), R @ Vector((0.12, s * 0.2, 0.42)), 0.025 * scale, "Black", seg=4)


def amphora(m, x, y, z, rz=0.0, lie=0.0, colour="Terracotta"):
    """A Roman wine amphora: pointed toe, long belly, tall neck, two handles."""
    M = Matrix.Rotation(math.radians(rz), 4, "Z") @ Matrix.Rotation(math.radians(lie), 4, "Y")
    prof = [(0, 0), (0.12, 0.05), (0.14, 0.3), (0.35, 0.55), (0.62, 1.0), (0.72, 1.6), (0.66, 2.2),
            (0.42, 2.55), (0.2, 2.7), (0.17, 3.3), (0.22, 3.42), (0.16, 3.5), (0, 3.5)]
    lathe(m, (x, y, z), prof, colour, seg=16, M=M)
    for s in (-1, 1):
        a = M @ Vector((s * 0.2, 0, 3.2))
        b = M @ Vector((s * 0.48, 0, 3.15))
        c = M @ Vector((s * 0.5, 0, 2.6))
        o = Vector((x, y, z))
        m.rod(o + a, o + b, 0.06, colour, seg=6)
        m.rod(o + b, o + c, 0.06, colour, seg=6)


def strigil(m, x, y, z, rz):
    """A bronze strigil (the Romans' oil scraper): a handle and a curved spoon-blade."""
    M = Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(rz), 4, "Z")
    m.box(tuple(M @ Vector((0, 0, 0.04))), (0.12, 0.6, 0.08), "Verdigris", rz=rz)
    pts = []
    for k in range(9):
        a = math.radians(-10 + k * 14)
        pts.append(tuple(M @ Vector((math.sin(a) * 0.45 - 0.0, 0.3 + math.cos(a) * 0.1 + k * 0.07, 0.05 + math.sin(a) * 0.05))))
    sweep(m, pts, [0.05] * len(pts), "Verdigris", seg=6, squash=2.0)


def museum_bench(m, x, y, rz=0.0, z0=0.0):
    """A visitors' bench: a walnut frame and a buttoned velvet top. z0: the floor it stands on."""
    for s in (-1, 1):
        dx = math.cos(math.radians(rz)) * s * 3.1
        dy = math.sin(math.radians(rz)) * s * 3.1
        m.box((x + dx, y + dy, z0 + 0.8), (0.5, 1.8, 1.6), "WalnutDark", rz=rz, bevel=0.08)
    m.box((x, y, z0 + 1.75), (7.0, 2.0, 0.4), "Walnut", rz=rz, bevel=0.1)
    m.box((x, y, z0 + 2.1), (6.8, 1.8, 0.35), "Velvet", rz=rz, bevel=0.15)


def stanchion(m, x, y):
    m.cyl((x, y, 0.08), 0.5, 0.16, "Brass", seg=14)
    m.cyl((x, y, 1.6), 0.09, 3.0, "Brass", seg=8)
    m.sphere((x, y, 3.2), 0.2, "Gold", seg=10)


def rope(m, a, b, sag=0.6):
    a, b = Vector(a), Vector(b)
    prev = a
    for k in range(1, 9):
        t_ = k / 8
        p = a.lerp(b, t_) - Vector((0, 0, sag * 4 * t_ * (1 - t_)))
        m.rod(prev, p, 0.1, "Velvet", seg=6)
        prev = p


def lectern_sign(m, x, y, rz, key, lines, style="card", z0=0.0):
    """A slanted museum label on a brass stand, its words placed by the game (sign_face).
    z0: the floor it stands on (the Viking Hall's raised longhouse floor)."""
    R = Matrix.Translation((x, y, z0)) @ Matrix.Rotation(math.radians(rz), 4, "Z")
    m.cyl(tuple(R @ Vector((0, 0, 0.06))), 0.6, 0.12, "Brass", seg=14)
    m.cyl(tuple(R @ Vector((0, 0, 1.6))), 0.08, 3.0, "Brass", seg=8)
    tilt = 35
    M = R @ Matrix.Translation((0, 0, 3.25)) @ Matrix.Rotation(math.radians(-tilt), 4, "X")
    t = bmesh.new()
    bmesh.ops.create_cube(t, size=1.0)
    bmesh.ops.scale(t, vec=Vector((2.6, 1.7, 0.1)), verts=t.verts)
    m._commit(t, "WalnutDark", M)
    t = bmesh.new()
    bmesh.ops.create_cube(t, size=1.0)
    bmesh.ops.scale(t, vec=Vector((2.4, 1.5, 0.04)), verts=t.verts)
    m._commit(t, "Ink", M @ Matrix.Translation((0, 0, 0.06)))
    normal = (M.to_3x3() @ Vector((0, 0, 1))).normalized()
    up = -(M.to_3x3() @ Vector((0, 1, 0))).normalized()  # toward the card's high, far edge
    centre = M @ Vector((0, 0, 0.09))
    sign_face(key, lines, tuple(centre), tuple(normal), tuple(up), 2.3, 1.4, style)


def build_baths(coll, mat):
    W, D, H = 95 / 2, 60 / 2, 34
    IN = 0.5
    SPRING = 24  # where the vault springs (the jump headroom)
    CX0, CY1 = -20.0, -2.5  # the Caldarium block's east and north wall lines
    DOOR = 24
    north = ("x", D - IN, -1, -W + IN, W - IN)
    south = ("x", -D + IN, 1, CX0 + IN, W - IN)
    east = ("y", W - IN, -1, -D + IN, D - IN)
    west = ("y", -W + IN, 1, CY1 + IN, D - IN)
    open_n = [(-13.5, -1.5, 0, DOOR)]
    open_e = [(-17.5, -5.5, 0, DOOR)]
    hall_walls = [(north, open_n), (south, []), (east, open_e), (west, [])]

    # --- the hall's walls, painted like a Pompeii villa: a black dado, red panels framed in ochre
    #     between black pilaster strips, a black frieze, a travertine cornice the vault springs from
    sk = Mesh("Baths_Walls")
    tr = Mesh("Baths_Trim")
    for wall, ops in hall_walls:
        wall_band(sk, wall, 0, 4.5, 0.4, "Black", ops)
        wall_band(tr, wall, 0, 0.7, 0.55, "TravertineDark", ops)  # skirting
        wall_band(tr, wall, 4.5, 4.85, 0.5, "Ochre", ops)
        wall_band(sk, wall, 4.85, 17, 0.3, "PompeiiRed", ops)
        wall_band(tr, wall, 17, 17.3, 0.45, "Ochre", ops)
        wall_band(sk, wall, 17.3, 20, 0.35, "Black", ops)
        wall_band(tr, wall, 20, 21.5, 0.55, "TravertineDark", ops)
        wall_band(tr, wall, 21.5, 22.6, 0.8, "Travertine", ops)
        wall_band(tr, wall, 22.6, SPRING, 1.2, "Travertine", ops)
    # the frieze's dentils, and the panels: each bay between pilaster strips gets an ochre frame
    # and, in the middle, a little painted vignette of a leaping dolphin
    bays = []
    for wall, ops in hall_walls:
        axis, face, inward, u0, u1 = wall
        u = u0
        edges = [u0]
        while u + 9 < u1:
            u += 9
            edges.append(u)
        edges.append(u1)
        for k, e in enumerate(edges):
            if any(o[0] - 1.0 < e < o[1] + 1.0 for o in ops):
                continue
            d = face + inward * 0.4
            if axis == "x":
                sk.box((e, d, 10.9), (1.6, 0.25, 12.2), "Black")
            else:
                sk.box((d, e, 10.9), (0.25, 1.6, 12.2), "Black")
        for a, b in zip(edges, edges[1:]):
            if any(o[0] - 0.5 < b and o[1] + 0.5 > a for o in ops):
                continue
            bays.append((axis, face, inward, a, b))
        # dentils along the frieze
        u = u0 + 0.6
        while u < u1 - 0.4:
            if not any(o[0] - 0.4 < u < o[1] + 0.4 for o in ops):
                d = face + inward * 0.48
                if axis == "x":
                    tr.box((u, d, 19.4), (0.45, 0.3, 0.55), "Ochre")
                else:
                    tr.box((d, u, 19.4), (0.3, 0.45, 0.55), "Ochre")
            u += 0.95
    for axis, face, inward, a, b in bays:
        mid, w = (a + b) / 2, b - a - 1.6
        d = face + inward * 0.34
        def put(u, z, su, sz, colour, depth=0.04, off=0.0):
            if axis == "x":
                sk.box((u, d + inward * off, z), (su, depth, sz), colour)
            else:
                sk.box((d + inward * off, u, z), (depth, su, sz), colour)
        # the ochre frame line, inset in the panel. Each layer stands a clear 0.06 off the one under
        # it: at 0.02-0.04 apart the lines, the square and the dolphin flickered (the user,
        # 2026-11-25)
        x0, x1, z0, z1 = mid - w / 2 + 0.8, mid + w / 2 - 0.8, 6.2, 15.7
        put(mid, z0, x1 - x0, 0.14, "Ochre", off=0.04)
        put(mid, z1, x1 - x0, 0.14, "Ochre", off=0.04)
        put(x0, (z0 + z1) / 2, 0.14, z1 - z0, "Ochre", off=0.04)
        put(x1, (z0 + z1) / 2, 0.14, z1 - z0, "Ochre", off=0.04)
        # the vignette: a small black square framed in ochre, a dolphin leaping across it
        put(mid, 11.0, 2.9, 2.6, "Ochre", off=0.1)
        put(mid, 11.0, 2.6, 2.3, "Black", off=0.2)
        # beak, melon, back, dorsal fin, tail and flukes, belly, flipper, jaw; bent into a leap
        pts = [(1.0, 0.04), (0.86, 0.12), (0.72, 0.22), (0.45, 0.3), (0.25, 0.33), (0.05, 0.66),
               (0.0, 0.34), (-0.4, 0.25), (-0.7, 0.1), (-0.84, 0.32), (-1.02, 0.36), (-0.9, 0.06),
               (-1.02, -0.22), (-0.84, -0.2), (-0.7, -0.02), (-0.4, -0.1), (0.0, -0.15), (0.3, -0.12),
               (0.2, -0.4), (0.5, -0.14), (0.7, -0.05), (0.86, 0.0)]
        pts = [(x * 1.15, (y + 0.28 * (1 - x * x) - 0.12) * 1.15) for x, y in pts]
        if axis == "x":
            M = Matrix.Translation((mid, d + inward * 0.3, 11.0)) @ Matrix.Rotation(math.radians(90), 4, "X")
            if inward < 0:
                M = M @ Matrix.Diagonal((-1, 1, 1, 1))
        else:
            M = Matrix.Translation((d + inward * 0.3, mid, 11.0)) @ Matrix.Rotation(math.radians(90), 4, "Z") \
                @ Matrix.Rotation(math.radians(90), 4, "X")
        sk.blade(pts, 0.04, "Cream", M)

    # --- the vault: a shallow coffered barrel vault, east-west, springing from the cornice, with
    #     a skylight along its crown (the moonlight comes in there)
    vt = Mesh("Baths_Vault")
    c_half = D - IN - 1.2  # the cornice's inner edge
    rise = H - 0.3 - SPRING
    Rr = (c_half ** 2 + rise ** 2) / (2 * rise)
    zc = SPRING + rise - Rr
    th = math.asin(c_half / Rr)
    N = 24
    x0, x1 = -W + IN, W - IN
    def arc(k):
        a = -th + 2 * th * k / N
        return Rr * math.sin(a), zc + Rr * math.cos(a), a
    SKY = 3.2  # half width of the skylight along the crown
    for k in range(N):
        ya, za, _ = arc(k)
        yb, zb, _ = arc(k + 1)
        if abs((ya + yb) / 2) < SKY:
            continue  # the skylight
        mid = Vector((0, (ya + yb) / 2, (za + zb) / 2))
        length = math.hypot(yb - ya, zb - za)
        ang = math.degrees(math.atan2(zb - za, yb - ya))
        vt.box(((x0 + x1) / 2, mid.y, mid.z + 0.25), (x1 - x0, length + 0.05, 0.3), "TravertineDark", rx=ang)
    # coffers: ribs across (every bay) and along (every 3rd joint), and a rosette in each coffer
    bay = (x1 - x0) / 10
    for k in range(N + 1):
        ya, za, a = arc(k)
        if k % 3 or abs(ya) < SKY - 0.2:
            continue
        vt.box(((x0 + x1) / 2, ya, za - 0.05), (x1 - x0, 0.55, 0.6), "Travertine", rx=-math.degrees(a))
    for b in range(11):
        xb = x0 + b * bay
        for k in range(N):
            ya, za, _ = arc(k)
            yb, zb, _ = arc(k + 1)
            if abs((ya + yb) / 2) < SKY:
                continue
            ang = math.degrees(math.atan2(zb - za, yb - ya))
            vt.box((xb, (ya + yb) / 2, (za + zb) / 2 - 0.05), (0.6, math.hypot(yb - ya, zb - za) + 0.06, 0.6),
                   "Travertine", rx=ang)
    for b in range(10):
        xm = x0 + (b + 0.5) * bay
        for k in range(1, N, 3):
            ya, za, a = arc(k + 0.5)
            if abs(ya) < SKY + 0.5:
                continue
            nrm = Vector((0, math.sin(a), math.cos(a)))
            M = Matrix.Translation((xm, ya, za)) @ Vector((0, 0, 1)).rotation_difference(-nrm).to_matrix().to_4x4()
            t = bmesh.new()
            bmesh.ops.create_cone(t, cap_ends=True, cap_tris=False, segments=12, radius1=0.75, radius2=0.45, depth=0.25)
            vt._commit(t, "Ochre", M)
    # the skylight: an iron-framed glass lantern along the crown
    gl = Mesh("Baths_Glass")
    ya, za, _ = arc(N // 2)
    zs = za - 0.1
    for s in (-1, 1):
        vt.box((0, s * SKY, zs - 0.2), (x1 - x0, 0.5, 0.9), "Travertine")
    gl.box((0, 0, zs + 0.15), (x1 - x0 - 1, 2 * SKY, 0.1), "Moon")
    xx = x0 + 2
    while xx < x1 - 1:
        vt.box((xx, 0, zs + 0.05), (0.18, 2 * SKY, 0.25), "Black")
        xx += 3.0
    vt.box((0, 0, zs + 0.05), (x1 - x0, 0.18, 0.25), "Black")
    # the vault's end walls (lunettes) over the east and west walls, above the cornice
    for xe, s in ((x0, 1), (x1, -1)):
        prev = None
        for k in range(N + 1):
            ya, za, _ = arc(k)
            if prev:
                py, pz = prev
                yy, h = (py + ya) / 2, max(pz, za) - SPRING
                vt.box((xe + s * 0.15, yy, SPRING + h / 2), (0.3, abs(ya - py) + 0.05, h), "Travertine")
            prev = (ya, za)

    # --- the floor: big worn travertine flags, the Great Bath's coping, the mosaic
    fl = Mesh("Baths_Floor")
    T = 0.05
    PX0, PX1, PY0, PY1 = -2.5, 17.5, -10, 10  # the bath (greybox pit lines)
    rects = [(-W + IN, W - IN, PY1, D - IN), (CX0 + IN, W - IN, -D + IN, PY0), (-W + IN, PX0, CY1 + IN, PY1),
             (CX0 + IN, PX0, PY0, CY1 + IN), (PX1, W - IN, PY0, PY1)]
    for ax0, ax1, ay0, ay1 in rects:
        fl.box(((ax0 + ax1) / 2, (ay0 + ay1) / 2, T / 2), (ax1 - ax0, ay1 - ay0, T), "TravertineDark")
        # the joints between flags, staggered course by course
        yy, row = ay0 + 4, 0
        while yy < ay1 - 0.2:
            fl.box(((ax0 + ax1) / 2, yy, T + 0.005), (ax1 - ax0, 0.1, 0.012), "Black")
            yy += 4
        yy, row = ay0, 0
        while yy < ay1 - 0.2:
            top = min(yy + 4, ay1)
            xx = ax0 + (2.5 if row % 2 else 0.5) + 2.5
            while xx < ax1 - 0.3:
                fl.box((xx, (yy + top) / 2, T + 0.005), (0.1, top - yy, 0.012), "Black")
                xx += 5
            yy, row = yy + 4, row + 1
    # the coping round the bath: broad travertine slabs, a rounded lip over the water
    for (cx_, cy_, sx, sy) in (((PX0 + PX1) / 2, PY1 + 0.9, PX1 - PX0 + 3.6, 1.8),
                               ((PX0 + PX1) / 2, PY0 - 0.9, PX1 - PX0 + 3.6, 1.8),
                               (PX0 - 0.9, 0, 1.8, PY1 - PY0), (PX1 + 0.9, 0, 1.8, PY1 - PY0)):
        fl.box((cx_, cy_, 0.09), (sx, sy, 0.14), "Travertine", bevel=0.04)
    pool = Mesh("Baths_Pool")
    for (cx_, cy_, sx, sy, ax) in (((PX0 + PX1) / 2, PY1 - 0.5, PX1 - PX0, 0.3, "y"),
                                   ((PX0 + PX1) / 2, PY0 + 0.5, PX1 - PX0, 0.3, "y"),
                                   (PX1 - 0.5, 0, 0.3, PY1 - PY0, "x")):
        pool.box((cx_, cy_, -0.12), (sx + 0.4, sy + 0.4, 0.24), "Travertine", bevel=0.08)  # the lip
    # the bath's lining: dark green tiles in courses, a band of red tiles at the waterline
    I0, I1, J0, J1 = PX0 + 0.5, PX1 - 0.5, PY0 + 0.5, PY1 - 0.5
    for z0, z1, colour in ((-3, -1.0, "BathWaterDeep"), (-1.0, -0.6, "TileRed"), (-0.6, -0.25, "BathWaterDeep")):
        zc_, hz = (z0 + z1) / 2, z1 - z0
        pool.box(((I0 + I1) / 2, J1 - 0.1, zc_), (I1 - I0, 0.2, hz), colour)
        pool.box(((I0 + I1) / 2, J0 + 0.1, zc_), (I1 - I0, 0.2, hz), colour)
        pool.box((I1 - 0.1, 0, zc_), (0.2, J1 - J0, hz), colour)
        for ya_, yb_ in ((J0, -6.5), (6.5, J1)):  # the west side, open where the steps come down
            pool.box((I0 + 0.1, (ya_ + yb_) / 2, zc_), (0.2, yb_ - ya_, hz), colour)
    pool.box(((I0 + I1) / 2, 0, -3 + 0.03), (I1 - I0, J1 - J0, 0.06), "BathWaterDeep")
    gx = I0 + 1.5
    while gx < I1:
        pool.box((gx, 0, -3 + 0.065), (0.08, J1 - J0, 0.01), "Verdigris")
        gx += 1.5
    gy = J0 + 1.5
    while gy < J1:
        pool.box(((I0 + I1) / 2, gy, -3 + 0.065), (I1 - I0, 0.08, 0.01), "Verdigris")
        gy += 1.5
    # the steps down into the water, over the greybox ramp (x -2.5..2.5, y -6..6)
    for k in range(4):
        x_a, x_b = -2.5 + k * 1.25, -2.5 + (k + 1) * 1.25
        top = -0.75 * (k + 1) + 0.37
        pool.box(((x_a + x_b) / 2 + 0.6, 0, (top - 3) / 2), (x_b - x_a + 1.2, 12, top + 3), "Travertine", bevel=0.06)
        pool.box((x_a + 0.08, 0, top - 0.02), (0.16, 12.05, 0.08), "TravertineDark")  # worn nosing
    for s in (-1, 1):  # the steps' side walls
        pool.box((0.0, s * 6.25, -1.5), (5.0, 0.5, 3.0), "Travertine")
    # the water: a still dark green sheet; the game sets it see-through (MuseumLayout water)
    wt = Mesh("Baths_Water")
    wt.box(((I0 + I1) / 2 + 0.3, 0, -0.62), (I1 - I0 - 0.4, J1 - J0 - 0.4, 0.04), "BathWater")
    # the mosaic, north-west of the bath, roped off
    mo = Mesh("Baths_Mosaic")
    MX, MY = -15.0, 18.5
    mosaic(mo, MX, MY, T)
    ro = Mesh("Baths_Ropes")
    hs = 32 * 0.4 / 2 + 1.2  # the rope runs 1.2 outside the mosaic
    corners = [(MX - hs, MY - hs), (MX + hs, MY - hs), (MX + hs, MY + hs), (MX - hs, MY + hs)]
    for k, (sx_, sy_) in enumerate(corners):
        stanchion(ro, sx_, sy_)
        nx_, ny_ = corners[(k + 1) % 4]
        rope(ro, (sx_, sy_, 2.9), (nx_, ny_, 2.9))

    # --- columns round the bath: excavated, some whole, some broken off
    co = Mesh("Baths_Columns")
    for (cx_, cy_, h, broken) in ((-5.0, 12.8, 15.0, None), (20.0, 12.8, 9.5, 1.3),
                                  (-5.0, -12.8, 6.0, 0.4), (20.0, -12.8, 15.0, None)):
        column_base(co, cx_, cy_, 1.15, "Travertine", "TravertineDark")
        fluted_column(co, cx_, cy_, 1.1, h - 1.1, 1.15, "Travertine", "TravertineDark", top=broken)
        if broken is None:
            tuscan_capital(co, cx_, cy_, h, 1.15, "Travertine", "TravertineDark")
    # a fallen drum beside the broken column, half sunk in the floor
    co.cyl((23.2, 15.6, 0.7), 1.1, 2.4, "Travertine", seg=28, axis="X", rz=30)
    co.cyl((23.2, 15.6, 0.7), 1.12, 0.3, "TravertineDark", seg=28, axis="X", rz=30)

    # --- the fountain: a bronze dolphin over a marble basin on the bath's east edge, spouting
    #     into the water
    fo = Mesh("Baths_Fountain")
    fx_, fy_ = PX1 + 2.1, 0
    lathe(fo, (fx_, fy_, 0), [(1.2, 0), (1.25, 0.3), (0.8, 0.5), (0.6, 1.6), (0.75, 2.2), (1.6, 2.5),
                              (1.75, 3.05), (1.55, 3.1), (1.4, 2.7), (0, 2.7)], "Marble", seg=24)
    wt.cyl((fx_, fy_, 2.95), 1.45, 0.06, "BathWater", seg=24)
    # the dolphin stands on its snout on a rock in the basin, side-on to the hall, water
    # bubbling up round its beak
    fo.sphere((fx_, fy_, 2.85), 0.55, "TravertineDark", seg=10, sz=0.6)
    dolphin(fo, (fx_, fy_, 3.15), 90, scale=1.3)
    wt.cyl((fx_, fy_, 3.0), 0.75, 0.04, "Moon", seg=16)  # the foam round its snout
    # the basin spills into the bath through a bronze spout in its rim
    fo.rod((fx_ - 1.45, fy_, 2.95), (fx_ - 2.15, fy_, 2.88), 0.16, "Verdigris", seg=10, r2=0.12)
    fo.cyl((fx_ - 1.5, fy_, 2.95), 0.26, 0.2, "Verdigris", seg=10, axis="X")
    start = Vector((fx_ - 2.15, fy_, 2.88))
    prev = start
    for k in range(1, 11):
        t_ = k / 10
        p = start + Vector((-1.8 * t_, 0, 0.3 * t_ - (start.z + 0.6 + 0.3) * t_ * t_))
        wt.rod(prev, p, 0.12 - 0.04 * t_, "BathWater", seg=6)
        prev = p
    wt.cyl((prev.x, prev.y, -0.58), 0.6, 0.03, "Moon", seg=14)  # the splash ring
    wt.cyl((prev.x, prev.y, -0.57), 1.1, 0.02, "BathWater", seg=16)
    # the lead pipe that feeds it: along the floor to the east wall, up the wall, with flanged
    # joints and a bronze stopcock
    pp = Mesh("Baths_Pipes")
    pts = [(fx_ + 1.2, 0.4, 0.45), (W - IN - 1.0, 0.4, 0.45), (W - IN - 1.0, 0.4, 14.0)]
    for a, b in zip(pts, pts[1:]):
        pp.rod(a, b, 0.35, "Lead", seg=12)
    for k in range(1, 8):
        x_ = fx_ + 1.2 + k * (W - IN - 2.2 - fx_) / 8
        pp.cyl((x_, 0.4, 0.45), 0.48, 0.25, "Lead", seg=12, axis="X")
    for z_ in (3.0, 6.5, 10.0):
        pp.cyl((W - IN - 1.0, 0.4, z_), 0.48, 0.25, "Lead", seg=12)
        pp.box((W - IN - 0.55, 0.4, z_), (0.9, 0.5, 0.25), "Black")  # wall bracket
    pp.sphere((W - IN - 1.0, 0.4, 0.45), 0.5, "Lead", seg=12)  # the elbow
    vx = 32.0
    pp.cyl((vx, 0.4, 0.45), 0.55, 1.0, "Verdigris", seg=12, axis="X")
    pp.cyl((vx, 0.4, 1.4), 0.14, 1.4, "Verdigris", seg=8)
    pp.torus((vx, 0.4, 2.15), 0.5, 0.08, "Verdigris", axis="Z", seg=18, ring=6)  # the stopcock's wheel
    for k in range(4):
        a = math.radians(45 * k)
        pp.rod((vx + math.cos(a) * 0.45, 0.4 + math.sin(a) * 0.45, 2.15),
               (vx - math.cos(a) * 0.45, 0.4 - math.sin(a) * 0.45, 2.15), 0.04, "Verdigris", seg=4)

    # --- the Caldarium's outside, seen from the hall: a temple front in travertine ashlar
    fa = Mesh("Baths_Facade")
    fn_ = ("x", CY1 + IN, 1, -W + IN, CX0 + IN)  # its north face, facing the hall
    fe_ = ("y", CX0 + IN, 1, -D + IN, CY1 + IN)  # its east face, the door
    open_fe = [(-23.5, -11.5, 0, DOOR)]
    for wall, ops in ((fn_, []), (fe_, open_fe)):
        wall_band(fa, wall, 0, 1.2, 0.6, "TravertineDark", ops)
        wall_band(fa, wall, 1.2, SPRING, 0.35, "Travertine", ops)
        wall_band(fa, wall, SPRING, 26.5, 0.8, "Travertine", ops)  # the entablature
        wall_band(fa, wall, 26.5, H, 0.35, "TravertineDark", ops)
        axis, face, inward, u0, u1 = wall
        z_, row = 1.2, 0
        while z_ < SPRING - 0.5:  # ashlar courses
            zz = z_ + 1.8
            wall_band(fa, wall, zz - 0.06, zz + 0.06, 0.4, "TravertineDark", ops)
            u = u0 + (1.6 if row % 2 else 0.2) + 1.6
            while u < u1 - 0.3:
                if not any(o[0] - 0.3 < u < o[1] + 0.3 for o in ops):
                    d = face + inward * 0.38
                    if axis == "x":
                        fa.box((u, d, z_ + 0.9), (0.12, 0.06, 1.8), "TravertineDark")
                    else:
                        fa.box((d, u, z_ + 0.9), (0.06, 0.12, 1.8), "TravertineDark")
                u += 3.2
            z_, row = zz, row + 1
    # pilasters: at the corner and either side of the door
    def pilaster(axis, face, inward, u):
        d = face + inward * 0.75
        for (z0, z1, w_, dep, colour) in ((0, 1.6, 3.2, 1.7, "TravertineDark"), (1.6, 22.6, 2.4, 1.5, "Travertine"),
                                          (22.6, 24.0, 3.2, 1.9, "TravertineDark")):
            if axis == "x":
                fa.box((u, face + inward * dep / 2, (z0 + z1) / 2), (w_, dep, z1 - z0), colour, bevel=0.08)
            else:
                fa.box((face + inward * dep / 2, u, (z0 + z1) / 2), (dep, w_, z1 - z0), colour, bevel=0.08)
        for k in range(-1, 2):  # its flutes
            if axis == "x":
                fa.box((u + k * 0.6, d + inward * 0.76, 12.1), (0.16, 0.1, 19.0), "TravertineDark")
            else:
                fa.box((d + inward * 0.76, u + k * 0.6, 12.1), (0.1, 0.16, 19.0), "TravertineDark")
    for u in (-44.5, -32.0):
        pilaster(*fn_[:3], u)
    for u in (-27.8, -4.2):
        pilaster(*fe_[:3], u)
    # the door: a heavy travertine architrave with a keystone, and CALDARIUM cut in the frieze
    fx0 = CX0 + IN
    for y_ in (-24.4, -10.6):
        fa.box((fx0 + 0.7, y_, 11.6), (1.4, 1.8, 23.2), "Travertine", bevel=0.1)
    fa.box((fx0 + 0.75, -17.5, 23.6), (1.5, 15.6, 1.2), "Travertine", bevel=0.1)
    fa.box((fx0 + 0.95, -17.5, 23.6), (1.4, 1.6, 1.8), "TravertineDark", bevel=0.08)  # keystone
    fa.box((fx0 + 0.85, -17.5, 25.25), (0.12, 11.0, 1.7), "TravertineDark")  # the inscription panel
    sign_face("CaldariumSign", ["CALDARIUM"], (fx0 + 0.92, -17.5, 25.25), (1, 0, 0), (0, 0, 1), 10.4, 1.4, "brass")
    # the pediment above, a low triangle with a wreath in its middle, and the cornice
    py0, py1, pz0, pz1 = -27.5, -7.5, 26.5, 32.6
    fa.box((fx0 + 1.0, (py0 + py1) / 2, pz0 + 0.3), (2.0, py1 - py0 + 1.2, 0.6), "Travertine", bevel=0.06)
    # its triangle: a flat slab in the face's plane (local x -> world y, local y -> up)
    TRI = Matrix(((0, 0, 1, fx0 + 0.5), (1, 0, 0, (py0 + py1) / 2), (0, 1, 0, pz0 + 0.6), (0, 0, 0, 1)))
    fa.blade([(-(py1 - py0) / 2, 0), ((py1 - py0) / 2, 0), (0, pz1 - pz0 - 0.6)], 1.0, "Travertine", TRI)
    for s in (-1, 1):
        a, b = Vector((fx0 + 1.2, (py0 + py1) / 2 + s * ((py1 - py0) / 2 + 0.5), pz0 + 0.5)), \
            Vector((fx0 + 1.2, (py0 + py1) / 2, pz1 + 0.4))
        fa.rod(a, b, 0.45, "Travertine", seg=8)
    fa.cyl((fx0 + 1.05, (py0 + py1) / 2, 29.0), 1.25, 0.1, "TravertineDark", seg=28, axis="X")
    fa.torus((fx0 + 1.12, (py0 + py1) / 2, 29.0), 1.1, 0.16, "Gold", axis="X", seg=28, ring=8)  # a gilt wreath
    for k in range(16):  # its leaves, as little gilt bosses round the ring
        a = 2 * math.pi * k / 16
        fa.sphere((fx0 + 1.22, (py0 + py1) / 2 + math.cos(a) * 1.1, 29.0 + math.sin(a) * 1.1), 0.17, "GoldDark", seg=8, sz=0.7)
    # the busts either side of the door: two skeleton "emperors" on herms
    so = Mesh("Baths_Solid")
    marble_bust(so, fx0 + 3.5, -7.2, 90)
    marble_bust(so, fx0 + 3.5, -26.0, 90)

    # --- inside the Caldarium (the hot room): a terracotta floor over the hypocaust, marble
    #     veneer, red plaster, a cutaway showing the hot-air flue tiles, stone benches, the labrum
    ca = Mesh("Baths_Caldarium")
    cn = ("x", CY1 - IN, -1, -W + IN, CX0 - IN)
    cs = ("x", -D + IN, 1, -W + IN, CX0 - IN)
    cw = ("y", -W + IN, 1, -D + IN, CY1 - IN)
    ce = ("y", CX0 - IN, -1, -D + IN, CY1 - IN)
    c_walls = [(cn, []), (cs, []), (cw, []), (ce, open_fe)]
    CH = 24
    for wall, ops in c_walls:
        wall_band(ca, wall, 0, 0.8, 0.55, "TravertineDark", ops)
        wall_band(ca, wall, 0.8, 5.0, 0.35, "Marble", ops)
        wall_band(ca, wall, 5.0, 5.4, 0.45, "Ochre", ops)
        wall_band(ca, wall, 5.4, 21.0, 0.25, "Terracotta", ops)
        wall_band(ca, wall, 21.0, CH - 0.2, 0.7, "Travertine", ops)
    for wall, ops in c_walls:  # marble veneer joints
        axis, face, inward, u0, u1 = wall
        u = u0 + 2.2
        while u < u1 - 0.5:
            if not any(o[0] - 0.4 < u < o[1] + 0.4 for o in ops):
                d = face + inward * 0.37
                if axis == "x":
                    ca.box((u, d, 2.9), (0.08, 0.04, 4.1), "MarbleVein")
                else:
                    ca.box((d, u, 2.9), (0.04, 0.08, 4.1), "MarbleVein")
            u += 2.2
    # the painted walls: a black frieze under the cornice, and ochre-framed panels, each with a
    # small black lozenge in the middle (the hot room's plainer Pompeii style)
    for wall, ops in c_walls:
        wall_band(ca, wall, 18.6, 20.4, 0.32, "Black", ops)
        wall_band(ca, wall, 18.4, 18.6, 0.36, "Ochre", ops)
        axis, face, inward, u0, u1 = wall
        n_ = max(1, round((u1 - u0) / 6.6))
        step = (u1 - u0) / n_
        for k in range(n_):
            a, b = u0 + k * step + 0.9, u0 + (k + 1) * step - 0.9
            if any(o[0] - 0.5 < b and o[1] + 0.5 > a for o in ops):
                continue
            if wall is cw and k in (1, 2):
                continue  # the cutaway is here
            mid = (a + b) / 2
            d = face + inward * 0.27
            def put(u, z, su, sz, colour, off=0.0):
                if axis == "x":
                    ca.box((u, d + inward * off, z), (su, 0.04, sz), colour)
                else:
                    ca.box((d + inward * off, u, z), (0.04, su, sz), colour)
            put(mid, 6.6, b - a, 0.14, "Ochre")
            put(mid, 17.2, b - a, 0.14, "Ochre")
            put(a, 11.9, 0.14, 10.6, "Ochre")
            put(b, 11.9, 0.14, 10.6, "Ochre")
            # the lozenge: a black diamond framed in ochre
            for s_, colour, off in ((1.25, "Ochre", 0.02), (1.0, "Black", 0.05)):
                if axis == "x":
                    ca.box((mid, d + inward * off, 11.9), (s_, 0.04, s_), colour, ry=45)
                else:
                    ca.box((d + inward * off, mid, 11.9), (0.04, s_, s_), colour, rx=45)
    # the cutaway on the west wall: the plaster broken away round the box flue tiles (tubuli)
    # that carried the hot air up inside the walls, a jagged edge of plaster round it
    wx = -W + IN + 0.25
    for row in range(7):
        for col in range(6):
            yy = -21.0 + col * 1.5
            zz = 7.6 + row * 1.3
            ca.box((wx + 0.12, yy, zz), (0.3, 1.35, 1.15), "Terracotta", bevel=0.05)
            ca.box((wx + 0.28, yy, zz), (0.04, 0.7, 0.45), "BrickDark")  # the vent hole
    for k in range(18):  # chunks of the broken plaster edge, all round the hole
        a = 2 * math.pi * k / 18
        yy = -17.25 + math.cos(a) * 4.9
        zz = 11.5 + math.sin(a) * 5.0
        s = 0.8 + 0.4 * abs(math.sin(k * 2.3))
        # the plaster's own colour, standing a little proud of the tiles it broke away from
        ca.box((wx + 0.22, yy, zz), (0.3, s * 1.5, s * 1.1), "Terracotta", rx=math.degrees(a) + 25 * math.sin(k))
    # the floor: big terracotta tiles; a floor vent grille in the corner
    fl.box(((-W + IN + CX0 - IN) / 2, (-D + IN + CY1 - IN) / 2, T / 2), (CX0 - IN + W - IN, CY1 - IN + D - IN, T), "Terracotta")
    for k in range(1, 13):
        xg = -W + IN + k * 2.05
        if xg < CX0 - IN - 0.3:
            fl.box((xg, (-D + IN + CY1 - IN) / 2, T + 0.005), (0.1, CY1 - IN + D - IN, 0.012), "BrickDark")
        yg = -D + IN + k * 2.05
        if yg < CY1 - IN - 0.3:
            fl.box(((-W + IN + CX0 - IN) / 2, yg, T + 0.005), (CX0 - IN + W - IN, 0.1, 0.012), "BrickDark")
    for k in range(5):  # a floor vent grille, where the hot air came up
        fl.box((-38.0 + k * 0.45, -6.0, T + 0.02), (0.2, 2.2, 0.03), "Black")
    # stone benches along the west and south walls
    cp = Mesh("Baths_CaldariumProps")
    for (bx, by, sx, sy) in ((-44.6, -16.25, 2.8, 24.0), (-33.0, -27.1, 21.0, 2.8)):
        cp.box((bx, by, 0.9), (sx, sy, 1.8), "Travertine", bevel=0.1)
        cp.box((bx, by, 1.85), (sx + 0.3, sy + 0.3, 0.2), "Marble", bevel=0.05)
    # bath things left on the benches: folded linen, wooden clogs, a strigil on a ring, an oil flask
    for k, (bx, by, rz) in enumerate(((-44.6, -24.0, 5), (-44.6, -8.0, -8), (-38.0, -27.1, 90), (-30.0, -27.1, 84))):
        for layer in range(3 - k % 2):
            cp.box((bx, by, 2.08 + layer * 0.17), (1.7, 1.2, 0.16), "Paper" if layer % 2 == 0 else "Cream",
                   rz=rz + layer * 4, bevel=0.06)
    for s in (-1, 1):
        cp.box((-42.0 + s * 0.4, -5.6, 0.18), (0.55, 1.2, 0.25), "Walnut", rz=10 * s, bevel=0.08)
        cp.box((-42.0 + s * 0.4, -5.6, 0.36), (0.5, 0.4, 0.1), "WalnutDark", rz=10 * s)
    lathe(cp, (-44.4, -12.0, 2.0), [(0, 0), (0.28, 0.04), (0.38, 0.3), (0.3, 0.55), (0.1, 0.68), (0.09, 0.9),
                                     (0.16, 0.96), (0, 0.96)], "Terracotta", seg=14)
    cp.torus((-44.9, -14.2, 2.4), 0.3, 0.04, "Verdigris", axis="Z", seg=16, ring=6)
    strigil(cp, -44.6, -14.6, 2.0, 70)
    # the labrum: a broad marble basin on a fluted stem, a little water in it
    lx, ly = -32.5, -14.5
    lathe(cp, (lx, ly, 0), [(1.3, 0), (1.3, 0.4), (0.7, 0.6), (0.55, 2.4), (0.75, 2.8), (2.4, 3.3),
                            (2.55, 3.7), (2.35, 3.75), (2.1, 3.45), (0, 3.4)], "Marble", seg=28)
    for k in range(12):
        a = 2 * math.pi * k / 12
        cp.rod((lx + math.cos(a) * 0.57, ly + math.sin(a) * 0.57, 0.7),
               (lx + math.cos(a) * 0.57, ly + math.sin(a) * 0.57, 2.35), 0.06, "MarbleVein", seg=4)
    wt.cyl((lx, ly, 3.55), 2.15, 0.05, "BathWater", seg=28)
    # a bronze brazier (cold), for the steam
    bz = (-25.0, -21.5)
    lathe(cp, (bz[0], bz[1], 0), [(0.2, 0), (0.2, 2.6), (1.2, 2.8), (1.4, 3.4), (1.2, 3.45), (0, 3.1)], "Verdigris", seg=16)
    for k in range(3):
        a = 2 * math.pi * k / 3
        cp.rod((bz[0] + math.cos(a) * 1.1, bz[1] + math.sin(a) * 1.1, 0), (bz[0] + math.cos(a) * 0.3,
               bz[1] + math.sin(a) * 0.3, 2.5), 0.09, "Verdigris", seg=6)
        cp.sphere((bz[0] + math.cos(a) * 1.15, bz[1] + math.sin(a) * 1.15, 0.12), 0.18, "Verdigris", seg=8)
    for k in range(6):  # a few dark coals
        a = 2 * math.pi * k / 6
        cp.sphere((bz[0] + math.cos(a) * 0.5, bz[1] + math.sin(a) * 0.5, 3.25), 0.28, "Black", seg=8)
    # its flat ceiling: travertine, painted coffers (nothing may hang below 24)
    ca.box(((-W + IN + CX0 - IN) / 2, (-D + IN + CY1 - IN) / 2, CH - 0.12), (CX0 - IN + W - IN, CY1 - IN + D - IN, 0.2), "Travertine")
    for k in range(1, 6):
        xg = -W + IN + k * (CX0 - IN + W - IN) / 6
        ca.box((xg, (-D + IN + CY1 - IN) / 2, CH - 0.24), (0.4, CY1 - IN + D - IN, 0.04), "Ochre")
        yg = -D + IN + k * (CY1 - IN + D - IN) / 6
        ca.box(((-W + IN + CX0 - IN) / 2, yg, CH - 0.24), (CX0 - IN + W - IN, 0.4, 0.04), "Ochre")

    # --- the exhibits in the hall
    ex = Mesh("Baths_Exhibits")
    glass_ = gl
    # a display case of bath kit on the north wall: strigils, an oil flask, coins, hairpins
    cx_, cy_ = 21.0, D - IN - 2.2
    so.box((cx_, cy_, 1.6), (7.0, 3.0, 3.2), "Walnut", bevel=0.15)
    so.box((cx_, cy_, 3.3), (7.4, 3.4, 0.2), "GoldDark", bevel=0.05)
    so.box((cx_, cy_ - 1.55, 1.9), (2.0, 0.06, 0.7), "Brass")
    ex.box((cx_, cy_, 3.45), (6.6, 2.6, 0.1), "Velvet")
    for k, (dx, rz) in enumerate(((-2.3, 20), (-1.3, -15), (2.4, 10))):
        strigil(ex, cx_ + dx, cy_ - 0.3, 3.5, rz)
    lathe(ex, (cx_ + 0.3, cy_ + 0.3, 3.5), [(0.0, 0.0), (0.3, 0.05), (0.45, 0.35), (0.38, 0.65), (0.12, 0.8),
                                           (0.1, 1.05), (0.2, 1.12), (0, 1.12)], "Terracotta", seg=16)  # aryballos
    for k in range(7):
        ex.cyl((cx_ + 0.9 + (k % 4) * 0.45, cy_ - 0.6 + (k // 4) * 0.5, 3.53), 0.18, 0.05, "Gold", seg=12)
    for k in range(3):
        ex.rod((cx_ - 0.6 + k * 0.25, cy_ + 0.6, 3.52), (cx_ - 0.1 + k * 0.25, cy_ + 0.9, 3.52), 0.025, "Ivory", seg=4)
    for ex_ in (-3.25, 3.25):
        for ey_ in (-1.25, 1.25):
            so.cyl((cx_ + ex_, cy_ + ey_, 4.8), 0.07, 2.8, "Brass", seg=6)
    so.box((cx_, cy_, 6.25), (6.8, 2.8, 0.15), "Brass")
    glass_.box((cx_, cy_, 4.8), (6.4, 2.4, 2.8), "Glass")
    # (a lectern's card faces +Y at rz 0; rz turns it toward where its readers stand)
    lectern_sign(ex, cx_ - 5.5, cy_ - 2.0, 180, "KitCard", ["BATH KIT", "OIL FLASK, SCRAPERS, COINS"])
    # an amphora rack by the east wall
    rx_, ry_ = W - IN - 2.2, 20.0
    for s in (-1, 1):
        so.box((rx_, ry_ + s * 3.6, 2.2), (2.2, 0.4, 4.4), "WalnutDark", bevel=0.06)
    for z_ in (1.0, 3.6):
        so.box((rx_, ry_, z_), (2.2, 7.6, 0.3), "WalnutDark", bevel=0.05)
    for k, yy in enumerate((-2.4, -0.8, 0.8, 2.4)):
        amphora(ex, rx_ - 0.5 + 0.2 * (k % 2), ry_ + yy, 1.15, rz=10 * k, lie=-8 + 4 * k)
    amphora(ex, rx_ - 3.0, ry_ - 5.6, 0.2, rz=40, lie=-82)  # one lying on the floor in front
    so.box((rx_ - 2.4, ry_ - 5.6, 0.2), (1.2, 2.6, 0.4), "WalnutDark")  # its cradle
    # the hypocaust: a cut-away model on a plinth - stacks of tiles holding up a floor, half of
    # it lifted away to show how Roman floors were heated
    hx, hy = 31.0, -22.0
    so.box((hx, hy, 0.6), (9.0, 6.0, 1.2), "WalnutDark", bevel=0.1)
    so.box((hx, hy, 1.3), (8.4, 5.4, 0.2), "Terracotta")
    for i in range(7):
        for j in range(4):
            px_, py_ = hx - 3.6 + i * 1.2, hy - 1.8 + j * 1.2
            for k in range(6):
                ex.box((px_, py_, 1.48 + k * 0.24), (0.62, 0.62, 0.2), "Terracotta" if k % 2 else "BrickDark")
    ex.box((hx - 2.1, hy, 3.05), (4.2, 5.4, 0.3), "Terracotta")  # the half of the floor left on
    mosaic_bits = [(hx - 3.4 + i * 0.5, hy - 2.2 + j * 0.5) for i in range(8) for j in range(9)]
    for k, (mx_, my_) in enumerate(mosaic_bits):
        ex.box((mx_, my_, 3.24), (0.42, 0.42, 0.06), ("Cream", "Black", "TileRed")[(k * 7) % 3])
    glass_.box((hx, hy, 3.0), (8.6, 5.6, 3.2), "Glass")
    lectern_sign(ex, hx - 6.2, hy + 2.6, 63, "HypocaustCard", ["HYPOCAUST", "HOW ROMAN FLOORS WERE HEATED"])
    lectern_sign(ex, PX0 - 4.0, 4.0, 90, "BathCard", ["THE GREAT BATH", "STEPS DOWN, MIND THE WATER"])
    lectern_sign(ex, MX, MY - hs - 1.6, 180, "MosaicCard", ["MEMENTO MORI", "FLOOR MOSAIC, 1ST CENTURY"])
    # visitors' benches facing the bath
    museum_bench(so, 7.5, 21.5)
    museum_bench(so, 7.5, -20.5)
    # potted bay trees either side of the Foyer door
    for yy in (-21.0, -2.0):
        so.cyl((W - IN - 2.0, yy, 1.3), 1.2, 2.6, "Pot", seg=16, r2=1.45)
        # a rolled rim, the soil sunk inside it (the soil's top was flush with a solid rim's top
        # and flickered, the user 2026-11-25)
        so.torus((W - IN - 2.0, yy, 2.65), 1.38, 0.14, "Pot", axis="Z", seg=24, ring=8)
        ex.cyl((W - IN - 2.0, yy, 2.62), 1.3, 0.1, "BrickDark", seg=14)  # top 2.67: over the pot's 2.6
        ex.cyl((W - IN - 2.0, yy, 4.7), 0.12, 4.0, "Walnut", seg=6)
        for k in range(26):
            a = k * 2.4
            zz = 5.2 + (k % 9) * 0.55
            r_ = 0.25 + 0.15 * (k % 3)
            leaf(ex, (W - IN - 2.0 + math.cos(a) * r_, yy + math.sin(a) * r_, zz), math.degrees(a), 1.2, 0.5,
                 -20 - 4 * (k % 4), "Leaf" if k % 3 else "LeafDark")

    # --- lamps: brass wall lamps on the hall's pilaster strips, two in the Caldarium; their
    #     shades glow (Baths_LampGlow)
    lg = Mesh("Baths_LampGlow")
    LAMPGLOW["mesh"] = lg
    dc = Mesh("Baths_Lamps")
    for x, yy, face in ((-29.0, D - IN, -1), (7.0, D - IN, -1), (34.0, D - IN, -1),
                        (7.5, -D + IN, 1), (34.5, -D + IN, 1)):
        wall_lamp(dc, x, yy + face * 0.4, 13.8, face)
    for x, yy, face in ((-40.4, CY1 - IN, -1), (-33.75, -D + IN, 1)):  # between the painted panels
        wall_lamp(dc, x, yy + face * 0.25, 12.0, face)
    LAMPGLOW.clear()

    objs = [m_.finish(coll, mat) for m_ in (sk, tr, vt, fl, pool, wt, mo, ro, co, fo, pp, fa, so, ca, cp, ex, gl, lg, dc)]
    anchor = Mesh("Baths_Anchor")
    anchor.box((0, 0, 0), (0.2, 0.2, 0.2), "Ink")
    objs.append(anchor.finish(coll, mat))
    return objs


# ------------------------------------------------------------------ THE VIKING HALL
# The old Pirate Ship (the user, 2026-11-24: "I didn't like the theme of... pirate ship... make it
# a more museum fitting room and style it like how we've done [the Roman Baths]"; chose the
# Viking Hall). Plan box (440, 370, 200, 100) -> 100 x 50 studs. Centre = Blender origin.
# Walls (inner faces): north y +24.5, south y -24.5, west x -49.5, east x +49.5.
# Openings: the west door to the Foyer y -5..7, the north door to the Ocean Hall x 4..16 (24 high).
# The greybox platform (ShipDeck) x -30..30, y -15..12.5, top +6, becomes a reconstructed
# longhouse floor; the gangplank (x -42.5..-30, y -7.5..5, rising east 0 -> 6) gets timber steps.
# HEIGHT: a pitched timber roof, eaves 30, ridge 39.4 (MuseumLayout ceiling 40). The tie beams'
# undersides are at 30, so 24 over the platform (the jump headroom); nothing else hangs lower.
# A smoke hole over the hearth lets the moonlight in.
VIKING = {
    "box": (440, 370, 200, 100), "ceiling": 40,
    "candles": [(-3, -1, 8.0), (40, 0, 8.0)],
}


def _rnd(i, j=0, seed=0.0):
    """A repeatable 0..1 'random' number (no random module: builds stay identical)."""
    v = math.sin(i * 12.9898 + j * 78.233 + seed * 37.719) * 43758.5453
    return v - math.floor(v)


def facing(c, n, spin=0.0):
    """A frame at c whose local +Z points along n, local +Y as near world up as it can be,
    turned `spin` degrees about n. Shapes drawn in its local XY plane face n."""
    n = Vector(n).normalized()
    up = Vector((0, 0, 1)) if abs(n.z) < 0.9 else Vector((0, 1, 0))
    x = up.cross(n).normalized()
    y = n.cross(x)
    B = Matrix((x, y, n)).transposed().to_4x4()
    return Matrix.Translation(Vector(c)) @ B @ Matrix.Rotation(math.radians(spin), 4, "Z")


def obox(m, M, c, s, colour, bevel=0.0):
    """A box in a local frame M: centre c, size s (local axes)."""
    t = bmesh.new()
    bmesh.ops.create_cube(t, size=1.0)
    bmesh.ops.scale(t, vec=Vector(s), verts=t.verts)
    if bevel > 0:
        bmesh.ops.bevel(t, geom=list(t.edges), offset=min(bevel, min(s) * 0.45), segments=1,
                        affect="EDGES", profile=0.5)
    m._commit(t, colour, M @ Matrix.Translation(Vector(c)))


def circle(r, n=24, a0=0.0, a1=2 * math.pi, closed=True):
    k = n if closed else n + 1
    return [(r * math.cos(a0 + (a1 - a0) * i / n), r * math.sin(a0 + (a1 - a0) * i / n)) for i in range(k)]


def interlace(m, M, L, h, colour, rail=True):
    """Norse knotwork along a band (local x 0..L, y -h/2..h/2, standing off the local z=0 face):
    two strands weaving over and under each other between two rails."""
    n = max(2, int(L / (h * 0.9)))
    step = L / n
    rr = h * 0.085
    for s in (0, 1):
        prev = None
        for i in range(n + 1):
            over = (i + s) % 2
            p = M @ Vector((i * step, h * 0.3 * (1 if over else -1), 0.06 + 0.06 * over))
            if prev is not None:
                m.rod(prev, p, rr, colour, seg=5)
            prev = p
    if rail:
        for yy in (-h * 0.46, h * 0.46):
            m.rod(M @ Vector((0, yy, 0.05)), M @ Vector((L, yy, 0.05)), rr * 0.9, colour, seg=5)


def round_shield(m, M, r, a, b, pattern="half"):
    """A Viking round shield facing local +Z: painted boards, an iron rim and boss."""
    m.blade(circle(r, 28), 0.16, a, M)
    top = M @ Matrix.Translation((0, 0, 0.09))
    if pattern == "half":
        m.blade([(0, 0)] + circle(r * 0.96, 14, 0, math.pi, closed=False), 0.02, b, top)
    elif pattern == "quarters":
        for a0 in (0, math.pi):
            m.blade([(0, 0)] + circle(r * 0.96, 7, a0, a0 + math.pi / 2, closed=False), 0.02, b, top)
    elif pattern == "cross":
        obox(m, top, (0, 0, 0), (2 * r * 0.94, r * 0.3, 0.02), b)
        obox(m, top, (0, 0, 0.004), (r * 0.3, 2 * r * 0.94, 0.02), b)
    for k in (-2, -1, 1, 2):  # the boards' joints
        yk = k * r * 0.36
        hl = math.sqrt(max(r * r - yk * yk, 0)) * 0.94
        obox(m, M, (0, yk, 0.125), (2 * hl, 0.04, 0.03), "WalnutDark")
    pts = [M @ Vector((x, y, 0.0)) for x, y in circle(r, 20)]
    for p, q in zip(pts, pts[1:] + pts[:1]):
        m.rod(p, q, 0.07, "Lead", seg=5)
    m.blade(circle(r * 0.3, 14), 0.04, "Lead", M @ Matrix.Translation((0, 0, 0.12)))
    m.sphere(tuple(M @ Vector((0, 0, 0.1))), r * 0.2, "Lead", seg=10)


def lump(m, c, r, seed, colour="FossilDark"):
    """A field stone: a lumpy, slightly flattened ball (80 triangles)."""
    t = bmesh.new()
    bmesh.ops.create_icosphere(t, subdivisions=1, radius=r)
    for v in t.verts:
        v.co *= _bump(v.co / r, seed)
    m._commit(t, colour, Matrix.Translation(Vector(c)) @ Matrix.Diagonal((1.0, 0.9, 0.75, 1)))


def wall_point(wall, u, z, off):
    axis, face, inward, u0, u1 = wall
    d = face + inward * off
    return Vector((u, d, z)) if axis == "x" else Vector((d, u, z))


def wall_normal(wall):
    return Vector((0, wall[2], 0)) if wall[0] == "x" else Vector((wall[2], 0, 0))


def wall_frame(wall, ua, ub, z, off):
    """A frame on a wall for a band running from ua to ub: local x along the band, y up, z out."""
    M0 = facing((0, 0, 0), wall_normal(wall))
    along = Vector((1, 0, 0)) if wall[0] == "x" else Vector((0, 1, 0))
    start = ua if Vector(M0.col[0][:3]).dot(along) > 0 else ub
    return Matrix.Translation(wall_point(wall, start, z, off)) @ M0


def hemp(m, a, b, sag=0.5, r=0.08):
    a, b = Vector(a), Vector(b)
    prev = a
    for k in range(1, 9):
        t_ = k / 8
        p = a.lerp(b, t_) - Vector((0, 0, sag * 4 * t_ * (1 - t_)))
        m.rod(prev, p, r, "Coir", seg=6)
        prev = p


def wall_case(so, ex, gl, wall, u, w, h, depth, base=1.2):
    """A tall museum wall case: a walnut base, a glass box, a velvet back board.
    Returns the frame of the back board (local x along the wall, y up, z out of the wall)."""
    n = wall_normal(wall)
    c = wall_point(wall, u, 0, depth / 2 + 0.55)  # clear of the battens (their fronts are 0.5 out)
    M = facing((c.x, c.y, 0), n)
    obox(so, M, (0, base / 2, 0), (w, base, depth), "Walnut", bevel=0.12)
    obox(so, M, (0, base + 0.08, 0), (w + 0.3, 0.16, depth + 0.3), "GoldDark", bevel=0.04)
    obox(so, M, (0, base + h + 0.1, 0), (w + 0.3, 0.2, depth + 0.3), "Walnut", bevel=0.05)
    for sx in (-1, 1):
        for sz in (-1, 1):
            obox(so, M, (sx * (w / 2 - 0.05), base + h / 2, sz * (depth / 2 - 0.05)), (0.1, h, 0.1), "Brass")
    obox(gl, M, (0, base + h / 2 + 0.08, 0), (w - 0.2, h - 0.04, depth - 0.2), "Glass")
    back = M @ Matrix.Translation((0, 0, -depth / 2 + 0.15))
    obox(ex, back, (0, base + h / 2 + 0.08, 0), (w - 0.3, h - 0.1, 0.1), "Velvet")
    obox(so, M, (0, base * 0.55, depth / 2 + 0.02), (1.8, 0.6, 0.04), "Brass")  # its little plate
    return back @ Matrix.Translation((0, 0, 0.12))


def sword(m, M, length=4.2):
    """A Viking sword in a local frame (point down along -y, flat facing +z)."""
    bl = length * 0.72
    m.blade([(-0.2, 0), (0.2, 0), (0.17, -bl * 0.85), (0, -bl), (-0.17, -bl * 0.85)], 0.06, "Sheet", M)
    obox(m, M, (0, -bl * 0.45, 0.05), (0.08, bl * 0.8, 0.02), "Lead")  # the fuller
    obox(m, M, (0, 0.08, 0), (1.15, 0.16, 0.2), "Brass", bevel=0.05)  # the crossguard
    m.rod(M @ Vector((0, 0.16, 0)), M @ Vector((0, 0.95, 0)), 0.09, "Black", seg=8)  # the grip
    for k in range(5):
        m.rod(M @ Vector((-0.1, 0.25 + k * 0.15, 0.05)), M @ Vector((0.1, 0.32 + k * 0.15, 0.05)), 0.025, "BrickDark", seg=4)
    obox(m, M, (0, 1.03, 0), (0.7, 0.12, 0.2), "Brass", bevel=0.04)  # the upper guard
    m.blade([(-0.35, 0), (-0.32, 0.18), (-0.14, 0.2), (0, 0.32), (0.14, 0.2), (0.32, 0.18), (0.35, 0)], 0.2, "Brass",
            M @ Matrix.Translation((0, 1.08, 0)))  # the lobed pommel


def axe(m, M, haft=4.0):
    """A bearded axe: an ash haft and an iron head with its long 'beard'."""
    m.rod(M @ Vector((0, 0, 0)), M @ Vector((0, haft, 0)), 0.11, "Walnut", seg=8)
    m.blade([(0.1, haft - 0.05), (0.55, haft + 0.05), (1.0, haft + 0.35), (1.05, haft - 0.9), (0.75, haft - 0.75),
             (0.45, haft - 0.4), (0.1, haft - 0.45)], 0.1, "Lead", M)
    m.rod(M @ Vector((0.98, haft + 0.3, 0)), M @ Vector((1.03, haft - 0.85, 0)), 0.05, "Sheet", seg=4)  # the edge
    m.rod(M @ Vector((0, 0.3, 0)), M @ Vector((0, 0.9, 0)), 0.13, "BrickDark", seg=8)  # leather grip


def spear(m, M, length=6.0):
    m.rod(M @ Vector((0, 0, 0)), M @ Vector((0, length, 0)), 0.08, "Walnut", seg=6)
    m.rod(M @ Vector((0, length - 0.1, 0)), M @ Vector((0, length + 0.4, 0)), 0.11, "Lead", seg=6)
    m.blade([(0, 0), (0.22, 0.5), (0.2, 1.1), (0, 1.6), (-0.2, 1.1), (-0.22, 0.5)], 0.06, "Lead",
            M @ Matrix.Translation((0, length + 0.35, 0)))


def helmet(m, c, horned=False):
    """A Viking helmet on a little stand: an iron dome, a brow band, spectacles and a nose
    guard (the real Gjermundbu helmet) - or the opera kind, with horns."""
    x, y, z = c
    m.cyl((x, y, z + 0.06), 0.5, 0.12, "Walnut", seg=14)
    m.cyl((x, y, z + 0.9), 0.1, 1.6, "Walnut", seg=8)
    zh = z + 1.75
    lathe(m, (x, y, zh), [(0.78, 0.0), (0.8, 0.25), (0.74, 0.6), (0.58, 0.95), (0.32, 1.18), (0.08, 1.27), (0, 1.28)],
          "Lead", seg=20)
    m.cyl((x, y, zh + 0.12), 0.83, 0.24, "Lead", seg=20)  # the brow band
    for k in range(16):  # the rivets round the brow band
        a = 2 * math.pi * k / 16
        m.sphere((x + math.cos(a) * 0.85, y + math.sin(a) * 0.85, zh + 0.12), 0.05, "Sheet", seg=6)
    if horned:
        for s in (-1, 1):
            sweep(m, [(x + s * 0.7, y, zh + 0.55), (x + s * 1.15, y - 0.05, zh + 0.85), (x + s * 1.4, y - 0.1, zh + 1.4),
                      (x + s * 1.35, y - 0.1, zh + 1.95), (x + s * 1.15, y - 0.05, zh + 2.3)],
                  [0.22, 0.18, 0.13, 0.08, 0.03], "Ivory", seg=10)
    else:
        for s in (-1, 1):  # the spectacles
            m.torus((x + s * 0.28, y - 0.82, zh + 0.0), 0.22, 0.05, "Lead", axis="Y", seg=16, ring=6)
        m.box((x, y - 0.83, zh - 0.25), (0.14, 0.06, 0.5), "Lead")  # the nose guard


def dragon_prow(so, ex, xs, py):
    """THE DRAGON PROW: the carved stem of a longship, found in a bog and shown on a cradle -
    a short run of clinker-built hull and the tall S-curved neck with a snarling dragon's head,
    looking west into the hall. The stem is at x = xs; the hull runs east to xs + 8."""
    L = 8.0
    st = 7  # stations along the hull
    for k in range(6):  # the strakes, keel to gunwale, each lapping over the one below
        z_k = 2.1 + k * 0.72
        for s in (-1, 1):
            prev = None
            for i in range(st + 1):
                u = i / st
                w = (0.35 + 0.48 * k) * math.sin(u * math.pi / 2) ** 0.75
                p = Vector((xs + u * L, py + s * w, z_k + (1 - u) ** 2 * k * 0.22))
                if prev is not None:
                    d = p - prev
                    yaw = math.degrees(math.atan2(d.y, d.x))
                    pitch = -math.degrees(math.atan2(d.z, math.hypot(d.x, d.y)))
                    ex.box(tuple((p + prev) / 2), (d.length + 0.06, 0.16, 0.86), "Walnut" if k % 2 else "WalnutDark",
                           rz=yaw, ry=pitch, rx=-s * (6 + k * 7))
                    # the row of clench nails along each lap
                    if k and i % 2 == 0:
                        ex.sphere(tuple(prev + Vector((0, s * 0.12, -0.3))), 0.06, "Lead", seg=6)
                prev = p
    ex.rod((xs, py, 1.75), (xs + L, py, 1.75), 0.32, "WalnutDark", seg=10)  # the keel
    # the cut end of the hull: a bulkhead of planks, and the floor boards inside
    for k in range(6):
        w = 0.35 + 0.48 * k
        ex.box((xs + L - 0.05, py, 2.1 + k * 0.72), (0.12, 2 * w + 0.1, 0.8), "Oak")
    ex.box((xs + L / 2 + 1.5, py, 3.3), (L / 2 - 1.2, 2.6, 0.12), "Oak")
    for k in range(4):  # the ribs showing inside
        xr = xs + 3.0 + k * 1.4
        w = 2.8 * math.sin(((xr - xs) / L) * math.pi / 2) ** 0.75
        ex.rod((xr, py - w, 5.4), (xr, py, 2.0), 0.13, "OakLight", seg=6)
        ex.rod((xr, py + w, 5.4), (xr, py, 2.0), 0.13, "OakLight", seg=6)
    # the shields along the gunwale, both sides
    for s in (-1, 1):
        for k in range(3):
            xk = xs + 3.6 + k * 1.6
            w = (0.35 + 0.48 * 5) * math.sin(((xk - xs) / L) * math.pi / 2) ** 0.75
            round_shield(ex, facing((xk, py + s * (w + 0.25), 5.35), (0, s, 0)), 0.8,
                         ("Velvet", "Ochre", "Ivory")[k], ("Ivory", "Black", "Velvet")[k], "half")
    # the stem rising into the neck: an S-curve, deep fore-and-aft, narrow side to side
    neck = [(0.0, 1.7), (-0.6, 3.6), (-1.1, 6.0), (-1.3, 8.5), (-1.0, 11.0), (-0.3, 13.0), (0.25, 14.6),
            (0.05, 15.9), (-0.6, 16.7)]
    pts = [(xs + dx, py, z) for dx, z in neck]
    sweep(ex, pts, [0.58, 0.56, 0.55, 0.56, 0.58, 0.61, 0.64, 0.66, 0.68], "Oak", seg=14, squash=1.45)
    # carved scales down both sides of the neck, and a red-painted spine of little fins behind
    for i in range(1, len(pts) - 1):
        a, b = Vector(pts[i]), Vector(pts[i + 1])
        for t_ in (0.25, 0.75):
            p = a.lerp(b, t_)
            d = (b - a).normalized()
            back = Vector((d.z, 0, -d.x))  # the neck's back (east) side
            for s in (-1, 1):
                dl = (-d.x if s > 0 else d.x, d.z)  # the neck's direction in the scale's own frame
                M = facing(p + Vector((0, s * 0.59, 0)), (0, s, 0)) @ Matrix.Rotation(math.atan2(-dl[0], dl[1]), 4, "Z")
                ex.blade(circle(0.34, 8, math.pi, 2 * math.pi, closed=False), 0.06, "OakLight", M)
            if i >= 2:
                q = p + back * 0.8
                ex.blade([(0, 0), (0.8, 0.15), (0.12, 0.45)], 0.1, "Velvet",
                         facing(q, (0, 1, 0)) @ Matrix.Rotation(math.atan2(back.z, -back.x), 4, "Z"))
    # the head, snout west
    hx, hz = xs - 0.6, 16.7
    head = [(hx, py, hz), (hx - 0.8, py, hz + 0.45), (hx - 1.7, py, hz + 0.4), (hx - 2.6, py, hz + 0.1),
            (hx - 3.4, py, hz - 0.1), (hx - 3.85, py, hz - 0.25)]
    sweep(ex, head, [0.75, 0.8, 0.7, 0.55, 0.4, 0.24], "Oak", seg=14, squash=1.2)
    jaw = [(hx - 0.7, py, hz - 0.35), (hx - 1.8, py, hz - 0.75), (hx - 2.9, py, hz - 1.15), (hx - 3.5, py, hz - 1.3)]
    sweep(ex, jaw, [0.38, 0.32, 0.24, 0.14], "Oak", seg=10, squash=1.2)
    for k in range(6):  # teeth: upper ones down, lower ones up
        f = k / 5
        xu = hx - 1.3 - f * 2.3
        zu = hz + 0.1 - f * 0.4 - 0.42 + f * 0.1
        xl = hx - 1.5 - f * 1.9
        zl = hz - 0.75 - f * 0.5 + 0.2
        for s in (-1, 1):
            ex.rod((xu, py + s * 0.2, zu), (xu - 0.05, py + s * 0.2, zu - 0.38), 0.07, "Ivory", seg=5, r2=0.01)
            ex.rod((xl, py + s * 0.16, zl), (xl - 0.05, py + s * 0.16, zl + 0.32), 0.06, "Ivory", seg=5, r2=0.01)
    ex.rod((hx - 1.4, py, hz - 0.55), (hx - 3.2, py, hz - 0.65), 0.07, "Velvet", seg=6)  # the tongue
    for s in (-1, 1):
        ex.rod((hx - 3.2, py, hz - 0.65), (hx - 3.75, py + s * 0.18, hz - 0.5), 0.05, "Velvet", seg=5)
        ex.sphere((hx - 1.9, py + s * 0.5, hz + 0.55), 0.24, "Ivory", seg=10)  # the eyes
        ex.sphere((hx - 2.0, py + s * 0.66, hz + 0.55), 0.11, "Black", seg=8)
        ex.rod((hx - 1.4, py + s * 0.48, hz + 0.88), (hx - 2.45, py + s * 0.44, hz + 0.82), 0.14, "OakLight", seg=6)
        # ears swept back and curling up: carved tendrils, the stern-faced kind
        sweep(ex, [(hx - 0.7, py + s * 0.4, hz + 0.7), (hx + 0.2, py + s * 0.45, hz + 1.5), (hx + 1.1, py + s * 0.45, hz + 1.75),
                   (hx + 1.55, py + s * 0.45, hz + 1.3), (hx + 1.25, py + s * 0.45, hz + 0.95)],
              [0.2, 0.17, 0.13, 0.1, 0.07], "Oak", seg=8)
        ex.torus((hx - 3.6, py + s * 0.18, hz + 0.05), 0.15, 0.05, "OakLight", axis="Y", seg=12, ring=6)  # nostrils
    ex.torus((hx + 0.1, py, hz - 0.2), 0.78, 0.1, "Velvet", axis="Z", seg=20, ring=6)  # the painted collar
    # the cradle: two timber trestles under the keel
    for xc in (xs + 2.5, xs + 6.5):
        so.box((xc, py, 0.75), (0.9, 4.6, 1.5), "Walnut", bevel=0.1)
        for s in (-1, 1):
            so.box((xc, py + s * 1.2, 2.0), (0.8, 0.9, 1.4), "WalnutDark", rx=s * 30, bevel=0.06)
        so.box((xc, py, 0.15), (2.2, 5.6, 0.3), "WalnutDark", bevel=0.06)


def rune_stone(so, ex, x, y, rz):
    """A raised rune stone, like the painted stones at Jelling: a red serpent band of runes running
    round its face and a ship carved inside. rz turns its face (0 = facing -Y)."""
    M = Matrix.Translation((x, y, 0)) @ Matrix.Rotation(math.radians(rz), 4, "Z") @ facing((0, 0, 0), (0, -1, 0))
    out = [(-2.2, 0.4), (2.3, 0.4), (2.55, 2.0), (2.45, 5.0), (2.05, 7.2), (1.25, 8.5), (0.0, 9.0), (-1.1, 8.6),
           (-1.95, 7.4), (-2.45, 5.2), (-2.55, 2.4)]
    ex.blade(out, 1.4, "RuneStone", M)
    # a rough footing of field stones round its base
    for k in range(9):
        a = 2 * math.pi * k / 9
        p = M @ Vector((math.cos(a) * 2.5, 0.25, math.sin(a) * 1.1))
        lump(so, (p.x, p.y, 0.3), 0.55 + 0.2 * _rnd(k, 3), k * 1.7)
    ex.blade(circle(2.9, 18), 0.12, "Stone", Matrix.Translation((x, y, 0.3)))  # its turf ring, as gravel
    # the serpent band: two red rails following the stone's edge, runes between them
    cy = 4.4
    side = out[2:]
    def inset(p, k):
        return (p[0] * k, cy + (p[1] - cy) * k)
    for k in (0.86, 0.7):
        rail = [inset(p, k) for p in side]
        for a, b in zip(rail, rail[1:]):
            ex.rod(M @ Vector((a[0], a[1], 0.72)), M @ Vector((b[0], b[1], 0.72)), 0.09, "Velvet", seg=6)
    mid = [inset(p, 0.78) for p in side]
    n = 0
    for a, b in zip(mid, mid[1:]):
        A, B = Vector((a[0], a[1], 0)), Vector((b[0], b[1], 0))
        seg_len = (B - A).length
        d = (B - A).normalized()
        nrm = Vector((-d.y, d.x, 0))
        for t_ in [i * 0.55 / seg_len for i in range(int(seg_len / 0.55))]:
            p = A.lerp(B, t_ + 0.25 / seg_len)
            s0, s1 = p - nrm * 0.24, p + nrm * 0.24
            ex.rod(M @ Vector((s0.x, s0.y, 0.72)), M @ Vector((s1.x, s1.y, 0.72)), 0.035, "Black", seg=4)
            br = p + nrm * (0.08 if n % 2 else -0.08) + d * 0.18
            ex.rod(M @ Vector((p.x, p.y, 0.72)), M @ Vector((br.x, br.y, 0.72)), 0.03, "Black", seg=4)
            n += 1
    # the serpent's head biting its tail at the bottom right, its eye
    hp = M @ Vector((mid[0][0] - 0.1, mid[0][1] - 0.4, 0.72))
    ex.sphere(tuple(hp), 0.32, "Velvet", seg=10, sz=0.7)
    ex.sphere(tuple(M @ Vector((mid[0][0] - 0.1, mid[0][1] - 0.35, 0.95))), 0.08, "Black", seg=6)
    # the ship inside: a crescent hull, mast, a striped square sail, oars
    hull = [(-1.3, 3.3), (-0.6, 2.95), (0.6, 2.95), (1.3, 3.3), (1.55, 3.75), (1.1, 3.45), (-1.1, 3.45), (-1.55, 3.75)]
    ex.blade(hull, 0.06, "Velvet", M @ Matrix.Translation((0, 0, 0.72)))
    ex.rod(M @ Vector((0, 3.4, 0.74)), M @ Vector((0, 6.2, 0.74)), 0.05, "Black", seg=4)
    for k in range(4):
        ex.blade([(-0.9 + k * 0.45, 4.0), (-0.45 + k * 0.45, 4.0), (-0.45 + k * 0.45, 5.9), (-0.9 + k * 0.45, 5.9)], 0.04,
                 "Velvet" if k % 2 else "Ochre", M @ Matrix.Translation((0, 0, 0.73)))
    for k in range(5):
        ex.rod(M @ Vector((-0.8 + k * 0.4, 3.1, 0.74)), M @ Vector((-1.0 + k * 0.4, 2.55, 0.74)), 0.03, "Black", seg=4)


def warrior(m, x0, y0, z0):
    """THE WARRIOR in his grave, laid out along +X with his sword on him: his skull has turned to
    look up at whoever is looking in (the case's gag, a museum at night)."""
    m.skull((x0, y0 + 0.15, z0 + 0.6), 1.25, "Ivory", rz=180, rx=-55, detail="hi")
    for k in range(12):  # the spine
        m.sphere((x0 + 0.9 + k * 0.36, y0, z0 + 0.18), 0.14, "Ivory", seg=8, sz=0.8)
    for k in range(6):  # the ribs, arching up over the chest
        xr = x0 + 1.5 + k * 0.32
        for s in (-1, 1):
            prev = None
            for j in range(7):
                t_ = j / 6 * math.pi * 0.82
                p = Vector((xr + 0.12 * j / 6, y0 + s * (0.18 + 0.8 * math.sin(t_) * (1 - 0.06 * k)), z0 + 0.2 + 0.5 * (1 - math.cos(t_))))
                if prev is not None:
                    m.rod(prev, p, 0.055, "Ivory", seg=5)
                prev = p
    m.rod((x0 + 1.45, y0, z0 + 1.15), (x0 + 3.1, y0, z0 + 1.0), 0.09, "Ivory", seg=6)  # the breastbone
    for s in (-1, 1):  # the pelvis
        m.blade([(0, 0), (0.6, 0.15), (0.75, 0.55), (0.3, 0.7), (-0.1, 0.4)], 0.12, "Ivory",
                Matrix.Translation((x0 + 5.0, y0 + s * 0.2, z0 + 0.25)) @ Matrix.Diagonal((1, s, 1, 1)))
        sh = Vector((x0 + 1.25, y0 + s * 1.05, z0 + 0.35))
        el = Vector((x0 + 2.9, y0 + s * 1.2, z0 + 0.3))
        wr = Vector((x0 + 3.9, y0 + s * 0.35, z0 + 1.15))  # hands folded on the sword's grip
        for a, b in ((sh, el), (el, wr)):
            m.rod(a, b, 0.09, "Ivory", seg=6)
            m.sphere(tuple(b), 0.13, "Ivory", seg=8)
        for f in range(4):
            m.rod(wr, wr + Vector((0.35, -s * (0.1 + f * 0.08), 0.05)), 0.035, "Ivory", seg=4)
        hp = Vector((x0 + 5.3, y0 + s * 0.55, z0 + 0.35))
        kn = Vector((x0 + 7.8, y0 + s * 0.6, z0 + 0.35))
        an = Vector((x0 + 10.1, y0 + s * 0.5, z0 + 0.3))
        for a, b in ((hp, kn), (kn, an)):
            m.rod(a, b, 0.11, "Ivory", seg=6)
            m.sphere(tuple(b), 0.15, "Ivory", seg=8)
        m.box((an.x + 0.4, an.y, an.z + 0.25), (0.8, 0.35, 0.18), "Ivory", ry=-50, bevel=0.06)  # feet, toes up
    sword(m, Matrix.Translation((x0 + 4.0, y0, z0 + 1.0)) @ Matrix.Rotation(math.radians(-90), 4, "Z")
          @ Matrix.Rotation(math.radians(0), 4, "X"), 4.6)
    for k in range(9):  # a string of glass beads at his neck
        a = math.pi * (0.15 + 0.7 * k / 8)
        m.sphere((x0 + 0.95 + math.sin(a) * 0.25, y0 + math.cos(a) * 0.65, z0 + 0.32), 0.09,
                 ("Amethyst", "Ochre", "Teal")[k % 3], seg=8)


def build_viking(coll, mat):
    W, D = 50.0, 25.0
    IN = 0.5
    DOOR = 24
    EAVE, RIDGE = 30.2, 39.4
    north = ("x", D - IN, -1, -W + IN, W - IN)
    south = ("x", -D + IN, 1, -W + IN, W - IN)
    west = ("y", -W + IN, 1, -D + IN, D - IN)
    east = ("y", W - IN, -1, -D + IN, D - IN)
    open_n = [(4.0, 16.0, 0, DOOR)]
    open_w = [(-5.0, 7.0, 0, DOOR)]
    walls = [(north, open_n), (south, []), (west, open_w), (east, [])]
    DX0, DX1, DY0, DY1, DZ = -30.0, 30.0, -15.0, 12.5, 6.0  # the longhouse platform (greybox ShipDeck)
    RX0, RY0, RY1 = -42.5, -7.5, 5.0  # the gangplank, x RX0..DX0
    TIES = (-42.0, -21.0, 0.0, 21.0, 42.0)  # the roof's tie beams (and the posts under them)
    LAMPS_X = (-46.5, -31.5, -10.5, 31.5, 46.5)  # both long walls, clear of posts, doors and cases

    # --- the walls: a field-stone footing, a timber sill, board-and-batten oak, a carved frieze
    #     of knotwork, a top plate; above the eaves the gables are boarded to the roof
    st = Mesh("Viking_Stone")
    wd = Mesh("Viking_Walls")
    fr = Mesh("Viking_Frieze")
    for wall, ops in walls:
        axis, face, inward, u0, u1 = wall
        wall_band(st, wall, 0, 2.5, 0.3, "Black", ops)  # mortar behind the stones
        for course in range(2):
            z0 = 0.06 + course * 1.22
            u, i = u0 + (0.8 if course else 0.0), 0
            while u < u1 - 0.3:
                ln = 1.3 + 1.1 * _rnd(i, course, face)
                ua, ub = u + 0.06, min(u + ln, u1) - 0.06
                u += ln
                i += 1
                for o in ops:
                    if ua < o[0] < ub:
                        ub = o[0] - 0.06
                    elif ua < o[1] < ub:
                        ua = o[1] + 0.06
                    elif o[0] <= ua and ub <= o[1]:
                        ub = ua
                if ub - ua < 0.35:
                    continue
                dep = 0.45 + 0.17 * _rnd(i, course + 7, face)
                p = wall_point(wall, (ua + ub) / 2, z0 + 0.58, dep / 2)
                size = (ub - ua, dep, 1.12) if axis == "x" else (dep, ub - ua, 1.12)
                st.box(tuple(p), size, "Stone" if _rnd(i, course + 3, face) > 0.35 else "FossilDark", bevel=0.14)
        wall_band(wd, wall, 2.45, 2.9, 0.8, "Walnut", ops)  # the sill beam
        wall_band(wd, wall, 2.9, 21, 0.3, "Oak", ops)  # the boards
        wall_band(fr, wall, 21, 22.8, 0.4, "WalnutDark", ops)
        for pu0, pu1, z0, z1 in band_pieces(u0, u1, 21, 22.8, ops):
            interlace(fr, wall_frame(wall, pu0, pu1, 21.9, 0.4), pu1 - pu0, 1.5, "OakLight")
        # the top plate, left out over the doorways: there the carved lintel is the beam (a strip
        # of plate over the opening shared the lintel's underside and flickered, 2026-11-24)
        wall_band(wd, wall, 22.8, 24.2, 0.9, "Oak", [(o[0] - 1.4, o[1] + 1.4, o[2], 26.0) for o in ops])
        u = u0 + 0.7
        while u < u1 - 0.3:  # battens over the board joints
            if not any(o[0] - 0.3 < u < o[1] + 0.3 for o in ops):
                p = wall_point(wall, u, 11.95, 0.4)
                wd.box(tuple(p), (0.32, 0.2, 18.1) if axis == "x" else (0.2, 0.32, 18.1), "Walnut")
            u += 1.4
        if axis == "x":  # north and south: boarded up to the eaves, a wall plate under the rafters
            wall_band(wd, wall, 24.2, 29.4, 0.3, "Oak", [])
            wall_band(wd, wall, 29.4, EAVE, 1.1, "Oak", [])
            u = u0 + 0.7
            while u < u1 - 0.3:
                wd.box(tuple(wall_point(wall, u, 26.8, 0.4)), (0.32, 0.2, 5.2), "Walnut")
                u += 1.4
        else:  # the gables: boards to the roof line
            gx = face + inward * 0.15
            M = facing((gx, 0, 0), (inward, 0, 0))
            lx = Vector(M.col[0][:3]).y  # +1 if the frame's x runs north
            pts = [(-24.5, 24.2), (24.5, 24.2), (24.5, EAVE), (0, RIDGE), (-24.5, EAVE)]
            wd.blade([(yy * lx, zz) for yy, zz in pts], 0.3, "Oak", M)
            yy = -23.8
            while yy < 23.8:
                top = EAVE + (RIDGE - EAVE) * (1 - abs(yy) / 24.5) - 0.15
                wd.box((face + inward * 0.4, yy, (24.2 + top) / 2), (0.2, 0.32, top - 24.2), "Walnut")
                yy += 1.4
    # carved door frames: two posts and a lintel round each doorway, knotwork up the posts
    for wall, ops in ((west, open_w), (north, open_n)):
        o0, o1 = ops[0][0], ops[0][1]
        n_ = wall_normal(wall)
        for u in (o0 - 0.7, o1 + 0.7):
            wd.box(tuple(wall_point(wall, u, 12.0, 0.7)), (1.4, 1.4, 24.0) if wall[0] == "x" else (1.4, 1.4, 24.0),
                   "Oak", bevel=0.1)
            p = wall_point(wall, u, 0.6, 1.4)
            interlace(fr, facing(p, n_, spin=90), 22.6, 0.95, "OakLight")
        wd.box(tuple(wall_point(wall, (o0 + o1) / 2, 24.9, 0.7)),
               (o1 - o0 + 2.8, 1.4, 1.8) if wall[0] == "x" else (1.4, o1 - o0 + 2.8, 1.8), "Oak", bevel=0.1)
        interlace(fr, wall_frame(wall, o0 - 1.2, o1 + 1.2, 24.9, 1.4), o1 - o0 + 2.4, 1.2, "OakLight")
        # a threshold of worn oak across the doorway
        wd.box(tuple(wall_point(wall, (o0 + o1) / 2, 0.06, 0.0)),
               (o1 - o0, 1.6, 0.12) if wall[0] == "x" else (1.6, o1 - o0, 0.12), "Walnut")

    # --- the roof: tie beams on wall posts with knee braces, king posts, rafters, purlins, a
    #     ridge beam and the boarded underside; a smoke hole over the hearth
    rf = Mesh("Viking_Roof")
    gl = Mesh("Viking_Glass")
    a = math.atan2(RIDGE - EAVE, D - IN)
    Lr = math.hypot(D - IN, RIDGE - EAVE)
    up_n = {1: Vector((0, math.sin(a), math.cos(a))), -1: Vector((0, -math.sin(a), math.cos(a)))}
    def on_slope(s, f):
        """A point on the roof's underside, f from the eave (0) to the ridge (1), north (s=1) or south."""
        return Vector((0, s * (D - IN) * (1 - f), EAVE + (RIDGE - EAVE) * f))
    HOLE = (-7.0, 1.0, 2.6)  # the smoke hole: x from, x to, half width at the ridge
    for x in TIES:
        rf.box((x, 0, 30.55), (1.2, 2 * (D - IN) - 0.2, 1.1), "Oak", bevel=0.08)
        for s in (-1, 1):
            rf.box((x + s * 0.62, 0, 30.55), (0.08, 2 * (D - IN) - 0.6, 0.14), "OakLight")  # a carved bead each side
        rf.box((x, 0, 34.75), (0.8, 0.8, 7.3), "Oak", bevel=0.06)  # the king post
        for s in (-1, 1):
            rf.rod((x, 0.3 * s, 32.0), (x, s * 7.0, 36.3), 0.25, "Oak", seg=6)  # struts to the rafters
            c = (on_slope(s, 0) + on_slope(s, 1)) / 2 - up_n[s] * 0.4
            rf.box((x, c.y, c.z), (0.75, Lr, 0.75), "Oak", rx=(-1 if s > 0 else 1) * math.degrees(a))
            for wall in (north, south):
                if (wall[2] < 0) == (s > 0):
                    p = wall_point(wall, x, 15.0, 0.6)
                    wd.box(tuple(p), (1.2, 1.1, 30.0), "Oak", bevel=0.08)  # the wall post
                    rf.rod(tuple(wall_point(wall, x, 25.5, 1.0)), tuple(wall_point(wall, x, 30.0, 4.5)), 0.28, "Oak", seg=6)
    for s in (-1, 1):
        rx_ = (-1 if s > 0 else 1) * math.degrees(a)
        for f in (0.36, 0.7):  # purlins
            p = on_slope(s, f) - up_n[s] * 0.35
            rf.box((0, p.y, p.z), (2 * (W - IN), 0.6, 0.6), "Oak", rx=rx_)
        # the boards, in three runs so the smoke hole can be left open over the hearth
        hole_f = 1 - HOLE[2] / (D - IN)
        for xa, xb, f1 in ((-W + IN, HOLE[0], 1.0), (HOLE[0], HOLE[1], hole_f), (HOLE[1], W - IN, 1.0)):
            c = (on_slope(s, 0) + on_slope(s, f1)) / 2 + up_n[s] * 0.125
            rf.box(((xa + xb) / 2, c.y, c.z), (xb - xa, Lr * f1 + (0.3 if f1 == 1 else 0), 0.25), "WalnutDark", rx=rx_)
        f = 0.05
        while f < 0.98:  # the board joints, as thin strips under the boards
            p = on_slope(s, f) - up_n[s] * 0.07
            if f < hole_f:
                rf.box((0, p.y, p.z), (2 * (W - IN), 0.1, 0.15), "Black", rx=rx_)
            else:
                for xa, xb in ((-W + IN, HOLE[0]), (HOLE[1], W - IN)):
                    rf.box(((xa + xb) / 2, p.y, p.z), (xb - xa, 0.1, 0.15), "Black", rx=rx_)
            f += 0.06
    rf.box((0, 0, RIDGE - 0.5), (2 * (W - IN), 0.9, 1.0), "Oak")  # the ridge beam
    # the smoke hole's frame and its louvre lid on short posts, glazed for the game
    for xx in (HOLE[0], HOLE[1]):
        rf.box((xx, 0, RIDGE - 0.6), (0.5, 2 * HOLE[2], 0.5), "Oak")
    for s in (-1, 1):
        p = on_slope(s, 1 - HOLE[2] / (D - IN))
        rf.box(((HOLE[0] + HOLE[1]) / 2, p.y, p.z - 0.2), (HOLE[1] - HOLE[0], 0.5, 0.5), "Oak")
    gl.box(((HOLE[0] + HOLE[1]) / 2, 0, RIDGE + 0.45), (HOLE[1] - HOLE[0] - 0.2, 2 * HOLE[2] - 0.2, 0.06), "Moon")

    # --- the floor: big slate flags, the longhouse platform's planks and sides, the steps
    fl = Mesh("Viking_Floor")
    rects = [(-W + IN, W - IN, DY1, D - IN), (-W + IN, W - IN, -D + IN, DY0), (-W + IN, RX0, DY0, DY1),
             (RX0, DX0, RY1, DY1), (RX0, DX0, DY0, RY0), (DX1, W - IN, DY0, DY1)]
    row_i = 0
    for ax0, ax1, ay0, ay1 in rects:
        fl.box(((ax0 + ax1) / 2, (ay0 + ay1) / 2, 0.03), (ax1 - ax0, ay1 - ay0, 0.06), "Black")
        yy = ay0
        while yy < ay1 - 0.3:
            hh = min(2.2 + 0.8 * _rnd(row_i, 1), ay1 - yy)
            xx, k = ax0 + 0.6 * _rnd(row_i, 2), 0
            pieces = [(ax0, xx)] if xx - ax0 > 0.4 else []
            while xx < ax1 - 0.3:
                ln = min(2.0 + 1.8 * _rnd(row_i, k + 5), ax1 - xx)
                pieces.append((xx, xx + ln))
                xx += ln
                k += 1
            for k, (xa, xb) in enumerate(pieces):
                tone = _rnd(row_i, k + 40)
                fl.box(((xa + xb) / 2, yy + hh / 2, 0.1), (xb - xa - 0.14, hh - 0.14, 0.2),
                       "SlateLight" if tone > 0.6 else "Slate")
            yy += hh
            row_i += 1
    dk = Mesh("Viking_Platform")
    ct = Mesh("Viking_Carving")
    dk.box(((DX0 + DX1) / 2, (DY0 + DY1) / 2, DZ + 0.025), (DX1 - DX0, DY1 - DY0, 0.05), "Black")
    yy, row = DY0 + 0.05, 0
    while yy < DY1 - 0.2:
        xx, k = DX0 + 0.05 - 3.0 * _rnd(row, 9), 0
        while xx < DX1 - 0.05:
            xa, xb = max(xx, DX0 + 0.05), min(xx + 5.0 + 4.0 * _rnd(row, k + 11), DX1 - 0.05)
            if xb - xa > 0.4:
                dk.box(((xa + xb) / 2, yy + 0.46, DZ + 0.1), (xb - xa - 0.06, 0.88, 0.2),
                       "WalnutDark" if _rnd(row, k + 30) > 0.65 else "Walnut")
                if xb - xa > 2:  # the trenails pinning each plank
                    for xn in (xa + 0.35, xb - 0.35):
                        dk.cyl((xn, yy + 0.46, DZ + 0.205), 0.07, 0.02, "BrickDark", seg=6)
            xx = xb
            k += 1
        yy += 0.94
        row += 1
    # the platform's sides: boarded, battened, a carved edge beam with knotwork along it
    sides = [("y", DX0, -1, DY0, RY0), ("y", DX0, -1, RY1, DY1), ("y", DX1, 1, DY0, DY1),
             ("x", DY1, 1, DX0, DX1), ("x", DY0, -1, DX0, DX1)]
    for axis, fixed, out, ua, ub in sides:
        L_ = ub - ua
        def at(u, z, off):
            return (u, fixed + out * off, z) if axis == "x" else (fixed + out * off, u, z)
        dk.box(at((ua + ub) / 2, (DZ - 0.8) / 2, 0.18), (L_, 0.3, DZ - 0.8) if axis == "x" else (0.3, L_, DZ - 0.8), "Oak")
        u = ua + 0.7
        while u < ub - 0.3:
            dk.box(at(u, (DZ - 0.8) / 2, 0.4), (0.32, 0.2, DZ - 0.8) if axis == "x" else (0.2, 0.32, DZ - 0.8), "Walnut")
            u += 1.4
        dk.box(at((ua + ub) / 2, DZ - 0.38, 0.3), (L_ + 0.6, 0.65, 0.95) if axis == "x" else (0.65, L_ + 0.6, 0.95),
               "Oak", bevel=0.08)
        dk.box(at((ua + ub) / 2, DZ + 0.2, 0.3), (L_ + 0.6, 0.6, 0.12) if axis == "x" else (0.6, L_ + 0.6, 0.12),
               "Oak", bevel=0.03)
        n_ = Vector((0, out, 0)) if axis == "x" else Vector((out, 0, 0))
        M0 = facing((0, 0, 0), n_)
        along = Vector((1, 0, 0)) if axis == "x" else Vector((0, 1, 0))
        start = ua if Vector(M0.col[0][:3]).dot(along) > 0 else ub
        interlace(ct, Matrix.Translation(at(start, DZ - 0.38, 0.62)) @ M0, L_, 0.8, "OakLight")
        dk.box(at((ua + ub) / 2, 0.2, 0.3), (L_ + 0.4, 0.7, 0.4) if axis == "x" else (0.7, L_ + 0.4, 0.4), "WalnutDark")
    # the steps up the gangplank (the game hides the greybox steps in a modelled room)
    n_st = 8
    run = (DX0 - RX0) / n_st
    for k in range(n_st):
        xa = RX0 + k * run
        top = 0.75 * (k + 1) - 0.375
        dk.box((xa + run / 2, (RY0 + RY1) / 2, top / 2), (run + 0.02, RY1 - RY0, top), "Walnut", bevel=0.05)
        dk.box((xa + 0.12, (RY0 + RY1) / 2, top + 0.03), (0.24, RY1 - RY0 + 0.05, 0.08), "WalnutDark")  # worn nosing
    for yy in (RY0 - 0.25, RY1 + 0.25):  # the stringers, and rope rails on posts
        for k in range(n_st):
            xa = RX0 + k * run
            top = 0.75 * (k + 1) - 0.375
            dk.box((xa + run / 2, yy, (top + 0.5) / 2), (run + 0.02, 0.5, top + 0.5), "Oak")
        posts = [RX0 + 0.4, RX0 + 6.25, DX0 - 0.3]
        prev = None
        for px in posts:
            z0 = max(0.0, (px - RX0) / (DX0 - RX0) * DZ)
            dk.cyl((px, yy, z0 + 2.2), 0.22, 4.4, "Oak", seg=8)
            dk.sphere((px, yy, z0 + 4.45), 0.26, "OakLight", seg=8)
            if prev is not None:
                hemp(dk, prev, (px, yy, z0 + 3.9), sag=0.35)
            prev = (px, yy, z0 + 3.9)

    # --- the longhouse on the platform: posts, a long hearth with a cauldron, sleeping benches,
    #     the high seat at the east end, a loom, a sea chest, a game of tafl left mid-play
    so = Mesh("Viking_Solid")
    ex = Mesh("Viking_Exhibits")
    for x in TIES[1:4]:
        for yy in (-11.0, 9.0):
            so.box((x, yy, (DZ + 30.0) / 2), (1.4, 1.4, 30.0 - DZ), "Oak", bevel=0.1)
            for zz in (DZ + 0.6, 28.8):
                so.box((x, yy, zz), (1.75, 1.75, 0.5), "WalnutDark", bevel=0.08)  # its collars
            interlace(ct, facing((x - 0.71, yy, DZ + 1.4), (-1, 0, 0), spin=90), 6.0, 0.9, "OakLight")
            for s in (-1, 1):  # braces up to the tie beam
                rf.rod((x, yy, 26.5), (x, yy + s * 3.2, 30.0), 0.25, "Oak", seg=6)
    # the hearth: a kerb of field stones round a bed of ash, charred logs, the cauldron on its tripod
    HX0, HX1, HY0, HY1 = -14.0, 8.0, -3.0, 1.0
    ex.box(((HX0 + HX1) / 2, (HY0 + HY1) / 2, DZ + 0.3), (HX1 - HX0, HY1 - HY0, 0.1), "BrickDark")
    for k in range(16):
        ex.box((HX0 + 0.8 + k * 1.3, (HY0 + HY1) / 2 + 0.6 * (_rnd(k, 4) - 0.5), DZ + 0.4), (1.0, 1.6, 0.1), "Black",
               rz=40 * _rnd(k, 6))
    n = 0
    for (xa, ya, xb, yb) in ((HX0, HY0, HX1, HY0), (HX1, HY0, HX1, HY1), (HX1, HY1, HX0, HY1), (HX0, HY1, HX0, HY0)):
        Lh = math.hypot(xb - xa, yb - ya)
        for k in range(int(Lh / 0.95)):
            t_ = (k + 0.5) * 0.95 / Lh
            lump(ex, (xa + (xb - xa) * t_, ya + (yb - ya) * t_, DZ + 0.3), 0.48 + 0.1 * _rnd(n, 8), n * 2.3)
            n += 1
    for k, (xa, xb, yo) in enumerate(((-11, -5, -1.4), (-9, -4.5, -0.4), (2, 6.5, -1.6))):
        ex.rod((xa, yo, DZ + 0.45), (xb, yo + 0.5, DZ + 0.5), 0.32, "WalnutDark", seg=8)
        for j in range(5):  # charred cracks
            xc = xa + (xb - xa) * (j + 0.5) / 5
            ex.rod((xc, yo + 0.1 * (j % 2), DZ + 0.76), (xc + 0.15, yo + 0.55, DZ + 0.62), 0.05, "Black", seg=4)
    tx, ty = -3.0, -1.0
    apex = Vector((tx, ty, DZ + 7.6))
    for k in range(3):
        a_ = 2 * math.pi * k / 3 + 0.4
        foot = Vector((tx + math.cos(a_) * 2.6, ty + math.sin(a_) * 2.6, DZ + 0.2))
        so.rod(foot, apex + (foot - apex).normalized() * -0.3, 0.14, "Lead", seg=6)
    for k in range(9):  # the chain
        so.torus((tx, ty, DZ + 7.3 - k * 0.28), 0.1, 0.03, "Lead", axis="X" if k % 2 else "Y", seg=8, ring=4)
    lathe(so, (tx, ty, DZ + 2.1), [(0, 0), (0.6, 0.05), (1.05, 0.45), (1.2, 1.0), (1.1, 1.55), (1.15, 1.65), (1.0, 1.7)],
          "Lead", seg=20)
    for s in (-1, 1):
        so.rod((tx + s * 1.1, ty, DZ + 3.75), (tx, ty, DZ + 4.8), 0.04, "Lead", seg=4)
    # sleeping benches along both long sides, with furs, bowls, a drinking horn and the tafl game
    for (y0, y1) in ((DY1 - 2.2, DY1 - 0.15), (DY0 + 0.15, DY0 + 2.2)):
        so.box(((DX0 + DX1) / 2 - 1.5, (y0 + y1) / 2, DZ + 0.6), (DX1 - DX0 - 5.0, y1 - y0, 1.2), "Walnut", bevel=0.08)
        so.box(((DX0 + DX1) / 2 - 1.5, y0 + 0.1 if y0 > 0 else y1 - 0.1, DZ + 1.3), (DX1 - DX0 - 5.0, 0.25, 0.25),
               "Oak")  # its edge board
        for k in range(5):
            xf = DX0 + 4.0 + k * 10.5 + 2.0 * _rnd(k, 12)
            ex.box((xf, (y0 + y1) / 2, DZ + 1.25), (3.2, y1 - y0 - 0.3, 0.12), "CoirDark" if k % 2 else "Coir",
                   rz=8 * (_rnd(k, 13) - 0.5), bevel=0.05)
    by = DY1 - 1.2
    for k, xb in enumerate((-2.5, -1.2, 0.3)):  # wooden bowls and a jug
        lathe(ex, (xb, by, DZ + 1.32), [(0, 0), (0.3, 0.02), (0.45, 0.2), (0.5, 0.35), (0.44, 0.36), (0.38, 0.2), (0, 0.18)],
              "Oak", seg=14)
    sweep(ex, [(2.0, by, DZ + 1.5), (2.8, by + 0.2, DZ + 1.6), (3.5, by + 0.15, DZ + 1.95), (3.8, by, DZ + 2.4)],
          [0.05, 0.13, 0.2, 0.26], "Ivory", seg=10)  # a drinking horn on its side
    ex.torus((3.8, by, DZ + 2.4), 0.27, 0.05, "Brass", axis="Z", seg=14, ring=5)
    gx_, gy_ = 12.0, by
    ex.box((gx_, gy_, DZ + 1.38), (2.2, 1.6, 0.16), "Oak", bevel=0.03)  # the tafl board
    for k in range(12):
        ex.box((gx_ - 0.99 + k * 0.18, gy_, DZ + 1.475), (0.02, 1.4, 0.03), "Black")
    for k in range(9):
        ex.box((gx_, gy_ - 0.72 + k * 0.18, DZ + 1.475), (1.98, 0.02, 0.03), "Black")
    for k in range(14):
        i_, j_ = int(_rnd(k, 20) * 11), int(_rnd(k, 21) * 8)
        ex.cyl((gx_ - 0.9 + i_ * 0.18, gy_ - 0.63 + j_ * 0.18, DZ + 1.53), 0.07, 0.14, "Black" if k < 9 else "Ivory", seg=8)
    ex.cyl((gx_ + 0.0, gy_ + 0.0, DZ + 1.6), 0.09, 0.28, "Gold", seg=8)  # the king
    ex.sphere((gx_, gy_, DZ + 1.78), 0.08, "Gold", seg=8)
    # the high seat at the east end, facing down the hall, between its carved pillars
    hx_, hy_ = 25.5, -1.0
    so.box((hx_, hy_, DZ + 0.8), (2.6, 3.4, 1.6), "Walnut", bevel=0.1)
    so.box((hx_ + 1.15, hy_, DZ + 3.2), (0.4, 3.4, 4.8), "Walnut", bevel=0.08)
    for s in (-1, 1):
        so.box((hx_ - 0.2, hy_ + s * 1.65, DZ + 2.3), (2.4, 0.3, 1.4), "Walnut", bevel=0.06)  # its arms
        ex.sphere((hx_ - 1.3, hy_ + s * 1.65, DZ + 3.05), 0.22, "OakLight", seg=8)
        so.cyl((hx_ + 1.4, hy_ + s * 2.3, DZ + 3.6), 0.35, 7.2, "Oak", seg=10)  # the high-seat pillars
        so.sphere((hx_ + 1.4, hy_ + s * 2.3, DZ + 7.6), 0.55, "OakLight", seg=10, sz=1.3)
        so.rod((hx_ + 1.4, hy_ + s * 2.3, DZ + 7.9), (hx_ + 0.7, hy_ + s * 2.3, DZ + 8.4), 0.22, "OakLight", seg=6)
        for k in range(4):
            ex.torus((hx_ + 1.4, hy_ + s * 2.3, DZ + 1.5 + k * 1.5), 0.38, 0.06, "Velvet", axis="Z", seg=12, ring=5)
    ex.box((hx_ + 0.2, hy_, DZ + 1.7), (2.4, 3.2, 0.25), "CoirDark", rx=0, bevel=0.1)  # a fur over the seat
    ex.box((hx_ + 1.0, hy_, DZ + 3.0), (0.2, 3.0, 2.6), "CoirDark", ry=-8, bevel=0.08)
    interlace(ct, facing((hx_ + 0.93, hy_ + 1.5, DZ + 4.9), (-1, 0, 0)), 3.0, 0.7, "OakLight")
    # the loom: a warp-weighted loom leaning on its frame, a striped cloth half woven, clay weights
    lx_, ly_ = -25.0, 6.4
    for s in (-1, 1):
        so.rod((lx_ + s * 2.4, ly_, DZ), (lx_ + s * 2.4, ly_ + 1.6, DZ + 8.0), 0.2, "Oak", seg=8)
    so.rod((lx_ - 2.7, ly_ + 1.5, DZ + 7.5), (lx_ + 2.7, ly_ + 1.5, DZ + 7.5), 0.22, "Oak", seg=8)  # the cloth beam
    so.rod((lx_ - 2.5, ly_ + 0.8, DZ + 4.0), (lx_ + 2.5, ly_ + 0.8, DZ + 4.0), 0.1, "Walnut", seg=6)  # the shed rod
    for k in range(6):  # the woven cloth, rolled down from the beam
        colour = ("Velvet", "Ochre", "CardBlue", "Velvet", "Paper", "Ochre")[k]
        z_ = DZ + 7.2 - k * 0.42
        ex.box((lx_, ly_ + 1.45 - 0.08 * k, z_), (4.4, 0.08, 0.42), colour, rx=-11)
    for k in range(22):  # the warp threads and their loom weights
        xw = lx_ - 2.1 + k * 0.2
        top = Vector((xw, ly_ + 1.0, DZ + 4.75))
        bot = Vector((xw, ly_ + 0.55 - 0.08 * (k % 2), DZ + 1.6 + 0.25 * (k % 2)))
        ex.rod(top, bot, 0.02, "Paper", seg=3)
        if k % 2 == 0:
            ex.torus(tuple(bot - Vector((0, 0, 0.25))), 0.17, 0.08, "Terracotta", axis="Y", seg=10, ring=5)
    # the sea chest, iron-bound, its lid propped open on furs
    cx_, cy_ = -13.0, -9.0
    so.box((cx_, cy_, DZ + 0.75), (3.2, 1.8, 1.5), "Walnut", bevel=0.06)
    for xx in (cx_ - 1.0, cx_ + 1.0):
        so.box((xx, cy_, DZ + 0.76), (0.18, 1.86, 1.54), "Lead")
    ex.box((cx_, cy_ + 1.1, DZ + 2.0), (3.2, 0.2, 1.8), "Walnut", rx=-20, bevel=0.05)
    ex.box((cx_, cy_ + 0.2, DZ + 1.55), (2.8, 1.2, 0.12), "CoirDark", rx=5)
    lectern_sign(ex, -27.5, -11.5, 90, "LonghouseCard", ["THE LONGHOUSE", "A WHOLE FAMILY SLEPT HERE"], z0=DZ)

    # --- the exhibits on the floor: the dragon prow, the rune stone, the warrior's grave, the
    #     weapons and helmets cases, the silver hoard, the voyages map, a tapestry, shields
    gl_ = gl
    pr = Mesh("Viking_Prow")
    dragon_prow(so, pr, 40.5, 0.0)
    ro = Mesh("Viking_Ropes")
    corners = [(49.0, -5.2), (35.8, -5.2), (35.8, 5.2), (49.0, 5.2)]
    for c_ in corners:
        stanchion(ro, *c_)
    for a_, b_ in zip(corners, corners[1:]):
        rope(ro, (a_[0], a_[1], 2.9), (b_[0], b_[1], 2.9))
    lectern_sign(ex, 34.0, -7.5, 90, "ProwCard", ["DRAGON PROW", "FOUND IN A BOG, STILL CROSS"])
    rs = Mesh("Viking_RuneStone")
    rune_stone(so, rs, 42.5, 19.5, -25)
    for (a_, b_) in (((38.0, 16.0), (38.0, 23.8)), ((38.0, 16.0), (47.0, 14.5))):
        stanchion(ro, *a_)
        stanchion(ro, *b_)
        rope(ro, (a_[0], a_[1], 2.9), (b_[0], b_[1], 2.9))
    lectern_sign(ex, 36.0, 13.5, 120, "RuneCard", ["RUNE STONE", "IT SAYS: ULF WAS HERE"])
    # the warrior's grave: a low case by the south-west wall, glass on top
    gx0, gy0 = -46.5, -21.5
    so.box((gx0 + 5.6, gy0, 0.9), (12.4, 4.2, 1.8), "Walnut", bevel=0.12)
    so.box((gx0 + 5.6, gy0, 1.9), (12.8, 4.6, 0.2), "GoldDark", bevel=0.05)
    ex.box((gx0 + 5.6, gy0, 2.1), (12.0, 3.8, 0.1), "BrickDark")  # the earth he lies in
    for k in range(10):
        lump(ex, (gx0 + 0.3 + k * 1.2, gy0 + (1.5 if k % 2 else -1.5), 2.2), 0.28, k * 3.1)
    warrior(ex, gx0 + 0.3, gy0, 2.15)
    round_shield(ex, facing((gx0 + 8.6, gy0 - 1.0, 2.6), (0, -0.55, 1.0)), 1.15, "Velvet", "Ivory", "quarters")
    for ex_ in (-6.2, 6.2):
        for ey_ in (-2.1, 2.1):
            so.cyl((gx0 + 5.6 + ex_, gy0 + ey_, 2.9), 0.07, 1.8, "Brass", seg=6)
    for s_ in (-1, 1):  # the brass frame round its glass top
        so.box((gx0 + 5.6, gy0 + s_ * 2.15, 3.85), (12.6, 0.14, 0.12), "Brass")
        so.box((gx0 + 5.6 + s_ * 6.25, gy0, 3.85), (0.14, 4.4, 0.12), "Brass")
    gl_.box((gx0 + 5.6, gy0, 2.95), (12.2, 4.0, 1.8), "Glass")
    lectern_sign(ex, gx0 + 5.6, gy0 + 4.6, 0, "GraveCard", ["WARRIOR GRAVE", "HE WAS FACING THE OTHER WAY"])
    # the weapons case on the north wall, by the west corner
    back = wall_case(so, ex, gl_, north, -39.5, 7.0, 7.0, 2.2)
    sword(ex, back @ Matrix.Translation((-2.3, 6.2, 0)), 5.0)
    for k, xa_ in enumerate((-0.6, 1.0)):
        axe(ex, back @ Matrix.Translation((xa_, 1.7, 0.08 * k)) @ Matrix.Rotation(math.radians(-6 + 12 * k), 4, "Z"), 4.6)
    spear(ex, back @ Matrix.Translation((2.6, 1.5, 0)), 4.4)
    lectern_sign(ex, -33.6, 21.2, 180, "WeaponsCard", ["SWORD, AXES, SPEAR", "SHARPER THAN THEY LOOK"])
    # the helmets case: the truth about horns
    back = wall_case(so, ex, gl_, north, 27.5, 6.0, 4.8, 2.6)
    hm = back @ Matrix.Translation((0, 0, 1.1))
    for k, horned in enumerate((False, True)):
        p = hm @ Vector((-1.5 + 3.0 * k, 1.36, 0))
        helmet(ex, (p.x, p.y, p.z), horned)
    lectern_sign(ex, 21.8, 21.0, 180, "HornsCard", ["THE TRUTH ABOUT HORNS", "VIKINGS NEVER WORE THEM"])
    # the silver hoard, on a plinth in the south-east: coins spilled from a pot, arm rings, a brooch
    hx2, hy2 = 42.5, -18.0
    so.box((hx2, hy2, 1.6), (4.4, 4.4, 3.2), "Walnut", bevel=0.12)
    so.box((hx2, hy2, 3.3), (4.8, 4.8, 0.2), "GoldDark", bevel=0.05)
    ex.box((hx2, hy2, 3.45), (4.2, 4.2, 0.1), "Velvet")
    lathe(ex, (hx2 + 0.9, hy2 + 0.8, 3.5), [(0, 0), (0.5, 0.0), (0.75, 0.45), (0.72, 0.95), (0.45, 1.25), (0.5, 1.4),
                                           (0.42, 1.42)], "Terracotta", seg=16, M=Matrix.Rotation(math.radians(70), 4, "X"))
    for k in range(26):
        a_ = _rnd(k, 50) * 2.4 + 3.4
        d_ = 0.4 + 1.4 * _rnd(k, 51)
        ex.cyl((hx2 + 0.9 + math.cos(a_) * d_ * 0.8, hy2 + 0.3 + math.sin(a_) * d_, 3.53 + 0.03 * (k % 3)), 0.17, 0.04,
               "Sheet", seg=10)
    for k, (dx_, dy_) in enumerate(((-1.2, -0.8), (-0.6, -1.4), (-1.4, 0.6))):
        ex.torus((hx2 + dx_, hy2 + dy_, 3.58), 0.42, 0.07, "Sheet", axis="Z", seg=18, ring=6)
    ex.torus((hx2 - 0.2, hy2 + 1.1, 3.6), 0.6, 0.1, "Sheet", axis="Z", seg=22, ring=6)  # a neck ring
    for k in range(22):
        a_ = 2 * math.pi * k / 22
        ex.sphere((hx2 - 0.2 + math.cos(a_) * 0.6, hy2 + 1.1 + math.sin(a_) * 0.6, 3.66), 0.06, "SheetShade", seg=5)
    ex.sphere((hx2 + 1.4, hy2 - 1.3, 3.58), 0.3, "Gold", seg=10, sz=0.35)  # a tortoise brooch
    for ex_ in (-2.05, 2.05):
        for ey_ in (-2.05, 2.05):
            so.cyl((hx2 + ex_, hy2 + ey_, 4.75), 0.07, 2.7, "Brass", seg=6)
    for s_ in (-1, 1):
        so.box((hx2, hy2 + s_ * 2.08, 6.15), (4.3, 0.14, 0.15), "Brass")
        so.box((hx2 + s_ * 2.08, hy2, 6.15), (0.14, 4.3, 0.15), "Brass")
    gl_.box((hx2, hy2, 4.75), (4.0, 4.0, 2.7), "Glass")
    lectern_sign(ex, hx2 - 4.4, hy2 + 0.5, 90, "HoardCard", ["SILVER HOARD", "BURIED, NEVER FETCHED"])
    # the voyages map on the west wall, north of the door, under its own lamp
    mpM = facing((-W + IN + 0.75, 15.5, 8.6), (1, 0, 0))  # in front of the battens
    obox(wd, mpM, (0, 0, 0), (11.6, 8.4, 0.3), "Oak", bevel=0.08)
    obox(ex, mpM, (0, 0, 0.25), (10.8, 7.6, 0.1), "CardBlue")
    lands = {
        "Scandinavia": [(1.2, 3.6), (2.4, 3.4), (3.6, 2.6), (4.0, 1.2), (3.2, -0.6), (2.8, -1.2), (2.0, -0.4),
                        (1.4, 0.6), (0.6, 1.6), (0.4, 2.8)],
        "Europe": [(0.6, -1.8), (2.0, -1.6), (3.2, -1.8), (5.2, -1.6), (5.2, -3.6), (-0.4, -3.6), (-0.8, -2.8)],
        "Britain": [(-1.4, 0.8), (-0.8, 1.2), (-0.7, 0.2), (-0.4, -0.9), (-1.3, -1.2), (-1.0, -0.3), (-1.6, 0.0)],
        "Ireland": [(-2.6, 0.0), (-2.0, 0.3), (-1.9, -0.5), (-2.5, -0.7)],
        "Iceland": [(-3.6, 2.6), (-2.6, 2.8), (-2.3, 2.3), (-3.2, 2.0), (-3.8, 2.2)],
        "Greenland": [(-5.2, 3.6), (-4.4, 3.6), (-4.2, 2.6), (-4.7, 1.4), (-5.2, 2.0)],
    }
    for pts in lands.values():
        ex.blade(pts, 0.1, "Paper", mpM @ Matrix.Translation((0, 0, 0.35)))
    routes = [((2.0, 1.0), (0.2, 0.9), (-0.9, 0.6)), ((2.2, 1.6), (-0.5, 2.3), (-2.8, 2.4)),
              ((-2.8, 2.4), (-3.9, 2.4), (-4.5, 2.2)), ((2.6, 0.2), (1.0, -1.0), (-0.3, -2.4)),
              ((3.4, 0.8), (4.6, 0.2), (4.8, -1.4))]
    for rt in routes:
        for p, q in zip(rt, rt[1:]):
            ex.rod(mpM @ Vector((p[0], p[1], 0.42)), mpM @ Vector((q[0], q[1], 0.42)), 0.05, "Velvet", seg=4)
        mx_, my_ = rt[1]
        ex.blade([(-0.3, 0), (0.3, 0), (0.42, 0.14), (-0.42, 0.14)], 0.03, "Black",
                 mpM @ Matrix.Translation((mx_, my_ + 0.12, 0.45)))
        ex.blade([(-0.03, 0.14), (0.03, 0.14), (0.03, 0.55), (-0.03, 0.55)], 0.03, "Black",
                 mpM @ Matrix.Translation((mx_, my_ + 0.12, 0.45)))
    for k in range(8):  # a compass rose
        a_ = math.pi * k / 4
        r_ = 0.7 if k % 2 == 0 else 0.4
        ex.blade([(0, 0), (math.cos(a_ - 0.25) * 0.15, math.sin(a_ - 0.25) * 0.15), (math.cos(a_) * r_, math.sin(a_) * r_),
                  (math.cos(a_ + 0.25) * 0.15, math.sin(a_ + 0.25) * 0.15)], 0.03, "Gold",
                 mpM @ Matrix.Translation((-4.2, -2.5, 0.45)))
    plq = mpM @ Matrix.Translation((0, -5.0, 0))
    obox(wd, plq, (0, 0, 0.05), (5.2, 1.1, 0.2), "WalnutDark", bevel=0.04)
    pc = plq @ Vector((0, 0, 0.17))
    nrm = (plq.to_3x3() @ Vector((0, 0, 1))).normalized()
    upv = (plq.to_3x3() @ Vector((0, 1, 0))).normalized()
    sign_face("MapPlaque", ["VIKING VOYAGES"], tuple(pc), tuple(nrm), tuple(upv), 4.8, 0.85, "card")
    # the tapestry on the south wall: striped borders, a fleet of ships on a woven sea, tassels
    tM = facing((10.5, -D + IN + 0.85, 13.0), (0, 1, 0))  # between the wall posts at 0 and 21
    ex.rod(tM @ Vector((-8.6, 4.0, 0.2)), tM @ Vector((8.6, 4.0, 0.2)), 0.16, "Oak", seg=8)
    for s in (-1, 1):
        ex.sphere(tuple(tM @ Vector((s * 8.75, 4.0, 0.2))), 0.28, "OakLight", seg=8)
    obox(ex, tM, (0, 0, 0.05), (16.0, 8.0, 0.06), "Paper")
    for k, (yb, hb, colour) in enumerate(((3.5, 0.7, "Velvet"), (2.95, 0.3, "Ochre"), (-3.5, 0.7, "Velvet"),
                                         (-2.95, 0.3, "Ochre"))):
        obox(ex, tM, (0, yb, 0.11), (16.0, hb, 0.04), colour)
    for k in range(5):  # the ships
        sx_ = -6.0 + k * 3.0
        sM = tM @ Matrix.Translation((sx_, -1.0 + 0.3 * (k % 2), 0.12))
        ex.blade([(-1.2, 0), (-0.8, -0.35), (0.8, -0.35), (1.2, 0), (1.35, 0.45), (1.0, 0.1), (-1.0, 0.1), (-1.35, 0.45)],
                 0.03, "Black", sM)
        ex.blade([(-0.04, 0.05), (0.04, 0.05), (0.04, 2.2), (-0.04, 2.2)], 0.03, "Black", sM)
        for j in range(3):
            ex.blade([(-0.75 + j * 0.5, 0.6), (-0.25 + j * 0.5, 0.6), (-0.25 + j * 0.5, 2.0), (-0.75 + j * 0.5, 2.0)],
                     0.03, ("Velvet", "Ochre", "Velvet")[j], sM @ Matrix.Translation((0, 0, 0.005)))
    for k in range(33):  # the woven sea, a zig-zag
        x_a = -8.0 + k * 0.5
        ex.rod(tM @ Vector((x_a, -1.9 + 0.25 * (k % 2), 0.14)), tM @ Vector((x_a + 0.5, -1.9 + 0.25 * ((k + 1) % 2), 0.14)),
               0.05, "CardBlue", seg=4)
    for k in range(24):
        x_a = -7.7 + k * 0.67
        ex.rod(tM @ Vector((x_a, -4.0, 0.06)), tM @ Vector((x_a, -4.6, 0.06)), 0.06, "Ochre", seg=4)
    museum_bench(so, 10.5, -21.3)
    # round shields hung along the walls, between the lamps
    sh = [(north, -26.0), (north, -15.5), (north, -5.0), (north, 26.0), (north, 37.0),
          (south, -36.0), (south, -26.0), (south, -15.5), (south, -5.0), (south, 26.0), (south, 37.0),
          (east, 15.5), (east, -15.5), (west, -15.5), (west, -21.5)]
    sd = Mesh("Viking_Shields")
    for k, (wall, u) in enumerate(sh):
        c = wall_point(wall, u, 10.5, 0.62)
        round_shield(sd, facing(c, wall_normal(wall), spin=35 * k), 1.45,
                     ("Velvet", "Black", "CardBlue", "Ochre", "Ivory")[k % 5],
                     ("Ivory", "Ochre", "Ivory", "Black", "Velvet")[k % 5],
                     ("half", "quarters", "cross", "half", "quarters")[k % 5])
        # the spears crossed behind every other one
        if k % 3 == 0:
            for s in (-1, 1):
                M = facing(wall_point(wall, u, 10.5, 0.45), wall_normal(wall), spin=90 + s * 28)
                spear(sd, M @ Matrix.Translation((0, -3.2, 0)), 5.2)

    # --- lamps: brass wall lamps (the museum's own) along both long walls, between the posts;
    #     their shades glow (Viking_LampGlow)
    lg = Mesh("Viking_LampGlow")
    LAMPGLOW["mesh"] = lg
    dc = Mesh("Viking_Lamps")
    for x, yy, face in [(x_, D - IN, -1) for x_ in LAMPS_X] + [(x_, -D + IN, 1) for x_ in LAMPS_X]:
        wall_lamp(dc, x, yy + face * 0.6, 13.8, face)  # its back plate clear of the battens
    LAMPGLOW.clear()

    objs = [m_.finish(coll, mat) for m_ in (st, wd, fr, rf, gl, fl, dk, ct, so, ex, pr, rs, sd, ro, lg, dc)]
    anchor = Mesh("Viking_Anchor")
    anchor.box((0, 0, 0), (0.2, 0.2, 0.2), "Ink")
    objs.append(anchor.finish(coll, mat))
    return objs


# ------------------------------------------------------------------ THE OCEAN HALL
# (the user, 2026-11-24: "let's now work on the ocean hall... just like an ocean themed room. And
# try to just use the colors we have so we don't have to keep re-importing the color palette")
# A Victorian natural-history hall: cast-iron columns and arched ribs carry a vault with a glazed
# lantern down the middle, and a blue whale's skeleton hangs under it over the sunken pit. Glass
# tanks stand along the long walls; a reef tank, a diving bell and a giant clam stand in the pit.
# Only the palette's existing colours (no re-upload).
# Plan box (480, 170, 160, 200) -> 80 x 100 studs, centre plan (560, 270). Blender x = (px-560)/2,
# y = -(py-270)/2. Walls (inner faces): north y +49.5, south y -49.5, west x -39.5, east x +39.5.
# Openings: the north door to Space x -6..6, the south door to the Viking Hall x -6..6 (24 high).
# THE PIT (OceanPit, plan 505,200,110,140): x -27.5..27.5, y -35..35, floor -4; its ramps (greybox
# wedges) x -6..6, north y 25..35 and south y -35..-25, rising to 0 at the pit's edge.
# HEIGHT: the walls go up to 26, the vault rises to 35.5 at the lantern, whose glass is at 37.7
# (MuseumLayout ceiling 38). The whale hangs from 25 up: never below 24 over any floor.
OCEAN = {
    "box": (480, 170, 160, 200), "ceiling": 38,
    "candles": [(0, 0, 4.5), (-37.5, 16.5, 10.0), (37.5, -16.5, 10.0)],
}

OC_SPRING, OC_CROWN, OC_LANTERN = 26.0, 35.5, 8.0  # the vault: walls to 26, 35.5 at the lantern's edge


def oc_vault_z(ax, W=40.0, IN=0.5):
    """The vault's rib line: its height at distance ax from the middle (ax from the lantern's edge to the wall)."""
    t = (W - IN - ax) / (W - IN - OC_LANTERN)
    return OC_SPRING + (OC_CROWN - OC_SPRING) * math.sin(max(0.0, min(1.0, t)) * math.pi / 2)


def fish_outline(L, H):
    """A fish's side view, nose at +x: an oval body and a forked tail."""
    pts = []
    for k in range(6):
        a = math.pi * k / 6
        pts.append((0.1 * L + 0.4 * L * math.cos(a), H / 2 * math.sin(a)))
    pts += [(-0.33 * L, 0.06 * H), (-0.5 * L, 0.45 * H), (-0.42 * L, 0.0), (-0.5 * L, -0.45 * H), (-0.33 * L, -0.06 * H)]
    for k in range(7, 12):
        a = math.pi * k / 6
        pts.append((0.1 * L + 0.4 * L * math.cos(a), H / 2 * math.sin(a)))
    return pts


def wave_outline(w=2.0, h=1.3):
    """One wave of the frieze, rolling to the right: a crest that curls over."""
    s = [(0, 0), (1.0, 0), (1.0, 0.11), (0.85, 0.27), (0.72, 0.58), (0.75, 0.81), (0.85, 0.88), (0.78, 1.0),
         (0.62, 1.01), (0.47, 0.88), (0.35, 0.62), (0.2, 0.31), (0.05, 0.14), (0, 0.11)]
    return [(x * w, y * h) for x, y in s]


def wall_lamp_x(m, x, y, z, face):
    """wall_lamp on an east or west wall: the same lamp turned to face along x."""
    m.cyl((x + face * 0.05, y, z), 0.55, 0.12, "Brass", seg=14, axis="X")
    a = Vector((x + face * 0.1, y, z))
    b = Vector((x + face * 0.8, y, z + 0.35))
    c = Vector((x + face * 1.2, y, z + 1.0))
    m.rod(a, b, 0.09, "Brass", seg=6)
    m.rod(b, c, 0.09, "Brass", seg=6)
    m.cyl((c.x, c.y, c.z + 0.2), 0.18, 0.35, "Brass", seg=10)
    glow_mesh(m).cyl((c.x, c.y, c.z + 0.75), 0.25, 0.8, "Cream", seg=12, r2=0.48)
    m.cyl((c.x, c.y, c.z + 1.17), 0.5, 0.06, "GoldDark", seg=12)


def coral_branch(m, a, d, length, r, depth, colour, seed):
    """Branching coral: a rod that forks twice more toward its tips."""
    d = Vector(d).normalized()
    b = Vector(a) + d * length
    m.rod(a, b, r, colour, seg=5, r2=r * 0.75)
    if depth <= 0:
        m.sphere(tuple(b), r * 0.9, colour, seg=6)
        return
    side = d.cross(Vector((0, 0, 1)))
    if side.length < 1e-3:
        side = Vector((1, 0, 0))
    side.normalize()
    turn = Matrix.Rotation(_rnd(seed, depth) * 6.28, 3, d)
    side = turn @ side
    for s in (-1, 1):
        nd = (d * 0.8 + side * s * (0.55 + 0.2 * _rnd(seed, s + 3))).normalized()
        coral_branch(m, b, nd, length * 0.72, r * 0.75, depth - 1, colour, seed * 1.7 + s)


def kelp(m, M, h, w, colour, seed):
    """A kelp frond: a long wavy strap, in the local xy plane of M, rising along y."""
    n = 10
    right, left = [], []
    for k in range(n + 1):
        t = k / n
        yk = h * t
        xk = 0.35 * math.sin(t * 5.0 + seed)
        wk = w * (0.35 + 0.65 * math.sin(math.pi * min(1.0, t * 1.15) * 0.5 + 0.3)) * (1.0 - 0.6 * t)
        right.append((xk + wk, yk))
        left.append((xk - wk, yk))
    m.blade(right + list(reversed(left)), 0.04, colour, M)


def jellyfish(m, c, r, bell="AmethystLight", trail="Amethyst", seed=0):
    """A moon jelly: a domed bell and trailing tentacles."""
    c = Vector(c)
    lathe(m, tuple(c), [(0, r * 0.75), (r * 0.5, r * 0.68), (r * 0.85, r * 0.42), (r, 0.0), (r * 0.82, -0.05),
                        (0, 0.12)], bell, seg=14)
    for k in range(7):
        a = 2 * math.pi * k / 7
        p = c + Vector((math.cos(a) * r * 0.7, math.sin(a) * r * 0.7, 0))
        for j in range(4):
            q = p + Vector((0.18 * math.sin(j * 1.3 + k + seed), 0.18 * math.cos(j * 1.1 + k), -r * 0.7))
            m.rod(p, q, 0.035, trail, seg=4)
            p = q
    for k in range(4):  # the frilly arms in the middle
        a = 2 * math.pi * k / 4 + 0.4
        m.rod(c, c + Vector((math.cos(a) * r * 0.25, math.sin(a) * r * 0.25, -r * 1.3)), 0.07, bell, seg=4, r2=0.02)


def stone(m, c, r, seed, colour="FossilDark", flat=0.75):
    """A smooth river stone (an icosphere subdivided twice, lumped): rounder than lump()."""
    t = bmesh.new()
    bmesh.ops.create_icosphere(t, subdivisions=2, radius=r)
    for v in t.verts:
        v.co *= _bump(v.co / r, seed)
    m._commit(t, colour, Matrix.Translation(Vector(c)) @ Matrix.Diagonal((1.0, 0.85, flat, 1)))


def clam_valve(m, M, colour, rim, R=3.1, H=1.4, lobes=6):
    """One valve of a giant clam: a deep cupped shell with ribs fanning out to a zig-zag rim, given
    an inside face as well (a shell seen from both sides). Built cup-up about M's origin."""
    t = bmesh.new()
    seg, rings = 48, 7

    def pt(k, j, inner):
        f = k / (rings - 1)
        a = 2 * math.pi * j / seg
        r = R * f * (0.93 if inner else 1.0)
        z = H * f ** 1.7 + 0.32 * f ** 2 * math.sin(lobes * a) + (0.12 if inner else 0.0)
        return (r * math.cos(a), r * math.sin(a), z)
    outer = [[t.verts.new(pt(k, j, False)) for j in range(seg)] for k in range(1, rings)]
    inner = [[t.verts.new(pt(k, j, True)) for j in range(seg)] for k in range(1, rings)]
    bot_o = t.verts.new((0, 0, 0))
    bot_i = t.verts.new((0, 0, 0.12))
    for j in range(seg):
        j2 = (j + 1) % seg
        t.faces.new((bot_o, outer[0][j2], outer[0][j]))
        t.faces.new((bot_i, inner[0][j], inner[0][j2]))
        for k in range(rings - 2):
            t.faces.new((outer[k][j], outer[k][j2], outer[k + 1][j2], outer[k + 1][j]))
            t.faces.new((inner[k][j], inner[k + 1][j], inner[k + 1][j2], inner[k][j2]))
        t.faces.new((outer[-1][j], outer[-1][j2], inner[-1][j2], inner[-1][j]))
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    m._commit(t, colour, M)
    # the rim's lip, a ring of short rods round the zig-zag
    pts = [M @ Vector(pt(rings - 1, j, False)) for j in range(seg)]
    for a_, b_ in zip(pts, pts[1:] + pts[:1]):
        m.rod(a_, b_, 0.09, rim, seg=4)


def ocean_tank(so, ex, gl, wa, wall, u, length, depth, back):
    """A glass tank on a walnut stand against a wall. Returns its frame (x along the wall, y up,
    z out of the wall; the tank's floor at y 2.8, its water up to y 10.6, back panel at z -depth/2)."""
    n = wall_normal(wall)
    c = wall_point(wall, u, 0, 0.4 + depth / 2)
    M = facing((c.x, c.y, 0), n)
    obox(so, M, (0, 1.1, 0), (length, 2.2, depth), "Walnut", bevel=0.1)
    obox(so, M, (0, 2.27, 0), (length + 0.2, 0.14, depth + 0.2), "Brass", bevel=0.03)
    for sx in (-1, 1):
        for sz in (-1, 1):
            obox(so, M, (sx * (length / 2 - 0.12), 7.0, sz * (depth / 2 - 0.12)), (0.24, 9.4, 0.24), "Lead")
    obox(so, M, (0, 2.45, 0), (length, 0.2, depth), "Lead")
    obox(so, M, (0, 11.78, 0), (length + 0.1, 0.3, depth + 0.1), "Lead")
    obox(so, M, (0, 12.3, 0), (length + 0.5, 0.75, depth + 0.4), "Walnut", bevel=0.08)  # the hood
    obox(so, M, (0, 12.72, 0), (length + 0.7, 0.12, depth + 0.6), "GoldDark", bevel=0.03)
    obox(gl, M, (0, 7.08, 0), (length - 0.3, 9.1, depth - 0.3), "Glass")
    obox(ex, M, (0, 7.0, -depth / 2 + 0.2), (length - 0.4, 8.4, 0.1), back)
    obox(ex, M, (0, 2.75, 0), (length - 0.45, 0.3, depth - 0.45), "Coir")  # sand
    obox(wa, M, (0, 10.6, 0), (length - 0.36, 0.06, depth - 0.36), "BathWater")  # the water's surface
    return M


def tank_plaque(wd, ex, M, depth, key, title):
    """A small card on the tank's hood, its words placed by the game."""
    obox(wd, M, (0, 12.3, depth / 2 + 0.27), (5.4, 0.62, 0.1), "WalnutDark", bevel=0.02)
    obox(ex, M, (0, 12.3, depth / 2 + 0.31), (5.1, 0.48, 0.04), "Ink")
    c = M @ Vector((0, 12.3, depth / 2 + 0.34))
    n = (M.to_3x3() @ Vector((0, 0, 1))).normalized()
    up = (M.to_3x3() @ Vector((0, 1, 0))).normalized()
    sign_face(key, [title], tuple(c), tuple(n), tuple(up), 5.0, 0.45, "card")


def whale(m, cab):
    """A blue whale's skeleton, head north, hung under the lantern: skull and jaws, the spine with
    its processes, the ribs, the flippers' finger bones, chevrons under the tail."""
    Z0 = 31.4  # the spine's height over the middle

    def spine_z(y):
        return Z0 + 0.5 * math.cos((y - 2.0) / 22.0 * math.pi) - (0.0 if y > -12 else 0.08 * (-12 - y))

    # the skull: a broad, flat rostrum running forward from the braincase
    # (a sweep along y rings sideways by the radius and up/down by radius x squash: wide and flat)
    pts = [(0, y, spine_z(11.5) - 0.3 - 0.05 * (y - 11.5)) for y in (10.6, 11.6, 13.0, 15.0, 17.0, 19.0, 20.6, 21.6)]
    rad = [1.5, 2.1, 1.95, 1.65, 1.3, 0.95, 0.62, 0.32]
    sweep(m, pts, rad, "Ivory", seg=12, squash=0.45)
    m.sphere((0, 11.5, spine_z(11.5) + 0.35), 1.5, "Ivory", seg=12, sz=0.7)  # the braincase
    for s in (-1, 1):
        m.sphere((s * 2.4, 12.6, spine_z(12) - 0.2), 0.42, "FossilDark", seg=8)  # the eye sockets
        m.sphere((s * 0.45, 13.4, spine_z(13) + 0.55), 0.3, "FossilDark", seg=6, sz=0.5)  # the blowholes
        # the lower jaw: two great bowed bones from the hinge to the chin
        jp = [(s * (2.6 - 0.1 * k + 0.5 * math.sin(k / 9 * math.pi)), 11.2 + k * 1.15,
               spine_z(11) - 1.35 - 0.12 * math.sin(k / 9 * math.pi)) for k in range(10)]
        jp[-1] = (s * 0.35, jp[-1][1], jp[-1][2] + 0.1)
        sweep(m, jp, [0.42, 0.45, 0.44, 0.42, 0.4, 0.37, 0.33, 0.29, 0.24, 0.18], "Ivory", seg=8)
    # the spine: 46 vertebrae from the skull to the tail's tip
    for k in range(46):
        y = 9.9 - k * 0.68
        z = spine_z(y)
        f = k / 45
        r = 0.62 * (1 - f) + 0.12 * f
        m.cyl((0, y, z), r, 0.5, "Ivory", seg=10, axis="Y")
        if k < 34:
            m.box((0, y - 0.05, z + r + 0.55 * (1 - f) + 0.2), (0.14, 0.32, 1.1 * (1 - f) + 0.4), "Ivory", rx=-15)
        if 4 <= k < 30:
            w_ = 1.2 * (1 - f) + 0.5
            m.box((0, y, z - 0.05), (2 * (r + w_), 0.22, 0.14), "Ivory")
        if k >= 20 and k < 40:  # chevrons under the tail
            m.box((0, y, z - r - 0.35), (0.12, 0.2, 0.7 * (1 - f) + 0.2), "Ivory")
    # the ribs: 14 pairs, the longest in front
    for k in range(14):
        y = 9.2 - k * 0.72
        z = spine_z(y)
        f = k / 13
        span = 3.3 - 1.0 * f
        drop = 4.4 - 1.6 * f
        for s in (-1, 1):
            rp = []
            for j in range(7):
                a = j / 6 * math.pi * 0.85
                rp.append((s * (1.1 + span * math.sin(a)), y - 0.25 * j / 6, z - 0.1 - drop * (1 - math.cos(a)) / 1.6))
            sweep(m, rp, [0.17, 0.16, 0.15, 0.14, 0.12, 0.1, 0.07], "Ivory", seg=6)
    # the flippers: shoulder blade, arm, and four fingers of knuckle bones
    for s in (-1, 1):
        sc = Vector((s * 2.6, 8.2, spine_z(8) - 1.1))
        m.blade([(0, 0), (1.2, -0.6), (1.5, 0.6), (0.6, 1.2), (-0.4, 0.8)], 0.12, "Ivory",
                facing(tuple(sc), (s, 0, 0.25)))
        el = sc + Vector((s * 1.6, -1.2, -1.4))
        wr = el + Vector((s * 1.3, -1.0, -1.0))
        m.rod(sc, el, 0.28, "Ivory", seg=8, r2=0.24)
        m.rod(el, wr, 0.24, "Ivory", seg=8, r2=0.2)
        m.rod(el + Vector((0, 0.3, 0)), wr + Vector((0, 0.3, 0)), 0.18, "Ivory", seg=6)
        for j in range(4):
            p = wr + Vector((0, 0.35 - j * 0.32, 0))
            dj = Vector((s * 0.6, -0.42 - 0.06 * j, -0.32)).normalized()
            for kk in range(5 - (j % 2)):
                q = p + dj * (0.48 - 0.05 * kk)
                m.rod(p, q, 0.12 - 0.015 * kk, "Ivory", seg=6)
                m.sphere(tuple(q), 0.13 - 0.015 * kk, "Ivory", seg=6)
                p = q
    for s in (-1, 1):  # the little hip bones, all that is left of its legs
        m.rod((s * 0.8, -6.0, spine_z(-6) - 1.6), (s * 0.3, -7.6, spine_z(-7.6) - 1.3), 0.11, "Ivory", seg=6)
    # the steel cables it hangs from, up to the vault's ribs
    for y in (8.25, -8.25):
        for s in (-1, 1):
            cab.rod((s * 1.2, y, spine_z(y) + 0.1), (s * 3.0, y, OC_CROWN + 1.6), 0.05, "Lead", seg=4)
    cab.rod((0, 20.0, spine_z(20) + 0.1), (0, 24.75, OC_CROWN + 1.6), 0.05, "Lead", seg=4)
    cab.rod((0, -20.4, spine_z(-20.4) + 0.2), (0, -24.75, OC_CROWN + 1.6), 0.05, "Lead", seg=4)


def build_ocean(coll, mat):
    W, D = 40.0, 50.0
    IN = 0.5
    DOOR = 24
    PX, PY, PZ = 27.5, 35.0, -4.0  # the pit's half sizes and floor
    north = ("x", D - IN, -1, -W + IN, W - IN)
    south = ("x", -D + IN, 1, -W + IN, W - IN)
    west = ("y", -W + IN, 1, -D + IN, D - IN)
    east = ("y", W - IN, -1, -D + IN, D - IN)
    open_ns = [(-6.0, 6.0, 0, DOOR)]
    walls = [(north, open_ns), (south, open_ns), (west, []), (east, [])]
    RIBS = (-41.25, -24.75, -8.25, 8.25, 24.75, 41.25)  # the vault's ribs and the columns under them

    # --- the walls: walnut skirting, a dado of sea-green glazed tiles, a brass rail, deep blue
    #     plaster, a frieze of rolling waves, a cornice; the end walls rise to the vault
    wd = Mesh("OceanHall_Walls")
    tl = Mesh("OceanHall_Tiles")
    fr = Mesh("OceanHall_Frieze")
    for wall, ops in walls:
        axis, face, inward, u0, u1 = wall
        wall_band(wd, wall, 0, 0.6, 0.35, "WalnutDark", ops)
        wall_band(tl, wall, 0.6, 4.0, 0.2, "Black", ops)  # the grout behind the tiles
        for row in range(3):
            z0 = 0.62 + row * 1.12
            u = u0 + (1.1 if row % 2 else 0.0)
            pieces = [(u0, u)] if u > u0 else []
            while u < u1 - 0.05:
                pieces.append((u, min(u + 2.2, u1)))
                u += 2.2
            for k, (ua, ub) in enumerate(pieces):
                for o in ops:
                    if ua < o[0] < ub:
                        ub = o[0]
                    elif ua < o[1] < ub:
                        ua = o[1]
                    elif o[0] <= ua and ub <= o[1]:
                        ub = ua
                if ub - ua < 0.3:
                    continue
                p = wall_point(wall, (ua + ub) / 2, z0 + 0.54, 0.26)
                size = (ub - ua - 0.1, 0.14, 1.04) if axis == "x" else (0.14, ub - ua - 0.1, 1.04)
                tl.box(tuple(p), size, "Teal" if _rnd(k, row, face) > 0.3 else "Verdigris")
        wall_band(wd, wall, 4.0, 4.4, 0.5, "Brass", ops)
        wall_band(wd, wall, 4.4, 21.0, 0.25, "MirrorDark", ops)
        wall_band(fr, wall, 21.0, 23.0, 0.35, "BathWaterDeep", ops)
        for pu0, pu1, z0, z1 in band_pieces(u0, u1, 21.0, 23.0, ops):
            n = int((pu1 - pu0) / 2.0)
            if n < 1:
                continue
            step = (pu1 - pu0) / n
            Mf = wall_frame(wall, pu0, pu1, 21.25, 0.37)
            for k in range(n):
                fr.blade(wave_outline(step, 1.4), 0.05, "Verdigris", Mf @ Matrix.Translation((k * step, 0, 0)))
            for zz in (21.12, 22.88):
                fr.box(tuple(wall_point(wall, (pu0 + pu1) / 2, zz, 0.42)),
                       (pu1 - pu0, 0.1, 0.12) if axis == "x" else (0.1, pu1 - pu0, 0.12), "Brass")
        wall_band(wd, wall, 23.0, 24.4, 0.7, "Slate", [(o[0] - 1.6, o[1] + 1.6, o[2], 26.0) for o in ops])
        # up past the vault's springing (26), so the vault meets plaster, never a gap
        wall_band(wd, wall, 24.4, OC_SPRING + (1.0 if axis == "y" else 0.0), 0.25, "MirrorDark", [])
        if axis == "x":  # the end walls: plaster up under the vault and the lantern
            M = facing((0, face + inward * 0.15, 0), (0, inward, 0))
            lx = Vector(M.col[0][:3]).x
            prof = [(ax, oc_vault_z(ax) + 0.75) for ax in [W - IN - (W - IN - OC_LANTERN) * k / 12 for k in range(13)]]
            pts = [(-(W - IN), 24.4), (W - IN, 24.4)] + [(ax, z) for ax, z in prof] + [(OC_LANTERN, 37.8),
                                                                                       (-OC_LANTERN, 37.8)]
            pts += [(-ax, z) for ax, z in reversed(prof)]
            wd.blade([(x * lx, z) for x, z in pts], 0.3, "MirrorDark", M)
            # a brass compass rose in the middle of each end wall, up under the vault
            cM = facing((0, face + inward * 0.35, 30.2), (0, inward, 0))
            wd.blade(circle(3.6, 32), 0.12, "WalnutDark", cM)
            for k in range(16):
                a_ = math.pi * k / 8
                r_ = 3.3 if k % 4 == 0 else (2.2 if k % 2 == 0 else 1.5)
                fr.blade([(0, 0), (math.cos(a_ - 0.2) * 0.45, math.sin(a_ - 0.2) * 0.45), (math.cos(a_) * r_, math.sin(a_) * r_),
                          (math.cos(a_ + 0.2) * 0.45, math.sin(a_ + 0.2) * 0.45)], 0.06,
                         "Gold" if k % 4 == 0 else "Brass", cM @ Matrix.Translation((0, 0, 0.1 + 0.01 * (k % 2))))
            fr.torus(tuple(cM @ Vector((0, 0, 0.1))), 3.4, 0.1, "Brass", axis="Y", seg=36, ring=6)
    # door surrounds: slate pilasters, a lintel, a brass scallop shell over each doorway
    for wall in (north, south):
        n_ = wall_normal(wall)
        for u in (-6.6, 6.6):  # (their inner faces 0.1 inside the opening: none level with the wall ends)
            wd.box(tuple(wall_point(wall, u, 12.2, 0.6)), (1.4, 1.2, 24.4), "Slate", bevel=0.08)
            wd.box(tuple(wall_point(wall, u, 0.45, 0.7)), (1.8, 1.4, 0.9), "SlateLight", bevel=0.06)
        wd.box(tuple(wall_point(wall, 0, 25.1, 0.6)), (15.2, 1.2, 1.4), "Slate", bevel=0.08)
        wd.box(tuple(wall_point(wall, 0, 24.45, 1.15)), (14.4, 0.2, 0.12), "Brass")
        sM = facing(tuple(wall_point(wall, 0, 25.9, 1.25)), n_)
        for k in range(9):  # the scallop: nine ribs fanning up from the hinge
            a_ = math.pi * (0.08 + 0.84 * k / 8)
            fr.blade([(0, 0), (math.cos(a_ - 0.12) * 1.9, math.sin(a_ - 0.12) * 1.9),
                      (math.cos(a_) * 2.05, math.sin(a_) * 2.05), (math.cos(a_ + 0.12) * 1.9, math.sin(a_ + 0.12) * 1.9)],
                     0.18, "Brass" if k % 2 else "Gold", sM)
        # the threshold, up to the wall's middle line (the next room's stops there too)
        wd.box(tuple(wall_point(wall, 0, 0.12, 0.0)), (11.8, 1.0, 0.24), "SlateLight")

    # --- the iron: columns along the long walls, arched ribs, purlins, the vault and the lantern
    so = Mesh("OceanHall_Solid")
    rf = Mesh("OceanHall_Roof")
    gl = Mesh("OceanHall_Glass")
    for y in RIBS:
        for s in (-1, 1):
            cx = s * (W - IN - 0.8)
            so.box((cx, y, 0.45), (1.7, 1.7, 0.9), "Slate", bevel=0.08)
            so.cyl((cx, y, 1.0), 0.65, 0.2, "Brass", seg=14)
            so.cyl((cx, y, 11.8), 0.45, 21.6, "Lead", seg=14)
            for zz in (6.0, 17.0):
                so.cyl((cx, y, zz), 0.52, 0.25, "Brass", seg=14)
            so.cyl((cx, y, 23.1), 0.45, 1.0, "Brass", seg=14, r2=0.85)
            so.box((cx, y, 23.8), (1.9, 1.9, 0.4), "Slate", bevel=0.05)
            rf.box((s * (W - IN - 0.45), y, 25.0), (0.9, 0.7, 2.0), "Lead")  # the bracket the rib springs from
    SEG = 12
    xs = [W - IN - (W - IN - OC_LANTERN) * k / SEG for k in range(SEG + 1)]
    for s in (-1, 1):
        for k in range(SEG):
            xa, xb = s * xs[k], s * xs[k + 1]
            za, zb = oc_vault_z(xs[k]), oc_vault_z(xs[k + 1])
            ln = math.hypot(xb - xa, zb - za)
            ang = math.degrees(math.atan2(zb - za, xb - xa))
            nx, nz = -(zb - za) / ln, (xb - xa) / ln
            if nz < 0:
                nx, nz = -nx, -nz
            mx, mz = (xa + xb) / 2, (za + zb) / 2
            for y in RIBS:  # the ribs, with a thin flange underneath
                rf.box((mx, y, mz), (ln + 0.06, 0.6, 0.9), "Lead", ry=-ang)
                rf.box((mx - nx * 0.5, y, mz - nz * 0.5), (ln + 0.06, 0.9, 0.12), "Lead", ry=-ang)
            rf.box((mx + nx * 0.62, 0, mz + nz * 0.62), (ln + 0.04, 2 * (D - IN), 0.2), "MirrorDark", ry=-ang)
            rf.box((xa + nx * 0.42, 0, za + nz * 0.42), (0.3, 2 * (D - IN), 0.25), "Lead")  # a purlin
        # the spandrel struts from the capitals up into the ribs
        for y in RIBS:
            a_ = Vector((s * (W - IN - 0.8), y, 24.0))
            b_ = Vector((s * xs[4], y, oc_vault_z(xs[4]) - 0.4))
            rf.rod(a_, b_, 0.16, "Lead", seg=6)
            rf.torus(tuple((a_ + b_) / 2 + Vector((s * 0.8, 0, 1.2))), 0.7, 0.08, "Lead", axis="Y", seg=16, ring=4)
    # the lantern: glazed sides and a glass roof (moonlight), iron frames, ties across at each rib
    for s in (-1, 1):
        rf.box((s * OC_LANTERN, 0, OC_CROWN + 0.25), (0.7, 2 * (D - IN), 0.6), "Lead")
        rf.box((s * OC_LANTERN, 0, 37.45), (0.6, 2 * (D - IN), 0.4), "Lead")
        gl.box((s * OC_LANTERN, 0, 36.6), (0.06, 2 * (D - IN), 1.3), "Moon")
        yy = -D + IN
        while yy <= D - IN + 0.01:
            rf.box((s * OC_LANTERN, yy, 36.6), (0.25, 0.2, 1.4), "Lead")
            yy += 3.3
    gl.box((0, 0, 37.75), (2 * OC_LANTERN, 2 * (D - IN), 0.06), "Moon")
    for y in RIBS:
        rf.box((0, y, OC_CROWN + 0.2), (2 * OC_LANTERN, 0.6, 0.5), "Lead")
        rf.box((0, y, 37.4), (2 * OC_LANTERN, 0.5, 0.4), "Lead")
        for xx in (-4.0, 0.0, 4.0):
            rf.rod((xx, y, OC_CROWN + 0.45), (xx + 2.0 if xx < 4 else xx - 2.0, y, 37.2), 0.1, "Lead", seg=5)

    # --- the floor: a slate and blue-grey chequer round the pit, a slate kerb on its edge,
    #     tiled pit walls, a sea-floor mosaic of rolling rings, stone steps down the ramps
    fl = Mesh("OceanHall_Floor")
    E = 0.9  # the kerb's width on the walkway
    rects = [(-W + IN, W - IN, PY + E, D - IN), (-W + IN, W - IN, -D + IN, -PY - E),
             (-W + IN, -PX - E, -PY - E, PY + E), (PX + E, W - IN, -PY - E, PY + E)]
    T = 3.3
    for ax0, ax1, ay0, ay1 in rects:
        fl.box(((ax0 + ax1) / 2, (ay0 + ay1) / 2, 0.03), (ax1 - ax0, ay1 - ay0, 0.06), "Black")
        i0 = math.floor(ax0 / T)
        j0 = math.floor(ay0 / T)
        for i in range(i0, math.ceil(ax1 / T)):
            for j in range(j0, math.ceil(ay1 / T)):
                xa, xb = max(ax0, i * T), min(ax1, (i + 1) * T)
                ya, yb = max(ay0, j * T), min(ay1, (j + 1) * T)
                if xb - xa < 0.3 or yb - ya < 0.3:
                    continue
                fl.box(((xa + xb) / 2, (ya + yb) / 2, 0.1), (xb - xa - 0.1, yb - ya - 0.1, 0.2),
                       "Slate" if (i + j) % 2 else "MirrorDark")
    for s in (-1, 1):  # the walkway's thresholds at the tops of the steps
        fl.box((0, s * (PY + E / 2), 0.1), (12.0, E, 0.2), "SlateLight")
    # the kerb round the pit (left open at the steps) and the tiled pit walls under it
    kerb = [("y", PX, 1, -PY, PY, []), ("y", -PX, -1, -PY, PY, []),
            ("x", PY, 1, -PX, PX, [(-6.0, 6.0)]), ("x", -PY, -1, -PX, PX, [(-6.0, 6.0)])]
    for axis, f, s, a0, a1, gaps in kerb:
        cuts = [a0]
        for g0, g1 in gaps:
            cuts += [g0, g1]
        cuts.append(a1)
        for ca, cb in zip(cuts[::2], cuts[1::2]):
            uc, ul = (ca + cb) / 2, cb - ca
            if axis == "y":
                fl.box((f + s * (E / 2 - 0.25), uc, 0.08), (E + 0.5, ul + (E * 2 if not gaps else 0), 0.42), "SlateLight", bevel=0.06)
                fl.box((f + s * (E - 0.2), uc, 0.32), (0.12, ul + (E * 2 if not gaps else 0), 0.06), "Brass")
                fl.box((f - s * 0.15, uc, (PZ + 0.2 - 0.1) / 2), (0.3, ul, -(PZ + 0.2) - 0.1), "Teal")
                for zz in (-1.3, -2.6):
                    fl.box((f - s * 0.31, uc, zz), (0.04, ul, 0.08), "Black")
            else:
                fl.box((uc, f + s * (E / 2 - 0.25), 0.08), (ul, E + 0.5, 0.42), "SlateLight", bevel=0.06)
                fl.box((uc, f + s * (E - 0.2), 0.32), (ul, 0.12, 0.06), "Brass")
                fl.box((uc, f - s * 0.15, (PZ + 0.2 - 0.1) / 2), (ul, 0.3, -(PZ + 0.2) - 0.1), "Teal")
                for zz in (-1.3, -2.6):
                    fl.box((uc, f - s * 0.31, zz), (ul, 0.04, 0.08), "Black")
    # the pit floor: deep sea blue, rings of rolling waves round the reef tank
    fl.box((0, 0, PZ + 0.1), (2 * PX - 0.6, 2 * PY - 0.6, 0.2), "BathWaterDeep")
    for k, r in enumerate((7.5, 11.0, 14.5, 18.0, 21.5)):
        n = 72
        for j in range(n):
            a0, a1 = 2 * math.pi * j / n, 2 * math.pi * (j + 1) / n
            def ring_pt(a):
                rr = r + 0.35 * math.sin(a * 10 + k)
                return Vector((rr * math.cos(a), rr * 1.3 * math.sin(a), 0))
            p, q = ring_pt(a0), ring_pt(a1)
            if abs(p.y) > PY - 1.0 or abs(q.y) > PY - 1.0:
                continue
            mid = (p + q) / 2
            fl.box((mid.x, mid.y, PZ + 0.22), ((q - p).length + 0.04, 0.55, 0.04),
                   "MirrorDark" if k % 2 else "Ink", rz=math.degrees(math.atan2(q.y - p.y, q.x - p.x)))
    # the steps down the ramps: eight stone steps each, a brass nosing on each
    for s in (1, -1):
        for k in range(8):
            top = PZ + 0.5 * (k + 1) - 0.25
            yc = s * (25.0 + 1.25 * k + 0.625)
            fl.box((0, yc, (PZ + 0.1 + top) / 2), (12.0, 1.25, top - PZ - 0.1), "SlateLight", bevel=0.04)
            fl.box((0, yc - s * 0.58, top + 0.01), (12.0, 0.12, 0.06), "Brass")

    # --- the exhibits
    ex = Mesh("OceanHall_Exhibits")
    wa = Mesh("OceanHall_Water")
    tk = Mesh("OceanHall_Tanks")  # the tanks' living things
    TD = 3.2
    # the tanks: kelp and coral on the west wall, the deep and the jellyfish on the east
    for wall, u, theme, key, title in ((west, 16.5, "kelp", "KelpCard", "KELP FOREST"),
                                       (west, -16.5, "coral", "CoralCard", "CORAL GARDEN"),
                                       (east, 16.5, "deep", "DeepCard", "THE DEEP"),
                                       (east, -16.5, "jelly", "JellyCard", "MOON JELLIES")):
        back = {"kelp": "BathWaterDeep", "coral": "Teal", "deep": "Black", "jelly": "Ink"}[theme]
        M = ocean_tank(so, tk, gl, wa, wall, u, 14.0, TD, back)
        tank_plaque(wd, ex, M, TD, key, title)
        if theme in ("kelp", "coral"):  # a lighter band of sunlit water up the back
            obox(tk, M, (0, 9.6, -TD / 2 + 0.27), (13.6, 1.6, 0.04), "Verdigris" if theme == "coral" else "Teal")
        for k in range(5):  # stones on the sand
            stone(tk, tuple(M @ Vector((-5.6 + k * 2.8 + _rnd(k, 1) * 0.8, 3.05, -0.6 + _rnd(k, 2) * 1.0))),
                  0.5 + 0.35 * _rnd(k, 3), k * 2.3 + u, "Stone" if k % 2 else "FossilDark", flat=0.6)
        if theme == "kelp":
            for k in range(11):
                xk = -6.3 + k * 1.25
                zk = -0.9 + 1.4 * _rnd(k, 5)
                kelp(tk, M @ Matrix.Translation((xk, 2.9, zk)) @ Matrix.Rotation(math.radians(-30 + 60 * _rnd(k, 6)), 4, "Y"),
                     6.2 + 1.4 * _rnd(k, 7), 0.42, "Leaf" if k % 3 else "LeafDark", k * 1.9)
            for k in range(6):
                fM = M @ Matrix.Translation((-5.0 + k * 2.0, 5.0 + 3.6 * _rnd(k, 8), 0.4 + 0.5 * _rnd(k, 9)))
                if k % 2:
                    fM = fM @ Matrix.Rotation(math.pi, 4, "Y")
                tk.blade(fish_outline(1.1, 0.5), 0.12, "Ochre" if k % 3 else "Gold", fM)
        elif theme == "coral":
            cols = ("Terracotta", "CardRed", "Velvet", "Amethyst", "Ochre", "TileRed")
            for k in range(7):
                base = M @ Vector((-5.7 + k * 1.9, 3.0, -0.6 + 0.9 * _rnd(k, 11)))
                coral_branch(tk, base, (0.2 * (_rnd(k, 12) - 0.5), 0.2 * (_rnd(k, 13) - 0.5), 1), 1.1 + 0.4 * _rnd(k, 14),
                             0.13, 3, cols[k % len(cols)], k + 1.3)
            for k in range(4):  # brain corals and sea fans
                tk.sphere(tuple(M @ Vector((-4.8 + k * 3.2, 3.3, 0.6))), 0.75, "TileRed" if k % 2 else "Ochre", seg=10, sz=0.6)
                fan = M @ Matrix.Translation((-4.0 + k * 2.7, 3.0, -0.9)) @ Matrix.Rotation(math.radians(-20 + 15 * k), 4, "Y")
                tk.blade([(0, 0)] + [(math.cos(a) * 1.0 * (1 + 0.12 * (j % 2)), 0.2 + math.sin(a) * 1.4 * (1 + 0.12 * (j % 2)))
                                     for j, a in enumerate([math.pi * (0.18 + 0.64 * j / 10) for j in range(11)])], 0.03,
                         "AmethystLight" if k % 2 else "Velvet", fan)
            for k in range(8):
                fM = M @ Matrix.Translation((-5.5 + k * 1.5, 5.5 + 3.5 * _rnd(k, 15), 0.6 + 0.6 * _rnd(k, 16)))
                if k % 2:
                    fM = fM @ Matrix.Rotation(math.pi, 4, "Y")
                tk.blade(fish_outline(0.8, 0.45), 0.1, ("CardBlue", "Gold", "Moon", "Ochre")[k % 4], fM)
        elif theme == "deep":
            # an anglerfish: a dark round body, a wide toothy mouth, its lure hanging in front
            ac = M @ Vector((0.5, 6.4, 0.2))
            nrm = (M.to_3x3() @ Vector((0, 0, 1))).normalized()
            along = (M.to_3x3() @ Vector((1, 0, 0))).normalized()
            tk.sphere(tuple(ac), 1.5, "Black", seg=14, sz=0.85)
            tk.sphere(tuple(ac - along * 1.4), 0.7, "Black", seg=10, sz=0.6)  # the tail stock
            tk.blade([(0, 0), (1.0, 0.9), (1.1, -0.9)], 0.06, "WalnutDark",
                     facing(tuple(ac - along * 2.0), nrm) @ Matrix.Rotation(math.pi, 4, "Z"))
            mouth = ac + along * 1.15 - Vector((0, 0, 0.35))
            tk.sphere(tuple(mouth), 0.62, "CarpetDark", seg=10, sz=0.55)
            for k in range(9):
                a_ = -0.9 + 1.8 * k / 8
                for sgn in (1, -1):
                    p = mouth + along * 0.45 + (nrm * math.sin(a_) * 0.55) + Vector((0, 0, sgn * 0.22))
                    tk.rod(p, p + Vector((0, 0, -sgn * 0.3)), 0.045, "Ivory", seg=4, r2=0.005)
            eye = ac + along * 0.7 + nrm * 1.0 + Vector((0, 0, 0.5))
            tk.sphere(tuple(eye), 0.22, "Ivory", seg=8)
            tk.sphere(tuple(eye + nrm * 0.15), 0.1, "Black", seg=6)
            lure0 = ac + Vector((0, 0, 1.2)) + along * 0.4
            lure1 = lure0 + along * 1.4 + Vector((0, 0, 0.6))
            tk.rod(lure0, lure1, 0.04, "WalnutDark", seg=4)
            tk.rod(lure1, lure1 + along * 0.4 - Vector((0, 0, 0.5)), 0.03, "WalnutDark", seg=4)
            tk.sphere(tuple(lure1 + along * 0.4 - Vector((0, 0, 0.6))), 0.18, "Moon", seg=8)
            for k in range(26):  # marine snow
                tk.sphere(tuple(M @ Vector((-6.5 + 13 * _rnd(k, 20), 3.5 + 6.5 * _rnd(k, 21), -1.0 + 2.0 * _rnd(k, 22)))),
                          0.05, "Moon", seg=4)
        else:  # moon jellies
            for k in range(6):
                c_ = M @ Vector((-5.2 + k * 2.1, 6.2 + 2.6 * _rnd(k, 30), -0.5 + 1.0 * _rnd(k, 31)))
                jellyfish(tk, tuple(c_), 0.6 + 0.35 * _rnd(k, 32), seed=k)
    # the diving suit, standing in its case in the middle of the east wall
    back = wall_case(so, ex, gl, east, 0.0, 6.0, 9.6, 3.0)
    P = lambda x, y, z: back @ Vector((x, y, z))
    ZC = 1.25
    for s in (-1, 1):
        obox(ex, back, (s * 0.48, 1.55, ZC + 0.15), (0.72, 0.6, 1.15), "Lead", bevel=0.1)  # lead boots
        ex.rod(P(s * 0.48, 1.9, ZC), P(s * 0.5, 3.2, ZC + 0.05), 0.38, "Coir", seg=16, r2=0.42)
        ex.sphere(tuple(P(s * 0.5, 3.2, ZC + 0.05)), 0.42, "Coir", seg=14)  # the knee
        ex.rod(P(s * 0.5, 3.2, ZC + 0.05), P(s * 0.52, 4.6, ZC), 0.42, "Coir", seg=16, r2=0.48)
        ex.sphere(tuple(P(s * 1.02, 6.25, ZC)), 0.4, "Coir", seg=14)  # the shoulder
        ex.rod(P(s * 1.02, 6.25, ZC), P(s * 1.3, 5.0, ZC + 0.3), 0.34, "Coir", seg=16, r2=0.3)
        ex.sphere(tuple(P(s * 1.3, 5.0, ZC + 0.3)), 0.31, "Coir", seg=12)  # the elbow
        ex.rod(P(s * 1.3, 5.0, ZC + 0.3), P(s * 1.15, 3.95, ZC + 0.75), 0.3, "Coir", seg=16, r2=0.27)
        ex.cyl(tuple(P(s * 1.15, 3.92, ZC + 0.76)), 0.3, 0.14, "Lead", seg=12)  # the cuff
        ex.sphere(tuple(P(s * 1.15, 3.62, ZC + 0.82)), 0.33, "CoirDark", seg=12)
    ex.rod(P(0, 4.3, ZC), P(0, 6.5, ZC), 0.92, "Coir", seg=20, r2=0.88)
    for k in range(12):  # the bolts round the breastplate
        a_ = 2 * math.pi * k / 12
        ex.sphere(tuple(P(math.cos(a_) * 1.02, 6.82, ZC + math.sin(a_) * 1.02)), 0.07, "Lead", seg=6)
    hose = [P(0.55, 7.75, ZC - 0.75), P(0.9, 7.2, ZC - 1.05), P(1.6, 6.4, ZC - 1.1), P(2.2, 5.2, ZC - 1.0), P(2.5, 3.5, ZC - 0.9),
            P(2.6, 1.6, ZC - 0.8)]
    sweep(ex, [tuple(p) for p in hose], [0.13] * len(hose), "Black", seg=8)
    obox(ex, back, (0, 4.65, ZC), (2.0, 0.42, 1.95), "Lead", bevel=0.08)  # the weight belt
    ex.sphere(tuple(P(0, 6.75, ZC)), 1.12, "Brass", seg=16, sz=0.42)  # the breastplate
    hc = P(0, 7.75, ZC + 0.05)
    nrm = (back.to_3x3() @ Vector((0, 0, 1))).normalized()
    side = (back.to_3x3() @ Vector((1, 0, 0))).normalized()
    ex.sphere(tuple(hc), 0.88, "Brass", seg=16)
    for d_, r_ in ((nrm, 0.36), (side, 0.24), (-side, 0.24)):  # the portholes
        ex.rod(hc + d_ * 0.72, hc + d_ * 0.95, r_ + 0.1, "Brass", seg=14)
        gl.rod(hc + d_ * 0.93, hc + d_ * 0.97, r_, "Glass", seg=14)
        ex.rod(hc + d_ * 0.96, hc + d_ * 0.98, r_ * 0.35, "Black", seg=8)  # nobody inside. probably.
    for k in (-1, 0, 1):  # the grille over the front glass
        up_ = Vector((0, 0, 1))
        ex.rod(hc + nrm * 1.0 + side * 0.13 * k - up_ * 0.34, hc + nrm * 1.0 + side * 0.13 * k + up_ * 0.34, 0.03, "Brass", seg=4)
    ex.cyl(tuple(hc + Vector((0, 0, 0.82))), 0.18, 0.25, "Brass", seg=10)
    lectern_sign(ex, 34.4, -5.2, 90, "SuitCard", ["DIVING SUIT", "NOBODY IS INSIDE. PROBABLY."])
    # the depth chart: the ocean's zones from sunlight to the abyss, in the middle of the west wall
    dM = facing(tuple(wall_point(west, 0.0, 12.6, 0.45)), (1, 0, 0))
    obox(wd, dM, (0, 0, 0), (12.6, 16.8, 0.3), "Walnut", bevel=0.08)
    bands = ("Verdigris", "Teal", "CardBlue", "MirrorDark", "Ink", "Black")
    for k, colour in enumerate(bands):
        obox(ex, dM, (0, 6.5 - k * 2.6, 0.2), (11.8, 2.62, 0.06), colour)
    def sil(pts, x, y, colour, flip=False):
        if flip:  # mirrored by hand: a negative scale would turn the shape inside out
            pts = [(-px, py) for px, py in reversed(pts)]
        ex.blade(pts, 0.04, colour, dM @ Matrix.Translation((x, y, 0.27)))
    sil(fish_outline(1.4, 0.6), -3.0, 7.0, "Paper")
    sil(fish_outline(1.0, 0.45), -1.2, 6.2, "Paper", flip=True)
    sil([(math.cos(a) * 0.9, math.sin(a) * 0.65) for a in [2 * math.pi * j / 14 for j in range(14)]], 2.5, 6.6, "Paper")  # a turtle
    for sgn in (-1, 1):
        sil([(0, 0), (0.9, 0.25), (0.8, 0.5)], 2.5 + sgn * 0.6, 6.6 + 0.3, "Paper", flip=sgn < 0)
    sil([(0, -1.4), (0.35, -0.6), (0.3, 0.6), (0, 1.0), (-0.3, 0.6), (-0.35, -0.6)], 1.8, 1.4, "Paper")  # a squid
    for j in range(5):
        ex.rod(dM @ Vector((1.6 + 0.1 * j, 0.2, 0.28)), dM @ Vector((1.3 + 0.15 * j + 0.1 * math.sin(j), -1.3, 0.28)), 0.04,
               "Paper", seg=4)
    sil(fish_outline(1.6, 1.2), -2.6, -1.3, "Paper")  # an anglerfish
    ex.sphere(tuple(dM @ Vector((-1.2, -0.3, 0.3))), 0.12, "Moon", seg=6)
    for j in range(6):  # a fish skeleton in the midnight zone
        x_ = -0.8 + j * 0.45
        ex.rod(dM @ Vector((x_, -4.7, 0.28)), dM @ Vector((x_ - 0.2, -4.1 + 0.05 * j, 0.28)), 0.04, "Ivory", seg=4)
        ex.rod(dM @ Vector((x_, -4.7, 0.28)), dM @ Vector((x_ - 0.2, -5.3 - 0.05 * j, 0.28)), 0.04, "Ivory", seg=4)
    ex.rod(dM @ Vector((-1.2, -4.7, 0.28)), dM @ Vector((2.0, -4.7, 0.28)), 0.05, "Ivory", seg=4)
    ex.sphere(tuple(dM @ Vector((2.3, -4.7, 0.3))), 0.32, "Ivory", seg=8, sz=0.5)
    ex.skull(tuple(dM @ Vector((3.2, -7.1, 0.55))), 0.8, "Ivory", rz=90)  # who dropped this down there
    ex.rod(dM @ Vector((5.2, 7.7, 0.3)), dM @ Vector((5.2, -7.7, 0.3)), 0.06, "Brass", seg=6)  # the depth scale
    for k in range(13):
        obox(ex, dM, (5.0, 7.7 - k * 1.283, 0.3), (0.45 if k % 2 == 0 else 0.25, 0.07, 0.06), "Brass")
    plq = dM @ Matrix.Translation((0, -9.05, 0))
    obox(wd, plq, (0, 0, 0.05), (6.4, 1.1, 0.2), "WalnutDark", bevel=0.04)
    obox(ex, plq, (0, 0, 0.16), (6.1, 0.9, 0.04), "Ink")
    pc = plq @ Vector((0, 0, 0.19))
    sign_face("DepthPlaque", ["HOW DEEP IS THE OCEAN"], tuple(pc), tuple((plq.to_3x3() @ Vector((0, 0, 1))).normalized()),
              tuple((plq.to_3x3() @ Vector((0, 1, 0))).normalized()), 5.9, 0.85, "card")
    # the megalodon's jaw, on the north wall west of the door
    jM = facing(tuple(wall_point(north, -23.0, 12.5, 0.45)), wall_normal(north))
    obox(wd, jM, (0, 0, 0), (10.4, 8.6, 0.3), "Walnut", bevel=0.08)
    obox(ex, jM, (0, 0, 0.2), (9.6, 7.8, 0.06), "Velvet")
    for upper in (True, False):
        arc = []
        for k in range(17):
            a_ = math.pi * k / 16
            arc.append(Vector((-3.6 * math.cos(a_), (2.7 if upper else -2.2) * math.sin(a_) + (0.15 if upper else -0.15), 0.6)))
        sweep(ex, [tuple(jM @ p) for p in arc], [0.32] * len(arc), "Fossil", seg=8)
        for k in range(1, 16):
            p = arc[k]
            d = (Vector((0, 0, 0.6)) - p)
            d.z = 0
            d.normalize()
            phi = math.atan2(d.x, -d.y)
            ln = 0.55 + 0.25 * math.sin(math.pi * k / 16)
            ex.blade([(-0.24, 0), (0.24, 0), (0.03, -ln), (-0.03, -ln)], 0.07, "Ivory",
                     jM @ Matrix.Translation((p.x, p.y, 0.72)) @ Matrix.Rotation(phi, 4, "Z"))
    lectern_sign(ex, -30.5, 46.0, 180, "JawCard", ["MEGALODON JAW", "SMILE FOR THE CAMERA"])
    # the coelacanth, mounted on a board on the north wall east of the door
    cM = facing(tuple(wall_point(north, 23.0, 12.5, 0.45)), wall_normal(north))
    ex.blade([(-4.2, -1.2), (-3.4, -2.2), (3.4, -2.2), (4.2, -1.2), (4.2, 1.2), (3.4, 2.2), (-3.4, 2.2), (-4.2, 1.2)],
             0.3, "Walnut", cM)
    along = (cM.to_3x3() @ Vector((1, 0, 0))).normalized()
    nrm = (cM.to_3x3() @ Vector((0, 0, 1))).normalized()
    bp = [cM @ Vector((x, 0.05 * math.sin(x), 0.75)) for x in (-2.9, -2.3, -1.4, -0.4, 0.6, 1.6, 2.4, 3.0)]
    sweep(ex, [tuple(p) for p in bp], [0.12, 0.3, 0.45, 0.52, 0.52, 0.45, 0.32, 0.12], "CardBlue", seg=12, squash=2.4)
    fins = [((-3.0, 0.0), 0.0, 1.0), ((-1.9, 1.2), 1.2, 0.6), ((-1.9, -1.2), -1.2, 0.6), ((0.4, 1.35), 1.3, 0.55),
            ((0.6, -1.3), -1.4, 0.55), ((1.4, -0.9), -2.0, 0.5)]
    for (fx, fy), a_, sz_ in fins:  # the lobed fins and the three-lobed tail
        Mfin = cM @ Matrix.Translation((fx, fy, 0.85)) @ Matrix.Rotation(a_ + math.pi, 4, "Z")
        ex.blade([(0, 0), (sz_ * 0.9, 0.45 * sz_), (sz_ * 1.4, 0.0), (sz_ * 0.9, -0.45 * sz_)], 0.06, "MirrorDark", Mfin)
    for k in range(14):
        ex.blade(circle(0.12, 6), 0.03, "Paper",
                 cM @ Matrix.Translation((-2.2 + 4.4 * _rnd(k, 40), -0.8 + 1.6 * _rnd(k, 41), 0.75 + 0.53)))
    ex.sphere(tuple(cM @ Vector((2.35, 0.25, 1.15))), 0.2, "Ivory", seg=8)
    ex.sphere(tuple(cM @ Vector((2.42, 0.25, 1.28))), 0.1, "Black", seg=6)
    lectern_sign(ex, 30.5, 46.0, 180, "FishCard", ["COELACANTH", "EXTINCT, THEN SUDDENLY NOT"])
    # shells of the seven seas: a wall case on the south wall west of the door
    back = wall_case(so, ex, gl, south, -23.0, 8.0, 5.0, 2.4, base=2.6)
    for k, (x_, y_, r_, sh_, ri_) in enumerate(((-2.6, 5.5, 0.85, "Fossil", "FossilDark"), (0.0, 5.4, 1.1, "Cream", "CardRed"),
                                               (2.6, 5.6, 0.75, "Fossil", "FossilDark"))):
        ammonite(ex, tuple(back @ Vector((x_, y_, 0.2))), r_, sh_, ri_)
    for k in range(3):  # scallops along the bottom
        sM = back @ Matrix.Translation((-2.6 + k * 2.6, 3.05, 0.25))
        for j in range(7):
            a_ = math.pi * (0.1 + 0.8 * j / 6)
            ex.blade([(0, 0), (math.cos(a_ - 0.14) * 0.85, math.sin(a_ - 0.14) * 0.85),
                      (math.cos(a_ + 0.14) * 0.85, math.sin(a_ + 0.14) * 0.85)], 0.08,
                     ("Ochre", "Coir", "CardRed")[k], sM @ Matrix.Translation((0, 0, 0.01 * (j % 2))))
    lectern_sign(ex, -30.5, -46.0, 0, "ShellCard", ["SHELLS OF THE SEVEN SEAS", "PLEASE DO NOT LISTEN TO THEM"])
    # the narwhal tusk, on brass brackets on the south wall east of the door
    nM = facing(tuple(wall_point(south, 23.0, 11.5, 0.45)), wall_normal(south))
    obox(wd, nM, (0, 0, 0), (11.4, 2.8, 0.3), "Walnut", bevel=0.08)
    obox(ex, nM, (0, 0, 0.2), (10.8, 2.2, 0.06), "Velvet")
    t0, t1 = nM @ Vector((-4.8, 0, 0.95)), nM @ Vector((4.8, 0.35, 0.95))
    ex.rod(t0, t1, 0.3, "Ivory", seg=12, r2=0.03)
    # the tusk's left-hand spiral: a thin ridge winding round it, nine turns to the tip
    ax_ = (t1 - t0).normalized()
    pa = (nM.to_3x3() @ Vector((0, 0, 1))).normalized()
    pb = ax_.cross(pa).normalized()
    hel = []
    for k in range(73):
        t_ = k / 72
        r_ = 0.3 * (1 - t_) + 0.03 * t_ + 0.02
        a_ = t_ * 2 * math.pi * 9
        hel.append(tuple(t0.lerp(t1, t_) + pa * math.cos(a_) * r_ + pb * math.sin(a_) * r_))
    sweep(ex, hel, [0.05] * len(hel), "Cream", seg=4)
    for x_ in (-3.0, 2.6):
        p = nM @ Vector((x_, 0.35 * (x_ + 4.8) / 9.6, 0.95))
        ex.rod(nM @ Vector((x_, -0.2, 0.25)), p - (nM.to_3x3() @ Vector((0, 0.32, 0))), 0.07, "Brass", seg=6)
        ex.torus(tuple(p), 0.33, 0.05, "Brass", axis="X", seg=14, ring=4)
    lectern_sign(ex, 31.5, -46.0, 0, "TuskCard", ["NARWHAL TUSK", "IT IS A TOOTH. REALLY."])
    # --- the pit: the reef tank in the middle, the diving bell, the giant clam
    rf_ = Mesh("OceanHall_Reef")
    so.cyl((0, 0, PZ + 0.7), 5.5, 1.4, "Lead", seg=36)
    so.cyl((0, 0, PZ + 1.43), 5.6, 0.12, "Brass", seg=36)
    so.cyl((0, 0, PZ + 0.15), 5.7, 0.3, "Slate", seg=36)  # top 0.1 over the pit floor's, not level with it
    gl.cyl((0, 0, PZ + 1.5 + 3.75), 5.1, 7.5, "Glass", seg=36)
    so.torus((0, 0, PZ + 9.05), 5.12, 0.16, "Brass", axis="Z", seg=40, ring=6)
    for k in range(8):  # brass ribs up the glass
        a_ = 2 * math.pi * k / 8
        so.cyl((math.cos(a_) * 5.12, math.sin(a_) * 5.12, PZ + 5.25), 0.1, 7.5, "Brass", seg=6)
    rf_.cyl((0, 0, PZ + 1.65), 5.0, 0.3, "Coir", seg=36)
    for k in range(13):
        a_ = 2 * math.pi * k / 13
        d_ = 1.0 + 2.6 * _rnd(k, 50)
        stone(rf_, (math.cos(a_) * d_, math.sin(a_) * d_, PZ + 2.2 + 0.4 * _rnd(k, 51)), 0.6 + 0.5 * _rnd(k, 52), k * 1.3,
              "Stone" if k % 3 else "FossilDark")
    stone(rf_, (0, 0, PZ + 2.6), 1.6, 7.7, "Stone", flat=0.85)
    cols = ("Terracotta", "CardRed", "Velvet", "Amethyst", "Ochre", "TileRed", "AmethystLight")
    for k in range(10):
        a_ = 2 * math.pi * k / 10 + 0.3
        d_ = 1.2 + 2.6 * _rnd(k, 53)
        base = (math.cos(a_) * d_, math.sin(a_) * d_, PZ + 2.4 + (0.9 if d_ < 2 else 0.2))
        coral_branch(rf_, base, (0.25 * math.cos(a_), 0.25 * math.sin(a_), 1), 1.0 + 0.5 * _rnd(k, 54), 0.15, 3,
                     cols[k % len(cols)], k + 2.1)
    for k in range(5):
        a_ = 2 * math.pi * k / 5 + 1.0
        rf_.sphere((math.cos(a_) * 3.6, math.sin(a_) * 3.6, PZ + 2.3), 0.7, "TileRed" if k % 2 else "Ochre", seg=10, sz=0.6)
        fan = facing((math.cos(a_ + 0.6) * 3.2, math.sin(a_ + 0.6) * 3.2, PZ + 2.1), (math.cos(a_ + 0.6), math.sin(a_ + 0.6), 0))
        rf_.blade([(0, 0)] + [(math.cos(a) * 0.8 * (1 + 0.12 * (j % 2)), 0.2 + math.sin(a) * 1.1 * (1 + 0.12 * (j % 2)))
                              for j, a in enumerate([math.pi * (0.18 + 0.64 * j / 10) for j in range(11)])], 0.03,
                  "AmethystLight" if k % 2 else "Velvet", fan)
    for k in range(12):
        a_ = 2 * math.pi * k / 12
        r_ = 2.4 + 1.8 * _rnd(k, 55)
        fM = (Matrix.Translation((math.cos(a_) * r_, math.sin(a_) * r_, PZ + 4.6 + 3.0 * _rnd(k, 56)))
              @ Matrix.Rotation(a_ + math.pi / 2, 4, "Z") @ Matrix.Rotation(math.pi / 2, 4, "X"))
        rf_.blade(fish_outline(0.9, 0.45), 0.12, ("Ochre", "Gold", "CardBlue", "Moon")[k % 4], fM)
    lectern_sign(ex, 0.0, -7.6, 180, "ReefCard", ["CORAL REEF", "PLEASE DO NOT TAP THE GLASS"], z0=PZ)
    # the diving bell, on its timber skids in the north-west of the pit
    bx, by = -15.0, 18.0
    for s in (-1, 1):
        so.box((bx + s * 2.0, by, PZ + 0.35), (1.0, 8.0, 0.7), "Walnut", bevel=0.08)
    so.cyl((bx, by, PZ + 0.85), 3.45, 0.3, "Lead", seg=28)
    lathe(so, (bx, by, PZ + 0.7), [(3.6, 0.0), (3.6, 0.5), (3.4, 0.7), (3.3, 2.8), (3.0, 4.6), (2.5, 5.8), (1.6, 6.6),
                                   (0.6, 6.95), (0, 7.0)], "Brass", seg=28)
    for zz, rr in ((1.6, 3.38), (4.2, 3.12)):
        so.torus((bx, by, PZ + 0.7 + zz), rr, 0.12, "Lead", axis="Z", seg=32, ring=5)
    for k in range(4):
        a_ = 2 * math.pi * k / 4 + math.pi / 4
        d = Vector((math.cos(a_), math.sin(a_), 0))
        c_ = Vector((bx, by, PZ + 3.5)) + d * 3.2
        so.rod(c_ - d * 0.1, c_ + d * 0.25, 0.62, "Lead", seg=14)
        gl.rod(c_ + d * 0.2, c_ + d * 0.28, 0.48, "Glass", seg=14)
    so.torus((bx, by, PZ + 8.1), 0.55, 0.16, "Lead", axis="Y", seg=16, ring=6)
    lectern_sign(ex, bx, by - 6.0, 180, "BellCard", ["DIVING BELL, 1890", "ROOM FOR TWO. AIR FOR ONE."], z0=PZ)
    # the giant clam, open on a bed of stones in the south-east of the pit: two zig-zag valves,
    # hinged along the back, the lid propped open; the blue mantle and a pearl inside
    cx_, cy_ = 15.0, -18.0
    for k in range(9):
        a_ = 2 * math.pi * k / 9
        stone(so, (cx_ + math.cos(a_) * 2.3, cy_ + math.sin(a_) * 1.9, PZ + 0.55), 0.95 + 0.3 * _rnd(k, 60), k * 2.9,
              "Stone" if k % 2 else "FossilDark", flat=0.7)
    stone(so, (cx_, cy_, PZ + 0.9), 2.3, 3.3, "FossilDark", flat=0.45)
    SQ = Matrix.Diagonal((1.0, 0.72, 1.0, 1))
    base_z = PZ + 1.55
    clam_valve(ex, Matrix.Translation((cx_, cy_, base_z)) @ SQ, "Marble", "Cream")
    rim_z = base_z + 1.4
    back_y = 3.1 * 0.72
    # the lid: the same valve turned cup-down (a half turn about x, not a mirror, so it stays
    # right side out), its back rim on the hinge, swung open 58 degrees
    lid = (Matrix.Translation((cx_, cy_ + back_y, rim_z)) @ Matrix.Rotation(math.radians(-58), 4, "X")
           @ Matrix.Translation((0, -back_y, 1.4)) @ Matrix.Rotation(math.pi, 4, "X") @ SQ)
    clam_valve(ex, lid, "Marble", "Cream")
    ex.blade([(math.cos(a) * 2.55, math.sin(a) * 1.7) for a in [2 * math.pi * j / 24 for j in range(24)]], 0.16, "CardBlue",
             Matrix.Translation((cx_, cy_, rim_z - 0.35)))  # the mantle
    for k in range(5):  # its spots
        ex.blade(circle(0.28, 8), 0.04, "Moon",
                 Matrix.Translation((cx_ - 1.6 + 0.8 * k, cy_ + 0.5 * math.sin(k * 1.7), rim_z - 0.25)))
    ex.blade([(math.cos(a) * 1.3, math.sin(a) * 0.45) for a in [2 * math.pi * j / 16 for j in range(16)]], 0.18, "Amethyst",
             Matrix.Translation((cx_, cy_ - 0.2, rim_z - 0.3)))
    ex.sphere((cx_ + 0.9, cy_ - 0.4, rim_z), 0.48, "Ivory", seg=14)  # a pearl
    lectern_sign(ex, cx_, cy_ + 5.4, 0, "ClamCard", ["GIANT CLAM", "HAS NEVER EATEN A DIVER"], z0=PZ)
    # the whale
    wh = Mesh("OceanHall_Whale")
    whale(wh, rf)
    lectern_sign(ex, 9.0, -22.5, 180, "WhaleCard", ["BLUE WHALE", "BIGGER THAN ANY DINOSAUR"], z0=PZ)
    # benches: two on each end walkway, two in the pit facing the tanks
    ro = Mesh("OceanHall_Ropes")
    for x_ in (-13.0, 13.0):
        museum_bench(so, x_, 41.0)
        museum_bench(so, x_, -41.0)
    for x_, y_ in ((-21.5, -8.0), (21.5, 8.0)):
        museum_bench(so, x_, y_, rz=90, z0=PZ)
    # ropes keep visitors off the bell's skids
    corners = [(bx - 4.2, by - 4.5), (bx + 4.2, by - 4.5), (bx + 4.2, by + 4.5), (bx - 4.2, by + 4.5)]
    for c_ in corners:
        ro.cyl((c_[0], c_[1], PZ + 0.08), 0.5, 0.16, "Brass", seg=14)
        ro.cyl((c_[0], c_[1], PZ + 1.6), 0.09, 3.0, "Brass", seg=8)
        ro.sphere((c_[0], c_[1], PZ + 3.2), 0.2, "Gold", seg=10)
    for a_, b_ in zip(corners, corners[1:] + corners[:1]):
        rope(ro, (a_[0], a_[1], PZ + 2.9), (b_[0], b_[1], PZ + 2.9))

    # --- lamps: the museum's brass wall lamps, their shades glowing (Ocean_LampGlow)
    lg = Mesh("OceanHall_LampGlow")
    LAMPGLOW["mesh"] = lg
    dc = Mesh("OceanHall_Lamps")
    for x_ in (-32.0, -14.0, 14.0, 32.0):
        wall_lamp(dc, x_, D - IN - 0.45, 13.8, -1)
        wall_lamp(dc, x_, -D + IN + 0.45, 13.8, 1)
    for y_ in (-45.5, -33.0, 33.0, 45.5):
        wall_lamp_x(dc, W - IN - 0.45, y_, 13.8, -1)
        wall_lamp_x(dc, -W + IN + 0.45, y_, 13.8, 1)
    LAMPGLOW.clear()

    objs = [m_.finish(coll, mat) for m_ in (wd, tl, fr, so, rf, gl, fl, ex, wa, tk, rf_, wh, ro, lg, dc)]
    anchor = Mesh("OceanHall_Anchor")
    anchor.box((0, 0, 0), (0.2, 0.2, 0.2), "Ink")
    objs.append(anchor.finish(coll, mat))
    return objs


# ------------------------------------------------------------------ THE SPACE ROOM
# (the user, 2026-11-24: "let's do the space room now"; picked "Observatory + space race")
# A grand old observatory hall with the space race on its floor: a starry barrel vault with a
# moonlit observing slit along its crown, a brass orrery (the planet mobile) hanging from it, the
# great refracting telescope on the +25 deck; below, a rocket on its launch gantry, a moon-dust
# floor round a crater with the lunar lander and the astronaut skeleton, the return capsule and
# the alien skeleton's specimen jar under the deck. Only the palette's existing colours.
# Plan box (450, 50, 190, 120) -> 95 x 60 studs, centre plan (545, 110). Blender x = (px-545)/2,
# y = -(py-110)/2. Walls (inner faces): north y 29.5, south y -29.5, west x -47, east x 47.
# Openings: the west door to Dino Hall y -5..7; the south door to the Ocean Hall x 1.5..13.5
# (both 24 high); the high doorway from Dino Hall's balcony, west wall y 8..20 from the deck (25).
# THE DECK (SpaceDeck): x -47..7, y 5.5..29.5, top 25; its rails (greybox) on y 5 and x 7.5.
# THE STAIRS: the bottom flight x 35..47, y -1..17 (0 -> 12.5, rising north), the landing
# x 35..47, y 17.5..29.5 (12.5), the top flight x 7.5..34.5, y 17.5..29.5 (12.5 -> 25, rising
# west). Eleven 1.2 steps a flight, each tread at the ramp's height mid-step (services/Museum).
# The game hides the greybox deck, landing, rails and steps here (Modelled.Space.hides): the
# model draws them, the greybox still collides.
# HEIGHT: the walls go up to 38, the vault rises to 47.5 at the slit, whose glass is at 49.6
# (MuseumLayout ceiling 50). The orrery hangs no lower than 28.
SPACE = {
    "box": (450, 50, 190, 120), "ceiling": 50,
    "candles": [(2, -9, 35), (-40, 24.5, 29.5), (-12, 21, 8.5)],
}

SP_SPRING, SP_CROWN, SP_SLOT = 38.0, 47.5, 3.5  # walls to 38, 47.5 at the slit's edge, slit half width
SPACE_STOPS = []  # light stops for MuseumLayout (printed by the runner)
SPACE_LIGHTS = []  # lamps and moonlight for MuseumLayout (printed by the runner)


def sp_vault_z(ay, D=30.0, IN=0.5):
    """The vault's height at distance ay from the middle (from the slit's edge to the wall)."""
    t = (D - IN - ay) / (D - IN - SP_SLOT)
    return SP_SPRING + (SP_CROWN - SP_SPRING) * math.sin(max(0.0, min(1.0, t)) * math.pi / 2)


def sp_stop(c, s, tilt=None):
    st = {"at": [round(v, 3) for v in c], "size": [round(v, 3) for v in s]}
    if tilt is not None:
        st["tilt"] = round(tilt, 3)
    SPACE_STOPS.append(st)


def star4(m, M, r, colour, th=0.03, points=4):
    """A star with `points` sharp points in M's local XY plane."""
    pts = []
    for k in range(points * 2):
        a = math.pi * k / points + math.pi / 2
        rr = r if k % 2 == 0 else r * 0.34
        pts.append((math.cos(a) * rr, math.sin(a) * rr))
    m.blade(pts, th, colour, M)


def chart_frame(wd, ex, M, w, h, back="Ink"):
    """A walnut-framed painted board on a wall (M faces out of the wall); returns the painting's
    frame, its local z 0 on the painted face."""
    obox(wd, M, (0, 0, 0), (w + 0.8, h + 0.8, 0.3), "Walnut", bevel=0.08)
    obox(wd, M, (0, 0, 0.12), (w + 0.3, h + 0.3, 0.12), "GoldDark", bevel=0.03)
    obox(ex, M, (0, 0, 0.2), (w, h, 0.06), back)
    return M @ Matrix.Translation((0, 0, 0.24))


def plaque(wd, ex, M, y, key, title, w=6.4):
    """A small walnut plaque with an ink card, its words placed by the game."""
    plq = M @ Matrix.Translation((0, y, 0))
    obox(wd, plq, (0, 0, 0.05), (w, 1.1, 0.2), "WalnutDark", bevel=0.04)
    obox(ex, plq, (0, 0, 0.16), (w - 0.3, 0.9, 0.04), "Ink")
    pc = plq @ Vector((0, 0, 0.19))
    sign_face(key, [title], tuple(pc), tuple((plq.to_3x3() @ Vector((0, 0, 1))).normalized()),
              tuple((plq.to_3x3() @ Vector((0, 1, 0))).normalized()), w - 0.5, 0.85, "card")


def moon_disc(m, M, r, phase, lit="Moon", dark="Plum", rim="GoldDark"):
    """One moon in the frieze, in M's local XY plane: phase 0 new .. 4 full .. 7."""
    m.blade(circle(r + 0.12, 16), 0.04, rim, M)
    if phase == 0:
        m.blade(circle(r, 16), 0.04, "Ink", M @ Matrix.Translation((0, 0, 0.04)))
        return
    m.blade(circle(r, 16), 0.04, lit, M @ Matrix.Translation((0, 0, 0.04)))
    off = {1: -0.55, 2: -1.0, 3: -1.45, 5: 1.45, 6: 1.0, 7: 0.55}.get(phase)
    if off is not None:  # the shadow: a disc of the frieze's colour over part of the moon
        pts = [(x + off * r, y) for x, y in circle(r * 1.02, 16)]
        pts = [(max(-r - 0.13, min(r + 0.13, x)), y) for x, y in pts]
        m.blade(pts, 0.04, dark, M @ Matrix.Translation((0, 0, 0.08)))


def rocket(so, ex, cx, cy):
    """A three-stage museum rocket standing on its fins on a stone pedestal (~34 tall)."""
    so.cyl((cx, cy, 0.3), 5.2, 0.6, "Slate", seg=32)
    so.cyl((cx, cy, 0.85), 4.6, 0.5, "SlateLight", seg=32)
    so.torus((cx, cy, 0.62), 5.2, 0.07, "Brass", axis="Z", seg=40, ring=4)
    # the engines: five bells under the first stage
    for k in range(5):
        if k == 0:
            ex_, ey_ = cx, cy
        else:
            a = math.pi / 2 * k + math.pi / 4
            ex_, ey_ = cx + math.cos(a) * 1.35, cy + math.sin(a) * 1.35
        lathe(so, (ex_, ey_, 1.1), [(0.95, 0.0), (0.88, 0.5), (0.62, 1.2), (0.42, 1.75), (0.5, 1.95), (0, 2.0)], "Lead", seg=16)
    so.cyl((cx, cy, 3.1), 2.3, 0.2, "Black", seg=28)  # the heat shield under the stage
    # stage one: white, a black skirt, black roll-pattern panels, four red fins
    so.cyl((cx, cy, 4.25), 2.45, 2.5, "Black", seg=28)
    so.cyl((cx, cy, 9.75), 2.4, 8.5, "Sheet", seg=28)
    so.cyl((cx, cy, 11.2), 2.43, 0.6, "Black", seg=28)
    for k in range(4):
        a = math.pi / 2 * k
        n = Vector((math.cos(a), math.sin(a), 0))
        M = facing((cx + n.x * 2.38, cy + n.y * 2.38, 7.9), n)
        obox(so, M, (0, 0, 0.03), (1.7, 4.6, 0.1), "Black" if k % 2 == 0 else "Sheet")
        fa = a + math.pi / 4
        fn = Vector((math.cos(fa), math.sin(fa), 0))
        # a fin: its root along the skirt, swept back to a tip that stands on the pedestal
        fM = (Matrix.Translation((cx + fn.x * 2.3, cy + fn.y * 2.3, 1.1)) @ Matrix.Rotation(fa, 4, "Z")
              @ Matrix.Rotation(math.pi / 2, 4, "X"))
        so.blade([(0, 0.0), (2.2, 0.0), (2.2, 0.8), (0.2, 6.0), (0, 6.0)], 0.22, "CardRed", fM)
    # interstage, stage two, interstage, stage three
    so.cyl((cx, cy, 14.5), 2.4, 1.0, "Black", seg=28, r2=2.0)
    so.cyl((cx, cy, 18.6), 2.0, 7.2, "Sheet", seg=28)
    so.cyl((cx, cy, 15.4), 2.03, 0.6, "Black", seg=28)
    for k in range(2):
        a = math.pi * k + math.pi / 4
        n = Vector((math.cos(a), math.sin(a), 0))
        obox(so, facing((cx + n.x * 1.98, cy + n.y * 1.98, 19.5), n), (0, 0, 0.03), (1.4, 3.0, 0.1), "Black")
    so.cyl((cx, cy, 22.6), 2.0, 0.8, "Lead", seg=28, r2=1.5)
    so.cyl((cx, cy, 25.0), 1.5, 4.0, "Sheet", seg=24)
    so.cyl((cx, cy, 24.0), 1.53, 0.4, "Black", seg=24)
    # the capsule and its escape tower
    so.cyl((cx, cy, 27.5), 1.5, 1.0, "Black", seg=24, r2=1.2)
    so.cyl((cx, cy, 29.0), 1.2, 2.0, "Sheet", seg=24, r2=0.42)
    so.cyl((cx, cy, 30.15), 0.42, 0.3, "Lead", seg=12)
    for k in range(4):
        a = math.pi / 2 * k + math.pi / 4
        so.rod((cx + math.cos(a) * 0.38, cy + math.sin(a) * 0.38, 30.3), (cx, cy, 32.4), 0.05, "Lead", seg=4)
    so.cyl((cx, cy, 32.8), 0.26, 0.9, "CardRed", seg=12)
    so.cyl((cx, cy, 33.55), 0.26, 0.6, "CardRed", seg=12, r2=0.03)
    # a hatch and windows on the capsule, a stripe of rivets round the stages
    for k in range(3):
        a = math.radians(200 + k * 25)
        ex.sphere((cx + math.cos(a) * 0.95, cy + math.sin(a) * 0.95, 28.9), 0.17, "Black", seg=6)
    for zz in (13.6, 21.8, 26.8):
        for k in range(24):
            a = 2 * math.pi * k / 24
            r_ = 2.42 if zz < 14 else (2.02 if zz < 22 else 1.52)
            ex.cyl((cx + math.cos(a) * r_, cy + math.sin(a) * r_, zz), 0.07, 0.05, "Lead", seg=6, axis="X", rz=math.degrees(a))


def gantry(so, gx, gy, rx):
    """The launch tower beside the rocket: a red steel lattice with swing arms to the rocket's
    skin (the rocket's centre at x rx, to the west)."""
    H, S = 31.0, 1.8
    so.box((gx, gy, 0.3), (5.4, 5.4, 0.6), "Slate", bevel=0.06)
    legs = [(gx + sx * S, gy + sy * S) for sx in (-1, 1) for sy in (-1, 1)]
    for lx, ly in legs:
        so.box((lx, ly, H / 2 + 0.6), (0.35, 0.35, H), "TileRed")
    z = 0.6
    k = 0
    while z < H:
        z1 = min(z + 3.1, H + 0.6)
        for (ax, ay), (bx, by) in ((legs[0], legs[1]), (legs[2], legs[3]), (legs[0], legs[2]), (legs[1], legs[3])):
            so.rod((ax, ay, z1), (bx, by, z1), 0.1, "TileRed", seg=4)
            if k % 2:
                so.rod((ax, ay, z), (bx, by, z1), 0.07, "TileRed", seg=4)
            else:
                so.rod((bx, by, z), (ax, ay, z1), 0.07, "TileRed", seg=4)
        z, k = z1, k + 1
    so.box((gx, gy, H + 0.75), (4.6, 4.6, 0.3), "Lead")
    # a crane boom on the top
    so.rod((gx, gy, H + 0.9), (gx - 2.0, gy, H + 3.6), 0.12, "TileRed", seg=5)
    so.rod((gx - 2.0, gy, H + 3.6), (gx - 4.3, gy, H + 2.4), 0.09, "TileRed", seg=5)
    so.rod((gx - 4.3, gy, H + 2.4), (gx - 4.3, gy, H + 0.9), 0.03, "Lead", seg=4)
    # the swing arms to the rocket, and the walkway at the top one
    for z_, r_ in ((12.6, 2.4), (20.4, 2.0), (26.0, 1.5)):
        x0, x1 = gx - S, rx + r_ + 0.1
        so.box(((x0 + x1) / 2, gy, z_), (x0 - x1, 1.1, 0.3), "Lead")
        for sy in (-1, 1):
            so.rod((x0, gy + sy * 0.55, z_ + 0.15), (x1, gy + sy * 0.55, z_ + 0.15), 0.05, "TileRed", seg=4)
            so.rod((x0, gy + sy * 0.55, z_ + 1.2), (x1, gy + sy * 0.55, z_ + 1.2), 0.05, "TileRed", seg=4)
        so.rod((x0, gy, z_ - 0.15), ((x0 + x1) / 2, gy, z_ - 1.6), 0.08, "TileRed", seg=4)


def orrery(m, gl_, cx, cy, zc):
    """The grand orrery: a brass sun (it glows) and eight planets on arms, hung from the vault."""
    top = sp_vault_z(abs(cy)) + 0.45
    m.rod((cx, cy, top), (cx, cy, zc + 2.0), 0.16, "Brass", seg=8)
    m.cyl((cx, cy, top - 0.15), 0.9, 0.3, "GoldDark", seg=16)  # the ceiling rose
    m.sphere((cx, cy, zc + 2.3), 0.4, "Brass", seg=10)
    gl_.sphere((cx, cy, zc), 1.9, "Gold", seg=18)  # the sun
    for k in range(12):  # its gilt rays
        a = 2 * math.pi * k / 12
        p = Vector((cx + math.cos(a) * 2.0, cy + math.sin(a) * 2.0, zc))
        q = Vector((cx + math.cos(a) * (2.9 if k % 2 else 2.5), cy + math.sin(a) * (2.9 if k % 2 else 2.5), zc))
        m.rod(p, q, 0.12, "Gold", seg=4, r2=0.01)
    m.cyl((cx, cy, zc + 1.95), 0.5, 0.25, "Brass", seg=12)
    m.cyl((cx, cy, zc - 2.0), 0.3, 0.4, "Brass", seg=10, r2=0.05)  # the finial under the sun
    planets = [  # (radius of orbit, arm height over the sun, drop, angle, planet radius, colour)
        (3.6, 2.5, 1.6, 20, 0.35, "Stone"),
        (4.9, 2.8, 2.6, 75, 0.55, "Ochre"),
        (6.2, 3.1, 3.2, 140, 0.6, "CardBlue"),
        (7.4, 3.4, 4.0, 205, 0.45, "Terracotta"),
        (8.9, 3.7, 3.4, 265, 1.3, "Coir"),
        (10.1, 4.0, 4.2, 320, 1.0, "CardYellow"),
        (11.1, 4.3, 4.8, 15, 0.75, "Teal"),
        (12.0, 4.6, 5.2, 110, 0.72, "CardBlue"),
    ]
    for i, (R, up, drop, ang, pr, colour) in enumerate(planets):
        a = math.radians(ang)
        hub = Vector((cx, cy, zc + up))
        end = Vector((cx + math.cos(a) * R, cy + math.sin(a) * R, zc + up))
        m.cyl(tuple(hub), 0.32, 0.18, "Brass", seg=12)
        m.rod(hub, end, 0.07, "Brass", seg=5)
        m.sphere(tuple(end), 0.13, "Gold", seg=6)
        p = end - Vector((0, 0, drop))
        m.rod(end, p + Vector((0, 0, pr)), 0.04, "Brass", seg=4)
        m.sphere(tuple(p), pr, colour, seg=14)
        if i == 2:  # the earth's moon on its own little arm
            q = p + Vector((math.cos(a + 1.2) * 1.1, math.sin(a + 1.2) * 1.1, 0.4))
            m.rod(p + Vector((0, 0, 0.4)), q, 0.03, "Brass", seg=4)
            m.sphere(tuple(q), 0.17, "Sheet", seg=8)
            for j in range(3):  # its seas
                m.sphere(tuple(p + Vector((math.cos(j * 2.1) * 0.42, math.sin(j * 2.1) * 0.42, 0.25 - j * 0.2))), 0.22,
                         "Leaf", seg=6, sz=0.5)
        if i == 4:  # jupiter's bands
            for zz, col in ((0.45, "CoirDark"), (-0.1, "Ochre"), (-0.55, "CoirDark")):
                rr = math.sqrt(max(pr * pr - zz * zz, 0.01)) + 0.01
                m.torus(tuple(p + Vector((0, 0, zz))), rr, 0.09, col, axis="Z", seg=24, ring=4)
        if i == 5:  # saturn's rings, tilted
            M = Matrix.Translation(p) @ Matrix.Rotation(math.radians(22), 4, "X")
            ring = [(math.cos(t) * 2.1, math.sin(t) * 2.1) for t in [2 * math.pi * j / 32 for j in range(32)]]
            hole = [(math.cos(t) * 1.35, math.sin(t) * 1.35) for t in [2 * math.pi * j / 32 for j in range(32)]]
            for j in range(32):  # an annulus as 32 quads (blade needs one outline)
                j2 = (j + 1) % 32
                m.blade([hole[j], ring[j], ring[j2], hole[j2]], 0.04, "Cream" if j % 4 else "Paper", M)
    # the great brass hoop of the zodiac round it all, hung on four rods
    hz = zc + 5.3
    m.torus((cx, cy, hz), 12.8, 0.1, "Brass", axis="Z", seg=64, ring=5)
    for k in range(12):
        a = 2 * math.pi * k / 12
        c_ = (cx + math.cos(a) * 12.8, cy + math.sin(a) * 12.8, hz)
        star4(m, facing(c_, (math.cos(a), math.sin(a), 0)), 0.55, "Gold", th=0.06, points=4 + (k % 2) * 2)
    for k in range(4):
        a = 2 * math.pi * k / 4 + math.pi / 4
        m.rod((cx + math.cos(a) * 12.8, cy + math.sin(a) * 12.8, hz), (cx + math.cos(a) * 1.0, cy + math.sin(a) * 1.0, top - 0.6),
              0.05, "Brass", seg=4)


def telescope(so, ex, px, py, z0):
    """The great refractor on its cast-iron pier, aimed up at the observing slit."""
    lathe(so, (px, py, z0), [(1.9, 0.0), (1.9, 0.4), (1.5, 0.6), (1.15, 1.1), (0.95, 4.9), (1.25, 5.25), (1.25, 5.6),
                             (0, 5.6)], "Lead", seg=24)
    so.torus((px, py, z0 + 0.45), 1.75, 0.08, "Brass", axis="Z", seg=28, ring=4)
    P = Vector((px, py, z0 + 6.6))
    d = (Vector((px, 0.0, 49.0)) - P).normalized()
    side = d.cross(Vector((0, 0, 1))).normalized()
    # the mount: a polar axis block on the pier and the cradle holding the tube
    so.box((px, py, z0 + 5.95), (1.6, 2.0, 0.7), "Brass", bevel=0.08)
    so.rod((px, py + 0.4, z0 + 6.0), tuple(P), 0.45, "Brass", seg=14)
    so.rod(P - side * 1.2, P + side * 1.0, 0.3, "Brass", seg=12)
    cw = P - side * 1.2
    so.rod(cw, cw - side * 2.6, 0.12, "Lead", seg=8)  # the counterweight's bar
    so.cyl(tuple(cw - side * 2.4), 0.6, 0.8, "Lead", seg=14, axis="X")
    T = P + side * 1.0
    a, b = T - d * 6.5, T + d * 11.5
    so.rod(a, b, 0.78, "Brass", seg=20, r2=0.9)
    for t_ in (0.05, 0.3, 0.62, 0.86):
        c_ = a.lerp(b, t_)
        so.rod(c_ - d * 0.15, c_ + d * 0.15, 0.84 + 0.12 * t_, "GoldDark", seg=20)
    so.rod(b - d * 2.6, b + d * 0.4, 1.02, "Walnut", seg=20)  # the dew cap
    ex.rod(b - d * 0.2, b + d * 0.1, 0.9, "Black", seg=20)  # the lens, deep in the cap
    so.rod(a - d * 0.9, a, 0.42, "Brass", seg=12)  # the focuser and its eyepiece
    so.rod(a - d * 1.6, a - d * 0.9, 0.2, "Black", seg=10)
    for s in (-1, 1):
        so.rod(a - d * 0.45 + side * s * 0.4, a - d * 0.45 + side * s * 0.75, 0.12, "Brass", seg=6)
    up = side.cross(d).normalized()
    f0, f1 = a + d * 2.0 + up * 1.15, a + d * 6.0 + up * 1.15  # the finder scope
    so.rod(f0, f1, 0.22, "Brass", seg=10)
    for t_ in (0.2, 0.8):
        so.rod(f0.lerp(f1, t_), f0.lerp(f1, t_) - up * 0.4, 0.06, "Brass", seg=4)


def astronaut(so, ex, gl, ax, ay, z0, face_deg):
    """The astronaut skeleton in a moon suit, its skull grinning out of the helmet. Local frame:
    x right, y forward, z up, turned so local +y faces `face_deg` (degrees, 0 = +y)."""
    M = Matrix.Translation((ax, ay, z0)) @ Matrix.Rotation(math.radians(face_deg), 4, "Z")
    P = lambda x, y, z: M @ Vector((x, y, z))
    for s in (-1, 1):
        obox(so, M, (s * 0.5, 0.15, 0.32), (0.75, 1.15, 0.64), "Sheet", bevel=0.12)  # boots
        obox(so, M, (s * 0.5, 0.15, 0.06), (0.8, 1.2, 0.12), "Lead")
        so.rod(P(s * 0.5, 0, 0.6), P(s * 0.52, 0, 1.9), 0.42, "Sheet", seg=14, r2=0.45)
        so.sphere(tuple(P(s * 0.52, 0.04, 1.95)), 0.46, "Sheet", seg=12)  # knee
        so.rod(P(s * 0.52, 0, 1.95), P(s * 0.5, 0, 3.2), 0.46, "Sheet", seg=14, r2=0.5)
        for zz in (1.2, 2.6):
            so.torus(tuple(P(s * 0.51, 0, zz)), 0.45, 0.05, "SheetShade", axis="Z", seg=14, ring=4)
    so.rod(P(0, 0, 3.0), P(0, 0, 5.4), 1.0, "Sheet", seg=20, r2=1.05)  # the suit's body
    so.sphere(tuple(P(0, 0, 5.4)), 1.05, "Sheet", seg=16, sz=0.6)
    obox(so, M, (0, -1.25, 4.3), (1.9, 0.9, 2.6), "Sheet", bevel=0.15)  # the life-support pack
    obox(so, M, (0, -1.72, 4.6), (1.3, 0.1, 1.2), "SheetShade")
    obox(so, M, (0, 0.98, 4.1), (1.1, 0.35, 0.75), "Lead", bevel=0.05)  # the chest panel
    for k, col in enumerate(("CardRed", "CardBlue", "Gold", "CardGreen")):
        ex.sphere(tuple(P(-0.35 + k * 0.23, 1.17, 4.2)), 0.07, col, seg=6)
    for s in (-1, 1):
        sh = P(s * 1.15, 0, 5.2)
        el = P(s * 1.45, 0.5, 4.05)
        so.sphere(tuple(sh), 0.42, "Sheet", seg=12)
        so.rod(sh, el, 0.36, "Sheet", seg=12, r2=0.34)
        so.sphere(tuple(el), 0.36, "Sheet", seg=12)
        hand = P(s * 1.25, 1.0, 3.3) if s < 0 else P(s * 1.3, 0.9, 4.6)
        so.rod(el, hand, 0.33, "Sheet", seg=12, r2=0.3)
        so.cyl(tuple(hand), 0.32, 0.2, "Lead", seg=10)
        so.sphere(tuple(hand + (hand - el).normalized() * 0.25), 0.3, "Lead", seg=10)  # gloves
    # the helmet: a neck ring, a glass bubble, a gold sun visor pushed up; the skull inside
    hc = P(0, 0.05, 6.45)
    so.torus(tuple(P(0, 0.05, 5.65)), 0.72, 0.14, "SheetShade", axis="Z", seg=20, ring=6)
    gl.sphere(tuple(hc), 0.98, "Glass", seg=18)
    # the helmet's white hard shell over the back of the bubble (its axis pointing backwards), the
    # glass open at the front, a brass rim round the opening
    HR = 1.04
    back = Matrix.Rotation(math.radians(face_deg), 4, "Z") @ Matrix.Rotation(math.radians(90), 4, "X")
    prof = [(HR * math.sin(math.radians(f)), HR * math.cos(math.radians(f))) for f in range(0, 106, 15)]
    prof[0] = (0.0, HR)
    prof += [(r * 0.95, z * 0.95) for r, z in reversed(prof)]
    lathe(so, tuple(hc), prof, "Sheet", seg=20, M=back)
    rim_c = hc + (M.to_3x3() @ Vector((0, -HR * math.cos(math.radians(105)), 0)))
    rim_r = HR * math.sin(math.radians(105))
    fwd = (M.to_3x3() @ Vector((0, 1, 0))).normalized()
    side_ = (M.to_3x3() @ Vector((1, 0, 0))).normalized()
    ring = [rim_c + side_ * math.cos(2 * math.pi * k / 20) * rim_r + Vector((0, 0, 1)) * math.sin(2 * math.pi * k / 20) * rim_r
            for k in range(20)]
    for a_, b_ in zip(ring, ring[1:] + ring[:1]):
        so.rod(a_, b_, 0.07, "Brass", seg=5)
    ex.skull(tuple(P(0, 0.12, 6.35)), 1.05, "Ivory", rz=face_deg + 180)
    # the flag in its left hand: a pole planted in the dust, a plain white flag (the user, 2026-11-24/25:
    # a red flag with a gold star looked like a real country's flag; no colour or emblem on it)
    f0 = P(-1.25, 1.0, 0.0)
    so.rod(f0, f0 + Vector((0, 0, 8.6)), 0.07, "Brass", seg=6)
    fl = Matrix.Translation(f0 + Vector((0, 0, 8.5))) @ Matrix.Rotation(math.radians(face_deg + 180), 4, "Z")         @ Matrix.Rotation(math.pi / 2, 4, "X")
    so.rod(f0 + Vector((0, 0, 8.5)), (fl @ Vector((2.9, 0, 0))), 0.05, "Brass", seg=4)
    ex.blade([(0, 0), (2.85, 0), (2.85, -1.8), (1.4, -1.7), (0, -1.85)], 0.05, "Ivory", fl)


def lander(so, ex, lx, ly, z0, rz):
    """The lunar lander: a gold-foiled descent stage on four legs, the faceted ascent cabin on top."""
    R = Matrix.Translation((lx, ly, z0)) @ Matrix.Rotation(math.radians(rz), 4, "Z")
    P = lambda x, y, z: R @ Vector((x, y, z))
    # the descent stage: an octagonal box wrapped in crinkled gold foil
    lathe(so, tuple(P(0, 0, 2.0)), [(0, 0), (2.45, 0.0), (2.45, 2.2), (0, 2.2)], "Gold", seg=8,
          M=Matrix.Rotation(math.radians(rz + 22.5), 4, "Z"))
    for k in range(16):  # the foil's crinkles
        a = math.radians(rz + 22.5 * k)
        h = 0.5 + 0.6 * _rnd(k, 70)
        ex.box(tuple(P(math.cos(math.radians(22.5 * k)) * 2.3, math.sin(math.radians(22.5 * k)) * 2.3, 2.3 + 1.6 * _rnd(k, 71))),
               (0.12, 0.7, h), "Ochre" if k % 2 else "GoldDark", rz=math.degrees(a))
    so.cyl(tuple(P(0, 0, 1.6)), 0.85, 0.8, "Lead", seg=14, r2=1.1)  # the descent engine
    for k in range(4):
        a = math.radians(45 + 90 * k)
        top = P(math.cos(a) * 2.2, math.sin(a) * 2.2, 3.4)
        foot = P(math.cos(a) * 4.2, math.sin(a) * 4.2, 0.55)
        so.rod(top, foot, 0.17, "Gold", seg=8)
        so.rod(P(math.cos(a) * 2.2, math.sin(a) * 2.2, 2.2), foot.lerp(top, 0.35), 0.08, "Lead", seg=5)
        so.cyl(tuple(foot - Vector((0, 0, 0.3))), 0.65, 0.3, "Sheet", seg=14, r2=0.5)
    # the ladder down the front leg
    a = math.radians(45)
    for k in range(6):
        t_ = 0.15 + 0.13 * k
        p = P(math.cos(a) * (2.2 + 2.0 * t_), math.sin(a) * (2.2 + 2.0 * t_), 3.4 - 2.85 * t_)
        side = (R.to_3x3() @ Vector((-math.sin(a), math.cos(a), 0))).normalized()
        so.rod(p - side * 0.35, p + side * 0.35, 0.05, "Lead", seg=4)
    so.box(tuple(P(0, 0, 4.25)), (4.2, 4.2, 0.3), "Lead", rz=rz)
    # the ascent stage: a faceted cabin, black triangle windows, the antenna dish
    obox(so, R, (0, -0.2, 5.6), (3.2, 2.6, 2.4), "Sheet", bevel=0.25)
    obox(so, R, (0, 0.95, 5.4), (2.4, 1.4, 1.9), "SheetShade", bevel=0.2)
    obox(so, R, (0, -1.7, 5.4), (2.2, 0.8, 1.6), "Lead", bevel=0.1)
    for s in (-1, 1):
        wM = R @ Matrix.Translation((s * 0.62, 1.66, 5.85)) @ Matrix.Rotation(math.pi / 2, 4, "X")
        ex.blade([(-0.45 * s, -0.3), (0.45 * s, -0.3), (0.0, 0.42)] if s > 0 else [(-0.45, -0.3), (0.45, -0.3), (0.0, 0.42)],
                 0.06, "Black", wM)
    obox(so, R, (0, 1.68, 4.75), (0.95, 0.12, 0.9), "Lead")  # the hatch
    so.cyl(tuple(P(0, -0.2, 7.0)), 0.9, 0.4, "Lead", seg=14)
    so.rod(P(1.0, -0.6, 6.8), P(1.6, -1.0, 8.1), 0.05, "Lead", seg=4)
    lathe(so, tuple(P(1.6, -1.0, 8.1)), [(0, 0), (0.75, 0.25), (0.8, 0.3), (0, 0.12)], "Sheet", seg=14)
    for s in (-1, 1):  # the thruster quads at the corners
        for t in (-1, 1):
            c_ = P(s * 1.75, t * 1.45 - 0.2, 6.3)
            so.box(tuple(c_), (0.4, 0.4, 0.4), "Lead", rz=rz)
            so.rod(c_, c_ + (R.to_3x3() @ Vector((s * 0.5, 0, 0))), 0.1, "Lead", seg=5, r2=0.16)


def alien(ex, cx, cy, z0):
    """The alien skeleton floating in its specimen jar: a slim body, long arms with three long
    fingers, a huge cranium and huge eye sockets."""
    def b(a, c, r=0.1):
        ex.rod(a, c, r, "Ivory", seg=6, r2=r * 0.85)
        ex.sphere(tuple(Vector(c)), r * 1.15, "Ivory", seg=6)
    V = lambda x, y, z: Vector((cx + x, cy + y, z0 + z))
    for s in (-1, 1):  # legs, dangling
        hip, knee, ank = V(s * 0.35, 0, 2.2), V(s * 0.42, -0.15, 1.1), V(s * 0.38, 0.05, 0.15)
        b(hip, knee, 0.11)
        b(knee, ank, 0.09)
        for k in (-1, 0, 1):
            b(ank, ank + Vector((k * 0.15, -0.45, -0.1)), 0.04)
    ex.sphere(tuple(V(0, 0, 2.3)), 0.45, "Ivory", seg=10, sz=0.45)  # the pelvis
    for k in range(9):  # the spine
        ex.sphere(tuple(V(0, 0.18, 2.45 + k * 0.24)), 0.1, "Ivory", seg=6)
    for k in range(5):  # the ribs
        z_ = 3.0 + k * 0.28
        w_ = 0.55 - 0.06 * abs(k - 2)
        for s in (-1, 1):
            pts = [tuple(V(s * w_ * math.sin(t * math.pi * 0.9), 0.18 - 0.5 * (1 - math.cos(t * math.pi * 0.9)), z_ - 0.05 * t))
                   for t in [j / 5 for j in range(6)]]
            sweep(ex, pts, [0.04] * len(pts), "Ivory", seg=4)
    for s in (-1, 1):  # long arms, three long fingers each
        sh = V(s * 0.6, 0.1, 4.6)
        el = V(s * 1.0, -0.3, 3.4)
        wr = V(s * 0.9, -0.6, 2.4)
        b(sh, el, 0.08)
        b(el, wr, 0.07)
        for k in (-1, 0, 1):
            p = wr
            for j in range(3):
                q = p + Vector((k * 0.12 + s * 0.04, -0.12, -0.32))
                b(p, q, 0.035)
                p = q
    ex.rod(V(0, 0.18, 4.6), V(0, 0.1, 5.0), 0.07, "Ivory", seg=6)  # the neck
    ex.sphere(tuple(V(0, 0.0, 5.95)), 0.95, "Ivory", seg=16, sz=1.15)  # the huge cranium
    ex.sphere(tuple(V(0, -0.55, 5.15)), 0.42, "Ivory", seg=12, sz=0.9)  # the little jaw
    for s in (-1, 1):  # the huge eye sockets
        eM = facing(tuple(V(s * 0.42, -0.83, 5.65)), (s * 0.35, -1, 0.1), spin=-s * 30)
        ex.blade([(math.cos(t) * 0.42, math.sin(t) * 0.24) for t in [2 * math.pi * j / 14 for j in range(14)]], 0.1, "Black",
                 eM)
    for k in range(3):
        ex.sphere(tuple(V(-0.1 + 0.1 * k, -0.66, 5.05)), 0.03, "Black", seg=4)


def build_space(coll, mat):
    SPACE_STOPS.clear()
    SPACE_LIGHTS.clear()
    W, D = 47.5, 30.0
    IN = 0.5
    DOOR = 24
    north = ("x", D - IN, -1, -W + IN, W - IN)
    south = ("x", -D + IN, 1, -W + IN, W - IN)
    west = ("y", -W + IN, 1, -D + IN, D - IN)
    east = ("y", W - IN, -1, -D + IN, D - IN)
    HIGH = (8.0, 20.0, 25.0, 33.4)  # the high doorway from Dino Hall's balcony
    walls = [(north, []), (south, [(1.5, 13.5, 0, DOOR)]), (west, [(-5.0, 7.0, 0, DOOR), HIGH]), (east, [])]
    RIBS = (-41.0, -29.25, -17.5, -5.75, 5.75, 17.5, 29.25, 41.0)
    DECK_X1, DECK_Y0 = 7.5, 4.6  # the deck's east and south edges (planks)
    T1 = 18.0 / 11  # the bottom flight's tread
    T2 = 27.0 / 11  # the top flight's tread

    def step_top(k, low):
        return low + 12.5 * (k - 0.5) / 11

    def behind(wall, u, z):
        """Is this point of the wall hidden behind the deck or the stairs?"""
        axis, face, inward = wall[0], wall[1], wall[2]
        if axis == "x" and inward < 0:  # north
            if u < DECK_X1 + 0.5 and 22.3 < z < 26.0:
                return True
            if u > 7.0:
                top = 25.0 if u < 7.5 else 12.5 + 12.5 * min(1.0, (34.5 - u) / 27.0)
                return z < top + 1.2
        if axis == "y" and inward > 0:  # west
            return u > 4.0 and 22.3 < z < 26.0
        if axis == "y" and inward < 0:  # east
            if u > 17.0:
                return z < 13.7
            if u > -1.5:
                return z < (u + 1) / 18 * 12.5 + 1.5
        return False

    # --- the walls: walnut skirting and panelled dado, a brass rail, ink-blue plaster scattered
    #     with stars, a frieze of the moon's phases, a gilt cornice; the end walls rise to the vault
    wd = Mesh("Space_Walls")
    fr = Mesh("Space_Frieze")
    for wall, ops in walls:
        axis, face, inward, u0, u1 = wall
        wall_band(wd, wall, 0, 0.6, 0.35, "WalnutDark", ops)
        wall_band(wd, wall, 0.6, 4.4, 0.2, "WalnutDark", ops)
        for pu0, pu1, z0, z1 in band_pieces(u0, u1, 0.6, 4.4, ops):
            n = max(1, int((pu1 - pu0) / 3.0))
            step = (pu1 - pu0) / n
            for k in range(n):
                ua, ub = pu0 + k * step + 0.2, pu0 + (k + 1) * step - 0.2
                if ub - ua < 0.4:
                    continue
                p = wall_point(wall, (ua + ub) / 2, 2.5, 0.25)
                size = (ub - ua, 0.12, 3.1) if axis == "x" else (0.12, ub - ua, 3.1)
                wd.box(tuple(p), size, "Walnut")
        wall_band(wd, wall, 4.4, 4.8, 0.45, "Brass", ops)
        wall_band(wd, wall, 4.8, 34.0, 0.25, "Ink", ops)
        wall_band(fr, wall, 34.0, 36.5, 0.35, "Plum", ops)
        for pu0, pu1, z0, z1 in band_pieces(u0, u1, 34.0, 36.5, ops):
            n = int((pu1 - pu0) / 4.2)
            if n < 1:
                continue
            step = (pu1 - pu0) / n
            Mf = wall_frame(wall, pu0, pu1, 35.25, 0.37)
            for k in range(n):
                moon_disc(fr, Mf @ Matrix.Translation(((k + 0.5) * step, 0, 0)), 0.8, (k + int(face)) % 8)
            for zz in (34.12, 36.38):
                fr.box(tuple(wall_point(wall, (pu0 + pu1) / 2, zz, 0.42)),
                       (pu1 - pu0, 0.1, 0.14) if axis == "x" else (0.1, pu1 - pu0, 0.14), "Gold")
        wall_band(wd, wall, 36.5, 37.4, 0.6, "WalnutDark", ops)
        wall_band(wd, wall, 37.4, 37.7, 0.8, "GoldDark", ops)
        if axis == "x":  # up past the vault's springing, so the vault meets plaster, never a gap
            wall_band(wd, wall, 37.7, SP_SPRING + 1.0, 0.25, "Ink", [])
        # the stars on the plaster
        n_ = wall_normal(wall)
        for k in range(int((u1 - u0) * 1.25)):
            u = u0 + 1.0 + (u1 - u0 - 2.0) * _rnd(k, 1, face)
            z = 5.6 + 27.8 * _rnd(k, 2, face)
            if any(o[0] - 1.0 < u < o[1] + 1.0 and o[2] - 1.0 < z < o[3] + 1.2 for o in ops) or behind(wall, u, z):
                continue
            r = 0.12 + 0.3 * _rnd(k, 3, face) ** 2
            colour = ("Gold", "Moon", "Ivory", "Brass")[int(_rnd(k, 4, face) * 4) % 4]
            star4(fr, facing(tuple(wall_point(wall, u, z, 0.27)), n_, spin=40 * _rnd(k, 5, face)), r, colour, th=0.03,
                  points=4 if r < 0.3 else 5)
        if axis == "y":  # the end walls: plaster up under the vault and the slit
            M = facing((face + inward * 0.15, 0, 0), (inward, 0, 0))
            ly = Vector(M.col[0][:3]).y
            prof = [(ay, sp_vault_z(ay) + 0.75) for ay in [D - IN - (D - IN - SP_SLOT) * k / 12 for k in range(13)]]
            pts = [(-(D - IN), 37.4), (D - IN, 37.4)] + prof + [(SP_SLOT, 49.85), (-SP_SLOT, 49.85)]
            pts += [(-ay, z) for ay, z in reversed(prof)]
            wd.blade([(y * ly, z) for y, z in pts], 0.3, "Ink", M)
            # a gilt sun-and-moon medallion high on each end wall
            cM = facing((face + inward * 0.35, 0, 42.6), (inward, 0, 0))
            wd.blade(circle(3.3, 32), 0.12, "WalnutDark", cM)
            fr.torus(tuple(cM @ Vector((0, 0, 0.1))), 3.15, 0.1, "Gold", axis="X", seg=36, ring=5)
            if inward > 0:  # west: a sunburst
                fr.blade(circle(1.3, 20), 0.1, "Gold", cM @ Matrix.Translation((0, 0, 0.1)))
                for k in range(16):
                    a_ = math.pi * k / 8
                    r_ = 2.8 if k % 2 == 0 else 2.1
                    fr.blade([(math.cos(a_ - 0.13) * 1.25, math.sin(a_ - 0.13) * 1.25), (math.cos(a_) * r_, math.sin(a_) * r_),
                              (math.cos(a_ + 0.13) * 1.25, math.sin(a_ + 0.13) * 1.25)], 0.06, "Gold" if k % 2 == 0 else "Brass",
                             cM @ Matrix.Translation((0, 0, 0.12)))
            else:  # east: a crescent moon
                pts_ = [(math.cos(t) * 2.4, math.sin(t) * 2.4) for t in [math.pi * (0.5 + j / 16) for j in range(17)]]
                pts_ += [(math.cos(t) * 2.0 * 0.62 - 0.55, math.sin(t) * 2.2) for t in [math.pi * (1.5 - j / 16) for j in range(17)]]
                fr.blade(pts_, 0.1, "Gold", cM @ Matrix.Translation((0.4, 0, 0.12)))
                for k in range(5):
                    star4(fr, cM @ Matrix.Translation((0.9 + 0.5 * math.cos(k * 1.3), -1.6 + k * 0.8, 0.13)), 0.22, "Brass")
    # the door surrounds: walnut pilasters with brass capitals, a lintel, a brass star over each
    for wall, (u_a, u_b) in ((west, (-5.0, 7.0)), (south, (1.5, 13.5))):
        n_ = wall_normal(wall)
        for u in (u_a - 0.6, u_b + 0.6):
            wd.box(tuple(wall_point(wall, u, 12.2, 0.6)), (1.2, 1.2, 24.4) if wall[0] == "x" else (1.2, 1.2, 24.4), "Walnut",
                   bevel=0.08)
            wd.box(tuple(wall_point(wall, u, 0.45, 0.7)), (1.6, 1.4, 0.9), "WalnutDark", bevel=0.06)
            wd.box(tuple(wall_point(wall, u, 23.6, 0.75)), (1.5, 1.5, 0.5), "Brass", bevel=0.05)
        uc = (u_a + u_b) / 2
        wd.box(tuple(wall_point(wall, uc, 25.0, 0.6)), (u_b - u_a + 2.4, 1.2, 1.2) if wall[0] == "x" else (1.2, u_b - u_a + 2.4, 1.2),
               "Walnut", bevel=0.08)
        wd.box(tuple(wall_point(wall, uc, 24.35, 1.15)), (u_b - u_a + 1.6, 0.2, 0.12) if wall[0] == "x" else (0.2, u_b - u_a + 1.6, 0.12),
               "Brass")
        sM = facing(tuple(wall_point(wall, uc, 28.0, 0.35)), n_)
        fr.blade(circle(1.9, 24), 0.08, "WalnutDark", sM)
        star4(fr, sM @ Matrix.Translation((0, 0, 0.08)), 1.75, "Gold", th=0.12, points=8)
        star4(fr, sM @ Matrix.Translation((0, 0, 0.15)) @ Matrix.Rotation(math.pi / 8, 4, "Z"), 1.1, "Brass", th=0.1, points=8)
        # the threshold, up to the wall's middle line (the next room's stops there too)
        wd.box(tuple(wall_point(wall, uc, 0.12, 0.0)), (11.8, 1.0, 0.24) if wall[0] == "x" else (1.0, 11.8, 0.24), "SlateLight")
    # the high doorway's architrave (onto Dino Hall's balcony)
    for u in (HIGH[0] - 0.45, HIGH[1] + 0.45):
        wd.box(tuple(wall_point(west, u, (HIGH[2] + HIGH[3]) / 2 + 0.3, 0.55)), (1.0, 0.9, HIGH[3] - HIGH[2] + 0.6), "Walnut",
               bevel=0.06)
    wd.box(tuple(wall_point(west, (HIGH[0] + HIGH[1]) / 2, HIGH[3] + 0.3, 0.55)), (1.0, HIGH[1] - HIGH[0] + 1.9, 0.6), "Walnut",
           bevel=0.06)
    wd.box(tuple(wall_point(west, (HIGH[0] + HIGH[1]) / 2, HIGH[3] - 0.04, 1.0)), (0.12, HIGH[1] - HIGH[0] + 1.2, 0.1), "Brass")

    # the walls' light stops: 0.35 deep from the wall line (in front of the plaster), doorways open
    sp_stop((0, D - IN - 0.175, 19.2), (2 * (W - IN), 0.35, 38.4))
    sp_stop((-22.75, -D + IN + 0.175, 19.2), (48.5, 0.35, 38.4))
    sp_stop((30.25, -D + IN + 0.175, 19.2), (33.5, 0.35, 38.4))
    sp_stop((7.5, -D + IN + 0.175, 31.2), (12.0, 0.35, 14.4))
    wx = -W + IN + 0.175
    for y0, y1, z0, z1 in ((-29.5, -5.0, 0, 50), (-5.0, 7.0, 24, 50), (7.0, 8.0, 0, 50), (8.0, 20.0, 0, 25),
                           (8.0, 20.0, HIGH[3], 50), (20.0, 29.5, 0, 50)):
        sp_stop((wx, (y0 + y1) / 2, (z0 + z1) / 2), (0.35, y1 - y0, z1 - z0))
    sp_stop((W - IN - 0.175, 0, 25), (0.35, 2 * (D - IN), 50))

    # --- the vault: gilt ribs on an ink-blue barrel vault, stars and constellations painted on it,
    #     the observing slit along the crown glazed with moonlight
    rf = Mesh("Space_Vault")
    gl = Mesh("Space_Glass")
    SEG = 12
    ys = [D - IN - (D - IN - SP_SLOT) * k / SEG for k in range(SEG + 1)]
    board_pts = []  # (point on the boards' underside, inward normal) for the stars
    for s in (-1, 1):
        for k in range(SEG):
            ya, yb = s * ys[k], s * ys[k + 1]
            za, zb = sp_vault_z(ys[k]), sp_vault_z(ys[k + 1])
            ln = math.hypot(yb - ya, zb - za)
            ang = math.degrees(math.atan2(zb - za, yb - ya))
            ny, nz = -(zb - za) / ln, (yb - ya) / ln
            if nz < 0:
                ny, nz = -ny, -nz
            my, mz = (ya + yb) / 2, (za + zb) / 2
            for x in RIBS:
                rf.box((x, my, mz), (0.6, ln + 0.06, 0.9), "GoldDark", rx=ang)
                rf.box((x, my - ny * 0.5, mz - nz * 0.5), (0.9, ln + 0.06, 0.12), "Gold", rx=ang)
            rf.box((0, my + ny * 0.62, mz + nz * 0.62), (2 * (W - IN), ln + 0.04, 0.2), "Ink", rx=ang)
            rf.box((0, ya + ny * 0.42, za + nz * 0.42), (2 * (W - IN), 0.25, 0.25), "WalnutDark", rx=ang)  # a purlin
            sp_stop((0, my + ny * 0.52, mz + nz * 0.52), (2 * (W - IN), ln, 0.2), tilt=ang)
            board_pts.append((Vector((0, my + ny * 0.5, mz + nz * 0.5)), Vector((0, -ny, -nz)), ya, yb, za, zb))
    # the stars and constellations on the vault (between the ribs)
    rib_gaps = [(-46.5, -41.6)] + [(RIBS[i] + 0.6, RIBS[i + 1] - 0.6) for i in range(len(RIBS) - 1)] + [(41.6, 46.5)]
    cnt = 0
    for gi, (xa, xb) in enumerate(rib_gaps):
        for bi, (c, nrm, ya, yb, za, zb) in enumerate(board_pts):
            for j in range(2):
                cnt += 1
                if _rnd(cnt, 9) < 0.15:
                    continue
                t_ = _rnd(cnt, 10)
                x = xa + (xb - xa) * _rnd(cnt, 11)
                p = Vector((x, ya + (yb - ya) * t_, za + (zb - za) * t_)) + (c - Vector((0, (ya + yb) / 2, (za + zb) / 2)))
                r = 0.1 + 0.34 * _rnd(cnt, 12) ** 2.2
                colour = ("Gold", "Moon", "Ivory", "Gold", "Brass")[int(_rnd(cnt, 13) * 5) % 5]
                star4(rf, facing(tuple(p), nrm, spin=90 * _rnd(cnt, 14)), r, colour, th=0.03, points=4 if r < 0.28 else 5)
    # constellations: a few figures of bright stars joined by thin moonlight lines
    figures = [
        # (x, y) of each star in the vault's plan, then the lines between them (index pairs)
        ([(-35.0, -12.0), (-32.0, -14.5), (-29.5, -13.0), (-26.0, -16.0), (-23.0, -20.5), (-21.5, -16.5), (-24.5, -12.0)],
         [(0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (5, 6), (6, 3)]),  # the Plough
        ([(14.0, 14.0), (16.5, 18.5), (19.0, 15.5), (17.0, 12.0), (15.0, 9.0), (18.5, 8.5), (16.6, 14.6), (17.6, 14.9),
          (18.6, 15.2)], [(0, 1), (1, 2), (0, 3), (2, 3), (3, 4), (3, 5), (6, 7), (7, 8)]),  # the Hunter
        ([(-12.0, 17.0), (-9.0, 19.5), (-6.0, 17.5), (-3.0, 20.0), (0.0, 18.0)], [(0, 1), (1, 2), (2, 3), (3, 4)]),  # the W
        ([(32.0, -10.0), (35.5, -12.5), (38.0, -9.0), (35.0, -7.0), (35.5, -12.5 - 4.5)],
         [(0, 1), (1, 2), (2, 3), (3, 0), (1, 4)]),  # the Cross
    ]
    for pts, lines in figures:
        vp = []
        for x, y in pts:
            ay = abs(y)
            z = sp_vault_z(ay)
            k = min(range(len(board_pts)), key=lambda i: abs((board_pts[i][2] + board_pts[i][3]) / 2 - y))
            nrm = board_pts[k][1]
            p = Vector((x, y, z)) + (board_pts[k][0] - Vector((0, (board_pts[k][2] + board_pts[k][3]) / 2,
                                                                (board_pts[k][4] + board_pts[k][5]) / 2)))
            vp.append((p, nrm))
            star4(rf, facing(tuple(p + nrm * 0.03), nrm), 0.6, "Gold", th=0.04, points=5)
        for a_, b_ in lines:
            pa, pb = vp[a_][0] + vp[a_][1] * 0.05, vp[b_][0] + vp[b_][1] * 0.05
            rf.rod(pa, pb, 0.04, "Moon", seg=4)
    # the slit: walnut sides up to the moon glass, ties across at each rib
    for s in (-1, 1):
        rf.box((0, s * SP_SLOT, SP_CROWN + 0.25), (2 * (W - IN), 0.7, 0.6), "GoldDark")
        rf.box((0, s * (SP_SLOT + 0.1), 48.6), (2 * (W - IN), 0.2, 2.2), "Ink")
        rf.box((0, s * SP_SLOT, 49.45), (2 * (W - IN), 0.6, 0.35), "WalnutDark")
        sp_stop((0, s * (SP_SLOT - 0.05), 48.6), (2 * (W - IN), 0.1, 2.2))
    gl.box((0, 0, 49.62), (2 * (W - IN), 2 * SP_SLOT, 0.06), "Moon")
    sp_stop((0, 0, 49.6), (2 * (W - IN), 2 * SP_SLOT, 0.1))
    for x in RIBS:
        rf.box((x, 0, SP_CROWN + 0.2), (0.6, 2 * SP_SLOT, 0.5), "GoldDark")
        rf.box((x, 0, 49.3), (0.5, 2 * SP_SLOT, 0.4), "WalnutDark")

    # --- the floor: an ink and plum chequer, an inlaid brass zodiac under the orrery
    fl = Mesh("Space_Floor")
    T = 3.3
    fl.box((0, 0, 0.03), (2 * (W - IN), 2 * (D - IN), 0.06), "Black")
    for i in range(math.floor(-(W - IN) / T), math.ceil((W - IN) / T)):
        for j in range(math.floor(-(D - IN) / T), math.ceil((D - IN) / T)):
            xa, xb = max(-(W - IN), i * T), min(W - IN, (i + 1) * T)
            ya, yb = max(-(D - IN), j * T), min(D - IN, (j + 1) * T)
            if xb - xa < 0.3 or yb - ya < 0.3:
                continue
            fl.box(((xa + xb) / 2, (ya + yb) / 2, 0.1), (xb - xa - 0.1, yb - ya - 0.1, 0.2), "Plum" if (i + j) % 2 else "Ink")
    sp_stop((0, 0, 0.1), (2 * (W - IN), 2 * (D - IN), 0.2))
    OX, OY = 2.0, -9.0  # the orrery's centre
    for r_, w_ in ((7.6, 0.16), (8.2, 0.16), (2.2, 0.12)):
        n = 72
        for j in range(n):
            a0, a1 = 2 * math.pi * j / n, 2 * math.pi * (j + 1) / n
            p = Vector((OX + r_ * math.cos(a0), OY + r_ * math.sin(a0), 0.22))
            q = Vector((OX + r_ * math.cos(a1), OY + r_ * math.sin(a1), 0.22))
            fl.box(tuple((p + q) / 2), ((q - p).length + 0.02, w_, 0.04), "Brass", rz=math.degrees(math.atan2(q.y - p.y, q.x - p.x)))
    for k in range(12):  # the twelve signs: a star between the rings, a spoke inward
        a = 2 * math.pi * k / 12 + math.pi / 12
        star4(fl, Matrix.Translation((OX + 7.9 * math.cos(a), OY + 7.9 * math.sin(a), 0.23)), 0.26, "Gold", th=0.03)
        a2 = 2 * math.pi * k / 12
        p, q = Vector((OX + 2.3 * math.cos(a2), OY + 2.3 * math.sin(a2), 0.22)), Vector((OX + 7.5 * math.cos(a2), OY + 7.5 * math.sin(a2), 0.22))
        fl.box(tuple((p + q) / 2), ((q - p).length, 0.1, 0.04), "Brass", rz=math.degrees(a2))
    star4(fl, Matrix.Translation((OX, OY, 0.23)), 1.8, "Gold", th=0.03, points=8)

    # --- the moon's surface: grey dust round a crater, on the floor of the south-west (mess:
    #     footprints show here, so no prints are modelled in it)
    lu = Mesh("Space_Lunar")
    MX, MY = -28.0, -14.0
    outline = []
    for j in range(48):
        a = 2 * math.pi * j / 48
        k_ = 1 + 0.07 * math.sin(3 * a + 1.0) + 0.04 * math.sin(7 * a + 0.4)
        outline.append((MX + math.cos(a) * 16.8 * k_, MY + math.sin(a) * 13.2 * k_))
    outline = [(max(-46.5, x), max(-28.9, min(-1.0, y))) for x, y in outline]
    lu.blade(outline, 0.12, "Cream", Matrix.Translation((0, 0, 0.26)))
    CX, CY, CR = -19.5, -15.0, 5.8  # the crater
    lu.blade(circle(CR, 32), 0.06, "FossilDark", Matrix.Translation((CX, CY, 0.33)))
    for j in range(30):  # its rim: flattened stones in a ring
        a = 2 * math.pi * j / 30
        r_ = CR + 0.4 * _rnd(j, 80)
        stone(lu, (CX + math.cos(a) * r_, CY + math.sin(a) * r_, 0.3), 0.85 + 0.35 * _rnd(j, 81), j * 1.7,
              "Fossil" if j % 3 else "Cream", flat=0.32)
    stone(lu, (CX + 0.4, CY - 0.3, 0.32), 1.1, 4.4, "Fossil", flat=0.35)  # the central peak
    for (x_, y_, r_) in ((-41.0, -4.5, 1.6), (-12.5, -24.0, 1.5), (-33.0, -25.0, 2.2), (-14.0, -5.5, 1.2)):
        lu.blade(circle(r_, 18), 0.04, "FossilDark", Matrix.Translation((x_, y_, 0.33)))
        for j in range(12):
            a = 2 * math.pi * j / 12
            stone(lu, (x_ + math.cos(a) * r_, y_ + math.sin(a) * r_, 0.3), 0.35 + 0.15 * _rnd(j, 82, r_), j * 2.3 + r_,
                  "Fossil" if j % 2 else "Cream", flat=0.35)
    for j in range(14):  # loose rocks
        x_ = MX - 13 + 26 * _rnd(j, 83)
        y_ = MY - 10 + 20 * _rnd(j, 84)
        if math.hypot(x_ - CX, y_ - CY) < CR + 1.5:
            continue
        stone(lu, (x_, y_, 0.35), 0.25 + 0.3 * _rnd(j, 85), j * 3.1, "FossilDark" if j % 2 else "Stone", flat=0.6)
    for c_, s_ in (((MX, MY, 0.26), (25.0, 18.0, 0.12)), ((MX, MY, 0.26), (30.0, 10.0, 0.12)), ((MX, MY, 0.26), (14.0, 23.0, 0.12))):
        sp_stop(c_, s_)

    # --- the deck: a walnut-boarded gallery on iron girders and columns, a brass balustrade
    dk = Mesh("Space_Deck")
    so = Mesh("Space_Solid")
    dk.box(((-W + IN + DECK_X1) / 2, (5.4 + D - IN) / 2, 24.3), (DECK_X1 + W - IN, D - IN - 5.4, 1.0), "Walnut")
    nb = int((D - IN - DECK_Y0) / 1.0)
    bw = (D - IN - DECK_Y0) / nb
    for k in range(nb):  # the boards, east-west
        yc = DECK_Y0 + bw * (k + 0.5)
        dk.box(((-W + IN + DECK_X1) / 2, yc, 24.95), (DECK_X1 + W - IN, bw - 0.06, 0.1), "Parquet" if k % 2 else "Walnut")
    dk.box(((-W + IN + DECK_X1) / 2, (DECK_Y0 + D - IN) / 2, 24.85), (DECK_X1 + W - IN, D - IN - DECK_Y0, 0.1), "Black")
    sp_stop(((-W + IN + DECK_X1) / 2, (DECK_Y0 + D - IN) / 2, 24.95), (DECK_X1 + W - IN, D - IN - DECK_Y0, 0.1))
    # the girders along the open edges, riveted, and the beams under the boards
    dk.box(((-W + IN + DECK_X1 + 0.4) / 2, 5.0, 23.8), (DECK_X1 + 0.4 + W - IN, 0.8, 2.0), "Lead")
    dk.box((DECK_X1, (5.4 + 17.8) / 2, 23.8), (0.8, 12.4, 2.0), "Lead")
    for x_ in [(-W + IN) + 0.8 + 1.4 * k for k in range(int((DECK_X1 + W - IN) / 1.4))]:
        for zz in (23.3, 24.3):
            dk.cyl((x_, 4.58, zz), 0.07, 0.06, "Brass", seg=6, axis="Y")
    for y_ in [5.8 + 1.4 * k for k in range(9)]:
        for zz in (23.3, 24.3):
            dk.cyl((DECK_X1 + 0.42, y_, zz), 0.07, 0.06, "Brass", seg=6, axis="X")
    for zz in (22.92, 24.68):  # gilt mouldings along the girders' faces
        dk.box(((-W + IN + DECK_X1 + 0.4) / 2, 4.55, zz), (DECK_X1 + 0.4 + W - IN, 0.1, 0.16), "Gold")
        dk.box((DECK_X1 + 0.45, (5.4 + 17.8) / 2, zz), (0.1, 12.4, 0.16), "Gold")
    sp_stop(((-W + IN + DECK_X1) / 2, 4.5, 23.8), (DECK_X1 + W - IN, 0.1, 2.0))
    sp_stop((DECK_X1 + 0.5, 11.6, 23.8), (0.1, 12.4, 2.0))
    for x_ in (-41.0, -29.0, -17.0, -5.0, 3.5):
        dk.box((x_, (5.4 + D - IN) / 2, 23.45), (0.6, D - IN - 5.4, 0.7), "Lead")
    dk.box(((-W + IN + DECK_X1) / 2, 17.5, 23.45), (DECK_X1 + W - IN, 0.6, 0.7), "Lead")
    sp_stop(((-W + IN + DECK_X1) / 2, (5.4 + D - IN) / 2, 23.75), (DECK_X1 + W - IN, D - IN - 5.4, 0.1))
    for x_, y_ in ((-36.0, 5.0), (-22.0, 5.0), (-8.0, 5.0), (DECK_X1 - 0.2, 5.0)):  # the columns
        so.box((x_, y_, 0.45), (1.6, 1.6, 0.9), "Slate", bevel=0.08)
        so.cyl((x_, y_, 1.0), 0.62, 0.2, "Brass", seg=14)
        so.cyl((x_, y_, 11.8), 0.42, 21.6, "Lead", seg=14)
        for zz in (6.0, 15.0):
            so.cyl((x_, y_, zz), 0.5, 0.25, "Brass", seg=14)
        so.cyl((x_, y_, 22.0), 0.42, 0.8, "Brass", seg=14, r2=0.8)
        so.box((x_, y_, 22.6), (1.2, 1.2, 0.4), "Lead")
    ra = Mesh("Space_Rails")
    bal = [((-W + IN + 0.2, 5.0), (DECK_X1, 5.0)), ((DECK_X1, 5.0), (DECK_X1, 17.8))]
    for (ax_, ay_), (bx_, by_) in bal:
        L = math.hypot(bx_ - ax_, by_ - ay_)
        rz = math.degrees(math.atan2(by_ - ay_, bx_ - ax_))
        c_ = ((ax_ + bx_) / 2, (ay_ + by_) / 2)
        ra.box((c_[0], c_[1], 25.2), (L + 0.4, 0.5, 0.3), "WalnutDark", rz=rz)
        ra.box((c_[0], c_[1], 28.25), (L + 0.4, 0.42, 0.22), "Brass", rz=rz, bevel=0.05)
        ra.box((c_[0], c_[1], 27.85), (L + 0.2, 0.14, 0.1), "Brass", rz=rz)
        n = int(L / 0.9)
        for k in range(n + 1):
            p = Vector((ax_, ay_, 0)).lerp(Vector((bx_, by_, 0)), k / n)
            post = k % 6 == 0
            ra.cyl((p.x, p.y, 26.6), 0.16 if post else 0.07, 2.5, "Lead" if not post else "WalnutDark", seg=8 if post else 6)
            if post:
                ra.sphere((p.x, p.y, 28.5), 0.2, "Gold", seg=8)
            else:
                ra.sphere((p.x, p.y, 26.6), 0.12, "Brass", seg=6)

    # --- the stairs: stone flights with brass nosings, a walnut dado on their open faces, brass
    #     handrails; the landing in the corner
    st = Mesh("Space_Stairs")
    for k in range(1, 12):  # the bottom flight, rising north along the east wall
        ya_, yb_ = -1.0 + (k - 1) * T1, -1.0 + k * T1
        top = step_top(k, 0.0)
        st.box((41.0, (ya_ + yb_) / 2, (top - 0.12) / 2), (12.0, yb_ - ya_, top - 0.12), "Slate")
        st.box((41.0, (ya_ + yb_) / 2 - 0.05, top - 0.06), (12.0, yb_ - ya_ + 0.1, 0.12), "SlateLight")
        st.box((41.0, ya_ - 0.12, top - 0.04), (12.0, 0.1, 0.1), "Brass")
        sp_stop((41.0, (ya_ + yb_) / 2, top / 2), (12.0, yb_ - ya_, top))
    for k in range(1, 12):  # the top flight, rising west along the north wall
        xa_, xb_ = 34.5 - (k - 1) * T2 + (0.5 if k == 1 else 0.0), 34.5 - k * T2
        top = step_top(k, 12.5)
        st.box(((xa_ + xb_) / 2, 23.5, (top - 0.12) / 2), (xa_ - xb_, 12.0, top - 0.12), "Slate")
        st.box(((xa_ + xb_) / 2 + 0.05, 23.5, top - 0.06), (xa_ - xb_ + 0.1, 12.0, 0.12), "SlateLight")
        st.box((xa_ + 0.12, 23.5, top - 0.04), (0.1, 12.0, 0.1), "Brass")
        sp_stop(((xa_ + xb_) / 2, 23.5, top / 2), (xa_ - xb_, 12.0, top))
    st.box((41.0, 23.25, 12.38 / 2), (12.0, 12.5, 12.38), "Slate")  # the landing
    st.box((41.0, 23.2, 12.44), (12.0, 12.6, 0.12), "SlateLight")
    sp_stop((41.0, 23.25, 6.25), (12.0, 12.5, 12.5))
    # a walnut dado and brass rail on the flights' open faces
    st.box((21.25, 17.42, 0.3), (27.5, 0.2, 0.6), "WalnutDark")
    st.box((21.25, 17.44, 2.5), (27.5, 0.16, 3.8), "WalnutDark")
    for k in range(9):
        st.box((8.6 + k * 3.05, 17.38, 2.5), (2.65, 0.12, 3.1), "Walnut")
    st.box((21.25, 17.35, 4.6), (27.5, 0.3, 0.4), "Brass")
    y5 = -1.0 + 4 * T1
    st.box((34.92, (y5 + 17.0) / 2, 0.3), (0.2, 17.0 - y5, 0.6), "WalnutDark")
    st.box((34.94, (y5 + 17.0) / 2, 2.5), (0.16, 17.0 - y5, 3.8), "WalnutDark")
    for k in range(4):
        st.box((34.88, y5 + 0.3 + k * 2.85 + 1.28, 2.5), (0.12, 2.55, 3.1), "Walnut")
    st.box((34.85, (y5 + 17.0) / 2, 4.6), (0.3, 17.0 - y5, 0.4), "Brass")
    # the handrails on the open sides, up to the deck's balustrade
    rail_pts = [Vector((35.3, -1.0 + (k - 0.5) * T1, step_top(k, 0.0) + 3.1)) for k in range(1, 12)]
    rail_pts.append(Vector((35.3, 17.8, 12.5 + 3.1)))
    rail_pts += [Vector((34.5 - (k - 0.5) * T2, 17.8, step_top(k, 12.5) + 3.1)) for k in range(1, 12)]
    rail_pts.append(Vector((DECK_X1, 17.8, 28.25)))
    for a_, b_ in zip(rail_pts, rail_pts[1:]):
        ra.rod(a_, b_, 0.13, "Brass", seg=8)
    for i, p in enumerate(rail_pts[:-1]):
        ra.rod(p - Vector((0, 0, 3.0)), p, 0.07 if i % 3 else 0.14, "Lead" if i % 3 else "WalnutDark", seg=6)
    ra.sphere(tuple(rail_pts[0] + Vector((0, 0, 0.1))), 0.25, "Gold", seg=8)

    # --- the exhibits
    ex = Mesh("Space_Exhibits")
    # the rocket on its launch gantry (south-east)
    RX, RY = 26.0, -17.0
    rocket(so, ex, RX, RY)
    gantry(so, 34.2, RY, RX)
    lectern_sign(ex, RX - 7.4, RY, 90, "RocketCard", ["THE BONE-1 ROCKET", "HAS NEVER LEFT THE FLOOR"])
    # the orrery over the zodiac
    gw = Mesh("Space_LampGlow")
    orb = Mesh("Space_Orrery")
    orrery(orb, gw, OX, OY, 35.0)
    lectern_sign(ex, OX, OY - 9.6, 180, "OrreryCard", ["THE GRAND ORRERY", "THE PLANETS, IN ORDER (USUALLY)"])
    # the lunar lander and the astronaut skeleton on the moon's dust
    lander(so, ex, -36.0, -18.0, 0.32, -30.0)
    lectern_sign(ex, -36.0, -8.6, 0, "LanderCard", ["LUNAR LANDER", "THE REAL ONE IS STILL UP THERE"])
    astronaut(so, ex, gl, -27.5, -5.5, 0.32, -90.0)
    lectern_sign(ex, -20.5, -3.0, -90, "AstroCard", ["THE ASTRONAUT", "STILL WAITING FOR A LIFT HOME"])
    # the return capsule, scorched, roped off under the deck
    ro = Mesh("Space_Ropes")
    KX, KY = -32.0, 18.5
    so.cyl((KX, KY, 0.4), 4.2, 0.8, "Slate", seg=8)
    so.cyl((KX, KY, 0.83), 3.95, 0.06, "Brass", seg=8)
    so.cyl((KX, KY, 1.15), 3.0, 0.6, "WalnutDark", seg=28, r2=3.1)  # the heat shield, charred
    lathe(so, (KX, KY, 1.45), [(3.0, 0.0), (2.85, 0.35), (1.35, 5.0), (1.15, 5.25), (1.15, 6.2), (0.95, 6.5), (0, 6.55)], "Lead",
          seg=28)
    for k in range(10):  # scorch streaks down the cone
        a = 2 * math.pi * k / 10 + 0.2
        p0 = Vector((KX + math.cos(a) * 1.45, KY + math.sin(a) * 1.45, 6.2))
        p1 = Vector((KX + math.cos(a) * 2.9, KY + math.sin(a) * 2.9, 1.9))
        ex.rod(p0 + (p1 - p0) * 0.1 + Vector((math.cos(a), math.sin(a), 0)) * 0.08,
               p1 + Vector((math.cos(a), math.sin(a), 0.1)) * 0.08, 0.12 + 0.08 * _rnd(k, 90), "Black", seg=4)
    hn = Vector((0, -1, 0.3)).normalized()
    hM = facing((KX, KY - 2.2, 3.6), hn)
    obox(ex, hM, (0, 0, 0.03), (1.4, 1.6, 0.12), "SheetShade", bevel=0.05)  # the hatch
    obox(ex, hM, (0, 0.2, 0.1), (0.6, 0.5, 0.06), "Black")
    ex.blade(circle(0.32, 14), 0.06, "Black", facing((KX + 1.6, KY - 1.5, 4.0), (0.7, -0.7, 0.32)))
    so.cyl((KX, KY, 8.2), 0.7, 0.3, "CardRed", seg=14)  # the parachute canister
    ro_c = [(KX - 5.2, KY - 4.6), (KX + 5.2, KY - 4.6), (KX + 5.2, KY + 4.6), (KX - 5.2, KY + 4.6)]
    for c_ in ro_c[:2] + ro_c[2:]:
        ro.cyl((c_[0], c_[1], 0.08), 0.5, 0.16, "Brass", seg=14)
        ro.cyl((c_[0], c_[1], 1.6), 0.09, 3.0, "Brass", seg=8)
        ro.sphere((c_[0], c_[1], 3.2), 0.2, "Gold", seg=10)
    for a_, b_ in zip(ro_c, ro_c[1:] + ro_c[:1]):
        rope(ro, (a_[0], a_[1], 2.9), (b_[0], b_[1], 2.9))
    lectern_sign(ex, KX, KY - 6.6, 180, "CapsuleCard", ["RETURN CAPSULE", "CAME BACK WITH ONE EXTRA PASSENGER"])
    # the alien skeleton in its specimen jar
    AX, AY = -12.0, 21.0
    so.cyl((AX, AY, 0.6), 2.5, 1.2, "Walnut", seg=24)
    so.cyl((AX, AY, 1.27), 2.35, 0.14, "Brass", seg=24)
    gl.cyl((AX, AY, 5.25), 2.15, 7.8, "Glass", seg=28)
    so.cyl((AX, AY, 9.3), 2.35, 0.5, "Brass", seg=24)
    so.cyl((AX, AY, 9.75), 1.6, 0.4, "Brass", seg=20, r2=0.9)
    for k in range(10):
        a = 2 * math.pi * k / 10
        so.sphere((AX + math.cos(a) * 2.3, AY + math.sin(a) * 2.3, 9.3), 0.08, "GoldDark", seg=6)
    so.rod((AX + 0.5, AY, 9.9), (AX + 1.2, AY + 0.4, 11.0), 0.12, "Lead", seg=6)  # pipes out of the lid
    so.rod((AX + 1.2, AY + 0.4, 11.0), (AX + 1.2, AY + 6.0, 11.0), 0.12, "Lead", seg=6)
    so.rod((AX - 0.5, AY, 9.9), (AX - 1.0, AY + 0.6, 12.4), 0.1, "Lead", seg=6)
    so.rod((AX - 1.0, AY + 0.6, 12.4), (AX - 1.0, AY + 7.8, 12.4), 0.1, "Lead", seg=6)
    wa = Mesh("Space_Water")
    wa.cyl((AX, AY, 8.6), 2.05, 0.06, "BathWater", seg=28)
    alien(ex, AX, AY, 1.9)
    for k in range(9):  # bubbles
        ex.sphere((AX + 1.4 * (_rnd(k, 91) - 0.5), AY - 0.6 + 1.2 * _rnd(k, 92), 2.0 + 6.2 * _rnd(k, 93)), 0.06 + 0.06 * _rnd(k, 94),
                  "Moon", seg=6)
    lectern_sign(ex, AX, AY - 5.2, 180, "AlienCard", ["ALIEN SKELETON", "IT IS ONLY SLEEPING"])
    # meteorites in a wall case on the north wall under the deck
    back = wall_case(so, ex, gl, north, 1.5, 7.0, 5.2, 2.4, base=2.6)
    for k, (x_, y_, r_, col) in enumerate(((-2.2, 4.4, 0.75, "FossilDark"), (0.1, 4.3, 0.95, "Lead"), (2.3, 4.5, 0.6, "Terracotta"),
                                          (-1.4, 6.3, 0.55, "Slate"), (1.4, 6.4, 0.7, "FossilDark"))):
        p = back @ Vector((x_, y_ - 0.5, 0.75))
        lump(ex, tuple(p), r_, k * 4.1 + 2.0, col)
        ex.cyl(tuple(back @ Vector((x_, y_ - 0.5 - r_ * 0.7, 0.75))), 0.45, 0.12, "Brass", seg=10)
    lectern_sign(ex, 1.5, 21.2, 180, "MeteorCard", ["METEORITES", "ONE OF THEM IS STILL WARM"])
    # benches
    museum_bench(so, 14.5, -15.0, rz=90)
    museum_bench(so, -22.0, 10.5)

    # --- the deck's exhibits: the great refractor, the astronomer's desk, a celestial globe
    telescope(so, ex, -22.0, 21.5, 25.0)
    lectern_sign(ex, -22.0, 12.5, 180, "ScopeCard", ["THE GREAT REFRACTOR", "SOMETHING UP THERE LOOKED BACK"], z0=25.0)
    LAMPGLOW["mesh"] = gw
    DX, DY = -40.5, 24.5
    so.box((DX, DY, 25.0 + 3.0), (5.4, 2.8, 0.25), "Walnut", bevel=0.06)
    for sx in (-1, 1):
        for sy in (-1, 1):
            so.box((DX + sx * 2.4, DY + sy * 1.1, 25.0 + 1.45), (0.3, 0.3, 2.9), "WalnutDark")
    so.box((DX, DY + 0.9, 25.0 + 1.9), (4.6, 0.9, 1.4), "WalnutDark", bevel=0.04)  # its drawers
    ex.blade([(-1.6, -0.9), (1.6, -0.9), (1.6, 0.9), (-1.6, 0.9)], 0.08, "Paper",
             Matrix.Translation((DX + 0.6, DY - 0.3, 28.2)) @ Matrix.Rotation(math.radians(8), 4, "Z"))
    ex.box((DX + 0.6, DY - 0.3, 28.2), (0.06, 1.8, 0.12), "WalnutDark", rz=8)
    for k in range(9):  # stars marked on the atlas
        ex.sphere((DX + 0.6 - 1.3 + 2.6 * _rnd(k, 95), DY - 0.3 - 0.7 + 1.4 * _rnd(k, 96), 28.25), 0.05, "Ink", seg=4)
    bankers_lamp(so, DX - 2.0, DY + 0.6, 28.12, rz=0)
    so.box((DX + 0.3, DY - 2.3, 25.0 + 1.3), (1.8, 1.8, 0.25), "Walnut", bevel=0.05)  # the chair
    so.box((DX + 0.3, DY - 3.1, 25.0 + 2.6), (1.8, 0.2, 2.4), "WalnutDark", bevel=0.05)
    for sx in (-1, 1):
        for sy in (-1, 1):
            so.box((DX + 0.3 + sx * 0.75, DY - 2.3 + sy * 0.75, 25.0 + 0.6), (0.18, 0.18, 1.2), "WalnutDark")
    LAMPGLOW.clear()
    GX, GY = -5.5, 24.0  # the celestial globe
    for k in range(3):
        a = 2 * math.pi * k / 3 + 0.3
        so.rod((GX + math.cos(a) * 1.3, GY + math.sin(a) * 1.3, 25.0), (GX, GY, 27.3), 0.12, "WalnutDark", seg=6)
    so.cyl((GX, GY, 27.4), 0.3, 0.3, "Brass", seg=10)
    so.sphere((GX, GY, 29.0), 1.35, "Ink", seg=18)
    so.torus((GX, GY, 29.0), 1.5, 0.07, "Brass", axis="X", seg=32, ring=4)
    so.torus((GX, GY, 29.0), 1.5, 0.06, "Brass", axis="Z", seg=32, ring=4)
    for k in range(16):
        a, b = 2 * math.pi * _rnd(k, 97), math.pi * (_rnd(k, 98) - 0.5) * 0.9
        n = Vector((math.cos(b) * math.cos(a), math.cos(b) * math.sin(a), math.sin(b)))
        star4(ex, facing(tuple(Vector((GX, GY, 29.0)) + n * 1.36), n), 0.12 + 0.08 * _rnd(k, 99), "Gold", th=0.02)
    lectern_sign(ex, GX + 3.4, GY - 3.6, 135, "GlobeCard", ["CELESTIAL GLOBE", "THE SKY, FROM THE OUTSIDE"], z0=25.0)

    # --- paintings and charts on the walls
    # Earthrise: a painted backdrop on the south wall behind the moon's dust
    eM = facing(tuple(wall_point(south, -27.0, 16.0, 0.45)), wall_normal(south))
    pM = chart_frame(wd, ex, eM, 30.0, 18.0)
    for k in range(60):
        star4(ex, pM @ Matrix.Translation((-14.5 + 29 * _rnd(k, 100), -3 + 11.8 * _rnd(k, 101), 0.0)), 0.08 + 0.16 * _rnd(k, 102),
              ("Ivory", "Moon", "Gold")[k % 3], th=0.02)
    ec = Vector((6.5, 3.5, 0.02))
    ex.blade(circle(4.2, 36), 0.03, "CardBlue", pM @ Matrix.Translation(ec))
    for (x_, y_, r_) in ((-1.4, 1.2, 1.3), (-0.4, 2.2, 0.9), (1.2, -0.8, 1.4), (0.6, -2.1, 0.8), (-1.8, -1.6, 0.7)):
        ex.blade([(math.cos(t) * r_ * (1 + 0.25 * math.sin(3 * t + x_)), math.sin(t) * r_ * 0.8) for t in
                  [2 * math.pi * j / 12 for j in range(12)]], 0.03, "Leaf" if r_ > 1 else "LeafDark",
                 pM @ Matrix.Translation(ec + Vector((x_, y_, 0.03))))
    for k in range(5):  # the clouds' swirls
        a0 = 0.6 * k
        pts = [(ec.x + math.cos(a0 + t) * (1.3 + 0.55 * k), ec.y + math.sin(a0 + t) * (1.3 + 0.55 * k)) for t in
               [j * 0.22 for j in range(7)]]
        for p, q in zip(pts, pts[1:]):
            ex.rod(pM @ Vector((p[0], p[1], 0.07)), pM @ Vector((q[0], q[1], 0.07)), 0.09, "Ivory", seg=4)
    # the earth's night side: a dark crescent over its left
    shade = [(ec.x + math.cos(t) * 4.25, ec.y + math.sin(t) * 4.25) for t in [math.pi * (0.5 + j / 16) for j in range(17)]]
    shade += [(ec.x - 1.3 + math.cos(t) * 2.6, ec.y + math.sin(t) * 4.25) for t in [math.pi * (1.5 - j / 16) for j in range(17)]]
    ex.blade(shade, 0.03, "Ink", pM @ Matrix.Translation((0, 0, 0.09)))
    hor = [(-15.0, -9.0)] + [(-15.0 + 30 * j / 24, -4.6 + 0.9 * math.sin(j * 0.9) + 0.6 * math.sin(j * 2.3)) for j in range(25)] \
        + [(15.0, -9.0)]
    ex.blade(hor, 0.04, "Cream", pM @ Matrix.Translation((0, 0, 0.03)))
    for (x_, y_, r_) in ((-9.0, -7.0, 1.2), (-2.0, -6.2, 0.8), (6.0, -7.4, 1.5), (11.0, -6.0, 0.6)):
        ex.blade([(math.cos(t) * r_, math.sin(t) * r_ * 0.35) for t in [2 * math.pi * j / 14 for j in range(14)]], 0.03, "Fossil",
                 pM @ Matrix.Translation((x_, y_, 0.07)))
    plaque(wd, ex, eM, -10.4, "EarthPlaque", "EARTHRISE, FROM THE MOON")
    # the map of the moon on the west wall
    mM = facing(tuple(wall_point(west, -17.0, 14.0, 0.45)), wall_normal(west))
    pM = chart_frame(wd, ex, mM, 9.0, 9.0)
    ex.blade(circle(3.9, 40), 0.03, "Sheet", pM)
    for (x_, y_, r_) in ((-1.2, 1.4, 1.5), (0.9, 0.6, 1.2), (-0.4, -1.3, 1.0), (1.6, -1.6, 0.7), (-2.1, -0.4, 0.8)):
        ex.blade([(math.cos(t) * r_ * (1 + 0.2 * math.sin(4 * t + x_)), math.sin(t) * r_) for t in
                  [2 * math.pi * j / 14 for j in range(14)]], 0.03, "Stone", pM @ Matrix.Translation((x_, y_, 0.03)))
    for k in range(14):
        a, d = 2 * math.pi * _rnd(k, 103), 3.4 * math.sqrt(_rnd(k, 104))
        r_ = 0.12 + 0.3 * _rnd(k, 105)
        pts = [(math.cos(t) * r_, math.sin(t) * r_) for t in [2 * math.pi * j / 10 for j in range(10)]]
        ex.blade(pts, 0.03, "FossilDark", pM @ Matrix.Translation((math.cos(a) * d, math.sin(a) * d, 0.05)))
    plaque(wd, ex, mM, -5.6, "MoonPlaque", "A MAP OF THE MOON", w=5.4)
    # the solar system, planets in a row, on the east wall
    sM = facing(tuple(wall_point(east, -15.75, 14.0, 0.45)), wall_normal(east))
    pM = chart_frame(wd, ex, sM, 14.0, 5.6)
    ex.blade([(math.cos(t) * 3.6 - 9.6, math.sin(t) * 3.6) for t in [math.pi * (-0.17 + 0.34 * j / 12) for j in range(13)]], 0.03,
             "Gold", pM)
    xs_ = -5.3
    for r_, col in ((0.18, "Stone"), (0.3, "Ochre"), (0.32, "CardBlue"), (0.24, "Terracotta"), (1.0, "Coir"), (0.8, "CardYellow"),
                    (0.5, "Teal"), (0.48, "CardBlue")):
        xs_ += r_ + 0.35
        ex.blade(circle(r_, 16), 0.03, col, pM @ Matrix.Translation((xs_, 0, 0.03)))
        if col == "CardYellow":
            obox(ex, pM, (xs_, 0, 0.06), (2.4, 0.12, 0.03), "Cream")
        xs_ += r_
    ex.rod(pM @ Vector((-6.0, -2.1, 0.03)), pM @ Vector((6.5, -2.1, 0.03)), 0.03, "Brass", seg=4)
    plaque(wd, ex, sM, -3.9, "PlanetsPlaque", "OUR SOLAR SYSTEM (NOT TO SCALE)", w=7.2)
    # a map of the heavens over the astronomer's desk on the deck
    hM = facing(tuple(wall_point(north, -22.0, 31.0, 0.45)), wall_normal(north))
    pM = chart_frame(wd, ex, hM, 13.0, 5.2, back="CardBlue")
    for k in range(40):
        ex.blade(circle(0.05 + 0.07 * _rnd(k, 106), 6), 0.02, "Paper",
                 pM @ Matrix.Translation((-6.2 + 12.4 * _rnd(k, 107), -2.4 + 4.8 * _rnd(k, 108), 0.02)))
    for y_ in (-1.3, 0.0, 1.3):
        ex.rod(pM @ Vector((-6.3, y_, 0.02)), pM @ Vector((6.3, y_, 0.02)), 0.015, "Paper", seg=3)
    for x_ in (-4.2, -2.1, 0.0, 2.1, 4.2):
        ex.rod(pM @ Vector((x_, -2.5, 0.02)), pM @ Vector((x_, 2.5, 0.02)), 0.015, "Paper", seg=3)
    plaque(wd, ex, hM, -3.6, "HeavensPlaque", "THE MAP OF THE HEAVENS", w=6.4)
    # a star chart on the north wall under the deck, at the west end
    cM = facing(tuple(wall_point(north, -42.0, 12.5, 0.45)), wall_normal(north))
    pM = chart_frame(wd, ex, cM, 6.8, 9.0)
    ex.blade(circle(3.1, 36), 0.02, "MirrorDark", pM)
    pM2 = pM @ Matrix.Translation((0, 0, 0.03))
    ex.torus(tuple(pM2 @ Vector((0, 0, 0))), 3.1, 0.05, "Gold", axis="Y", seg=36, ring=4)
    prev = None
    for k in range(7):
        p = (-2.2 + 0.8 * k, 1.3 * math.sin(k * 1.2))
        star4(ex, pM2 @ Matrix.Translation((p[0], p[1], 0.0)), 0.28, "Gold", th=0.02, points=5)
        if prev:
            ex.rod(pM2 @ Vector((prev[0], prev[1], 0.0)), pM2 @ Vector((p[0], p[1], 0.0)), 0.025, "Moon", seg=3)
        prev = p
    plaque(wd, ex, cM, -5.6, "StarPlaque", "THE NORTHERN SKY", w=5.4)
    # a blueprint of the rocket on the top flight's south face
    bM = facing((21.0, 17.3, 9.0), (0, -1, 0))
    pM = chart_frame(wd, ex, bM, 12.0, 5.0, back="CardBlue")
    for k in range(4):  # the rocket drawn lying down in white lines
        x0, x1 = -5.0 + k * 2.6, -5.0 + (k + 1) * 2.6
        r_ = (1.1, 0.9, 0.7, 0.5)[k]
        for y_ in (-r_, r_):
            ex.rod(pM @ Vector((x0, y_, 0.02)), pM @ Vector((x1, y_, 0.02)), 0.03, "Paper", seg=3)
        ex.rod(pM @ Vector((x0, -r_, 0.02)), pM @ Vector((x0, r_, 0.02)), 0.03, "Paper", seg=3)
    ex.rod(pM @ Vector((5.4, -0.5, 0.02)), pM @ Vector((5.9, 0, 0.02)), 0.03, "Paper", seg=3)
    ex.rod(pM @ Vector((5.4, 0.5, 0.02)), pM @ Vector((5.9, 0, 0.02)), 0.03, "Paper", seg=3)
    for s in (-1, 1):
        ex.rod(pM @ Vector((-5.0, s * 1.1, 0.02)), pM @ Vector((-5.6, s * 1.9, 0.02)), 0.03, "Paper", seg=3)
    plaque(wd, ex, bM, -3.4, "BlueprintPlaque", "HOW TO BUILD A ROCKET", w=6.0)

    # --- lamps: the museum's brass wall lamps, their shades glowing (Space_LampGlow)
    LAMPGLOW["mesh"] = gw
    dc = Mesh("Space_Lamps")
    def lamp(wall, u, z):
        axis, face, inward = wall[0], wall[1], wall[2]
        if axis == "x":
            y_ = face + inward * 0.45
            wall_lamp(dc, u, y_, z, inward)
            SPACE_LIGHTS.append(("Glow", (u, y_ + inward * 1.2, z + 1.75)))
        else:
            x_ = face + inward * 0.45
            wall_lamp_x(dc, x_, u, z, inward)
            SPACE_LIGHTS.append(("Glow", (x_ + inward * 1.2, u, z + 1.75)))
    for u in (-8.0, 20.0, 37.0):
        lamp(south, u, 13.8)
    for u in (-35.5, -22.0, -9.0):
        lamp(north, u, 13.8)
    for u in (-24.5, -10.0, 17.5):
        lamp(west, u, 13.8)
    for u in (-26.0, -5.0):
        lamp(east, u, 13.8)
    for u in (-36.0, -8.0):
        lamp(north, u, 30.3)
    lamp(west, 25.0, 30.3)
    LAMPGLOW.clear()
    SPACE_LIGHTS.append(("Sun", (OX, OY, 35.0)))
    SPACE_LIGHTS.append(("Desk", (DX - 2.0, DY + 0.6, 29.7)))
    SPACE_LIGHTS.append(("Jar", (AX, AY, 9.0)))

    objs = [m_.finish(coll, mat) for m_ in (wd, fr, rf, gl, fl, lu, dk, so, ra, st, ex, gw, orb, ro, wa, dc)]
    anchor = Mesh("Space_Anchor")
    anchor.box((0, 0, 0), (0.2, 0.2, 0.2), "Ink")
    objs.append(anchor.finish(coll, mat))
    return objs


# ------------------------------------------------------------------ the Dino Hall
# THE DINO HALL (2026-11-24, the user: "skeletons still detailed but simpler than the other rooms
# and less cluttered, maybe trex and a few others but still visually beautiful"): a Victorian
# hall of warm stone. A round-arched arcade on dark granite columns carries the balcony along the
# north, west and east walls; tall arched windows high on the south wall; a stone barrel vault
# with a glazed strip of moonlight along its crown. On one low plinth in the middle a T. rex
# strides at a Triceratops; two Pteranodons hang from the vault; an ichthyosaur fossil slab under
# the balcony, three ammonites above it. The bones are fossil tan, never ivory, so a player's
# skeleton never hides among them.
# Plan: room box (210, 40, 240, 140) -> x -60..60, y -35..35 (y north), ceiling 50.
# Doors (24 high): west to Egypt y -2.5..9.5; east to Space y -5..7; south to the Long Gallery
# x -8..12. High openings onto the balcony (from 25): west y 10.5..22.5 (the pyramid), east
# y 8..20 (the Space deck).
# THE BALCONY (top 25, 24 under it at the walls): north y 23..34.5 full width; west x -59.5..-47
# and east x 47..59.5, y -5..23. The arcade stands on its open edges (y 23, x -47 / 47).
# THE STAIRS, in the south corners: the bottom flight x -29 -> -47 (0 -> 12.5, rising west),
# y -34.5..-22.5; the landing x -59.5..-47, y -34.5..-22 (12.5); the top flight x -59.5..-47.5,
# y -22 -> -5 (12.5 -> 25, rising north). The east stairs mirror them. Eleven steps a flight,
# each tread at the greybox ramp's height mid-step. The game hides the greybox balconies,
# landings, rails and steps here (Modelled.DinoHall.hides); they still collide.
DINO = {
    "box": (210, 40, 240, 140), "ceiling": 50,
    "candles": [(-40, 20, 14), (40, 20, 14), (0, -20, 14), (-30, 29, 30), (30, 29, 30)],
}

DN_SPRING, DN_CROWN, DN_SLOT = 37.0, 48.0, 4.0  # walls to 37, 48 at the slot's edge, slot half width
DINO_STOPS = []
DINO_LIGHTS = []


def dn_vault_z(ay, D=35.0, IN=0.5):
    t = (D - IN - ay) / (D - IN - DN_SLOT)
    return DN_SPRING + (DN_CROWN - DN_SPRING) * math.sin(max(0.0, min(1.0, t)) * math.pi / 2)


def dn_stop(c, s, tilt=None):
    st = {"at": [round(v, 3) for v in c], "size": [round(v, 3) for v in s]}
    if tilt is not None:
        st["tilt"] = round(tilt, 3)
    DINO_STOPS.append(st)


def cr_path(pts, n):
    """n points evenly spaced along a Catmull-Rom curve through pts."""
    P = [Vector(p) for p in pts]
    P = [P[0] + (P[0] - P[1])] + P + [P[-1] + (P[-1] - P[-2])]
    dense = []
    for i in range(1, len(P) - 2):
        p0, p1, p2, p3 = P[i - 1], P[i], P[i + 1], P[i + 2]
        for k in range(16):
            t = k / 16
            t2, t3 = t * t, t * t * t
            dense.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2
                                + (-p0 + 3 * p1 - 3 * p2 + p3) * t3))
    dense.append(P[-2])
    L = [0.0]
    for a, b in zip(dense, dense[1:]):
        L.append(L[-1] + (b - a).length)
    out, j = [], 0
    for k in range(n):
        s = L[-1] * k / (n - 1)
        while j < len(L) - 2 and L[j + 1] < s:
            j += 1
        f = (s - L[j]) / max(1e-6, L[j + 1] - L[j])
        out.append(dense[j].lerp(dense[j + 1], f))
    return out


def frame_at(path, i):
    """Along a spine: (forward, up, side) at point i; side points to the animal's left."""
    d = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
    u = (Vector((0, 0, 1)) - d * d.z).normalized()
    return d, u, u.cross(d).normalized() * -1


def long_bone(m, a, b, r1, r2, colour="Fossil", knobs=1.25):
    """A limb bone: a tapering shaft with rounded ends."""
    a, b = Vector(a), Vector(b)
    m.rod(a, b, r1, colour, seg=8, r2=r2)
    m.sphere(tuple(a), r1 * knobs, colour, seg=8)
    m.sphere(tuple(b), r2 * knobs, colour, seg=8)


def digit(m, base, d, lengths, r, claw=0.0, colour="Fossil"):
    """A toe or finger: phalanges along d (bending down a little), a claw or a blunt hoof."""
    p, d = Vector(base), Vector(d).normalized()
    for k, L in enumerate(lengths):
        q = p + d * L
        m.rod(p, q, r * (1 - 0.12 * k), colour, seg=6, r2=r * (0.9 - 0.12 * k))
        m.sphere(tuple(q), r * (1.05 - 0.12 * k), colour, seg=6)
        p = q
        d = (d + Vector((0, 0, -0.18))).normalized()
    if claw > 0:
        m.rod(p, p + (d + Vector((0, 0, -0.35))).normalized() * claw, r * 0.7, "FossilDark", seg=5, r2=0.01)


def spine_column(m, path, rad, spine_h, chevron, transverse, colour="Fossil"):
    """Vertebrae along path (tail tip first): centra, neural spines, chevrons under the tail,
    transverse processes. rad/spine_h/chevron/transverse are functions of t (0 tail .. 1 head)."""
    n = len(path)
    gap = (path[-1] - path[0]).length / n
    for i, p in enumerate(path):
        t = i / (n - 1)
        d, u, side = frame_at(path, i)
        sp = (path[min(i + 1, n - 1)] - path[max(i - 1, 0)]).length / 2 or gap
        r = rad(t)
        m.rod(p - d * sp * 0.4, p + d * sp * 0.4, r, colour, seg=8, r2=r * 0.92)
        h = spine_h(t)
        if h > 0.05:  # a flat bony plate, leaning back, so a row of them reads as a ridge, not a comb
            B = Matrix((d, u, d.cross(u))).transposed().to_4x4()
            M = Matrix.Translation(p) @ B @ Matrix.Rotation(math.radians(-18), 4, "Z")
            obox(m, M, (0, r + h / 2 - 0.1, 0), (sp * 0.62, h, max(0.1, r * 0.3)), colour, bevel=0.04)
        c = chevron(t)
        if c > 0.05:
            m.rod(p - u * r * 0.6, p - u * (r + c) - d * c * 0.35, max(0.05, r * 0.25), colour, seg=5, r2=0.04)
        w = transverse(t)
        if w > 0.05:
            m.rod(p - side * (r + w), p + side * (r + w), max(0.06, r * 0.22), colour, seg=5)


def rib_cage(m, path, i0, i1, span, drop, colour="Fossil"):
    """Ribs hanging from the vertebrae i0..i1; span/drop are functions of f (0 at i0 .. 1 at i1).
    Returns the ribs' lower tips (for belly ribs)."""
    tips = []
    for i in range(i0, i1 + 1):
        f = (i - i0) / max(1, i1 - i0)
        p = path[i]
        d, u, side = frame_at(path, i)
        for s in (-1, 1):
            rp = []
            for j in range(7):
                a = j / 6 * math.pi * 0.82
                rp.append(p + side * s * (0.45 + span(f) * math.sin(a)) - u * (0.1 + drop(f) * (1 - math.cos(a)) / 1.55)
                          - d * 0.25 * j / 6)
            sweep(m, rp, [0.15, 0.15, 0.14, 0.13, 0.11, 0.09, 0.06], colour, seg=6)
            tips.append((s, rp[-1]))
    return tips


def place(P, pts):
    return [tuple(P @ Vector(p)) for p in pts]


def trex(m, arm, P):
    """The T. rex, striding: local +x forward, z 0 on the plinth, hips at x 0 (10.7 up).
    P places it in the room."""
    L = lambda x, y, z: P @ Vector((x, y, z))
    path = cr_path(place(P, [(-20.5, 2.4, 7.4), (-17.0, 1.8, 7.6), (-13.5, 1.1, 8.3), (-10.0, 0.5, 9.1),
                             (-6.5, 0.1, 9.9), (-3.0, 0.0, 10.4), (0.0, 0.0, 10.7), (3.0, 0.0, 10.6),
                             (5.6, 0.0, 10.2), (7.6, 0.0, 10.6), (9.2, 0.0, 11.4), (10.4, 0.0, 11.6)]), 44)
    TH, TC = 0.665, 0.85  # where the hips and the chest are along the spine

    def sm(a, b, t):
        x = max(0.0, min(1.0, (t - a) / (b - a)))
        return x * x * (3 - 2 * x)

    spine_column(m, path,
                 rad=lambda t: 0.13 + 0.47 * sm(0.0, TH, t) - 0.1 * sm(TC, 1.0, t),
                 spine_h=lambda t: 0.15 + 1.15 * sm(0.0, TH, t) - 0.7 * sm(TC, 1.0, t),
                 chevron=lambda t: (0.25 + 1.0 * sm(0.0, 0.5, t)) if 0.08 < t < 0.62 else 0.0,
                 transverse=lambda t: 0.75 if 0.42 < t < TC else 0.0)
    i0 = int(TH * 43) + 2
    i1 = int(TC * 43)
    tips = rib_cage(m, path, i0, i1, span=lambda f: 1.5 + 0.9 * f, drop=lambda f: 3.4 + 1.3 * f)
    # the belly ribs (gastralia): a row of thin chevrons under the belly
    for k in range(8):
        x = 0.9 + k * 0.6
        a_, b_, c_ = L(x, -1.5, 6.5 - 0.05 * k), L(x + 0.25, 0, 6.0 - 0.05 * k), L(x, 1.5, 6.5 - 0.05 * k)
        m.rod(a_, b_, 0.07, "Fossil", seg=4)
        m.rod(b_, c_, 0.07, "Fossil", seg=4)
    # the skull: deep and narrow, the holes in its side dark, the jaws open
    hw = [0.85, 0.95, 0.85, 0.7, 0.55, 0.36]
    sk = [(10.6, 0, 11.6), (11.6, 0, 11.55), (12.8, 0, 11.2), (14.0, 0, 10.75), (15.0, 0, 10.35), (15.7, 0, 10.05)]
    SQ = 1.25
    sweep(m, place(P, sk), hw, "Fossil", seg=14, squash=SQ)

    def skull_at(x):
        for (xa, _, za), (xb, _, zb), ra, rb in zip(sk, sk[1:], hw, hw[1:]):
            if xa <= x <= xb:
                f = (x - xa) / (xb - xa)
                return za + (zb - za) * f, ra + (rb - ra) * f
        return sk[-1][2], hw[-1]

    for s in (-1, 1):
        for x, dz, rw, rh, col in ((11.45, 0.42, 0.34, 0.34, "Black"), (12.95, -0.05, 0.75, 0.42, "FossilDark"),
                                   (10.95, -0.25, 0.32, 0.5, "FossilDark"), (14.5, 0.1, 0.22, 0.15, "FossilDark")):
            zc, r = skull_at(x)
            yy = r * math.sqrt(max(0.05, 1 - (dz / (r * SQ)) ** 2)) * 0.97 + 0.03
            M = P @ facing((x, s * yy, zc + dz), (0, s, 0))
            m.blade([(math.cos(a) * rw, math.sin(a) * rh) for a in [2 * math.pi * j / 14 for j in range(14)]], 0.06, col, M)
        m.sphere(tuple(L(11.5, s * 0.55, 12.25)), 0.32, "Fossil", seg=8)  # the brow horn's knob
    # the upper teeth, and the lower jaws hinged open below them
    for k in range(9):
        x = 12.2 + k * 0.38
        zc, r = skull_at(x)
        ln = 0.55 - 0.03 * abs(k - 3)
        for s in (-1, 1):
            b_ = L(x, s * r * 0.55, zc - r * SQ * 0.82)
            m.rod(b_, b_ + (P.to_3x3() @ Vector((0.08, 0, -ln))), 0.09, "Paper", seg=5, r2=0.01)
    for s in (-1, 1):
        jp = [(11.0, s * 0.78, 10.45), (12.4, s * 0.74, 9.95), (13.8, s * 0.6, 9.35), (15.0, s * 0.38, 8.8), (15.45, s * 0.12, 8.6)]
        sweep(m, place(P, jp), [0.4, 0.46, 0.42, 0.34, 0.22], "Fossil", seg=10, squash=1.3)
        for k in range(7):
            x = 12.3 + k * 0.42
            f = (x - 11.0) / 4.45
            z = 10.45 + (8.6 - 10.45) * f + 0.48
            y = s * (0.78 - 0.6 * f)
            b_ = L(x, y, z)
            m.rod(b_, b_ + (P.to_3x3() @ Vector((-0.05, 0, 0.45 - 0.03 * abs(k - 3)))), 0.08, "Paper", seg=5, r2=0.01)
    # the hips: the long iliac blades, the booted pubis, the ischia
    for s in (-1, 1):
        M = P @ Matrix.Translation((0, s * 0.95, 0)) @ Matrix.Rotation(math.pi / 2, 4, "X")
        m.blade([(-3.4, 9.7), (-2.7, 10.8), (-0.8, 11.35), (1.6, 11.25), (3.3, 10.7), (3.6, 10.0), (2.4, 9.35), (0.4, 9.15),
                 (-2.0, 9.25)], 0.22, "Fossil", M)
        long_bone(m, L(0.8, s * 0.55, 9.9), L(2.6, s * 0.32, 5.2), 0.32, 0.25)
        long_bone(m, L(-1.0, s * 0.6, 9.8), L(-3.2, s * 0.28, 7.0), 0.26, 0.15)
    m.box(tuple(L(2.95, 0, 4.95)), (2.4, 1.0, 0.5), "Fossil", rz=math.degrees(math.atan2(P[1][0], P[0][0])), bevel=0.2)
    # the legs, mid-stride: the left forward, the right back
    legs = {1: ((2.5, 1.55, 5.8), (0.5, 1.45, 2.55), (1.7, 1.45, 0.45), (1, 0, -0.15)),
            -1: ((1.0, -1.55, 5.6), (-2.0, -1.45, 3.0), (-3.0, -1.45, 0.5), (1, 0, -0.3))}
    for s, (knee, ankle, ball, toe) in legs.items():
        hip = L(0.2, s * 1.25, 9.7)
        long_bone(m, hip, L(*knee), 0.78, 0.6)
        long_bone(m, L(*knee), L(*ankle), 0.58, 0.42)
        m.rod(L(knee[0] - 0.2, knee[1] + s * 0.35, knee[2] - 0.3), L(ankle[0] + 0.1, ankle[1] + s * 0.3, ankle[2] + 0.2),
              0.15, "Fossil", seg=6, r2=0.11)  # the fibula
        for dy in (-0.3, 0.0, 0.3):
            m.rod(L(ankle[0], ankle[1] + dy, ankle[2]), L(ball[0], ball[1] + dy * 1.4, ball[2]), 0.17, "Fossil", seg=6, r2=0.15)
        td = Vector(toe).normalized()
        for k, ang in enumerate((-24, 0, 24)):
            dv = P.to_3x3() @ (Matrix.Rotation(math.radians(ang), 3, "Z") @ td)
            digit(m, L(ball[0], ball[1] + (k - 1) * 0.42, ball[2]), dv, [0.75, 0.6, 0.45] if k == 1 else [0.6, 0.5, 0.4], 0.17,
                  claw=0.45)
        digit(m, L(ankle[0] - 0.2, ankle[1] - s * 0.2, ankle[2] - 1.2), P.to_3x3() @ Vector((-0.6, -s * 0.3, -0.6)), [0.4], 0.1,
              claw=0.25)
    # the little arms
    for s in (-1, 1):
        long_bone(m, L(3.6, s * 1.35, 11.0), L(6.0, s * 1.65, 8.6), 0.3, 0.2, knobs=1.1)  # the shoulder blade
        long_bone(m, L(6.0, s * 1.7, 8.5), L(6.9, s * 1.9, 7.4), 0.18, 0.16)
        long_bone(m, L(6.9, s * 1.9, 7.4), L(7.8, s * 1.8, 7.7), 0.13, 0.12)
        for dy in (-0.12, 0.12):
            digit(m, L(7.85, s * 1.8 + dy, 7.7), P.to_3x3() @ Vector((0.7, dy, -0.2)), [0.35, 0.3], 0.08, claw=0.25)
    # the steel armature it stands on
    for (x, y, z) in ((0.0, 0.0, 9.9), (5.2, 0.0, 6.0), (-11.0, 0.5, 8.6)):
        arm.rod(L(x, y, 0.1), L(x, y, z), 0.14, "Lead", seg=8)
        arm.cyl(tuple(L(x, y, 0.06)), 0.8, 0.12, "Lead", seg=14)
    arm.rod(L(0, 0, 9.6), L(5.2, 0, 6.2), 0.1, "Lead", seg=6)


def triceratops(m, arm, P):
    """The Triceratops, head down to charge: local +x forward, hips at x 0 (7 up)."""
    L = lambda x, y, z: P @ Vector((x, y, z))
    path = cr_path(place(P, [(-10.0, -1.2, 3.2), (-7.8, -0.9, 4.2), (-5.2, -0.4, 5.4), (-2.6, 0.0, 6.4), (0.0, 0.0, 7.0),
                             (2.6, 0.0, 7.25), (5.0, 0.0, 6.8), (6.6, 0.0, 6.1), (7.8, 0.0, 5.5), (8.6, 0.0, 5.2)]), 36)
    TH, TC = 0.55, 0.9

    def sm(a, b, t):
        x = max(0.0, min(1.0, (t - a) / (b - a)))
        return x * x * (3 - 2 * x)

    spine_column(m, path,
                 rad=lambda t: 0.12 + 0.43 * sm(0.0, TH, t),
                 spine_h=lambda t: 0.12 + 0.95 * sm(0.0, TH, t) - 0.65 * sm(0.78, 1.0, t),
                 chevron=lambda t: (0.2 + 0.6 * sm(0.0, 0.4, t)) if 0.06 < t < 0.5 else 0.0,
                 transverse=lambda t: 0.6 if 0.35 < t < TC else 0.0)
    rib_cage(m, path, int(TH * 35) + 1, int(TC * 35) - 1, span=lambda f: 2.0 + 0.7 * math.sin(f * math.pi * 0.8),
             drop=lambda f: 3.0 + 0.6 * f)
    # the skull, beak and jaws
    sk = [(8.7, 0, 5.6), (9.8, 0, 5.4), (11.0, 0, 4.85), (12.1, 0, 4.2), (12.9, 0, 3.6), (13.4, 0, 3.15)]
    sweep(m, place(P, sk), [1.15, 1.2, 1.0, 0.75, 0.5, 0.25], "Fossil", seg=14, squash=1.0)
    m.rod(L(13.2, 0, 3.4), L(13.95, 0, 2.55), 0.32, "FossilDark", seg=8, r2=0.02)  # the beak
    for s in (-1, 1):
        jp = [(9.6, s * 0.85, 4.0), (11.4, s * 0.7, 3.3), (12.9, s * 0.35, 2.7), (13.5, s * 0.1, 2.55)]
        sweep(m, place(P, jp), [0.45, 0.4, 0.32, 0.2], "Fossil", seg=10, squash=1.2)
        M = P @ facing((10.3, s * 1.17, 5.35), (0, s, 0))
        m.blade(circle(0.36, 14), 0.06, "Black", M)  # the eye socket
        # the brow horns, curving forward
        a_, b_, c_ = L(10.6, s * 0.75, 5.75), L(12.0, s * 0.98, 6.85), L(13.5, s * 1.15, 7.35)
        m.rod(a_, b_, 0.42, "Fossil", seg=10, r2=0.27)
        m.sphere(tuple(b_), 0.27, "Fossil", seg=8)
        m.rod(b_, c_, 0.27, "Fossil", seg=8, r2=0.03)
    m.rod(L(12.35, 0, 4.5), L(12.9, 0, 5.55), 0.3, "Fossil", seg=8, r2=0.04)  # the nose horn
    # the frill: a great fan rising back from the skull, its rim scalloped
    O = L(8.9, 0, 6.0)
    v = (P.to_3x3() @ Vector((-0.55, 0, 0.84))).normalized()
    x_ = (P.to_3x3() @ Vector((0, 1, 0))).normalized()
    F = Matrix((x_, v, x_.cross(v))).transposed().to_4x4()
    F = Matrix.Translation(O) @ F
    rim = [(3.4 * math.cos(math.pi * k / 24), 4.4 * math.sin(math.pi * k / 24)) for k in range(25)]
    m.blade(rim + [(-2.0, -0.35), (0.0, -0.6), (2.0, -0.35)], 0.3, "Fossil", F)
    for k in range(1, 24, 2):
        a = math.pi * k / 24
        m.sphere(tuple(F @ Vector((3.55 * math.cos(a), 4.55 * math.sin(a), 0))), 0.3, "Fossil", seg=8)
    for s in (-1, 1):
        for zf in (0.17, -0.17):
            m.blade([(math.cos(t) * 0.75 + s * 1.35, math.sin(t) * 1.0 + 2.5) for t in [2 * math.pi * j / 14 for j in range(14)]],
                    0.04, "FossilDark", F @ Matrix.Translation((0, 0, zf)))
    # the hips: broad iliac blades, the pubis and ischium
    for s in (-1, 1):
        M = P @ Matrix.Translation((0, s * 1.2, 7.25)) @ Matrix.Rotation(math.radians(s * 25), 4, "X")
        m.blade([(-3.2, -0.6), (3.4, -0.6), (3.0, 0.7), (-2.8, 0.6)], 0.22, "Fossil", M)
        long_bone(m, L(0.8, s * 0.9, 6.4), L(2.4, s * 0.7, 4.6), 0.25, 0.18)
        long_bone(m, L(-0.8, s * 0.9, 6.3), L(-2.8, s * 0.4, 4.4), 0.25, 0.15)
    # the hind legs (left forward), the sprawling front legs (right forward)
    hind = {1: ((1.4, 1.9, 3.5), (0.2, 1.9, 1.35), (0.9, 1.95, 0.3)), -1: ((0.3, -1.9, 3.4), (-1.1, -1.9, 1.5), (-0.6, -1.95, 0.3))}
    for s, (knee, ankle, ball) in hind.items():
        long_bone(m, L(0.2, s * 1.55, 5.9), L(*knee), 0.5, 0.42)
        long_bone(m, L(*knee), L(*ankle), 0.38, 0.3)
        for k, dy in enumerate((-0.45, -0.15, 0.15, 0.45)):
            m.rod(L(ankle[0], ankle[1] + dy * 0.6, ankle[2]), L(ball[0], ball[1] + dy, ball[2]), 0.15, "Fossil", seg=6)
            digit(m, L(ball[0], ball[1] + dy, ball[2]), P.to_3x3() @ Vector((1, dy * 0.6, -0.2)), [0.45, 0.35] if k else [0.35],
                  0.15)
            m.sphere(tuple(L(ball[0] + 0.75, ball[1] + dy * 1.25, 0.18)), 0.2, "FossilDark", seg=6, sz=0.6)  # the hoof
    front = {1: ((6.1, 2.9, 2.8), (6.6, 2.5, 1.0)), -1: ((7.2, -2.9, 2.9), (7.9, -2.5, 1.05))}
    for s, (elbow, wrist) in front.items():
        sh = L(6.5, s * 1.75, 4.6)
        long_bone(m, L(4.8, s * 1.5, 6.6), sh, 0.35, 0.28, knobs=1.1)  # the shoulder blade
        long_bone(m, sh, L(*elbow), 0.45, 0.38)
        for dx in (-0.18, 0.18):
            long_bone(m, L(elbow[0] + dx, elbow[1], elbow[2]), L(wrist[0] + dx, wrist[1], wrist[2]), 0.22, 0.18)
        for k in range(5):
            a = math.radians(-50 + 25 * k)
            dv = P.to_3x3() @ Vector((math.cos(a), math.sin(a) * 0.8, -0.9)).normalized()
            digit(m, L(wrist[0], wrist[1], wrist[2] - 0.2), dv, [0.4, 0.3], 0.14)
    for (x, y, z) in ((0.0, 0.0, 6.6), (6.0, 0.0, 4.8)):
        arm.rod(L(x, y, 0.1), L(x, y, z), 0.12, "Lead", seg=8)
        arm.cyl(tuple(L(x, y, 0.06)), 0.7, 0.12, "Lead", seg=14)


def pteranodon(m, cab, P, vault_z):
    """A Pteranodon gliding, wings out: local +x forward, its body at the origin."""
    L = lambda x, y, z: P @ Vector((x, y, z))
    path = cr_path(place(P, [(-2.4, 0, 0.05), (-1.6, 0, 0.0), (-0.6, 0, 0.12), (0.6, 0, 0.2), (1.3, 0, 0.25), (2.0, 0, 0.6),
                             (2.4, 0, 0.8)]), 16)
    spine_column(m, path, rad=lambda t: 0.12 + 0.2 * math.sin(min(1.0, t * 1.3) * math.pi * 0.9),
                 spine_h=lambda t: 0.18 if 0.25 < t < 0.7 else 0.0, chevron=lambda t: 0.0, transverse=lambda t: 0.0)
    rib_cage(m, path, 4, 9, span=lambda f: 0.35, drop=lambda f: 0.45)
    sweep(m, place(P, [(2.2, 0, 0.85), (2.8, 0, 0.8), (4.0, 0, 0.62), (5.4, 0, 0.4), (6.6, 0, 0.2)]),
          [0.42, 0.38, 0.27, 0.16, 0.05], "Fossil", seg=10, squash=1.45)
    sweep(m, place(P, [(2.5, 0, 0.5), (4.0, 0, 0.32), (5.4, 0, 0.16), (6.4, 0, 0.06)]), [0.22, 0.17, 0.11, 0.04], "Fossil", seg=8,
          squash=1.3)
    m.blade([(2.3, 0.9), (1.6, 1.4), (0.2, 2.0), (0.0, 1.85), (1.5, 1.1), (2.6, 0.95)], 0.12, "Fossil",
            P @ Matrix.Rotation(math.pi / 2, 4, "X"))  # the crest
    for s in (-1, 1):
        m.blade(circle(0.16, 10), 0.04, "Black", P @ facing((2.75, s * 0.25, 0.9), (0, s, 0)))
        sh = L(0.9, s * 0.4, 0.15)
        el = L(1.3, s * 1.6, 0.35)
        wr = L(0.6, s * 4.0, 0.62)
        long_bone(m, sh, el, 0.32, 0.27)
        for dz in (-0.12, 0.12):
            m.rod(el + Vector((0, 0, dz)), wr + Vector((0, 0, dz)), 0.19, "Fossil", seg=6)
        m.sphere(tuple(wr), 0.32, "Fossil", seg=8)
        pts = [(0.6, 4.0, 0.62), (0.95, 5.8, 0.78), (0.6, 7.3, 0.85), (-0.1, 8.4, 0.8), (-0.9, 9.0, 0.7)]
        for k, (a_, b_) in enumerate(zip(pts, pts[1:])):
            long_bone(m, L(a_[0], s * a_[1], a_[2]), L(b_[0], s * b_[1], b_[2]), 0.25 - 0.04 * k, 0.22 - 0.04 * k, knobs=1.15)
        for k in range(3):  # the three small clawed fingers
            digit(m, wr, P.to_3x3() @ Vector((0.6, s * (0.1 + 0.15 * k), 0.1)), [0.3, 0.2], 0.06, claw=0.15)
        long_bone(m, L(-1.3, s * 0.3, -0.1), L(-2.2, s * 0.55, -0.4), 0.11, 0.09)
        long_bone(m, L(-2.2, s * 0.55, -0.4), L(-3.0, s * 0.5, -0.5), 0.09, 0.07)
        # the cables up to the vault
        for q in (L(0.4, s * 0.3, 0.2), L(0.6, s * 6.5, 0.8)):
            cab.rod(q, Vector((q.x, q.y, vault_z(abs(q.y)) - 0.3)), 0.04, "Lead", seg=4)


def flat_fossil_ammonite(m, M, r):
    """An ammonite drawn in M's XY plane (on a board), facing M's +Z."""
    m.blade(circle(r, 28), 0.08, "Fossil", M)
    pts = []
    for k in range(61):
        t = k / 60
        a = 2 * math.pi * 2.6 * t
        rr = r * 0.92 * (0.12 ** t)
        pts.append((M @ Vector((math.cos(a) * rr, math.sin(a) * rr, 0.06)), rr))
    for (a, ra), (b, rb) in zip(pts, pts[1:]):
        m.rod(a, b, max(0.04, ra * 0.08), "FossilDark", seg=4)
    for k in range(0, 60, 3):
        p, rr = pts[k]
        c = M @ Vector((0, 0, 0.06))
        if rr > r * 0.25:
            m.rod(c + (p - c) * 0.6, p, max(0.03, rr * 0.045), "FossilDark", seg=4)


def build_dino(coll, mat):
    DINO_STOPS.clear()
    DINO_LIGHTS.clear()
    W, D = 60.0, 35.0
    IN = 0.5
    WI, DI = W - IN, D - IN
    DOOR = 24.0
    north = ("x", DI, -1, -WI, WI)
    south = ("x", -DI, 1, -WI, WI)
    west = ("y", -WI, 1, -DI, DI)
    east = ("y", WI, -1, -DI, DI)
    HW = (10.5, 22.5, 25.0, 33.4)  # the high openings onto the balcony
    HE = (8.0, 20.0, 25.0, 33.4)
    DW, DE, DS = (-2.5, 9.5), (-5.0, 7.0), (-8.0, 12.0)
    walls = [(north, []), (south, [(DS[0], DS[1], 0, DOOR)]), (west, [(DW[0], DW[1], 0, DOOR), HW]),
             (east, [(DE[0], DE[1], 0, DOOR), HE])]

    def tucked(op):
        """An opening as the wall bands cut it: 0.3 wider each side, so the bands end inside the
        stone jambs instead of flush with their faces (they flickered), and a high opening's sill
        just under the balcony's floor, not level with it."""
        a, b, z0, z1 = op
        return (a - 0.3, b + 0.3, z0 - 0.1 if z0 > 0 else z0, z1)

    band_walls = [(wall, [tucked(op) for op in ops]) for wall, ops in walls]
    BAL = 25.0  # the balcony's floor
    EDGE_Y, EDGE_X = 23.0, 47.0  # its open edges
    COLS_N = [-47.0 + 9.4 * k for k in range(11)]
    COLS_S = [23.0, 23.0 - 28.0 / 3, 23.0 - 56.0 / 3, -5.0]  # down the west and east edges
    T1, T2 = 18.0 / 11, 17.0 / 11
    WINDOWS = (-36.0, -12.0, 12.0, 36.0)
    PILASTERS = (-48.0, -24.0, 24.0, 48.0)

    def step_top(k, low):
        return low + 12.5 * (k - 0.5) / 11

    # --- the walls: a stone dado, warm travertine, a string course at the balcony's floor, a
    #     terracotta frieze of roundels, a moulded cornice; the end walls rise to the vault
    wd = Mesh("DinoHall_Walls")
    fr = Mesh("DinoHall_Frieze")
    for wall, ops in band_walls:
        axis, face, inward, u0, u1 = wall
        wall_band(wd, wall, 0, 0.8, 0.4, "TravertineDark", ops)
        wall_band(wd, wall, 0.8, 4.5, 0.22, "TravertineDark", ops)
        for pu0, pu1, z0, z1 in band_pieces(u0, u1, 0.8, 4.5, ops):
            n = max(1, int((pu1 - pu0) / 3.2))
            step = (pu1 - pu0) / n
            for k in range(n):
                ua, ub = pu0 + k * step + 0.25, pu0 + (k + 1) * step - 0.25
                if ub - ua < 0.4:
                    continue
                p = wall_point(wall, (ua + ub) / 2, 2.65, 0.27)
                wd.box(tuple(p), (ub - ua, 0.1, 2.9) if axis == "x" else (0.1, ub - ua, 2.9), "Travertine")
        wall_band(wd, wall, 4.5, 4.9, 0.42, "Terracotta", ops)
        wall_band(wd, wall, 4.9, 34.0, 0.2, "Travertine", ops)
        wall_band(wd, wall, 24.9, 25.7, 0.38, "TravertineDark", ops)  # the string course / balcony skirting
        wall_band(fr, wall, 34.0, 36.0, 0.32, "Terracotta", ops)
        for pu0, pu1, z0, z1 in band_pieces(u0, u1, 34.0, 36.0, ops):
            n = int((pu1 - pu0) / 4.0)
            if n < 1:
                continue
            step = (pu1 - pu0) / n
            Mf = wall_frame(wall, pu0, pu1, 35.0, 0.34)
            for k in range(n):
                Mk = Mf @ Matrix.Translation(((k + 0.5) * step, 0, 0))
                fr.blade(circle(0.62, 16), 0.04, "GoldDark", Mk)
                fr.blade(circle(0.48, 16), 0.04, "Ochre", Mk @ Matrix.Translation((0, 0, 0.04)))
                star4(fr, Mk @ Matrix.Translation((0, 0, 0.08)), 0.36, "Terracotta", th=0.03, points=4)
            for zz in (34.1, 35.9):
                fr.box(tuple(wall_point(wall, (pu0 + pu1) / 2, zz, 0.38)),
                       (pu1 - pu0, 0.1, 0.12) if axis == "x" else (0.1, pu1 - pu0, 0.12), "Gold")
        wall_band(wd, wall, 36.0, 36.7, 0.6, "TravertineDark", ops)
        wall_band(wd, wall, 36.7, 37.0, 0.8, "GoldDark", ops)
        if axis == "x":
            wall_band(wd, wall, 37.0, DN_SPRING + 1.0, 0.2, "Travertine", [])
        else:  # the end walls: stone up under the vault and the slot, a round window high up
            M = facing((face + inward * 0.12, 0, 0), (inward, 0, 0))
            ly = Vector(M.col[0][:3]).y
            prof = [(ay, dn_vault_z(ay) + 0.75) for ay in [DI - (DI - DN_SLOT) * k / 12 for k in range(13)]]
            pts = [(-DI, 37.0), (DI, 37.0)] + prof + [(DN_SLOT, 49.85), (-DN_SLOT, 49.85)]
            pts += [(-ay, z) for ay, z in reversed(prof)]
            wd.blade([(y * ly, z) for y, z in pts], 0.25, "Travertine", M)
            cM = facing((face + inward * 0.3, 0, 42.6), (inward, 0, 0))
            wd.blade(circle(4.3, 36), 0.12, "TravertineDark", cM)
            fr.torus(tuple(cM @ Vector((0, 0, 0.1))), 4.15, 0.16, "Terracotta", axis="X", seg=40, ring=6)
            wd.blade(circle(3.7, 36), 0.06, "Glass", cM @ Matrix.Translation((0, 0, 0.08)))
            for k in range(8):  # the tracery: spokes from a little round hub
                a_ = math.pi * k / 4
                fr.rod(cM @ Vector((math.cos(a_) * 0.7, math.sin(a_) * 0.7, 0.14)),
                       cM @ Vector((math.cos(a_) * 3.7, math.sin(a_) * 3.7, 0.14)), 0.08, "Lead", seg=4)
            fr.torus(tuple(cM @ Vector((0, 0, 0.14))), 0.7, 0.1, "Lead", axis="X", seg=16, ring=4)
            fr.torus(tuple(cM @ Vector((0, 0, 0.14))), 2.3, 0.07, "Lead", axis="X", seg=28, ring=4)
    # the south wall's upper storey: pilasters, and tall round-arched windows between them
    for u in PILASTERS:
        wd.box(tuple(wall_point(south, u, 29.9, 0.45)), (1.5, 0.5, 8.4), "TravertineDark", bevel=0.06)
        wd.box(tuple(wall_point(south, u, 33.75, 0.62)), (2.0, 0.6, 0.5), "Terracotta", bevel=0.05)
    for u in WINDOWS:
        M = facing(tuple(wall_point(south, u, 0, 0.0)), wall_normal(south))
        def arch_outline(w, z0, z1):
            r = w / 2
            return [(-r, z0), (r, z0)] + [(r * math.cos(math.pi * k / 16), z1 - r + r * math.sin(math.pi * k / 16)) for k in range(17)]
        wd.blade(arch_outline(7.6, 26.0, 34.0 - 0.15), 0.3, "TravertineDark", M @ Matrix.Translation((0, 0, 0.3)))
        wd.blade(arch_outline(6.4, 26.6, 33.4), 0.1, "Glass", M @ Matrix.Translation((0, 0, 0.48)))
        for x_ in (-1.6, 0.0, 1.6):
            top = 33.4 - 3.2 + math.sqrt(max(0.0, 3.2 ** 2 - x_ ** 2))
            fr.rod(M @ Vector((x_, 26.6, 0.56)), M @ Vector((x_, top, 0.56)), 0.07, "Lead", seg=4)
        for z_ in (28.4, 30.2):
            fr.rod(M @ Vector((-3.2, z_, 0.56)), M @ Vector((3.2, z_, 0.56)), 0.07, "Lead", seg=4)
        wd.box(tuple(wall_point(south, u, 25.85, 0.75)), (8.2, 1.0, 0.3), "TravertineDark", bevel=0.05)  # the sill
        wd.sphere(tuple(wall_point(south, u, 33.95, 0.5)), 0.42, "Terracotta", seg=10)  # the keystone
    # the door surrounds: stone jambs, a moulded lintel
    for wall, (u_a, u_b) in ((west, DW), (east, DE), (south, DS)):
        for u in (u_a - 0.65, u_b + 0.65):
            if wall is east and u < u_a:  # the east stair's top flight ends here: its end is this jamb
                continue
            wd.box(tuple(wall_point(wall, u, 12.2, 0.55)), (1.3, 1.1, 24.4), "TravertineDark", bevel=0.08)
            wd.box(tuple(wall_point(wall, u, 0.5, 0.65)), (1.7, 1.3, 1.0), "Stone", bevel=0.06)
        uc = (u_a + u_b) / 2
        span = u_b - u_a + 2.6
        wd.box(tuple(wall_point(wall, uc, 24.35, 0.6)), (span, 1.2, 0.9) if wall[0] == "x" else (1.2, span, 0.9), "TravertineDark",
               bevel=0.06)
        wd.box(tuple(wall_point(wall, uc, 23.82, 1.05)), (span - 0.6, 0.2, 0.14) if wall[0] == "x" else (0.2, span - 0.6, 0.14),
               "Terracotta")
        wd.box(tuple(wall_point(wall, uc, 0.12, 0.0)), (u_b - u_a - 0.2, 1.0, 0.24) if wall[0] == "x" else (1.0, u_b - u_a - 0.2, 0.24),
               "Stone")
    for wall, (u0_, u1_, z0_, z1_) in ((west, HW), (east, HE)):  # the high openings' architraves
        for u in (u0_ - 0.5, u1_ + 0.5):
            wd.box(tuple(wall_point(wall, u, (z0_ + z1_) / 2 + 0.3, 0.55)), (1.0, 1.0, z1_ - z0_ + 0.6), "TravertineDark", bevel=0.06)
        # the lintel hangs 0.05 below the opening's head, so the wall band's edge is inside it
        wd.box(tuple(wall_point(wall, (u0_ + u1_) / 2, z1_ + 0.25, 0.55)), (1.0, u1_ - u0_ + 2.0, 0.6), "TravertineDark", bevel=0.06)
        wd.box(tuple(wall_point(wall, (u0_ + u1_) / 2, z1_ - 0.05, 1.0)), (0.14, u1_ - u0_ + 1.2, 0.1), "Terracotta")

    # the walls' light stops, doorways open
    def wall_stops(wall, ops, top):
        axis, face, inward, u0, u1 = wall
        d = face + inward * 0.175
        for pu0, pu1, z0, z1 in band_pieces(u0, u1, 0, top, ops):
            c = ((pu0 + pu1) / 2, d, (z0 + z1) / 2) if axis == "x" else (d, (pu0 + pu1) / 2, (z0 + z1) / 2)
            s = (pu1 - pu0, 0.35, z1 - z0) if axis == "x" else (0.35, pu1 - pu0, z1 - z0)
            dn_stop(c, s)
    for wall, ops in walls:
        wall_stops(wall, ops, DN_SPRING + 1.0 if wall[0] == "x" else 50.0)

    # --- the vault: stone boards between terracotta ribs, a glazed slot of moonlight at the crown
    rf = Mesh("DinoHall_Vault")
    gl = Mesh("DinoHall_Glass")
    RIBS = [-56.0] + COLS_N + [56.0]
    SEG = 12
    ys = [DI - (DI - DN_SLOT) * k / SEG for k in range(SEG + 1)]
    for s in (-1, 1):
        for k in range(SEG):
            ya, yb = s * ys[k], s * ys[k + 1]
            za, zb = dn_vault_z(ys[k]), dn_vault_z(ys[k + 1])
            ln = math.hypot(yb - ya, zb - za)
            ang = math.degrees(math.atan2(zb - za, yb - ya))
            ny, nz = -(zb - za) / ln, (yb - ya) / ln
            if nz < 0:
                ny, nz = -ny, -nz
            my, mz = (ya + yb) / 2, (za + zb) / 2
            for x in RIBS:
                rf.box((x, my, mz), (0.7, ln + 0.06, 1.0), "Terracotta", rx=ang)
                rf.box((x, my - ny * 0.55, mz - nz * 0.55), (1.0, ln + 0.06, 0.12), "TravertineDark", rx=ang)
            rf.box((0, my + ny * 0.62, mz + nz * 0.62), (2 * WI, ln + 0.04, 0.2), "Travertine", rx=ang)
            dn_stop((0, my + ny * 0.52, mz + nz * 0.52), (2 * WI, ln, 0.2), tilt=ang)
            if k % 3 == 2:  # a purlin line every few boards
                rf.box((0, ya + ny * 0.42, za + nz * 0.42), (2 * WI, 0.25, 0.25), "TravertineDark", rx=ang)
    for s in (-1, 1):
        rf.box((0, s * DN_SLOT, DN_CROWN + 0.25), (2 * WI, 0.7, 0.6), "TravertineDark")
        rf.box((0, s * (DN_SLOT + 0.1), 48.85), (2 * WI, 0.2, 1.5), "Travertine")
        rf.box((0, s * DN_SLOT, 49.45), (2 * WI, 0.6, 0.35), "TravertineDark")
        dn_stop((0, s * (DN_SLOT - 0.05), 48.85), (2 * WI, 0.1, 1.5))
    gl.box((0, 0, 49.62), (2 * WI, 2 * DN_SLOT, 0.06), "Moon")
    dn_stop((0, 0, 49.6), (2 * WI, 2 * DN_SLOT, 0.1))
    for x in RIBS:  # iron glazing bars across the slot
        rf.box((x, 0, 49.4), (0.35, 2 * DN_SLOT, 0.3), "Lead")

    # --- the floor: big travertine flags, laid in courses
    fl = Mesh("DinoHall_Floor")
    fl.box((0, 0, 0.03), (2 * WI, 2 * DI, 0.06), "TravertineDark")
    T = 5.9
    for j in range(math.floor(-DI / T * 2), math.ceil(DI / T * 2)):
        ya, yb = max(-DI, j * T / 2), min(DI, (j + 1) * T / 2)
        if yb - ya < 0.3:
            continue
        off = (T / 2) * (j % 2)
        for i in range(-12, 13):
            xa, xb = max(-WI, i * T + off), min(WI, (i + 1) * T + off)
            if xb - xa < 0.3:
                continue
            col = "Travertine" if _rnd(i, j, 3.0) > 0.22 else "Stone"
            fl.box(((xa + xb) / 2, (ya + yb) / 2, 0.1), (xb - xa - 0.12, yb - ya - 0.12, 0.2), col)
    dn_stop((0, 0, 0.1), (2 * WI, 2 * DI, 0.2))

    # --- the plinth: one long stone stage with rounded ends, a slate bed for the bones
    so = Mesh("DinoHall_Solid")
    PX0, PX1, PR = -17.0, 17.0, 11.5  # its straight middle, and the radius of its ends

    def stadium(r, n=18):
        pts = [(PX1 + r * math.cos(a), r * math.sin(a)) for a in [-math.pi / 2 + math.pi * k / n for k in range(n + 1)]]
        pts += [(PX0 + r * math.cos(a), r * math.sin(a)) for a in [math.pi / 2 + math.pi * k / n for k in range(n + 1)]]
        return pts
    so.blade(stadium(PR + 0.45), 0.4, "TravertineDark", Matrix.Translation((0, 0, 0.2)))
    so.blade(stadium(PR), 0.65, "Travertine", Matrix.Translation((0, 0, 0.725)))  # up under the rim, not 0.02 below its top
    so.blade(stadium(PR + 0.12), 0.12, "TravertineDark", Matrix.Translation((0, 0, 1.11)))
    so.blade(stadium(PR - 0.5), 0.1, "Slate", Matrix.Translation((0, 0, 1.2)))
    for k in range(64):  # a brass line round its top
        pts = stadium(PR - 0.25, 31)
        a, b = Vector(pts[k % len(pts)] + (1.27,)), Vector(pts[(k + 1) % len(pts)] + (1.27,))
        if (b - a).length > 0.01:
            so.box(tuple((a + b) / 2), ((b - a).length + 0.02, 0.1, 0.04), "Brass", rz=math.degrees(math.atan2(b.y - a.y, b.x - a.x)))
    for c_, s_ in (((0, 0, 1.25), (PX1 - PX0, 2 * PR, 0.1)), ((PX0, 0, 1.25), (2 * PR * 0.7, 2 * PR * 0.7, 0.1)),
                   ((PX1, 0, 1.25), (2 * PR * 0.7, 2 * PR * 0.7, 0.1))):
        dn_stop(c_, s_)

    # --- the bones: the T. rex at the Triceratops across the plinth
    sk = Mesh("DinoHall_Skeletons")
    arm = Mesh("DinoHall_Armature")
    Z0 = 1.25  # the slate bed's top
    PT = Matrix.Translation((-12.0, -1.5, Z0)) @ Matrix.Rotation(math.radians(12), 4, "Z")
    trex(sk, arm, PT)
    PC = Matrix.Translation((19.0, 1.0, Z0)) @ Matrix.Rotation(math.radians(196), 4, "Z")
    triceratops(sk, arm, PC)

    # --- the hanging Pteranodons
    hg = Mesh("DinoHall_Hanging")
    pteranodon(hg, hg, Matrix.Translation((-33.0, 6.0, 33.5)) @ Matrix.Rotation(math.radians(18), 4, "Z")
               @ Matrix.Rotation(math.radians(-8), 4, "X"), dn_vault_z)
    pteranodon(hg, hg, Matrix.Translation((33.0, 1.0, 35.0)) @ Matrix.Rotation(math.radians(200), 4, "Z")
               @ Matrix.Rotation(math.radians(10), 4, "X"), dn_vault_z)

    # --- the balcony: stone slabs on an arcade of granite columns, an iron balustrade
    bc = Mesh("DinoHall_Balcony")
    slabs = [((-WI, WI), (EDGE_Y, DI)), ((-WI, -EDGE_X), (-5.0, EDGE_Y)), ((EDGE_X, WI), (-5.0, EDGE_Y))]
    JW = 0.08  # the floor's stone joints
    for (xa, xb), (ya, yb) in slabs:
        bc.box(((xa + xb) / 2, (ya + yb) / 2, 24.45), (xb - xa, yb - ya, 0.9), "TravertineDark")
        # the top course is cut into flags with the joints set between them (inlays): a joint
        # laid on top of a flag, flush with it, flickered
        long_x = xb - xa > yb - ya
        lo, hi = (xa, xb) if long_x else (ya, yb)
        cuts = [(max(lo, c - JW / 2), min(hi, c + JW / 2)) for c in sorted(COLS_N if long_x else COLS_S)
                if lo - JW / 2 < c < hi + JW / 2]
        pieces, at = [], lo
        for c0, c1 in cuts:
            if c0 > at:
                pieces.append((at, c0, "Travertine"))
            pieces.append((c0, c1, "TravertineDark"))
            at = c1
        if hi > at:
            pieces.append((at, hi, "Travertine"))
        for a_, b_, col in pieces:
            if long_x:
                bc.box(((a_ + b_) / 2, (ya + yb) / 2, 24.95), (b_ - a_, yb - ya, 0.1), col)
            else:
                bc.box(((xa + xb) / 2, (a_ + b_) / 2, 24.95), (xb - xa, b_ - a_, 0.1), col)
        dn_stop(((xa + xb) / 2, (ya + yb) / 2, 24.95), (xb - xa, yb - ya, 0.1))
        dn_stop(((xa + xb) / 2, (ya + yb) / 2, 24.0), (xb - xa, yb - ya, 0.1))
    for (xa, xb), (ya, yb) in slabs:  # beams under the floor at each column
        if xb - xa > yb - ya:
            for x in COLS_N:
                bc.box((x, (ya + yb) / 2, 23.75), (0.8, yb - ya, 0.5), "TravertineDark")
        else:
            for y in COLS_S:
                bc.box(((xa + xb) / 2, y, 23.75), (xb - xa, 0.8, 0.5), "TravertineDark")

    def edge_frame(origin, d):
        x_ = Vector(d).normalized()
        y_ = Vector((0, 0, 1))
        return Matrix.Translation(Vector(origin)) @ Matrix((x_, y_, x_.cross(y_))).transposed().to_4x4()

    IMP = 19.0  # where the arches spring

    def arcade(origin, d, cols, skip=(), trim=None):
        """Columns at distances `cols` along d from origin, arches between them, the fascia over.
        skip: columns another arcade already stands (the corners); trim: the end ("start" or
        "end") that meets the north arcade's fascia, which stops there."""
        F = edge_frame(origin, d)
        for i, c in enumerate(cols):
            if i in skip:
                continue
            p = F @ Vector((c, 0, 0))
            so.box((p.x, p.y, 0.45), (2.0, 2.0, 0.9), "TravertineDark", bevel=0.1)
            so.cyl((p.x, p.y, 1.1), 0.85, 0.4, "Stone", seg=16)
            so.cyl((p.x, p.y, 9.55), 0.62, 16.5, "Slate", seg=16)
            so.cyl((p.x, p.y, 1.42), 0.72, 0.25, "Terracotta", seg=16)
            so.cyl((p.x, p.y, 17.45), 0.62, 0.9, "Travertine", seg=16, r2=0.95)  # the capital
            for k in range(8):  # its carved leaves
                a_ = math.pi * k / 4
                q = Vector((p.x + math.cos(a_) * 0.75, p.y + math.sin(a_) * 0.75, 17.6))
                so.blade(leaf_outline(1.0, 0.45), 0.08, "Ochre", facing(tuple(q), (math.cos(a_), math.sin(a_), 0.35), spin=90)
                         @ Matrix.Translation((-0.4, 0, 0)))
            so.box((p.x, p.y, 18.7), (2.0, 2.0, 0.6), "TravertineDark", bevel=0.06)  # the abacus
            dn_stop((p.x, p.y, 9.5), (1.3, 1.3, 19.0))
        for ca, cb in zip(cols, cols[1:]):
            ua, ub = ca + 1.0, cb - 1.0
            r = (ub - ua) / 2
            mid = (ua + ub) / 2
            pts = [(ca, 23.5), (ca, IMP), (ua, IMP)]
            pts += [(mid - r * math.cos(math.pi * k / 20), IMP + r * math.sin(math.pi * k / 20)) for k in range(1, 20)]
            pts += [(ub, IMP), (cb, IMP), (cb, 23.5)]
            bc.blade(pts, 1.1, "Travertine", F)
            for zf in (-0.6, 0.6):  # the archivolt mouldings
                prev = None
                for k in range(21):
                    a_ = math.pi * k / 20
                    q = F @ Vector((mid - (r + 0.12) * math.cos(a_), IMP + (r + 0.12) * math.sin(a_), zf))
                    if prev is not None:
                        bc.rod(prev, q, 0.16, "Terracotta", seg=5)
                    prev = q
            for zf in (-0.62, 0.62):
                bc.sphere(tuple(F @ Vector((mid, IMP + r + 0.3, zf))), 0.35, "Terracotta", seg=8)  # the keystones
            dn_stop(tuple(F @ Vector((mid, (IMP + 23.5) / 2 + 1.0, 0))), (abs(Vector(d).x) * (cb - ca) + 1.1 * abs(Vector(d).y),
                                                                           abs(Vector(d).y) * (cb - ca) + 1.1 * abs(Vector(d).x), 2.0))
        # the fascia over the arches, and its gilt line
        for z_, h_, dd, col in ((24.4, 1.9, 1.3, "TravertineDark"), (23.55, 0.14, 1.45, "Gold"), (25.3, 0.25, 1.5, "TravertineDark")):
            # a free end returns past the fascia's by as much as the moulding stands out from it
            # (ends flush with the fascia's flickered)
            lo = cols[0] + (dd / 2 if trim == "start" else -1.0 - (dd - 1.3) / 2)
            hi = cols[-1] - (dd / 2 if trim == "end" else -1.0 - (dd - 1.3) / 2)
            q = F @ Vector(((lo + hi) / 2, z_, 0))
            sz = (abs(Vector(d).x) * (hi - lo) + dd * abs(Vector(d).y), abs(Vector(d).y) * (hi - lo) + dd * abs(Vector(d).x), h_)
            bc.box(tuple(q), sz, col)
        # the balustrade: iron balusters between stone posts over the columns, a brass handrail
        for ca, cb in zip(cols, cols[1:]):
            a_, b_ = F @ Vector((ca, 25.45, 0)), F @ Vector((cb, 25.45, 0))
            n = int((cb - ca) / 0.75)
            for k in range(1, n):
                p = a_.lerp(b_, k / n)
                ra.cyl((p.x, p.y, 26.9), 0.07, 2.6, "Lead", seg=6)  # from inside the bottom rail, not flush under it
                ra.sphere((p.x, p.y, 26.4), 0.13, "Lead", seg=6)
            mid = (a_ + b_) / 2
            L_ = (b_ - a_).length
            rz = math.degrees(math.atan2(b_.y - a_.y, b_.x - a_.x))
            ra.box((mid.x, mid.y, 28.3), (L_, 0.45, 0.25), "Brass", rz=rz, bevel=0.06)
            ra.box((mid.x, mid.y, 25.6), (L_, 0.35, 0.2), "Lead", rz=rz)
        for i, c in enumerate(cols):
            if i in skip:
                continue
            p = F @ Vector((c, 0, 0))
            ra.box((p.x, p.y, 26.9), (0.9, 0.9, 2.9), "TravertineDark", bevel=0.06)
            ra.box((p.x, p.y, 28.45), (1.1, 1.1, 0.3), "Travertine", bevel=0.05)
            ra.sphere((p.x, p.y, 28.85), 0.35, "Terracotta", seg=10)

    ra = Mesh("DinoHall_Rails")
    arcade((0, EDGE_Y, 0), (1, 0, 0), COLS_N)
    arcade((-EDGE_X, 0, 0), (0, -1, 0), [-c for c in COLS_S], skip=(0,), trim="start")
    arcade((EDGE_X, 0, 0), (0, 1, 0), COLS_S[::-1], skip=(3,), trim="end")

    # --- the stairs: stone flights with lighter treads, the landings in the corners, iron
    #     balusters and a brass handrail on the open sides
    st = Mesh("DinoHall_Stairs")
    for s in (-1, 1):  # west (s -1) and east (s 1)
        for k in range(1, 12):  # the bottom flight, rising toward the corner
            xa, xb = s * (29.0 + (k - 1) * T1), s * (29.0 + k * T1)
            top = step_top(k, 0.0)
            cx = (xa + xb) / 2
            st.box((cx, -28.5, (top - 0.12) / 2), (T1, 12.0, top - 0.12), "TravertineDark")
            st.box((cx - s * 0.05, -28.5, top - 0.06), (T1 + 0.1, 12.0, 0.12), "Travertine")
            dn_stop((cx, -28.5, top / 2), (T1, 12.0, top))
        for k in range(1, 12):  # the top flight, rising north along the wall
            ya, yb = -22.0 + (k - 1) * T2, -22.0 + k * T2
            top = step_top(k, 12.5)
            cy = (ya + yb) / 2
            st.box((s * 53.5, cy, (top - 0.12) / 2), (12.0, T2, top - 0.12), "TravertineDark")
            st.box((s * 53.5, cy - 0.05, top - 0.06), (12.0, T2 + 0.1, 0.12), "Travertine")
            dn_stop((s * 53.5, cy, top / 2), (12.0, T2, top))
        st.box((s * 53.25, -28.25, 12.38 / 2), (12.5, 12.5, 12.38), "TravertineDark")  # the landing
        st.box((s * 53.25, -28.25, 12.44), (12.5, 12.5, 0.12), "Travertine")
        dn_stop((s * 53.25, -28.25, 6.25), (12.5, 12.5, 12.5))
        # a stone skirting along the open faces
        st.box((s * 38.0, -22.35, 0.4), (18.0, 0.3, 0.8), "Stone")
        st.box((s * 47.4, -13.5, 0.4), (0.3, 17.0, 0.8), "Stone")
        # the handrails
        rail_pts = [Vector((s * (29.0 + (k - 0.5) * T1), -22.8, step_top(k, 0.0) + 3.1)) for k in range(1, 12)]
        rail_pts.append(Vector((s * 47.8, -22.8, 12.5 + 3.1)))
        rail_pts += [Vector((s * 47.8, -22.0 + (k - 0.5) * T2, step_top(k, 12.5) + 3.1)) for k in range(1, 12)]
        rail_pts.append(Vector((s * 47.8, -5.6, 28.1)))
        for a_, b_ in zip(rail_pts, rail_pts[1:]):
            ra.rod(a_, b_, 0.14, "Brass", seg=8)
        for i, p in enumerate(rail_pts[:-1]):
            ra.rod(p - Vector((0, 0, 3.0)), p, 0.07 if i % 3 else 0.15, "Lead", seg=6)
        ra.sphere(tuple(rail_pts[0] + Vector((0, 0, 0.12))), 0.28, "Terracotta", seg=8)

    # --- the exhibits on the walls, the labels, the benches
    ex = Mesh("DinoHall_Exhibits")
    # the ichthyosaur, a sea dragon in a slab of stone, on the north wall under the balcony
    iM = facing(tuple(wall_point(north, 0.0, 9.0, 0.45)), wall_normal(north))
    pM = chart_frame(wd, ex, iM, 15.0, 6.0, back="Stone")
    spine2 = [Vector((x, 0.9 * math.sin((x + 1.0) * 0.45) - 0.2 * x * x / 30, 0.03)) for x in [-6.2 + 0.32 * k for k in range(32)]]
    for k, p in enumerate(spine2):
        ex.blade(circle(0.17 - 0.003 * k, 8), 0.04, "FossilDark", pM @ Matrix.Translation(p))
        if 6 < k < 24:  # the ribs
            ex.rod(pM @ (p + Vector((0, -0.15, 0.02))), pM @ (p + Vector((-0.35, -1.5 + 0.03 * k, 0.02))), 0.05, "FossilDark", seg=4)
    tail = spine2[0]
    ex.blade([(0, 0), (-1.2, 1.6), (-0.4, 0.3), (-1.6, -1.2)], 0.04, "FossilDark", pM @ Matrix.Translation(tail))  # the fluke
    head = spine2[-1]
    ex.blade([(0, 0.55), (0.9, 0.5), (3.6, 0.08), (3.7, -0.05), (0.9, -0.45), (0, -0.5), (-0.4, 0)], 0.05, "FossilDark",
             pM @ Matrix.Translation(head + Vector((0.2, 0, 0))))
    ex.blade(circle(0.32, 12), 0.06, "Fossil", pM @ Matrix.Translation(head + Vector((0.7, 0.1, 0.02))))
    for fx, fy, ang in ((3.6, -1.0, -40), (-2.0, -0.9, -30)):  # the paddles: rows of little bones
        for k in range(5):
            for j in range(4):
                q = Vector((fx + 0.28 * k * math.cos(math.radians(ang)) + 0.18 * j, fy + 0.28 * k * math.sin(math.radians(ang)) - 0.1 * j,
                            0.03))
                ex.blade(circle(0.09, 6), 0.04, "FossilDark", pM @ Matrix.Translation(q))
    plaque(wd, ex, iM, -4.1, "IchthyPlaque", "ICHTHYOSAUR, THE SEA DRAGON", w=7.6)
    # three ammonites in frames on the balcony's back wall
    for k, u in enumerate((-30.0, 0.0, 30.0)):
        aM = facing(tuple(wall_point(north, u, 30.8, 0.45)), wall_normal(north))
        pM = chart_frame(wd, ex, aM, 4.4, 4.4, back="Stone")
        flat_fossil_ammonite(ex, pM @ Matrix.Translation((0, 0, 0.02)) @ Matrix.Rotation(math.radians(40 * k), 4, "Z"), 1.8 - 0.15 * k)
        if k == 1:
            plaque(wd, ex, aM, -3.3, "AmmonitePlaque", "AMMONITES, OLDER THAN THE DINOSAURS", w=7.6)
    # the hall's name over the south door
    hM = facing(tuple(wall_point(south, 2.0, 28.0, 0.45)), wall_normal(south))
    obox(wd, hM, (0, 0, 0.05), (11.0, 1.7, 0.3), "TravertineDark", bevel=0.06)
    obox(ex, hM, (0, 0, 0.22), (10.4, 1.2, 0.06), "Ink")
    pc = hM @ Vector((0, 0, 0.26))
    sign_face("HallSign", ["THE AGE OF DINOSAURS"], tuple(pc), tuple((hM.to_3x3() @ Vector((0, 0, 1))).normalized()),
              tuple((hM.to_3x3() @ Vector((0, 1, 0))).normalized()), 10.0, 1.1, "card")
    # labels on stands at the plinth's south edge, and under the Pteranodons
    lectern_sign(ex, -12.0, -14.6, 180, "TRexCard", ["TYRANNOSAURUS REX", "STILL HUNGRY"])
    lectern_sign(ex, 19.0, -14.6, 180, "TriCard", ["TRICERATOPS", "THREE HORNS, NO PATIENCE"])
    lectern_sign(ex, -33.0, -6.5, 180, "PteroCard", ["PTERANODON", "NOT A DINOSAUR. DON'T TELL IT."])
    # benches: two before the plinth, two on the balcony
    museum_bench(so, -20.0, -21.0, 0)
    museum_bench(so, 24.0, -21.0, 0)
    museum_bench(so, -22.0, 30.5, 0, z0=BAL)
    museum_bench(so, 22.0, 30.5, 0, z0=BAL)

    # --- lamps: brass wall lamps, their shades glowing
    gw = Mesh("DinoHall_LampGlow")
    LAMPGLOW["mesh"] = gw
    dc = Mesh("DinoHall_Lamps")

    def lamp(wall, u, z):
        axis, face, inward = wall[0], wall[1], wall[2]
        if axis == "x":
            y_ = face + inward * 0.45
            wall_lamp(dc, u, y_, z, inward)
            DINO_LIGHTS.append(("Glow", (u, y_ + inward * 1.2, z + 1.75)))
        else:
            x_ = face + inward * 0.45
            wall_lamp_x(dc, x_, u, z, inward)
            DINO_LIGHTS.append(("Glow", (x_ + inward * 1.2, u, z + 1.75)))
    for u in (-40.0, -12.0, 12.0, 40.0):
        lamp(north, u, 13.8)
    for u in (-20.0, 24.0):
        lamp(south, u, 13.8)
    lamp(west, 16.5, 13.8)
    lamp(east, 14.5, 13.8)
    for u in (-45.0, -15.0, 15.0, 45.0):
        lamp(north, u, 30.3)
    for u in (-48.0, 48.0):
        lamp(south, u, 30.3)
    lamp(west, 2.0, 30.3)
    lamp(east, 0.0, 30.3)
    LAMPGLOW.clear()

    objs = [m_.finish(coll, mat) for m_ in (wd, fr, rf, gl, fl, so, sk, arm, hg, bc, ra, st, ex, gw, dc)]
    anchor = Mesh("DinoHall_Anchor")
    anchor.box((0, 0, 0), (0.2, 0.2, 0.2), "Ink")
    objs.append(anchor.finish(coll, mat))
    return objs


# ------------------------------------------------------------------ Egypt (2026-11-24)
# The brief (docs/skeleton/museum-layout.md): a crooked pyramid and the sneezing mummy's
# sarcophagus, a deep sand floor, lapis; sand drifts over most of the floor. The greybox's climb
# is a 21-step stair along the north wall (x -32.5..12.5) up to a summit at +25 (x 12.5..42) that
# meets the Dino Hall's west high opening; here it is the Great Stair of a stepped pyramid, its
# summit a tomb front with a false door, a cobra parapet and the gilded capstone knocked crooked.
# Papyrus columns round the mummy under a moonlit light well, a granite sarcophagus, obelisks at
# the Tomb Tunnel, a lapis ceiling with gold stars, walls of painted borders and hieroglyphs.
# Paint is never laid flat on another face (it flickers): colours meet edge to edge, or stand
# proud as fills 0.06 thick, or are drawn as round strokes.
EGYPT = {
    "box": (40, 50, 170, 110), "ceiling": 50,
    "candles": [(-6.0, -10.0, 6.0), (27.0, 2.0, 6.0), (-17.0, -22.0, 8.0), (30.0, 18.0, 28.0)],
}
EG_STOPS = []
EG_LIGHTS = []


def eg_stop(c, s, tilt=None):
    st = {"at": [round(v, 3) for v in c], "size": [round(v, 3) for v in s]}
    if tilt is not None:
        st["tilt"] = round(tilt, 3)
    EG_STOPS.append(st)


def axes_frame(o, x, y):
    """A frame at o with local +X along x and +Y along y (made square to x); +Z = X cross Y."""
    x = Vector(x).normalized()
    y = (Vector(y) - x * x.dot(Vector(y))).normalized()
    M = Matrix((x, y, x.cross(y))).transposed().to_4x4()
    M.translation = Vector(o)
    return M


def extrude_profile(m, p0, p1, n, prof, colours, seg=0.7):
    """A moulding from p0 to p1: the outline prof [(out, up)] (out along n, up along world Z)
    swept along the run, cut into pieces of about `seg` that take `colours` in turn."""
    p0, p1, n = Vector(p0), Vector(p1), Vector(n).normalized()
    d = p1 - p0
    k_n = max(1, int(d.length / seg))
    step = d.length / k_n
    B = axes_frame((0, 0, 0), n, (0, 0, 1))
    for k in range(k_n):
        c = p0 + d.normalized() * ((k + 0.5) * step)
        m.blade(prof, step, colours[k % len(colours)], Matrix.Translation(c) @ B)


# the glyphs: outlines in a unit cell (x right, y up, about -0.5..0.5); strokes are round rods
GLYPHS = ("reed", "eye", "water", "ankh", "bird", "sun", "loaf", "snake", "djed", "scarab", "hand", "basket")


def glyph(m, M, kind, s, colour):
    """One hieroglyph s studs tall in M's local XY plane (M's +Z out of the face, its origin on it)."""
    th = 0.06
    F = M @ Matrix.Translation((0, 0, th / 2 + 0.005)) @ Matrix.Diagonal((s, s, 1, 1))

    def fill(pts):
        m.blade(pts, th, colour, F)

    def stroke(pts, r=0.045):
        q = [M @ Vector((x * s, y * s, r * 0.6)) for x, y in pts]
        for a, b in zip(q, q[1:]):
            m.rod(a, b, r, colour, seg=3)
    if kind == "reed":
        fill([(-0.06, -0.5), (0.06, -0.5), (0.1, 0.05), (0.02, 0.5), (-0.08, 0.1)])
        fill([(0.1, -0.02), (0.34, 0.22), (0.3, 0.3), (0.08, 0.1)])
    elif kind == "eye":
        stroke([(-0.42, 0.05), (-0.15, 0.22), (0.2, 0.2), (0.42, 0.04), (0.15, -0.1), (-0.2, -0.08), (-0.42, 0.05)])
        fill(circle(0.1, 10))
        stroke([(-0.05, -0.14), (-0.1, -0.42)])
        stroke([(0.14, -0.12), (0.22, -0.3), (0.34, -0.36)])
        stroke([(-0.3, 0.34), (0.3, 0.34)], r=0.04)
    elif kind == "water":
        for yy in (-0.15, 0.15):
            stroke([(-0.45 + 0.1 * k, yy + (0.08 if k % 2 else -0.08)) for k in range(10)], r=0.035)
    elif kind == "ankh":
        stroke([(0.18 * math.cos(a), 0.2 + 0.24 * math.sin(a)) for a in [-math.pi / 2 + 2 * math.pi * k / 12 for k in range(13)]], r=0.05)
        stroke([(-0.32, -0.06), (0.32, -0.06)], r=0.06)
        stroke([(0, -0.06), (0, -0.5)], r=0.06)
    elif kind == "bird":
        fill([(-0.45, 0.12), (-0.18, -0.08), (0.12, -0.12), (0.3, 0.0), (0.36, 0.22), (0.26, 0.36), (0.14, 0.34),
              (0.1, 0.16), (-0.12, 0.12)])
        fill([(0.37, 0.3), (0.47, 0.26), (0.37, 0.23)])
        stroke([(0.05, -0.13), (0.02, -0.48)], r=0.03)
        stroke([(0.16, -0.11), (0.17, -0.48)], r=0.03)
    elif kind == "sun":
        fill(circle(0.3, 16))
    elif kind == "loaf":
        fill([(-0.4, -0.15)] + circle(0.4, 10, 0, math.pi, closed=False)[::-1] + [(0.4, -0.15)])
    elif kind == "snake":
        stroke([(-0.45 + 0.09 * k, -0.2 + 0.1 * math.sin(k * 1.3)) for k in range(10)] + [(0.42, 0.05), (0.36, 0.2)], r=0.05)
    elif kind == "djed":
        fill([(-0.1, -0.5), (0.1, -0.5), (0.1, 0.05), (-0.1, 0.05)])
        for k in range(4):
            yy = 0.12 + 0.1 * k
            fill([(-0.3, yy), (0.3, yy), (0.3, yy + 0.06), (-0.3, yy + 0.06)])
    elif kind == "scarab":
        fill([(0.22 * math.cos(a), -0.05 + 0.3 * math.sin(a)) for a in [2 * math.pi * k / 14 for k in range(14)]])
        fill([(-0.12, 0.27), (0.12, 0.27), (0.08, 0.4), (-0.08, 0.4)])
        for sx in (-1, 1):
            for yy in (0.12, -0.05, -0.22):
                stroke([(sx * 0.22, yy), (sx * 0.38, yy + 0.08), (sx * 0.42, yy - 0.06)], r=0.03)
    elif kind == "hand":
        fill([(-0.45, -0.08), (0.2, -0.1), (0.42, -0.04), (0.45, 0.06), (0.3, 0.1), (0.18, 0.18), (0.16, 0.08), (-0.45, 0.08)])
    elif kind == "basket":
        fill([(-0.4, 0.0), (0.4, 0.0), (0.3, -0.18), (0.12, -0.24), (-0.12, -0.24), (-0.3, -0.18)])
        stroke([(0.38, 0.02), (0.45, 0.12)], r=0.035)


def glyph_column(m, M, h, w, seed, colour="Lapis", frame="Lapis"):
    """A column of hieroglyphs between two ruled lines, from M's local y 0 up to h, w wide."""
    for sx in (-1, 1):
        m.rod(M @ Vector((sx * w / 2, 0, 0.03)), M @ Vector((sx * w / 2, h, 0.03)), 0.04, frame, seg=4)
    n = max(2, int(h / (w * 1.05)))
    step = h / n
    for k in range(n):
        kind = GLYPHS[int(_rnd(k, seed, 7.0) * len(GLYPHS)) % len(GLYPHS)]
        col = "TileRed" if _rnd(k, seed, 11.0) < 0.22 else colour
        glyph(m, M @ Matrix.Translation((0, (k + 0.5) * step, 0)), kind, min(w * 0.72, step * 0.78), col)


def eg_border(m, wall, a, b, depth, ops, cell=0.9):
    """The Egyptian block border: rectangles of lapis, red, faience and gold with sand between,
    each a box of its own, laid end to end."""
    axis = wall[0]
    cols = ("Lapis", "TileRed", "Faience", "Gold")
    # the end walls' borders stop where the long walls' run past them (no faces shared at the corners)
    u0, u1 = (wall[3] + depth, wall[4] - depth) if axis == "y" else (wall[3], wall[4])
    for pu0, pu1, z0, z1 in band_pieces(u0, u1, a, b, ops):
        n = max(1, int((pu1 - pu0) / cell))
        step = (pu1 - pu0) / n
        for k in range(n):
            for ua, ub, col in ((pu0 + k * step, pu0 + (k + 0.18) * step, "Sand"),
                                (pu0 + (k + 0.18) * step, pu0 + (k + 1) * step, cols[k % 4])):
                c = wall_point(wall, (ua + ub) / 2, (z0 + z1) / 2, depth / 2)
                m.box(tuple(c), (ub - ua, depth, z1 - z0) if axis == "x" else (depth, ub - ua, z1 - z0), col)


def winged_sun(m, M, span, h):
    """The winged sun disc: a red disc with two gilded cobras, wings in three bands of colour that
    meet edge to edge, drawn in M's plane (M's +Z out of the face)."""
    F = M @ Matrix.Translation((0, 0, 0.045))
    r = h * 0.32
    m.blade(circle(r, 18), 0.09, "TileRed", F)
    for sx in (-1, 1):
        for k, col in enumerate(("Lapis", "Faience", "TileRed")):
            y0, y1 = h * (0.3 - 0.2 * k), h * (0.3 - 0.2 * (k + 1))
            x0, x1 = r * 1.02, span / 2 * (1.0 - 0.12 * k)
            sag = h * 0.12
            pts = [(x0, y0), (x1, y0 - sag), (x1, y1 - sag), (x0, y1)]
            m.blade([(sx * x, y) for x, y in pts], 0.06, col, F)
        m.rod(M @ Vector((sx * r * 0.9, -r * 0.2, 0.1)), M @ Vector((sx * r * 1.05, r * 0.9, 0.12)), 0.09, "Gold", seg=6)
        m.sphere(tuple(M @ Vector((sx * r * 1.05, r * 0.95, 0.14))), 0.13, "Gold", seg=6)


def papyrus_column(so, dec, x, y, top):
    """A papyrus-bundle column: eight stems on a drum, pointed leaves at the foot, five painted
    ties, a closed-bud capital with painted sepals, an abacus."""
    so.cyl((x, y, 0.45), 2.15, 0.9, "Stone", seg=24)
    so.cyl((x, y, 0.95), 1.95, 0.1, "TravertineDark", seg=24)
    z0, z1 = 1.0, top - 9.5
    for k in range(8):
        a = 2 * math.pi * k / 8
        bx, by = x + 0.95 * math.cos(a), y + 0.95 * math.sin(a)
        so.rod((x + 0.86 * math.cos(a), y + 0.86 * math.sin(a), z0), (bx, by, z0 + 3.0), 0.5, "Travertine", seg=8, r2=0.62)
        so.rod((bx, by, z0 + 3.0), (bx, by, z1), 0.62, "Travertine", seg=8)
        n = Vector((math.cos(a), math.sin(a), 0))
        dec.blade([(-0.55, -1.3), (0.55, -1.3), (0, 1.5)], 0.08, "Ochre", facing((x + 1.62 * n.x, y + 1.62 * n.y, z0 + 1.4), n))
    so.cyl((x, y, (z0 + z1) / 2), 1.2, z1 - z0, "Travertine", seg=16)  # its core, between the stems
    for k, col in enumerate(("Lapis", "TileRed", "Gold", "TileRed", "Lapis")):
        dec.torus((x, y, z1 - 2.6 + 0.5 * k), 1.6, 0.2, col, axis="Z", seg=20, ring=4)
    bud = [(1.55, z1), (1.9, z1 + 1.2), (2.25, z1 + 3.0), (2.15, z1 + 5.0), (1.6, z1 + 7.0), (1.1, z1 + 8.2), (1.0, top - 1.1)]
    lathe(so, (x, y, 0), bud, "Ochre", seg=24)
    for k in range(8):  # painted sepals up the bud
        a = 2 * math.pi * (k + 0.5) / 8
        pts = [Vector((x + (r + 0.04) * math.cos(a), y + (r + 0.04) * math.sin(a), z)) for r, z in bud[:5]]
        for p, q in zip(pts, pts[1:]):
            dec.rod(p, q, 0.09, "Faience", seg=5)
    so.box((x, y, top - 0.55), (2.6, 2.6, 1.1), "TravertineDark", bevel=0.06)  # the abacus
    eg_stop((x, y, top / 2), (3.2, 3.2, top))


def jackal(m, M, colour="Black", trim="Gold"):
    """A jackal lying on its chest, forepaws out, ears up (local: facing -Y, lying on z=0)."""
    def P(x, y, z):
        return tuple(M @ Vector((x, y, z)))
    sweep(m, [P(0, 1.9, 0.55), P(0, 1.2, 0.75), P(0, 0.2, 0.8), P(0, -0.7, 0.72), P(0, -1.2, 0.75)],
          [0.35, 0.6, 0.62, 0.55, 0.42], colour, seg=12, squash=0.85)
    for sx in (-1, 1):  # haunches and folded hind legs, forelegs out in front
        m.sphere(P(sx * 0.42, 1.3, 0.45), 0.42, colour, seg=10, sz=0.95)
        m.rod(P(sx * 0.42, 1.0, 0.18), P(sx * 0.4, -0.1, 0.16), 0.16, colour, seg=6)
        m.rod(P(sx * 0.32, -0.9, 0.4), P(sx * 0.32, -2.1, 0.16), 0.17, colour, seg=6)
        m.sphere(P(sx * 0.32, -2.15, 0.14), 0.18, colour, seg=6)
    sweep(m, [P(0, -1.2, 0.85), P(0, -1.55, 1.45), P(0, -1.75, 1.85)], [0.38, 0.32, 0.3], colour, seg=10)  # the neck
    m.sphere(P(0, -1.85, 1.95), 0.36, colour, seg=12, sz=0.9)  # the head
    sweep(m, [P(0, -2.0, 1.9), P(0, -2.45, 1.82), P(0, -2.75, 1.75)], [0.22, 0.14, 0.07], colour, seg=8)  # the snout
    fwd = M.to_3x3() @ Vector((0, -1, 0))
    for sx in (-1, 1):
        ear = facing(P(sx * 0.2, -1.75, 2.35), tuple(fwd))
        m.blade([(-0.14, -0.15), (0.14, -0.15), (0.02, 0.62)], 0.08, colour, ear @ Matrix.Rotation(math.radians(-sx * 8), 4, "Z"))
        m.sphere(P(sx * 0.17, -2.12, 2.02), 0.05, trim, seg=6)  # gilded eyes
    m.torus(P(0, -1.45, 1.4), 0.38, 0.07, trim, axis="Z", seg=14, ring=5)  # the collar ribbon
    sweep(m, [P(0, 1.9, 0.5), P(0.3, 2.3, 0.2), P(0.5, 1.6, 0.1)], [0.15, 0.12, 0.06], colour, seg=6)  # the tail


def lion_bed(so, ex, x0, x1, y, w, top):
    """A funeral bier: each side rail a lion, its head raised at the head end (x0) and its tail
    curled at the foot, on lion legs and paws; a black bed board on top."""
    for sy in (-1, 1):
        yy = y + sy * (w / 2 - 0.25)
        so.box(((x0 + x1) / 2, yy, top - 0.45), (x1 - x0, 0.5, 0.5), "Gold", bevel=0.08)
        for xx in (x0 + 0.6, x1 - 0.6):
            so.rod((xx, yy, 0.35), (xx, yy, top - 0.6), 0.2, "Gold", seg=8, r2=0.26)
            so.sphere((xx, yy, 0.3), 0.32, "Gold", seg=8, sz=0.7)
            so.box((xx - 0.2, yy, 0.12), (0.7, 0.45, 0.24), "Gold", bevel=0.06)
        sweep(so, [(x0 + 0.2, yy, top - 0.45), (x0 - 0.3, yy, top + 0.1), (x0 - 0.5, yy, top + 0.6)], [0.3, 0.32, 0.36], "Gold", seg=10)
        so.sphere((x0 - 0.55, yy, top + 0.85), 0.45, "Gold", seg=12)
        so.sphere((x0 - 0.92, yy, top + 0.74), 0.24, "Gold", seg=8)  # its muzzle
        ex.torus((x0 - 0.5, yy, top + 0.82), 0.5, 0.1, "GoldDark", axis="X", seg=14, ring=5)  # its mane ruff
        for sx in (-1, 1):
            so.rod((x0 - 0.62, yy + sx * 0.18, top + 1.07), (x0 - 0.78, yy + sx * 0.22, top + 1.28), 0.1, "Gold", seg=5)
            ex.sphere((x0 - 1.0, yy + sx * 0.12, top + 0.9), 0.05, "Black", seg=6)
        sweep(so, [(x1, yy, top - 0.45), (x1 + 0.45, yy, top - 0.2), (x1 + 0.55, yy, top + 0.35), (x1 + 0.35, yy, top + 0.6)],
              [0.12, 0.1, 0.09, 0.12], "Gold", seg=6)
    so.box(((x0 + x1) / 2, y, top - 0.08), (x1 - x0 + 0.1, w, 0.16), "Black")


def anthropoid(so, ex, M, L):
    """A mummy-shaped coffin lid L long: its back on local z=0, feet at y=0, head toward +Y, face
    toward +Z. A gilded body, a lapis headdress, a gold face, a bead collar ring by ring, crossed
    arms with the crook and flail, a column of glyphs down the legs."""
    S = M @ Matrix.Diagonal((L, L, L, 1))
    prof = [(0.0, 0.07), (0.05, 0.1), (0.25, 0.13), (0.5, 0.155), (0.68, 0.175), (0.76, 0.18), (0.82, 0.16), (0.86, 0.12)]

    def r_at(y):
        for (ya, ra), (yb, rb) in zip(prof, prof[1:]):
            if ya <= y <= yb:
                return ra + (rb - ra) * (y - ya) / (yb - ya)
        return prof[-1][1]

    def surf(x, y, lift=0.0):  # a point on the body's front surface
        r = r_at(y)
        return S @ Vector((x, y, 0.55 * r + math.sqrt(max(r * r - x * x, 0.0)) + lift))
    sweep(so, [S @ Vector((0, y, 0.55 * r)) for y, r in prof], [r * L for _, r in prof], "Gold", seg=16)
    so.sphere(tuple(S @ Vector((0, 0.9, 0.11))), 0.13 * L, "Lapis", seg=14)  # the headdress
    for sx in (-1, 1):
        so.rod(S @ Vector((sx * 0.1, 0.9, 0.12)), S @ Vector((sx * 0.11, 0.79, 0.16)), 0.04 * L, "Lapis", seg=8)
        for k in range(3):  # its gold stripes, round strokes over it
            yk = 0.86 + 0.03 * k
            ex.rod(S @ Vector((sx * 0.13, yk, 0.13)), S @ Vector((sx * 0.06, yk, 0.235)), 0.008 * L, "Gold", seg=4)
    ex.sphere(tuple(S @ Vector((0, 0.905, 0.19))), 0.075 * L, "Gold", seg=12, sz=1.1)  # the face
    for sx in (-1, 1):
        ex.sphere(tuple(S @ Vector((sx * 0.028, 0.92, 0.262))), 0.012 * L, "Black", seg=6)
    for k, col in enumerate(("Faience", "TileRed", "Lapis", "Gold")):  # the collar, ring by ring
        R = 0.07 + 0.024 * k
        pts = [surf(R * math.cos(a), 0.835 + R * math.sin(a), 0.012) for a in [math.pi * (1.1 + 0.8 * j / 10) for j in range(11)]]
        for a, b in zip(pts, pts[1:]):
            ex.rod(a, b, 0.012 * L, col, seg=5)
    for sx in (-1, 1):  # the crossed arms
        ex.rod(surf(sx * 0.13, 0.74, 0.01), surf(-sx * 0.04, 0.66, 0.02), 0.025 * L, "Gold", seg=6)
    ex.rod(surf(-0.06, 0.6, 0.04), surf(0.06, 0.78, 0.04), 0.009 * L, "Lapis", seg=5)  # the crook
    ex.torus(tuple(surf(0.075, 0.795, 0.04)), 0.02 * L, 0.006 * L, "Lapis", axis="Y", seg=10, ring=4)
    ex.rod(surf(0.06, 0.6, 0.05), surf(-0.06, 0.78, 0.05), 0.009 * L, "Gold", seg=5)  # the flail
    for k in range(3):
        ex.rod(surf(-0.06, 0.78, 0.05), surf(-0.1, 0.71 - 0.015 * k, 0.03), 0.006 * L, "TileRed", seg=4)
    base, tip = surf(0, 0.1, 0.0), surf(0, 0.52, 0.0)
    Mc = axes_frame(base, S.to_3x3() @ Vector((1, 0, 0)), tip - base)
    glyph_column(ex, Mc, (tip - base).length, 0.1 * L, 31.0, colour="Lapis", frame="Black")


def mummy(m, M, L):
    """The mummy, L long, lying on its back along local +Y (head end), in linen, the bandages
    wound round it (M turns local +Y to world X: the wraps' rings are built round X)."""
    def P(y, z):
        return M @ Vector((0, y * L, z * L))
    prof = [(0.0, 0.05, 0.05), (0.06, 0.07, 0.06), (0.3, 0.09, 0.07), (0.6, 0.12, 0.08), (0.78, 0.14, 0.08), (0.84, 0.1, 0.08),
            (0.88, 0.07, 0.08), (0.94, 0.08, 0.09), (1.0, 0.05, 0.08)]
    sweep(m, [P(y, z) for y, _, z in prof], [r * L for _, r, _ in prof], "Paper", seg=12)
    axis = (M.to_3x3() @ Vector((0, 1, 0))).normalized()
    across = axis.cross(Vector((0, 0, 1))).normalized()
    for k in range(18):  # the bandages over its top (it lies in the coffin), a little crooked
        y = 0.06 + 0.05 * k
        (ya, ra, za), (yb, rb, zb) = next((p, q) for p, q in zip(prof, prof[1:]) if p[0] <= y <= q[0])
        f = (y - ya) / (yb - ya)
        r, z = ra + (rb - ra) * f, za + (zb - za) * f
        c, R = P(y, z), r * L * 0.98
        tilt = axis * (0.04 * L * math.sin(k * 2.1))
        pts = [c + across * (R * math.cos(a)) + Vector((0, 0, R * math.sin(a))) + tilt * math.cos(a)
               for a in [math.pi * (0.12 + 0.76 * j / 8) for j in range(9)]]
        for a, b in zip(pts, pts[1:]):
            m.rod(a, b, 0.05, "Sheet", seg=3)


def eg_door(wd, dec, wall, u_a, u_b, top, skip_b=False, depth_in=0.95):
    """An Egyptian doorway: jambs that also line the doorway through the wall (their faces 0.1
    inside the greybox's, so none is flush with it), a lintel through the wall (its soffit 0.1 under
    the greybox's), a cavetto cornice in painted stripes, the winged sun on the lintel. skip_b leaves
    out the jamb at u_b (the pyramid's tomb front stands there)."""
    axis = wall[0]
    n = wall_normal(wall)
    for u, s in ((u_a, -1), (u_b, 1)):
        if s > 0 and skip_b:
            continue
        lo_, hi_ = (u - 1.4, u + 0.1) if s < 0 else (u - 0.1, u + 1.4)
        c = wall_point(wall, (lo_ + hi_) / 2, top / 2 + 0.6, (1.0 - depth_in) / 2)
        wd.box(tuple(c), (hi_ - lo_, 1.0 + depth_in, top + 1.2) if axis == "x" else (1.0 + depth_in, hi_ - lo_, top + 1.2),
               "Travertine", bevel=0.05)
        glyph_column(dec, facing(tuple(wall_point(wall, (lo_ + hi_) / 2, 2.0, 1.0)), n), top - 4.0, 0.95, 50.0 + u)
    span_a, span_b = u_a - 1.4, (u_b + 0.35 if skip_b else u_b + 1.4)
    mid, L = (span_a + span_b) / 2, span_b - span_a
    z0, z1 = top - 0.1, top + 2.4
    c = wall_point(wall, mid, (z0 + z1) / 2, (1.1 - depth_in) / 2)
    wd.box(tuple(c), (L, 1.1 + depth_in, z1 - z0) if axis == "x" else (1.1 + depth_in, L, z1 - z0), "Travertine", bevel=0.05)
    f = 1.1
    prof = [(-depth_in, 0.0), (f, 0.0), (f + 0.1, 0.3), (f + 0.35, 0.85), (f + 0.7, 1.25), (f + 0.9, 1.45), (f + 0.9, 1.7), (-depth_in, 1.7)]
    ea, eb = span_a - 0.4, span_b + (0.0 if skip_b else 0.4)
    extrude_profile(wd, wall_point(wall, ea, z1, 0.0), wall_point(wall, eb, z1, 0.0), n, prof,
                    ("Lapis", "Ochre", "TileRed", "Ochre", "Faience", "Ochre"))
    dec.rod(wall_point(wall, ea, z1 + 0.05, f + 0.05), wall_point(wall, eb, z1 + 0.05, f + 0.05), 0.16, "Ochre", seg=8)
    winged_sun(dec, facing(tuple(wall_point(wall, (u_a + u_b) / 2, (z0 + z1) / 2, f)), n), min(L - 1.0, 11.0), 2.0)
    # a threshold stone through the doorway, standing a little over the floor flags
    c = wall_point(wall, (u_a + u_b) / 2, 0.12, (1.0 - depth_in) / 2)
    wd.box(tuple(c), (u_b - u_a - 0.2, 1.0 + depth_in, 0.24) if axis == "x" else (1.0 + depth_in, u_b - u_a - 0.2, 0.24), "Stone")


def sand_drift(m, c, rx, ry, h, seed, colour="Sand"):
    """A drift of sand: a low, lumpy mound, sunk half into the floor."""
    t = bmesh.new()
    bmesh.ops.create_uvsphere(t, u_segments=20, v_segments=8, radius=1.0)
    for v in t.verts:
        a = math.atan2(v.co.y, v.co.x)
        k = 1.0 + 0.18 * math.sin(3.1 * a + seed) + 0.1 * math.sin(5.3 * a + 2 * seed)
        v.co.x *= k
        v.co.y *= k
    m._commit(t, colour, Matrix.Translation((c[0], c[1], 0.05)) @ Matrix.Diagonal((rx, ry, h, 1)))


def build_egypt(coll, mat):
    EG_STOPS.clear()
    EG_LIGHTS.clear()
    W, D, H = 42.5, 27.5, 50.0
    IN = 0.5
    WI, DI = W - IN, D - IN
    DOOR = 24.0
    north = ("x", DI, -1, -WI, WI)
    south = ("x", -DI, 1, -WI, WI)
    west = ("y", -WI, 1, -DI, DI)
    east = ("y", WI, -1, -DI, DI)
    DT = (-25.0, -10.0)  # the Tomb Tunnel's doorway, south wall
    DE = (-4.5, 7.5)  # the doorway to the Dino Hall, east wall
    HE = (8.0, 20.0, 25.0, 33.4)  # the high opening onto the Dino Hall's balcony, off the summit
    walls = [(north, []), (south, [(DT[0], DT[1], 0, DOOR)]), (west, []), (east, [(DE[0], DE[1], 0, DOOR), HE])]

    def tucked(op):  # the bands end inside the jambs; a high opening's sill is under the summit's floor
        a, b, z0, z1 = op
        return (a - 0.3, b + 0.3, z0 - 0.1 if z0 > 0 else z0, z1)
    band_walls = [(wall, [tucked(op) for op in ops]) for wall, ops in walls]
    # the Great Stair: 21 steps, x -32.5..12.5, from the floor to the summit (+25), its flank at y 7.9
    SX0, SX1, SY0, NSTEP, TOP = -32.5, 12.5, 7.9, 21, 25.0
    TREAD = (SX1 - SX0) / NSTEP
    FX0, FX1 = SX1, WI  # the summit and its tomb front
    CRN = 40.6  # the tomb front's cornice stops short of the east doorway's lintel
    # where the wall lamps go (u, z) on each wall; glyph columns keep clear of them
    LAMPS = {"south": [(-36.0, 13.8), (3.0, 13.8), (33.0, 13.8), (-30.0, 31.0), (0.0, 31.0), (30.0, 31.0)],
             "west": [(-20.0, 13.8), (1.5, 13.8), (-14.0, 31.0), (14.0, 31.0)],
             "east": [(-16.0, 13.8), (-14.0, 31.0), (23.8, 32.0)],
             "north": [(-38.0, 13.8), (-24.0, 13.8), (-8.0, 33.0), (24.0, 32.0)]}
    WALLS = {"south": south, "west": west, "east": east, "north": north}

    # --- the walls: granite plinth, red dado, block borders, sandstone with columns of glyphs,
    #     a khekher frieze, a torus and cavetto cornice under the ceiling
    wd = Mesh("Egypt_Walls")
    fr = Mesh("Egypt_Frieze")
    gy = Mesh("Egypt_Glyphs")
    gh = Mesh("Egypt_GlyphsHigh")
    bd = Mesh("Egypt_Borders")
    # the sandstone walls are laid in blocks (2026-12-22, the user: the walls looked flat, "like
    # bricks... some detail is missing"): courses of blocks 0.14 proud of a darker mortar bed, so
    # the joints read; the glyph columns and the block borders stand on the blocks' faces
    bk = Mesh("Egypt_Blocks")
    bh = Mesh("Egypt_BlocksHigh")
    mo = Mesh("Egypt_Mortar")
    BLOCK = 0.34  # the blocks' face, out from the wall line
    BLOCK_COLS = ("Travertine", "Travertine", "Travertine", "Stone")
    ENDS = {"x": ("open", "open"), "y": ("concave", "concave")}  # the end walls stop at the long walls' blocks
    # where no block is ever seen: behind the summit and its tomb front, and behind each stair step
    HIDDEN = {north: [(FX0 - 0.3, WI, 0, TOP + 0.4)] + [(SX0 + (k - 1) * TREAD, SX0 + k * TREAD, 0, TOP * (k - 0.5) / NSTEP - 0.4)
                                                       for k in range(1, NSTEP + 1)],
              east: [(SY0 - 0.3, DI, 0, TOP + 0.4)]}
    STRIPES = ("Lapis", "Ochre", "TileRed", "Ochre", "Faience", "Ochre")
    for wall, ops in band_walls:
        axis, face, inward, u0, u1 = wall
        n = wall_normal(wall)
        wall_band(wd, wall, 0, 0.8, 0.4, "Slate", ops)
        wall_band(wd, wall, 0.8, 3.6, 0.22, "TileRed", ops)
        eg_border(bd, wall, 3.6, 4.3, 0.44, ops)
        wall_band(mo, wall, 4.3, 21.0, 0.2, "TravertineDark", ops)  # the mortar bed
        bops = ops + HIDDEN.get(wall, [])
        coursed(bk, wall, ENDS[axis], 4.3, 21.0, bops, 1.4, (2.6, 3.4, 3.0, 3.8, 2.2), BLOCK_COLS, 0.2, BLOCK - 0.2,
                21.0 + face, gap=0.1)
        eg_border(bd, wall, 21.0, 21.7, 0.44, ops)
        wall_band(mo, wall, 21.7, 43.0, 0.2, "TravertineDark", ops)
        coursed(bh, wall, ENDS[axis], 21.7, 43.0, bops, 1.42, (2.6, 3.4, 3.0, 3.8, 2.2), BLOCK_COLS, 0.2, BLOCK - 0.2,
                61.0 + face, gap=0.1)
        wall_band(wd, wall, 43.0, 45.0, 0.24, "Sand", ops)
        for pu0, pu1, z0, z1 in band_pieces(u0, u1, 43.0, 45.0, ops):  # the khekher frieze
            k_n = max(1, int((pu1 - pu0) / 0.95))
            step = (pu1 - pu0) / k_n
            Mf = wall_frame(wall, pu0, pu1, 43.0, 0.24)
            for k in range(k_n):
                K = Mf @ Matrix.Translation(((k + 0.5) * step, 0, 0.045))
                fr.blade([(-0.22, 0.15), (0.22, 0.15), (0.28, 1.05), (0.12, 1.25), (0.24, 1.45), (0.0, 1.85), (-0.24, 1.45),
                          (-0.12, 1.25), (-0.28, 1.05)], 0.08, ("Lapis", "TileRed", "Faience")[k % 3], K)
        wall_band(wd, wall, 45.0, 49.6, 0.2, "Travertine", ops)
        # the torus and the cavetto cornice; the long walls' stop where the end walls' run past them
        ea, eb = (u0 + 1.4, u1 - 1.4) if axis == "x" else (u0, u1)
        fr.rod(wall_point(wall, ea, 45.45, 0.38), wall_point(wall, eb, 45.45, 0.38), 0.2, "Ochre", seg=8)
        prof = [(0.0, 0.0), (0.35, 0.0), (0.45, 0.3), (0.7, 0.9), (1.05, 1.45), (1.2, 1.75), (1.2, 1.95), (0.0, 1.95)]
        extrude_profile(wd, wall_point(wall, ea, 45.65, 0.2), wall_point(wall, eb, 45.65, 0.2), n, prof, STRIPES)

    def columns_on(wname, spans, z0=5.2, h=14.8, seed=0.0, gap=2.2, w=1.4, m=None):
        """Columns of glyphs, about `gap` apart, along stretches of a wall, clear of its lamps."""
        wall = WALLS[wname]
        for k, (ua, ub) in enumerate(spans):
            k_n = max(1, int((ub - ua) / gap))
            step = (ub - ua) / k_n
            for j in range(k_n):
                u = ua + (j + 0.5) * step
                if any(abs(u - lu) < w / 2 + 1.2 and z0 - 3.5 < lz < z0 + h + 0.5 for lu, lz in LAMPS[wname]):
                    continue
                glyph_column(m or gy, facing(tuple(wall_point(wall, u, z0, BLOCK)), wall_normal(wall)), h, w, seed + 17 * k + j)
    columns_on("south", [(-41.0, -31.6), (-3.4, 8.0), (17.0, 41.0)], seed=1.0)
    columns_on("west", [(-26.0, -18.0), (-1.5, 6.5)], seed=40.0)
    columns_on("east", [(-26.0, -20.0), (-11.0, -6.6)], seed=70.0)
    columns_on("north", [(-41.0, -33.5)], seed=90.0)
    # high up, round the room: fewer, bigger glyphs (they are seen from far below)
    hi = dict(z0=29.0, h=12.5, gap=4.2, w=1.9, m=gh)
    columns_on("north", [(-30.0, 10.0)], seed=120.0, **hi)
    columns_on("south", [(-38.0, -23.5), (-11.5, 38.0)], seed=150.0, **hi)
    columns_on("west", [(-24.0, 24.0)], seed=180.0, **hi)
    columns_on("east", [(-24.0, -6.6)], seed=210.0, **hi)

    # --- the doorways: the Tomb Tunnel (south), the Dino Hall (east) and the high opening
    eg_door(wd, fr, south, DT[0], DT[1], DOOR, depth_in=0.9)
    eg_door(wd, fr, east, DE[0], DE[1], DOOR, skip_b=True)
    u0_, u1_, z0_, z1_ = HE
    for u, s in ((u0_, -1), (u1_, 1)):
        lo_, hi_ = (u - 1.1, u + 0.1) if s < 0 else (u - 0.1, u + 1.1)
        wd.box(tuple(wall_point(east, (lo_ + hi_) / 2, (z0_ + z1_) / 2 + 0.3, 0.025)), (1.95, hi_ - lo_, z1_ - z0_ + 0.6), "TravertineDark", bevel=0.05)
    wd.box(tuple(wall_point(east, (u0_ + u1_) / 2, z1_ + 0.25, 0.025)), (1.95, u1_ - u0_ + 2.4, 0.6), "TravertineDark", bevel=0.05)
    winged_sun(fr, facing(tuple(wall_point(east, (u0_ + u1_) / 2, z1_ + 1.9, 0.2)), wall_normal(east)), 12.0, 2.2)
    # its sill: a stone over the wall's top (the greybox's, white, showed through the opening)
    wd.box(tuple(wall_point(east, (u0_ + u1_) / 2, z0_ + 0.01, -0.5)), (1.0, u1_ - u0_ - 0.2, 0.22), "Stone")

    def wall_stops(wall, ops, top):
        axis, face, inward, u0, u1 = wall
        d = face + inward * 0.175
        for pu0, pu1, z0, z1 in band_pieces(u0, u1, 0, top, ops):
            c = ((pu0 + pu1) / 2, d, (z0 + z1) / 2) if axis == "x" else (d, (pu0 + pu1) / 2, (z0 + z1) / 2)
            eg_stop(c, (pu1 - pu0, 0.35, z1 - z0) if axis == "x" else (0.35, pu1 - pu0, z1 - z0))
    for wall, ops in walls:
        wall_stops(wall, ops, H)

    # --- the ceiling: lapis with gold stars, beams under it, a light well over the mummy
    cl = Mesh("Egypt_Ceiling")
    gl = Mesh("Egypt_Glass")
    MX, MY = -6.0, -10.0  # the mummy, and the well over it
    WX, WY = 5.5, 3.5  # the well's half size
    CZ = 49.6
    for (xa, xb, ya, yb) in ((-WI, WI, MY + WY, DI), (-WI, WI, -DI, MY - WY), (-WI, MX - WX, MY - WY, MY + WY),
                             (MX + WX, WI, MY - WY, MY + WY)):
        cl.box(((xa + xb) / 2, (ya + yb) / 2, CZ + 0.15), (xb - xa, yb - ya, 0.3), "Lapis")
        eg_stop(((xa + xb) / 2, (ya + yb) / 2, CZ + 0.1), (xb - xa, yb - ya, 0.2))
    BEAMS = (-34.0, -21.0, 9.0, 22.0, 35.0)
    for bx in BEAMS:
        cl.box((bx, 0, CZ - 0.6), (1.6, 2 * DI, 1.2), "TravertineDark")
    for y_ in (MY - WY - 0.8, MY + WY + 0.8):  # the well's frame
        cl.box((MX, y_, CZ - 0.6), (2 * WX + 3.2, 1.6, 1.2), "TravertineDark")
    for x_ in (MX - WX - 0.8, MX + WX + 0.8):
        cl.box((x_, MY, CZ - 0.6), (1.6, 2 * WY, 1.2), "TravertineDark")
    for i in range(-11, 12):  # five-pointed gold stars, clear of the beams and the well
        for j in range(-7, 8):
            sx_, sy_ = i * 3.6 + (1.8 if j % 2 else 0.0), j * 3.5
            if abs(sx_) > WI - 1.0 or abs(sy_) > DI - 1.0 or any(abs(sx_ - bx) < 1.6 for bx in BEAMS):
                continue
            if abs(sx_ - MX) < WX + 2.2 and abs(sy_ - MY) < WY + 2.2:
                continue
            Ms = Matrix.Translation((sx_, sy_, CZ - 0.035)) @ Matrix.Rotation(math.radians(180), 4, "X") @ \
                Matrix.Rotation(math.radians(_rnd(i, j, 5.0) * 72), 4, "Z")
            star4(cl, Ms, 0.42, "Gold", th=0.05, points=5)
    gl.box((MX, MY, CZ + 0.02), (2 * WX, 2 * WY, 0.06), "Moon")
    eg_stop((MX, MY, CZ), (2 * WX, 2 * WY, 0.1))
    for x_ in (MX - WX / 3, MX + WX / 3):  # its glazing bars
        cl.box((x_, MY, CZ - 0.12), (0.3, 2 * WY, 0.24), "Lead")
    cl.box((MX, MY, CZ - 0.12), (2 * WX, 0.3, 0.24), "Lead")

    # --- the floor: sandstone flags in courses (the joints are gaps over a dark bed), none under
    #     the pyramid; the sand drifts over it, and into the Tomb Tunnel
    fl = Mesh("Egypt_Floor")
    fl.box((0, 0, 0.03), (2 * WI, 2 * DI, 0.06), "Stone")
    T = 5.6
    for j in range(math.floor(-DI / T * 2), math.ceil(DI / T * 2)):
        ya, yb = max(-DI, j * T / 2), min(DI, (j + 1) * T / 2)
        if yb - ya < 0.3:
            continue
        off = (T / 2) * (j % 2)
        for i in range(-9, 10):
            xa, xb = max(-WI, i * T + off), min(WI, (i + 1) * T + off)
            if xb - xa < 0.3 or (ya > SY0 + 0.5 and xa > SX0 + 0.5):
                continue
            fl.box(((xa + xb) / 2, (ya + yb) / 2, 0.1), (xb - xa - 0.12, yb - ya - 0.12, 0.2), "SandDark" if _rnd(i, j, 4.0) > 0.25 else "Ochre")
    eg_stop((0, 0, 0.1), (2 * WI, 2 * DI, 0.2))
    sd = Mesh("Egypt_Sand")
    DRIFTS = [(-36.0, -22.0, 7.0, 4.5, 0.55, 1), (-17.5, -26.0, 9.5, 3.5, 0.5, 2), (-17.5, -30.0, 6.0, 3.0, 0.4, 3),
              (2.0, -23.0, 8.0, 4.0, 0.45, 4), (24.0, -22.5, 9.0, 4.5, 0.5, 5), (37.0, -14.0, 5.0, 8.0, 0.5, 6),
              (-38.0, -6.0, 4.5, 9.0, 0.55, 7), (-37.0, 14.0, 5.0, 7.0, 0.5, 8), (-30.0, 4.0, 7.0, 3.5, 0.45, 9),
              (-12.0, 4.5, 9.0, 3.0, 0.4, 10), (14.0, -6.0, 6.0, 4.5, 0.45, 11), (-24.0, -12.0, 4.0, 6.5, 0.4, 12),
              (6.0, -16.0, 4.0, 5.0, 0.35, 13), (30.0, 3.0, 8.0, 3.5, 0.4, 14), (-6.0, -1.5, 6.0, 3.0, 0.35, 15),
              (34.0, -5.0, 4.0, 3.0, 0.35, 16)]
    for x_, y_, rx, ry, h, s in DRIFTS:
        sand_drift(sd, (x_, y_), rx, ry, h, s * 1.7)
    for x_, y_, rx, ry, h, s in DRIFTS[::3]:  # darker ripples where the wind laid them
        sand_drift(sd, (x_ + rx * 0.25, y_ - ry * 0.2), rx * 0.45, ry * 0.4, h * 1.25, s * 2.3, colour="SandDark")
    # a rake left in the sand ("rake the sand")
    sd.rod((16.5, -9.0, 0.3), (19.0, -4.2, 3.2), 0.09, "Oak", seg=6)
    sd.box((16.3, -9.3, 0.25), (2.2, 0.25, 0.3), "Oak", rz=-28)
    for k in range(7):
        a_ = math.radians(-28)
        tx, ty = 16.3 + math.cos(a_) * (-0.95 + 0.32 * k), -9.3 + math.sin(a_) * (-0.95 + 0.32 * k)
        sd.rod((tx, ty, 0.25), (tx - 0.2, ty - 0.45, 0.05), 0.05, "Lead", seg=4)

    # --- the Great Stair: each step a block from the floor up, a worn tread on it; the flank's
    #     courses are blocks 0.4 deep with 0.06 joints showing the darker core behind them
    py = Mesh("Egypt_Pyramid")
    pd = Mesh("Egypt_PyramidDecor")
    CH = TOP / NSTEP  # a course is a step's rise
    for k in range(1, NSTEP + 1):
        xa, xb = SX0 + (k - 1) * TREAD, SX0 + k * TREAD
        top = TOP * (k - 0.5) / NSTEP
        py.box(((xa + xb) / 2, (SY0 + 0.4 + DI) / 2, (top - 0.12) / 2), (TREAD, DI - SY0 - 0.4, top - 0.12), "TravertineDark")
        py.box(((xa + xb) / 2 - 0.05, (SY0 - 0.1 + DI) / 2, top - 0.06), (TREAD + 0.1, DI - SY0 + 0.1, 0.12), "Stone")
        for j in range(k):
            z0 = j * CH
            last = (j + 1) * CH >= top - 0.12
            z1 = top - 0.12 if last else (j + 1) * CH - 0.06
            if z1 - z0 < 0.1:
                continue
            py.box(((xa + xb) / 2, SY0 + 0.2, (z0 + z1) / 2), (TREAD - 0.06, 0.4, z1 - z0), "Travertine" if _rnd(k, j, 9.0) > 0.2 else "Stone")
            if last:
                break
        eg_stop(((xa + xb) / 2, (SY0 + DI) / 2, top / 2), (TREAD, DI - SY0, top))
    lectern_sign(pd, SX0 - 2.5, 4.0, 180, "StairCard", ["THE GREAT STAIR", "MIND THE CAPSTONE"])
    # the summit's floor: flags with their joints inlaid, on a dark bed
    for i in range(6):
        xa, xb = FX0 + i * (FX1 - FX0) / 6, FX0 + (i + 1) * (FX1 - FX0) / 6
        for j, (ya, yb) in enumerate(((SY0 - 0.9, 14.5), (14.5, 20.9), (20.9, DI))):
            py.box(((xa + xb) / 2, (ya + yb) / 2, TOP - 0.06), (xb - xa - 0.1, yb - ya - 0.1, 0.12), "Stone" if (i + j) % 3 else "Travertine")
    py.box(((FX0 + FX1) / 2, (SY0 - 0.9 + DI) / 2, TOP - 0.15), (FX1 - FX0, DI - SY0 + 0.9, 0.06), "TravertineDark")
    eg_stop(((FX0 + FX1) / 2, (SY0 + DI) / 2, TOP / 2), (FX1 - FX0, DI - SY0, TOP))
    # the tomb front under it: a granite plinth, sandstone, the torus at its edge, the cornice
    py.box(((FX0 + FX1) / 2, SY0 + 0.0, 0.5), (FX1 - FX0, 0.8, 1.0), "Slate")
    mo.box(((FX0 + FX1) / 2, SY0 + 0.25, 11.6), (FX1 - FX0, 0.5, 21.2), "TravertineDark")
    FDX = (FX0 + FX1) / 2
    front = ("x", SY0, -1, FX0, FX1)  # its face, as a wall facing south
    coursed(bk, front, ("open", "open"), 1.0, 22.2, [(FDX - 5.1, FDX + 5.1, 0, 17.1)], 1.4, (2.6, 3.4, 3.0, 3.8, 2.2),
            BLOCK_COLS, 0.0, 0.14, 91.0, gap=0.1)
    pd.rod((FX0 + 0.15, SY0 - 0.05, 1.0), (FX0 + 0.15, SY0 - 0.05, 22.2), 0.22, "Ochre", seg=8)
    pd.rod((FX0 + 0.15, SY0 - 0.05, 22.2), (CRN - 0.1, SY0 - 0.05, 22.2), 0.22, "Ochre", seg=8)
    prof = [(-0.4, 0.0), (0.25, 0.0), (0.35, 0.3), (0.55, 0.9), (0.8, 1.5), (0.95, 1.9), (0.95, 2.62), (-0.4, 2.62)]
    extrude_profile(py, (FX0, SY0, 22.2), (CRN, SY0, 22.2), (0, -1, 0), prof, STRIPES)
    eg_stop(((FX0 + CRN) / 2, SY0 - 0.45, 23.5), (CRN - FX0, 0.9, 2.6))
    # the parapet of rearing cobras along the summit's edge (the greybox rail is its collision)
    py.box(((FX0 + CRN) / 2, 7.5, TOP + 0.6), (CRN - FX0, 0.6, 1.2), "Travertine", bevel=0.04)
    py.box(((FX0 + CRN) / 2, 7.5, TOP + 1.27), (CRN - FX0 + 0.1, 0.7, 0.14), "Gold")
    for k in range(int((CRN - FX0) / 0.9)):
        x_ = FX0 + 0.45 + k * 0.9
        pd.rod((x_, 7.5, TOP + 1.3), (x_, 7.42, TOP + 2.0), 0.13, "Gold", seg=6, r2=0.1)
        pd.sphere((x_, 7.4, TOP + 2.12), 0.17, "Gold", seg=8, sz=1.2)  # the hood
        pd.sphere((x_, 7.26, TOP + 2.2), 0.06, "TileRed", seg=5)  # its sun
    eg_stop(((FX0 + CRN) / 2, 7.5, TOP + 1.25), (CRN - FX0, 0.7, 2.5))
    # the false door: frames stepping in to a dark door that is not a door, a drum roll over it
    for (xa, xb, za, zb, dy, col) in ((FDX - 5.0, FDX - 3.0, 1.0, 15.0, 0.35, "Travertine"), (FDX + 3.0, FDX + 5.0, 1.0, 15.0, 0.35, "Travertine"),
                                      (FDX - 5.0, FDX + 5.0, 15.0, 17.0, 0.35, "Travertine"),
                                      (FDX - 3.0, FDX - 2.0, 1.0, 13.5, 0.2, "TravertineDark"), (FDX + 2.0, FDX + 3.0, 1.0, 13.5, 0.2, "TravertineDark"),
                                      (FDX - 3.0, FDX + 3.0, 13.5, 15.0, 0.2, "TravertineDark"), (FDX - 2.0, FDX + 2.0, 1.0, 11.9, 0.1, "Black")):
        py.box(((xa + xb) / 2, SY0 - dy / 2, (za + zb) / 2), (xb - xa, dy, zb - za), col)
    pd.cyl((FDX, SY0 - 0.3, 12.7), 0.5, 4.0, "Ochre", seg=12, axis="X")  # the drum roll
    for sx in (-1, 1):
        glyph_column(pd, facing((FDX + sx * 4.0, SY0 - 0.35, 2.0), (0, -1, 0)), 12.5, 1.5, 300.0 + sx)
    Mo = facing((FDX, SY0 - 0.35, 15.3), (0, -1, 0))
    for k in range(4):
        glyph(pd, Mo @ Matrix.Translation((-3.3 + k * 2.2, 0.85, 0)), GLYPHS[(k * 5) % len(GLYPHS)], 1.2, "Lapis")
    winged_sun(pd, facing((FDX, SY0 - 0.19, 19.4), (0, -1, 0)), 13.0, 2.6)
    for x_ in (FX0 + 2.5, FX0 + 5.0, FX1 - 5.6, FX1 - 3.1):
        glyph_column(pd, facing((x_, SY0 - 0.19, 6.5), (0, -1, 0)), 13.5, 1.6, 400.0 + x_)
    # the capstone, gilded, knocked crooked in the summit's far corner ("straighten the pyramid")
    so = Mesh("Egypt_Solid")
    so.box((36.5, 23.5, TOP + 0.4), (5.0, 5.0, 0.8), "Slate", bevel=0.06)
    cap = Matrix.Translation((36.8, 23.3, TOP + 0.8)) @ Matrix.Rotation(math.radians(9), 4, "X") @ \
        Matrix.Rotation(math.radians(14), 4, "Y") @ Matrix.Rotation(math.radians(31), 4, "Z")
    t = bmesh.new()
    bmesh.ops.create_cone(t, cap_ends=True, cap_tris=False, segments=4, radius1=2.4, radius2=0.0, depth=3.4)
    so._commit(t, "Gold", cap @ Matrix.Translation((0, 0, 1.7)) @ Matrix.Rotation(math.radians(45), 4, "Z"))
    eg_stop((36.5, 23.5, TOP + 2.0), (5.0, 5.0, 4.0))
    lectern_sign(pd, 31.0, 23.5, 90, "CapstoneCard", ["THE CAPSTONE", "IT WAS STRAIGHT THIS MORNING"], z0=TOP)

    # --- the jackals on their shrines before the tomb front
    ex = Mesh("Egypt_Exhibits")
    for jx in (FX0 + 5.0, FX1 - 5.0):
        so.box((jx, 4.75, 0.25), (3.2, 5.6, 0.5), "TravertineDark", bevel=0.04)  # its sledge
        so.box((jx, 4.75, 1.3), (2.8, 5.2, 1.6), "Black")
        so.box((jx, 4.75, 2.2), (2.9, 5.3, 0.2), "Gold")
        so.box((jx, 4.75, 2.45), (2.8, 5.2, 0.3), "Black")
        for k in range(5):  # gilded djed pillars and ankhs along its sides
            for sx in (-1, 1):
                glyph(ex, facing((jx + sx * 1.4, 2.65 + k * 1.05, 1.12), (sx, 0, 0)), ("djed", "ankh")[k % 2], 0.75, "Gold")
        jackal(so, Matrix.Translation((jx, 5.0, 2.6)))
        eg_stop((jx, 4.75, 2.0), (3.2, 5.6, 4.0))
    lectern_sign(ex, FDX, 2.2, 180, "TombCard", ["THE FALSE DOOR", "THE DEAD USE IT. YOU CAN'T."])

    # --- papyrus columns round the mummy, carrying a frame of beams under the light well
    CT = 44.5
    cp = Mesh("Egypt_ColumnPaint")
    for cx_, cy_ in ((-20.0, -1.0), (8.0, -1.0), (-20.0, -19.0), (8.0, -19.0)):
        papyrus_column(so, cp, cx_, cy_, CT)
    for y_ in (-1.0, -19.0):
        cl.box((-6.0, y_, CT + 1.0), (30.6, 2.4, 2.0), "TravertineDark", bevel=0.05)
        for side in (-1, 1):  # glyphs along the architrave's faces
            Mb = facing((-6.0, y_ + side * 1.2, CT + 1.0), (0, side, 0))
            for k in range(9):
                glyph(gh, Mb @ Matrix.Translation((-13.6 + k * 3.4, 0, 0)), GLYPHS[(k * (5 + side) + int(y_)) % len(GLYPHS)], 1.3, "Lapis")
    for x_ in (-20.0, 8.0):
        cl.box((x_, -10.0, CT + 1.0), (2.4, 15.6, 2.0), "TravertineDark", bevel=0.05)

    # --- the sneezing mummy: an open coffin on a lion bier, its lid standing behind it, on a dais
    #     under the moonlight; velvet ropes round it
    so.box((MX, MY, 0.3), (13.0, 7.0, 0.6), "Slate", bevel=0.05)
    so.box((MX, MY, 0.75), (12.4, 6.4, 0.3), "Travertine")
    eg_stop((MX, MY, 0.45), (13.0, 7.0, 0.9))
    BT = 3.3  # the bier's top
    lion_bed(so, ex, MX - 4.2, MX + 4.2, MY - 0.5, 2.8, BT)
    trough = Matrix.Translation((MX + 3.6, MY - 0.5, BT)) @ Matrix.Rotation(math.radians(90), 4, "Z")  # its head to the west
    tp = [(0.0, 0.32), (0.08, 0.45), (0.45, 0.6), (0.75, 0.78), (0.86, 0.8), (0.97, 0.66), (1.0, 0.4)]
    sweep(so, [tuple(trough @ Vector((0, f * 7.2, 0.3))) for f, _ in tp], [w * 1.25 for _, w in tp], "Lapis", seg=16)
    mummy(ex, trough @ Matrix.Translation((0, 0.25, 0.62)), 6.7)
    for dx, dy, dz, r in ((0.0, 0.0, 0.0, 0.26), (0.25, 0.15, 0.22, 0.2), (-0.2, 0.25, 0.35, 0.17), (0.1, -0.2, 0.5, 0.14)):
        ex.sphere((MX - 3.0 + dx, MY - 0.5 + dy, BT + 2.0 + dz), r, "Paper", seg=8)  # the sneeze: a puff of linen dust
    so.box((MX, MY + 2.6, 0.95), (3.0, 1.4, 0.4), "Slate", bevel=0.05)  # the lid's stand
    lid = Matrix.Translation((MX, MY + 2.9, 1.15)) @ Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1))) @ \
        Matrix.Rotation(math.radians(-8), 4, "X")
    anthropoid(so, ex, lid, 7.4)
    eg_stop((MX, MY + 2.4, 4.5), (3.0, 2.0, 8.0))
    rr = Mesh("Egypt_Ropes")
    RX0, RX1, RY0, RY1 = MX - 7.5, MX + 7.5, MY - 5.0, MY + 5.0
    posts = [(RX0, RY0), (MX, RY0), (RX1, RY0), (RX1, MY), (RX1, RY1), (MX, RY1), (RX0, RY1), (RX0, MY)]
    for p in posts:
        stanchion(rr, *p)
    for a, b in zip(posts, posts[1:] + posts[:1]):
        rope(rr, (a[0], a[1], 2.95), (b[0], b[1], 2.95))
    lectern_sign(ex, MX + 3.0, RY0 - 1.4, 180, "MummyCard", ["THE SNEEZING MUMMY", "BLESS HIM"])
    gw = Mesh("Egypt_LampGlow")
    LAMPGLOW["mesh"] = gw
    dc = Mesh("Egypt_Lamps")
    for lx in (RX0 - 1.6, RX1 + 1.6):  # alabaster lamps on bronze tripods at the head and foot
        for k in range(3):
            a_ = 2 * math.pi * k / 3 + 0.4
            dc.rod((lx + 0.7 * math.cos(a_), MY + 0.7 * math.sin(a_), 0.0), (lx + 0.18 * math.cos(a_), MY + 0.18 * math.sin(a_), 4.2),
                   0.07, "Brass", seg=5)
        dc.torus((lx, MY, 2.0), 0.46, 0.05, "Brass", axis="Z", seg=12, ring=4)
        lathe(dc, (lx, MY, 4.1), [(0.0, 0.0), (0.25, 0.02), (0.55, 0.25), (0.62, 0.45), (0.0, 0.45)], "Brass", seg=14)
        lathe(gw, (lx, MY, 4.5), [(0.0, -0.02), (0.5, 0.0), (0.56, 0.12), (0.3, 0.55), (0.0, 0.95)], "Cream", seg=12)
        EG_LIGHTS.append(("Glow", (lx, MY, 4.9)))

    # --- the granite sarcophagus, its lid pushed a little open
    SXc, SYc = 23.0, -14.0
    so.box((SXc, SYc, 0.3), (10.6, 5.6, 0.6), "TravertineDark", bevel=0.05)
    so.box((SXc, SYc, 2.15), (9.6, 4.6, 3.1), "Slate", bevel=0.05)
    so.box((SXc + 0.7, SYc - 0.25, 4.1), (9.8, 4.8, 0.8), "SlateLight", rz=7, bevel=0.08)
    for sx in (-1, 1):  # gilded glyphs along it, between gilded lines
        Ms = facing((SXc, SYc + sx * 2.3, 1.0), (0, sx, 0))
        for k in range(7):
            glyph(ex, Ms @ Matrix.Translation((-3.9 + k * 1.3, 1.1, 0)), GLYPHS[(k * 3 + (sx > 0)) % len(GLYPHS)], 0.95, "Gold")
        for zz in (0.85, 3.45):
            ex.rod((SXc - 4.8, SYc + sx * 2.33, zz), (SXc + 4.8, SYc + sx * 2.33, zz), 0.05, "Gold", seg=5)
        ex.blade(circle(0.7, 16), 0.06, "Gold", facing((SXc + sx * 4.8, SYc, 2.2), (sx, 0, 0)) @ Matrix.Translation((0, 0, 0.04)))
    eg_stop((SXc, SYc, 2.2), (10.6, 5.6, 4.4))
    lectern_sign(ex, SXc - 6.5, SYc - 4.0, 200, "SarcCard", ["A GRANITE SARCOPHAGUS", "THE LID WAS SHUT YESTERDAY"])

    # --- obelisks either side of the Tomb Tunnel, glyphs down each face
    for ox in (DT[0] - 4.6, DT[1] + 4.6):
        oy = -DI + 2.6
        so.box((ox, oy, 0.6), (3.4, 3.4, 1.2), "Slate", bevel=0.06)
        so.box((ox, oy, 1.45), (2.8, 2.8, 0.5), "Travertine", bevel=0.04)
        t = bmesh.new()
        bmesh.ops.create_cone(t, cap_ends=True, cap_tris=False, segments=4, radius1=1.06, radius2=0.74, depth=16.0)
        so._commit(t, "RuneStone", Matrix.Translation((ox, oy, 9.7)) @ Matrix.Rotation(math.radians(45), 4, "Z"))
        t = bmesh.new()
        bmesh.ops.create_cone(t, cap_ends=True, cap_tris=False, segments=4, radius1=0.74, radius2=0.0, depth=1.5)
        so._commit(t, "Gold", Matrix.Translation((ox, oy, 18.45)) @ Matrix.Rotation(math.radians(45), 4, "Z"))
        lean = (1.06 - 0.74) / math.sqrt(2) / 16.0  # each face leans in this much per stud
        for f in range(3):  # not the face against the wall
            a_ = math.pi / 2 * f
            nrm = Vector((math.cos(a_), math.sin(a_), 0.0))
            o = Vector((ox, oy, 2.4)) + nrm * (1.06 / math.sqrt(2) - lean * 0.7)
            Mf = axes_frame(o, Vector((0, 0, 1)).cross(nrm), Vector((0, 0, 1)) - nrm * lean)
            glyph_column(ex, Mf, 13.5, 0.9, 500.0 + ox + f, colour="Gold", frame="Gold")
        eg_stop((ox, oy, 9.6), (3.4, 3.4, 19.2))

    def wall_sign(wall, u, z, key, words, w):
        M = facing(tuple(wall_point(wall, u, z, 0.4)), wall_normal(wall))
        obox(wd, M, (0, 0, 0.0), (w + 0.6, 1.5, 0.3), "Travertine", bevel=0.05)
        obox(ex, M, (0, 0, 0.18), (w + 0.2, 1.1, 0.06), "Ink")
        sign_face(key, words, tuple(M @ Vector((0, 0, 0.22))), tuple(wall_normal(wall)), (0, 0, 1), w, 1.0, "card")
    wall_sign(south, (DT[0] + DT[1]) / 2, DOOR + 5.2, "TunnelSign", ["TO THE TOMBS"], 8.6)
    wall_sign(east, (DE[0] + DE[1]) / 2 - 0.8, DOOR + 6.0, "HallSign", ["ANCIENT EGYPT"], 9.0)

    # --- the weighing of the heart: a long papyrus in a frame on the west wall
    pM = facing(tuple(wall_point(west, -10.0, 9.6, 0.45)), wall_normal(west))
    paint = chart_frame(wd, ex, pM, 14.0, 4.6, back="Paper")

    def pp(x, y, z=0.0):
        return paint @ Vector((x, y, z))

    def on_paint(x, y):
        return paint @ Matrix.Translation((x, y, 0.04))
    ex.rod(pp(0, -1.9), pp(0, 1.2), 0.07, "Black", seg=5)  # the balance
    ex.rod(pp(-1.6, 1.05), pp(1.6, 1.25), 0.06, "Black", seg=5)
    for bx_, by_ in ((-1.6, 1.05), (1.6, 1.25)):
        for sx in (-0.45, 0.45):
            ex.rod(pp(bx_, by_), pp(bx_ + sx, by_ - 1.3), 0.03, "Black", seg=4)
        ex.blade([(-0.55, 0.0), (0.55, 0.0), (0.35, -0.25), (-0.35, -0.25)], 0.06, "Gold", on_paint(bx_, by_ - 1.3))
    ex.blade([(0, 0), (0.22, 0.1), (0.25, 0.4), (0.1, 0.52), (-0.1, 0.52), (-0.25, 0.4), (-0.22, 0.1)], 0.06, "TileRed",
             on_paint(-1.6, -0.25))  # the heart, in its pan
    ex.blade([(-0.05, 0), (0.05, 0), (0.18, 0.9), (0.08, 1.05), (-0.12, 0.6)], 0.06, "Faience", on_paint(1.6, -0.05))  # the feather
    fig = [(-0.3, -2.1), (0.3, -2.1), (0.35, -0.6), (0.5, 0.4), (0.3, 0.9), (0.2, 1.3), (0.55, 1.5), (0.3, 1.7), (0.1, 2.05), (0.0, 1.7),
           (-0.25, 1.55), (-0.3, 0.9), (-0.5, 0.4), (-0.35, -0.6)]
    ex.blade(fig, 0.06, "Black", on_paint(-3.6, 0))  # the jackal-headed weigher
    ex.blade([(-x, y) for x, y in fig][::-1], 0.06, "Lapis", on_paint(3.6, 0))  # the scribe
    for sx, seed in ((-1, 600.0), (1, 610.0)):
        for k in range(3):
            glyph_column(ex, paint @ Matrix.Translation((sx * (5.0 + 0.75 * k), -2.0, 0)), 4.0, 0.7, seed + k, colour="Black", frame="TileRed")
    plaque(wd, ex, pM, -3.6, "HeartPlaque", "THE WEIGHING OF THE HEART (SKELETONS EXEMPT)", w=9.0)

    # --- behind the pyramid's foot: the canopic jars in a case, a dark statue in the corner
    back = wall_case(so, ex, gl, west, 17.0, 6.6, 3.6, 1.8)
    fwd = (back.to_3x3() @ Vector((0, 0, 1))).normalized()
    side = (back.to_3x3() @ Vector((1, 0, 0))).normalized()
    for k, head in enumerate(("man", "baboon", "jackal", "falcon")):
        J = back @ Matrix.Translation((-2.25 + k * 1.5, 1.35, 0.85)) @ Matrix.Rotation(math.radians(-90), 4, "X")
        lathe(ex, (0, 0, 0), [(0.0, 0.0), (0.3, 0.0), (0.42, 0.35), (0.48, 0.9), (0.36, 1.25), (0.3, 1.3), (0.0, 1.3)], "Marble", seg=14, M=J)
        hc = J @ Vector((0, 0, 1.55))
        ex.sphere(tuple(hc), 0.3, "Black" if head == "jackal" else "Ochre", seg=10)
        if head == "man":
            ex.sphere(tuple(hc + Vector((0, 0, 0.08)) - fwd * 0.04), 0.33, "Lapis", seg=10, sz=0.8)
        elif head == "baboon":
            ex.rod(hc, hc + fwd * 0.3, 0.16, "Ochre", seg=6, r2=0.08)
        elif head == "jackal":
            ex.rod(hc, hc + fwd * 0.42, 0.12, "Black", seg=6, r2=0.05)
            for s_ in (-1, 1):
                ex.rod(hc + side * s_ * 0.14, hc + side * s_ * 0.16 + Vector((0, 0, 0.42)), 0.07, "Black", seg=4, r2=0.01)
        else:
            ex.rod(hc + fwd * 0.2, hc + fwd * 0.38 - Vector((0, 0, 0.12)), 0.08, "Gold", seg=5, r2=0.01)
    plaque(wd, ex, facing(tuple(wall_point(west, 17.0, 6.3, 0.35)), wall_normal(west)), 0.0, "CanopicPlaque",
           "CANOPIC JARS (ORGANS NOT INCLUDED)", w=7.0)
    stx, sty = -38.6, 24.0  # a mummiform king in black granite, the crook and flail in gold
    sf = Vector((1, -1, 0)).normalized()
    sl = Vector((-sf.y, sf.x, 0))
    so.box((stx, sty, 0.5), (2.8, 2.8, 1.0), "Slate", bevel=0.05)
    lathe(so, (stx, sty, 1.0), [(0.0, 0.0), (0.75, 0.0), (0.7, 0.6), (0.8, 2.6), (0.95, 4.4), (1.05, 5.4), (0.85, 5.9), (0.45, 6.1), (0.0, 6.1)],
          "Slate", seg=16)
    so.sphere((stx, sty, 7.6), 0.62, "Slate", seg=12, sz=1.15)
    so.cyl((stx, sty, 8.55), 0.55, 1.4, "Slate", seg=12, r2=0.32)  # the tall crown
    so.sphere((stx, sty, 9.3), 0.33, "Slate", seg=8)
    for s_ in (-1, 1):
        so.rod(Vector((stx, sty, 6.3)) + sl * s_ * 0.8 + sf * 0.3, Vector((stx, sty, 5.6)) - sl * s_ * 0.3 + sf * 0.9, 0.2, "Slate", seg=6)
        ex.sphere(tuple(Vector((stx, sty, 7.7)) + sf * 0.58 + sl * 0.2 * s_), 0.06, "Gold", seg=6)
    ex.rod(Vector((stx, sty, 4.6)) + sf * 0.95, Vector((stx, sty, 7.3)) + sf * 0.95 + sl * 0.3, 0.06, "Gold", seg=5)
    ex.rod(Vector((stx, sty, 4.6)) + sf * 0.98, Vector((stx, sty, 7.0)) + sf * 0.98 - sl * 0.35, 0.06, "Gold", seg=5)
    eg_stop((stx, sty, 4.8), (2.8, 2.8, 9.6))
    lectern_sign(ex, -35.0, 19.5, 225, "StatueCard", ["A KING, PROBABLY", "DO NOT MAKE EYE CONTACT"])

    # --- the museum's brass wall lamps, their shades glowing
    for wname, spots in LAMPS.items():
        wall = WALLS[wname]
        axis, face, inward = wall[0], wall[1], wall[2]
        for u, z in spots:
            if axis == "x":
                y_ = face + inward * 0.45
                wall_lamp(dc, u, y_, z, inward)
                EG_LIGHTS.append(("Glow", (u, y_ + inward * 1.2, z + 1.75)))
            else:
                x_ = face + inward * 0.45
                wall_lamp_x(dc, x_, u, z, inward)
                EG_LIGHTS.append(("Glow", (x_ + inward * 1.2, u, z + 1.75)))
    LAMPGLOW.clear()

    objs = [m_.finish(coll, mat) for m_ in (wd, mo, bk, bh, fr, bd, gy, gh, cl, gl, fl, sd, py, pd, so, ex, cp, rr, gw, dc)]
    anchor = Mesh("Egypt_Anchor")
    anchor.box((0, 0, 0), (0.2, 0.2, 0.2), "Ink")
    objs.append(anchor.finish(coll, mat))
    return objs


# ------------------------------------------------------------------ THE CAFE (2026-11-24)
# (the user, 2026-11-25, after a Victorian tea room: "just make it a simple cafeteria styled one
# with benches and tables and some stuff the killer can hide behind"; the giant milk bottle and the
# milk/pancake/broth props are dropped)
# The museum's cafeteria at night: a steel serving line along the north wall, long tables with
# fixed benches in rows, a drop ceiling with fluorescent panels, a tiled dado under institutional
# green walls. COVER for the killer (a skeleton stands ~7.8): the serving line (walk behind it),
# a planter-topped divider between the middle rows, a tray-and-bin island on the Tomb Tunnel /
# Roman Baths route, vending machines standing off the walls, a tall tray-return rack; everything
# that hides you is at least 8.5 tall.
# Plan box (40, 230, 272, 100) -> 136 x 50 studs, ceiling 24. Blender x = (px-176)/2,
# y = -(py-280)/2. Walls (inner faces): north y 24.5, south y -24.5, west x -67.5, east x 67.5.
# Doorways (from the greybox, all the full 24 high): the Tomb Tunnel, north wall x -40.5..-25.5;
# the Roman Baths, south wall x -33.5..-22.5; the Long Gallery, east wall y -4..8.
# Paint is never laid flat on another face: tiles and strips stand proud as boxes, colours meet
# edge to edge.
CAFE = {
    "box": (40, 230, 272, 100), "ceiling": 24,
    "candles": [(-56.0, 0.0, 14.0), (0.0, -4.0, 14.0), (30.0, 10.0, 14.0), (58.0, 0.0, 14.0)],
}
CF_STOPS = []
CF_LIGHTS = []


def cf_stop(c, s):
    CF_STOPS.append({"at": [round(v, 3) for v in c], "size": [round(v, 3) for v in s]})


def bench_table(so, ex, x, y, L=12.0, seed=0):
    """A cafeteria table with a fixed bench along each side, on a steel frame (runs along x)."""
    so.box((x, y, 2.95), (L, 3.2, 0.2), "Cream", bevel=0.06)  # the laminate top
    so.box((x, y, 2.8), (L - 0.2, 3.0, 0.12), "Lead")
    for s in (-1, 1):
        so.box((x, y + s * 2.6, 1.75), (L, 1.2, 0.18), "Teal", bevel=0.05)  # the benches
        so.box((x, y + s * 2.6, 1.6), (L - 0.2, 1.0, 0.12), "Lead")
    for k in (-1, 1):  # the frames: a foot, a post under the top, arms out to the benches
        fx = x + k * (L / 2 - 1.2)
        so.box((fx, y, 0.28), (0.5, 6.0, 0.16), "Lead")
        so.box((fx, y, 1.56), (0.3, 0.3, 2.4), "Lead")
        so.box((fx, y, 1.45), (0.25, 6.0, 0.2), "Lead")
        for s in (-1, 1):
            so.box((fx, y + s * 2.6, 0.95), (0.25, 0.25, 1.18), "Lead")
    # on the table: napkins and a cruet in the middle, a tray or two left behind
    ex.box((x, y, 3.3), (0.7, 0.45, 0.5), "Lead", bevel=0.04)
    ex.box((x, y, 3.31), (0.5, 0.5, 0.36), "Paper")  # the napkins, under the dispenser's top
    for s in (-1, 1):
        ex.cyl((x + 0.6 * s, y, 3.27), 0.13, 0.45, "Ivory" if s < 0 else "Black", seg=8)
    if seed % 2 == 0:
        tx = x - L * 0.3
        ex.box((tx, y - 0.6, 3.1), (2.2, 1.5, 0.1), "CardBlue" if seed % 4 else "Teal", bevel=0.03)
        ex.cyl((tx - 0.3, y - 0.6, 3.19), 0.5, 0.06, "Ivory", seg=14)
        ex.cyl((tx + 0.65, y - 0.4, 3.36), 0.18, 0.4, "Sheet", seg=10, r2=0.22)
    if seed % 3 == 1:
        tx = x + L * 0.28
        ex.box((tx, y + 0.5, 3.1), (2.2, 1.5, 0.1), "CardRed", bevel=0.03)
        ex.cyl((tx + 0.2, y + 0.5, 3.19), 0.5, 0.06, "Ivory", seg=14)


def vending_machine(so, gl, ex, x, y, face_deg, kind=0):
    """A tall vending machine, its front facing face_deg (0 = +y): a cabinet with a recessed,
    glazed window of snack rows on the left and the keypad column on the right."""
    M = Matrix.Translation((x, y, 0)) @ Matrix.Rotation(math.radians(face_deg), 4, "Z")
    body = ("CardRed", "CardBlue", "BankerGreen")[kind % 3]
    obox(so, M, (0, -0.25, 4.7), (4.0, 2.5, 9.0), body, bevel=0.1)  # the cabinet, its front at 1.0
    obox(so, M, (0, 0, 0.1), (3.8, 2.8, 0.2), "Black")  # the kick plate
    # the front frame round the window (x -1.9..0.85, z 2.6..8.4)
    obox(so, M, (1.45, 1.25, 4.7), (1.1, 0.5, 9.0), body, bevel=0.05)  # the keypad column
    obox(so, M, (-0.5, 1.25, 1.45), (2.9, 0.5, 2.3), body, bevel=0.05)  # under the window
    obox(so, M, (-0.5, 1.25, 8.8), (2.9, 0.5, 0.8), body, bevel=0.05)  # over it
    obox(so, M, (-1.95, 1.25, 5.5), (0.1, 0.5, 5.8), body)  # its left edge
    obox(ex, M, (-0.53, 1.05, 5.5), (2.7, 0.1, 5.8), "Black")  # the dark back of the recess
    for r in range(5):  # rows of snacks on spiral shelves
        z = 3.1 + r * 1.1
        obox(ex, M, (-0.53, 1.3, z - 0.32), (2.7, 0.4, 0.06), "Lead")
        for c in range(5):
            col = ("Ochre", "CardYellow", "TileRed", "Teal", "Paper", "CardGreen")[(r * 5 + c + kind) % 6]
            obox(ex, M, (-1.6 + c * 0.53, 1.32, z), (0.42, 0.3, 0.55), col)
    obox(gl, M, (-0.53, 1.55, 5.5), (2.75, 0.06, 5.85), "Glass")
    for k in range(9):  # the keypad and the coin slot
        obox(ex, M, (1.3 + (k % 3) * 0.17, 1.53, 6.6 - (k // 3) * 0.3), (0.12, 0.06, 0.2), "Ivory")
    obox(ex, M, (1.45, 1.53, 5.4), (0.35, 0.06, 0.5), "Lead")
    obox(ex, M, (-0.5, 1.53, 1.5), (2.4, 0.06, 0.8), "Black")  # the pick-up flap
    obox(so, M, (0, 1.55, 8.85), (3.6, 0.1, 0.55), "Paper")  # the lit header


def build_cafe(coll, mat):
    CF_STOPS.clear()
    CF_LIGHTS.clear()
    W, D, H = 68.0, 25.0, 24.0
    IN = 0.5
    WI, DI = W - IN, D - IN
    CEIL = 23.7  # the drop ceiling's face (the greybox roof is at 24)
    north = ("x", DI, -1, -WI, WI)
    south = ("x", -DI, 1, -WI, WI)
    west = ("y", -WI, 1, -DI, DI)
    east = ("y", WI, -1, -DI, DI)
    DN, DS, DE = (-40.5, -25.5), (-33.5, -22.5), (-4.0, 8.0)
    walls = [(north, [(DN[0], DN[1], 0, H)]), (south, [(DS[0], DS[1], 0, H)]), (west, []), (east, [(DE[0], DE[1], 0, H)])]

    def tucked(op):  # the bands end inside the doorway linings
        a, b, z0, z1 = op
        return (a - 0.3, b + 0.3, z0, z1)
    band_walls = [(wall, [tucked(op) for op in ops]) for wall, ops in walls]

    def cband(m, wall, a, b, depth, colour, ops):
        """A wall band; on the end walls it stops at the long walls' bands (same depth), so no two
        bands share a face in the corners."""
        if wall[0] == "y":
            wall = (wall[0], wall[1], wall[2], wall[3] + depth, wall[4] - depth)
        wall_band(m, wall, a, b, depth, colour, ops)
    LX0, LX1 = -14.0, 36.0  # the serving line along the north wall
    COLS = [(x, y) for x in (-45.0, -15.0, 15.0, 45.0) for y in (-9.5, 9.5)]

    # --- the walls: a slate skirting, a dado of cream tiles with a teal stripe, a steel capping
    #     rail, institutional green paint above, a plain cornice
    wd = Mesh("Cafe_Walls")
    tl = Mesh("Cafe_Tiles")
    gl = Mesh("Cafe_Glass")
    for wall, ops in band_walls:
        axis, face, inward, u0, u1 = wall
        cband(wd, wall, 0, 0.5, 0.38, "Slate", ops)
        cband(tl, wall, 0.5, 6.0, 0.2, "Black", ops)  # the grout behind the tiles
        tu0, tu1 = (u0 + 0.4, u1 - 0.4) if axis == "y" else (u0, u1)
        for row in range(6):
            z0 = 0.54 + row * 0.91
            u = tu0 + (0.5 if row % 2 else 0.0)
            pieces = [(tu0, u)] if u > tu0 else []
            while u < tu1 - 0.05:
                pieces.append((u, min(u + 1.0, tu1)))
                u += 1.0
            for k, (ua, ub) in enumerate(pieces):
                for o in ops:
                    if ua < o[0] < ub:
                        ub = o[0]
                    elif ua < o[1] < ub:
                        ua = o[1]
                    elif o[0] <= ua and ub <= o[1]:
                        ub = ua
                if ub - ua < 0.3:
                    continue
                p = wall_point(wall, (ua + ub) / 2, z0 + 0.43, 0.26)
                size = (ub - ua - 0.07, 0.12, 0.84) if axis == "x" else (0.12, ub - ua - 0.07, 0.84)
                tl.box(tuple(p), size, "Teal" if row == 4 else ("Paper" if _rnd(k, row, face) > 0.06 else "ClockFace"))
        cband(wd, wall, 6.0, 6.35, 0.42, "Lead", ops)
        cband(wd, wall, 6.35, 21.9, 0.25, "Wallpaper", ops)
        cband(wd, wall, 21.9, 22.8, 0.45, "WallpaperDark", ops)
        cband(wd, wall, 22.8, CEIL + 0.1, 0.7, "ClockFace", ops)
    # the doorways: painted linings through the wall (their faces 0.1 inside the greybox's), a
    # lintel band under the ceiling, a steel kick plate at the foot
    for wall, (u_a, u_b) in ((north, DN), (south, DS), (east, DE)):
        axis = wall[0]
        for u, s in ((u_a, -1), (u_b, 1)):
            lo_, hi_ = (u - 1.2, u + 0.1) if s < 0 else (u - 0.1, u + 1.2)
            c = wall_point(wall, (lo_ + hi_) / 2, CEIL / 2, 0.025)
            wd.box(tuple(c), (hi_ - lo_, 1.95, CEIL) if axis == "x" else (1.95, hi_ - lo_, CEIL), "WallpaperDark", bevel=0.04)
            c = wall_point(wall, (lo_ + hi_) / 2, 0.45, 0.075)
            wd.box(tuple(c), (hi_ - lo_ + 0.1, 2.05, 0.9) if axis == "x" else (2.05, hi_ - lo_ + 0.1, 0.9), "Lead", bevel=0.04)
        c = wall_point(wall, (u_a + u_b) / 2, 22.6, 0.025)
        L = u_b - u_a + 2.1
        wd.box(tuple(c), (L, 1.9, 2.2) if axis == "x" else (1.9, L, 2.2), "WallpaperDark", bevel=0.04)
        wd.box(tuple(wall_point(wall, (u_a + u_b) / 2, 0.12, 0.0)), (u_b - u_a - 0.2, 1.0, 0.24) if axis == "x" else (1.0, u_b - u_a - 0.2, 0.24),
               "Slate")  # the threshold
    for wall, ops in walls:  # the walls' light stops, doorways open
        axis, face, inward, u0, u1 = wall
        d = face + inward * 0.175
        for pu0, pu1, z0, z1 in band_pieces(u0, u1, 0, H, ops):
            cf_stop(((pu0 + pu1) / 2, d, (z0 + z1) / 2) if axis == "x" else (d, (pu0 + pu1) / 2, (z0 + z1) / 2),
                    (pu1 - pu0, 0.35, z1 - z0) if axis == "x" else (0.35, pu1 - pu0, z1 - z0))

    # --- the drop ceiling: square panels in a steel grid, fluorescent light panels in rows (they
    #     all glow; one in four casts light, so the room stays as dark as the others)
    cl = Mesh("Cafe_Ceiling")
    gw = Mesh("Cafe_LampGlow")
    cl.box((0, 0, CEIL + 0.12), (2 * WI, 2 * DI, 0.24), "Lead")
    G = 3.0
    nx_, ny_ = int(2 * WI // G), int(2 * DI // G)
    gx0, gy0 = -nx_ * G / 2, -ny_ * G / 2
    for i in range(nx_):
        for j in range(ny_):
            xc, yc = gx0 + (i + 0.5) * G, gy0 + (j + 0.5) * G
            if i % 4 == 2 and j % 3 == 1:
                cl.box((xc, yc, CEIL - 0.04), (G - 0.12, G - 0.12, 0.08), "Ivory")  # the fixture's frame
                gw.box((xc, yc, CEIL - 0.12), (G - 0.6, G * 0.62, 0.08), "Cream")  # the diffuser (glows)
                if i % 8 == 2 and j % 6 == 4:
                    CF_LIGHTS.append(("Panel", (xc, yc, CEIL - 0.6)))
            else:
                cl.box((xc, yc, CEIL - 0.04), (G - 0.12, G - 0.12, 0.08), "ClockFace" if _rnd(i, j, 3) > 0.04 else "Cream")
    for s in (-1, 1):  # the plain strips round the grid, out to the cornice
        w_ = DI - abs(gy0)
        if w_ > 0.05:
            cl.box((0, s * (abs(gy0) + w_ / 2), CEIL - 0.04), (2 * WI - 1.4, w_, 0.08), "ClockFace")
        w_ = WI - abs(gx0)
        if w_ > 0.05:
            cl.box((s * (abs(gx0) + w_ / 2), 0, CEIL - 0.04), (w_, 2 * abs(gy0), 0.08), "ClockFace")
    cf_stop((0, 0, CEIL - 0.13), (2 * WI, 2 * DI, 0.1))

    # --- the floor: big vinyl tiles in cream and teal, a slate border
    fl = Mesh("Cafe_Floor")
    fl.box((0, 0, 0.03), (2 * WI, 2 * DI, 0.06), "Black")
    B = 1.4
    for sx0, sx1, sy0, sy1 in ((-WI, WI, DI - B, DI), (-WI, WI, -DI, -DI + B), (-WI, -WI + B, -DI + B, DI - B), (WI - B, WI, -DI + B, DI - B)):
        fl.box(((sx0 + sx1) / 2, (sy0 + sy1) / 2, 0.1), (sx1 - sx0 - 0.08, sy1 - sy0 - 0.08, 0.2), "Slate")
    T = 3.0
    x0, y0 = -WI + B, -DI + B
    nx, ny = int(round(2 * (WI - B) / T)), int(round(2 * (DI - B) / T))
    tx, ty = 2 * (WI - B) / nx, 2 * (DI - B) / ny
    for i in range(nx):
        for j in range(ny):
            fl.box((x0 + (i + 0.5) * tx, y0 + (j + 0.5) * ty, 0.1), (tx - 0.08, ty - 0.08, 0.2), "Teal" if (i + j) % 2 else "Cream")
    cf_stop((0, 0, 0.1), (2 * WI, 2 * DI, 0.2))

    # --- the columns: plain square piers in green paint, steel corner guards, a slate foot
    so = Mesh("Cafe_Solid")
    ex = Mesh("Cafe_Exhibits")
    for x, y in COLS:
        so.box((x, y, 0.45), (2.4, 2.4, 0.9), "Slate", bevel=0.06)
        so.box((x, y, 11.75), (2.0, 2.0, 21.7), "Wallpaper", bevel=0.05)
        for sx in (-1, 1):
            for sy in (-1, 1):
                so.box((x + sx * 0.98, y + sy * 0.98, 3.4), (0.16, 0.16, 5.0), "Lead")
        so.box((x, y, 22.9), (2.6, 2.6, 0.7), "ClockFace", bevel=0.05)

    # --- the serving line: a steel counter, a tray slide, food wells, a glass sneeze guard; behind
    #     it the kitchen wall: steel cabinets, shelves of dishes, a shuttered hatch
    CY0, CY1 = 14.4, 17.6
    so.box(((LX0 + LX1) / 2, (CY0 + CY1) / 2, 1.95), (LX1 - LX0, CY1 - CY0, 3.3), "Sheet", bevel=0.05)
    so.box(((LX0 + LX1) / 2, (CY0 + CY1) / 2, 0.15), (LX1 - LX0 - 0.3, CY1 - CY0 - 0.3, 0.3), "Black")  # the toe kick
    so.box(((LX0 + LX1) / 2, (CY0 + CY1) / 2, 3.72), (LX1 - LX0 + 0.3, CY1 - CY0 + 0.2, 0.24), "SheetShade", bevel=0.04)
    for k in range(3):  # the tray slide: three rails on brackets in front
        so.rod((LX0 + 0.2, CY0 - 0.55 - k * 0.3, 3.3), (LX1 - 0.2, CY0 - 0.55 - k * 0.3, 3.3), 0.06, "Lead", seg=6)
    for xx in [LX0 + 0.5 + k * 5.0 for k in range(int((LX1 - LX0) / 5.0) + 1)]:
        so.box((min(xx, LX1 - 0.5), CY0 - 0.6, 3.17), (0.15, 1.3, 0.12), "Lead")
    n = int((LX1 - LX0) / 2.5)
    step = (LX1 - LX0) / n
    for k in range(n):  # panel seams down the front
        so.box((LX0 + (k + 0.5) * step, CY0 - 0.04, 1.95), (step - 0.25, 0.1, 2.5), "SheetShade")
    for k in range(8):  # the food wells, lids closed for the night
        xc = LX0 + 3.0 + k * 3.3
        ex.box((xc, (CY0 + CY1) / 2, 3.88), (2.8, 2.2, 0.08), "Lead")
        ex.box((xc, (CY0 + CY1) / 2, 3.96), (2.5, 1.9, 0.08), "SheetShade", bevel=0.03)
        ex.box((xc, (CY0 + CY1) / 2 - 0.6, 4.04), (0.5, 0.12, 0.08), "Black")
    for xx in [LX0 + 0.6 + k * ((LX1 - LX0 - 1.2) / 6) for k in range(7)]:
        so.rod((xx, CY0 + 0.4, 3.84), (xx, CY0 + 0.4, 6.4), 0.08, "Lead", seg=6)
    gl.box(((LX0 + LX1) / 2, CY0 + 0.95, 6.1), (LX1 - LX0 - 1.0, 1.6, 0.06), "Glass", rx=-22)
    so.rod((LX0 + 0.6, CY0 + 0.4, 6.4), (LX1 - 0.6, CY0 + 0.4, 6.4), 0.07, "Lead", seg=6)
    so.box((LX1 - 2.0, 16.4, 4.45), (1.8, 1.4, 1.2), "Black", bevel=0.06)  # the till
    so.box((LX1 - 2.0, 16.5, 5.25), (1.2, 0.5, 0.4), "Lead", bevel=0.04)
    for k in range(12):  # a stack of trays at the start of the line
        ex.box((LX0 + 1.6, 16.0, 3.9 + k * 0.12), (2.2, 1.6, 0.1), ("CardBlue", "Teal", "CardRed")[k % 3], bevel=0.02)
    KY0 = 21.6
    so.box(((LX0 + LX1) / 2, (KY0 + DI) / 2, 1.9), (LX1 - LX0, DI - KY0, 3.8), "Sheet", bevel=0.04)
    so.box(((LX0 + LX1) / 2, (KY0 + DI) / 2 - 0.1, 3.9), (LX1 - LX0 + 0.2, DI - KY0 + 0.2, 0.2), "SheetShade")
    n = int((LX1 - LX0) / 3.0)
    step = (LX1 - LX0) / n
    for k in range(n):
        xc = LX0 + (k + 0.5) * step
        ex.box((xc, KY0 - 0.05, 1.9), (step - 0.3, 0.1, 3.2), "SheetShade", bevel=0.02)
        ex.box((xc + step * 0.3, KY0 - 0.15, 2.6), (0.12, 0.1, 0.8), "Lead")
    HX = 10.0  # the hatch to the kitchen: a dark opening, a steel frame, the roller shutter half down
    so.box((HX, DI - 0.2, 8.6), (12.0, 0.4, 9.2), "Black")
    for s in (-1, 1):
        so.box((HX + s * 6.2, DI - 0.45, 8.6), (0.5, 0.5, 9.4), "Lead")
    so.box((HX, DI - 0.5, 13.3), (12.9, 0.6, 0.5), "Lead")
    for k in range(10):
        so.box((HX, DI - 0.5, 12.8 - k * 0.42), (11.8, 0.12, 0.38), "SheetShade")
    so.box((HX, DI - 0.55, 8.6), (11.8, 0.14, 0.2), "Lead")
    for sx0, sx1 in ((LX0 + 0.5, HX - 7.0), (HX + 7.0, LX1 - 0.5)):  # open shelves either side
        for zz in (6.0, 8.2, 10.4):
            so.box(((sx0 + sx1) / 2, DI - 0.68, zz), (sx1 - sx0, 1.16, 0.14), "Sheet")
            x_ = sx0 + 0.7
            k = 0
            while x_ < sx1 - 0.6:
                k += 1
                kind = int(_rnd(k, zz, sx0) * 3)
                if kind == 0:
                    for j in range(5):
                        ex.cyl((x_, DI - 0.75, zz + 0.1 + j * 0.07), 0.5, 0.05, "Ivory", seg=14)
                    x_ += 1.3
                elif kind == 1:
                    for j in range(3):
                        ex.cyl((x_, DI - 0.75, zz + 0.2 + j * 0.24), 0.2, 0.22, "Ivory", seg=8, r2=0.25)
                    x_ += 0.75
                else:
                    ex.cyl((x_, DI - 0.75, zz + 0.52), 0.3, 0.9, "Sheet", seg=10)
                    ex.cyl((x_, DI - 0.75, zz + 1.03), 0.32, 0.12, "Lead", seg=10)
                    x_ += 0.85
        for xx in (sx0 - 0.1, sx1 + 0.1):
            so.box((xx, DI - 0.7, 8.2), (0.2, 1.2, 4.6), "Lead")
    sM = facing((HX, DI - 0.75, 15.6), (0, -1, 0))  # the CAFETERIA sign over the hatch
    obox(wd, sM, (0, 0, 0), (16.0, 2.4, 0.3), "Lead", bevel=0.06)
    obox(wd, sM, (0, 0, 0.17), (15.4, 1.9, 0.06), "Paper")
    sign_face("CafeSign", ["CAFETERIA"], tuple(sM @ Vector((0, 0, 0.22))), (0, -1, 0), (0, 0, 1), 14.6, 1.6, "paper")

    # --- the tables with their benches, in rows
    tables = [(-55.0, -17.0), (-55.0, -6.0), (-55.0, 5.0), (-55.0, 16.0),
              (-6.0, -18.0), (-6.0, -2.5), (26.0, -18.0), (26.0, -2.5),
              (55.0, -18.0), (55.0, -9.0), (55.0, 15.0)]
    for k, (x, y) in enumerate(tables):
        bench_table(so, ex, x, y, seed=k)

    # --- cover: a planter-topped divider between the middle rows
    DY = -10.25
    for DX0, DX1 in ((-12.0, 13.2), (16.8, 32.0)):
        so.box(((DX0 + DX1) / 2, DY, 0.3), (DX1 - DX0 + 0.3, 1.3, 0.6), "Slate", bevel=0.04)
        so.box(((DX0 + DX1) / 2, DY, 3.9), (DX1 - DX0, 0.9, 6.6), "Wallpaper")
        nt = int(DX1 - DX0)
        tw = (DX1 - DX0) / nt
        for k in range(nt):  # tiled faces, the same tiles as the dado
            xc = DX0 + (k + 0.5) * tw
            for s_ in (-1, 1):
                for r in range(5):
                    tl.box((xc, DY + s_ * 0.51, 1.1 + r * 1.0), (tw - 0.08, 0.12, 0.9), "Teal" if r == 4 else "Paper")
        so.box(((DX0 + DX1) / 2, DY, 7.6), (DX1 - DX0 + 0.4, 1.6, 0.8), "Walnut", bevel=0.06)  # the planter trough
        so.box(((DX0 + DX1) / 2, DY, 8.03), (DX1 - DX0 - 0.2, 1.2, 0.06), "CoirDark")  # the soil
        for k in range(int((DX1 - DX0) / 1.6)):  # the plants: leafy stems standing up out of it
            px = DX0 + 0.8 + k * 1.6 + 0.4 * (_rnd(k, 50, DX0) - 0.5)
            for j in range(4):
                a = 2 * math.pi * j / 4 + k * 0.9
                h = 1.6 + 1.6 * _rnd(k, j, 51 + DX0)
                base = Vector((px + 0.15 * math.cos(a), DY + 0.15 * math.sin(a), 8.05))
                top = base + Vector((0.35 * math.cos(a), 0.3 * math.sin(a), h))
                so.rod(base, top, 0.05, "LeafDark", seg=4, r2=0.03)
                for q, t in enumerate((0.55, 1.0)):
                    p_ = base.lerp(top, t)
                    for side in (-1, 1):
                        ang = math.degrees(a) + side * (55 + 25 * _rnd(k, j, q))
                        leaf(so, tuple(p_), ang, 1.1 + 0.4 * t, 0.5, -15 + 40 * _rnd(k, j, q + side),
                             "Leaf" if (j + q) % 2 else "LeafDark")
        cf_stop(((DX0 + DX1) / 2, DY, 4.25), (DX1 - DX0, 1.6, 8.5))

    # --- cover: the tray-and-bin island on the Tomb Tunnel / Baths route
    IX, IY = -31.0, 3.0
    so.box((IX, IY, 4.4), (7.0, 1.2, 8.8), "Wallpaper", bevel=0.05)  # the backboard
    so.box((IX, IY, 8.95), (7.4, 1.5, 0.3), "Lead", bevel=0.04)
    for s in (-1, 1):
        so.box((IX, IY + s * 1.6, 1.8), (7.0, 2.0, 3.6), "Sheet", bevel=0.05)  # bins and a tray shelf both sides
        so.box((IX, IY + s * 1.6, 3.72), (7.2, 2.2, 0.24), "SheetShade")
        for k, col in enumerate(("Teal", "CardBlue", "Slate")):
            bx = IX - 2.3 + k * 2.3
            so.box((bx, IY + s * 2.64, 2.0), (1.9, 0.1, 2.6), "Lead")
            so.box((bx, IY + s * 2.72, 3.0), (1.2, 0.08, 0.3), "Black")  # the bin's mouth
            ex.box((bx, IY + s * 2.72, 2.0), (1.2, 0.08, 0.5), col)
        for k in range(6):
            ex.box((IX + 2.0, IY + s * 1.6, 3.9 + k * 0.12), (2.2, 1.6, 0.1), ("CardRed", "Teal", "CardBlue")[k % 3], bevel=0.02)
    nM = facing((IX, IY - 0.6, 6.6), (0, -1, 0))
    obox(ex, nM, (0, 0, 0.03), (4.4, 1.6, 0.06), "Paper")
    sign_face("TraySign", ["PLEASE CLEAR", "YOUR TRAY"], tuple(nM @ Vector((0, 0, 0.07))), (0, -1, 0), (0, 0, 1), 4.0, 1.3, "paper")

    # --- cover: vending machines standing a stud off the walls
    vending_machine(so, gl, ex, 34.5, -DI + 2.5, 0, kind=0)
    vending_machine(so, gl, ex, 39.0, -DI + 2.5, 0, kind=1)
    vending_machine(so, gl, ex, -WI + 2.5, -14.0, -90, kind=2)
    RX, RY = 42.0, 20.5  # the tall tray-return rack past the serving line's east end
    for sx in (-1, 1):
        for sy in (-1, 1):
            so.box((RX + sx * 1.9, RY + sy * 1.2, 4.6), (0.2, 0.2, 9.0), "Lead")
            so.cyl((RX + sx * 1.9, RY + sy * 1.2, 0.2), 0.22, 0.25, "Black", seg=8, axis="Y")
    for k in range(10):
        z = 0.8 + k * 0.85
        so.box((RX, RY, z), (3.9, 2.5, 0.08), "Lead")
        if _rnd(k, 60) > 0.35:
            ex.box((RX, RY, z + 0.09), (2.2, 1.6, 0.1), ("CardBlue", "Teal", "CardRed")[k % 3], bevel=0.02)
            if _rnd(k, 61) > 0.5:
                ex.cyl((RX - 0.4, RY, z + 0.17), 0.45, 0.06, "Ivory", seg=12)
    so.box((RX, RY, 9.2), (4.1, 2.7, 0.2), "Lead")

    # --- odds and ends: a wall clock, a notice board, a mop bucket and a wet-floor sign
    ckM = facing(tuple(wall_point(west, 4.0, 14.0, 0.45)), wall_normal(west))
    wd.blade(circle(2.1, 36), 0.35, "Lead", ckM)
    ex.blade(circle(1.85, 36), 0.06, "Paper", ckM @ Matrix.Translation((0, 0, 0.2)))
    for k in range(12):
        a = math.pi / 2 - 2 * math.pi * k / 12
        ex.rod(ckM @ Vector((math.cos(a) * 1.65, math.sin(a) * 1.65, 0.25)), ckM @ Vector((math.cos(a) * 1.35, math.sin(a) * 1.35, 0.25)),
               0.05, "Black", seg=4)
    ex.blade([(-0.08, -0.15), (0.08, -0.15), (0.04, 1.0), (-0.04, 1.0)], 0.04, "Black", ckM @ Matrix.Translation((0, 0, 0.28)))
    ex.blade([(-0.06, -0.2), (0.06, -0.2), (0.03, 1.5), (-0.03, 1.5)], 0.04, "Black", ckM @ Matrix.Translation((0, 0, 0.33)))
    bM = facing(tuple(wall_point(south, -50.0, 12.5, 0.45)), wall_normal(south))  # the notice board
    obox(wd, bM, (0, 0, 0), (8.0, 5.0, 0.3), "Walnut", bevel=0.06)
    obox(ex, bM, (0, 0, 0.17), (7.4, 4.4, 0.06), "Coir")
    for k in range(9):
        px, py = -2.8 + (k % 4) * 1.85 + 0.3 * _rnd(k, 70), 1.2 - (k // 4) * 1.6 + 0.3 * _rnd(k, 71)
        P = bM @ Matrix.Translation((px, py, 0.22 + 0.012 * k)) @ Matrix.Rotation((_rnd(k, 72) - 0.5) * 0.3, 4, "Z")
        obox(ex, P, (0, 0, 0), (1.3, 1.1, 0.02), ("Paper", "Ivory", "CardYellow")[k % 3])
        ex.sphere(tuple(P @ Vector((0, 0.42, 0.04))), 0.06, ("CardRed", "CardBlue")[k % 2], seg=6)
    MX, MY = -22.5, -6.5  # the mop bucket and the yellow A-frame sign
    so.box((MX, MY, 0.95), (1.6, 1.2, 1.4), "CardYellow", bevel=0.08)
    ex.box((MX, MY, 1.69), (1.3, 0.9, 0.06), "BathWater")
    for k in range(4):
        so.cyl((MX + (k % 2 - 0.5) * 1.3, MY + (k // 2 - 0.5) * 0.9, 0.12), 0.14, 0.24, "Black", seg=8)
    so.rod((MX + 0.3, MY, 1.0), (MX + 1.2, MY + 0.3, 6.8), 0.07, "Walnut", seg=6)
    ex.cyl((MX + 0.3, MY, 1.3), 0.4, 0.5, "Paper", seg=10)
    for s in (-1, 1):  # the wet-floor sign: two boards leaning together
        Ma = Matrix.Translation((MX + 3.2, MY + s * 0.45, 0.0)) @ Matrix.Rotation(math.radians(s * 12), 4, "X")
        obox(so, Ma, (0, 0, 1.4), (1.6, 0.08, 2.8), "CardYellow", bevel=0.03)
        if s < 0:
            sc = Ma @ Vector((0, -0.07, 1.6))
            sn = (Ma.to_3x3() @ Vector((0, -1, 0))).normalized()
            su = (Ma.to_3x3() @ Vector((0, 0, 1))).normalized()
            sign_face("WetFloor", ["CAUTION", "WET FLOOR"], tuple(sc), tuple(sn), tuple(su), 1.3, 1.6, "paper")

    # --- plain cafeteria posters along the walls (the user, 2026-11-25: "just normal", no gallery posters)
    def poster(wall, u, key, title, bg, style, icon):
        M = facing(tuple(wall_point(wall, u, 13.0, 0.3)), wall_normal(wall))
        obox(wd, M, (0, 0, 0.05), (5.6, 7.6, 0.1), "Lead", bevel=0.03)
        obox(ex, M, (0, 0, 0.12), (5.2, 7.2, 0.04), bg)
        P = M @ Matrix.Translation((0, -0.7, 0.14))
        if icon == "soup":  # a bowl of soup, steam curling up
            ex.blade([(math.cos(t) * 2.0, math.sin(t) * 1.3) for t in [math.pi * (1 + j / 14) for j in range(15)]], 0.04, "Ivory", P)
            ex.blade([(-2.0, 0.0), (2.0, 0.0), (2.0, 0.25), (-2.0, 0.25)], 0.04, "Ochre", P @ Matrix.Translation((0, 0, 0.05)))
            for k in range(3):
                pts = [(-0.8 + k * 0.8 + 0.25 * math.sin(j * 1.2), 0.6 + j * 0.35) for j in range(6)]
                for p_, q_ in zip(pts, pts[1:]):
                    ex.rod(P @ Vector((p_[0], p_[1], 0.05)), P @ Vector((q_[0], q_[1], 0.05)), 0.07, "Paper", seg=4)
        elif icon == "tap":  # a tap and three drops of water
            ex.blade([(-1.8, 1.0), (0.6, 1.0), (0.6, 0.4), (-1.8, 0.4)], 0.04, "Sheet", P)
            ex.blade([(0.2, 0.4), (0.8, 0.4), (0.8, -0.2), (0.2, -0.2)], 0.04, "Sheet", P)
            ex.blade([(-0.9, 1.0), (-0.5, 1.0), (-0.5, 1.8), (-0.9, 1.8)], 0.04, "SheetShade", P)
            ex.blade([(-1.4, 1.8), (0.0, 1.8), (0.0, 2.1), (-1.4, 2.1)], 0.04, "SheetShade", P)
            drop = [(0.0, 0.32)] + [(math.cos(t) * 0.2, math.sin(t) * 0.2) for t in [math.pi * (1.25 - 1.5 * j / 10) for j in range(11)]]
            for k in range(3):
                ex.blade(drop, 0.04, "CardBlue", P @ Matrix.Translation((0.5, -0.7 - k * 0.75, 0)))
        elif icon == "bread":  # a loaf with slashes across its crust
            ex.blade([(math.cos(t) * 2.1, math.sin(t) * (1.1 if math.sin(t) > 0 else 0.3)) for t in [2 * math.pi * j / 24 for j in range(24)]],
                     0.04, "Ochre", P)
            for k in range(4):
                ex.rod(P @ Vector((-1.2 + k * 0.8, 0.2, 0.05)), P @ Vector((-0.8 + k * 0.8, 0.8, 0.05)), 0.07, "CoirDark", seg=4)
        elif icon == "plate":  # a plate between a knife and a fork
            ex.blade(circle(1.4, 24), 0.04, "Ivory", P)
            ex.blade(circle(0.95, 24), 0.04, "Paper", P @ Matrix.Translation((0, 0, 0.05)))
            ex.blade([(-1.95, -1.4), (-1.75, -1.4), (-1.75, 0.6), (-1.95, 0.6)], 0.04, "Sheet", P)
            for k in range(3):
                ex.blade([(-2.05 + k * 0.15, 0.6), (-1.98 + k * 0.15, 0.6), (-1.98 + k * 0.15, 1.5), (-2.05 + k * 0.15, 1.5)], 0.04, "Sheet", P)
            ex.blade([(1.75, -1.4), (1.95, -1.4), (1.95, 1.0), (1.85, 1.5), (1.75, 1.0)], 0.04, "Sheet", P)
        elif icon == "coffee":  # a cup on a saucer, steam rising
            ex.blade([(-1.5, -1.5), (-1.3, -1.7), (1.3, -1.7), (1.5, -1.5)], 0.04, "Ivory", P)
            ex.blade([(-1.0, -1.45), (1.0, -1.45), (1.2, 0.6), (-1.2, 0.6)], 0.04, "Ivory", P)
            ex.blade([(-1.0, 0.35), (1.0, 0.35), (1.05, 0.55), (-1.05, 0.55)], 0.04, "Pot", P @ Matrix.Translation((0, 0, 0.05)))
            ex.blade([(1.15, 0.2), (1.75, 0.0), (1.75, -0.7), (1.05, -0.9), (1.08, -0.6), (1.45, -0.5), (1.45, -0.15), (1.12, -0.05)],
                     0.04, "Ivory", P @ Matrix.Translation((0, 0, 0.05)))
            for k in range(2):
                pts = [(-0.4 + k * 0.8 + 0.25 * math.sin(j * 1.3 + k), 0.9 + j * 0.35) for j in range(5)]
                for p_, q_ in zip(pts, pts[1:]):
                    ex.rod(P @ Vector((p_[0], p_[1], 0.05)), P @ Vector((q_[0], q_[1], 0.05)), 0.07, "Paper", seg=4)
        elif icon == "arrow":  # a big arrow along the queue
            ex.blade([(-2.0, -0.45), (0.6, -0.45), (0.6, -1.3), (2.1, 0.0), (0.6, 1.3), (0.6, 0.45), (-2.0, 0.45)], 0.04, "Ivory", P)
        elif icon == "cupcake":  # a cupcake: a pleated case, swirled icing, a cherry (no stars on a
            # plain field: the user, 2026-11-25, a gold star on red "kind of looks like a flag")
            ex.blade([(-1.3, 0.0), (1.3, 0.0), (0.95, -1.9), (-0.95, -1.9)], 0.04, "Ochre", P)
            for k in range(6):
                x_ = -1.05 + k * 0.42
                ex.rod(P @ Vector((x_, -0.1, 0.05)), P @ Vector((x_ * 0.75, -1.8, 0.05)), 0.05, "CoirDark", seg=4)
            for r_, y_ in ((1.45, 0.45), (1.1, 1.05), (0.7, 1.55)):
                ex.blade([(math.cos(t) * r_, y_ + math.sin(t) * 0.42) for t in [2 * math.pi * j / 18 for j in range(18)]], 0.04, "Ivory",
                         P @ Matrix.Translation((0, 0, 0.05 + 0.03 * y_)))
            ex.blade(circle(0.32, 12), 0.04, "CardRed", P @ Matrix.Translation((0, 2.05, 0.12)))
            ex.rod(P @ Vector((0.05, 2.3, 0.12)), P @ Vector((0.35, 2.8, 0.12)), 0.04, "WalnutDark", seg=4)
        elif icon == "apple":  # a red apple with a stem and a leaf
            ex.blade([(math.cos(t) * 1.6 * (1 - 0.12 * math.cos(2 * t)) * (0.92 if math.sin(t) > 0 else 1.0),
                       math.sin(t) * 1.5 - 0.25 * max(0.0, math.sin(t)) ** 8) for t in [2 * math.pi * j / 28 for j in range(28)]],
                     0.04, "CardRed", P)
            ex.rod(P @ Vector((0, 1.2, 0.05)), P @ Vector((0.2, 2.0, 0.05)), 0.07, "WalnutDark", seg=4)
            leaf(ex, tuple(P @ Vector((0.15, 1.7, 0.06))), 0, 0.9, 0.45, 0, "Leaf")
            ex.blade(circle(0.28, 10), 0.04, "Paper", P @ Matrix.Translation((-0.6, 0.5, 0.05)))  # its shine
        sign_face(key, [title], tuple(M @ Vector((0, 2.8, 0.15))), tuple(wall_normal(wall)), (0, 0, 1), 4.8, 1.2, style)
    poster(south, -60.0, "PosterSoup", "HOT SOUP", "TileRed", "card", "soup")
    poster(south, -8.0, "PosterHands", "WASH YOUR HANDS", "CardBlue", "card", "tap")
    poster(south, 12.0, "PosterBread", "FRESH BREAD", "BankerGreen", "card", "bread")
    poster(south, 55.0, "PosterSpecial", "TODAY'S SPECIAL", "Ink", "card", "plate")
    poster(north, -56.0, "PosterCoffee", "COFFEE", "Walnut", "card", "coffee")
    poster(north, 56.0, "PosterApple", "AN APPLE A DAY", "Paper", "paper", "apple")
    poster(west, 17.0, "PosterQueue", "PLEASE QUEUE HERE", "Teal", "card", "arrow")
    poster(east, -15.0, "PosterThanks", "THANK YOU, COME AGAIN", "Teal", "card", "cupcake")

    objs = [m_.finish(coll, mat) for m_ in (wd, tl, cl, gl, fl, so, ex, gw)]
    anchor = Mesh("Cafe_Anchor")
    anchor.box((0, 0, 0), (0.2, 0.2, 0.2), "Ink")
    objs.append(anchor.finish(coll, mat))
    return objs


# ------------------------------------------------------------------ THE STOREROOM (2026-11-25)
# The museum's back storeroom, the one dead end (the user, 2026-11-25: "just a nice room with mops
# stuff like that", and picked "janitor + crates" and a CCTV desk): concrete-block walls, a bare
# concrete ceiling with steel beams, pipes and caged bulbs, rows of steel shelving and crate stacks
# on pallets the killer can hide behind (8.5+ tall), the janitor's corner (slop sink, mops, a cart),
# and the security desk with a bank of CCTV monitors, one per room (the live head counts on them
# are coded later; STORE_SCREENS records where each screen is).
STOREROOM = {
    "box": (356, 230, 94, 90), "ceiling": 24,
    "candles": [(-16.0, 1.0, 19.0), (-1.0, 9.0, 19.0), (-1.0, -9.0, 19.0), (17.0, -12.0, 19.0), (16.0, 9.0, 19.0)],
}
ST_STOPS = []
ST_LIGHTS = []
STORE_SCREENS = []  # (room, centre, normal, size) of each CCTV screen, for the code that fills them


def st_stop(c, s):
    ST_STOPS.append({"at": [round(v, 3) for v in c], "size": [round(v, 3) for v in s]})


def shelf_run(so, ex, x, y0, y1, seed, H=9.6, Dp=3.0):
    """A row of steel storage shelving running along y (both faces used), a steel back panel down
    its middle, its shelves stocked with boxes, cleaning bottles, paint tins and toilet rolls."""
    L = y1 - y0
    nb = max(1, round(L / 4.4))
    bay = L / nb
    ym = (y0 + y1) / 2
    for k in range(nb + 1):
        yk = y0 + k * bay
        for s in (-1, 1):
            so.box((x + s * (Dp / 2 - 0.12), yk, H / 2), (0.24, 0.25, H), "Lead")
            so.box((x + s * (Dp / 2 - 0.12), yk, 0.06), (0.5, 0.5, 0.12), "Black")  # the feet
    for yk in (y0, y1):  # cross bracing on the ends
        for a, b in ((0.6, 4.8), (4.8, 9.0)):
            so.rod((x - Dp / 2 + 0.2, yk, a), (x + Dp / 2 - 0.2, yk, b), 0.05, "Lead", seg=4)
            so.rod((x + Dp / 2 - 0.2, yk, a), (x - Dp / 2 + 0.2, yk, b), 0.05, "Lead", seg=4)
    so.box((x, ym, 5.0), (0.06, L - 0.1, 9.0), "SlateLight")  # the back panel
    st_stop((x, ym, 5.0), (0.3, L, 9.0))
    levels = (0.45, 2.75, 5.05, 7.35, 9.5)
    for z in levels:
        so.box((x, ym, z), (Dp - 0.1, L, 0.1), "SheetShade")
        for s in (-1, 1):  # the front lips stand just proud of the boards' edges
            so.box((x + s * (Dp / 2 - 0.02), ym, z + 0.04), (0.1, L, 0.2), "Sheet")
    k = 0
    for zi, z in enumerate(levels):
        top = z + 0.05
        room_h = (levels[zi + 1] - z - 0.2) if zi + 1 < len(levels) else 1.4
        for s in (-1, 1):
            xc = x + s * (Dp / 4 + 0.03)
            yy = y0 + 0.35
            while yy < y1 - 0.6:
                k += 1
                r = _rnd(k, seed, zi + s)
                if r < 0.34:  # a cardboard box, taped, a label on its face
                    w = 1.0 + 0.8 * _rnd(k, seed, 1)
                    h = min(room_h, 0.8 + 1.0 * _rnd(k, seed, 2))
                    if yy + w > y1 - 0.25:
                        break
                    ex.box((xc, yy + w / 2, top + h / 2), (1.2, w - 0.06, h), "Coir" if _rnd(k, 3, seed) > 0.3 else "CoirDark")
                    ex.box((xc, yy + w / 2, top + h + 0.015), (0.3, w - 0.02, 0.03), "CoirDark")
                    ex.box((xc + s * 0.61, yy + w / 2, top + h * 0.55), (0.03, min(0.6, w * 0.5), min(0.4, h * 0.4)), "Paper")
                    yy += w + 0.08
                elif r < 0.52:  # cleaning bottles: a coloured bottle, a white cap
                    col = ("CardBlue", "CardYellow", "CardGreen", "CardRed")[int(_rnd(k, 4, seed) * 4)]
                    for j in range(4):
                        by = yy + 0.25 + j * 0.42
                        if by > y1 - 0.3:
                            break
                        ex.cyl((xc + 0.25 * ((j % 2) - 0.5), by, top + 0.45), 0.18, 0.9, col, seg=8)
                        ex.cyl((xc + 0.25 * ((j % 2) - 0.5), by, top + 1.0), 0.08, 0.2, "Ivory", seg=6)
                    yy += 1.8
                elif r < 0.68:  # paint tins, stacked two high
                    for j in range(2):
                        by = yy + 0.4 + j * 0.8
                        if by > y1 - 0.4:
                            break
                        for q in range(2 if room_h > 1.4 else 1):
                            ex.cyl((xc, by, top + 0.3 + q * 0.62), 0.36, 0.6, "Sheet", seg=12)
                            ex.cyl((xc, by, top + 0.3 + q * 0.62), 0.41, 0.3, ("TileRed", "Teal", "Ochre", "CardGreen")[(j + k) % 4], seg=12)
                    yy += 1.7
                elif r < 0.82:  # toilet rolls in a plastic-wrapped pack
                    for j in range(3):
                        for q in range(2):
                            by = yy + 0.28 + j * 0.52
                            if by > y1 - 0.3:
                                continue
                            ex.cyl((xc + (q - 0.5) * 0.5, by, top + 0.25), 0.24, 0.5, "Paper", seg=8)
                            ex.cyl((xc + (q - 0.5) * 0.5, by, top + 0.25), 0.07, 0.52, "CoirDark", seg=6)
                    yy += 1.7
                elif r < 0.9:  # a pile of folded rags
                    col = ("CardRed", "CardBlue", "Ivory")[k % 3]
                    for j in range(3):
                        ex.box((xc, yy + 0.6, top + 0.1 + j * 0.2), (1.1, 1.1, 0.18), col if j != 1 else "Paper", rz=8 * (j - 1), bevel=0.04)
                    yy += 1.4
                else:
                    yy += 0.9  # an empty gap


def crate_stack(so, ex, x, y, seed, cols=2, rows=2):
    """Crates on a pallet: wooden crates at the bottom, cardboard boxes on top, 8.8 to 11.5 tall."""
    C = 2.7
    PW, PD = cols * C + 0.2, rows * C + 0.2
    for k in range(3):  # the pallet: three stringers and a deck of boards
        so.box((x, y - PD / 2 + 0.25 + k * (PD - 0.5) / 2, 0.2), (PW, 0.5, 0.4), "Oak")
    nb = 6
    for k in range(nb):
        so.box((x - PW / 2 + (k + 0.5) * PW / nb, y, 0.46), (PW / nb - 0.1, PD, 0.12), "OakLight")
    lo = 99.0
    for i in range(cols):
        for j in range(rows):
            cx = x - PW / 2 + 0.1 + (i + 0.5) * C
            cy = y - PD / 2 + 0.1 + (j + 0.5) * C
            n = 3 + (1 if _rnd(i, j, seed) > 0.45 else 0)
            z = 0.52
            for lv in range(n):
                if lv < 2:  # a wooden crate: slatted, two iron-strapped bands
                    s_ = C - 0.08
                    h = 2.7
                    so.box((cx, cy, z + h / 2), (s_, s_, h), "OakLight")
                    for zz in (0.3, h - 0.3):
                        ex.box((cx, cy, z + zz), (s_ + 0.08, s_ + 0.08, 0.32), "Oak")
                    for zz in (0.95, 1.75):  # the slat gaps
                        ex.box((cx, cy, z + zz), (s_ + 0.03, s_ + 0.03, 0.06), "Walnut")
                    ex.box((cx + 0.3, cy - s_ / 2 - 0.045, z + 1.35), (1.1, 0.02, 0.6), "Paper")  # a shipping label
                    z += h + 0.04
                else:  # a cardboard box, a little smaller, sometimes turned
                    s_ = C - 0.3 - 0.3 * _rnd(i, j, seed + lv)
                    h = 2.65 + 0.5 * _rnd(j, i, seed + lv)
                    rz = (_rnd(i + 3, j, seed) - 0.5) * 16
                    so.box((cx, cy, z + h / 2), (s_, s_, h), "Coir", rz=rz)
                    ex.box((cx, cy, z + h + 0.015), (0.35, s_ + 0.02, 0.03), "CoirDark", rz=rz)
                    z += h + 0.04
            lo = min(lo, z)
    st_stop((x, y, lo / 2), (PW - 0.3, PD - 0.3, lo))


def build_storeroom(coll, mat):
    ST_STOPS.clear()
    ST_LIGHTS.clear()
    STORE_SCREENS.clear()
    W, D, H = 23.5, 22.5, 24.0
    IN = 0.5
    WI, DI = W - IN, D - IN
    CEIL = 23.6  # the concrete ceiling's face (the greybox roof is at 24)
    north = ("x", DI, -1, -WI, WI)
    south = ("x", -DI, 1, -WI, WI)
    west = ("y", -WI, 1, -DI, DI)
    east = ("y", WI, -1, -DI, DI)
    DW = (-5.5, 6.5)  # the door onto the Long Gallery (greybox gap world z 2831..2843)
    walls = [(north, []), (south, []), (west, [(DW[0], DW[1], 0, H)]), (east, [])]

    def tucked(op):
        a, b, z0, z1 = op
        return (a - 0.3, b + 0.3, z0, z1)
    band_walls = [(wall, [tucked(op) for op in ops]) for wall, ops in walls]

    def cband(m, wall, a, b, depth, colour, ops):
        if wall[0] == "y":
            wall = (wall[0], wall[1], wall[2], wall[3] + depth, wall[4] - depth)
        wall_band(m, wall, a, b, depth, colour, ops)

    # --- the walls: concrete blocks, painted green to the dado with a yellow course over it, bare
    #     grey block above; a slate skirting
    wd = Mesh("Storeroom_Walls")
    bk = Mesh("Storeroom_Blocks")
    PAINT = 4.5
    for wall, ops in band_walls:
        axis, face, inward, u0, u1 = wall
        cband(wd, wall, 0, 0.5, 0.38, "Slate", ops)
        cband(bk, wall, 0.5, PAINT, 0.2, "WallpaperDark", ops)  # the mortar behind the blocks
        cband(bk, wall, PAINT, CEIL + 0.1, 0.2, "FossilDark", ops)
        tu0, tu1 = (u0 + 0.4, u1 - 0.4) if axis == "y" else (u0, u1)
        nrow = int((CEIL - 0.5) / 1.0)
        for row in range(nrow):
            z0 = 0.5 + row * 1.0
            u = tu0 + (1.0 if row % 2 else 0.0)
            pieces = [(tu0, u)] if u > tu0 else []
            while u < tu1 - 0.05:
                pieces.append((u, min(u + 2.0, tu1)))
                u += 2.0
            for k, (ua, ub) in enumerate(pieces):
                for o in ops:
                    if ua < o[0] < ub:
                        ub = o[0]
                    elif ua < o[1] < ub:
                        ua = o[1]
                    elif o[0] <= ua and ub <= o[1]:
                        ub = ua
                if ub - ua < 0.3:
                    continue
                if z0 + 0.5 < PAINT:
                    col = "Wallpaper"
                elif row == int(PAINT - 0.5):
                    col = "CardYellow"
                else:
                    col = "Cream" if _rnd(k, row, face) > 0.12 else "Stone"
                p = wall_point(wall, (ua + ub) / 2, z0 + 0.5, 0.26)
                size = (ub - ua - 0.08, 0.12, 0.92) if axis == "x" else (0.12, ub - ua - 0.08, 0.92)
                bk.box(tuple(p), size, col)
    # the doorway: painted linings through the wall, a lintel band, a steel kick plate, a threshold
    for wall, (u_a, u_b) in ((west, DW),):
        axis = wall[0]
        for u, s in ((u_a, -1), (u_b, 1)):
            lo_, hi_ = (u - 1.2, u + 0.1) if s < 0 else (u - 0.1, u + 1.2)
            c = wall_point(wall, (lo_ + hi_) / 2, CEIL / 2, 0.025)
            wd.box(tuple(c), (1.95, hi_ - lo_, CEIL), "WallpaperDark", bevel=0.04)
            c = wall_point(wall, (lo_ + hi_) / 2, 0.45, 0.075)
            wd.box(tuple(c), (2.05, hi_ - lo_ + 0.1, 0.9), "Lead", bevel=0.04)
        c = wall_point(wall, (u_a + u_b) / 2, 22.5, 0.025)
        wd.box(tuple(c), (1.9, u_b - u_a + 2.1, 2.2), "WallpaperDark", bevel=0.04)
        wd.box(tuple(wall_point(wall, (u_a + u_b) / 2, 0.12, 0.0)), (1.0, u_b - u_a - 0.2, 0.24), "Slate")
    for wall, ops in walls:  # the walls' light stops, the doorway open
        axis, face, inward, u0, u1 = wall
        d = face + inward * 0.175
        for pu0, pu1, z0, z1 in band_pieces(u0, u1, 0, H, ops):
            st_stop(((pu0 + pu1) / 2, d, (z0 + z1) / 2) if axis == "x" else (d, (pu0 + pu1) / 2, (z0 + z1) / 2),
                    (pu1 - pu0, 0.35, z1 - z0) if axis == "x" else (0.35, pu1 - pu0, z1 - z0))

    # --- the ceiling: bare concrete, three steel beams across, pipes along the walls, caged bulbs
    cl = Mesh("Storeroom_Ceiling")
    gw = Mesh("Storeroom_LampGlow")
    cl.box((0, 0, CEIL + 0.2), (2 * WI, 2 * DI, 0.4), "SlateLight")
    for k in range(7):  # the shuttering joints in the concrete
        cl.box((0, -DI + (k + 1) * 2 * DI / 8, CEIL - 0.02), (2 * WI - 0.8, 0.12, 0.04), "Slate")
    for bx in (-12.0, 0.0, 12.0):
        cl.box((bx, 0, CEIL - 0.55), (0.22, 2 * DI - 0.8, 1.1), "Lead")
        for zz in (CEIL - 0.06, CEIL - 1.04):
            cl.box((bx, 0, zz), (0.9, 2 * DI - 0.8, 0.12), "Lead")
    cl.rod((-WI + 0.4, 20.5, 21.9), (WI - 0.4, 20.5, 21.9), 0.42, "Lead", seg=12)  # the main pipe
    for k in range(5):
        px = -WI + 4.0 + k * 9.5
        cl.rod((px, 20.5, 22.3), (px, 20.5, CEIL), 0.06, "Black", seg=4)
        cl.torus((px, 20.5, 21.9), 0.47, 0.05, "Black", axis="X", seg=14, ring=5)
    cl.rod((21.9, -DI + 0.5, 22.8), (21.9, DI - 0.5, 22.8), 0.18, "Pot", seg=8)  # a copper pipe
    cl.rod((-WI + 0.5, -19.0, 22.3), (WI - 0.5, -19.0, 22.3), 0.12, "Lead", seg=6)  # a conduit
    st_stop((0, 0, CEIL + 0.2), (2 * WI, 2 * DI, 0.4))
    for bxy in STOREROOM["candles"]:
        bx, by = bxy[0], bxy[1]
        cl.rod((bx, by, CEIL), (bx, by, 20.3), 0.04, "Black", seg=4)
        cl.cyl((bx, by, 20.1), 0.2, 0.5, "Lead", seg=8)
        gw.sphere((bx, by, 19.5), 0.34, "Paper", seg=10)
        for a in range(4):
            t = math.pi / 4 + a * math.pi / 2
            cl.rod((bx + 0.2 * math.cos(t), by + 0.2 * math.sin(t), 19.95), (bx + 0.5 * math.cos(t), by + 0.5 * math.sin(t), 19.45), 0.03, "Lead", seg=4)
            cl.rod((bx + 0.5 * math.cos(t), by + 0.5 * math.sin(t), 19.45), (bx + 0.25 * math.cos(t), by + 0.25 * math.sin(t), 18.95), 0.03, "Lead", seg=4)
        cl.torus((bx, by, 19.45), 0.5, 0.03, "Lead", axis="Z", seg=14, ring=4)
        ST_LIGHTS.append(("Bulb", (bx, by, 18.9)))

    # --- the floor: concrete slabs, a drain by the sink
    fl = Mesh("Storeroom_Floor")
    fl.box((0, 0, 0.03), (2 * WI, 2 * DI, 0.06), "Black")
    T = 5.75
    nx, ny = 8, 8
    tx, ty = 2 * WI / nx, 2 * DI / ny
    for i in range(nx):
        for j in range(ny):
            fl.box((-WI + (i + 0.5) * tx, -DI + (j + 0.5) * ty, 0.1), (tx - 0.08, ty - 0.08, 0.2),
                   "Slate" if _rnd(i, j, 9) > 0.7 else "SlateLight")
    fl.box((-19.0, 18.6, 0.215), (1.2, 1.2, 0.03), "Lead")
    for k in range(4):
        fl.box((-19.0 - 0.36 + k * 0.24, 18.6, 0.235), (0.08, 1.0, 0.02), "Black")
    st_stop((0, 0, 0.1), (2 * WI, 2 * DI, 0.2))

    so = Mesh("Storeroom_Solid")
    ex = Mesh("Storeroom_Exhibits")

    # --- cover: rows of shelving and crate stacks on pallets (a skeleton is ~7.8 tall)
    shelf_run(so, ex, -7.0, -16.0, -3.0, 1)
    shelf_run(so, ex, -7.0, 5.0, 16.0, 2)
    shelf_run(so, ex, 14.0, -15.0, -3.0, 3)
    crate_stack(so, ex, 4.0, 1.0, 4)
    crate_stack(so, ex, 3.0, -15.0, 5)
    crate_stack(so, ex, 10.0, 16.0, 6)
    # tall shelving against the south wall, east end: boxes of stock
    sx0, sx1 = 8.0, 21.5
    for xx in (sx0, (sx0 + sx1) / 2, sx1):
        for yy in (-DI + 0.55, -DI + 2.1):
            so.box((xx, yy, 4.5), (0.24, 0.24, 9.0), "Lead")
    for zi, z in enumerate((0.55, 3.2, 5.95, 8.9)):
        so.box(((sx0 + sx1) / 2, -DI + 1.32, z), (sx1 - sx0, 1.9, 0.1), "SheetShade")
        so.box(((sx0 + sx1) / 2, -DI + 2.3, z + 0.04), (sx1 - sx0, 0.1, 0.2), "Sheet")
        if zi == 3:
            break
        xx = sx0 + 0.4
        k = 0
        while xx < sx1 - 1.2:
            k += 1
            w = 1.3 + 1.0 * _rnd(k, zi, 7)
            if xx + w > sx1 - 0.3:
                break
            h = 1.4 + 1.0 * _rnd(k, zi, 8)
            ex.box((xx + w / 2, -DI + 1.3, z + 0.05 + h / 2), (w - 0.08, 1.6, h), "Coir" if (k + zi) % 3 else "CoirDark")
            ex.box((xx + w / 2, -DI + 2.11, z + 0.05 + h * 0.6), (min(0.8, w * 0.5), 0.02, 0.5), "Paper")
            xx += w + 0.1

    # --- the janitor's corner (north-west): a slop sink, a rack of mops and brooms, lockers, a
    #     cleaning cart, a mop bucket with its wringer
    SX = -19.0
    so.box((SX, DI - 1.25, 2.6), (3.2, 2.2, 1.4), "Sheet", bevel=0.08)  # the sink
    ex.box((SX, DI - 1.25, 3.31), (2.7, 1.7, 0.02), "Black")  # its basin
    for sx in (-1, 1):
        so.rod((SX + sx * 1.3, DI - 2.1, 0.0), (SX + sx * 1.3, DI - 2.1, 1.9), 0.08, "Lead", seg=6)
    so.rod((SX, DI - 0.35, 5.6), (SX, DI - 1.3, 5.6), 0.09, "Lead", seg=6)  # the faucet
    so.rod((SX, DI - 1.3, 5.6), (SX, DI - 1.3, 4.6), 0.08, "Lead", seg=6)
    for sx, col in ((-0.7, "CardRed"), (0.7, "CardBlue")):
        so.rod((SX + sx, DI - 0.35, 5.6), (SX + sx, DI - 0.7, 5.6), 0.06, "Lead", seg=6)
        ex.sphere((SX + sx, DI - 0.75, 5.6), 0.16, col, seg=8)
    so.rod((SX + 1.0, DI - 0.45, 1.9), (SX + 1.0, DI - 0.45, 0.2), 0.12, "Lead", seg=6)  # the waste pipe
    # the rack of mops and brooms: a steel rail with spring clips
    RX0, RX1 = -15.0, -9.0
    so.box(((RX0 + RX1) / 2, DI - 0.45, 7.6), (RX1 - RX0, 0.3, 0.4), "Lead")
    for k, kind in enumerate(("mop", "broom", "mop", "squeegee")):
        hx = RX0 + 0.8 + k * 1.5
        hy = DI - 0.8
        so.box((hx, DI - 0.65, 7.6), (0.3, 0.3, 0.5), "Black")  # the clip
        if kind == "mop":
            so.rod((hx, hy, 8.4), (hx, hy, 1.6), 0.07, "Walnut", seg=6)
            ex.cyl((hx, hy, 1.55), 0.18, 0.3, "Lead", seg=8)
            for j in range(12):
                a = 2 * math.pi * j / 12
                ex.rod((hx + 0.12 * math.cos(a), hy + 0.12 * math.sin(a), 1.45),
                       (hx + 0.38 * math.cos(a), hy + 0.32 * math.sin(a), 0.25 + 0.15 * _rnd(j, k)), 0.06, "Paper", seg=4)
        elif kind == "broom":
            so.rod((hx, hy, 8.4), (hx, hy, 2.2), 0.07, "Walnut", seg=6)
            ex.box((hx, hy, 2.05), (1.6, 0.4, 0.3), "Walnut", bevel=0.05)
            ex.box((hx, hy, 1.35), (1.5, 0.34, 1.1), "CoirDark")
        else:
            so.rod((hx, hy, 8.4), (hx, hy, 2.0), 0.07, "Walnut", seg=6)
            ex.box((hx, hy, 1.9), (1.4, 0.25, 0.25), "Lead")
            ex.box((hx, hy, 1.65), (1.4, 0.12, 0.3), "Black")
    # two lockers
    for k in range(2):
        lx = -3.5 + k * 2.1
        so.box((lx, DI - 0.95, 4.2), (2.0, 1.6, 8.4), "CardBlue", bevel=0.04)
        ex.box((lx, DI - 1.77, 4.3), (1.8, 0.04, 7.8), "CardBlue")  # the door, a seam round it
        for j in range(4):
            ex.box((lx, DI - 1.8, 7.4 - j * 0.25), (1.0, 0.03, 0.08), "Black")  # vents
        ex.box((lx + 0.6, DI - 1.82, 4.3), (0.12, 0.06, 0.6), "Lead")  # the handle
        ex.box((lx, DI - 1.8, 5.6), (0.7, 0.02, 0.45), "Paper")  # a name card
    # the cleaning cart
    CX, CY = -18.5, 12.0
    for sx in (-1, 1):
        for sy in (-1, 1):
            so.rod((CX + sx * 2.0, CY + sy * 0.85, 0.5), (CX + sx * 2.0, CY + sy * 0.85, 3.9), 0.06, "Lead", seg=6)
            so.cyl((CX + sx * 2.0, CY + sy * 0.85, 0.25), 0.25, 0.18, "Black", seg=10, axis="Y")
    for z in (0.6, 2.2, 3.6):
        so.box((CX + 0.5, CY, z), (3.2, 1.8, 0.12), "Lead")
    so.box((CX - 1.6, CY, 2.0), (1.0, 1.85, 3.6), "CardYellow", bevel=0.05)  # the yellow bag holder
    ex.sphere((CX - 1.6, CY, 3.85), 0.75, "Black", seg=10, sz=0.5)  # the bin bag's top
    for j in range(4):
        ex.cyl((CX + 0.0 + j * 0.45, CY - 0.4, 4.1), 0.17, 0.9, ("CardBlue", "CardGreen", "CardYellow", "CardRed")[j], seg=8)
        ex.cyl((CX + 0.0 + j * 0.45, CY - 0.4, 4.65), 0.08, 0.2, "Ivory", seg=6)
    ex.cyl((CX + 1.2, CY + 0.3, 2.65), 0.6, 0.8, "CardBlue", seg=12)  # a bucket
    for j in range(3):
        ex.cyl((CX + 0.0 + j * 0.55, CY, 0.92), 0.25, 0.5, "Paper", seg=8)  # spare rolls
    ex.box((CX + 1.3, CY, 0.8), (0.9, 1.2, 0.3), "CardRed", bevel=0.04)  # cloths
    # the mop bucket with its wringer, a mop standing in it
    MX, MY = -12.0, 18.2
    so.box((MX, MY, 0.95), (1.8, 1.3, 1.4), "CardYellow", bevel=0.08)
    ex.box((MX - 0.2, MY, 1.66), (1.2, 1.0, 0.04), "BathWaterDeep")
    so.box((MX + 0.6, MY, 1.95), (0.6, 1.1, 0.6), "Lead", bevel=0.05)  # the wringer
    so.rod((MX + 0.8, MY, 2.2), (MX + 1.3, MY, 4.8), 0.06, "Lead", seg=6)
    for k in range(4):
        so.cyl((MX + (k % 2 - 0.5) * 1.4, MY + (k // 2 - 0.5) * 1.0, 0.12), 0.14, 0.24, "Black", seg=8)
    so.rod((MX - 0.3, MY, 1.0), (MX - 1.2, MY - 0.5, 7.0), 0.07, "Walnut", seg=6)
    ex.cyl((MX - 0.3, MY, 1.3), 0.42, 0.5, "Paper", seg=10)

    # --- the south-west corner: paint and tools; a stepladder; the folded wet-floor signs
    px0, px1 = -22.6, -13.0
    for xx in (px0 + 0.15, px1):
        so.box((xx, -DI + 0.95, 3.6), (0.2, 1.56, 7.2), "Lead")
    for z in (0.55, 2.6, 4.75, 6.9):
        so.box(((px0 + px1) / 2, -DI + 0.95, z), (px1 - px0, 1.5, 0.1), "SheetShade")
        if z > 6:
            break
        xx = px0 + 0.75
        k = 0
        while xx < px1 - 0.6:
            k += 1
            col = ("TileRed", "CardBlue", "Paper", "Teal", "CardGreen", "Ivory")[int(_rnd(k, z, 11) * 6)]
            for q in range(2 if _rnd(k, z, 12) > 0.4 else 1):
                ex.cyl((xx, -DI + 1.0, z + 0.35 + q * 0.62), 0.38, 0.6, "Sheet", seg=12)
                ex.cyl((xx, -DI + 1.0, z + 0.35 + q * 0.62), 0.43, 0.32, col, seg=12)
            ex.rod((xx - 0.3, -DI + 1.0, z + 0.7), (xx + 0.3, -DI + 1.0, z + 0.7), 0.02, "Lead", seg=4)
            xx += 0.95
    for k in range(4):  # brushes in a jar on the top shelf
        ex.rod((px0 + 2.0 + k * 0.12, -DI + 1.0, 7.0), (px0 + 1.9 + k * 0.25, -DI + 0.9 + 0.1 * k, 8.4), 0.04, "Walnut", seg=4)
    ex.cyl((px0 + 2.1, -DI + 1.0, 7.4), 0.35, 0.8, "Glass", seg=10)
    LX = -3.0  # the stepladder, folded and leaning on the wall
    for sx in (-0.75, 0.75):
        so.rod((LX + sx, -DI + 2.0, 0.0), (LX + sx, -DI + 0.4, 9.2), 0.08, "Sheet", seg=6)
    for k in range(6):
        t = (k + 1) / 7
        so.box((LX, -DI + 2.0 - 1.6 * t, 9.2 * t), (1.5, 0.5, 0.1), "SheetShade", rx=-10)
    for k in range(2):  # the wet-floor signs, folded flat and leaning on the west wall
        wy = -18.5 + k * 1.0
        Ma = Matrix.Translation((-WI + 0.9 + k * 0.3, wy, 0.0)) @ Matrix.Rotation(math.radians(-12 + k * 3), 4, "Y")
        obox(so, Ma, (0, 0, 1.4), (0.18, 1.6, 2.8), "CardYellow", bevel=0.03)
        if k == 1:
            sc = Ma @ Vector((0.1, 0, 1.6))
            sn = (Ma.to_3x3() @ Vector((1, 0, 0))).normalized()
            su = (Ma.to_3x3() @ Vector((0, 0, 1))).normalized()
            sign_face("WetFloor", ["CAUTION", "WET FLOOR"], tuple(sc), tuple(sn), tuple(su), 1.3, 1.6, "paper")
    # the tool board on the west wall: a hammer, spanners, a saw, a tape
    tM = facing(tuple(wall_point(west, -12.0, 7.5, 0.45)), wall_normal(west))
    obox(wd, tM, (0, 0, 0), (7.0, 4.6, 0.12), "Coir", bevel=0.03)
    obox(wd, tM, (0, 0, -0.03), (7.3, 4.9, 0.08), "Walnut")
    T0 = tM @ Matrix.Translation((0, 0, 0.09))
    ex.blade([(-2.9, -1.6), (-2.6, -1.6), (-2.6, 1.0), (-2.9, 1.0)], 0.06, "Walnut", T0)  # the hammer
    ex.blade([(-3.2, 1.0), (-2.2, 1.0), (-2.2, 1.55), (-3.2, 1.55)], 0.06, "Lead", T0)
    for k, ln in enumerate((2.0, 2.4, 2.8)):  # spanners
        xs = -1.4 + k * 0.6
        ex.blade([(xs - 0.1, -ln / 2), (xs + 0.1, -ln / 2), (xs + 0.1, ln / 2), (xs - 0.1, ln / 2)], 0.05, "Sheet", T0)
        ex.blade(circle(0.24, 10), 0.05, "Sheet", T0 @ Matrix.Translation((xs, ln / 2, 0.05)))
    ex.blade([(0.7, -1.7), (2.9, -0.9), (2.9, -0.3), (0.7, -0.3)], 0.04, "Sheet", T0)  # the saw
    ex.blade([(0.1, -0.5), (0.8, -0.5), (0.8, 0.2), (0.1, 0.2)], 0.06, "Walnut", T0 @ Matrix.Translation((0, 0, 0.05)))
    ex.blade(circle(0.5, 14), 0.08, "CardYellow", T0 @ Matrix.Translation((2.0, 1.0, 0)))  # the tape
    ex.blade(circle(0.18, 8), 0.04, "Black", T0 @ Matrix.Translation((2.0, 1.0, 0.06)))
    # the fuse box north of the door
    fM = facing(tuple(wall_point(west, 12.5, 8.5, 0.32)), wall_normal(west))
    obox(so, fM, (0, 0, 0.3), (3.0, 4.0, 0.6), "Lead", bevel=0.05)
    obox(ex, fM, (0, 0, 0.62), (2.7, 3.7, 0.04), "SheetShade")
    obox(ex, fM, (1.1, 0, 0.67), (0.12, 0.6, 0.08), "Black")
    obox(ex, fM, (0, 1.2, 0.66), (1.6, 0.5, 0.02), "CardYellow")
    so.rod(tuple(fM @ Vector((0.6, 2.0, 0.3))), tuple(fM @ Vector((0.6, 2.0, 0.3)) + Vector((0, 0, CEIL - 10.5))), 0.12, "Lead", seg=6)
    sign_face("FuseBox", ["FUSES"], tuple(fM @ Vector((0, 1.2, 0.68))), tuple(wall_normal(west)), (0, 0, 1), 1.5, 0.42, "paper")

    # --- the water heater in the north-east corner, its copper pipes up into the ceiling
    HX, HY = 20.6, 19.6
    so.cyl((HX, HY, 0.15), 2.0, 0.3, "Lead", seg=20)
    so.cyl((HX, HY, 5.0), 1.9, 9.4, "Sheet", seg=20)
    so.cyl((HX, HY, 9.9), 1.9, 0.4, "SheetShade", seg=20, r2=1.3)
    for dx in (-0.6, 0.6):
        so.rod((HX + dx, HY, 10.1), (HX + dx, HY, CEIL), 0.15, "Pot", seg=8)
    dn = Vector((-1, -1, 0)).normalized()
    gM = facing(tuple(Vector((HX, HY, 7.0)) + dn * 1.92), tuple(dn))
    obox(ex, gM, (0, 0, 0.0), (1.4, 0.9, 0.06), "Paper")
    ex.blade(circle(0.5, 16), 0.12, "Lead", gM @ Matrix.Translation((0, 1.4, 0.05)))
    ex.blade(circle(0.42, 16), 0.04, "ClockFace", gM @ Matrix.Translation((0, 1.4, 0.13)))
    ex.blade([(-0.03, 0), (0.03, 0), (0.25, 0.3), (0.2, 0.33)], 0.03, "TileRed", gM @ Matrix.Translation((0, 1.4, 0.16)))
    so.rod(tuple(Vector((HX, HY, 3.0)) + dn * 1.85), tuple(Vector((HX, HY, 3.0)) + dn * 2.4), 0.1, "Pot", seg=6)
    so.rod(tuple(Vector((HX, HY, 3.0)) + dn * 2.4), tuple(Vector((HX, HY, 0.6)) + dn * 2.4), 0.1, "Pot", seg=6)

    # --- the pallet jack parked by the stock shelving
    JX, JY = 19.6, -12.5
    for sx in (-0.55, 0.55):
        so.box((JX + sx, JY - 1.0, 0.22), (0.55, 4.2, 0.24), "Lead", bevel=0.04)  # the forks
    so.box((JX, JY + 1.4, 0.75), (1.8, 0.9, 1.2), "CardRed", bevel=0.08)  # the pump
    so.cyl((JX, JY + 1.4, 0.25), 0.25, 0.5, "Black", seg=10, axis="X")
    so.rod((JX, JY + 1.5, 1.3), (JX, JY + 2.4, 5.2), 0.08, "Black", seg=6)  # the handle
    so.torus((JX, JY + 2.45, 5.5), 0.45, 0.07, "Black", axis="Y", seg=14, ring=5)

    # --- the security desk: a bank of CCTV monitors, one for each room, over a steel desk; a chair,
    #     the guard's log, a phone and a cold cup of tea
    DY0, DY1 = 0.0, 14.0
    dym = (DY0 + DY1) / 2
    DX = WI - 2.0
    so.box((DX, dym, 2.9), (4.0, DY1 - DY0, 0.2), "Walnut", bevel=0.04)  # the top (top face 3.0)
    so.box((WI - 0.4, dym, 1.4), (0.6, DY1 - DY0 - 0.4, 2.8), "Lead")  # the modesty panel
    for yy in (DY0 + 0.3, DY1 - 0.3):
        so.box((DX, yy, 1.4), (3.8, 0.3, 2.8), "Lead")
    so.box((DX - 0.2, DY0 + 2.2, 1.6), (3.0, 3.0, 2.4), "SheetShade", bevel=0.04)  # a drawer pedestal
    for k in range(3):
        ex.box((DX - 1.72, DY0 + 2.2, 0.8 + k * 0.8), (0.04, 2.6, 0.7), "Sheet")
        ex.box((DX - 1.76, DY0 + 2.2, 0.95 + k * 0.8), (0.06, 0.8, 0.12), "Lead")
    cols = 4
    pitch = (DY1 - DY0) / cols
    labels = ["DINO HALL", "EGYPT", "SPACE", "CAFÉ", "OCEAN HALL", "ROMAN BATHS", "FOYER", "VIKING HALL",
              "TOMB TUNNEL", "LONG GALLERY", "STOREROOM", None]
    rooms = ["DinoHall", "Egypt", "Space", "Cafe", "OceanHall", "Baths", "Foyer", "Viking", "TombTunnel",
             "LongGallery", "Storeroom", None]
    MW, MH, MD = pitch - 0.35, 2.55, 2.2
    for r in range(3):
        zb = 3.0 + r * 2.8
        if r > 0:
            so.box((WI - 1.3, dym, zb - 0.07), (2.6, DY1 - DY0 - 0.2, 0.14), "Lead")  # the rack's shelves
        for c in range(cols):
            idx = (2 - r) * cols + c
            my = DY1 - (c + 0.5) * pitch
            mx = WI - 0.25 - MD / 2
            so.box((mx, my, zb + MH / 2), (MD, MW, MH), "SlateLight", bevel=0.12)  # the set's cabinet
            fx = WI - 0.25 - MD  # its front face
            ex.box((fx - 0.03, my, zb + MH / 2), (0.06, MW - 0.3, MH - 0.3), "Black")  # the bezel
            sh = MH - 0.95
            sw = MW - 0.7
            gw.box((fx - 0.08, my, zb + 0.55 + sh / 2 + 0.1), (0.04, sw, sh), "BathWater" if rooms[idx] else "Ink")
            ex.box((fx - 0.075, my - MW / 2 + 0.45, zb + 0.28), (0.04, 0.14, 0.14), "TileRed" if rooms[idx] else "Lead")  # the REC lamp
            if rooms[idx]:
                STORE_SCREENS.append((rooms[idx], (round(fx - 0.11, 3), round(my, 3), round(zb + 0.65 + sh / 2, 3)), (-1, 0, 0),
                                      (round(sw, 3), round(sh, 3))))
            sign_face("Cam%d" % (idx + 1), [labels[idx] if labels[idx] else "NO SIGNAL"], (fx - 0.07, my + 0.15, zb + 0.32),
                      (-1, 0, 0), (0, 0, 1), sw - 0.6, 0.3, "card")
    so.box((WI - 1.3, dym, 3.0 + 3 * 2.8 - 0.07), (2.6, DY1 - DY0 + 0.1, 0.14), "Lead")  # the rack's top
    for yy in (DY0 + 0.1, DY1 - 0.1):
        so.box((WI - 1.33, yy, 3.0 + 1.5 * 2.8), (2.66, 0.2, 3 * 2.8), "Lead")
    sM = facing(tuple(wall_point(east, dym, 13.6, 0.32)), wall_normal(east))
    obox(wd, sM, (0, 0, 0.06), (6.4, 1.4, 0.12), "Ink", bevel=0.03)
    sign_face("SecuritySign", ["SECURITY"], tuple(sM @ Vector((0, 0, 0.13))), tuple(wall_normal(east)), (0, 0, 1), 6.0, 1.1, "brass")
    # on the desk: a keyboard, the log book, a phone, a mug
    ex.box((DX - 1.15, dym, 3.06), (1.0, 2.6, 0.12), "Black", bevel=0.03)
    ex.box((DX - 1.4, dym + 3.6, 3.04), (1.4, 2.2, 0.08), "BankerGreen")
    ex.box((DX - 1.4, dym + 3.6, 3.1), (1.3, 2.0, 0.05), "Paper")
    ex.box((DX - 1.4, dym + 3.6, 3.14), (1.2, 0.06, 0.03), "BankerGreen")
    ex.box((DX - 1.25, dym - 3.8, 3.15), (1.1, 1.2, 0.3), "Black", bevel=0.06)
    ex.box((DX - 1.25, dym - 3.8, 3.4), (0.35, 1.3, 0.22), "Black", bevel=0.08)
    ex.cyl((DX - 1.2, dym - 1.9, 3.3), 0.26, 0.6, "Ivory", seg=10)
    ex.torus((DX - 1.2, dym - 1.6, 3.3), 0.14, 0.04, "Ivory", axis="X", seg=8, ring=4)
    ex.cyl((DX - 1.2, dym - 1.9, 3.58), 0.22, 0.03, "Pot", seg=10)
    # the swivel chair
    CHX, CHY = WI - 6.2, dym + 0.5
    for k in range(5):
        a = 2 * math.pi * k / 5
        so.rod((CHX, CHY, 0.35), (CHX + 1.0 * math.cos(a), CHY + 1.0 * math.sin(a), 0.25), 0.07, "Black", seg=5)
        so.sphere((CHX + 1.0 * math.cos(a), CHY + 1.0 * math.sin(a), 0.15), 0.15, "Black", seg=6)
    so.rod((CHX, CHY, 0.35), (CHX, CHY, 2.0), 0.1, "Lead", seg=8)
    so.box((CHX, CHY, 2.15), (1.8, 1.8, 0.3), "Black", bevel=0.1)
    so.box((CHX - 0.85, CHY, 3.3), (0.25, 1.6, 1.8), "Black", bevel=0.1, ry=-8)
    # a CCTV camera high in the north-east corner, keeping an eye on the door
    cc = Vector((WI - 0.9, DI - 0.9, 20.5))
    so.box(tuple(cc + Vector((0.4, 0.4, 0.5))), (0.3, 0.3, 1.0), "Lead")
    cM = Matrix.Translation(cc) @ Matrix.Rotation(math.radians(205), 4, "Z") @ Matrix.Rotation(math.radians(12), 4, "Y")
    obox(so, cM, (0.3, 0, 0), (1.6, 0.7, 0.7), "Ivory", bevel=0.08)
    obox(so, cM, (0.4, 0, 0.42), (1.8, 0.9, 0.08), "Ivory")
    so.cyl(tuple(cM @ Vector((-0.55, 0, 0))), 0.25, 0.2, "Black", seg=10, axis="X", rz=205)

    # --- notices: KEEP AISLES CLEAR on the north wall
    nM = facing(tuple(wall_point(north, 4.0, 13.0, 0.32)), wall_normal(north))
    obox(wd, nM, (0, 0, 0.05), (5.2, 2.4, 0.1), "Lead", bevel=0.03)
    obox(ex, nM, (0, 0, 0.12), (4.9, 2.1, 0.04), "Paper")
    sign_face("AislesSign", ["KEEP AISLES", "CLEAR"], tuple(nM @ Vector((0, 0, 0.15))), tuple(wall_normal(north)), (0, 0, 1), 4.6, 1.8, "paper")

    objs = [m_.finish(coll, mat) for m_ in (wd, bk, cl, fl, so, ex, gw)]
    anchor = Mesh("Storeroom_Anchor")
    anchor.box((0, 0, 0), (0.2, 0.2, 0.2), "Ink")
    objs.append(anchor.finish(coll, mat))
    return objs


# ------------------------------------------------------------------ THE CORRIDORS AND THE DOORS (2026-11-25)
# The two corridors, modelled like the rooms (the user, 2026-11-25: "let's do Blender", for the Long
# Gallery and the Tomb Tunnel between Egypt and the Café; "something simple"), and the swing doors'
# leaves ("use Blender for the doors too, because the door models... look pretty basic and bad").
# A corridor is not a box, so each has its own anchor (`anchor`, plan units; MuseumLayout.Modelled
# carries the same point) and its walls are listed one by one with what each end meets:
# "open" (it stops at the next room's wall), "concave" (an inside corner) or "convex" (a corner
# that sticks out into the corridor). Bands of different depths then meet without gaps or
# shared faces: at a concave corner the x-running wall's band goes through and the y-running
# one stops short of it; at a convex corner the x-running one reaches past the corner.
# Coordinates are Blender (x, y, z) from the anchor at floor level: world (x0 + x, z0 - y).

CORRIDOR_WALL_H = 24.0


def band_range(wall, ends, depth):
    """A wall band's run (u0, u1) for a band `depth` deep, by what its ends meet."""
    axis, face, inward, u0, u1 = wall
    e0, e1 = ends
    if axis == "x":
        a = u0 - depth if e0 == "convex" else u0
        b = u1 + depth if e1 == "convex" else u1
    else:
        a = u0 + depth if e0 == "concave" else u0
        b = u1 - depth if e1 == "concave" else u1
    return a, b


def cwall_band(m, wall, ends, z0, z1, depth, colour, ops):
    a, b = band_range(wall, ends, depth)
    wall_band(m, (wall[0], wall[1], wall[2], a, b), z0, z1, depth, colour, ops)


def coursed(m, wall, ends, z0, z1, ops, row_h, lengths, colours, off, thick, seed, gap=0.08, vgap=None):
    """Courses of blocks (ashlar, tiles) on a wall between z0 and z1: each block a box `thick`
    deep standing `off` out from the wall face, joints `gap` wide, cut round the openings."""
    a, b = band_range(wall, ends, off + thick)
    axis = wall[0]
    n = max(1, int(round((z1 - z0) / row_h)))
    rh = (z1 - z0) / n
    for row in range(n):
        zr = z0 + row * rh
        u = a
        k = 0
        pieces = []
        while u < b - 0.05:
            L = lengths[int(_rnd(k, row, seed) * len(lengths)) % len(lengths)]
            if k == 0 and row % 2:
                L *= 0.5
            pieces.append((u, min(u + L, b)))
            u += L
            k += 1
        for k, (ua, ub) in enumerate(pieces):
            for o in ops:
                if o[2] >= zr + rh or o[3] <= zr:
                    continue
                if ua < o[0] < ub:
                    ub = o[0]
                elif ua < o[1] < ub:
                    ua = o[1]
                elif o[0] <= ua and ub <= o[1]:
                    ub = ua
            if ub - ua < 0.3 or ub - ua - gap < 0.15:  # too short to hold a block (a negative size turns it inside out)
                continue
            col = colours[int(_rnd(k, row, seed + 3.1) * len(colours)) % len(colours)]
            p = wall_point(wall, (ua + ub) / 2, zr + rh / 2, off + thick / 2)
            vg = gap if vgap is None else vgap
            size = (ub - ua - gap, thick, rh - vg) if axis == "x" else (thick, ub - ua - gap, rh - vg)
            m.box(tuple(p), size, col)


def wall_stops(stops, walls, H):
    """The torch's light stops on every wall, doorways left open."""
    for wall, ends, ops in walls:
        axis, face, inward, u0, u1 = wall
        a, b = band_range(wall, ends, 0.35)
        d = face + inward * 0.175
        for pu0, pu1, z0, z1 in band_pieces(a, b, 0, H, ops):
            c = ((pu0 + pu1) / 2, d, (z0 + z1) / 2) if axis == "x" else (d, (pu0 + pu1) / 2, (z0 + z1) / 2)
            s = (pu1 - pu0, 0.35, z1 - z0) if axis == "x" else (0.35, pu1 - pu0, z1 - z0)
            stops.append({"at": [round(v, 3) for v in c], "size": [round(v, 3) for v in s]})


def wbox(m, wall, ua, ub, z0, z1, o0, o1, colour, bevel=0.0):
    """A box on a wall: along it from ua to ub, z0..z1, from o0 to o1 out of the face (negative
    offsets run into the wall, through a doorway)."""
    c = wall_point(wall, (ua + ub) / 2, (z0 + z1) / 2, (o0 + o1) / 2)
    s = (ub - ua, o1 - o0, z1 - z0) if wall[0] == "x" else (o1 - o0, ub - ua, z1 - z0)
    m.box(tuple(c), s, colour, bevel=bevel)


# ------------------------------------------------------------------ the swing door leaves
def door_leaf(m, W, H, cols=1):
    """One leaf of the museum's swing doors, in the Foyer front doors' manner: oak stiles and
    rails standing proud of a walnut core, raised and fielded walnut panels in a gilt bead, a brass
    kick plate, finger plate and pull handle on both faces (they swing both ways), brass hinge
    knuckles. The hinge edge is x 0, the leaf runs to x W and up to H; its faces look along +-y.
    Everything stays inside x 0..W, z 0..H (the game places it by its box)."""
    T = 0.4
    m.box((W / 2, 0, H / 2), (W, T, H), "Walnut")  # the core
    ST, BR, TR, MR = 1.0, 1.7, 1.2, 1.1  # stile, bottom rail, top rail, middle rails
    lock = 7.2  # the lock rail's middle: the pull sits on it
    rails = [(0, BR), (lock - MR / 2, lock + MR / 2), (H * 0.66 - MR / 2, H * 0.66 + MR / 2), (H - TR, H)]
    mun = [W / 2] if cols == 2 else []
    for s in (-1, 1):
        y0 = s * (T / 2 + 0.07)
        for x0, x1 in ((0, ST), (W - ST, W)):
            m.box(((x0 + x1) / 2, y0, H / 2), (x1 - x0, 0.14, H), "Oak", bevel=0.05)
        for z0, z1 in rails:
            m.box((W / 2, y0, (z0 + z1) / 2), (W - 2 * ST - 0.02, 0.14, z1 - z0), "Oak", bevel=0.05)
        for x in mun:
            for (za, zb), (zc, zd) in zip(rails, rails[1:]):
                m.box((x, y0, (zb + zc) / 2), (0.9, 0.14, zc - zb - 0.02), "Oak", bevel=0.04)
        # the panels: between each pair of rails, one per column
        xs = [ST, W - ST] if not mun else [ST, W / 2 - 0.45, W / 2 + 0.45, W - ST]
        spans = [(xs[k], xs[k + 1]) for k in range(0, len(xs), 2)]
        for (za, zb), (zc, zd) in zip(rails, rails[1:]):
            for x0, x1 in spans:
                pw, ph = x1 - x0, zc - zb
                xc, zc_ = (x0 + x1) / 2, (zb + zc) / 2
                m.box((xc, s * (T / 2 + 0.03), zc_), (pw - 0.02, 0.06, ph - 0.02), "GoldDark")  # the bead
                m.box((xc, s * (T / 2 + 0.08), zc_), (pw - 0.36, 0.1, ph - 0.36), "Walnut", bevel=0.08)  # the field
                m.box((xc, s * (T / 2 + 0.16), zc_), (pw - 1.3, 0.08, ph - 1.3), "WalnutDark", bevel=0.05)  # its centre
        # a carved rosette in the middle of each top panel, as on the front doors
        za, zb = rails[-2][1], rails[-1][0]
        for x0, x1 in spans:
            tmp = Mesh("_tmp")
            rosette(tmp, (0, 0, 0), min(x1 - x0, zb - za) * 0.2, "Walnut", boss="GoldDark")
            R = Matrix.Identity(4) if s > 0 else Matrix.Rotation(math.pi, 4, "Z")
            _merge(m, tmp, Matrix.Translation(((x0 + x1) / 2, s * (T / 2 + 0.2), (za + zb) / 2)) @ R)
        # brass: a kick plate on the bottom rail, a finger plate and a pull on the lock rail
        yb = s * (T / 2 + 0.17)
        m.box((W / 2, yb, 0.85), (W - 2 * ST - 0.4, 0.06, 1.1), "Brass")
        for k in range(4):
            m.cyl((ST + 0.5 + k * (W - 2 * ST - 1.0) / 3, s * (T / 2 + 0.205), 1.25), 0.06, 0.03, "GoldDark", seg=6, axis="Y")
        hx = W - ST / 2
        m.box((hx, yb, lock + 1.6), (0.55, 0.06, 2.4), "Brass")  # the finger plate, above the pull
        for z in (lock - 0.65, lock + 0.65):
            m.cyl((hx, s * (T / 2 + 0.3), z), 0.08, 0.26, "Brass", seg=8, axis="Y")  # the pull's posts
        m.cyl((hx, s * (T / 2 + 0.44), lock), 0.1, 1.6, "Brass", seg=10)  # its grip
    for z in (2.2, H / 2, H - 2.2):  # the hinge knuckles, in the edge
        m.cyl((0.18, 0, z), 0.16, 1.3, "Brass", seg=10)
        m.cyl((0.18, 0, z + 0.7), 0.1, 0.12, "GoldDark", seg=8)


def build_doors(coll, mat):
    """The two leaves services/Doors hangs: the pairs in the Foyer's doorways and the Storeroom's
    single leaf (MuseumLayout.Doors). Sizes match services/Doors: a pair leaf is width/2 - 0.1
    wide and DoorHeight - 0.1 tall (Pair for the 12-wide doorways, Wide for the 20-wide one); the
    single one is width - 0.35 by its `height`."""
    pair = Mesh("DoorLeaf_Pair")
    door_leaf(pair, 5.9, 23.9, cols=1)
    single = Mesh("DoorLeaf_Single")
    door_leaf(single, 11.65, 21.3, cols=2)
    wide = Mesh("DoorLeaf_Wide")  # the pair in the Long Gallery's 20-wide doorway to the Foyer
    door_leaf(wide, 9.9, 23.9, cols=2)
    objs = [pair.finish(coll, mat), single.finish(coll, mat), wide.finish(coll, mat)]
    # side by side for the previews (run_corr.py puts each back on the origin before exporting)
    objs[1].location = (8.0, 0, 0)
    objs[2].location = (22.0, 0, 0)
    return objs


DOORS = {"box": (0, 0, 80, 30), "ceiling": 26, "candles": [(4.0, -8.0, 10.0), (14.0, -8.0, 10.0)]}


# ------------------------------------------------------------------ helpers for both corridors
def gilt_frame(m, M, w, h, colour="Gold", inner="GoldDark", depth=0.35, rim=0.45):
    """A picture frame in M's plane (local x right, y up, z out of the wall): four mitred-looking
    bars round a w x h opening, a darker sight edge inside."""
    for sx in (-1, 1):
        obox(m, M, (sx * (w / 2 + rim / 2), 0, depth / 2), (rim, h + 2 * rim, depth), colour, bevel=0.06)
    for sy in (-1, 1):
        obox(m, M, (0, sy * (h / 2 + rim / 2), depth / 2), (w, rim, depth), colour, bevel=0.06)
    for sx in (-1, 1):  # the sight edge, just inside the opening (the sides run past the top and bottom)
        obox(m, M, (sx * (w / 2 - 0.06), 0, depth * 0.3), (0.12, h, depth * 0.6), inner)
    for sy in (-1, 1):
        obox(m, M, (0, sy * (h / 2 - 0.06), depth * 0.3), (w - 0.24, 0.12, depth * 0.6), inner)


def picture_light(m, gw, M, w, top):
    """A brass picture light over a frame: two arms from the wall and a hood, glowing underneath."""
    for sx in (-1, 1):
        m.rod(M @ Vector((sx * w * 0.3, top + 0.2, 0.05)), M @ Vector((sx * w * 0.3, top + 0.75, 1.05)), 0.06, "Brass", seg=6)
    obox(m, M, (0, top + 0.85, 1.15), (w * 0.8, 0.32, 0.5), "Brass", bevel=0.06)
    obox(gw, M, (0, top + 0.66, 1.15), (w * 0.8 - 0.2, 0.06, 0.32), "Cream")
    return M @ Vector((0, top + 0.3, 1.2))


def portrait(m, M, w, h, who):
    """A painted portrait of a skeleton gentleman or lady: a dark canvas, the sculpted skull,
    dark shoulders, a white collar and a cravat or a bonnet, in relief."""
    obox(m, M, (0, 0, 0.05), (w, h, 0.1), "Plum")
    obox(m, M, (0, -h * 0.05, 0.11), (w * 0.86, h * 0.8, 0.02), "WallpaperDark")  # the painted backdrop
    sh = [(-w * 0.44, -h / 2 + 0.05), (w * 0.44, -h / 2 + 0.05), (w * 0.4, -h * 0.18), (w * 0.24, -h * 0.05),
          (-w * 0.24, -h * 0.05), (-w * 0.4, -h * 0.18)]
    m.blade(sh, 0.1, "Black", M @ Matrix.Translation((0, 0, 0.17)))  # the coat
    m.blade([(-w * 0.12, -h * 0.05), (w * 0.12, -h * 0.05), (0, -h * 0.26)], 0.08, "Paper",
            M @ Matrix.Translation((0, 0, 0.24)))  # the collar
    hs = h * 0.34
    tmp = Mesh("_tmp")  # the skull in low relief: faced out of the canvas, pressed to a third of its depth
    tmp.skull((0, 0, 0), hs, "Ivory", rz=180, socket="Black")
    _merge(m, tmp, M @ Matrix.Translation((0, h * 0.13, 0.5)) @ Matrix.Diagonal((1, 1, 0.35, 1)) @ YZ)
    if who == "tophat":
        obox(m, M, (0, -h * 0.13, 0.3), (w * 0.12, h * 0.05, 0.1), "Velvet")  # the cravat
        top = h * 0.13 + hs * 0.55
        obox(m, M, (0, top + 0.05, 0.5), (w * 0.5, 0.15, 0.9), "Black")  # the brim
        obox(m, M, (0, top + h * 0.13, 0.5), (w * 0.34, h * 0.24, 0.7), "Black")  # the crown
        obox(m, M, (0, top + 0.25, 0.86), (w * 0.35, 0.22, 0.02), "Velvet")  # the band
    else:
        # the bonnet: a deep brim framing the skull from ear to ear, a ruched crown behind it
        cy = h * 0.13
        outer = [(math.cos(math.radians(a)) * w * 0.36, cy + math.sin(math.radians(a)) * h * 0.25) for a in range(-15, 196, 15)]
        inner = [(math.cos(math.radians(a)) * w * 0.25, cy + math.sin(math.radians(a)) * h * 0.18) for a in range(195, -16, -15)]
        m.blade(outer + inner, 0.3, "BankerGreen", M @ Matrix.Translation((0, 0, 0.45)))
        for k in range(7):  # pleats round the brim
            a = math.radians(-5 + k * 31.7)
            p0 = M @ Vector((math.cos(a) * w * 0.26, cy + math.sin(a) * h * 0.185, 0.62))
            p1 = M @ Vector((math.cos(a) * w * 0.35, cy + math.sin(a) * h * 0.245, 0.62))
            m.rod(p0, p1, 0.06, "LeafDark", seg=4)
        for sx in (-1, 1):  # the ribbon under the chin
            m.blade([(0, -h * 0.03), (sx * w * 0.12, h * 0.02), (sx * w * 0.1, -h * 0.09)], 0.06, "Velvet",
                    M @ Matrix.Translation((0, 0, 0.32)))
        obox(m, M, (0, -h * 0.16, 0.3), (w * 0.2, h * 0.03, 0.06), "Paper")  # a lace edge


def fossil_plate(m, M, w, h, kind, seed):
    """A natural-history plate behind glass: a paper mount with a specimen drawn in relief."""
    obox(m, M, (0, 0, 0.04), (w, h, 0.08), "Paper")
    F = M @ Matrix.Translation((0, h * 0.06, 0.1))
    if kind == "ammonite":
        tmp = Mesh("_tmp")  # ammonite() faces +Y: build it at the origin, turn it onto the plate
        ammonite(tmp, (0, 0, 0), min(w, h) * 0.3, shell="Fossil", ridge="FossilDark", back=True)
        _merge(m, tmp, F @ Matrix.Translation((0, 0, 0.12)) @ YZ)
    elif kind == "fern":
        for k in range(7):
            yk = -h * 0.3 + k * h * 0.09
            for sx in (-1, 1):
                Ml = F @ Matrix.Translation((0, yk, 0)) @ Matrix.Rotation(math.radians(90 - sx * 60), 4, "Z")
                m.blade(leaf_outline(w * 0.28 * (1 - k * 0.08), 0.35), 0.03, "LeafDark", Ml)
        m.rod(F @ Vector((0, -h * 0.36, 0.02)), F @ Vector((0, h * 0.32, 0.02)), 0.05, "LeafDark", seg=4)
    else:  # a long bone, with its label line under it
        a, b = F @ Vector((-w * 0.25, -h * 0.25, 0.3)), F @ Vector((w * 0.25, h * 0.25, 0.3))
        bone(m, a, b, r=min(w, h) * 0.06, colour="Fossil", side=tuple(M.to_3x3() @ Vector((1, -1, 0))))
    obox(m, M, (0, -h * 0.4, 0.09), (w * 0.5, 0.06, 0.02), "Black")  # the hand-written label


# turns a shape drawn facing +Y with +Z up (face_plane's way) to face +Z with +Y up (a frame's way);
# a half turn about the y=z diagonal, so it also runs left-right the other way
YZ = Matrix.Rotation(math.pi, 4, Vector((0, 1, 1)).normalized())


def _merge(m, src, M):
    """Append Mesh src's geometry to m, moved by M."""
    t = src.bm.copy()
    bmesh.ops.transform(t, matrix=M, verts=t.verts)
    t.to_mesh(m._scratch)
    t.free()
    m.bm.from_mesh(m._scratch)
    src.bm.free()
    bpy.data.meshes.remove(src._scratch)


def silhouette_frame(m, M, who):
    """A Victorian silhouette (cream oval, black skull profile) in a small gilt frame."""
    obox(m, M, (0, 0, 0.04), (5.0, 6.6, 0.08), "Ink")
    sil = Mesh("_tmp")
    silhouette(sil, (0, 0, 0), 0.0, who)
    # silhouette() draws upright in the XZ plane, its front toward -Y (face_plane turns a blade's
    # +z to -Y); a quarter turn about x puts that front on the frame's +Z with its top up
    _merge(m, sil, M @ Matrix.Translation((0, 0, 0.12)) @ Matrix.Rotation(math.radians(-90), 4, "X"))
    gilt_frame(m, M, 5.0, 6.6, rim=0.4, depth=0.3)


# ------------------------------------------------------------------ THE LONG GALLERY
# World: x -12.5..32.5 inside, z 2790.5..2889.5; anchor at world (10, 2840) = plan (360, 280).
# Three parts: the long run (x -22.5..-3.5, y -42.5..49.5), the bend (x -3.5..22.5, y -42.5..-22.5)
# and the last stretch to the Foyer (x 2.5..22.5, y -49.5..-42.5). Doorways: the Café on the west
# wall (y -4..8), the Storeroom on the east wall (y -3..9); Dino Hall open at y 49.5, the Foyer at
# y -49.5 (its swing doors). The greybox pilasters (1.5 wide, 1 deep) stand at y 40, 20, -20 on
# both long walls and at x -3 on the bend's north and south walls: each gets a walnut casing.
GALLERY = {
    "box": (314, 180, 92, 200), "ceiling": 24, "anchor": (360, 280),
    "candles": [(-13.0, 30.0, 14.0), (-13.0, 0.0, 14.0), (-13.0, -30.0, 14.0), (10.0, -32.0, 14.0)],
}
GL_STOPS = []
GL_LIGHTS = []

GL_WEST = ("y", -22.5, 1, -42.5, 49.5)
GL_EAST = ("y", -3.5, -1, -22.5, 49.5)
GL_NORTH2 = ("x", -22.5, -1, -3.5, 22.5)
GL_SOUTH = ("x", -42.5, 1, -22.5, 2.5)
GL_WEST3 = ("y", 2.5, 1, -49.5, -42.5)
GL_EAST3 = ("y", 22.5, -1, -49.5, -22.5)
GL_CAFE = (-4.0, 8.0, 21.5)  # u range, lintel underside (the Café's own lining comes to 21.5)
GL_STORE = (-3.0, 9.0, 21.4)  # the Storeroom's lining comes to 21.4
GL_PILASTERS = [(GL_WEST, 40.0, 1.0), (GL_WEST, 20.0, 1.0), (GL_WEST, -20.0, 1.0),
                (GL_EAST, 40.0, 1.0), (GL_EAST, 20.0, 1.0), (GL_EAST, -20.0, 1.0),
                (GL_NORTH2, -3.0, 1.5), (GL_SOUTH, -3.0, 1.5)]  # (wall, u, how far the greybox one stands out)


def gl_doorway(wd, ex, wall, u_a, u_b, top, signs_key=None, words=None):
    """A doorway off the gallery: walnut linings through the wall, an oak architrave with plinth
    blocks and a corniced head, a slate threshold; a brass name plate on the head."""
    for u, s in ((u_a, -1), (u_b, 1)):
        lo, hi = (u - 0.6, u + 0.1) if s < 0 else (u - 0.1, u + 0.6)
        wbox(wd, wall, lo, hi, 0, top, -1.03, 0.0, "WalnutDark", bevel=0.03)
        lo, hi = (u - 1.6, u + 0.1) if s < 0 else (u - 0.1, u + 1.6)
        wbox(wd, wall, lo, hi, 0, top + 1.5, 0.0, 0.45, "Oak", bevel=0.06)
        lo, hi = (u - 1.75, u + 0.15) if s < 0 else (u - 0.15, u + 1.75)
        wbox(wd, wall, lo, hi, 0, 1.5, 0.0, 0.6, "WalnutDark", bevel=0.05)
    wbox(wd, wall, u_a - 0.6, u_b + 0.6, top, CORRIDOR_WALL_H - 0.3, -1.03, 0.0, "WalnutDark")
    wbox(wd, wall, u_a + 0.1, u_b - 0.1, top - 0.01, top + 1.5, 0.0, 0.45, "Oak", bevel=0.06)
    wbox(wd, wall, u_a - 1.9, u_b + 1.9, top + 1.5, top + 1.85, -0.05, 0.7, "GoldDark", bevel=0.04)
    wbox(wd, wall, u_a - 1.9, u_b + 1.9, top + 1.85, CORRIDOR_WALL_H - 0.3, 0.0, 0.5, "WalnutDark")
    wbox(wd, wall, u_a, u_b, 0, 0.24, -1.03, 0.25, "Slate")
    if signs_key:
        mid = (u_a + u_b) / 2
        wbox(ex, wall, mid - 2.4, mid + 2.4, top + 0.3, top + 1.2, 0.45, 0.55, "Brass", bevel=0.03)
        c = wall_point(wall, mid, top + 0.75, 0.56)
        sign_face(signs_key, words, tuple(c), tuple(wall_normal(wall)), (0, 0, 1), 4.4, 0.75, "brass")


def gl_pilaster(wd, wall, u, out):
    """A walnut pilaster cased round a greybox one: plinth, shaft with a sunk panel, gilt capital."""
    o = out + 0.25
    wbox(wd, wall, u - 1.25, u + 1.25, 0, 1.4, 0.0, o + 0.2, "WalnutDark", bevel=0.06)
    wbox(wd, wall, u - 1.0, u + 1.0, 1.4, 20.6, 0.0, o, "Walnut", bevel=0.05)
    wbox(wd, wall, u - 0.6, u + 0.6, 2.4, 19.6, o - 0.02, o + 0.06, "WalnutDark")
    wbox(wd, wall, u - 1.3, u + 1.3, 20.6, 21.6, 0.0, o + 0.25, "GoldDark", bevel=0.06)
    GL_STOPS.append({"at": [round(v, 3) for v in wall_point(wall, u, 10.8, o / 2)],
                     "size": [round(v, 3) for v in ((2.0, o, 21.6) if wall[0] == "x" else (o, 2.0, 21.6))]})


def gl_hang(m, gw, wall, u, z, w, h, kind, seed=0, light=True):
    """Hang a picture on a wall at (u, z): its frame, its picture, a picture light over it."""
    M = facing(tuple(wall_point(wall, u, z, 0.32)), wall_normal(wall))
    if kind in ("tophat", "bonnet"):
        portrait(m, M, w, h, kind)
        gilt_frame(m, M, w, h, rim=0.8, depth=0.55)
    elif kind.startswith("sil_"):
        silhouette_frame(m, M, kind[4:])
    else:
        fossil_plate(m, M, w, h, kind, seed)
        gilt_frame(m, M, w, h, colour="WalnutDark", inner="Gold", rim=0.4, depth=0.3)
    if light:
        p = picture_light(m, gw, M, w, h / 2 + 0.5 if kind not in ("tophat", "bonnet") else h / 2 + 0.9)
        return p
    return None


def build_gallery(coll, mat):
    GL_STOPS.clear()
    GL_LIGHTS.clear()
    H = CORRIDOR_WALL_H
    CEIL = 23.6
    wd = Mesh("LongGallery_Walls")
    pp = Mesh("LongGallery_Paper")
    cl = Mesh("LongGallery_Ceiling")
    fl = Mesh("LongGallery_Floor")
    so = Mesh("LongGallery_Solid")
    ex = Mesh("LongGallery_Exhibits")
    gw = Mesh("LongGallery_LampGlow")
    LAMPGLOW["mesh"] = gw
    walls = [
        (GL_WEST, ("concave", "open"), [(GL_CAFE[0] - 0.3, GL_CAFE[1] + 0.3, 0, H)]),
        (GL_EAST, ("convex", "open"), [(GL_STORE[0] - 0.3, GL_STORE[1] + 0.3, 0, H)]),
        (GL_NORTH2, ("convex", "concave"), []),
        (GL_SOUTH, ("concave", "convex"), []),
        (GL_WEST3, ("open", "convex"), []),
        (GL_EAST3, ("open", "concave"), []),
    ]
    # --- the walls: a walnut skirting and panelled dado under a rail; green striped wallpaper to a
    #     gilt picture rail; a dark frieze; a stepped walnut cornice
    for wall, ends, ops in walls:
        cwall_band(wd, wall, ends, 0, 0.6, 0.42, "WalnutDark", ops)
        cwall_band(wd, wall, ends, 0.6, 3.8, 0.26, "Walnut", ops)
        coursed(wd, wall, ends, 0.95, 3.45, ops, 2.5, (3.2,), ("WalnutDark",), 0.26, 0.07, 5.0, gap=0.5)
        cwall_band(wd, wall, ends, 3.8, 4.25, 0.4, "Oak", ops)
        cwall_band(pp, wall, ends, 4.25, 15.0, 0.2, "Wallpaper", ops)
        coursed(pp, wall, ends, 4.25, 15.0, ops, 10.75, (1.6,), ("WallpaperDark",), 0.2, 0.08, 7.0, gap=1.1, vgap=0.0)
        cwall_band(wd, wall, ends, 15.0, 15.4, 0.36, "GoldDark", ops)
        cwall_band(pp, wall, ends, 15.4, 21.4, 0.2, "WallpaperDark", ops)
        cwall_band(wd, wall, ends, 21.4, 22.3, 0.5, "Walnut", ops)
        cwall_band(wd, wall, ends, 22.3, CEIL + 0.1, 0.85, "WalnutDark", ops)
    wall_stops(GL_STOPS, walls, H)
    gl_doorway(wd, ex, GL_WEST, GL_CAFE[0], GL_CAFE[1], GL_CAFE[2], "CafeDoor", ["CAFÉ"])
    gl_doorway(wd, ex, GL_EAST, GL_STORE[0], GL_STORE[1], GL_STORE[2], "StoreDoor", ["STOREROOM"])
    # STAFF ONLY by the Storeroom door
    M = facing(tuple(wall_point(GL_EAST, 11.6, 6.6, 0.3)), wall_normal(GL_EAST))
    obox(ex, M, (0, 0, 0.03), (2.4, 0.9, 0.06), "Brass", bevel=0.02)
    sign_face("StaffOnly", ["STAFF ONLY"], tuple(M @ Vector((0, 0, 0.07))), tuple(wall_normal(GL_EAST)), (0, 0, 1), 2.2, 0.7, "brass")
    for wall, u, out in GL_PILASTERS:
        gl_pilaster(wd, wall, u, out)

    # --- the ceiling: dark plaster between walnut beams over each pair of pilasters
    regions = [(-22.5, -3.5, -42.5, 49.5), (-3.5, 22.5, -42.5, -22.5), (2.5, 22.5, -49.5, -42.5)]
    for x0, x1, y0, y1 in regions:
        cl.box(((x0 + x1) / 2, (y0 + y1) / 2, CEIL + 0.1), (x1 - x0, y1 - y0, 0.2), "Plum")
        GL_STOPS.append({"at": [(x0 + x1) / 2, (y0 + y1) / 2, CEIL - 0.13], "size": [x1 - x0, y1 - y0, 0.1]})
    for y in (40.0, 20.0, -20.0):
        cl.box((-13.0, y, 22.95), (19.0 - 1.8, 1.8, 1.3), "WalnutDark", bevel=0.05)
        cl.box((-13.0, y, 22.25), (19.0 - 1.8, 1.1, 0.12), "GoldDark")
    cl.box((-3.0, -32.5, 22.95), (1.8, 20.0 - 1.8, 1.3), "WalnutDark", bevel=0.05)  # across the bend
    cl.box((-3.0, -32.5, 22.25), (1.1, 20.0 - 1.8, 0.12), "GoldDark")

    # --- the floor: dark parquet in long boards, a red runner with a dark border along the walk
    for x0, x1, y0, y1 in regions:
        fl.box(((x0 + x1) / 2, (y0 + y1) / 2, 0.03), (x1 - x0, y1 - y0, 0.06), "Black")
        GL_STOPS.append({"at": [(x0 + x1) / 2, (y0 + y1) / 2, 0.1], "size": [x1 - x0, y1 - y0, 0.2]})
    for x0, x1, y0, y1 in regions:
        along_y = (y1 - y0) > (x1 - x0)
        if along_y:
            n = int(round((x1 - x0) / 1.2))
            bw = (x1 - x0) / n
            for i in range(n):
                xc = x0 + (i + 0.5) * bw
                y = y0
                k = 0
                while y < y1 - 0.05:
                    L = min((4.0, 6.0, 5.0)[int(_rnd(i, k, 2) * 3)] if not (k == 0 and i % 2) else 2.5, y1 - y)
                    fl.box((xc, y + L / 2, 0.1), (bw - 0.06, L - 0.06, 0.08), "Parquet" if _rnd(i, k, 4) > 0.2 else "WalnutDark")
                    y += L
                    k += 1
        else:
            n = int(round((y1 - y0) / 1.2))
            bw = (y1 - y0) / n
            for i in range(n):
                yc = y0 + (i + 0.5) * bw
                x = x0
                k = 0
                while x < x1 - 0.05:
                    L = min((4.0, 6.0, 5.0)[int(_rnd(i, k, 6) * 3)] if not (k == 0 and i % 2) else 2.5, x1 - x)
                    fl.box((x + L / 2, yc, 0.1), (L - 0.06, bw - 0.06, 0.08), "Parquet" if _rnd(i, k, 8) > 0.2 else "WalnutDark")
                    x += L
                    k += 1
    # the runner: three pieces that meet without overlapping
    for x0, x1, y0, y1 in ((-17.0, -9.0, -36.5, 48.5), (-9.0, 16.5, -36.5, -28.5), (8.5, 16.5, -48.5, -36.5)):
        fl.box(((x0 + x1) / 2, (y0 + y1) / 2, 0.17), (x1 - x0, y1 - y0, 0.06), "CarpetDark")
    for x0, x1, y0, y1 in ((-16.4, -9.6, -35.9, 47.9), (-9.6, 15.9, -35.9, -29.1), (9.1, 15.9, -47.9, -35.9)):
        fl.box(((x0 + x1) / 2, (y0 + y1) / 2, 0.22), (x1 - x0, y1 - y0, 0.06), "Carpet")

    # --- the pictures: portraits of the museum's skeleton gentry at the ends of the two views,
    #     fossil plates and silhouettes along the walls, each under a brass picture light
    # (the user, 2026-11-25: "just put the portraits and you can space them out. Not every part of
    # the hallway has to have" one; the fern and the bones stay, the ammonite shells and the
    # gallery's card went: "let people get what they want from it")
    hang = [
        (GL_WEST, 30.0, 8.5, 0, 0, "sil_tophat"), (GL_WEST, 14.2, 9.0, 4.0, 5.2, "fern"),
        (GL_WEST, -31.5, 8.5, 0, 0, "sil_bonnet"),
        (GL_EAST, 34.0, 9.0, 4.0, 5.2, "bone"), (GL_EAST, -11.8, 8.5, 0, 0, "sil_monocle"),
        (GL_SOUTH, -13.0, 10.4, 7.0, 9.4, "tophat"),
        (GL_NORTH2, 11.5, 9.0, 4.0, 5.2, "bone"),
        (GL_EAST3, -32.5, 10.4, 7.0, 9.4, "bonnet"),
    ]
    for k, (wall, u, z, w, h, kind) in enumerate(hang):
        if kind.startswith("sil_"):
            w, h = 5.0, 6.6
        p = gl_hang(ex, gw, wall, u, z, w, h, kind, seed=k)
        if p is not None:  # every picture light casts light (they are fewer now)
            GL_LIGHTS.append(tuple(round(v, 3) for v in p))

    # --- benches down the middle
    museum_bench(so, -13.0, 30.0, rz=90)
    museum_bench(so, -13.0, -14.0, rz=90)
    LAMPGLOW.pop("mesh", None)

    objs = [m_.finish(coll, mat) for m_ in (wd, pp, cl, fl, so, ex, gw)]
    anchor = Mesh("LongGallery_Anchor")
    anchor.box((0, 0, 0), (0.2, 0.2, 0.2), "Ink")
    objs.append(anchor.finish(coll, mat))
    return objs


# ------------------------------------------------------------------ THE TOMB TUNNEL
# World: x -132.5..-87.5, z 2780.5..2814.5; anchor at world (-110, 2797.5) = plan (120, 195).
# Three parts: A along Egypt's wall (x -22.5..22.5, y 4..17), B down the east side
# (x 7.5..22.5, y -17..4), C back west to the Café (x -12.5..7.5, y -17..-4). Egypt's doorway is
# on the north wall x -23..-7 (Egypt lines it through the wall), the Café's on the south wall
# x -12.5..2.5 (the Café lines it). Sandstone blocks over a granite plinth, the Egyptian block
# border, a painted band of glyph columns, a cornice in stripes; a lapis ceiling between stone
# beams, flagstones with drifted sand. A coffin lid stands against the east wall, canopic jars sit
# on a ledge in the last stretch, brass museum lamps on the walls.
TOMB = {
    "box": (74, 160, 92, 70), "ceiling": 24, "anchor": (120, 195),
    "candles": [(-12.0, 12.0, 14.0), (16.0, 8.0, 14.0), (15.0, -10.0, 14.0), (-4.0, -12.0, 14.0)],
}
TT_STOPS = []
TT_LIGHTS = []

TT_N = ("x", 17.0, -1, -22.5, 22.5)
TT_WA = ("y", -22.5, 1, 4.0, 17.0)
TT_SA = ("x", 4.0, 1, -22.5, 7.5)
TT_WB = ("y", 7.5, 1, -4.0, 4.0)
TT_NC = ("x", -4.0, -1, -12.5, 7.5)
TT_WC = ("y", -12.5, 1, -17.0, -4.0)
TT_S = ("x", -17.0, 1, -12.5, 22.5)
TT_E = ("y", 22.5, -1, -17.0, 17.0)


def canopic_jar(m, x, y, z, head, seed):
    """A canopic jar: a turned alabaster body with shoulders, a painted column of glyphs down its
    front (toward -y) and a lid carved as one of the four sons of Horus."""
    lathe(m, (x, y, z), [(0, 0), (0.34, 0), (0.38, 0.1), (0.55, 0.5), (0.62, 1.0), (0.58, 1.5), (0.44, 1.85),
                         (0.38, 1.95), (0, 1.95)], "Travertine", seg=16)
    m.cyl((x, y, z + 2.02), 0.4, 0.14, "Ochre", seg=14)
    glyph_column(m, facing((x, y - 0.66, z + 0.5), (0, -1, 0)), 1.0, 0.42, 70.0 + seed, colour="Lapis", frame="Ochre")
    hz = z + 2.45
    if head == "human":  # Imsety: a lapis wig, a gold face
        m.sphere((x, y + 0.04, hz + 0.05), 0.42, "Lapis", seg=12, sz=1.15)
        m.sphere((x, y - 0.18, hz - 0.02), 0.3, "Ochre", seg=10, sz=1.2)
        for sx in (-1, 1):
            m.box((x + sx * 0.3, y - 0.05, hz - 0.45), (0.18, 0.3, 0.5), "Lapis")  # the wig's lappets
    elif head == "jackal":  # Duamutef
        m.sphere((x, y, hz), 0.36, "Black", seg=10)
        m.cyl((x, y - 0.4, hz - 0.08), 0.15, 0.55, "Black", seg=8, axis="Y", r2=0.08)
        for sx in (-1, 1):
            m.cyl((x + sx * 0.2, y + 0.05, hz + 0.42), 0.13, 0.5, "Black", seg=6, r2=0.02)
    elif head == "falcon":  # Qebehsenuef
        m.sphere((x, y, hz), 0.38, "TravertineDark", seg=10, sz=1.1)
        m.cyl((x, y - 0.42, hz - 0.08), 0.12, 0.32, "Gold", seg=6, axis="Y", r2=0.02)
        for sx in (-1, 1):
            m.sphere((x + sx * 0.17, y - 0.3, hz + 0.08), 0.06, "Black", seg=6)
    else:  # Hapy, the baboon
        m.sphere((x, y, hz), 0.4, "SandDark", seg=10, sz=1.05)
        m.sphere((x, y - 0.3, hz - 0.1), 0.2, "Sand", seg=8)
        for sx in (-1, 1):
            m.sphere((x + sx * 0.36, y, hz + 0.05), 0.12, "SandDark", seg=6)


def tt_border(m, wall, ends, z0, z1, depth, ops, cell=0.9):
    """Egypt's block border (lapis, red, faience, gold with sand between) on a corridor wall."""
    a, b = band_range(wall, ends, depth)
    cols = ("Lapis", "TileRed", "Faience", "Gold")
    for pu0, pu1, za, zb in band_pieces(a, b, z0, z1, ops):
        n = max(1, int((pu1 - pu0) / cell))
        step = (pu1 - pu0) / n
        for k in range(n):
            for ua, ub, col in ((pu0 + k * step, pu0 + (k + 0.18) * step, "Sand"),
                                (pu0 + (k + 0.18) * step, pu0 + (k + 1) * step, cols[k % 4])):
                wbox(m, wall, ua, ub, za, zb, 0.0, depth, col)


def build_tomb(coll, mat):
    TT_STOPS.clear()
    TT_LIGHTS.clear()
    H = CORRIDOR_WALL_H
    CEIL = 23.6
    wd = Mesh("TombTunnel_Walls")
    bk = Mesh("TombTunnel_Blocks")
    dec = Mesh("TombTunnel_Decor")
    cl = Mesh("TombTunnel_Ceiling")
    fl = Mesh("TombTunnel_Floor")
    so = Mesh("TombTunnel_Solid")
    ex = Mesh("TombTunnel_Exhibits")
    gw = Mesh("TombTunnel_LampGlow")
    LAMPGLOW["mesh"] = gw
    walls = [
        (TT_N, ("open", "concave"), [(-23.0, -6.8, 0, H)]),
        (TT_WA, ("concave", "open"), []),
        (TT_SA, ("concave", "convex"), []),
        (TT_WB, ("convex", "convex"), []),
        (TT_NC, ("concave", "convex"), []),
        (TT_WC, ("open", "concave"), []),
        (TT_S, ("open", "concave"), [(-12.9, 2.9, 0, H)]),
        (TT_E, ("concave", "concave"), []),
    ]
    for wall, ends, ops in walls:
        cwall_band(wd, wall, ends, 0, 1.2, 0.45, "Black", ops)  # the granite plinth
        cwall_band(wd, wall, ends, 1.2, 1.45, 0.5, "Slate", ops)
        cwall_band(bk, wall, ends, 1.45, 15.0, 0.22, "TravertineDark", ops)  # the mortar behind
        coursed(bk, wall, ends, 1.45, 15.0, ops, 1.36, (2.4, 3.2, 2.8, 3.6), ("Sand", "Sand", "SandDark", "Travertine"),
                0.22, 0.14, 11.0 + wall[1])
        cwall_band(wd, wall, ends, 15.0, 15.25, 0.5, "Ochre", ops)
        tt_border(dec, wall, ends, 15.25, 16.45, 0.42, ops)
        cwall_band(wd, wall, ends, 16.45, 16.7, 0.5, "Ochre", ops)
        cwall_band(wd, wall, ends, 16.7, 20.8, 0.3, "Ochre", ops)  # the painted band
        # its glyph columns, between the openings
        a, b = band_range(wall, ends, 0.3)
        for pu0, pu1, z0, z1 in band_pieces(a + 0.8, b - 0.8, 16.7, 20.8, ops):
            n = max(1, int((pu1 - pu0) / 1.6))
            step = (pu1 - pu0) / n
            for k in range(n):
                u = pu0 + (k + 0.5) * step
                Mg = facing(tuple(wall_point(wall, u, 17.0, 0.3)), wall_normal(wall))
                glyph_column(dec, Mg, 3.5, 1.0, 13.0 + u + wall[1], colour="Lapis", frame="TileRed")
        cwall_band(wd, wall, ends, 20.8, 21.2, 0.42, "TileRed", ops)
        cwall_band(wd, wall, ends, 21.2, 22.3, 0.6, "Lapis", ops)
        cwall_band(wd, wall, ends, 22.3, CEIL + 0.1, 0.9, "Ochre", ops)
    wall_stops(TT_STOPS, walls, H)

    # --- the ceiling: dark lapis between stone beams
    regions = [(-22.5, 22.5, 4.0, 17.0), (7.5, 22.5, -17.0, 4.0), (-12.5, 7.5, -17.0, -4.0)]
    for x0, x1, y0, y1 in regions:
        cl.box(((x0 + x1) / 2, (y0 + y1) / 2, CEIL + 0.1), (x1 - x0, y1 - y0, 0.2), "Lapis")
        TT_STOPS.append({"at": [(x0 + x1) / 2, (y0 + y1) / 2, CEIL - 0.13], "size": [x1 - x0, y1 - y0, 0.1]})
    for x in (-18.0, -12.0, -6.0, 0.0, 6.0, 12.0, 17.5):  # across part A (north-south beams)
        cl.box((x, 10.5, 23.05), (1.4, 13.0 - 1.8, 1.1), "TravertineDark", bevel=0.05)
    for y in (-1.0, -7.0, -13.0):  # across part B
        cl.box((15.0, y, 23.05), (15.0 - 1.8, 1.4, 1.1), "TravertineDark", bevel=0.05)
    for x in (-7.0, -1.0):  # across part C
        cl.box((x, -10.5, 23.05), (1.4, 13.0 - 1.8, 1.1), "TravertineDark", bevel=0.05)

    # --- the floor: flagstones over a dark bed, sand drifted into the corners
    for x0, x1, y0, y1 in regions:
        fl.box(((x0 + x1) / 2, (y0 + y1) / 2, 0.03), (x1 - x0, y1 - y0, 0.06), "Black")
        TT_STOPS.append({"at": [(x0 + x1) / 2, (y0 + y1) / 2, 0.1], "size": [x1 - x0, y1 - y0, 0.2]})
        nx, ny = max(1, int(round((x1 - x0) / 3.0))), max(1, int(round((y1 - y0) / 3.0)))
        tx, ty = (x1 - x0) / nx, (y1 - y0) / ny
        for i in range(nx):
            for j in range(ny):
                col = "SandDark" if _rnd(i + int(x0), j + int(y0), 9) > 0.35 else "TravertineDark"
                fl.box((x0 + (i + 0.5) * tx, y0 + (j + 0.5) * ty, 0.1), (tx - 0.12, ty - 0.12, 0.08), col)
    # in the corners, each kept within 0.4 of the wall faces (the lumps reach 1.28 of the radius)
    for k, (x, y, rx, ry) in enumerate(((-19.83, 5.65, 2.4, 1.6), (20.08, 15.48, 2.2, 1.5), (19.57, -15.1, 2.6, 1.8),
                                         (-10.34, -5.39, 2.0, 1.4))):
        sand_drift(ex, (x, y), rx, ry, 0.35, 3.0 + k, colour="SandDark")

    # --- the coffin lid, standing on a stone block against the east wall, facing the bend
    so.box((21.2, -2.0, 0.65), (2.4, 4.0, 1.3), "Travertine", bevel=0.08)  # over the plinth (1.2), not flush
    Mc = facing((21.0, -2.0, 1.3), (-1, 0, 0))
    anthropoid(so, ex, Mc, 7.5)
    lectern_sign(so, 18.0, -7.5, 20, "CoffinCard", ["COFFIN LID", "OF A TEMPLE SINGER"])
    # --- the canopic jars on a ledge in the last stretch, against the stone between the bends
    so.box((-2.5, -5.6, 1.6), (9.0, 2.4, 3.2), "TravertineDark", bevel=0.08)
    so.box((-2.5, -5.6, 3.3), (9.4, 2.7, 0.2), "Travertine", bevel=0.04)
    for k, head in enumerate(("human", "baboon", "jackal", "falcon")):
        canopic_jar(ex, -6.0 + k * 2.3, -5.6, 3.4, head, k)
    # --- brass museum lamps on the walls (their tulip shades glow; four cast light)
    for x, y, face in ((2.0, 17.0, -1), (16.0, 17.0, -1), (-8.0, 4.0, 1), (8.0, -17.0, 1)):
        wall_lamp(so, x, y + face * 0.45, 11.0, face)
        TT_LIGHTS.append((x, y + face * (0.45 + 1.2), 12.75))
    for x, y, face in ((22.5, 6.0, -1), (22.5, -11.0, -1)):
        wall_lamp_x(so, x + face * 0.45, y, 11.0, face)
        TT_LIGHTS.append((x + face * (0.45 + 1.2), y, 12.75))
    # --- the way signs: painted plaques by each doorway
    for key, wall, u, z, words in (("ToCafe", TT_SA, -15.0, 8.0, ["TO THE CAFÉ"]), ("ToEgypt", TT_NC, -2.5, 9.5, ["TO ANCIENT EGYPT"])):
        M = facing(tuple(wall_point(wall, u, z, 0.36)), wall_normal(wall))
        obox(wd, M, (0, 0, 0.05), (6.2, 1.5, 0.1), "Ochre", bevel=0.03)
        obox(ex, M, (0, 0, 0.12), (5.8, 1.2, 0.04), "Ink")
        sign_face(key, words, tuple(M @ Vector((0, 0, 0.15))), tuple(wall_normal(wall)), (0, 0, 1), 5.6, 1.0, "card")
    LAMPGLOW.pop("mesh", None)

    objs = [m_.finish(coll, mat) for m_ in (wd, bk, dec, cl, fl, so, ex, gw)]
    anchor = Mesh("TombTunnel_Anchor")
    anchor.box((0, 0, 0), (0.2, 0.2, 0.2), "Ink")
    objs.append(anchor.finish(coll, mat))
    return objs


ROOMS = {"Foyer": (FOYER, build_foyer), "Baths": (BATHS, build_baths), "Viking": (VIKING, build_viking),
         "OceanHall": (OCEAN, build_ocean), "Space": (SPACE, build_space), "DinoHall": (DINO, build_dino),
         "Egypt": (EGYPT, build_egypt), "Cafe": (CAFE, build_cafe), "Storeroom": (STOREROOM, build_storeroom),
         "LongGallery": (GALLERY, build_gallery), "TombTunnel": (TOMB, build_tomb), "Doors": (DOORS, build_doors)}


# ------------------------------------------------------------------ preview
def preview_lights(coll, room):
    """Approximate the game's lighting (moonlight + warm candles) for renders only."""
    for ob in [o for o in coll.objects if o.type == "LIGHT"]:
        bpy.data.objects.remove(ob, do_unlink=True)
    W, D = room["box"][2] * SCALE / 2, room["box"][3] * SCALE / 2
    H = room["ceiling"]
    def light(name, kind, loc, energy, colour, size=1.0):
        L = bpy.data.lights.new(name, kind)
        L.energy = energy
        L.color = colour
        if kind == "AREA":
            L.size = size
        ob = bpy.data.objects.new(name, L)
        ob.location = loc
        coll.objects.link(ob)
        return ob
    light("Moon", "AREA", (0, 0, H - 1.5), 7000, (0.55, 0.68, 1.0), size=max(W, D))
    for x in range(-int(W) + 10, int(W) - 5, 20):
        for yy in (-D + 4, D - 4):
            l = light("Candle", "POINT", (x, yy, 16.5), 1800, (1.0, 0.62, 0.3))
            l.data.shadow_soft_size = 0.3
    for loc in room.get("candles", []):
        l = light("Candle", "POINT", loc, 900, (1.0, 0.6, 0.28))
        l.data.shadow_soft_size = 0.2
    S = bpy.context.scene
    world = bpy.data.worlds.get("MuseumNight") or bpy.data.worlds.new("MuseumNight")
    S.world = world
    world.use_nodes = True
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value = (0.05, 0.06, 0.1, 1)
    bg.inputs[1].default_value = 0.35
    try:
        S.render.engine = "BLENDER_EEVEE_NEXT"
    except TypeError:
        S.render.engine = "BLENDER_EEVEE"
    try:
        S.view_settings.view_transform = "Standard"
    except TypeError:
        pass
    S.render.resolution_x, S.render.resolution_y = 1280, 720


def preview_camera(name, loc, target, lens=18):
    cam = bpy.data.objects.get(name)
    if cam is None:
        cam = bpy.data.objects.new(name, bpy.data.cameras.new(name))
        bpy.context.scene.collection.objects.link(cam)
    cam.data.lens = lens
    cam.location = loc
    d = Vector(target) - Vector(loc)
    cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.camera = cam
    return cam


# ------------------------------------------------------------------ export
def export_room(name):
    objs = [o for o in bpy.data.collections[name].objects if o.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.hide_set(False)
        o.select_set(True)
    sel = [o for o in bpy.context.selected_objects]
    assert len(sel) == len(objs), ("selection mismatch", len(sel), len(objs))
    bpy.context.view_layer.objects.active = objs[0]
    os.makedirs(EXPORT, exist_ok=True)
    path = os.path.join(EXPORT, name + ".fbx")
    bpy.ops.export_scene.fbx(filepath=path, use_selection=True, object_types={"MESH"},
                             apply_unit_scale=True, global_scale=0.01, axis_forward="-Z", axis_up="Y",
                             mesh_smooth_type="FACE", bake_space_transform=True, path_mode="COPY",
                             embed_textures=True)
    tris = {o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in objs}
    return path, tris


def mirror_room(name, plane_y, cut):
    """The room as seen in its mirror: every mesh reflected through the mirror's wall plane
    (y = plane_y), faces turned back the right way, and everything standing on that wall
    itself left out (closer than `cut` to the plane), since a mirror never shows its own wall.
    The anchor stays where the room's is, so the game places it exactly like the room.
    A reflected copy is the only way a mesh room can show in a Roblox mirror: a part's CFrame
    can't hold a reflection (the Mirror controller reflects plain boxes, never meshes)."""
    src = bpy.data.collections[name]
    coll = collection(name + "Mirror")
    for ob in list(coll.objects):
        bpy.data.objects.remove(ob, do_unlink=True)
    M = Matrix.Translation((0, plane_y, 0)) @ Matrix.Diagonal((1, -1, 1, 1)) @ Matrix.Translation((0, -plane_y, 0))
    out = []
    for o in src.objects:
        if o.type != "MESH":
            continue
        new_name = o.name.replace(name + "_", name + "Mirror_")
        me = o.data.copy()
        if not o.name.endswith("_Anchor"):
            me.transform(M)
            me.flip_normals()
            bm = bmesh.new()
            bm.from_mesh(me)
            on_wall = [f for f in bm.faces if all(abs(v.co.y - plane_y) < cut for v in f.verts)]
            bmesh.ops.delete(bm, geom=on_wall, context="FACES")
            bm.to_mesh(me)
            bm.free()
        if len(me.polygons) == 0:
            bpy.data.meshes.remove(me)
            continue
        me.name = new_name
        ob = bpy.data.objects.new(new_name, me)
        coll.objects.link(ob)
        out.append(ob)
    return out


def split_case_skull(name="Foyer"):
    """THE CASE SKULL, IN THE MIRROR ONLY (the user, 2026-11-24): after mirror_room, the Skull of
    the Month in the reflected room is lifted out of <Room>Mirror_Eerie into its own mesh,
    <Room>Mirror_CaseSkull, and two eye dots go in its sockets (<Room>Mirror_CaseEyes), so the
    game (controllers/Mirror) can spin it to face you and light its eyes red. The real room keeps
    its skull baked in. The skull is every island of the Eerie mesh above the cushion inside the
    case (the cushion's own top is at 4.225); the eyes sit at the dark socket faces' centres,
    measured on the reflected skull, nudged out of the sockets."""
    mirror = name + "Mirror"
    coll = bpy.data.collections[mirror]
    for n in (mirror + "_CaseSkull", mirror + "_CaseEyes"):
        if n in bpy.data.objects:
            bpy.data.objects.remove(bpy.data.objects[n], do_unlink=True)
    o = bpy.data.objects[mirror + "_Eerie"]
    bm = bmesh.new()
    bm.from_mesh(o.data)
    seen, skull = set(), set()
    for f in bm.faces:
        if f.index in seen:
            continue
        stack, isl = [f], []
        seen.add(f.index)
        while stack:
            g = stack.pop()
            isl.append(g)
            for e in g.edges:
                for h in e.link_faces:
                    if h.index not in seen:
                        seen.add(h.index)
                        stack.append(h)
        vs = {v for g in isl for v in g.verts}
        xs, ys, zs = [v.co.x for v in vs], [v.co.y for v in vs], [v.co.z for v in vs]
        if min(xs) > -37.6 and max(xs) < -35.4 and min(zs) > 4.0 and max(zs) < 6.5 and min(ys) > -40 and max(ys) < -38:
            skull.update(g.index for g in isl)
    sk = bm.copy()
    sk.faces.ensure_lookup_table()
    bmesh.ops.delete(sk, geom=[f for f in sk.faces if f.index not in skull], context="FACES")
    me = bpy.data.meshes.new(mirror + "_CaseSkull")
    sk.to_mesh(me)
    sk.free()
    me.materials.append(o.data.materials[0])
    coll.objects.link(bpy.data.objects.new(mirror + "_CaseSkull", me))
    bm.faces.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.index in skull], context="FACES")
    bm.to_mesh(o.data)
    bm.free()
    fwd = Vector((-0.298, -0.954, 0)).normalized()  # the way the reflected skull faces
    eb = bmesh.new()
    uv = eb.loops.layers.uv.new("UVMap")
    for c in (Vector((-36.751, -39.21, 4.892)), Vector((-36.429, -39.315, 4.905))):
        t = bmesh.ops.create_uvsphere(eb, u_segments=12, v_segments=8, radius=0.085)
        bmesh.ops.translate(eb, vec=c + fwd * 0.04, verts=t["verts"])
    for f in eb.faces:
        for l in f.loops:
            l[uv].uv = uv_of("Black")
    me2 = bpy.data.meshes.new(mirror + "_CaseEyes")
    eb.to_mesh(me2)
    eb.free()
    me2.materials.append(o.data.materials[0])
    coll.objects.link(bpy.data.objects.new(mirror + "_CaseEyes", me2))


def split_founder_bust(name="Foyer", plane_y=-20.0, bust=(-47.5, 13.5)):
    """THE FOUNDER TURNS, IN THE MIRROR ONLY (the user, 2026-11-25: "maybe like the founder turns...
    his head just spins"): after mirror_room, the Founder's marble head (skull, laurel wreath and
    the top neck bones) in the reflected room is lifted out of <Room>Mirror_Solid into its own mesh,
    <Room>Mirror_BustHead, and two eye dots go in its sockets (<Room>Mirror_BustEyes), so
    controllers/Mirror can spin it to face you like the case skull. The real bust never moves.
    The head is every island of the Solid mesh within its box above the neck's base; the eyes sit
    at the centres of the two dark socket patches on the skull's face (MarbleVein faces above the
    nose, either side of the middle), nudged out along the way it faces (+x)."""
    mirror = name + "Mirror"
    coll = bpy.data.collections[mirror]
    for n in (mirror + "_BustHead", mirror + "_BustEyes"):
        if n in bpy.data.objects:
            bpy.data.objects.remove(bpy.data.objects[n], do_unlink=True)
    bx, by = bust[0], 2 * plane_y - bust[1]  # where the bust stands in the reflected room
    o = bpy.data.objects[mirror + "_Solid"]
    bm = bmesh.new()
    bm.from_mesh(o.data)
    uvl = bm.loops.layers.uv.active
    seen, head = set(), set()
    for f in bm.faces:
        if f.index in seen:
            continue
        stack, isl = [f], []
        seen.add(f.index)
        while stack:
            g = stack.pop()
            isl.append(g)
            for e in g.edges:
                for h in e.link_faces:
                    if h.index not in seen:
                        seen.add(h.index)
                        stack.append(h)
        vs = {v for g in isl for v in g.verts}
        xs, ys, zs = [v.co.x for v in vs], [v.co.y for v in vs], [v.co.z for v in vs]
        if min(xs) > bx - 2.2 and max(xs) < bx + 2.2 and min(ys) > by - 2.2 and max(ys) < by + 2.2 and min(zs) > 8.3:
            head.update(g.index for g in isl)
    vein = Vector(uv_of("MarbleVein"))
    sockets = {-1: [], 1: []}
    for f in bm.faces:
        if f.index not in head:
            continue
        c = f.calc_center_median()
        u = f.loops[0][uvl].uv
        if (Vector(u) - vein).length < 1e-4 and 9.45 < c.z < 10.3 and c.x > bx + 0.2 and abs(c.y - by) > 0.15:
            sockets[1 if c.y > by else -1].append(c.copy())
    hd = bm.copy()
    hd.faces.ensure_lookup_table()
    bmesh.ops.delete(hd, geom=[f for f in hd.faces if f.index not in head], context="FACES")
    me = bpy.data.meshes.new(mirror + "_BustHead")
    hd.to_mesh(me)
    hd.free()
    me.materials.append(o.data.materials[0])
    coll.objects.link(bpy.data.objects.new(mirror + "_BustHead", me))
    bm.faces.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.index in head], context="FACES")
    bm.to_mesh(o.data)
    bm.free()
    eyes = []
    eb = bmesh.new()
    uv = eb.loops.layers.uv.new("UVMap")
    for side in (-1, 1):
        pts = sockets[side]
        assert pts, ("no socket found", side)
        c = sum(pts, Vector()) / len(pts)
        c.x = max(p.x for p in pts)  # at the socket's mouth, not its back
        c += Vector((0.06, 0, 0))
        eyes.append(c)
        t = bmesh.ops.create_uvsphere(eb, u_segments=12, v_segments=8, radius=0.14)
        bmesh.ops.translate(eb, vec=c, verts=t["verts"])
    for f in eb.faces:
        for l in f.loops:
            l[uv].uv = uv_of("Black")
    me2 = bpy.data.meshes.new(mirror + "_BustEyes")
    eb.to_mesh(me2)
    eb.free()
    me2.materials.append(o.data.materials[0])
    coll.objects.link(bpy.data.objects.new(mirror + "_BustEyes", me2))
    return eyes


def portrait_eyes(y=19.5):
    """The three founders' silhouette portraits on the Foyer's north wall: where each one's eye
    socket is (the room's Blender coordinates, a little in front of the paper), for the mirror's
    red-eyed portraits (MuseumLayout.MirrorScares.portraitEyes). Same placement as build_foyer and
    silhouette(): the eye sits at (0.17 * 3 + 0.1, 0.33 * 3 - 0.6) on the portrait's face."""
    out = []
    for px_, tilt in ((-39, 7), (-21, -4), (-3, 12)):
        M = face_plane((px_, y - 0.78, 14.5), tilt)
        out.append(tuple(round(v, 3) for v in (M @ Vector((0.61, 0.39, 0.12)))))
    return out


def build_peeker():
    """MIRROR PEEKER: the thing that floats up behind you in the Foyer mirror after you've
    looked into it for a couple of seconds (the user 2026-11-24). A skull in a top hat and
    monocle, grinning, and a bony hand to wave with. Only the mirror ever shows it.
    Head and hand are separate meshes so the game can bob the head and wave the hand."""
    coll = collection("MirrorPeeker")
    for ob in list(coll.objects):
        bpy.data.objects.remove(ob, do_unlink=True)
    mat = palette_material()
    head = Mesh("MirrorPeeker_Head")
    head.skull((0, 0, 0), 2.0, "Ivory", detail="max")  # faces -y
    # a top hat sized to the skull (brim about one and a half heads wide), tipped back a little
    hat = Matrix.Translation((0, 0.12, 0.88)) @ Matrix.Rotation(math.radians(-12), 4, "X")
    t = bmesh.new()
    bmesh.ops.create_cone(t, cap_ends=True, cap_tris=False, segments=24, radius1=0.9, radius2=0.9, depth=0.08)
    head._commit(t, "Black", hat)
    t = bmesh.new()
    bmesh.ops.create_cone(t, cap_ends=True, cap_tris=False, segments=24, radius1=0.52, radius2=0.56, depth=1.05)
    head._commit(t, "Black", hat @ Matrix.Translation((0, 0, 0.56)))
    t = bmesh.new()
    bmesh.ops.create_cone(t, cap_ends=True, cap_tris=False, segments=24, radius1=0.535, radius2=0.535, depth=0.2)
    head._commit(t, "Velvet", hat @ Matrix.Translation((0, 0, 0.16)))  # its band
    # a monocle in the right eye socket: a solid gold ring round a lens (the user, 2026-11-24:
    # the ring of thin segments broke up in game), and a chain of real links
    head.torus((0.21, -0.95, 0.13), 0.25, 0.05, "Gold", axis="Y", seg=28, ring=10)
    head.cyl((0.21, -0.95, 0.13), 0.22, 0.03, "Glass", seg=24, axis="Y")
    a_, b_ = Vector((0.45, -0.93, 0.04)), Vector((0.7, -0.5, -0.95))
    for k in range(9):
        p_ = a_.lerp(b_, (k + 0.5) / 9) + Vector((0.04 * math.sin(k * 1.1), 0, 0))
        head.torus(tuple(p_), 0.06, 0.018, "Gold", axis="Y" if k % 2 else "X", seg=10, ring=6)
    hand = Mesh("MirrorPeeker_Hand")  # palm up, fingers up: rotated by the game to wave
    for fx in (-0.24, -0.08, 0.08, 0.24):  # the palm: four metacarpals fanning from the wrist
        hand.rod((fx * 0.5, 0, -0.25), (fx, 0, 0.27), 0.055, "Ivory", seg=6)
        hand.sphere((fx, 0, 0.27), 0.08, "Ivory", seg=8)  # knuckle
    for k in range(4):  # the little wrist bones
        hand.sphere(((k - 1.5) * 0.11, 0.02 * (k % 2), -0.3 + 0.04 * (k % 2)), 0.08, "Ivory", seg=8)
    for k, (fx, ln) in enumerate(((-0.24, 0.62), (-0.08, 0.72), (0.08, 0.7), (0.24, 0.6))):
        base = Vector((fx, 0, 0.27))
        mid = base + Vector((fx * 0.15, -0.02, ln * 0.55))
        tip = mid + Vector((fx * 0.1, -0.08, ln * 0.45))
        hand.rod(base, mid, 0.06, "Ivory", seg=6)
        hand.rod(mid, tip, 0.05, "Ivory", seg=6, r2=0.035)
        hand.sphere(tuple(mid), 0.075, "Ivory", seg=8)
    hand.rod((-0.17, 0, -0.27), (-0.42, -0.04, 0.05), 0.055, "Ivory", seg=6)  # the thumb, from the wrist
    hand.sphere((-0.42, -0.04, 0.05), 0.07, "Ivory", seg=8)
    hand.rod((-0.42, -0.04, 0.05), (-0.6, -0.08, 0.35), 0.05, "Ivory", seg=6)
    hand.rod((-0.6, -0.08, 0.35), (-0.68, -0.1, 0.58), 0.045, "Ivory", seg=6, r2=0.03)
    hand.rod((0, 0, -0.3), (0, 0, -1.3), 0.08, "Ivory", seg=6)  # a bit of forearm
    hand.rod((0.12, 0, -0.3), (0.12, 0, -1.3), 0.06, "Ivory", seg=6)
    objs = [head.finish(coll, mat), hand.finish(coll, mat)]
    objs[1].location = (1.6, 0.3, -0.4)  # beside the head, as it would rise
    return objs


def export_objects(objs, filename):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.hide_set(False)
        o.select_set(True)
    assert len(bpy.context.selected_objects) == len(objs), ("selection mismatch", len(objs))
    bpy.context.view_layer.objects.active = objs[0]
    path = os.path.join(EXPORT, filename)
    bpy.ops.export_scene.fbx(filepath=path, use_selection=True, object_types={"MESH"},
                             apply_unit_scale=True, global_scale=0.01, axis_forward="-Z", axis_up="Y",
                             mesh_smooth_type="FACE", bake_space_transform=True, path_mode="COPY",
                             embed_textures=True)
    return path


def build(name):
    room, fn = ROOMS[name]
    SIGNS.clear()
    if bpy.data.collections.get(name):
        for ob in list(bpy.data.collections[name].objects):
            bpy.data.objects.remove(ob, do_unlink=True)
    coll = collection(name)
    mat = palette_material()
    objs = fn(coll, mat)
    lights = collection(name + "_PreviewLights")
    preview_lights(lights, room)
    tris = {o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in objs}
    print("BUILT", name, "objects", len(objs), "tris", sum(tris.values()), "max", max(tris.values()))
    print("SIGNS-LUAU\n" + signs_luau())
    return objs
