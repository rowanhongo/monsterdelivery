"""Skullduggery map 2: THE YACHT, the S.Y. NOCTURNE (1 Blender unit = 1 stud, Z up).

A classic 1930s motor yacht steaming through the night (the user, 2026-12-21: "it should feel like
it's a yacht sailing... you don't have to build a whole yacht, just the parts that are visible...
the rooms... windows, maybe the open deck part... not in a cartoony tone").

HOW IT FITS THE GAME (config/YachtLayout, services/Yacht)
- PLAN = STUDS: plan x runs stern to bow (world +X), plan y port to starboard (world +Z), (0, 0) the
  stern's port corner at the main deck. Blender X = plan x, Blender Y = -plan y, Blender Z = height
  above the main deck. The anchor 'Yacht_Anchor' sits at (0, 0, 0); 'Yacht_AnchorBow' at (100, 0, 0)
  tells the placer which way the import came in.
- The game does every bit of collision itself (services/Yacht: the deck, the walls, the ceilings,
  the rail, and a box per big piece of furniture, YachtLayout.Blocks, which this script writes out).
  Nothing here collides, so nothing needs a collision fidelity set after the import.
- Colour: one palette texture (yacht_palette.png, 8 x 8 swatches); every face's UVs sit on its
  swatch. Meshes named *_Glass are see-through, *_Glow* are lamps (Neon, colour by suffix).
- Export: ONE FBX, Desktop/Roblox Assets/Skullduggery/Yacht/Yacht.fbx; the user imports it once
  into ServerStorage.Skullduggery.Yacht.

Run headless:  blender -b -P tools/blender/yacht.py -- all
"""
import json
import math
import os
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

REPO = r"C:\Users\rowan\Desktop\Github\monster-delivery"
EXPORT = r"C:\Users\rowan\Desktop\Roblox Assets\Skullduggery\Yacht"
PREVIEWS = os.path.join(EXPORT, "previews")

# ------------------------------------------------------------------ the plan (config/YachtLayout)
BEAM, LENGTH = 130.0, 540.0
FREEBOARD = 28.0
H = 26.0  # the rooms' ceiling
IN = 0.5  # interior panels stand this far in from a room's wall line
ROOMS = {
    "SunDeck": (6, 6, 82, 118),
    "Saloon": (88, 6, 92, 118),
    "Dining": (180, 6, 72, 59),
    "Bar": (180, 65, 72, 59),
    "Library": (252, 6, 72, 59),
    "Galley": (252, 65, 72, 59),
    "Suite": (324, 6, 80, 118),
    "Bridge": (404, 16, 48, 98),
    "Bow": (452, 20, 76, 90),
}
# the doors (plan points on the wall lines, 'x' walls run across the ship)
DOORS = [
    ("SunDeck", "Saloon", 88, 65, "x"),
    ("Saloon", "Dining", 180, 35, "x"),
    ("Saloon", "Bar", 180, 95, "x"),
    ("Dining", "Bar", 216, 65, "y"),
    ("Dining", "Library", 252, 35, "x"),
    ("Bar", "Galley", 252, 112, "x"),
    ("Library", "Galley", 288, 65, "y"),
    ("Library", "Suite", 324, 35, "x"),
    ("Galley", "Suite", 324, 95, "x"),
    ("Suite", "Bridge", 404, 30, "x"),
    ("Bridge", "Bow", 452, 100, "x"),
]


def half_beam(x):
    h = BEAM / 2
    if x < 0 or x > LENGTH:
        return 0.0
    if x < 18:
        t = (18 - x) / 18
        return h - 18 * (1 - math.sqrt(max(0.0, 1 - t * t)))
    if x <= 380:
        return h
    t = (x - 380) / (LENGTH - 380)
    return h * (1 - t * t)


# ------------------------------------------------------------------ palette
# name -> hex. Walkable colours stay dark (MuseumLayout.MaxFloorLuminance 0.3): the bones are ivory.
PAL = {
    "Mahogany": "#4A2418", "MahoganyDark": "#2C150E", "MahoganyLight": "#6E3822", "Walnut": "#3A2619",
    "Teak": "#624630", "TeakDark": "#4A3522", "Caulk": "#1E1510", "Brass": "#B08E4C",
    "BrassDark": "#6E5630", "Cream": "#D6CBB0", "CreamShade": "#AFA48C", "White": "#E4E0D6",
    "WhiteShade": "#B9B4A8", "Navy": "#1A2233", "NavyDark": "#10151F", "Gold": "#B08A3E",
    "Antifoul": "#5E2420", "Glass": "#22384A", "Carpet": "#3E1820", "CarpetBorder": "#5E3A22",
    "RugBlue": "#22304A", "RugGold": "#7A6034", "Velvet": "#5E1A22", "VelvetGreen": "#1E3A30",
    "Leather": "#3A1E12", "LeatherRed": "#5A1E18", "Steel": "#8E959C", "SteelDark": "#4E555C",
    "Black": "#131315", "Piano": "#0D0D10", "Linen": "#E6E1D4", "Silver": "#B4B8BC",
    "BookRed": "#6A2420", "BookGreen": "#28462F", "BookBlue": "#22385A", "BookTan": "#8A6A42",
    "BookBlack": "#1E1E22", "Paper": "#D8CDB0", "Marble": "#C6C0B2", "TileDark": "#25292B",
    "TileLight": "#5C6062", "PoolTile": "#2A5A66", "Rope": "#A8946A", "Canvas": "#C8BCA0",
    "LifeRing": "#B8402C", "Plant": "#2E4A2A", "PlantDark": "#1C301B", "Pot": "#5A3A28",
    "Funnel": "#C2A066", "Parquet": "#3A2618", "ParquetLight": "#4E3420", "Bottle": "#2A5A3A",
    "Amber": "#8A5A1E", "Wine": "#4A1020", "Felt": "#1E4A32", "Chart": "#C6BA96",
    "Lamp": "#F2C47A", "LampRed": "#E0402E", "LampGreen": "#3EC060", "Window": "#E0A85A",
    "Painting2": "#6E5A3A", "Ink": "#1E1A33",
}
NAMES = list(PAL)
GRID = 8
assert len(NAMES) <= GRID * GRID, len(NAMES)


def _write_png(path, size, rows):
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
    for y in range(size):
        cy = (size - 1 - y) // px
        row = []
        for x in range(size):
            i = cy * GRID + x // px
            h = PAL[NAMES[i]] if i < len(NAMES) else "#FF00FF"
            row += [int(h[1:3], 16), int(h[3:5], 16), int(h[5:7], 16), 255]
        rows.append(row)
    path = os.path.join(REPO, "art", "skullduggery", "textures", "yacht_palette.png")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    os.makedirs(EXPORT, exist_ok=True)
    _write_png(path, size, rows)
    old = bpy.data.images.get("yacht_palette.png")
    if old:
        bpy.data.images.remove(old)
    img = bpy.data.images.load(path)
    img.name = "yacht_palette.png"
    img.pack()
    return img


def palette_material():
    m = bpy.data.materials.get("YachtPalette") or bpy.data.materials.new("YachtPalette")
    try:
        m.use_nodes = True
    except Exception:
        pass
    nt = m.node_tree
    for n in list(nt.nodes):
        if n.type == "TEX_IMAGE":
            nt.nodes.remove(n)
    p = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    p.inputs["Roughness"].default_value = 0.65
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = palette_image()
    tex.interpolation = "Closest"
    nt.links.new(tex.outputs["Color"], p.inputs["Base Color"])
    return m


def uv_of(colour):
    i = NAMES.index(colour)
    return ((i % GRID + 0.5) / GRID, (i // GRID + 0.5) / GRID)


def _rnd(i, j=0, seed=0.0):
    v = math.sin(i * 12.9898 + j * 78.233 + seed * 37.719) * 43758.5453
    return v - math.floor(v)


# ------------------------------------------------------------------ the mesh builder
class Mesh:
    """Coloured primitives in PLAN coordinates (x, y, z) -> one object (one MeshPart)."""

    def __init__(self, name):
        self.name = name
        self.bm = bmesh.new()
        self.bm.loops.layers.uv.new("UVMap")
        self._scratch = bpy.data.meshes.new("_scratch")
        self.tris = 0

    def _commit(self, t, colour, M):
        # plan -> Blender: y flips (a reflection, so faces are turned back after)
        F = Matrix.Diagonal((1, -1, 1, 1))
        bmesh.ops.transform(t, matrix=F @ M, verts=t.verts)
        bmesh.ops.reverse_faces(t, faces=t.faces)
        uv = t.loops.layers.uv.new("UVMap")
        u = uv_of(colour)
        for f in t.faces:
            for l in f.loops:
                l[uv].uv = u
        t.to_mesh(self._scratch)
        t.free()
        self.bm.from_mesh(self._scratch)

    @staticmethod
    def rot(rz=0.0, ry=0.0, rx=0.0):
        return (Matrix.Rotation(math.radians(rz), 4, "Z") @ Matrix.Rotation(math.radians(ry), 4, "Y")
                @ Matrix.Rotation(math.radians(rx), 4, "X"))

    def box(self, c, s, colour, rz=0.0, rx=0.0, ry=0.0, bevel=0.0, M=None):
        t = bmesh.new()
        bmesh.ops.create_cube(t, size=1.0)
        bmesh.ops.scale(t, vec=Vector(s), verts=t.verts)
        if bevel > 0:
            bmesh.ops.bevel(t, geom=list(t.edges), offset=min(bevel, min(s) * 0.45), segments=1,
                            affect="EDGES", profile=0.5)
        base = M if M is not None else Matrix.Identity(4)
        self._commit(t, colour, base @ Matrix.Translation(Vector(c)) @ self.rot(rz, ry, rx))

    def span(self, x0, y0, z0, x1, y1, z1, colour, bevel=0.0):
        """A box between two corners."""
        self.box(((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2),
                 (abs(x1 - x0), abs(y1 - y0), abs(z1 - z0)), colour, bevel=bevel)

    def cyl(self, c, r, h, colour, seg=12, r2=None, axis="Z", rz=0.0, M=None):
        t = bmesh.new()
        bmesh.ops.create_cone(t, cap_ends=True, cap_tris=False, segments=seg, radius1=r,
                              radius2=r if r2 is None else r2, depth=h)
        R = Matrix.Identity(4)
        if axis == "X":
            R = Matrix.Rotation(math.radians(90), 4, "Y")
        elif axis == "Y":
            R = Matrix.Rotation(math.radians(90), 4, "X")
        base = M if M is not None else Matrix.Identity(4)
        self._commit(t, colour, base @ Matrix.Translation(Vector(c)) @ Matrix.Rotation(math.radians(rz), 4, "Z") @ R)

    def sphere(self, c, r, colour, seg=10, sz=1.0, sx=1.0, sy=1.0):
        t = bmesh.new()
        bmesh.ops.create_uvsphere(t, u_segments=seg, v_segments=max(4, seg // 2), radius=r)
        self._commit(t, colour, Matrix.Translation(Vector(c)) @ Matrix.Diagonal((sx, sy, sz, 1)))

    def rod(self, a, b, r, colour, seg=8, r2=None):
        a, b = Vector(a), Vector(b)
        d = b - a
        if d.length < 1e-5:
            return
        t = bmesh.new()
        bmesh.ops.create_cone(t, cap_ends=True, cap_tris=False, segments=seg, radius1=r,
                              radius2=r if r2 is None else r2, depth=d.length)
        R = d.normalized().to_track_quat("Z", "Y").to_matrix().to_4x4()
        self._commit(t, colour, Matrix.Translation((a + b) / 2) @ R)

    def torus(self, c, R, r, colour, axis="Z", seg=24, ring=8, M=None):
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
                t.faces.new((rows[i][j], rows[(i + 1) % seg][j], rows[(i + 1) % seg][(j + 1) % ring],
                             rows[i][(j + 1) % ring]))
        bmesh.ops.recalc_face_normals(t, faces=t.faces)
        Rm = Matrix.Identity(4)
        if axis == "Y":
            Rm = Matrix.Rotation(math.radians(90), 4, "X")
        elif axis == "X":
            Rm = Matrix.Rotation(math.radians(90), 4, "Y")
        base = M if M is not None else Matrix.Identity(4)
        self._commit(t, colour, base @ Matrix.Translation(Vector(c)) @ Rm)

    def lathe(self, c, profile, colour, seg=16, M=None):
        """A turned shape: profile [(radius, z)] bottom to top, about Z."""
        t = bmesh.new()
        rings = []
        for r, z in profile:
            if r < 1e-4:
                rings.append([t.verts.new((0, 0, z))])
            else:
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
        base = M if M is not None else Matrix.Identity(4)
        self._commit(t, colour, Matrix.Translation(Vector(c)) @ base)

    def prism(self, pts, z0, z1, colour):
        """A vertical slab: plan polygon pts [(x, y)], from z0 to z1."""
        t = bmesh.new()
        v0 = [t.verts.new((x, y, z0)) for x, y in pts]
        v1 = [t.verts.new((x, y, z1)) for x, y in pts]
        t.faces.new(list(reversed(v0)))
        t.faces.new(v1)
        n = len(pts)
        for k in range(n):
            t.faces.new((v0[k], v0[(k + 1) % n], v1[(k + 1) % n], v1[k]))
        bmesh.ops.recalc_face_normals(t, faces=t.faces)
        bmesh.ops.triangulate(t, faces=[f for f in t.faces if len(f.verts) > 4])
        self._commit(t, colour, Matrix.Identity(4))

    def quad(self, a, b, c, d, colour, both=False):
        t = bmesh.new()
        vs = [t.verts.new(p) for p in (a, b, c, d)]
        t.faces.new(vs)
        if both:
            vs2 = [t.verts.new(p) for p in (d, c, b, a)]
            t.faces.new(vs2)
        self._commit(t, colour, Matrix.Identity(4))

    def finish(self, coll, mat):
        bpy.data.meshes.remove(self._scratch)
        me = bpy.data.meshes.new(self.name)
        self.bm.to_mesh(me)
        self.bm.free()
        me.materials.append(mat)
        ob = bpy.data.objects.new(self.name, me)
        coll.objects.link(ob)
        return ob


def split_glow(ob, coll, mat):
    """A glow mesh becomes one object per lamp colour, '<name><Colour>' (e.g. Saloon_GlowLamp):
    in the game each is Neon in its own colour (Neon ignores the texture)."""
    me = ob.data
    uvl = me.uv_layers[0].data
    groups = {}
    for poly in me.polygons:
        u, v = uvl[poly.loop_start].uv
        i = int(v * GRID) * GRID + int(u * GRID)
        groups.setdefault(NAMES[i], []).append(poly.index)
    if len(groups) <= 1:
        col = next(iter(groups), "Lamp")
        ob.name = ob.data.name = ob.name + col
        return [ob]
    out = []
    for col, faces in groups.items():
        bm = bmesh.new()
        bm.from_mesh(me)
        keep = set(faces)
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.index not in keep], context="FACES")
        m2 = bpy.data.meshes.new(ob.name + col)
        bm.to_mesh(m2)
        bm.free()
        m2.materials.append(mat)
        o2 = bpy.data.objects.new(ob.name + col, m2)
        coll.objects.link(o2)
        out.append(o2)
    bpy.data.objects.remove(ob, do_unlink=True)
    bpy.data.meshes.remove(me)
    return out


def finish_all(objs, coll, mat):
    out = []
    for o in objs:
        if "_Glow" in o.name:
            out += split_glow(o, coll, mat)
        else:
            out.append(o)
    return out


def lettering(m, text, M, size, colour, depth=0.25):
    """Raised letters (Blender's own font, made mesh) into mesh m: centred on M's origin, in M's
    XZ plane, standing out along M's +Y."""
    cu = bpy.data.curves.new("_txt", "FONT")
    cu.body = text
    cu.size = size
    cu.extrude = depth / 2
    cu.align_x = "CENTER"
    cu.align_y = "CENTER"
    cu.space_character = 1.15
    ob = bpy.data.objects.new("_txt", cu)
    bpy.context.scene.collection.objects.link(ob)
    dg = bpy.context.evaluated_depsgraph_get()
    me = ob.evaluated_get(dg).to_mesh()
    t = bmesh.new()
    t.from_mesh(me)
    ob.evaluated_get(dg).to_mesh_clear()
    bpy.data.objects.remove(ob, do_unlink=True)
    bpy.data.curves.remove(cu)
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    # font plane XY, extruded on Z -> stand it up: X along, Y out (toward the reader), Z up
    R = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
    bmesh.ops.transform(t, matrix=Matrix.Translation((0, depth / 2, 0)) @ R, verts=t.verts)
    # (Wall.frame's axes are right-handed in plan; _commit's flip into Blender makes them read
    # left to right from the front)
    m._commit(t, colour, M)


# ------------------------------------------------------------------ collision blocks (YachtLayout.Blocks)
BLOCKS = {}


def block(room, x0, y0, x1, y1, h, z0=0.0):
    """A box the game makes solid (plan studs, from z0 to h)."""
    BLOCKS.setdefault(room, []).append([round(min(x0, x1), 2), round(min(y0, y1), 2),
                                        round(abs(x1 - x0), 2), round(abs(y1 - y0), 2),
                                        round(z0, 2), round(h, 2)])


# ------------------------------------------------------------------ shared pieces
class Room:
    """One room's meshes: shell (floor, walls, ceiling), props, glass and glow."""

    def __init__(self, name):
        self.name = name
        self.shell = Mesh(name + "_Shell")
        self.props = Mesh(name + "_Props")
        self.glass = Mesh(name + "_Glass")
        self.glow = Mesh(name + "_Glow")
        self.extra = []

    def mesh(self, suffix):
        m = Mesh(self.name + "_" + suffix)
        self.extra.append(m)
        return m

    def finish(self, coll, mat):
        out = []
        for m in [self.shell, self.props, self.glass, self.glow] + self.extra:
            if len(m.bm.faces) == 0:
                bpy.data.meshes.remove(m._scratch)
                m.bm.free()
                continue
            out.append(m.finish(coll, mat))
        return finish_all(out, coll, mat)


def openings_on(room, axis, line):
    """Doors on a wall line of a room: [(u0, u1)] along the wall."""
    out = []
    for a, b, x, y, ax in DOORS:
        if room not in (a, b) or ax != axis:
            continue
        if axis == "x" and abs(x - line) < 0.01:
            out.append((y - 6, y + 6))
        if axis == "y" and abs(y - line) < 0.01:
            out.append((x - 6, x + 6))
    return out


def pieces(u0, u1, cuts):
    """[u0, u1] with cuts taken out."""
    out = []
    cur = u0
    for a, b in sorted(cuts):
        if a > cur:
            out.append((cur, a))
        cur = max(cur, b)
    if cur < u1:
        out.append((cur, u1))
    return [p for p in out if p[1] - p[0] > 0.05]


class Wall:
    """An interior wall face: along `axis` ('x': the wall runs along x at y = line; 'y': runs along
    y at x = line), the room on the `inward` side (+1 / -1), from u0 to u1."""

    def __init__(self, axis, line, inward, u0, u1):
        self.axis, self.line, self.inward, self.u0, self.u1 = axis, line, inward, u0, u1
        self.face = line + inward * IN

    def p(self, u, z, off=0.0):
        """A point on the face: u along it, z up, off into the room."""
        d = self.face + self.inward * off
        return (u, d, z) if self.axis == "x" else (d, u, z)

    def slab(self, m, u0, u1, z0, z1, off0, off1, colour, bevel=0.0):
        """A block standing on the face: u0..u1, z0..z1, from off0 to off1 into the room."""
        a = self.face + self.inward * off0
        b = self.face + self.inward * off1
        if self.axis == "x":
            m.span(u0, a, z0, u1, b, z1, colour, bevel)
        else:
            m.span(a, u0, z0, b, u1, z1, colour, bevel)

    def normal(self):
        """Into the room, in PLAN axes."""
        return (0, self.inward, 0) if self.axis == "x" else (self.inward, 0, 0)

    def frame(self, u, z, off=0.0):
        """A matrix whose local +Y points into the room and local X runs along the wall (plan axes)."""
        c = Vector(self.p(u, z, off))
        n = Vector(self.normal())
        x = Vector((1, 0, 0)) if self.axis == "x" else Vector((0, 1, 0))
        if x.cross(n).z < 0:
            x = -x
        y = n
        z = Vector((0, 0, 1))
        B = Matrix((x, y, z)).transposed().to_4x4()
        return Matrix.Translation(c) @ B


def room_walls(name):
    x, y, w, h = ROOMS[name]
    return {
        "aft": Wall("y", x, +1, y, y + h),
        "fwd": Wall("y", x + w, -1, y, y + h),
        "port": Wall("x", y, +1, x, x + w),
        "stbd": Wall("x", y + h, -1, x, x + w),
    }


def panelled_wall(R, wall, cuts, windows, wood="Mahogany", dark="MahoganyDark", light="MahoganyLight",
                  upper=None, frieze="Cream"):
    """A yacht's panelled wall: skirting, a dado of raised panels, a brass-capped chair rail, framed
    upper panels to a frieze and cornice. `cuts`: doors (u0, u1) full height to 21; `windows`:
    (u0, u1, z0, z1) holes for windows."""
    s = R.shell
    holes = [(a, b, 0.0, 21.0) for a, b in cuts] + list(windows)

    def band(z0, z1, off0, off1, colour, bevel=0.0):
        for u0, u1 in pieces(wall.u0 + IN, wall.u1 - IN, [(a, b) for a, b, hz0, hz1 in holes if hz0 < z1 and hz1 > z0]):
            wall.slab(s, u0, u1, z0, z1, off0, off1, colour, bevel)
        for a, b, hz0, hz1 in holes:  # above and below a hole
            if hz0 > z0 and hz0 < z1:
                wall.slab(s, a, b, z0, hz0, off0, off1, colour)
            if hz1 < z1 and hz1 > z0:
                wall.slab(s, a, b, hz1, z1, off0, off1, colour)

    band(0, H, 0.0, 0.25, dark)  # the backing
    band(0, 0.8, 0.25, 0.55, dark)  # skirting
    band(0.8, 4.2, 0.25, 0.4, wood)  # dado
    band(4.2, 4.7, 0.25, 0.75, wood, 0.08)  # chair rail
    band(4.7, 4.85, 0.25, 0.8, "Brass")
    band(4.85, 21.0, 0.25, 0.32, upper or wood)  # upper panels' field
    band(21.0, 23.0, 0.25, 0.35, frieze)  # frieze
    band(23.0, 23.6, 0.25, 0.9, wood, 0.1)  # cornice
    band(23.6, 24.2, 0.25, 1.4, dark, 0.1)
    # panel mouldings on the dado and the upper field, in each solid stretch
    for u0, u1 in pieces(wall.u0 + IN, wall.u1 - IN, [(a, b) for a, b, hz0, hz1 in holes]):
        L = u1 - u0
        n = max(1, int(L / 7.5))
        step = L / n
        for k in range(n):
            a, b = u0 + k * step + 0.7, u0 + (k + 1) * step - 0.7
            if b - a < 1.5:
                continue
            for z0, z1, fill in ((1.4, 3.6, wood), (6.0, 19.8, upper or wood)):
                edge = light if fill == wood else frieze
                wall.slab(s, a, b, z0, z0 + 0.25, 0.32, 0.5, edge)
                wall.slab(s, a, b, z1 - 0.25, z1, 0.32, 0.5, edge)
                wall.slab(s, a, a + 0.25, z0, z1, 0.32, 0.5, edge)
                wall.slab(s, b - 0.25, b, z0, z1, 0.32, 0.5, edge)
                wall.slab(s, a + 0.25, b - 0.25, z0 + 0.25, z1 - 0.25, 0.32, 0.42, fill)
    # pieces between holes that sit within the hole's height band (below and above handled)
    return holes


def window(R, wall, u, z0=6.0, z1=17.5, w=9.0, curtains="Velvet", outer=True):
    """A deckhouse window: a mahogany frame with a brass bead and rounded corners, glass, a sill,
    and velvet curtains tied back under a pelmet."""
    s, p, g = R.shell, R.props, R.glass
    a, b = u - w / 2, u + w / 2
    # the frame's reveal (through the wall) and its architrave
    wall.slab(s, a - 0.9, a, z0 - 0.9, z1 + 0.9, 0.25, 0.85, "Mahogany", 0.1)
    wall.slab(s, b, b + 0.9, z0 - 0.9, z1 + 0.9, 0.25, 0.85, "Mahogany", 0.1)
    wall.slab(s, a, b, z1, z1 + 0.9, 0.25, 0.85, "Mahogany", 0.1)
    wall.slab(s, a - 0.4, b + 0.4, z0 - 1.1, z0, 0.0, 1.5, "MahoganyLight", 0.1)  # sill
    wall.slab(s, a, b, z0 - 0.06, z0, -1.0, 0.25, "MahoganyDark")
    # the reveal's sides through the wall's thickness
    wall.slab(s, a - 0.2, a, z0, z1, -1.2, 0.25, "MahoganyDark")
    wall.slab(s, b, b + 0.2, z0, z1, -1.2, 0.25, "MahoganyDark")
    wall.slab(s, a, b, z1 - 0.2, z1, -1.2, 0.25, "MahoganyDark")
    # glazing bars and glass
    wall.slab(s, u - 0.12, u + 0.12, z0, z1, -0.65, -0.45, "Brass")
    wall.slab(s, a, b, z0 + (z1 - z0) * 0.68 - 0.12, z0 + (z1 - z0) * 0.68 + 0.12, -0.65, -0.45, "Brass")
    wall.slab(g, a, b, z0, z1, -0.6, -0.5, "Glass")
    if curtains:
        # a pelmet and two tied-back drapes, pleated
        wall.slab(p, a - 2.4, b + 2.4, z1 + 1.2, z1 + 3.4, 0.6, 1.6, "MahoganyDark", 0.15)
        wall.slab(p, a - 2.4, b + 2.4, z1 + 1.1, z1 + 1.3, 0.6, 1.7, "Brass")
        for side, edge in ((-1, a), (1, b)):
            for k in range(5):
                uu = edge + side * (0.45 + k * 0.42)
                off = 0.7 + (0.35 if k % 2 else 0)
                wall.slab(p, uu - 0.25, uu + 0.25, 0.9, z1 + 1.2, off, off + 0.55, curtains)
            # the tie-back
            wall.slab(p, edge + side * 2.6 - 1.4, edge + side * 2.6 + 1.4, 9.2, 9.7, 0.6, 1.9, "Gold")
    return (a - 0.9, b + 0.9, z0 - 0.9, z1 + 0.9)


def picture_window(R, wall, a, b, bays, z0=2.4, z1=20.0, curtains="Velvet"):
    """A wall of glass to the sea: a low sill, slim mahogany mullions with brass beads in `bays`
    lights, a transom, velvet drapes tied back at the two ends under one long pelmet."""
    s, p, g = R.shell, R.props, R.glass
    wall.slab(s, a - 1.0, a, z0 - 0.6, z1 + 1.0, 0.25, 0.85, "Mahogany", 0.1)
    wall.slab(s, b, b + 1.0, z0 - 0.6, z1 + 1.0, 0.25, 0.85, "Mahogany", 0.1)
    wall.slab(s, a, b, z1, z1 + 1.0, 0.25, 0.85, "Mahogany", 0.1)
    wall.slab(s, a - 0.6, b + 0.6, z0 - 0.6, z0, -1.0, 2.0, "MahoganyLight", 0.1)  # the deep sill
    wall.slab(s, a - 0.2, a, z0, z1, -1.2, 0.25, "MahoganyDark")  # the reveal
    wall.slab(s, b, b + 0.2, z0, z1, -1.2, 0.25, "MahoganyDark")
    wall.slab(s, a, b, z1 - 0.2, z1, -1.2, 0.25, "MahoganyDark")
    zt = z0 + (z1 - z0) * 0.8
    for k in range(1, bays):
        u = a + (b - a) * k / bays
        wall.slab(s, u - 0.35, u + 0.35, z0, z1, -0.7, 0.3, "Mahogany", 0.05)
        wall.slab(s, u - 0.07, u + 0.07, z0, z1, 0.3, 0.38, "Brass")
    wall.slab(s, a, b, zt - 0.3, zt + 0.3, -0.7, 0.3, "Mahogany", 0.05)
    wall.slab(s, a, b, zt - 0.07, zt + 0.07, 0.3, 0.38, "Brass")
    wall.slab(g, a, b, z0, z1, -0.6, -0.5, "Glass")
    if curtains:
        wall.slab(p, a - 3.4, b + 3.4, z1 + 1.2, z1 + 3.2, 0.6, 1.6, "MahoganyDark", 0.15)
        wall.slab(p, a - 3.4, b + 3.4, z1 + 1.1, z1 + 1.3, 0.6, 1.7, "Brass")
        for side, edge in ((-1, a - 1.0), (1, b + 1.0)):
            for k in range(6):
                uu = edge + side * (-0.9 + k * 0.42)
                o = 0.7 + (0.35 if k % 2 else 0)
                wall.slab(p, uu - 0.25, uu + 0.25, 0.9, z1 + 1.2, o, o + 0.55, curtains)
            wall.slab(p, edge + side * 0.2 - 1.6, edge + side * 0.2 + 1.6, 9.2, 9.7, 0.6, 1.9, "Gold")
    return (a - 1.0, b + 1.0, z0 - 0.6, z1 + 1.0)


def porthole(R, wall, u, z, r=2.0):
    """A round brass porthole (the galley's): its square hole in the panelling is hidden under the
    two brass rings, and lined through the wall so nothing shows through at an angle."""
    M = wall.frame(u, z, 0.25)
    R.shell.torus((0, 0, 0), r, 0.32, "Brass", axis="Y", M=M, seg=20, ring=6)
    R.shell.torus((0, 0.15, 0), r + 0.6, 0.3, "BrassDark", axis="Y", M=M, seg=20, ring=5)
    R.glass.cyl((0, -0.4, 0), r - 0.2, 0.1, "Glass", seg=20, axis="Y", M=M)
    for a0, a1, b0, b1 in ((-r, r, -r, -r + 0.15), (-r, r, r - 0.15, r), (-r, -r + 0.15, -r, r), (r - 0.15, r, -r, r)):
        wall.slab(R.shell, u + a0, u + a1, z + b0, z + b1, -1.0, 0.25, "BrassDark")
    for k in range(4):  # dog clamps
        ang = math.radians(45 + 90 * k)
        R.props.box((math.cos(ang) * (r + 0.9), 0.45, math.sin(ang) * (r + 0.9)), (0.5, 0.4, 0.3), "BrassDark", M=M)
    return (u - r, u + r, z - r, z + r)


DOOR_TOP = 19.5  # a doorway's clear height (services/Yacht, services/Doors use the same)


def door(R, wall, u, colour="Mahogany"):
    """One side of an OPEN doorway (the tour walks the whole ship since 2026-12-24): a moulded
    architrave, the lining through this half of the wall, a brass-edged threshold. The leaves that
    swing in it are their own meshes (door_leaves), hung by services/Doors."""
    s = R.shell
    a, b = u - 5.5, u + 5.5
    top = DOOR_TOP
    light, dark = ("Teak", "TeakDark") if colour == "Teak" else ("MahoganyLight", "MahoganyDark")
    wall.slab(s, a - 1.2, a, 0, top + 1.2, 0.25, 0.95, light, 0.12)
    wall.slab(s, b, b + 1.2, 0, top + 1.2, 0.25, 0.95, light, 0.12)
    wall.slab(s, a, b, top, top + 1.2, 0.25, 0.95, light, 0.12)
    wall.slab(s, a - 1.6, b + 1.6, top + 1.2, top + 2.0, 0.25, 1.2, light, 0.15)
    wall.slab(s, a - 1.0, b + 1.0, top + 2.0, top + 2.3, 0.25, 0.9, "Brass")
    # the lining, from the wall's middle out to the architrave
    wall.slab(s, a - 0.5, a, 0, top, -IN, 0.3, dark)
    wall.slab(s, b, b + 0.5, 0, top, -IN, 0.3, dark)
    wall.slab(s, a - 0.5, b + 0.5, top, 21.0, -IN, 0.3, dark)
    wall.slab(s, a, b, -0.3, 0.14, -IN, 0.3, dark)
    wall.slab(s, a, b, 0.1, 0.2, 0.05, 0.3, "Brass")


def door_leaves(coll, mat):
    """The swing doors' two leaves, one mesh each and never seen where they are built (services/Yacht
    takes them out of the ship; services/Doors hangs copies): hinge edge at plan x LEAF_X, running
    toward the bow, 5.45 wide, both faces the same. `Yacht_LeafInside`: mahogany, a brass round
    light. `Yacht_LeafDeck`: glazed teak, for the doors onto the open decks (its panes are
    `Yacht_LeafDeck_Glass`)."""
    out = []
    w, top = 5.45, DOOR_TOP - 0.15
    for name, y, wood, trim, glazed in (("Yacht_LeafInside", -40.0, "Mahogany", "MahoganyLight", False),
                                        ("Yacht_LeafDeck", -50.0, "Teak", "TeakDark", True)):
        m = Mesh(name)
        x0 = LEAF_X

        def bar(a, b, z0, z1, t, colour, bevel=0.0):
            m.span(x0 + a, y - t, z0, x0 + b, y + t, z1, colour, bevel)

        bar(0.0, 0.95, 0.05, top, 0.25, wood)  # stiles and rails
        bar(w - 0.95, w, 0.05, top, 0.25, wood)
        bar(0.95, w - 0.95, 0.05, 1.7, 0.25, wood)
        bar(0.95, w - 0.95, 7.4, 8.8, 0.25, wood)
        bar(0.95, w - 0.95, top - 1.5, top, 0.25, wood)
        bar(0.95, w - 0.95, 1.7, 7.4, 0.12, wood)  # the lower panel, raised
        bar(1.35, w - 1.35, 2.1, 7.0, 0.22, trim, 0.1)
        if glazed:
            g = Mesh(name + "_Glass")
            g.span(x0 + 0.95, y - 0.05, 8.8, x0 + w - 0.95, y + 0.05, top - 1.5, "Glass")
            out.append(g)
            bar(w / 2 - 0.09, w / 2 + 0.09, 8.8, top - 1.5, 0.16, "Brass")
            for k in (1, 2):
                z = 8.8 + (top - 10.3) * k / 3
                bar(0.95, w - 0.95, z - 0.09, z + 0.09, 0.16, "Brass")
        else:
            bar(0.95, w - 0.95, 8.8, top - 1.5, 0.12, wood)
            bar(1.35, w - 1.35, 9.2, top - 1.9, 0.2, trim, 0.1)
            for sgn in (-1, 1):
                m.torus((x0 + w / 2, y + sgn * 0.24, 13.4), 1.05, 0.2, "Brass", axis="Y", seg=18, ring=5)
                m.cyl((x0 + w / 2, y + sgn * 0.2, 13.4), 0.98, 0.1, "Glass", seg=18, axis="Y")
        for sgn in (-1, 1):
            f = y + sgn * 0.25

            def plate(a, b, z0, z1, d0, d1, colour):
                m.span(x0 + a, f + sgn * d0, z0, x0 + b, f + sgn * d1, z1, colour)

            plate(0.35, w - 0.35, 0.25, 1.35, 0.0, 0.06, "Brass")  # kick plate
            plate(w - 0.75, w - 0.25, 7.0, 9.6, 0.0, 0.06, "Brass")  # push plate and its pull bar
            plate(w - 0.6, w - 0.4, 7.4, 7.6, 0.06, 0.5, "Brass")
            plate(w - 0.6, w - 0.4, 9.0, 9.2, 0.06, 0.5, "Brass")
            plate(w - 0.62, w - 0.38, 7.3, 9.3, 0.42, 0.62, "Brass")
        for z in (2.5, 9.8, 17.0):  # hinges
            m.cyl((x0 + 0.02, y, z), 0.3, 1.1, "BrassDark", seg=8)
        out.append(m)
    return [m.finish(coll, mat) for m in out]


def floor_carpet(R, x0, y0, x1, y1, field="Carpet", border="CarpetBorder"):
    s = R.shell
    s.span(x0, y0, -0.3, x1, y1, 0.0, border)
    s.span(x0 + 3, y0 + 3, -0.3, x1 - 3, y1 - 3, 0.12, field)


def floor_parquet(R, x0, y0, x1, y1, a="Parquet", b="ParquetLight"):
    """Herringbone-ish parquet as alternating boards with a border."""
    s = R.shell
    s.span(x0, y0, -0.3, x1, y1, 0.0, "MahoganyDark")
    w = 2.0
    k = 0
    x = x0 + 1.0
    while x < x1 - 1.0:
        xe = min(x + w, x1 - 1.0)
        y = y0 + 1.0
        j = 0
        while y < y1 - 1.0:
            ye = min(y + 6.0, y1 - 1.0)
            off = 3.0 if k % 2 else 0.0
            s.span(x + 0.05, y + 0.05, -0.2, xe - 0.05, ye - 0.05, 0.12, a if (j + k) % 2 else b)
            y = ye
            j += 1
        x = xe
        k += 1


def rug(R, cx, cy, w, d, field="RugBlue", border="RugGold", rz=0.0):
    p = R.props
    p.box((cx, cy, 0.22), (w, d, 0.2), border, rz=rz)
    p.box((cx, cy, 0.37), (w - 2.4, d - 2.4, 0.1), field, rz=rz)
    p.box((cx, cy, 0.46), (w - 4.8, d - 4.8, 0.08), border, rz=rz)
    p.box((cx, cy, 0.54), (w - 5.4, d - 5.4, 0.08), field, rz=rz)
    # a medallion
    p.box((cx, cy, 0.62), (min(w, d) * 0.3, min(w, d) * 0.3, 0.08), border, rz=rz + 45)


def ceiling(R, x0, y0, x1, y1, beam_every=12.0, across=True, colour="Cream"):
    """A cream deckhead between mahogany deck beams, with a cornice line round it."""
    s = R.shell
    s.span(x0, y0, H, x1, y1, H + 0.6, colour)
    if across:
        x = x0 + beam_every
        while x < x1 - 2:
            s.span(x - 0.8, y0 + IN, H - 2.2, x + 0.8, y1 - IN, H, "Mahogany", 0.12)
            s.span(x - 0.95, y0 + IN, H - 2.4, x + 0.95, y1 - IN, H - 2.2, "MahoganyLight")
            x += beam_every
    else:
        y = y0 + beam_every
        while y < y1 - 2:
            s.span(x0 + IN, y - 0.8, H - 2.2, x1 - IN, y + 0.8, H, "Mahogany", 0.12)
            s.span(x0 + IN, y - 0.95, H - 2.4, x1 - IN, y + 0.95, H - 2.2, "MahoganyLight")
            y += beam_every


def chandelier(R, x, y, z=H - 2.4, r=4.0, tiers=3):
    """An art deco chandelier: a brass rod, tiered glass rings stepping down, glowing drops."""
    p, gl = R.props, R.glow
    p.rod((x, y, H - 2.2), (x, y, z - 1.0), 0.15, "Brass")
    p.cyl((x, y, H - 2.35), 1.2, 0.3, "Brass", seg=16)
    for k in range(tiers):
        rr = r * (1 - 0.28 * k)
        zz = z - 1.4 - k * 1.5
        p.torus((x, y, zz), rr, 0.18, "Brass", seg=24, ring=5)
        gl.cyl((x, y, zz - 0.5), rr - 0.15, 0.9, "Lamp", seg=24, r2=rr - 0.45)
        for j in range(10):
            ang = 2 * math.pi * (j + 0.5 * k) / 10
            gl.sphere((x + math.cos(ang) * rr, y + math.sin(ang) * rr, zz - 1.15), 0.28, "Lamp", seg=6, sz=1.6)
    p.lathe((x, y, z - 1.4 - tiers * 1.5), [(0, -1.4), (0.6, -0.8), (0.9, 0.0), (0.0, 0.1)], "Brass", seg=12)


def clear_of_doors(wall, u, half, what):
    """Stop the build if something hung on a wall is over a doorway or its architrave (a portrait hung
    across the library's door and a lamp in mid-air in the bar's, 2026-12-24)."""
    for a, b, x, y, ax in DOORS:
        on, at = (x, y) if ax == "x" else (y, x)
        if (wall.axis == "y") == (ax == "x") and abs(on - wall.line) < 0.01 and wall.u0 - 1 < at < wall.u1 + 1:
            assert abs(u - at) >= half + 7.1, f"{what} at {u:.1f} is over the {a}-{b} door at {at}"


def sconce(R, wall, u, z=15.0):
    """A deco wall light: a brass back plate and a fluted half-shade, glowing."""
    clear_of_doors(wall, u, 0.95, "a wall light")
    M = wall.frame(u, z, 0.3)
    R.props.box((0, 0.1, 0), (0.9, 0.2, 2.6), "Brass", M=M, bevel=0.1)
    R.glow.box((0, 0.65, 0.3), (1.8, 0.9, 1.2), "Lamp", M=M, bevel=0.2)
    R.props.box((0, 0.65, -0.35), (1.9, 1.0, 0.18), "Brass", M=M)


# the oil paintings are real ones (public-domain old masters) packed in one 1024 texture by
# tools/blender/paintings_atlas.py; every canvas goes in ONE mesh, Yacht_Paintings, on that texture
ATLAS_DIR = os.path.join(REPO, "art", "skullduggery", "textures")
with open(os.path.join(ATLAS_DIR, "yacht_paintings.json")) as _f:
    ART = json.load(_f)
PAINTINGS = []  # (wall frame matrix, w, h, art, how far the canvas stands off the wall)


def painting(R, wall, u, z, art, w=None, h=None, light=True):
    """A real oil painting in a moulded gilt frame, hung a little proud of the wall. Give its width
    or its height; the other comes from the painting's own shape."""
    aspect = ART[art]["aspect"]
    if w is None:
        w = h * aspect
    else:
        h = w / aspect
    M = wall.frame(u, z, 0.3)
    p = R.props
    f = 0.8  # the frame's width
    clear_of_doors(wall, u, w / 2 + f, "the painting " + art)
    for c, sz in (((0, 0.3, h / 2 + f / 2), (w + 2 * f, 0.5, f)), ((0, 0.3, -h / 2 - f / 2), (w + 2 * f, 0.5, f)),
                  ((-w / 2 - f / 2, 0.3, 0), (f, 0.5, h)), ((w / 2 + f / 2, 0.3, 0), (f, 0.5, h))):
        p.box(c, sz, "Gold", M=M, bevel=0.2)
    # a darker slip just inside the gilt, over the canvas's edge
    for c, sz in (((0, 0.36, h / 2 - 0.08), (w, 0.16, 0.26)), ((0, 0.36, -h / 2 + 0.08), (w, 0.16, 0.26)),
                  ((-w / 2 + 0.08, 0.36, 0), (0.26, 0.16, h)), ((w / 2 - 0.08, 0.36, 0), (0.26, 0.16, h))):
        p.box(c, sz, "Brass", M=M)
    p.box((0, 0.15, 0), (w, 0.2, h), "MahoganyDark", M=M)  # the stretcher behind the canvas
    PAINTINGS.append((M, w, h, art, 0.27))
    if light:  # a brass picture light over it
        p.box((0, 1.0, h / 2 + f + 0.5), (w * 0.5, 0.6, 0.4), "Brass", M=M, bevel=0.1)
        R.glow.box((0, 1.0, h / 2 + f + 0.25), (w * 0.45, 0.4, 0.12), "Lamp", M=M)


def paintings_material():
    m = bpy.data.materials.get("YachtPaintings") or bpy.data.materials.new("YachtPaintings")
    try:
        m.use_nodes = True
    except Exception:
        pass
    nt = m.node_tree
    for n in list(nt.nodes):
        if n.type == "TEX_IMAGE":
            nt.nodes.remove(n)
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Roughness"].default_value = 0.5
    old = bpy.data.images.get("yacht_paintings.jpg")
    if old:
        bpy.data.images.remove(old)
    img = bpy.data.images.load(os.path.join(ATLAS_DIR, "yacht_paintings.jpg"))
    img.name = "yacht_paintings.jpg"
    img.pack()
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = img
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    return m


def build_paintings(coll):
    """Every canvas, one quad each, UV'd onto its painting in the atlas, facing into its room and
    reading the right way round (built in Blender's axes: Blender to Roblox is a plain turn)."""
    bm = bmesh.new()
    uvl = bm.loops.layers.uv.new("UVMap")
    up = Vector((0, 0, 1))
    for M, w, h, art, off in PAINTINGS:
        u0, v0, u1, v1 = ART[art]["uv"]
        c = M @ Vector((0, off, 0))
        c = Vector((c.x, -c.y, c.z))
        n = M.to_3x3() @ Vector((0, 1, 0))
        n = Vector((n.x, -n.y, n.z)).normalized()
        right = (-n).cross(up).normalized()  # the viewer's right, facing the wall
        corners = [(c - right * w / 2 - up * h / 2, (u0, v0)), (c + right * w / 2 - up * h / 2, (u1, v0)),
                   (c + right * w / 2 + up * h / 2, (u1, v1)), (c - right * w / 2 + up * h / 2, (u0, v1))]
        vs = [bm.verts.new(p) for p, _ in corners]
        uv = {v: t for v, (_, t) in zip(vs, corners)}
        face = bm.faces.new(vs)
        face.normal_update()
        if face.normal.dot(n) < 0:
            face.normal_flip()
        for lp in face.loops:
            lp[uvl].uv = uv[lp.vert]
    me = bpy.data.meshes.new("Yacht_Paintings")
    bm.to_mesh(me)
    bm.free()
    me.materials.append(paintings_material())
    ob = bpy.data.objects.new("Yacht_Paintings", me)
    coll.objects.link(ob)
    return ob


def palm(R, x, y, h=9.0):
    """A kentia palm in a brass-banded tub."""
    p = R.props
    p.lathe((x, y, 0), [(0, 0), (1.9, 0), (2.3, 0.4), (2.5, 3.0), (2.7, 3.4), (0, 3.4)], "Pot", seg=14)
    p.torus((x, y, 0.8), 2.35, 0.14, "Brass", seg=16, ring=4)
    p.torus((x, y, 2.6), 2.5, 0.14, "Brass", seg=16, ring=4)
    for k in range(9):
        ang = 2 * math.pi * k / 9 + _rnd(k, x) * 0.4
        lean = 0.45 + _rnd(k, y) * 0.35
        L = h * (0.7 + _rnd(k, 3) * 0.3)
        base = Vector((x, y, 3.2))
        tip = base + Vector((math.cos(ang) * L * lean, math.sin(ang) * L * lean, L * (1 - lean * 0.6)))
        p.rod(base.to_tuple(), tip.to_tuple(), 0.08, "PlantDark", seg=4)
        # leaflets down the frond
        for j in range(1, 7):
            t = j / 7
            at = base.lerp(tip, t) - Vector((0, 0, math.sin(t * math.pi) * 0.0))
            sideways = Vector((-math.sin(ang), math.cos(ang), 0))
            for sgn in (-1, 1):
                a2 = at + sideways * sgn * (1.6 * (1 - t * 0.6)) - Vector((0, 0, 0.6 + t * 0.6))
                p.rod(at.to_tuple(), a2.to_tuple(), 0.16, "Plant" if j % 2 else "PlantDark", seg=3, r2=0.04)


def armchair(R, x, y, rz, colour="Leather", wing=False):
    """A club armchair (or a wingback): a deep seat, rolled arms, a buttoned back, turned feet."""
    M = Matrix.Translation((x, y, 0)) @ Matrix.Rotation(math.radians(rz), 4, "Z")
    p = R.props
    p.box((0, 0, 1.6), (4.6, 4.4, 1.6), colour, M=M, bevel=0.35)  # seat base
    p.box((0, -0.2, 2.6), (3.4, 3.6, 0.7), colour, M=M, bevel=0.3)  # cushion
    p.box((0, 1.85, 4.2), (4.6, 0.9, 4.8 if wing else 3.6), colour, M=M, bevel=0.35)  # back
    for sx in (-1, 1):
        p.box((sx * 2.05, 0, 3.0), (0.9, 4.4, 1.6), colour, M=M, bevel=0.35)  # arm
        p.cyl((sx * 2.05, -2.2, 3.7), 0.55, 0.9, colour, seg=10, axis="Y", M=M)  # rolled front
        if wing:
            p.box((sx * 2.0, 1.2, 5.6), (0.7, 1.8, 2.6), colour, M=M, bevel=0.3)
        for sy in (-1, 1):
            p.cyl((sx * 1.9, sy * 1.8, 0.4), 0.25, 0.8, "MahoganyDark", seg=8, r2=0.18, M=M)
    for bx in (-1, 0, 1):  # buttons
        p.sphere(tuple(M @ Vector((bx * 1.0, 1.38, 4.6))), 0.12, "BrassDark", seg=6)
    block(R.name, x - 2.6, y - 2.6, x + 2.6, y + 2.6, 3.4)


def sofa(R, x, y, rz, length=12.0, colour="Leather"):
    """A chesterfield: buttoned back and arms of one height, rolled over, three seat cushions."""
    M = Matrix.Translation((x, y, 0)) @ Matrix.Rotation(math.radians(rz), 4, "Z")
    p = R.props
    L = length
    p.box((0, 0, 1.5), (L, 4.6, 1.5), colour, M=M, bevel=0.35)
    for k in range(3):
        cx = -L / 2 + 1.2 + (L - 2.4) * (k + 0.5) / 3
        p.box((cx, -0.3, 2.6), ((L - 2.4) / 3 - 0.15, 3.6, 0.8), colour, M=M, bevel=0.3)
    p.box((0, 1.9, 3.4), (L, 0.9, 3.6), colour, M=M, bevel=0.35)
    p.cyl((0, 1.9, 5.2), 0.6, L, colour, seg=10, axis="X", M=M)
    for sx in (-1, 1):
        p.box((sx * (L / 2 - 0.5), 0, 3.2), (1.0, 4.6, 2.6), colour, M=M, bevel=0.3)
        p.cyl((sx * (L / 2 - 0.5), 0, 4.5), 0.6, 4.6, colour, seg=10, axis="Y", M=M)
        for sy in (-1, 1):
            p.cyl((sx * (L / 2 - 0.6), sy * 1.9, 0.35), 0.25, 0.7, "MahoganyDark", seg=8, r2=0.18, M=M)
    for bx in range(int(L / 1.4)):
        for bz in (3.4, 4.5):
            p.sphere(tuple(M @ Vector((-L / 2 + 1.2 + bx * 1.4, 1.42, bz))), 0.11, "BrassDark", seg=6)
    # corner-to-corner box for the game
    ca, sa = math.cos(math.radians(rz)), math.sin(math.radians(rz))
    hx, hy = abs(ca) * L / 2 + abs(sa) * 2.4, abs(sa) * L / 2 + abs(ca) * 2.4
    block(R.name, x - hx, y - hy, x + hx, y + hy, 3.3)


def table_round(R, x, y, r=2.4, h=3.6, top="Mahogany", cloth=False):
    p = R.props
    if cloth:
        p.lathe((x, y, 0), [(r + 0.3, 0.1), (r + 0.4, h - 0.2), (r, h), (0, h + 0.05)], "Linen", seg=24)
    else:
        p.cyl((x, y, h - 0.2), r, 0.4, top, seg=24)
        p.torus((x, y, h - 0.25), r, 0.12, "MahoganyLight", seg=24, ring=4)
        p.lathe((x, y, 0), [(1.4, 0), (1.4, 0.25), (0.35, 0.6), (0.3, h - 1.0), (0.5, h - 0.6), (0, h - 0.4)], top, seg=12)
    block(R.name, x - r, y - r, x + r, y + r, h)


def chair(R, x, y, rz, seat="Velvet", wood="Mahogany"):
    """A dining chair: tapered legs, an upholstered seat, a shield back."""
    M = Matrix.Translation((x, y, 0)) @ Matrix.Rotation(math.radians(rz), 4, "Z")
    p = R.props
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.box((sx * 1.05, sy * 1.0, 1.3), (0.3, 0.3, 2.6), wood, M=M)
    p.box((0, 0, 2.85), (2.6, 2.5, 0.5), seat, M=M, bevel=0.15)
    p.box((0, 1.2, 4.7), (2.4, 0.3, 3.4), wood, M=M, bevel=0.1)
    p.box((0, 1.0, 4.8), (1.6, 0.15, 2.4), seat, M=M, bevel=0.1)


def lamp_table(R, x, y, shade="Lamp"):
    """A side table with a brass lamp and a pleated shade."""
    p = R.props
    p.cyl((x, y, 3.3), 1.5, 0.3, "Mahogany", seg=16)
    p.lathe((x, y, 0), [(0.9, 0), (0.9, 0.2), (0.25, 0.5), (0.2, 3.1), (0, 3.15)], "Mahogany", seg=10)
    p.lathe((x, y, 3.45), [(0.6, 0), (0.6, 0.3), (0.2, 0.7), (0.15, 2.6), (0, 2.65)], "Brass", seg=10)
    R.glow.lathe((x, y, 5.6), [(1.25, 0), (0.7, 1.3), (0, 1.32)], shade, seg=12)
    block(R.name, x - 1.5, y - 1.5, x + 1.5, y + 1.5, 3.5)


# ------------------------------------------------------------------ the shell of an interior room
def interior(R, name, floor="carpet", upper=None, frieze="Cream", window_sides=("port", "stbd"),
             windows=None, portholes=False, beams=12.0, ceiling_colour="Cream", door_kind=None):
    """Floor, four panelled walls with their doors and windows, the deckhead. Returns the walls."""
    x, y, w, h = ROOMS[name]
    walls = room_walls(name)
    if floor == "carpet":
        floor_carpet(R, x + IN, y + IN, x + w - IN, y + h - IN)
    elif floor == "parquet":
        floor_parquet(R, x + IN, y + IN, x + w - IN, y + h - IN)
    elif floor == "tile":
        s = R.shell
        s.span(x + IN, y + IN, -0.3, x + w - IN, y + h - IN, 0.0, "TileDark")
        t = 3.0
        i = 0
        xx = x + IN
        while xx < x + w - IN - 0.1:
            j = 0
            yy = y + IN
            while yy < y + h - IN - 0.1:
                if (i + j) % 2 == 0:
                    s.span(xx + 0.06, yy + 0.06, -0.2, min(xx + t, x + w - IN) - 0.06, min(yy + t, y + h - IN) - 0.06, 0.12, "TileLight")
                yy += t
                j += 1
            xx += t
            i += 1
    elif floor == "deck":
        teak_planks(R.shell, [(x + IN, y + IN), (x + w - IN, y + IN), (x + w - IN, y + h - IN), (x + IN, y + h - IN)])
    for key, wl in walls.items():
        axis = wl.axis
        cuts = openings_on(name, "x" if axis == "y" else "y", wl.line)
        holes = []
        big = BIG_WINDOWS.get((name, key))
        if big:
            holes.append(picture_window(R, wl, *big))
        elif key in window_sides:
            us = (windows or {}).get(key)
            if us is None:
                L = wl.u1 - wl.u0
                n = max(2, int(L / 16))
                us = [wl.u0 + L * (k + 0.5) / n for k in range(n)]
            for u in us:
                if any(a - 3 < u < b + 3 for a, b in cuts):
                    continue
                if portholes:
                    holes.append(porthole(R, wl, u, 12.0))
                else:
                    holes.append(window(R, wl, u))
        panelled_wall(R, wl, cuts, holes, upper=upper, frieze=frieze)
        for a, b in cuts:
            door(R, wl, (a + b) / 2)
    ceiling(R, x, y, x + w, y + h, beams, across=True, colour=ceiling_colour)
    return walls


def teak_planks(m, poly, along="x", width=1.25, z=0.0):
    """Laid teak: planks along x with black caulking between, clipped to a convex-ish polygon
    given in plan [(x, y)] (scanned row by row)."""
    ys = [p[1] for p in poly]
    y0, y1 = min(ys), max(ys)
    m.prism(poly, z - 0.45, z - 0.14, "Caulk")
    y = y0
    k = 0
    while y < y1 - 0.05:
        ye = min(y + width, y1)
        yc = (y + ye) / 2
        # where the row crosses the polygon
        xs = []
        n = len(poly)
        for i in range(n):
            (ax, ay), (bx, by) = poly[i], poly[(i + 1) % n]
            if (ay <= yc < by) or (by <= yc < ay):
                xs.append(ax + (yc - ay) * (bx - ax) / (by - ay))
        xs.sort()
        for i in range(0, len(xs) - 1, 2):
            xa, xb = xs[i] + 0.15, xs[i + 1] - 0.15
            # planks are 24 studs long, butt joints staggered
            st = (k * 7.3) % 24.0
            cur = xa
            first = True
            while cur < xb - 0.2:
                nxt = min(xb, (xa - st + 24.0) if first else cur + 24.0)
                first = False
                if nxt - cur > 0.3:
                    m.span(cur, y + 0.08, z - 0.3, nxt - 0.08, ye - 0.08, z, "Teak" if (k % 5) else "TeakDark")
                cur = nxt
        y = ye
        k += 1


# ------------------------------------------------------------------ the hull and the outside
def hull_outline(inset=0.0, step=4.0):
    """The deck edge in plan, port side stern to bow and back down the starboard side."""
    mid = BEAM / 2
    side = []
    x = inset
    while x < LENGTH - inset:
        h = half_beam(x) - inset
        if h <= 0.4:
            break
        side.append((x, h))
        x += step if x < 370 or x > 520 else step / 2
    pts = [(p[0], mid - p[1]) for p in side]
    tip = side[-1][0] + 1.5
    pts.append((tip, mid))
    pts += [(p[0], mid + p[1]) for p in reversed(side)]
    return pts


def stern_deck(edge):
    """The sun deck's deck: the outline aft of the saloon, closed along x 88."""
    mid = BEAM / 2
    port = [q for q in edge if q[0] <= 88.0 and q[1] < mid]
    stbd = [q for q in edge if q[0] <= 88.0 and q[1] > mid]
    port.sort(key=lambda q: q[0])
    stbd.sort(key=lambda q: -q[0])
    return [(88.0, port[-1][1])] + list(reversed(port)) + list(reversed(stbd)) + [(88.0, stbd[0][1])]


def bow_deck(edge):
    """The bow's deck: the outline forward of the bridge, closed along x 452."""
    mid = BEAM / 2
    pts = [q for q in edge if q[0] >= 452.0]
    port = sorted([q for q in pts if q[1] < mid], key=lambda q: q[0])
    stbd = sorted([q for q in pts if q[1] > mid], key=lambda q: -q[0])
    tip = [q for q in pts if abs(q[1] - mid) < 1e-6]
    return [(452.0, mid - half_beam(452.0) + 0.6)] + port + tip + stbd + [(452.0, mid + half_beam(452.0) - 0.6)]


def side_deck(edge, sgn):
    """A side deck: between the deck edge and the deckhouses, from the saloon to the bow."""
    mid = BEAM / 2
    pts = sorted([q for q in edge if 88.0 <= q[0] <= 452.0 and (q[1] - mid) * sgn > 0], key=lambda q: q[0])
    inner = [(452.0, 16.0), (404.0, 16.0), (404.0, 6.0), (88.0, 6.0)]
    if sgn > 0:
        inner = [(x, BEAM - y) for x, y in inner]
    return [(88.0, pts[0][1])] + pts + [(452.0, pts[-1][1])] + inner


# The hull's shape, after the classic motor yachts of the 1930s (Nahlin, Talitha, Shemara): a
# sheer that sweeps up to the bow (and a little aft), a raked clipper stem with a bowsprit, a
# counter stern overhanging the water. The walkable deck stays flat: the sheer is in the hull's
# top edge and the bulwarks, which rise toward the ends.
SHEER_FWD, SHEER_AFT = 5.5, 2.0
HULL_BOTTOM = -FREEBOARD - 2.0
BOWSPRIT_END = (LENGTH + 40.0, BEAM / 2, 15.5)


def sheer(x):
    f = max(0.0, (x - 300.0) / (LENGTH - 300.0))
    a = max(0.0, (80.0 - x) / 80.0)
    return SHEER_FWD * f * f + SHEER_AFT * a * a


def bulwark_h(x):
    return 3.2 + sheer(x)


def _smooth(e0, e1, x):
    t = min(1.0, max(0.0, (x - e0) / (e1 - e0)))
    return t * t * (3 - 2 * t)


def hull_pt(x, y, z, out=0.0):
    """The hull's skin under the deck-edge point (x, y), at height z (plan coords): the sides tuck in
    below the sheer, the stem rakes back to the waterline, the stern draws in under the counter.
    `out` pushes the point out from the skin (for bands and fittings)."""
    mid = BEAM / 2
    top = bulwark_h(x)
    t = min(1.0, max(0.0, (top - z) / (top - HULL_BOTTOM)))
    inset = 6.0 * t ** 3 - out
    dy = y - mid
    hb = abs(dy)
    k = 0.0 if hb < 1e-3 else max(0.0, hb - inset) / hb
    xx = x - 42.0 * _smooth(380.0, LENGTH, x) * t ** 0.55 + 26.0 * (1.0 - _smooth(0.0, 90.0, x)) * t ** 1.4
    if hb < 1e-3:
        xx += out
    return (xx, mid + dy * k, z)


def build_hull(coll, mat):
    """The hull from the waterline up: navy topsides flaring out to the deck edge, a gold cove
    line, a white boot top, a row of lit portholes, the bulwarks round the open decks with a
    varnished cap rail, the side decks, the rubbing strake."""
    hull = Mesh("Yacht_Hull")
    trim = Mesh("Yacht_HullTrim")
    rail = Mesh("Yacht_Rail")
    posts = Mesh("Yacht_Stanchions")
    glow = Mesh("Yacht_Glow")
    mid = BEAM / 2
    WL = -FREEBOARD
    edge = hull_outline(0.0, 4.0)
    n = len(edge)

    # topsides: white, rings from below the water up to the sheer (the bulwark's top)
    def ring(z, out=0.0):
        return [hull_pt(x, y, z(x) if callable(z) else z, out) for x, y in edge]

    levels = [HULL_BOTTOM, WL + 2, WL + 6, WL + 10, -18.0, -12.0, -7.0, -3.0, 0.0, bulwark_h]
    t = bmesh.new()
    rings = [[t.verts.new(p) for p in ring(z)] for z in levels]
    for a, b in zip(rings, rings[1:]):
        for k in range(n):
            t.faces.new((a[k], a[(k + 1) % n], b[(k + 1) % n], b[k]))
    hull._commit(t, "White", Matrix.Identity(4))
    # the boot top (navy) at the waterline and the antifouling under it
    for z0, z1, col in ((WL - 0.3, WL + 3.8, "Navy"), (HULL_BOTTOM, WL - 0.3, "Antifoul")):
        t = bmesh.new()
        r0 = [t.verts.new(p) for p in ring(z0, 0.12)]
        r1 = [t.verts.new(p) for p in ring(z1, 0.12)]
        for k in range(n):
            t.faces.new((r0[k], r0[(k + 1) % n], r1[(k + 1) % n], r1[k]))
        hull._commit(t, col, Matrix.Identity(4))
    # a gold cove line just under the sheer, and the varnished sheer strake at the deck's edge,
    # both following the sheer
    for zc, colour, off, hgt in ((lambda x: bulwark_h(x) - 6.2, "Gold", 0.18, 0.35),
                                 (lambda x: sheer(x) - 0.5, "Teak", 0.55, 0.9)):
        t = bmesh.new()
        lo = lambda x, zc=zc, hgt=hgt: zc(x) - hgt / 2
        hi = lambda x, zc=zc, hgt=hgt: zc(x) + hgt / 2
        r0 = [t.verts.new(p) for p in ring(lo, off)]
        r1 = [t.verts.new(p) for p in ring(hi, off)]
        r2 = [t.verts.new(p) for p in ring(hi, -0.25)]
        r3 = [t.verts.new(p) for p in ring(lo, -0.25)]
        for k in range(n):
            t.faces.new((r0[k], r0[(k + 1) % n], r1[(k + 1) % n], r1[k]))
            t.faces.new((r1[k], r1[(k + 1) % n], r2[(k + 1) % n], r2[k]))
            t.faces.new((r3[k], r3[(k + 1) % n], r0[(k + 1) % n], r0[k]))
        hull._commit(t, colour, Matrix.Identity(4))
    # the deck where it shows (the open decks and the side decks; the rooms have their own floors)
    deck = Mesh("Yacht_Deck")
    edge2 = hull_outline(0.6, 3.0)
    teak_planks(deck, stern_deck(edge2), z=0.0)
    teak_planks(deck, bow_deck(edge2), z=0.0)
    for sgn in (-1, 1):
        teak_planks(deck, side_deck(edge2, sgn), z=0.0)
    # portholes: a lit row on the lower deck, both sides
    for x in range(40, 400, 11):
        if 150 < x < 166:
            continue
        hb = half_beam(x)
        for sgn in (-1, 1):
            px, py, pz = hull_pt(x, mid + sgn * hb, -13.0, 0.08)
            M = Matrix.Translation((px, py, pz)) @ Matrix.Rotation(math.radians(90 if sgn > 0 else -90), 4, "X")
            hull.torus((0, 0, 0), 1.15, 0.22, "Brass", axis="Z", M=M, seg=14, ring=4)
            glow.cyl((0, 0, -0.05), 1.0, 0.12, "Window", seg=14, M=M)
    # BULWARKS round the two open decks and along the side decks: white, a teak cap rail on top
    def bulwark(x0, x1):
        pts = [p for p in hull_outline(0.0, 5.0)]
        segs = []
        for i in range(len(pts)):
            (ax, ay), (bx, by) = pts[i], pts[(i + 1) % len(pts)]
            if x0 <= (ax + bx) / 2 <= x1:
                segs.append(((ax, ay), (bx, by)))
        for (ax, ay), (bx, by) in segs:
            dx, dy = bx - ax, by - ay
            L = math.hypot(dx, dy)
            if L < 1e-3:
                continue
            nx, ny = -dy / L, dx / L
            cx_, cy_ = min(max((ax + bx) / 2, 60.0), 470.0), mid
            if (cx_ - (ax + bx) / 2) * nx + (cy_ - (ay + by) / 2) * ny < 0:
                nx, ny = -nx, -ny
            ang = math.degrees(math.atan2(dy, dx))
            bh = bulwark_h((ax + bx) / 2)
            c = ((ax + bx) / 2 + nx * 0.6, (ay + by) / 2 + ny * 0.6)
            rail.box((c[0], c[1], bh / 2), (L + 0.05, 1.0, bh), "White", rz=ang)
            c2 = ((ax + bx) / 2 + nx * 0.7, (ay + by) / 2 + ny * 0.7)
            rail.box((c2[0], c2[1], bh + 0.25), (L + 0.3, 1.9, 0.5), "Teak", rz=ang)
            rail.box((c2[0], c2[1], bh - 0.05), (L + 0.1, 1.5, 0.15), "TeakDark", rz=ang)
            # the open rail above: a stanchion at each end of the segment, handrail and a wire
            top = bh + 0.5
            for (px_, py_) in ((ax, ay),):
                q = (px_ + nx * 0.7, py_ + ny * 0.7)
                posts.cyl((q[0], q[1], top + 1.6), 0.16, 3.2, "White", seg=6)
            posts.box((c2[0], c2[1], top + 3.3), (L + 0.2, 0.55, 0.32), "Teak", rz=ang)
            posts.box((c2[0], c2[1], top + 1.7), (L + 0.05, 0.08, 0.08), "Steel", rz=ang)
            # a scupper slot at the foot now and then
            if int(ax) % 18 == 0 and L > 2.5:
                rail.box((c[0] + nx * 0.52, c[1] + ny * 0.52, 0.35), (2.0, 0.05, 0.5), "NavyDark", rz=ang)
    bulwark(0, 90)
    bulwark(90, 452)
    bulwark(452, 545)
    # THE BOWSPRIT off the clipper stem, its bobstay down to the stem, whisker stays to the bows
    tip = LENGTH + 1.5
    head = (tip - 4.0, mid, bulwark_h(tip) - 0.8)
    end = BOWSPRIT_END
    rail.rod(head, end, 0.95, "Teak", seg=10, r2=0.5)
    rail.cyl((end[0] - 0.6, mid, end[2] - 0.08), 0.62, 1.0, "Brass", seg=10, axis="X")
    stem_lo = hull_pt(tip, mid, -15.0, 0.1)
    rail.rod(end, stem_lo, 0.16, "SteelDark", seg=5)
    for sgn in (-1, 1):
        x = 516.0
        rail.rod(end, hull_pt(x, mid + sgn * half_beam(x), 1.0, 0.2), 0.1, "SteelDark", seg=4)
    # TRAILBOARDS each side of the stem head: navy, edged in gold, a gold scroll at their aft end
    for sgn in (-1, 1):
        xs = [512.0 + 2.0 * k for k in range(15)]
        def tb(x, dz, out=0.22):
            return hull_pt(x, mid + sgn * half_beam(x), bulwark_h(x) + dz, out)
        t = bmesh.new()
        for x0, x1 in zip(xs, xs[1:]):
            q = [t.verts.new(p) for p in (tb(x0, -4.4), tb(x1, -4.4), tb(x1, -1.4), tb(x0, -1.4))]
            t.faces.new(q if sgn > 0 else list(reversed(q)))
        trim._commit(t, "Navy", Matrix.Identity(4))
        for dz in (-4.5, -1.3):
            for x0, x1 in zip(xs, xs[1:]):
                trim.rod(tb(x0, dz, 0.3), tb(x1, dz, 0.3), 0.18, "Gold", seg=5)
        # the scroll: a spiral at the board's aft end and a vine along it
        cx, cz = 516.0, -2.9
        prev = None
        for k in range(26):
            a = k * 0.42
            r = 1.25 * (1 - k / 30)
            p = tb(cx + math.cos(a) * r * 1.4, cz + math.sin(a) * r, 0.34)
            if prev:
                trim.rod(prev, p, 0.13, "Gold", seg=4)
            prev = p
        prev = None
        for k in range(18):
            x = 518.0 + k * 1.4
            p = tb(x, -2.9 + math.sin(k * 0.9) * 0.6, 0.34)
            if prev:
                trim.rod(prev, p, 0.1, "Gold", seg=4)
            prev = p
    # the name across the counter, gold on white
    zN = -4.0
    sx = hull_pt(0.0, mid, zN)[0]
    lo_ = hull_pt(0.0, mid, zN - 1.5)[0]
    hi_ = hull_pt(0.0, mid, zN + 1.5)[0]
    up = Vector((hi_ - lo_, 0.0, 3.0)).normalized()
    outv = Vector((-up.z, 0.0, up.x))
    M = Matrix(((0, outv.x, up.x, sx - 0.3), (1, outv.y, up.y, mid), (0, outv.z, up.z, zN), (0, 0, 0, 1)))
    lettering(trim, "NOCTURNE", M, 2.6, "Gold", depth=0.3)
    return finish_all([hull.finish(coll, mat), trim.finish(coll, mat), deck.finish(coll, mat), rail.finish(coll, mat),
                       posts.finish(coll, mat), glow.finish(coll, mat)], coll, mat)


def build_exterior(coll, mat):
    """Everything outside the rooms that the open decks and the windows look at: the deckhouse's
    white outside walls, the roof over the rooms (the boat deck) with its rail, the upper deckhouse
    with lit windows, two lifeboats in davits, the funnel, the mast, the ventilators."""
    ext = Mesh("Yacht_Exterior")
    upper = Mesh("Yacht_Upper")
    glow = Mesh("Yacht_Glow2")
    glass = Mesh("Yacht_ExteriorGlass")
    nav = Mesh("Yacht_Glow3")
    mid = BEAM / 2
    # OUTSIDE WALLS of the main deckhouse: the rooms' outer walls, seen from the side decks and the
    # open decks. 0.5 thick, outside their wall lines (the game's collision wall sits on the line).
    ys = (6.0, 124.0)
    for yl, sgn in ((6.0, -1), (124.0, 1)):
        face = yl + sgn * IN
        for x0, x1, room in ((88, 180, "Saloon"), (180, 252, "Dining" if sgn < 0 else "Bar"),
                             (252, 324, "Library" if sgn < 0 else "Galley"), (324, 404, "Suite")):
            holes = WINDOW_U.get((room, "port" if sgn < 0 else "stbd"), [])
            big = BIG_WINDOWS.get((room, "port" if sgn < 0 else "stbd"))
            cut = [(u - 5.4, u + 5.4) for u in holes] + ([(big[0] - 1.0, big[1] + 1.0)] if big else [])
            segs = pieces(x0, x1, cut)
            for a, b in segs:
                ext.span(a, face, 0, b, face + sgn * 0.5, H + 1.0, "White")
            if big:
                a, b, bays = big
                z0, z1 = 2.4, 20.0
                o0, o1 = face + sgn * 0.5, face + sgn * 0.9
                ext.span(a - 1.0, face, 0, b + 1.0, o0, z0 - 0.6, "White")
                ext.span(a - 1.0, face, z1 + 1.0, b + 1.0, o0, H + 1.0, "White")
                ext.span(a - 1.0, o0, z0 - 1.0, b + 1.0, o1, z0 - 0.2, "Teak", 0.1)
                ext.span(a - 1.0, o0, z1 + 0.2, b + 1.0, o1, z1 + 1.0, "Teak", 0.1)
                ext.span(a - 1.0, o0, z0 - 0.6, a - 0.2, o1, z1 + 0.6, "Teak", 0.1)
                ext.span(b + 0.2, o0, z0 - 0.6, b + 1.0, o1, z1 + 0.6, "Teak", 0.1)
                for k in range(1, bays):
                    u = a + (b - a) * k / bays
                    ext.span(u - 0.35, face - sgn * 0.1, z0, u + 0.35, o1, z1, "Teak", 0.05)
                zt = z0 + (z1 - z0) * 0.8
                ext.span(a, face - sgn * 0.1, zt - 0.3, b, o1, zt + 0.3, "Teak", 0.05)
            for u in holes:
                kind = PORTHOLE_ROOMS.get(room)
                if kind:
                    ext.span(u - 5.4, face, 0, u - 1.9, face + sgn * 0.5, H + 1.0, "White")
                    ext.span(u + 1.9, face, 0, u + 5.4, face + sgn * 0.5, H + 1.0, "White")
                    ext.span(u - 1.9, face, 0, u + 1.9, face + sgn * 0.5, 10.1, "White")
                    ext.span(u - 1.9, face, 13.9, u + 1.9, face + sgn * 0.5, H + 1.0, "White")
                    M = Matrix.Translation((u, face + sgn * 0.55, 12.0)) @ Matrix.Rotation(math.radians(90 if sgn > 0 else -90), 4, "X")
                    ext.torus((0, 0, 0), 2.4, 0.5, "Brass", axis="Z", M=M, seg=18, ring=5)
                    continue
                ext.span(u - 5.4, face, 0, u + 5.4, face + sgn * 0.5, 5.1, "White")
                ext.span(u - 5.4, face, 18.4, u + 5.4, face + sgn * 0.5, H + 1.0, "White")
                # the frame round it outside: rounded, varnished
                ext.span(u - 5.4, face + sgn * 0.5, 4.6, u + 5.4, face + sgn * 0.9, 5.4, "Teak", 0.1)
                ext.span(u - 5.4, face + sgn * 0.5, 18.1, u + 5.4, face + sgn * 0.9, 18.8, "Teak", 0.1)
                ext.span(u - 5.4, face + sgn * 0.5, 5.1, u - 4.6, face + sgn * 0.9, 18.4, "Teak", 0.1)
                ext.span(u + 4.6, face + sgn * 0.5, 5.1, u + 5.4, face + sgn * 0.9, 18.4, "Teak", 0.1)
    # the bridge's side walls (its front is the bow's, the saloon's aft face the sun deck's)
    for yl, sgn in ((16.0, -1), (114.0, 1)):
        face = yl + sgn * IN
        for a, b in pieces(404.0, 452.0, [(u - 5.4, u + 5.4) for u in BRIDGE_SIDE_U]):
            ext.span(a, face, 0, b, face + sgn * 0.5, H + 1.0, "White")
        for u in BRIDGE_SIDE_U:
            ext.span(u - 5.4, face, 0, u + 5.4, face + sgn * 0.5, 5.1, "White")
            ext.span(u - 5.4, face, 18.9, u + 5.4, face + sgn * 0.5, H + 1.0, "White")
            ext.span(u - 5.4, face + sgn * 0.5, 4.6, u + 5.4, face + sgn * 0.9, 5.4, "Teak", 0.1)
            ext.span(u - 5.4, face + sgn * 0.5, 18.6, u + 5.4, face + sgn * 0.9, 19.4, "Teak", 0.1)
    # a varnished coaming along the foot of the deckhouse, both sides
    for yl, sgn in ((6.0, -1), (124.0, 1)):
        face = yl + sgn * IN
        ext.span(88.0, face, 0, 404.0 + IN, face + sgn * 0.9, 2.2, "Teak", 0.15)
    for yl, sgn in ((16.0, -1), (114.0, 1)):
        face = yl + sgn * IN
        ext.span(404.0, face, 0, 452.0 + IN, face + sgn * 0.9, 2.2, "Teak", 0.15)
    # the suite's forward face beside the narrower bridge
    for y0_, y1_ in ((6.0, 16.0), (114.0, 124.0)):
        ext.span(404.0 + IN, y0_ - IN, 0, 405.0, y1_ + IN, H + 1.0, "White")
    # ROOF over the main deckhouse (the boat deck), its edge, and the rail round it
    ext.span(88 - 0.5, 6 - 0.5, H + 0.6, 452 + 0.5, 124 + 0.5, H + 1.4, "White")
    ext.span(88 - 1.2, 6 - 1.2, H + 1.4, 452 + 1.2, 124 + 1.2, H + 2.0, "Teak", 0.15)
    # an overhang over the sun deck's forward end: the boat deck carried aft on two posts
    ext.span(60, 6 - 1.2, H + 0.6, 88, 124 + 1.2, H + 2.0, "White")
    ext.span(60 - 0.7, 6 - 1.6, H + 1.6, 88, 124 + 1.6, H + 2.2, "Teak", 0.15)
    for yy in (7.0, 123.0):
        ext.cyl((62.5, yy, H / 2 + 0.3), 0.7, H, "White", seg=12)
        ext.cyl((62.5, yy, 0.4), 1.0, 0.8, "Brass", seg=12)
        block("SunDeck", 61.3, yy - 1.2, 63.7, yy + 1.2, H)
    # its underside: a cream deckhead with beams, lamps
    ext.span(60, 6 - 1.2, H + 0.4, 88, 124 + 1.2, H + 0.6, "Cream")
    for xx in (66.0, 74.0, 82.0):
        ext.span(xx - 0.6, 5, H - 1.2, xx + 0.6, 125, H + 0.4, "Teak", 0.1)
    for yy in (30.0, 65.0, 100.0):
        ext.cyl((74, yy, H - 0.2), 1.2, 0.6, "Brass", seg=14)
        glow.cyl((74, yy, H - 0.6), 0.95, 0.3, "Lamp", seg=14)
    # the boat deck's rail (varnished top rail on white stanchions, two wires)
    def rail_line(a, b):
        ax, ay = a
        bx, by = b
        L = math.hypot(bx - ax, by - ay)
        n = max(1, int(L / 6))
        for k in range(n + 1):
            t = k / n
            px, py = ax + (bx - ax) * t, ay + (by - ay) * t
            ext.cyl((px, py, H + 2.0 + 2.0), 0.18, 4.0, "White", seg=6)
        ext.rod((ax, ay, H + 6.0), (bx, by, H + 6.0), 0.3, "Teak", seg=6)
        for zz in (H + 3.2, H + 4.6):
            ext.rod((ax, ay, zz), (bx, by, zz), 0.06, "Steel", seg=4)
    rail_line((61, 5.5), (452, 5.5))
    rail_line((61, 124.5), (452, 124.5))
    rail_line((61, 5.5), (61, 124.5))
    # THE UPPER DECKHOUSE (the boat deck's): long and low, set in from the sides, varnished teak
    # with a white roof, as on Nahlin; windows in pairs, glazed doors between them
    ux0, ux1, uy0, uy1 = 168.0, 392.0, 30.0, 100.0
    zb, zt = H + 2.0, H + 18.0
    upper.span(ux0, uy0, zb, ux1, uy1, zt, "Teak")
    upper.span(ux0 - 0.4, uy0 - 0.4, zb, ux1 + 0.4, uy1 + 0.4, zb + 1.2, "WhiteShade")
    upper.span(ux0 - 1.6, uy0 - 1.6, zt, ux1 + 1.6, uy1 + 1.6, zt + 0.7, "White", 0.1)
    upper.span(ux0 - 1.8, uy0 - 1.8, zt - 0.5, ux1 + 1.8, uy1 + 1.8, zt, "TeakDark", 0.1)
    WX = [182, 194, 226, 238, 270, 314, 326, 358, 370]
    DX = [210, 342]
    for yl, sgn in ((uy0, -1), (uy1, 1)):
        # panel stiles between the openings
        for x in range(int(ux0) + 3, int(ux1) - 1, 6):
            if any(abs(x - w) < 5.5 for w in WX) or any(abs(x - d) < 4.5 for d in DX):
                continue
            upper.span(x - 0.3, yl + sgn * 0.0, zb + 1.2, x + 0.3, yl + sgn * 0.25, zt - 0.6, "TeakDark")
        for x in WX:
            glow.span(x - 3.6, yl + sgn * 0.05, zb + 5.0, x + 3.6, yl + sgn * 0.12, zb + 12.0, "Window")
            upper.span(x - 4.3, yl, zb + 4.3, x + 4.3, yl + sgn * 0.5, zb + 5.0, "TeakDark", 0.1)
            upper.span(x - 4.3, yl, zb + 12.0, x + 4.3, yl + sgn * 0.5, zb + 12.7, "TeakDark", 0.1)
            upper.span(x - 4.3, yl, zb + 5.0, x - 3.6, yl + sgn * 0.5, zb + 12.0, "TeakDark", 0.1)
            upper.span(x + 3.6, yl, zb + 5.0, x + 4.3, yl + sgn * 0.5, zb + 12.0, "TeakDark", 0.1)
            upper.span(x - 0.12, yl + sgn * 0.1, zb + 5.0, x + 0.12, yl + sgn * 0.3, zb + 12.0, "TeakDark")
        for x in DX:
            upper.span(x - 3.4, yl, zb + 1.2, x + 3.4, yl + sgn * 0.35, zb + 13.2, "TeakDark", 0.1)
            glow.span(x - 2.4, yl + sgn * 0.36, zb + 7.0, x + 2.4, yl + sgn * 0.42, zb + 12.2, "Window")
            upper.cyl((x + 2.2, yl + sgn * 0.6, zb + 6.4), 0.25, 0.3, "Brass", seg=8, axis="Y")
    # its ends: windows aft over the sun deck, and forward over the bridge
    for xe, sgn in ((ux0, -1), (ux1, 1)):
        for yy in (46.0, 84.0):
            glow.span(xe + sgn * 0.05, yy - 3.6, zb + 5.0, xe + sgn * 0.12, yy + 3.6, zb + 12.0, "Window")
            upper.span(xe, yy - 4.3, zb + 4.3, xe + sgn * 0.5, yy + 4.3, zb + 5.0, "TeakDark", 0.1)
            upper.span(xe, yy - 4.3, zb + 12.0, xe + sgn * 0.5, yy + 4.3, zb + 12.7, "TeakDark", 0.1)
        upper.span(xe, 61.6, zb + 1.2, xe + sgn * 0.35, 68.4, zb + 13.2, "TeakDark", 0.1)
        glow.span(xe + sgn * 0.36, 62.6, zb + 7.0, xe + sgn * 0.42, 67.4, zb + 12.2, "Window")
    # LIFEBOATS in their davits, each side of the boat deck
    for bx in (190.0, 300.0):
        for sgn, yl in ((-1, 6.0), (1, 124.0)):
            by = yl - sgn * 7.0
            bz = H + 10.0
            # a launch: a lathed hull drawn out long and deep, white, a varnished gunwale, a navy
            # canvas cover peaked over a ridge pole
            ext.lathe((0, 0, 0), [(0, -2.6), (1.4, -2.3), (2.6, -1.2), (3.0, 0.4), (0, 0.45)], "White", seg=20,
                      M=Matrix.Translation((bx, by, bz)) @ Matrix.Diagonal((6.4, 1.05, 1.5, 1)))
            for sy_ in (-1, 1):
                ext.rod((bx - 17.5, by + sy_ * 2.6, bz + 0.55), (bx + 17.5, by + sy_ * 2.6, bz + 0.55), 0.3, "Teak", seg=5)
            ext.quad((bx - 17, by - 2.7, bz + 0.7), (bx + 17, by - 2.7, bz + 0.7), (bx + 16, by, bz + 2.4), (bx - 16, by, bz + 2.4), "Navy", both=True)
            ext.quad((bx - 17, by + 2.7, bz + 0.7), (bx - 16, by, bz + 2.4), (bx + 16, by, bz + 2.4), (bx + 17, by + 2.7, bz + 0.7), "Navy", both=True)
            # davits: two curved arms over it
            for dx in (-15.0, 15.0):
                ext.rod((bx + dx, yl - sgn * 1.0, H + 2.0), (bx + dx, yl - sgn * 1.5, H + 14.0), 0.5, "White", seg=8)
                ext.rod((bx + dx, yl - sgn * 1.5, H + 14.0), (bx + dx, by, H + 16.0), 0.45, "White", seg=8)
                ext.rod((bx + dx, by, H + 16.0), (bx + dx, by, bz + 1.0), 0.08, "Rope", seg=4)
            # blocks under the boat (chocks)
            for dx in (-8.0, 8.0):
                ext.span(bx + dx - 0.6, by - 2.2, H + 2.0, bx + dx + 0.6, by + 2.2, bz - 3.0, "Teak")
    # THE FUNNEL: an oval, raked aft, buff with a black top
    fx, fy = 286.0, mid
    rake = Matrix.Translation((fx, fy, zt + 0.7)) @ Matrix.Rotation(math.radians(-9), 4, "Y") @ Matrix.Diagonal((1.5, 1.0, 1.0, 1))
    upper.lathe((0, 0, 0), [(9.0, 0), (8.6, 1.2), (8.1, 30.0), (0, 30.0)], "Funnel", seg=32, M=rake)
    upper.lathe((0, 0, 0), [(8.15, 30.0), (8.2, 37.0), (8.6, 37.6), (8.6, 38.2), (7.4, 38.2), (7.4, 37.4), (0, 37.4)], "Black", seg=32, M=rake)
    # the steam whistle up its front, and a brass hood
    upper.rod((fx + 13.4, fy, zt + 1.0), (fx + 9.0, fy, zt + 34.0), 0.35, "Brass", seg=6)
    upper.cyl((fx + 9.0, fy, zt + 34.8), 0.7, 1.6, "Brass", seg=10)
    # SKYLIGHTS on the upper deckhouse roof, and two ventilator cowls
    for vx in (220.0, 350.0):
        upper.span(vx - 8, 50, zt + 0.8, vx + 8, 80, zt + 3.0, "Teak", 0.2)
        glow.span(vx - 7.2, 51, zt + 3.0, vx + 7.2, 79, zt + 3.15, "Window")
        for k in range(1, 4):
            upper.span(vx - 8, 50 + 7.5 * k - 0.25, zt + 3.0, vx + 8, 50 + 7.5 * k + 0.25, zt + 3.4, "Brass")
    for vx, vy, face in ((240.0, 40.0, 180.0), (240.0, 90.0, 180.0), (120.0, 18.0, 0.0), (120.0, 112.0, 0.0)):
        zb2 = zt + 0.8 if vx > 150 else H + 2.0
        upper.cyl((vx, vy, zb2 + 3.0), 0.9, 6.0, "White", seg=12)
        M = Matrix.Translation((vx, vy, zb2 + 6.4)) @ Matrix.Rotation(math.radians(face), 4, "Z")
        upper.torus((0, 0, 0), 1.0, 0.75, "White", axis="Z", seg=12, ring=8,
                    M=M @ Matrix.Rotation(math.radians(70), 4, "Y"))
        upper.cyl((0.9, 0, 0.7), 1.6, 0.6, "Black", seg=14, axis="X", M=M)
    # TWO MASTS, varnished, raked aft: the foremast on the foredeck before the bridge, the main
    # on the boat deck aft. Crosstrees, shrouds to the sides, a signal yard on the fore, stays
    # forward to the bowsprit, between the mastheads and aft to the counter - strung with lamps,
    # the yacht dressed overall at night.
    RAKE = math.radians(7)

    def mast(x, z0, lower, top, spread):
        def at(h):
            return (x - math.sin(RAKE) * h, mid, z0 + math.cos(RAKE) * h)
        upper.cyl((x, mid, z0 + 0.6), 2.2, 1.2, "White", seg=16)  # the mast coat
        upper.rod(at(0), at(lower), 1.35, "Teak", seg=14, r2=0.85)
        upper.rod(at(lower - 7), at(lower + top), 0.6, "Teak", seg=10, r2=0.3)
        upper.cyl(at(lower - 7), 1.1, 1.0, "White", seg=12)  # the doubling's band
        upper.sphere(at(lower + top + 0.5), 0.8, "White", seg=10)  # the truck
        ct = at(lower - 9)
        upper.rod((ct[0], mid - spread, ct[2]), (ct[0], mid + spread, ct[2]), 0.35, "Teak", seg=6)
        return at, ct

    fore, fct = mast(461.0, 0.0, 80.0, 26.0, 10.0)
    block("Bow", 459.2, mid - 1.8, 462.8, mid + 1.8, 12.0)
    main, mct = mast(128.0, H + 2.0, 66.0, 24.0, 9.0)
    # shrouds: from under the crosstrees and over their ends, down to the ship's side / the boat deck's edge
    for at, ct, x, zfoot, yfoot in ((fore, fct, 461.0, None, None), (main, mct, 128.0, H + 2.0, 58.5)):
        for sgn in (-1, 1):
            for dx in (4.0, -3.0, -10.0):
                xf = x + dx
                if zfoot is None:
                    foot = (xf, mid + sgn * (half_beam(xf) - 1.2), bulwark_h(xf) + 0.3)
                else:
                    foot = (xf, mid + sgn * yfoot, zfoot)
                upper.rod((ct[0], mid + sgn * 1.2, ct[2] - 1.0), foot, 0.09, "Steel", seg=4)
                upper.rod((ct[0], mid + sgn * (9.6 if x > 300 else 8.6), ct[2]), foot, 0.07, "Steel", seg=4)
            upper.rod(at(80.0 if x > 300 else 66.0), (ct[0], mid + sgn * (9.6 if x > 300 else 8.6), ct[2]), 0.07, "Steel", seg=4)
    # a signal yard on the foremast, its halyards
    sy = fore(64.0)
    upper.rod((sy[0], mid - 14, sy[2]), (sy[0], mid + 14, sy[2]), 0.3, "Teak", seg=6, r2=0.18)
    for sgn in (-1, 1):
        upper.rod((sy[0], mid + sgn * 13, sy[2]), (sy[0] - 4, mid + sgn * 8, H + 1.4), 0.04, "Rope", seg=3)
    # the steaming light forward on the foremast, the stern light, a lamp at each truck
    sl = fore(50.0)
    upper.span(sl[0] + 1.2, mid - 1.0, sl[2] - 1.3, sl[0] + 3.0, mid + 1.0, sl[2] + 1.3, "Black")
    nav.span(sl[0] + 2.9, mid - 0.8, sl[2] - 1.0, sl[0] + 3.1, mid + 0.8, sl[2] + 1.0, "Lamp")
    stays = [
        (fore(80.0 + 24.0), BOWSPRIT_END),           # the fore topmast stay
        (fore(71.0), (LENGTH - 3.0, mid, bulwark_h(LENGTH) + 0.5)),  # the forestay to the stem
        (fore(80.0 + 22.0), main(66.0 + 21.0)),       # the triatic between the mastheads
        (main(66.0 + 20.0), (16.0, mid - half_beam(16.0) + 1.2, bulwark_h(16.0) + 0.4)),  # backstays to the quarters
        (main(66.0 + 20.0), (16.0, mid + half_beam(16.0) - 1.2, bulwark_h(16.0) + 0.4)),
    ]
    for a, b in stays:
        upper.rod(a, b, 0.1, "Steel", seg=4)
    # the lamps along them (dressed overall); not on the backstays' last stretch over the sun deck
    for k, (a, b) in enumerate(stays):
        if k == 1:
            continue
        a, b = Vector(a), Vector(b)
        L = (b - a).length
        n = int(L / 7.5)
        for j in range(1, n):
            q = a.lerp(b, j / n)
            if k >= 3 and q.z < H + 8:
                continue
            nav.sphere(tuple(q - Vector((0, 0, 0.45))), 0.42, "Lamp", seg=6)
    nav.sphere(fore(80.0 + 26.0 + 1.3), 0.6, "Lamp", seg=8)
    nav.sphere(main(66.0 + 24.0 + 1.3), 0.6, "Lamp", seg=8)
    # a house flag at the main truck (navy, a gold band)
    hf = main(66.0 + 22.0)
    for k in range(5):
        t0, t1 = k / 5, (k + 1) / 5
        a = hf[0] - 0.5 - t0 * 8.0
        b = hf[0] - 0.5 - t1 * 8.0
        w0, w1 = math.sin(t0 * 4) * 0.5, math.sin(t1 * 4) * 0.5
        upper.quad((a, mid + w0, hf[2] + 1.6 - t0 * 1.2), (b, mid + w1, hf[2] + 1.6 - t1 * 1.2),
                   (b, mid + w1, hf[2] - 1.6 + t1 * 1.2), (a, mid + w0, hf[2] - 1.6 + t0 * 1.2), "Navy", both=True)
    # running lights on the bridge's roof corners: red to port, green to starboard
    for yy, col in ((16.5, "LampRed"), (113.5, "LampGreen")):
        upper.span(440, yy - 1.0, H + 2.0, 446, yy + 1.0, H + 5.0, "Black")
        nav.span(440.5, yy - 1.05, H + 3.0, 445.5, yy + 1.05, H + 4.4, col)
    # a searchlight on the bridge roof
    upper.cyl((436, mid, H + 3.4), 0.5, 2.8, "Brass", seg=8)
    upper.cyl((436, mid, H + 5.6), 1.6, 3.0, "Brass", seg=16, axis="X")
    nav.cyl((437.6, mid, H + 5.6), 1.3, 0.2, "Lamp", seg=16, axis="X")
    # the upper deck's own rail at its edges
    glass.bm.free()
    bpy.data.meshes.remove(glass._scratch)
    return finish_all([ext.finish(coll, mat), upper.finish(coll, mat), glow.finish(coll, mat), nav.finish(coll, mat)], coll, mat)


# which windows each room has (plan u along its wall), shared with the outside walls
WINDOW_U = {
    ("Bar", "stbd"): [192, 208, 224, 240],
    ("Library", "port"): [264, 280, 296, 312], ("Galley", "stbd"): [262, 274, 286, 298, 310],
}
# big picture windows to the sea (the user, 2026-12-21): (u0, u1 along the wall, lights)
BIG_WINDOWS = {
    ("Saloon", "port"): (97.0, 171.0, 5), ("Saloon", "stbd"): (97.0, 171.0, 5),
    ("Dining", "port"): (188.0, 244.0, 4),
    ("Suite", "port"): (332.0, 396.0, 4), ("Suite", "stbd"): (332.0, 396.0, 4),
}
LEAF_X = 100.0  # where the door leaves are built (plan y -40 and -50)
BRIDGE_SIDE_U = [416, 434]
BRIDGE_FWD_U = [24, 35, 46, 57, 68, 79, 90]
PORTHOLE_ROOMS = {"Galley": True}


def plan_windows():
    pass


def trunk(R, x, y, rz, w=6.0, d=3.4, h=3.2, colour="Leather"):
    """A steamer trunk: leather over a wooden frame, brass corners and a hasp, two straps."""
    M = Matrix.Translation((x, y, 0)) @ Matrix.Rotation(math.radians(rz), 4, "Z")
    p = R.props
    p.box((0, 0, h / 2), (w, d, h), colour, M=M, bevel=0.15)
    p.box((0, 0, h - 0.05), (w + 0.1, d + 0.1, 0.25), "MahoganyDark", M=M)
    for sx in (-w / 2 + 0.25, w / 2 - 0.25):
        p.box((sx, 0, h / 2), (0.35, d + 0.12, h + 0.1), "MahoganyDark", M=M)
    for sx in (-w * 0.25, w * 0.25):
        p.box((sx, 0, h / 2), (0.5, d + 0.16, h + 0.14), "Canvas", M=M)
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.box((sx * (w / 2 - 0.2), sy * (d / 2 - 0.2), h - 0.2), (0.6, 0.6, 0.6), "Brass", M=M)
    p.box((0, -d / 2 - 0.05, h - 0.7), (0.6, 0.2, 0.9), "Brass", M=M)


def floor_lamp(R, x, y, h=10.0):
    p = R.props
    p.lathe((x, y, 0), [(1.1, 0), (1.1, 0.25), (0.3, 0.5), (0.18, h - 2.4), (0, h - 2.35)], "Brass", seg=10)
    R.glow.lathe((x, y, h - 2.6), [(1.8, 0), (1.1, 2.2), (0, 2.25)], "Lamp", seg=14)
    block(R.name, x - 1.1, y - 1.1, x + 1.1, y + 1.1, h)


def hurricane_lamp(R, x, y, z):
    """A brass-based storm lantern on a table: a glass chimney, a glowing wick."""
    p = R.props
    p.lathe((x, y, z), [(0.55, 0), (0.6, 0.3), (0.35, 0.5), (0, 0.5)], "Brass", seg=10)
    R.glass.lathe((x, y, z + 0.5), [(0.35, 0), (0.6, 0.7), (0.4, 1.6), (0.3, 1.8), (0, 1.8)], "Glass", seg=10)
    R.glow.sphere((x, y, z + 1.0), 0.22, "Lamp", seg=6, sz=1.5)


# ------------------------------------------------------------------ the rooms
def build_sundeck(coll, mat):
    R = Room("SunDeck")
    s, p = R.shell, R.props
    mid = BEAM / 2
    # the saloon's aft face: white, french doors in the middle (glazed, shut), big windows
    facex = 88.0 - IN
    W = Wall("y", 88.0, -1, 6.0, 124.0)  # its face looks aft (into the sun deck)
    W.face = 88.0 - IN
    holes = []
    for u in (20.0, 40.0, 90.0, 110.0):
        holes.append((u - 5.4, u + 5.4, 5.1, 18.4))
    for u0, u1 in pieces(6.0, 124.0, [(a, b) for a, b, z0, z1 in holes] + [(59.0, 71.0)]):
        W.slab(s, u0, u1, 0, H + 0.6, 0.0, 0.5, "White")
    for a, b, z0, z1 in holes:
        W.slab(s, a, b, 0, z0, 0.0, 0.5, "White")
        W.slab(s, a, b, z1, H + 0.6, 0.0, 0.5, "White")
        u = (a + b) / 2
        W.slab(s, a, b, z0 - 0.8, z0, 0.0, 1.2, "Teak", 0.1)
        W.slab(s, a - 0.5, a + 0.4, z0, z1, 0.0, 0.8, "Teak", 0.1)
        W.slab(s, b - 0.4, b + 0.5, z0, z1, 0.0, 0.8, "Teak", 0.1)
        W.slab(s, a - 0.5, b + 0.5, z1, z1 + 0.8, 0.0, 0.8, "Teak", 0.1)
        W.slab(s, u - 0.15, u + 0.15, z0, z1, -0.4, 0.3, "Teak")
    W.slab(s, 59.0, 71.0, 21.0, H + 0.6, 0.0, 0.5, "White")
    door(R, W, 65.0, colour="Teak")
    # panelled dado line and a wainscot of varnished teak along its foot
    for u0, u1 in pieces(6.5, 123.5, [(a, b) for a, b, z0, z1 in holes] + [(59.0, 71.0)]):
        W.slab(s, u0, u1, 0, 0.9, 0.5, 0.8, "Teak", 0.1)
    # deck lanterns either side of the doors
    for u in (53.0, 77.0):
        M = W.frame(u, 14.0, 0.5)
        p.box((0, 0.3, 0), (1.2, 0.6, 1.2), "Brass", M=M)
        p.box((0, 1.3, -0.4), (1.9, 1.9, 0.3), "Brass", M=M)
        R.glow.box((0, 1.3, 1.0), (1.5, 1.5, 2.4), "Lamp", M=M)
        p.box((0, 1.3, 2.4), (2.1, 2.1, 0.4), "Brass", M=M, bevel=0.1)
    # the deck itself is the hull's (its teak runs under every room); a margin board round the pool
    # THE POOL: a raised, tiled plunge pool, coaming capped in teak (the water is terrain water,
    # services/Yacht: YachtLayout.Pool)
    px0, px1, py0, py1 = 28.0, 52.0, 56.0, 72.0
    for (a0, b0, a1, b1) in ((px0 - 1.6, py0 - 1.6, px1 + 1.6, py0), (px0 - 1.6, py1, px1 + 1.6, py1 + 1.6),
                             (px0 - 1.6, py0, px0, py1), (px1, py0, px1 + 1.6, py1)):
        s.span(a0, b0, 0, a1, b1, 2.6, "White")
        s.span(a0 - 0.3, b0 - 0.3, 2.6, a1 + 0.3, b1 + 0.3, 3.1, "Teak", 0.1)
    s.span(px0, py0, 0.0, px1, py1, 0.3, "PoolTile")
    for k in range(int(px0) + 2, int(px1), 2):
        s.span(k - 0.05, py0 + 0.02, 0.2, k + 0.05, py1 - 0.02, 0.42, "White")
    for k in range(int(py0) + 2, int(py1), 2):
        s.span(px0 + 0.02, k - 0.05, 0.2, px1 - 0.02, k + 0.05, 0.42, "White")
    # inner tile walls
    s.span(px0, py0, 0.3, px1, py0 + 0.1, 2.6, "PoolTile")
    s.span(px0, py1 - 0.1, 0.3, px1, py1, 2.6, "PoolTile")
    s.span(px0, py0, 0.3, px0 + 0.1, py1, 2.6, "PoolTile")
    s.span(px1 - 0.1, py0, 0.3, px1, py1, 2.6, "PoolTile")
    # a brass ladder over the coaming
    for yy in (62.4, 65.6):
        p.rod((px1 + 1.0, yy, 0.0), (px1 + 1.0, yy, 4.2), 0.14, "Brass", seg=6)
        p.rod((px1 + 1.0, yy, 4.2), (px1 - 0.8, yy, 4.2), 0.14, "Brass", seg=6)
        p.rod((px1 - 0.8, yy, 4.2), (px1 - 0.8, yy, 1.0), 0.14, "Brass", seg=6)
    for zz in (1.0, 2.0):
        p.rod((px1 + 1.0, 62.4, zz), (px1 + 1.0, 65.6, zz), 0.1, "Brass", seg=6)
    block("SunDeck", px0 - 1.9, py0 - 1.9, px1 + 1.9, py0, 3.1)
    block("SunDeck", px0 - 1.9, py1, px1 + 1.9, py1 + 1.9, 3.1)
    block("SunDeck", px0 - 1.9, py0, px0, py1, 3.1)
    block("SunDeck", px1, py0, px1 + 1.9, py1, 3.1)
    # STEAMER CHAIRS along both sides, facing the sea, a rug over one, a side table between pairs
    for k, x in enumerate((20.0, 33.0, 46.0)):
        for sgn in (-1, 1):
            y = mid + sgn * 50.0
            M = Matrix.Translation((x, y, 0)) @ Matrix.Rotation(math.radians(90 if sgn < 0 else -90), 4, "Z")
            # a slatted teak lounger: low frame, a reclined back, cushion
            for sx in (-1.2, 1.2):
                p.box((sx, 0, 0.9), (0.35, 8.0, 0.35), "Teak", M=M)
                p.box((sx, -3.5, 0.45), (0.35, 0.35, 0.9), "Teak", M=M)
                p.box((sx, 1.0, 0.45), (0.35, 0.35, 0.9), "Teak", M=M)
            for j in range(7):
                p.box((0, -3.4 + j * 0.9, 1.15), (2.8, 0.6, 0.15), "Teak", M=M)
            p.box((0, -1.6, 1.45), (2.5, 4.4, 0.45), "Canvas", M=M, bevel=0.15)
            p.box((0, 2.5, 2.9), (2.5, 0.5, 4.2), "Canvas", M=M, rx=35, bevel=0.15)
            p.box((0, 2.9, 2.6), (2.9, 0.3, 4.6), "Teak", M=M, rx=35)
            if k % 2 == 0:
                p.box((0, -1.0, 1.95), (2.4, 2.0, 0.25), "VelvetGreen", M=M, rz=12)  # a folded rug
            block("SunDeck", x - 1.6, y - 4.3, x + 1.6, y + 4.3, 1.8)
        if k in (0, 2):
            for sgn in (-1, 1):
                table_round(R, x + 7.0, mid + sgn * 50.0, r=1.4, h=2.6, top="Teak")
    # THE STERN SETTEE: a built-in seat round the transom, cushions, a round teak table
    stern = [(x, y) for x, y in hull_outline(4.5, 2.0) if x < 17.0]
    stern = sorted(stern, key=lambda q: q[1])
    for (ax, ay), (bx, by) in zip(stern, stern[1:]):
        L = math.hypot(bx - ax, by - ay)
        if L < 0.3:
            continue
        ang = math.degrees(math.atan2(by - ay, bx - ax))
        nx, ny = (by - ay) / L, -(bx - ax) / L
        if nx < 0:
            nx, ny = -nx, -ny
        cx, cy = (ax + bx) / 2 + nx * 2.2, (ay + by) / 2 + ny * 2.2
        p.box((cx, cy, 1.0), (L + 0.1, 4.4, 2.0), "Teak", rz=ang)
        p.box((cx + nx * 0.2, cy + ny * 0.2, 2.35), (L + 0.12, 4.0, 0.7), "Canvas", rz=ang, bevel=0.2)
        p.box((cx - nx * 1.8, cy - ny * 1.8, 4.0), (L + 0.12, 0.9, 3.2), "Canvas", rz=ang, bevel=0.3)
    block("SunDeck", 2.0, 8.0, 9.5, 122.0, 2.6)
    block("SunDeck", 2.0, 4.0, 18.0, 13.0, 2.6)
    block("SunDeck", 2.0, 117.0, 18.0, 126.0, 2.6)
    table_round(R, 15.0, mid, r=3.4, h=3.0, top="Teak")
    # a drinks trolley by the doors, two tall planters, the ensign staff at the stern
    tx, ty = 80.0, 44.0
    p.span(tx - 1.6, ty - 3.0, 3.2, tx + 1.6, ty + 3.0, 3.5, "Mahogany")
    p.span(tx - 1.6, ty - 3.0, 1.0, tx + 1.6, ty + 3.0, 1.3, "Mahogany")
    for sx in (-1.4, 1.4):
        for sy in (-2.8, 2.8):
            p.rod((tx + sx, ty + sy, 0.6), (tx + sx, ty + sy, 3.4), 0.1, "Brass", seg=6)
    for sy in (-2.8, 2.8):
        p.cyl((tx - 1.4, ty + sy, 0.5), 0.5, 0.25, "Black", seg=10, axis="X")
    for k, col in enumerate(("Bottle", "Amber", "Wine", "Bottle")):
        p.lathe((tx - 0.6 + (k % 2) * 1.2, ty - 2.0 + k * 1.2, 3.5), [(0.35, 0), (0.35, 1.2), (0.12, 1.6), (0.1, 2.1), (0, 2.1)], col, seg=8)
    p.cyl((tx + 0.6, ty + 2.2, 3.9), 0.7, 0.8, "Silver", seg=12)  # an ice bucket
    block("SunDeck", tx - 1.8, ty - 3.2, tx + 1.8, ty + 3.2, 3.6)
    # SHUFFLEBOARD on the starboard side (a 1930s deck game): the court inlaid in the teak, two
    # cues and the discs left mid-game
    sx0, sx1, sy = 30.0, 66.0, 100.0
    for yy in (sy - 3.0, sy + 3.0):
        s.span(sx0, yy - 0.15, -0.1, sx1, yy + 0.15, 0.06, "Cream")
    for xx in (sx0, sx0 + 6.0, sx1 - 6.0, sx1):
        s.span(xx - 0.15, sy - 3.0, -0.1, xx + 0.15, sy + 3.0, 0.06, "Cream")
    for xe, sg in ((sx0 + 6.0, -1), (sx1 - 6.0, 1)):  # the scoring triangles
        tip = xe - sg * 5.0
        for k in range(8):
            t = k / 8
            a_ = Vector((xe + (tip - xe) * t, sy - 3.0 * (1 - t), 0))
            b_ = Vector((xe + (tip - xe) * (t + 1 / 8), sy - 3.0 * (1 - t - 1 / 8), 0))
            s.rod((a_.x, a_.y, 0.0), (b_.x, b_.y, 0.0), 0.12, "Cream", seg=4)
            s.rod((a_.x, 2 * sy - a_.y, 0.0), (b_.x, 2 * sy - b_.y, 0.0), 0.12, "Cream", seg=4)
    for k, (dx, dy, col) in enumerate(((sx0 + 8.5, sy - 1.0, "LifeRing"), (sx0 + 9.6, sy + 1.2, "Navy"),
                                       (sx0 + 4.2, sy + 0.4, "LifeRing"), (sx1 - 3.0, sy - 0.6, "Navy"))):
        p.cyl((dx, dy, 0.18), 0.7, 0.36, col, seg=14)
    for k, (cx, cy, ang) in enumerate(((sx1 + 3.0, sy - 4.5, 20.0), (sx1 + 3.4, sy + 4.0, -15.0))):
        a_ = Vector((cx, cy, 0.08))
        d_ = Vector((-math.cos(math.radians(ang)), math.sin(math.radians(ang)), 0)) * 7.0
        p.rod(a_.to_tuple(), (a_ + d_).to_tuple(), 0.12, "Teak", seg=6)
        p.box((cx + 0.3, cy, 0.15), (0.9, 1.4, 0.2), "Brass", rz=-ang)
    # BISTRO TABLES by the pool, each with a storm lantern and two folding chairs
    for (tx2, ty2) in ((24.0, 40.0), (58.0, 40.0), (24.0, 88.0)):
        table_round(R, tx2, ty2, r=2.0, h=3.4, top="Teak")
        hurricane_lamp(R, tx2, ty2, 3.4)
        for k in range(2):
            ang = math.radians(90 + 180 * k + 20)
            chair(R, tx2 + math.cos(ang) * 3.8, ty2 + math.sin(ang) * 3.8, math.degrees(ang) - 90, seat="Canvas", wood="Teak")
            block("SunDeck", tx2 + math.cos(ang) * 3.8 - 1.4, ty2 + math.sin(ang) * 3.8 - 1.4,
                  tx2 + math.cos(ang) * 3.8 + 1.4, ty2 + math.sin(ang) * 3.8 + 1.4, 3.1)
    # FESTOON LIGHTS: strings of bulbs from the overhang's edge down to the ensign staff
    for ey in (20.0, 65.0, 110.0):
        a_ = Vector((61.0, ey, H - 0.5))
        b_ = Vector((1.2, mid + (ey - mid) * 0.05, 17.0))
        n = 14
        prev = a_
        for k in range(1, n + 1):
            t = k / n
            q = a_.lerp(b_, t) - Vector((0, 0, math.sin(t * math.pi) * 3.5))
            p.rod(prev.to_tuple(), q.to_tuple(), 0.05, "Black", seg=4)
            if k < n:
                p.rod(q.to_tuple(), (q - Vector((0, 0, 0.5))).to_tuple(), 0.05, "Black", seg=4)
                R.glow.sphere((q - Vector((0, 0, 0.85))).to_tuple(), 0.32, "Lamp", seg=6, sz=1.3)
            prev = q
    palm(R, 82.0, 14.0, 8.0)
    palm(R, 82.0, 116.0, 8.0)
    block("SunDeck", 79.5, 11.5, 84.5, 16.5, 3.4)
    block("SunDeck", 79.5, 113.5, 84.5, 118.5, 3.4)
    # the ensign staff and flag (a red ensign, its canton dark)
    fx, fy = 3.2, mid
    p.cyl((fx, fy, 0.3), 0.9, 0.6, "Brass", seg=12)
    p.rod((fx, fy, 0.5), (fx - 2.4, fy, 19.0), 0.25, "Teak", seg=8, r2=0.16)
    p.sphere((fx - 2.45, fy, 19.2), 0.45, "Gold", seg=8)
    for k in range(8):
        t0, t1 = k / 8, (k + 1) / 8
        wv0, wv1 = math.sin(t0 * 5.0) * 0.6, math.sin(t1 * 5.0) * 0.6
        ax_, bx_ = fx - 2.2 - t0 * 10.0, fx - 2.2 - t1 * 10.0
        col = "Ink" if (t1 <= 0.5) else "LampRed"
        p.quad((ax_, fy + wv0, 18.4), (bx_, fy + wv1, 18.4 - t1 * 0.4), (bx_, fy + wv1, 12.4 - t1 * 0.6), (ax_, fy + wv0, 12.4 - t0 * 0.6),
               "Antifoul" if t0 >= 0.5 or k >= 4 else "Navy", both=True)
    # life rings hung inside the bulwark, either quarter
    for (x, y, rz) in ((30.0, 2.2, 0.0), (30.0, 127.8, 180.0)):
        M = Matrix.Translation((x, y + (1.6 if rz == 0 else -1.6), 2.8)) @ Matrix.Rotation(math.radians(90), 4, "X")
        p.torus((0, 0, 0), 1.6, 0.55, "LifeRing", axis="Z", seg=20, ring=8, M=M)
        for q in range(4):
            ang = math.radians(45 + 90 * q)
            p.box((math.cos(ang) * 1.6, math.sin(ang) * 1.6, 0), (0.7, 0.7, 1.25), "White", M=M, rz=math.degrees(ang))
    # deck lights low on the bulwarks
    for x in (14.0, 40.0, 66.0):
        for y in (2.9, 127.1):
            R.glow.box((x, y + (0.5 if y < 60 else -0.5), 1.4), (1.4, 0.3, 0.6), "Lamp")
    return R.finish(coll, mat)


def build_saloon(coll, mat):
    R = Room("Saloon")
    x, y, w, h = ROOMS["Saloon"]
    walls = interior(R, "Saloon", floor="carpet", window_sides=("aft",),
                     windows={"aft": [20.0, 40.0, 90.0, 110.0]}, beams=11.5, door_kind=None)
    p = R.props
    mid = y + h / 2
    # a coffered deckhead: beams fore-and-aft too
    for yy in (mid - 20, mid, mid + 20):
        R.shell.span(x + IN, yy - 0.7, H - 2.0, x + w - IN, yy + 0.7, H, "Mahogany", 0.1)
    rug(R, 126, mid, 42, 34)
    chandelier(R, 112, mid, r=4.4)
    chandelier(R, 146, mid, r=4.4)
    # the fireplace on the forward bulkhead between the two doors, a mirror over it
    fw = walls["fwd"]
    fw.slab(p, mid - 7, mid + 7, 0, 8.4, 0.3, 2.6, "Marble", 0.15)
    fw.slab(p, mid - 4.2, mid + 4.2, 0.6, 6.2, 2.0, 2.65, "Black")
    fw.slab(R.glow, mid - 3.2, mid + 3.2, 0.7, 2.2, 1.3, 1.9, "LampRed")  # embers
    fw.slab(p, mid - 3.2, mid + 3.2, 0.6, 1.0, 1.0, 2.5, "SteelDark")  # the grate
    fw.slab(p, mid - 8.0, mid + 8.0, 8.4, 9.2, 0.3, 3.2, "Marble", 0.15)  # mantel
    fw.slab(p, mid - 5.5, mid + 5.5, 10.0, 18.5, 0.3, 0.6, "Gold", 0.2)
    fw.slab(R.glass, mid - 4.8, mid + 4.8, 10.6, 17.9, 0.6, 0.65, "Glass")
    for k, uu in enumerate((mid - 6.5, mid + 6.5)):
        M = fw.frame(uu, 9.2, 2.0)
        p.lathe(tuple(M @ Vector((0, 0, 0))), [(0.6, 0), (0.6, 0.2), (0.2, 0.4), (0.25, 2.6), (0.5, 3.0), (0, 3.0)], "Brass", seg=10)
    # a clock on the mantel
    M = fw.frame(mid, 9.2, 1.6)
    p.box((0, 0, 1.6), (2.6, 1.2, 3.2), "MahoganyDark", M=M, bevel=0.3)
    p.cyl((0, 0.65, 2.0), 0.9, 0.1, "Cream", seg=16, axis="Y", M=M)
    block("Saloon", x + w - 3.3, mid - 8, x + w, mid + 8, 9.2)
    # two chesterfields facing across the rug, armchairs at the ends, a coffee table
    sofa(R, 126, mid - 11, 0, 14, "Leather")
    sofa(R, 126, mid + 11, 180, 14, "Leather")
    armchair(R, 112, mid, -90, "LeatherRed")
    armchair(R, 140, mid, 90, "LeatherRed")
    p.span(120, mid - 3.2, 2.2, 132, mid + 3.2, 2.7, "Mahogany", 0.1)
    p.span(120.8, mid - 2.6, 0.0, 131.2, mid + 2.6, 2.2, "MahoganyDark")
    p.box((124, mid, 2.95), (3.0, 2.2, 0.5), "BookRed", rz=10)
    p.box((124, mid, 3.4), (2.8, 2.0, 0.4), "BookGreen", rz=-6)
    p.lathe((129, mid + 0.8, 2.7), [(0.5, 0), (0.7, 0.6), (0.9, 1.6), (0.0, 1.65)], "Silver", seg=12)  # a bowl
    block("Saloon", 120, mid - 3.2, 132, mid + 3.2, 2.7)
    # THE GRAND PIANO in the port forward corner, its lid up
    px, py = 162.0, 26.0
    M = Matrix.Translation((px, py, 0)) @ Matrix.Rotation(math.radians(200), 4, "Z")
    case = [(-3.0, -5.0), (3.0, -5.0), (3.0, 1.0), (2.2, 3.6), (0.4, 5.4), (-1.8, 6.0), (-3.0, 5.4)]
    tt = bmesh.new()
    v0 = [tt.verts.new((a, b, 3.0)) for a, b in case]
    v1 = [tt.verts.new((a, b, 4.6)) for a, b in case]
    tt.faces.new(list(reversed(v0)))
    tt.faces.new(v1)
    for k in range(len(case)):
        tt.faces.new((v0[k], v0[(k + 1) % len(case)], v1[(k + 1) % len(case)], v1[k]))
    bmesh.ops.recalc_face_normals(tt, faces=tt.faces)
    bmesh.ops.triangulate(tt, faces=[f for f in tt.faces if len(f.verts) > 4])
    p._commit(tt, "Piano", M)
    p.box((0, -5.6, 3.6), (6.0, 1.4, 0.6), "Piano", M=M)
    p.box((0, -5.6, 3.95), (5.6, 1.0, 0.12), "Linen", M=M)  # keys
    for k in range(20):
        p.box((-2.6 + k * 0.27, -5.35, 4.04), (0.14, 0.5, 0.1), "Black", M=M)
    p.box((0, 1.0, 6.9), (5.6, 9.0, 0.15), "Piano", M=M, rx=-28)  # the lid, propped
    p.rod(tuple(M @ Vector((2.4, 1.0, 4.6))), tuple(M @ Vector((2.4, 1.0, 8.3))), 0.07, "Brass")
    for (lx, ly) in ((-2.6, -4.4), (2.6, -4.4), (0.0, 4.8)):
        p.lathe(tuple(M @ Vector((lx, ly, 0))), [(0.35, 0), (0.5, 0.4), (0.35, 2.8), (0.5, 3.0), (0, 3.0)], "Piano", seg=8)
    p.box((0, -5.3, 5.4), (2.8, 0.15, 1.6), "Piano", M=M, rx=10)  # music desk
    p.box((0, -5.2, 5.5), (2.4, 0.05, 1.3), "Paper", M=M, rx=10)
    # the stool
    p.box(tuple(M @ Vector((0, -8.6, 2.2))), (3.0, 1.6, 0.5), "Leather", rz=20, bevel=0.15)
    for sx in (-1.2, 1.2):
        for sy in (-0.6, 0.6):
            p.rod(tuple(M @ Vector((sx, -8.6 + sy, 0))), tuple(M @ Vector((sx, -8.6 + sy, 2.0))), 0.14, "Piano")
    block("Saloon", px - 5.2, py - 5.6, px + 5.2, py + 5.8, 4.6)
    # a card corner aft to port: a round table, four chairs, cards laid out
    table_round(R, 104, 26, r=3.2, h=3.6, top="Mahogany")
    p.cyl((104, 26, 3.62), 2.8, 0.05, "Felt", seg=24)
    for k in range(4):
        ang = math.radians(90 * k + 45)
        chair(R, 104 + math.cos(ang) * 5.0, 26 + math.sin(ang) * 5.0, 90 * k + 45 + 90 + 180, seat="Velvet")
    for k in range(5):
        p.box((103 + k * 0.5, 25.6 + (k % 2) * 0.4, 3.7), (0.9, 1.3, 0.03), "Linen" if k % 2 else "Paper", rz=k * 14)
    # a long sideboard with lamps on the starboard aft wall stretch, a drinks tray
    sw = walls["stbd"]
    # writing desk to starboard forward with a banker's lamp
    dx, dy = 164.0, 112.0
    p.span(dx - 5, dy - 2.6, 3.4, dx + 5, dy + 2.6, 3.8, "Mahogany", 0.1)
    for sx in (-4.4, 4.4):
        p.span(dx + sx - 0.6, dy - 2.2, 0, dx + sx + 0.6, dy + 2.2, 3.4, "MahoganyDark")
    p.span(dx - 3.6, dy - 2.0, 3.8, dx + 3.6, dy + 0.4, 3.85, "Felt")
    p.cyl((dx + 3.2, dy + 1.2, 3.9), 0.6, 0.15, "Brass", seg=10)
    p.rod((dx + 3.2, dy + 1.2, 3.9), (dx + 3.2, dy + 1.2, 5.2), 0.1, "Brass")
    R.glow.box((dx + 3.2, dy + 0.9, 5.4), (2.2, 1.0, 0.7), "LampGreen", bevel=0.25)
    chair(R, dx, dy - 4.2, 180, seat="Leather")
    block("Saloon", dx - 5.2, dy - 2.8, dx + 5.2, dy + 2.8, 3.9)
    for (lx, ly) in ((96.0, 12.0), (96.0, 118.0), (172.0, 52.0), (172.0, 78.0)):
        palm(R, lx, ly, 8.5) if lx < 100 else lamp_table(R, lx, ly)
    block("Saloon", 93.5, 9.5, 98.5, 14.5, 3.4)
    block("Saloon", 93.5, 115.5, 98.5, 120.5, 3.4)
    # paintings on the forward bulkhead either side of the fireplace, sconces
    painting(R, fw, mid - 16, 14.0, "ninth_wave", w=9.0)
    painting(R, fw, mid + 16, 14.0, "temeraire", w=9.0)
    return R.finish(coll, mat)


def build_dining(coll, mat):
    R = Room("Dining")
    x, y, w, h = ROOMS["Dining"]
    walls = interior(R, "Dining", floor="parquet", window_sides=(), beams=12.0, upper="Walnut")
    p = R.props
    cx, cy = x + w / 2, y + h / 2 + 2
    rug(R, cx, cy, 52, 26, field="Velvet", border="RugGold")
    # the long table, a linen cloth, twelve chairs
    L = 38.0
    p.span(cx - L / 2, cy - 4.2, 3.3, cx + L / 2, cy + 4.2, 3.7, "Mahogany", 0.1)
    p.span(cx - L / 2 + 0.4, cy - 4.5, 2.6, cx + L / 2 - 0.4, cy + 4.5, 3.72, "Linen")
    p.span(cx - L / 2 + 1.0, cy - 1.0, 3.72, cx + L / 2 - 1.0, cy + 1.0, 3.75, "Velvet")  # a runner
    for k in range(4):
        lx = cx - L / 2 + 3 + k * (L - 6) / 3
        p.lathe((lx, cy, 0), [(1.6, 0), (1.6, 0.3), (0.5, 0.7), (0.4, 2.4), (0.7, 2.8), (0.0, 3.3)], "MahoganyDark", seg=12)
    for k in range(6):
        lx = cx - L / 2 + 3.5 + k * (L - 7) / 5
        for sgn in (-1, 1):
            chair(R, lx, cy + sgn * 6.4, 180 if sgn < 0 else 0, seat="Velvet")
            # a place setting: charger, plate, glasses, cutlery
            py_ = cy + sgn * 3.0
            p.cyl((lx, py_, 3.78), 1.25, 0.06, "Gold", seg=16)
            p.cyl((lx, py_, 3.84), 1.0, 0.07, "Linen", seg=16)
            p.box((lx - 1.6, py_, 3.79), (0.12, 1.6, 0.04), "Silver")
            p.box((lx + 1.6, py_, 3.79), (0.12, 1.6, 0.04), "Silver")
            p.lathe((lx + 1.4, py_ - sgn * 1.6, 3.75), [(0.35, 0), (0.08, 0.1), (0.06, 0.8), (0.4, 1.1), (0.42, 1.6), (0, 1.6)], "Glass", seg=8)
    for k in (-1, 1):  # candelabra (electric)
        lx = cx + k * 8.0
        p.lathe((lx, cy, 3.75), [(0.9, 0), (0.9, 0.2), (0.3, 0.5), (0.2, 3.0), (0.0, 3.05)], "Silver", seg=12)
        for j in range(5):
            ang = 2 * math.pi * j / 5
            ex, ey = lx + math.cos(ang) * 1.4, cy + math.sin(ang) * 1.4
            p.rod((lx, cy, 6.2), (ex, ey, 6.6), 0.09, "Silver")
            p.cyl((ex, ey, 6.9), 0.16, 0.8, "Linen", seg=6)
            R.glow.sphere((ex, ey, 7.45), 0.17, "Lamp", seg=6, sz=1.8)
        p.cyl((lx, cy, 7.0), 0.16, 1.2, "Linen", seg=6)
        R.glow.sphere((lx, cy, 7.75), 0.17, "Lamp", seg=6, sz=1.8)
    # a silver tureen and fruit in the middle
    p.lathe((cx, cy, 3.75), [(0.8, 0), (1.2, 0.5), (1.4, 1.2), (1.0, 1.6), (0.3, 1.8), (0.25, 2.1), (0, 2.1)], "Silver", seg=14)
    block("Dining", cx - L / 2, cy - 4.5, cx + L / 2, cy + 4.5, 3.8)
    for k in range(6):
        lx = cx - L / 2 + 3.5 + k * (L - 7) / 5
        for sgn in (-1, 1):
            block("Dining", lx - 1.4, cy + sgn * 6.4 - 1.4, lx + 1.4, cy + sgn * 6.4 + 1.4, 3.1)
    chandelier(R, cx - 10, cy, r=3.6)
    chandelier(R, cx + 10, cy, r=3.6)
    # sideboards on the inboard wall (starboard), silver domes, a portrait of the owner over them
    sw = walls["stbd"]
    for u in (x + 12.0, x + w - 12.0):
        sw.slab(p, u - 7.0, u + 7.0, 0.0, 4.8, 0.3, 3.4, "Mahogany", 0.1)
        sw.slab(p, u - 7.2, u + 7.2, 4.8, 5.2, 0.3, 3.6, "MahoganyLight", 0.1)
        for k in range(3):
            sw.slab(p, u - 6.4 + k * 4.4, u - 2.4 + k * 4.4, 0.8, 4.2, 3.4, 3.5, "MahoganyLight", 0.1)
        for k in (-1, 1):
            M = sw.frame(u + k * 3.5, 5.2, 1.8)
            p.lathe(tuple(M @ Vector((0, 0, 0))), [(1.3, 0), (1.3, 0.2), (1.2, 0.5), (0.9, 1.4), (0.3, 1.8), (0.2, 2.1), (0, 2.1)], "Silver", seg=14)
        a, b = (u - 7.2, u + 7.2)
        if sw.axis == "x":
            block("Dining", a, sw.face - 3.6, b, sw.face, 5.2)
    painting(R, sw, x + 12.0, 14.5, "rembrandt", h=11.0)
    painting(R, sw, x + w - 12.0, 14.5, "steamship_moon", w=10.0)
    painting(R, walls["aft"], y + 12.0, 14.0, "storm_moon", w=7.0)
    painting(R, walls["fwd"], y + 50.0, 14.0, "ninth_wave", w=7.0)
    for u in (x + 26.0, x + w - 26.0):
        sconce(R, sw, u, 15.5)
    palm(R, x + 4.0, y + h - 4.0, 8.0)
    palm(R, x + w - 4.0, y + h - 4.0, 8.0)
    block("Dining", x + 1.5, y + h - 6.5, x + 6.5, y + h - 1.5, 3.4)
    block("Dining", x + w - 6.5, y + h - 6.5, x + w - 1.5, y + h - 1.5, 3.4)
    return R.finish(coll, mat)


def build_bar(coll, mat):
    R = Room("Bar")
    x, y, w, h = ROOMS["Bar"]
    walls = interior(R, "Bar", floor="parquet", window_sides=("stbd",),
                     windows={"stbd": WINDOW_U[("Bar", "stbd")]}, beams=12.0, upper="Walnut", frieze="Gold")
    p = R.props
    fw = walls["fwd"]
    # THE BACK BAR on the forward bulkhead: mirrored shelves of bottles, lit from under each shelf
    u0, u1 = y + 4.0, y + 40.0
    fw.slab(p, u0, u1, 0, 4.0, 0.3, 2.4, "MahoganyDark", 0.1)
    fw.slab(p, u0, u1, 4.0, 4.4, 0.3, 2.6, "Marble", 0.1)
    fw.slab(R.glass, u0 + 0.6, u1 - 0.6, 4.4, 16.0, 0.3, 0.35, "Glass")
    fw.slab(p, u0, u0 + 0.8, 4.4, 17.0, 0.3, 1.6, "Mahogany")
    fw.slab(p, u1 - 0.8, u1, 4.4, 17.0, 0.3, 1.6, "Mahogany")
    fw.slab(p, u0 - 0.4, u1 + 0.4, 16.6, 18.0, 0.3, 2.0, "Mahogany", 0.15)
    fw.slab(p, u0 - 0.4, u1 + 0.4, 18.0, 18.3, 0.3, 2.1, "Gold")
    for zz in (8.2, 12.2):
        fw.slab(p, u0 + 0.8, u1 - 0.8, zz - 0.3, zz, 0.3, 1.5, "MahoganyLight")
        fw.slab(R.glow, u0 + 1.2, u1 - 1.2, zz - 0.42, zz - 0.3, 0.6, 1.3, "Window")
    bottles = R.mesh("Bottles")
    for k in range(int((u1 - u0 - 2) / 0.95)):
        u = u0 + 1.4 + k * 0.95
        for zi, zz in enumerate((4.4, 8.2, 12.2)):
            col = ("Bottle", "Amber", "Wine", "Glass", "Amber", "Bottle", "Wine")[(k * 3 + zi * 2) % 7]
            hgt = 2.4 + 0.6 * _rnd(k, zi)
            M = fw.frame(u, zz, 0.9)
            bottles.lathe(tuple(M @ Vector((0, 0, 0))), [(0.32, 0), (0.32, hgt * 0.62), (0.12, hgt * 0.8), (0.1, hgt), (0, hgt)], col, seg=7)
    block("Bar", x + w - 2.6, u0, x + w, u1, 17.0)
    # THE COUNTER: a long curved front of fluted mahogany with a brass foot rail and a marble top
    cx0 = x + w - 13.0
    pts = []
    for k in range(17):
        t = k / 16
        yy = u0 + 1.0 + t * (u1 - u0 - 2.0)
        bulge = math.sin(t * math.pi) * 2.2
        pts.append((cx0 - bulge, yy))
    for (ax, ay), (bx, by) in zip(pts, pts[1:]):
        L = math.hypot(bx - ax, by - ay)
        ang = math.degrees(math.atan2(by - ay, bx - ax))
        mx, my = (ax + bx) / 2, (ay + by) / 2
        p.box((mx, my, 2.0), (L + 0.05, 1.6, 4.0), "Mahogany", rz=ang)
        for j in range(3):
            p.box((mx - 0.8, my - L / 2 + (j + 0.5) * L / 3, 2.0), (0.2, 0.3, 3.6), "MahoganyLight", rz=0)
        p.box((mx, my, 4.25), (L + 0.3, 2.6, 0.5), "Marble", rz=ang, bevel=0.12)
        p.box((mx - 1.4, my, 0.9), (L + 0.1, 0.3, 0.3), "Brass", rz=ang)
    for (ax, ay) in pts[::4]:
        p.rod((ax - 1.4, ay, 0.0), (ax - 1.4, ay, 0.9), 0.12, "Brass", seg=6)
    p.box((cx0 + 1.0, u0 + 0.5, 2.0), (3.0, 1.0, 4.0), "Mahogany")
    p.box((cx0 + 1.0, u1 - 0.5, 2.0), (3.0, 1.0, 4.0), "Mahogany")
    block("Bar", cx0 - 3.2, u0, cx0 + 1.0, u1, 4.5)
    # on the counter: a cocktail shaker, glasses, a soda siphon
    p.lathe((cx0 - 0.6, u0 + 10, 4.5), [(0.4, 0), (0.45, 1.6), (0.3, 2.0), (0.15, 2.3), (0, 2.3)], "Silver", seg=10)
    for k in range(4):
        p.lathe((cx0 - 0.4, u0 + 14 + k * 1.2, 4.5), [(0.3, 0), (0.06, 0.1), (0.05, 0.6), (0.6, 1.2), (0, 1.2)], "Glass", seg=8)
    p.lathe((cx0 - 0.5, u0 + 26, 4.5), [(0.5, 0), (0.5, 2.0), (0.2, 2.4), (0.2, 3.0), (0, 3.0)], "Bottle", seg=10)
    # stools along it
    for k in range(6):
        sy = u0 + 4.0 + k * 5.6
        sx = cx0 - 4.6 - math.sin((sy - u0) / (u1 - u0) * math.pi) * 2.2
        p.lathe((sx, sy, 0), [(1.1, 0), (1.1, 0.2), (0.25, 0.4), (0.2, 3.6), (0, 3.6)], "Brass", seg=10)
        p.torus((sx, sy, 1.6), 0.8, 0.08, "Brass", seg=12, ring=4)
        p.cyl((sx, sy, 3.9), 1.1, 0.6, "LeatherRed", seg=14)
        block("Bar", sx - 1.1, sy - 1.1, sx + 1.1, sy + 1.1, 4.2)
    # COCKTAIL TABLES with tub chairs, a little dance floor by the windows, a gramophone
    for (tx, ty) in ((x + 14, y + 14), (x + 14, y + 34), (x + 32, y + 24)):
        table_round(R, tx, ty, r=2.2, h=3.4, top="Black")
        p.cyl((tx, ty, 3.42), 2.0, 0.04, "Gold", seg=20)
        R.glow.lathe((tx, ty, 3.45), [(0.5, 0), (0.3, 0.9), (0.5, 1.2), (0, 1.25)], "Lamp", seg=10)
        for k in range(3):
            ang = math.radians(120 * k + 30)
            armchair(R, tx + math.cos(ang) * 4.8, ty + math.sin(ang) * 4.8, math.degrees(ang) + 90, "Velvet")
    # the dance floor: a checker of light and dark wood, a brass edge
    dx0, dy0 = x + 6.0, y + h - 22.0
    for i in range(8):
        for j in range(5):
            col = "ParquetLight" if (i + j) % 2 else "Black"
            p.span(dx0 + i * 3.0, dy0 + j * 3.0, 0.0, dx0 + (i + 1) * 3.0, dy0 + (j + 1) * 3.0, 0.24, col)
    p.span(dx0 - 0.3, dy0 - 0.3, 0.0, dx0 + 24.3, dy0, 0.3, "Brass")
    p.span(dx0 - 0.3, dy0 + 15.0, 0.0, dx0 + 24.3, dy0 + 15.3, 0.3, "Brass")
    gx, gy = x + 34.0, y + h - 6.0
    p.span(gx - 1.8, gy - 1.8, 0, gx + 1.8, gy + 1.8, 4.0, "Mahogany", 0.1)
    p.span(gx - 2.0, gy - 2.0, 4.0, gx + 2.0, gy + 2.0, 5.0, "MahoganyDark", 0.1)
    p.cyl((gx, gy, 5.1), 1.6, 0.1, "Black", seg=18)
    p.rod((gx + 1.2, gy, 5.2), (gx + 1.0, gy - 1.0, 6.2), 0.12, "Brass")
    p.lathe((gx + 1.0, gy - 1.0, 6.2), [(0.1, 0), (0.3, 1.2), (0.9, 2.6), (2.2, 4.0), (0, 4.0)], "Brass", seg=14,
            M=Matrix.Rotation(math.radians(-40), 4, "X"))
    block("Bar", gx - 2.0, gy - 2.0, gx + 2.0, gy + 2.0, 5.0)
    for u in (x + 12.0, x + 60.0):  # (the dining room's door is between them)
        sconce(R, walls["port"], u, 15.0)
    painting(R, walls["aft"], y + 12.0, 14.5, "galilee", h=9.5)
    painting(R, walls["port"], x + 24.0, 14.5, "temeraire", w=8.0)
    return R.finish(coll, mat)


def bookcase(R, wall, a, b, top=18.0, seed=0.0, books=None):
    """Floor-to-cornice shelves of books: a mahogany carcase, a deep plinth, books of mixed colours
    and heights, the odd one leaning, a brass rail for the ladder."""
    p = R.props
    wall.slab(p, a, b, 0, 2.0, 0.3, 3.2, "MahoganyDark", 0.1)
    wall.slab(p, a, b, top, top + 1.4, 0.3, 3.4, "Mahogany", 0.15)
    wall.slab(p, a, b, 0, top, 0.3, 0.5, "MahoganyDark")
    n = max(1, int((b - a) / 6.0))
    step = (b - a) / n
    for k in range(n + 1):
        u = a + k * step
        wall.slab(p, u - 0.35, u + 0.35, 2.0, top, 0.3, 3.2, "Mahogany")
    shelves = [2.0, 5.4, 8.8, 12.2, 15.4]
    for zz in shelves[1:]:
        wall.slab(p, a, b, zz - 0.3, zz, 0.3, 3.1, "Mahogany")
    cols = ("BookRed", "BookGreen", "BookBlue", "BookTan", "BookBlack", "BookRed", "BookTan")
    for k in range(n):
        u0 = a + k * step + 0.4
        u1 = a + (k + 1) * step - 0.4
        for si, zz in enumerate(shelves[:-1]):
            u = u0 + 0.05
            j = 0
            while u < u1 - 0.35:
                tw = 0.32 + 0.3 * _rnd(j, si, seed + k)
                th = 2.0 + 0.9 * _rnd(j + 7, si, seed + k)
                if u + tw > u1:
                    break
                col = cols[int(_rnd(j, si * 3 + k, seed) * 7)]
                lean = 0.0
                if _rnd(j, si, seed + 5) > 0.93 and u + 1.2 < u1:
                    lean = 18.0
                M = wall.frame(u + tw / 2, zz, 0.6)
                bk = books or p
                bk.box((0, 1.2, th / 2), (tw, 2.2, th), col, M=M, ry=lean)
                if _rnd(j, si, seed + 9) > 0.6:
                    bk.box((0, 2.32, th * 0.72), (tw * 0.8, 0.12, 0.12), "Gold", M=M, ry=lean)
                u += tw + (0.9 if lean else 0.02)
                j += 1
    # the library ladder's rail
    wall.slab(p, a, b, top - 1.0, top - 0.7, 3.3, 3.6, "Brass")


def build_library(coll, mat):
    R = Room("Library")
    x, y, w, h = ROOMS["Library"]
    walls = interior(R, "Library", floor="carpet", window_sides=("port",),
                     windows={"port": WINDOW_U[("Library", "port")]}, beams=12.0, upper="Walnut")
    p = R.props
    # bookcases on the three inboard walls round the doors
    aw, fwd, sw = walls["aft"], walls["fwd"], walls["stbd"]
    b1, b2 = R.mesh("Books"), R.mesh("Books2")
    bookcase(R, aw, y + 0.5, y + 21.5, seed=1, books=b1)
    bookcase(R, aw, y + 37.5, y + h - 0.5, seed=2, books=b1)
    bookcase(R, fwd, y + 0.5, y + 21.5, seed=3, books=b1)
    bookcase(R, fwd, y + 37.5, y + h - 0.5, seed=4, books=b2)
    bookcase(R, sw, x + 0.5, x + 16.0, seed=5, books=b2)
    bookcase(R, sw, x + 44.0, x + w - 0.5, seed=6, books=b2)
    block("Library", x, y, x + 3.7, y + 22, 19.4)
    block("Library", x, y + 37, x + 3.7, y + h, 19.4)
    block("Library", x + w - 3.7, y, x + w, y + 22, 19.4)
    block("Library", x + w - 3.7, y + 37, x + w, y + h, 19.4)
    block("Library", x, y + h - 3.7, x + 16.5, y + h, 19.4)
    block("Library", x + 43.5, y + h - 3.7, x + w, y + h, 19.4)
    # the fireplace on the inboard wall between the bookcases
    u = x + 22.0
    sw.slab(p, u - 5.5, u + 5.5, 0, 7.6, 0.3, 2.4, "MahoganyDark", 0.15)
    sw.slab(p, u - 3.4, u + 3.4, 0.5, 5.6, 1.8, 2.45, "Black")
    sw.slab(R.glow, u - 2.6, u + 2.6, 0.6, 1.8, 1.1, 1.7, "LampRed")
    sw.slab(p, u - 6.4, u + 6.4, 7.6, 8.4, 0.3, 3.0, "Mahogany", 0.15)
    painting(R, sw, u, 13.5, "storm_moon", w=7.0)
    block("Library", u - 6.4, y + h - 3.2, u + 6.4, y + h, 8.4)
    # two wingbacks at the fire, a low table, a globe on its stand
    armchair(R, u - 6.0, y + h - 12.0, 200, "LeatherRed", wing=True)
    armchair(R, u + 6.0, y + h - 12.0, 160, "LeatherRed", wing=True)
    gx, gy = x + 50.0, y + h - 9.0  # clear of the galley door
    p.lathe((gx, gy, 0), [(1.8, 0), (1.8, 0.3), (0.4, 0.8), (0.3, 3.2), (0.0, 3.3)], "Mahogany", seg=12)
    p.torus((gx, gy, 5.0), 2.2, 0.12, "Brass", axis="X", seg=24, ring=4)
    p.sphere((gx, gy, 5.0), 2.0, "Chart", seg=14)
    for k in range(5):
        p.box((gx + (k - 2) * 0.6, gy - 1.2 + (k % 3) * 0.8, 5.0 + (k - 2) * 0.5), (0.9, 1.4, 1.0), "BookGreen")
    block("Library", gx - 2.2, gy - 2.2, gx + 2.2, gy + 2.2, 7.2)
    # THE CARD TABLE in the middle: green baize, a hand of cards dealt and abandoned, four chairs
    cx, cy = x + w / 2 + 2, y + 24.0
    rug(R, cx, cy, 26, 22, field="VelvetGreen", border="RugGold")
    p.span(cx - 3.8, cy - 3.8, 3.3, cx + 3.8, cy + 3.8, 3.7, "Mahogany", 0.1)
    p.span(cx - 3.2, cy - 3.2, 3.7, cx + 3.2, cy + 3.2, 3.75, "Felt")
    for sx in (-3.2, 3.2):
        for sy in (-3.2, 3.2):
            p.lathe((cx + sx, cy + sy, 0), [(0.35, 0), (0.45, 0.6), (0.3, 3.3), (0, 3.3)], "Mahogany", seg=8)
    for k in range(4):
        ang = math.radians(90 * k)
        chair(R, cx + math.cos(ang) * 5.8, cy + math.sin(ang) * 5.8, 90 * k + 90, seat="Leather")
        block("Library", cx + math.cos(ang) * 5.8 - 1.4, cy + math.sin(ang) * 5.8 - 1.4,
              cx + math.cos(ang) * 5.8 + 1.4, cy + math.sin(ang) * 5.8 + 1.4, 3.1)
    for k in range(9):
        ang = k * 0.7
        r = 1.0 + 1.4 * _rnd(k, 3)
        p.box((cx + math.cos(ang) * r, cy + math.sin(ang) * r, 3.78 + k * 0.01), (0.9, 1.3, 0.03),
              "Linen" if k % 3 else "Paper", rz=math.degrees(ang) * 1.7)
    p.box((cx - 2.4, cy + 2.4, 3.95), (1.0, 1.4, 0.4), "Linen")  # the deck
    for k in range(6):  # poker chips
        p.cyl((cx + 2.2, cy - 2.2 + k * 0.05, 3.8 + k * 0.12), 0.45, 0.1, "LampRed" if k % 2 else "Black", seg=12)
    block("Library", cx - 3.8, cy - 3.8, cx + 3.8, cy + 3.8, 3.8)
    # a reading table under the windows with green-shaded lamps
    rx, ry = x + w / 2, y + 7.0
    p.span(rx - 9, ry - 2.6, 3.4, rx + 9, ry + 2.6, 3.8, "Mahogany", 0.1)
    for sx in (-8.2, 8.2):
        p.span(rx + sx - 0.6, ry - 2.2, 0, rx + sx + 0.6, ry + 2.2, 3.4, "MahoganyDark")
    for sx in (-5.0, 5.0):
        p.cyl((rx + sx, ry, 3.9), 0.6, 0.15, "Brass", seg=10)
        p.rod((rx + sx, ry, 3.9), (rx + sx, ry, 5.0), 0.1, "Brass")
        R.glow.box((rx + sx, ry, 5.2), (2.4, 1.0, 0.7), "LampGreen", bevel=0.25)
    p.box((rx - 1.0, ry - 0.6, 3.95), (2.2, 3.0, 0.3), "BookRed", rz=8)
    p.box((rx - 1.0, ry - 0.6, 4.2), (2.1, 1.4, 0.05), "Paper", rz=8)
    block("Library", rx - 9, ry - 2.8, rx + 9, ry + 2.8, 3.8)
    # the library ladder leaning on the aft bookcase
    lx, ly = x + 4.6, y + 14.0
    for sy in (-1.0, 1.0):
        p.rod((lx, ly + sy, 0), (lx - 1.3, ly + sy, 17.4), 0.14, "Mahogany", seg=6)
    for k in range(1, 12):
        t = k / 12
        p.rod((lx - 1.3 * t, ly - 1.0, 17.4 * t), (lx - 1.3 * t, ly + 1.0, 17.4 * t), 0.1, "Mahogany", seg=6)
    for u in (x + 12.0, x + w - 12.0):
        sconce(R, walls["port"], u, 15.5)
    return R.finish(coll, mat)


def build_galley(coll, mat):
    R = Room("Galley")
    x, y, w, h = ROOMS["Galley"]
    walls = interior(R, "Galley", floor="tile", window_sides=("stbd",), portholes=True,
                     windows={"stbd": WINDOW_U[("Galley", "stbd")]}, beams=12.0,
                     upper="Cream", frieze="White", ceiling_colour="White")
    p = R.props
    sw, pw, aw, fw = walls["stbd"], walls["port"], walls["aft"], walls["fwd"]
    # stainless counters with cupboards under the portholes, a deep sink
    sw.slab(p, x + 2, x + w - 2, 0, 3.8, 0.3, 3.4, "SteelDark", 0.05)
    sw.slab(p, x + 2, x + w - 2, 3.8, 4.2, 0.3, 3.6, "Steel", 0.05)
    for k in range(int((w - 4) / 4)):
        u = x + 2 + k * 4 + 2
        sw.slab(p, u - 1.8, u + 1.8, 0.4, 3.5, 3.4, 3.5, "Steel")
        sw.slab(p, u - 0.6, u + 0.6, 2.6, 2.8, 3.5, 3.7, "SteelDark")
    su = x + 30
    sw.slab(p, su - 3.0, su + 3.0, 2.0, 4.22, 0.9, 3.0, "Black")
    M = sw.frame(su, 4.2, 0.6)
    p.rod(tuple(M @ Vector((0, 0, 0))), tuple(M @ Vector((0, 0, 2.6))), 0.18, "Steel")
    p.rod(tuple(M @ Vector((0, 0, 2.6))), tuple(M @ Vector((0, 1.6, 2.4))), 0.16, "Steel")
    block("Galley", x + 2, y + h - 3.6, x + w - 2, y + h, 4.2)
    # THE RANGE on the inboard (port) wall: a black iron stove, a hood, pots on the hob
    ru = x + 20.0
    pw.slab(p, ru - 8, ru + 8, 0, 4.0, 0.3, 4.2, "Black", 0.1)
    pw.slab(p, ru - 8.2, ru + 8.2, 4.0, 4.3, 0.3, 4.4, "SteelDark")
    for k in range(3):
        pw.slab(p, ru - 7 + k * 5, ru - 3 + k * 5, 1.0, 3.2, 4.2, 4.3, "SteelDark")
        pw.slab(p, ru - 5.6 + k * 5, ru - 4.4 + k * 5, 2.0, 2.2, 4.3, 4.6, "Brass")
    pw.slab(p, ru - 9, ru + 9, 15.0, 18.0, 0.3, 4.6, "Steel", 0.1)
    pw.slab(p, ru - 6, ru + 6, 18.0, H - 2.4, 0.3, 2.8, "Steel")
    for k, (du, col, rr, hh) in enumerate(((-4.5, "Steel", 1.4, 2.2), (0.0, "BrassDark", 1.7, 1.4), (4.5, "SteelDark", 1.2, 2.6))):
        M = pw.frame(ru + du, 4.3, 2.4)
        p.lathe(tuple(M @ Vector((0, 0, 0))), [(rr, 0), (rr, hh), (rr + 0.15, hh), (0, hh)], col, seg=14)
        p.rod(tuple(M @ Vector((rr, 0, hh * 0.8))), tuple(M @ Vector((rr + 1.6, 0, hh * 0.8))), 0.12, "Black")
    block("Galley", ru - 8.2, y, ru + 8.2, y + 4.7, 4.3)
    # the butcher's block island in the middle, a pot rack over it with pans hanging
    ix, iy = x + 40.0, y + 28.0
    p.span(ix - 10, iy - 4, 3.4, ix + 10, iy + 4, 4.2, "TeakDark", 0.1)
    for k in range(10):
        p.span(ix - 10 + k * 2 + 0.05, iy - 4, 4.2, ix - 8 + k * 2 - 0.05, iy + 4, 4.25, "Teak")
    p.span(ix - 9.4, iy - 3.4, 0, ix + 9.4, iy + 3.4, 3.4, "SteelDark")
    block("Galley", ix - 10, iy - 4, ix + 10, iy + 4, 4.25)
    for sx in (-9, 9):
        p.rod((ix + sx, iy, 13.0), (ix + sx, iy, H - 2.4), 0.12, "SteelDark")
    p.span(ix - 9.5, iy - 3.0, 12.6, ix + 9.5, iy + 3.0, 13.0, "SteelDark")
    for k in range(7):
        hx = ix - 8 + k * 2.7
        p.rod((hx, iy, 12.6), (hx, iy, 11.4), 0.06, "Steel")
        p.lathe((hx, iy, 8.6), [(0, 0), (1.2, 0.1), (1.3, 0.7), (0, 0.7)], "BrassDark" if k % 2 else "Steel", seg=12,
                M=Matrix.Rotation(math.radians(90), 4, "X"))
        p.rod((hx, iy, 11.4), (hx, iy, 9.9), 0.1, "Black")
    # on the block: a chopping board, a cleaver, onions, a bottle of wine
    p.span(ix - 5, iy - 2.2, 4.25, ix - 0.5, iy + 1.2, 4.5, "Teak")
    p.box((ix - 2.6, iy - 0.4, 4.6), (2.2, 1.0, 0.08), "Steel", rz=20)
    p.box((ix - 1.2, iy + 0.1, 4.62), (1.0, 0.25, 0.22), "Black", rz=20)
    for k in range(4):
        p.sphere((ix + 2 + k * 0.9, iy + 1.5 - (k % 2) * 0.6, 4.65), 0.42, "Canvas", seg=8)
    p.lathe((ix + 6, iy - 1.0, 4.25), [(0.4, 0), (0.4, 1.6), (0.15, 2.1), (0.12, 2.7), (0, 2.7)], "Wine", seg=10)
    # a magnetic rack of knives, hanging ladles, a wall of copper moulds, shelves of jars
    aw.slab(p, y + 8, y + 22, 9.0, 9.6, 0.3, 0.7, "Black")
    for k in range(7):
        M = aw.frame(y + 9 + k * 2.0, 9.3, 0.75)
        L = 1.8 + 0.6 * (k % 3)
        p.box((0, 0.05, -L / 2), (0.55, 0.06, L), "Steel", M=M)
        p.box((0, 0.1, 0.7), (0.35, 0.3, 1.4), "Black", M=M)
    for k in range(3):
        sh = 13.0 + k * 3.6
        fw.slab(p, y + 4, y + 22, sh - 0.3, sh, 0.3, 2.6, "Teak")
        for j in range(8):
            M = fw.frame(y + 5 + j * 2.1, sh, 1.4)
            col = ("Amber", "Bottle", "Canvas", "Wine")[(j + k) % 4]
            p.lathe(tuple(M @ Vector((0, 0, 0))), [(0.7, 0), (0.75, 1.6), (0.5, 2.0), (0.55, 2.4), (0, 2.4)], col, seg=8)
    # the cold room's steel door and a tall pantry on the forward wall
    fw.slab(p, y + 40, y + 52, 0, 19.0, 0.3, 1.5, "Steel", 0.1)
    fw.slab(p, y + 41, y + 51, 1.0, 18.0, 1.5, 1.6, "SteelDark")
    fw.slab(p, y + 49.6, y + 50.4, 7.0, 11.0, 1.6, 2.6, "Black")
    # sacks and crates of provisions in the aft corner
    for k in range(3):
        cxx, cyy = x + 6 + k * 4.4, y + 30 + (k % 2) * 1.5
        p.box((cxx, cyy, 1.6), (4.0, 3.4, 3.2), "Teak", bevel=0.1, rz=k * 7)
        p.box((cxx, cyy, 3.3), (3.6, 3.0, 0.2), "TeakDark", rz=k * 7)
    p.box((x + 9, y + 31, 4.6), (3.0, 2.6, 2.6), "Teak", bevel=0.1, rz=-12)
    for k in range(2):
        p.sphere((x + 5 + k * 3.2, y + 38, 1.5), 1.6, "Canvas", seg=10, sz=1.2)
    block("Galley", x + 3.5, y + 28, x + 18.5, y + 34, 5.0)
    return R.finish(coll, mat)


def build_suite(coll, mat):
    R = Room("Suite")
    x, y, w, h = ROOMS["Suite"]
    walls = interior(R, "Suite", floor="carpet", window_sides=(), beams=12.0, upper="Walnut")
    p = R.props
    fw = walls["fwd"]
    bc = y + 72.0  # the bed's centreline on the forward bulkhead
    rug(R, x + 56, bc, 30, 28, field="RugBlue", border="RugGold")
    # THE BED: a deco headboard in a quilted panel, a deep mattress, pillows, a turned-down cover
    fw.slab(p, bc - 10, bc + 10, 0, 12.5, 0.3, 1.4, "Mahogany", 0.2)
    fw.slab(p, bc - 8.6, bc + 8.6, 4.0, 11.5, 1.4, 1.9, "Velvet", 0.3)
    for k in range(4):
        fw.slab(p, bc - 8.6 + k * 4.3 + 2.0, bc - 8.6 + k * 4.3 + 2.3, 4.0, 11.5, 1.9, 2.0, "Gold")
    fw.slab(p, bc - 10.5, bc + 10.5, 12.5, 13.6, 0.3, 1.8, "Gold", 0.2)
    bx0 = x + w - IN - 1.4
    p.span(bx0 - 22, bc - 9, 0.6, bx0, bc + 9, 3.2, "MahoganyDark", 0.2)
    p.span(bx0 - 21.6, bc - 8.6, 3.2, bx0 - 0.2, bc + 8.6, 5.2, "Linen", 0.4)
    p.span(bx0 - 15.0, bc - 8.8, 4.6, bx0 - 0.2, bc + 8.8, 5.5, "Velvet", 0.3)  # the cover, turned down
    p.span(bx0 - 15.4, bc - 8.9, 5.2, bx0 - 14.6, bc + 8.9, 5.6, "Linen", 0.2)
    for sy in (-4.2, 4.2):
        p.box((bx0 - 2.4, bc + sy, 6.0), (2.6, 7.0, 1.6), "Linen", bevel=0.6)
    p.box((bx0 - 4.2, bc, 6.0), (1.8, 4.0, 1.4), "Velvet", bevel=0.5)
    p.span(bx0 - 22.6, bc - 9.4, 0, bx0 - 21.6, bc + 9.4, 4.6, "Mahogany", 0.2)  # footboard
    block("Suite", bx0 - 22.6, bc - 9.4, x + w, bc + 9.4, 5.6)
    # nightstands with lamps, a chaise at the foot, a dressing table with a triple mirror
    for sy in (-13.0, 13.0):
        p.span(bx0 - 4, bc + sy - 2.4, 0, bx0, bc + sy + 2.4, 4.2, "Mahogany", 0.15)
        p.span(bx0 - 3.7, bc + sy - 2.1, 2.0, bx0 - 3.6, bc + sy + 2.1, 3.8, "MahoganyLight")
        lamp_table(R, bx0 - 2.0, bc + sy) if False else None
        p.lathe((bx0 - 2.0, bc + sy, 4.2), [(0.7, 0), (0.7, 0.2), (0.25, 0.5), (0.2, 2.4), (0, 2.45)], "Brass", seg=10)
        R.glow.lathe((bx0 - 2.0, bc + sy, 6.2), [(1.1, 0), (0.6, 1.2), (0, 1.22)], "Lamp", seg=12)
        block("Suite", bx0 - 4, bc + sy - 2.4, bx0, bc + sy + 2.4, 4.2)
    cx_ = bx0 - 27.0
    p.span(cx_ - 2.2, bc - 7, 0.6, cx_ + 2.2, bc + 7, 2.8, "Velvet", 0.4)
    p.span(cx_ - 2.2, bc + 5.0, 2.8, cx_ + 2.2, bc + 7.0, 5.0, "Velvet", 0.5)
    for sy in (-6.2, 6.2):
        p.cyl((cx_, bc + sy, 0.3), 0.3, 0.6, "Gold", seg=8)
    block("Suite", cx_ - 2.2, bc - 7, cx_ + 2.2, bc + 7, 2.8)
    aw = walls["aft"]
    du = y + 65.0
    aw.slab(p, du - 6, du + 6, 0, 4.4, 0.3, 3.2, "Mahogany", 0.15)
    aw.slab(p, du - 6.2, du + 6.2, 4.4, 4.8, 0.3, 3.4, "Marble", 0.1)
    for k, (du2, wid, ang) in enumerate(((du - 4.6, 3.0, 25.0), (du, 5.6, 0.0), (du + 4.6, 3.0, -25.0))):
        M = aw.frame(du2, 10.0, 0.6)
        p.box((0, 0.4, 0), (wid, 0.4, 8.4), "Gold", M=M, rz=ang, bevel=0.2)
        R.glass.box((0, 0.65, 0), (wid - 0.8, 0.08, 7.6), "Glass", M=M, rz=ang)
    for k in range(5):  # scent bottles and a brush set
        M = aw.frame(du - 3 + k * 1.5, 4.8, 1.8)
        p.lathe(tuple(M @ Vector((0, 0, 0))), [(0.4, 0), (0.45, 0.6), (0.15, 0.9), (0.25, 1.2), (0, 1.25)], ("Glass", "Amber", "Wine")[k % 3], seg=8)
    p.box(tuple(aw.frame(du, 0, 6.5) @ Vector((0, 0, 1.5))), (3.0, 2.4, 0.5), "Velvet", bevel=0.2)  # the stool
    block("Suite", x, du - 6.2, x + 3.7, du + 6.2, 4.8)
    # wardrobes either side of the forward door (its middle at plan 30), clear of its architrave
    for u0, u1 in ((y + 1.0, 22.4), (37.6, y + 52.0)):
        fw.slab(p, u0, u1, 0, 19.0, 0.3, 4.0, "Mahogany", 0.15)
        mu = (u0 + u1) / 2
        fw.slab(p, u0 + 0.5, mu - 0.1, 1.0, 18.0, 4.0, 4.15, "MahoganyLight", 0.1)
        fw.slab(p, mu + 0.1, u1 - 0.5, 1.0, 18.0, 4.0, 4.15, "MahoganyLight", 0.1)
        fw.slab(p, mu - 0.6, mu - 0.2, 8.0, 11.0, 4.15, 4.6, "Brass")
        fw.slab(p, mu + 0.2, mu + 0.6, 8.0, 11.0, 4.15, 4.6, "Brass")
        fw.slab(p, u0, u1, 19.0, 20.0, 0.3, 4.3, "MahoganyDark", 0.15)
        block("Suite", x + w - 4.3, u0, x + w, u1, 20.0)
    sw_ = walls["stbd"]
    su = x + 22.0
    p.span(su - 6, y + h - 6.0, 3.4, su + 6, y + h - IN - 0.3, 3.8, "Mahogany", 0.1)
    for sx in (-5.3, 5.3):
        p.span(su + sx - 0.6, y + h - 5.6, 0, su + sx + 0.6, y + h - 0.9, 3.4, "MahoganyDark")
    chair(R, su, y + h - 8.4, 0, seat="Velvet")
    p.box((su - 2, y + h - 3.4, 3.95), (2.0, 2.8, 0.12), "Paper", rz=10)
    p.rod((su + 2.4, y + h - 3.0, 3.85), (su + 3.6, y + h - 4.0, 3.95), 0.08, "Black")  # a fountain pen
    block("Suite", su - 6, y + h - 6.2, su + 6, y + h, 3.8)
    # a sitting corner to port: two armchairs and a tea table by the windows
    armchair(R, x + 16.0, y + 12.0, 225, "VelvetGreen")
    armchair(R, x + 30.0, y + 12.0, 135, "VelvetGreen")
    table_round(R, x + 23.0, y + 14.0, r=1.8, h=3.2, top="Mahogany")
    p.lathe((x + 23.0, y + 14.0, 3.2), [(0.6, 0), (0.8, 0.8), (0.4, 1.3), (0.15, 1.6), (0, 1.6)], "Linen", seg=10)
    palm(R, x + 4.0, y + 4.0, 8.0)
    block("Suite", x + 1.5, y + 1.5, x + 6.5, y + 6.5, 3.4)
    # a sofa and two chairs round a low table in the middle, on their own rug, facing the bed
    gx, gy = x + 42.0, y + 34.0
    rug(R, gx, gy, 24, 20, field="Velvet", border="RugGold")
    sofa(R, gx - 7.0, gy, -90, 12, "VelvetGreen")
    armchair(R, gx + 5.0, gy - 7.0, 160, "Velvet")
    armchair(R, gx + 5.0, gy + 7.0, 20, "Velvet")
    p.span(gx - 3.0, gy - 3.6, 2.0, gx + 2.0, gy + 3.6, 2.5, "Mahogany", 0.1)
    p.span(gx - 2.6, gy - 3.2, 0.0, gx + 1.6, gy + 3.2, 2.0, "MahoganyDark")
    p.lathe((gx - 0.5, gy - 1.2, 2.5), [(0.6, 0), (0.8, 0.8), (0.45, 1.3), (0.2, 1.7), (0, 1.7)], "Silver", seg=12)
    for k in range(2):
        p.cyl((gx - 1.4 + k * 1.6, gy + 1.4, 2.6), 0.45, 0.25, "Linen", seg=10)
    p.box((gx + 0.6, gy - 0.4, 2.6), (1.6, 2.2, 0.1), "Paper", rz=-25)  # a telegram, opened
    block("Suite", gx - 3.0, gy - 3.6, gx + 2.0, gy + 3.6, 2.5)
    floor_lamp(R, gx - 9.5, gy - 8.5)
    floor_lamp(R, gx - 9.5, gy + 8.5)
    # the luggage: steamer trunks stacked by the aft door, one open with clothes spilling out
    trunk(R, x + 8.0, y + h - 12.0, 90, colour="Leather")
    trunk(R, x + 13.0, y + h - 12.0, 80, w=5.0, d=3.0, h=2.6, colour="LeatherRed")
    block("Suite", x + 4.0, y + h - 16.0, x + 16.0, y + h - 8.0, 3.4)
    tx3, ty3 = x + 8.0, y + h - 40.0
    trunk(R, tx3, ty3, 0, w=6.5, d=3.6, h=2.6, colour="Leather")
    p.box((tx3, ty3 + 2.0, 4.6), (6.5, 0.3, 3.6), "Leather", rx=-10)  # its lid, open
    for k, col in enumerate(("Linen", "Velvet", "Navy")):
        p.box((tx3 - 1.8 + k * 1.8, ty3 - 0.4, 2.7 + 0.1 * k), (1.8, 2.6, 0.35), col, rz=k * 9 - 9, bevel=0.1)
    p.box((tx3 + 2.4, ty3 - 2.6, 0.2), (2.4, 1.4, 0.3), "Linen", rz=30, bevel=0.1)  # one dropped on the floor
    block("Suite", tx3 - 3.4, ty3 - 2.0, tx3 + 3.4, ty3 + 2.2, 3.0)
    # a folding dressing screen in the forward port corner
    for k in range(3):
        ang = math.radians(30 if k % 2 else -30)
        cx4, cy4 = x + w - 14.0 + k * 3.2, y + 14.0
        M3 = Matrix.Translation((cx4, cy4, 0)) @ Matrix.Rotation(ang + math.radians(45), 4, "Z")
        p.box((0, 0, 6.0), (3.4, 0.3, 12.0), "Mahogany", M=M3, bevel=0.1)
        p.box((0, 0, 6.6), (2.8, 0.36, 9.6), "Painting2", M=M3)
        for zz in (2.0, 10.8):
            p.box((0, 0, zz), (2.8, 0.38, 0.2), "Gold", M=M3)
    block("Suite", x + w - 16.0, y + 11.0, x + w - 4.0, y + 17.0, 12.0)
    chandelier(R, x + 40, bc, r=3.4, tiers=2)
    chandelier(R, gx, gy, r=3.0, tiers=2)
    painting(R, fw, bc, 18.6, "moonrise", h=7.2, light=False)  # the big one over the bed
    painting(R, walls["aft"], y + 12, 14.0, "rembrandt", h=8.5)
    painting(R, walls["aft"], y + 104, 14.0, "steamship_moon", w=8.0)
    return R.finish(coll, mat)


def build_bridge(coll, mat):
    R = Room("Bridge")
    x, y, w, h = ROOMS["Bridge"]
    mid = y + h / 2
    s, p = R.shell, R.props
    walls = room_walls("Bridge")
    # floor: teak gratings over linoleum
    s.span(x + IN, y + IN, -0.3, x + w - IN, y + h - IN, 0.0, "TileDark")
    for k in range(int((w - 1) / 1.5)):
        s.span(x + IN + k * 1.5 + 0.1, mid - 14, 0.0, x + IN + k * 1.5 + 1.3, mid + 14, 0.12, "Teak")
    # the walls: panelled aft and sides; the forward bulkhead is a row of tall windows (the bow seen
    # through them)
    fwd_us = BRIDGE_FWD_U
    for key, wl in walls.items():
        cuts = openings_on("Bridge", "x" if wl.axis == "y" else "y", wl.line)
        holes = []
        if key == "fwd":
            for u in fwd_us:
                holes.append(window(R, wl, u, z0=5.0, z1=19.0, w=8.6, curtains=None))
        elif key in ("port", "stbd"):
            for u in BRIDGE_SIDE_U:
                holes.append(window(R, wl, u, z0=6.0, z1=18.0, w=9.0, curtains=None))
        panelled_wall(R, wl, cuts, holes, upper="Mahogany", frieze="Cream")
        for a, b in cuts:
            door(R, wl, (a + b) / 2)
    ceiling(R, x, y, x + w, y + h, 12.0, across=False)
    # THE HELM: a mahogany and brass ship's wheel on its pedestal, the binnacle before it
    hx, hy = x + w - 14.0, mid
    p.lathe((hx, hy, 0), [(2.4, 0), (2.4, 0.4), (1.6, 0.8), (1.3, 5.0), (1.6, 5.4), (0, 5.6)], "Mahogany", seg=16)
    p.torus((hx, hy, 0.6), 2.1, 0.18, "Brass", seg=18, ring=4)
    M = Matrix.Translation((hx + 1.4, hy, 7.6)) @ Matrix.Rotation(math.radians(90), 4, "Y")
    p.torus((0, 0, 0), 3.2, 0.3, "Mahogany", axis="Z", seg=32, ring=6, M=M)
    p.torus((0, 0, 0), 3.2, 0.1, "Brass", axis="Z", seg=32, ring=4, M=M @ Matrix.Translation((0, 0, 0.3)))
    p.cyl((0, 0, 0), 0.8, 1.2, "Brass", seg=14, M=M)
    for k in range(8):
        ang = 2 * math.pi * k / 8
        a = Vector((math.cos(ang) * 0.6, math.sin(ang) * 0.6, 0))
        b = Vector((math.cos(ang) * 4.9, math.sin(ang) * 4.9, 0))
        p.rod(tuple(M @ a), tuple(M @ (a.lerp(b, 0.66))), 0.18, "Mahogany", seg=6)
        p.lathe(tuple(M @ b), [(0.0, -1.7), (0.3, -1.4), (0.22, -0.6), (0.34, 0.0), (0, 0.15)], "Mahogany", seg=8,
                M=Matrix.Rotation(ang, 4, "Z").to_3x3().to_4x4() @ Matrix.Rotation(math.radians(-90), 4, "Y") if False else
                (M.to_3x3().to_4x4() @ Matrix.Rotation(ang, 4, "Z") @ Matrix.Rotation(math.radians(90), 4, "Y")))
    p.box((hx, hy, 5.8), (2.8, 2.0, 1.0), "Mahogany", bevel=0.2)
    block("Bridge", hx - 2.6, hy - 2.6, hx + 2.6, hy + 2.6, 5.6)
    bx_, by_ = hx + 6.5, hy
    p.lathe((bx_, by_, 0), [(1.8, 0), (1.8, 0.4), (1.2, 0.8), (1.1, 5.0), (1.6, 5.2), (1.6, 6.0), (0, 6.0)], "Teak", seg=16)
    p.sphere((bx_, by_, 6.4), 1.5, "Brass", seg=14, sz=0.8)
    R.glass.sphere((bx_, by_, 6.9), 1.0, "Glass", seg=12, sz=0.6)
    for sy in (-1.9, 1.9):
        p.sphere((bx_, by_ + sy, 5.8), 0.75, "LampRed" if sy < 0 else "LampGreen", seg=10)  # the quadrantal spheres
    block("Bridge", bx_ - 2.0, by_ - 2.6, bx_ + 2.0, by_ + 2.6, 6.8)
    # ENGINE TELEGRAPHS either side: a brass drum on a column, its face and lever
    for sy in (-9.0, 9.0):
        tx, ty = hx + 2.0, hy + sy
        p.lathe((tx, ty, 0), [(1.4, 0), (1.4, 0.3), (0.7, 0.8), (0.55, 5.2), (0, 5.2)], "Brass", seg=14)
        Mt = Matrix.Translation((tx, ty, 6.6)) @ Matrix.Rotation(math.radians(90), 4, "Y")
        p.cyl((0, 0, 0), 1.7, 1.4, "Brass", seg=20, M=Mt)
        p.cyl((0, 0, 0.75), 1.4, 0.1, "Cream", seg=20, M=Mt)
        for k in range(9):
            ang = math.radians(-80 + 160 * k / 8)
            p.box((math.cos(ang) * 1.1, math.sin(ang) * 1.1, 0.82), (0.5, 0.08, 0.05), "LampRed" if k in (0, 8) else "Black", M=Mt, rz=math.degrees(ang))
        p.rod((tx, ty, 6.6), (tx - 0.8, ty, 9.4), 0.15, "Brass")
        p.sphere((tx - 0.8, ty, 9.5), 0.35, "Brass", seg=8)
        block("Bridge", tx - 1.5, ty - 1.7, tx + 1.5, ty + 1.7, 8.0)
    # THE CHART TABLE on the aft bulkhead: a chart, dividers, a parallel rule, a lamp; drawers
    aw = walls["aft"]
    cu = y + 44.0
    aw.slab(p, cu - 9, cu + 9, 0, 4.6, 0.3, 5.0, "Mahogany", 0.15)
    aw.slab(p, cu - 9.2, cu + 9.2, 4.6, 5.0, 0.3, 5.2, "MahoganyLight", 0.1)
    for k in range(3):
        aw.slab(p, cu - 8.4, cu + 8.4, 0.6 + k * 1.3, 1.6 + k * 1.3, 5.0, 5.1, "MahoganyLight", 0.05)
    aw.slab(p, cu - 7.5, cu + 7.0, 5.0, 5.05, 0.8, 4.8, "Chart")
    M = aw.frame(cu, 5.06, 2.6)
    for k in range(6):
        p.box((-5.0 + k * 2.0, 0.6 * math.sin(k), 0), (2.0, 0.06, 0.01), "BookBlue", M=M, rz=20 * math.sin(k))
    p.box((1.6, -0.8, 0.05), (5.0, 0.7, 0.1), "Glass", M=M, rz=12)
    p.rod(tuple(M @ Vector((-2, 1.0, 0.1))), tuple(M @ Vector((-0.4, 0.2, 0.6))), 0.05, "Brass")
    p.rod(tuple(M @ Vector((-1.2, 1.6, 0.1))), tuple(M @ Vector((-0.4, 0.2, 0.6))), 0.05, "Brass")
    aw.slab(p, cu - 9, cu + 9, 9.0, 16.0, 0.3, 1.2, "Mahogany", 0.15)  # a chart rack over it
    for k in range(8):
        aw.slab(p, cu - 8 + k * 2, cu - 6.4 + k * 2, 9.4, 15.4, 1.2, 1.3, "Chart" if k % 2 else "Paper")
    block("Bridge", x, cu - 9.2, x + 5.5, cu + 9.2, 5.0)
    # THE WIRELESS on the aft bulkhead's other side: a set of dials and valves, headphones
    ru = y + 76.0
    aw.slab(p, ru - 6, ru + 6, 0, 4.2, 0.3, 3.6, "Mahogany", 0.15)
    aw.slab(p, ru - 6, ru + 6, 4.2, 12.0, 0.3, 2.6, "Black", 0.1)
    for k in range(4):
        M = aw.frame(ru - 4.2 + k * 2.8, 9.4, 2.6)
        p.cyl((0, 0.1, 0), 0.9, 0.2, "Cream", seg=16, axis="Y", M=M)
        p.box((0, 0.25, 0.2), (0.08, 0.05, 0.7), "Black", M=M, ry=30 * k)
        R.glow.sphere(tuple(M @ Vector((0, 0.2, -1.8))), 0.25, "Window", seg=6)
    p.torus(tuple(aw.frame(ru + 3.0, 4.4, 1.6) @ Vector((0, 0, 0.8))), 0.9, 0.12, "Black", axis="Y", seg=14, ring=4)
    block("Bridge", x, ru - 6, x + 3.9, ru + 6, 12.0)
    # the captain's high chair, a ship's bell and a barometer, a speaking tube
    cx_, cy_ = hx - 6.0, hy - 16.0
    p.lathe((cx_, cy_, 0), [(1.4, 0), (1.4, 0.3), (0.3, 0.8), (0.25, 5.0), (0, 5.0)], "Brass", seg=10)
    p.cyl((cx_, cy_, 5.3), 1.5, 0.6, "Leather", seg=14)
    p.box((cx_ - 1.4, cy_, 7.2), (0.6, 2.6, 3.4), "Leather", bevel=0.3)
    block("Bridge", cx_ - 1.5, cy_ - 1.5, cx_ + 1.5, cy_ + 1.5, 5.6)
    pw = walls["port"]
    M = pw.frame(x + 40.0, 14.0, 0.8)
    p.lathe(tuple(M @ Vector((0, 1.0, -1.6))), [(0, 0), (1.3, 0.1), (1.1, 1.4), (0.7, 2.6), (0.3, 2.8), (0, 2.8)], "Brass", seg=16)
    p.box((0, 0.5, 1.6), (0.3, 1.2, 0.3), "Brass", M=M)
    sw_ = walls["stbd"]
    M = sw_.frame(x + 40.0, 14.0, 0.4)
    p.cyl((0, 0.3, 0), 2.2, 0.5, "Mahogany", seg=20, axis="Y", M=M)
    p.cyl((0, 0.6, 0), 1.8, 0.1, "Cream", seg=20, axis="Y", M=M)
    p.box((0, 0.7, 0.4), (0.08, 0.05, 1.4), "Black", M=M, ry=-35)
    for sy in (-6.0, 6.0):  # speaking tubes up from the engine room
        p.rod((x + w - 4.0, hy + sy, 0.0), (x + w - 4.0, hy + sy, 7.0), 0.4, "Brass")
        p.lathe((x + w - 4.0, hy + sy, 7.0), [(0.4, 0), (0.9, 0.9), (0.9, 1.1), (0, 1.1)], "Brass", seg=12)
    # brass rail under the forward windows, a pair of binoculars on the sill
    fw = walls["fwd"]
    for u0, u1 in ((y + 1, 93.0), (107.0, y + h - 1)):  # (not across the bow door)
        fw.slab(p, u0, u1, 3.2, 3.5, 1.4, 1.8, "Brass")
    M = fw.frame(y + 46.0, 4.1, 0.9)
    for sx in (-0.45, 0.45):
        p.cyl((sx, 0, 0.35), 0.35, 1.6, "Black", seg=10, axis="X" if False else "Y", M=M)
    lamp = Matrix.Translation((hx, hy, H - 3.0))
    p.cyl((hx, hy, H - 2.0), 0.15, 2.0, "Brass", seg=6)
    R.glow.lathe((hx, hy, H - 4.2), [(0.0, 0), (1.4, 0.2), (0.6, 1.4), (0, 1.5)], "LampRed", seg=12)  # night lamp
    return R.finish(coll, mat)


def build_bow(coll, mat):
    R = Room("Bow")
    s, p = R.shell, R.props
    mid = BEAM / 2
    # the bridge's front, seen from the bow: white, a row of windows (its own), a nameboard
    W = Wall("y", 452.0, +1, 16.0, 114.0)
    W.face = 452.0 + IN
    holes = []
    for u in BRIDGE_FWD_U:
        holes.append((u - 5.2, u + 5.2, 4.1, 19.9))
    for u0, u1 in pieces(16.0, 114.0, [(a, b) for a, b, z0, z1 in holes] + [(94.0, 106.0)]):
        W.slab(s, u0, u1, 0, H + 0.6, 0.0, 0.5, "White")
    for a, b, z0, z1 in holes:
        W.slab(s, a, b, 0, z0, 0.0, 0.5, "White")
        W.slab(s, a, b, z1, H + 0.6, 0.0, 0.5, "White")
        W.slab(s, a - 0.5, b + 0.5, z0 - 0.8, z0, 0.0, 1.2, "Teak", 0.1)
        W.slab(s, a - 0.5, a + 0.3, z0, z1, 0.0, 0.8, "Teak", 0.1)
        W.slab(s, b - 0.3, b + 0.5, z0, z1, 0.0, 0.8, "Teak", 0.1)
        W.slab(s, a - 0.5, b + 0.5, z1, z1 + 0.8, 0.0, 0.8, "Teak", 0.1)
    W.slab(s, 94.0, 106.0, 21.0, H + 0.6, 0.0, 0.5, "White")
    door(R, W, 100.0, colour="Teak")
    # a sun visor over the windows and the nameboard on it
    W.slab(s, 17.0, 113.0, 20.4, 21.0, 0.0, 3.4, "White", 0.1)
    W.slab(s, 40.0, 90.0, 21.6, 24.4, 0.4, 0.8, "Navy", 0.15)
    W.slab(s, 39.4, 90.6, 21.3, 24.7, 0.3, 0.6, "Gold", 0.1)
    lettering(p, "NOCTURNE", W.frame(65.0, 23.0, 0.8), 2.2, "Gold")
    for u0, u1 in pieces(16.5, 113.5, [(94.0, 106.0)]):
        W.slab(s, u0, u1, 0, 1.0, 0.5, 0.8, "Teak", 0.1)
    # THE ANCHOR GEAR: a windlass on the centreline, the cables running forward to the hawse pipes,
    # the anchors' crowns showing at the hawses; bitts and fairleads; coiled warps
    wx, wy = 492.0, mid
    p.span(wx - 4, wy - 7, 0, wx + 4, wy + 7, 1.2, "SteelDark", 0.1)
    p.span(wx - 3, wy - 5, 1.2, wx + 3, wy + 5, 4.0, "Black", 0.2)
    for sy in (-6.0, 6.0):
        p.cyl((wx, wy + sy, 3.4), 2.4, 1.6, "Black", seg=16, axis="Y")
        p.cyl((wx, wy + sy * 1.25, 3.4), 1.2, 1.6, "SteelDark", seg=12, axis="Y")
    p.cyl((wx, wy, 3.4), 0.6, 16.0, "Steel", seg=10, axis="Y")
    block("Bow", wx - 4, wy - 8.5, wx + 4, wy + 8.5, 5.8)
    for sgn in (-1, 1):
        hx_, hy_ = 520.0, mid + sgn * (half_beam(520.0) - 3.0)
        p.cyl((hx_, hy_, 0.3), 1.6, 0.6, "SteelDark", seg=14)
        a = Vector((wx + 1.0, wy + sgn * 6.0, 1.4))
        b = Vector((hx_, hy_, 0.4))
        n = int((b - a).length / 0.9)
        for k in range(n):
            q = a.lerp(b, (k + 0.5) / n)
            M = Matrix.Translation(q) @ (b - a).normalized().to_track_quat("X", "Z").to_matrix().to_4x4()
            if k % 2:
                M = M @ Matrix.Rotation(math.radians(90), 4, "X")
            p.torus((0, 0, 0), 0.42, 0.13, "SteelDark", axis="Z", seg=8, ring=4, M=M @ Matrix.Diagonal((1.5, 1.0, 1.0, 1)))
    for (bx_, by_) in ((470.0, 24.0), (470.0, 106.0), (510.0, mid - 22), (510.0, mid + 22)):
        p.span(bx_ - 2.2, by_ - 0.9, 0, bx_ + 2.2, by_ + 0.9, 0.5, "Black")
        for sx in (-1.3, 1.3):
            p.cyl((bx_ + sx, by_, 1.6), 0.75, 2.6, "Black", seg=12)
            p.cyl((bx_ + sx, by_, 3.0), 0.95, 0.3, "Black", seg=12)
        block("Bow", bx_ - 2.2, by_ - 1.0, bx_ + 2.2, by_ + 1.0, 3.1)
        # a warp coiled flat beside it
        for k in range(5):
            p.torus((bx_ - 4.0, by_, 0.25 + k * 0.0), 0.8 + k * 0.38, 0.17, "Rope", seg=18, ring=4)
    # two ventilator cowls and a forward hatch with a skylight
    for sy in (-14.0, 14.0):
        vx, vy = 466.0, mid + sy
        p.cyl((vx, vy, 3.0), 1.0, 6.0, "White", seg=12)
        M = Matrix.Translation((vx, vy, 6.6)) @ Matrix.Rotation(math.radians(180), 4, "Z")
        p.torus((0, 0, 0), 1.1, 0.85, "White", axis="Z", seg=12, ring=8, M=M @ Matrix.Rotation(math.radians(70), 4, "Y"))
        p.cyl((1.0, 0, 0.8), 1.8, 0.6, "Black", seg=14, axis="X", M=M)
        block("Bow", vx - 1.2, vy - 1.2, vx + 1.2, vy + 1.2, 8.0)
    hx0 = 472.0
    p.span(hx0, mid - 6, 0, hx0 + 10, mid + 6, 2.4, "Teak", 0.15)
    p.span(hx0 + 0.6, mid - 5.4, 2.4, hx0 + 9.4, mid + 5.4, 3.6, "Teak", 0.2)
    R.glass.span(hx0 + 1.2, mid - 4.8, 3.6, hx0 + 8.8, mid + 4.8, 3.7, "Glass")
    for k in range(1, 5):
        p.span(hx0 + 1.2, mid - 4.8 + k * 1.92 - 0.12, 3.7, hx0 + 8.8, mid - 4.8 + k * 1.92 + 0.12, 3.85, "Brass")
    block("Bow", hx0, mid - 6, hx0 + 10, mid + 6, 3.8)
    # a deck box for the lifejackets, a life ring each side, the jackstaff at the stem
    p.span(456.0, 28.0, 0, 464.0, 36.0, 3.2, "Teak", 0.2)
    p.span(455.6, 27.6, 3.2, 464.4, 36.4, 3.6, "TeakDark", 0.1)
    block("Bow", 455.6, 27.6, 464.4, 36.4, 3.6)
    for (x, sgn) in ((480.0, -1), (480.0, 1)):
        y = mid + sgn * (half_beam(x) - 1.6)
        M = Matrix.Translation((x, y, 2.8)) @ Matrix.Rotation(math.radians(90), 4, "X") @ Matrix.Rotation(math.radians(-8 * sgn), 4, "Y")
        p.torus((0, 0, 0), 1.6, 0.55, "LifeRing", axis="Z", seg=20, ring=8, M=M)
    jx = 534.5
    p.cyl((jx, mid, 2.4), 0.6, 1.0, "Brass", seg=10)
    p.rod((jx, mid, 2.4), (jx + 0.8, mid, 14.0), 0.22, "Teak", seg=8, r2=0.14)
    p.sphere((jx + 0.82, mid, 14.2), 0.4, "Gold", seg=8)
    for k in range(5):
        t0, t1 = k / 5, (k + 1) / 5
        a = jx + 0.7 + t0 * 5.0
        b = jx + 0.7 + t1 * 5.0
        w0, w1 = math.sin(t0 * 4) * 0.4, math.sin(t1 * 4) * 0.4
        p.quad((a, mid + w0, 13.6), (b, mid + w1, 13.6 - t1 * 0.3), (b, mid + w1, 10.2 - t1 * 0.4), (a, mid + w0, 10.2), "Navy", both=True)
    # the forestay's fitting at the stem and a riding light
    p.cyl((536.0, mid, 9.0), 0.5, 1.0, "Brass", seg=8)
    R.glow.sphere((jx + 0.2, mid, 15.4), 0.5, "Lamp", seg=8)
    # deck lights low on the bulwarks
    for x in (466.0, 490.0, 514.0):
        hb = half_beam(x) - 1.5
        for sgn in (-1, 1):
            R.glow.box((x, mid + sgn * hb, 1.4), (1.4, 0.3, 0.6), "Lamp", rz=0)
    return R.finish(coll, mat)


def picture(coll):
    """The map vote's photo: the ship at night from off her starboard bow, every window lit, the
    moon on the water. Maps/Yacht.png (the user uploads it)."""
    S = bpy.context.scene
    for ob in [o for o in bpy.data.objects if o.name.startswith("PreviewFill")]:
        bpy.data.objects.remove(ob, do_unlink=True)
    # the lamps glow
    glowmats = {}
    for ob in coll.objects:
        if "_Glow" not in ob.name:
            continue
        col = next((c for c in ("LampRed", "LampGreen", "Window", "Lamp") if ob.name.endswith(c)), "Lamp")
        if col not in glowmats:
            m = bpy.data.materials.new("Glow" + col)
            m.use_nodes = True
            nt = m.node_tree
            bs = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
            h = PAL[col]
            rgb = tuple(int(h[i:i + 2], 16) / 255 for i in (1, 3, 5))
            rgb = tuple(c ** 2.2 for c in rgb)
            bs.inputs["Base Color"].default_value = rgb + (1,)
            bs.inputs["Emission Color"].default_value = rgb + (1,)
            bs.inputs["Emission Strength"].default_value = 6.0 if col == "Window" else 9.0
            glowmats[col] = m
        ob.data.materials[0] = glowmats[col]
    # the rooms' windows: lit from inside (warm, softer than the lamps)
    gm = bpy.data.materials.new("LitGlass")
    gm.use_nodes = True
    gb = next(n for n in gm.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    gb.inputs["Base Color"].default_value = (0.9, 0.55, 0.22, 1)
    gb.inputs["Emission Color"].default_value = (1.0, 0.62, 0.28, 1)
    gb.inputs["Emission Strength"].default_value = 3.0
    for ob in coll.objects:
        if ob.name.endswith("_Glass") and not ob.name.startswith(("SunDeck", "Bow")):
            ob.data.materials[0] = gm
    # the night: a deep blue sky, a cool moon, a warm spill from the windows
    world = S.world
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value = (0.012, 0.02, 0.045, 1)
    bg.inputs[1].default_value = 1.0
    moon = bpy.data.objects["Moon"]
    moon.data.energy = 2.0
    moon.data.color = (0.62, 0.72, 1.0)
    # the moon hangs behind her, off the bow: its light (and its path on the water) from the disc
    to_moon = Vector((-0.86, 0.40, 0.19)).normalized()
    moon.rotation_euler = (-to_moon).to_track_quat("-Z", "Y").to_euler()
    fill = bpy.data.lights.new("PictureFill", "SUN")
    fill.energy = 0.5
    fill.specular_factor = 0.0  # light the hull, put no second glint on the water
    fill.color = (0.55, 0.65, 1.0)
    fob = bpy.data.objects.new("PictureFill", fill)
    fob.rotation_euler = Vector((0.85, -0.45, -0.3)).normalized().to_track_quat("-Z", "Y").to_euler()
    S.collection.objects.link(fob)
    sea = bpy.data.objects["PreviewSea"]
    sm = sea.data.materials[0]
    bs = next(n for n in sm.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    bs.inputs["Base Color"].default_value = (0.004, 0.012, 0.02, 1)
    bs.inputs["Roughness"].default_value = 0.12
    # small waves: the moon's light breaks into a path of glints instead of one blob
    nt = sm.node_tree
    tc = nt.nodes.new("ShaderNodeTexCoord")
    mp = nt.nodes.new("ShaderNodeMapping")
    mp.inputs["Scale"].default_value = (1.0, 3.5, 1.0)
    nz = nt.nodes.new("ShaderNodeTexNoise")
    nz.inputs["Scale"].default_value = 260.0
    nz.inputs["Detail"].default_value = 6.0
    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.55
    bump.inputs["Distance"].default_value = 0.4
    nt.links.new(tc.outputs["Generated"], mp.inputs["Vector"])
    nt.links.new(mp.outputs["Vector"], nz.inputs["Vector"])
    nt.links.new(nz.outputs["Fac"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], bs.inputs["Normal"])
    # a moon in the sky
    mm = bpy.data.materials.new("MoonDisc")
    mm.use_nodes = True
    mb = next(n for n in mm.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    mb.inputs["Emission Color"].default_value = (1.0, 0.95, 0.85, 1)
    mb.inputs["Emission Strength"].default_value = 4.0
    cam_b = Vector((690, -400, 14))  # the picture's camera (Blender coords): the disc sits over its own path
    bpy.ops.mesh.primitive_uv_sphere_add(radius=36, location=tuple(cam_b + to_moon * 2600))
    disc = bpy.context.active_object
    disc.data.materials.append(mm)
    # bloom on the lights (the compositor's glare)
    S.use_nodes = True
    try:
        tree = S.node_tree
        for n in list(tree.nodes):
            tree.nodes.remove(n)
        rl = tree.nodes.new("CompositorNodeRLayers")
        gl = tree.nodes.new("CompositorNodeGlare")
        gl.glare_type = "BLOOM"
        try:
            gl.threshold = 1.0
            gl.size = 7
        except Exception:
            pass
        out = tree.nodes.new("CompositorNodeComposite")
        tree.links.new(rl.outputs["Image"], gl.inputs["Image"])
        tree.links.new(gl.outputs["Image"], out.inputs["Image"])
    except Exception as e:
        print("no compositor bloom:", e)
    S.render.resolution_x, S.render.resolution_y = 1280, 720
    camera((690, 400, 14), (270, 65, 36), 26)
    render(os.path.join(EXPORT, "..", "Maps", "Yacht.png"))
    camera((150, 260, 40), (260, 50, 10), 26)
    render(os.path.join(PREVIEWS, "Picture_alt.png"))


def profile():
    """Daylight side views, to hold against the reference photographs (Nahlin, Talitha, Shemara)."""
    S = bpy.context.scene
    bg = next(n for n in S.world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value = (0.42, 0.52, 0.72, 1)
    moon = bpy.data.objects["Moon"]
    moon.data.energy = 4.5
    moon.data.color = (1.0, 0.97, 0.92)
    moon.rotation_euler = (-Vector((0.35, -0.75, 0.55)).normalized()).to_track_quat("-Z", "Y").to_euler()
    camera((280, 820, 16), (285, 65, 34), 32)
    render(os.path.join(PREVIEWS, "Profile_0.png"))
    camera((780, 430, 40), (280, 65, 24), 30)
    render(os.path.join(PREVIEWS, "Profile_1.png"))


MAP_DIR = os.path.join(EXPORT, "map")
MAP_PAD = 1.06  # config/Maps pads the rooms' span by this; the map picture covers exactly that frame
MAP_PPU = 2048 / ((max(x + w for x, y, w, h in ROOMS.values()) - min(x for x, y, w, h in ROOMS.values())) * MAP_PAD)
MAP_CUT = {"SunDeck": 9.0, "Bow": 9.0}  # open decks cut low (festoons, rigging); rooms cut at 14


def minimap():
    """The minimap's picture, room by room (the user, 2026-12-21: "take each room individually
    from up and then put them"): each room seen straight down through an orthographic camera whose
    near clip cuts everything above head height (ceilings, chandeliers, the decks and masts over it),
    flat-lit in its own colours like the museum's map, plus one whole-ship shot for the hull and side
    decks round them. Writes map/<Room>.png and map/_Base.png; tools/blender/yacht_map.py puts them
    together on config/Maps' frame."""
    S = bpy.context.scene
    for ob in list(bpy.data.objects):
        if ob.name.startswith("Preview") or ob.name == "Moon":
            ob.hide_render = True
    S.render.engine = "BLENDER_WORKBENCH"
    sh = S.display.shading
    sh.light = "FLAT"
    sh.color_type = "TEXTURE"
    sh.show_shadows = False
    sh.show_cavity = False
    sh.show_object_outline = False
    S.render.film_transparent = True
    try:
        S.view_settings.view_transform = "Standard"
    except TypeError:
        pass
    S.render.resolution_percentage = 100
    S.render.image_settings.file_format = "PNG"
    S.render.image_settings.color_mode = "RGBA"
    cam = bpy.data.objects.get("MapCam") or bpy.data.objects.new("MapCam", bpy.data.cameras.new("MapCam"))
    if cam.name not in S.collection.objects:
        S.collection.objects.link(cam)
    cam.data.type = "ORTHO"
    cam.rotation_euler = (0, 0, 0)  # straight down; plan -y (port, the game's north) at the top
    S.camera = cam
    os.makedirs(MAP_DIR, exist_ok=True)
    xs0 = min(x for x, y, w, h in ROOMS.values())
    xs1 = max(x + w for x, y, w, h in ROOMS.values())
    ys0 = min(y for x, y, w, h in ROOMS.values())
    ys1 = max(y + h for x, y, w, h in ROOMS.values())
    shots = {"_Base": ((xs0 + xs1) / 2, (ys0 + ys1) / 2, (xs1 - xs0) * MAP_PAD, (ys1 - ys0) * MAP_PAD, 9.0)}
    for name, (x, y, w, h) in ROOMS.items():
        shots[name] = (x + w / 2, y + h / 2, w + 4.0, h + 4.0, MAP_CUT.get(name, 14.0))
    meta = {}
    for name, (cx, cy, sx, sy, cut) in shots.items():
        rx, ry = int(math.ceil(sx * MAP_PPU)), int(math.ceil(sy * MAP_PPU))
        S.render.resolution_x, S.render.resolution_y = rx, ry
        cam.data.ortho_scale = max(rx, ry) / MAP_PPU
        top = 300.0
        cam.location = (cx, -cy, top)
        cam.data.clip_start = top - cut
        cam.data.clip_end = top + 80.0
        S.render.filepath = os.path.join(MAP_DIR, name + ".png")
        bpy.ops.render.render(write_still=True)
        meta[name] = {"cx": cx, "cy": cy, "res": [rx, ry], "ppu": MAP_PPU}
        print("MAP", name, rx, ry, "cut", cut)
    meta["_frame"] = {"x0": (xs0 + xs1) / 2 - (xs1 - xs0) * MAP_PAD / 2, "y0": (ys0 + ys1) / 2 - (ys1 - ys0) * MAP_PAD / 2,
                      "w": (xs1 - xs0) * MAP_PAD, "h": (ys1 - ys0) * MAP_PAD, "rooms": ROOMS}
    with open(os.path.join(MAP_DIR, "map.json"), "w") as f:
        json.dump(meta, f, indent=1)


BUILDERS = {
    "SunDeck": build_sundeck, "Saloon": build_saloon, "Dining": build_dining, "Bar": build_bar,
    "Library": build_library, "Galley": build_galley, "Suite": build_suite, "Bridge": build_bridge,
    "Bow": build_bow,
}


# ------------------------------------------------------------------ previews, export
def anchors(coll, mat):
    out = []
    for name, loc in (("Yacht_Anchor", (0, 0, 0)), ("Yacht_AnchorBow", (100, 0, 0))):
        m = Mesh(name)
        m.box(loc, (0.2, 0.2, 0.2), "Black")
        out.append(m.finish(coll, mat))
    return out


def preview_setup():
    S = bpy.context.scene
    try:
        S.render.engine = "BLENDER_EEVEE_NEXT"
    except TypeError:
        S.render.engine = "BLENDER_EEVEE"
    try:
        S.view_settings.view_transform = "Standard"
    except TypeError:
        pass
    S.render.resolution_x, S.render.resolution_y = 1280, 720
    world = bpy.data.worlds.get("YachtNight") or bpy.data.worlds.new("YachtNight")
    S.world = world
    world.use_nodes = True
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value = (0.05, 0.07, 0.12, 1)
    bg.inputs[1].default_value = 1.0
    # moonlight + an even fill, like the game's ambient-lit look
    for nm in ("Moon", "Fill"):
        if nm in bpy.data.objects:
            bpy.data.objects.remove(bpy.data.objects[nm], do_unlink=True)
    L = bpy.data.lights.new("Moon", "SUN")
    L.energy = 2.2
    L.color = (0.75, 0.82, 1.0)
    ob = bpy.data.objects.new("Moon", L)
    ob.rotation_euler = (math.radians(50), 0, math.radians(140))
    S.collection.objects.link(ob)
    # the sea, for previews only
    if "PreviewSea" not in bpy.data.objects:
        me = bpy.data.meshes.new("PreviewSea")
        bm = bmesh.new()
        bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=1500)
        bm.to_mesh(me)
        sea = bpy.data.objects.new("PreviewSea", me)
        sea.location = (270, -65, -FREEBOARD)
        mat = bpy.data.materials.new("PreviewSeaMat")
        mat.use_nodes = True
        bs = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        bs.inputs["Base Color"].default_value = (0.02, 0.07, 0.1, 1)
        bs.inputs["Roughness"].default_value = 0.15
        me.materials.append(mat)
        S.collection.objects.link(sea)


def interior_light(name):
    """An even warm fill inside a room for its preview (the game lights rooms with ambient)."""
    for ob in [o for o in bpy.data.objects if o.name.startswith("PreviewFill")]:
        bpy.data.objects.remove(ob, do_unlink=True)
    if name not in ROOMS:
        return
    x, y, w, h = ROOMS[name]
    L = bpy.data.lights.new("PreviewFill", "AREA")
    L.energy = w * h * 9.0
    L.size = max(w, h)
    L.color = (1.0, 0.86, 0.7)
    ob = bpy.data.objects.new("PreviewFill", L)
    ob.location = (x + w / 2, -(y + h / 2), H - 3.0)
    bpy.context.scene.collection.objects.link(ob)
    L2 = bpy.data.lights.new("PreviewFillUp", "AREA")
    L2.energy = w * h * 3.0
    L2.size = max(w, h)
    L2.color = (1.0, 0.86, 0.7)
    ob2 = bpy.data.objects.new("PreviewFillUp", L2)
    ob2.location = (x + w / 2, -(y + h / 2), 3.0)
    ob2.rotation_euler = (math.pi, 0, 0)
    bpy.context.scene.collection.objects.link(ob2)


def camera(loc, target, lens=18):
    S = bpy.context.scene
    cam = bpy.data.objects.get("PreviewCam")
    if cam is None:
        cam = bpy.data.objects.new("PreviewCam", bpy.data.cameras.new("PreviewCam"))
        S.collection.objects.link(cam)
    cam.data.lens = lens
    cam.data.clip_end = 5000
    lx, ly, lz = loc
    tx, ty, tz = target
    cam.location = (lx, -ly, lz)
    d = Vector((tx, -ty, tz)) - Vector((lx, -ly, lz))
    cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    S.camera = cam


def render(path):
    S = bpy.context.scene
    S.render.filepath = path
    bpy.ops.render.render(write_still=True)


# (plan camera spots: eye height 7 above the deck)
SHOTS = {
    "Overview": [((-120, -160, 120), (280, 65, -10), 24), ((640, 250, 70), (300, 65, 0), 24)],
    "SunDeck": [((14, 30, 8), (80, 80, 6), 16), ((80, 110, 9), (10, 40, 4), 16), ((70, 20, 9), (10, 100, 4), 16)],
    "Saloon": [((94, 14, 8), (170, 90, 7), 16), ((174, 110, 9), (100, 30, 7), 16), ((134, 96, 8), (134, 0, 9), 16),
               ((150, 65, 9), (180, 65, 13), 20)],
    "Dining": [((184, 10, 9), (250, 60, 6), 16), ((216, 52, 8), (216, 0, 9), 16), ((222, 22, 9), (196, 65, 14), 20)],
    "Bar": [((184, 120, 9), (250, 80, 7), 16)],
    "Library": [((314, 52, 9), (262, 14, 7), 16)],
    "Galley": [((256, 70, 9), (320, 120, 6), 16)],
    "Suite": [((330, 12, 9), (400, 90, 6), 16), ((398, 112, 10), (330, 40, 6), 16), ((356, 78, 9), (404, 78, 15), 20),
              ((364, 40, 8), (364, 130, 9), 16)],
    "Bridge": [((408, 90, 9), (452, 40, 8), 16)],
    "Doors": [((112, 80, 7), (88, 62, 9), 18), ((150, 40, 8), (190, 34, 9), 18), ((380, 34, 8), (420, 28, 9), 18),
              ((60, 80, 7), (95, 62, 9), 18), ((430, 92, 7), (460, 101, 9), 18), ((103, -32, 9), (103, -45, 9), 16),
              ((103, -60, 9), (103, -45, 9), 16), ((288, 40, 8), (288, 75, 9), 18), ((236, 108, 8), (260, 113, 9), 18)],
    "Bow": [((520, 65, 9), (452, 65, 12), 18), ((458, 30, 9), (530, 65, 4), 18)],
}


def main(which):
    S = bpy.context.scene
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob, do_unlink=True)
    coll = bpy.data.collections.get("Yacht") or bpy.data.collections.new("Yacht")
    if coll.name not in S.collection.children:
        S.collection.children.link(coll)
    mat = palette_material()
    BLOCKS.clear()
    PAINTINGS.clear()
    plan_windows()
    objs = []
    objs += anchors(coll, mat)
    objs += build_hull(coll, mat)
    objs += build_exterior(coll, mat)
    for name, fn in BUILDERS.items():
        objs += fn(coll, mat)
    objs += door_leaves(coll, mat)
    objs.append(build_paintings(coll))
    tris = {o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in objs}
    print("BUILT objects", len(objs), "tris", sum(tris.values()))
    for k, v in sorted(tris.items(), key=lambda kv: -kv[1])[:12]:
        print("   ", k, v)
    big = [k for k, v in tris.items() if v > 19000]
    if big:
        print("TOO BIG for one MeshPart:", big)
    with open(os.path.join(EXPORT, "yacht_blocks.json"), "w") as f:
        json.dump(BLOCKS, f)
    lines = ["--!strict", "-- config/YachtBlocks  (Skullduggery)  GENERATED by tools/blender/yacht.py: do not edit",
             "-- The yacht's furniture collision: per room, { x, y, w, h, z0, z1 } in plan studs (z above the deck).",
             "-- services/Yacht makes each an invisible solid box, so the model itself never collides.",
             "", "return {"]
    for room in sorted(BLOCKS):
        lines.append("\t%s = {" % room)
        for b in BLOCKS[room]:
            lines.append("\t\t{ %s }," % ", ".join(("%g" % v) for v in b))
        lines.append("\t},")
    lines.append("}")
    with open(os.path.join(EXPORT, "YachtBlocks.luau"), "w", newline="\n") as f:
        f.write("\n".join(lines) + "\n")
    preview_setup()
    os.makedirs(PREVIEWS, exist_ok=True)
    if which in ("all", "previews") or which in SHOTS:
        names = list(SHOTS) if which in ("all", "previews") else [which]
        for name in names:
            interior_light(name)
            for k, (loc, tgt, lens) in enumerate(SHOTS[name]):
                camera(loc, tgt, lens)
                render(os.path.join(PREVIEWS, "%s_%d.png" % (name, k)))
    if which == "picture":
        picture(coll)
    if which == "profile":
        profile()
    if which == "minimap":
        minimap()
    if which in ("all", "export"):
        for ob in list(bpy.data.objects):
            if ob.name.startswith("Preview") or ob.name in ("Moon",):
                bpy.data.objects.remove(ob, do_unlink=True)
        meshes = [o for o in coll.objects if o.type == "MESH"]
        bpy.ops.object.select_all(action="DESELECT")
        for o in meshes:
            o.select_set(True)
        bpy.context.view_layer.objects.active = meshes[0]
        path = os.path.join(EXPORT, "Yacht.fbx")
        bpy.ops.export_scene.fbx(filepath=path, use_selection=True, object_types={"MESH"},
                                 apply_unit_scale=True, global_scale=0.01, axis_forward="-Z", axis_up="Y",
                                 mesh_smooth_type="FACE", bake_space_transform=True, path_mode="COPY",
                                 embed_textures=True)
        print("EXPORTED", path)


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["all"]
    main(argv[0] if argv else "all")
