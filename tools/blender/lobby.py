"""Skullduggery: the LOBBY, a walled stone courtyard at night (1 Blender unit = 1 stud, Z up, +Y north).

The user (2026-11-25): "something simple like courtyard and maybe a gate in front of it. Nothing
crazy because it's not the main thing. But it still looks nice and detailed ... at night ... but
maybe illuminated somehow", plus a shop (doubloons with a skeleton on them), leaderboards later
(their wall is kept clear), and in the middle an old lantern tree whose branches can take swings,
with room round it for a conga line.

Layout (origin = the courtyard's centre at floor level):
- Courtyard inside the walls: x -50..50, y -40..40. Walls 16 high (the game adds taller invisible
  collision; a jump lifts the head about 21.5).
- South wall: the iron GATE, x -9..9, between two stone gate pillars with lanterns on top. Past it
  a short lane fades into the dark.
- Middle: a round stone bed at TREE (0, 4) (curb r 5) for a tree the user takes from the Toolbox
  (the modelled lantern tree was removed 2026-11-25), then a clear cobbled ring out to r 16 for
  congas. Strings of lights run from over the bed to the walls, each strand its own pieces.
- East wall: the doubloon STALL. West wall: kept clear for leaderboards (LEADERBOARD_WALL).
- North wall: a small lodge front with warm lit windows.

Everything is colour from the shared museum palette (museum_palette.png): no new colours.
Collision is NOT in the meshes: config/LobbyLayout lists simple invisible boxes.

Run headless:  blender -b -P tools/blender/lobby.py -- build|render|export|coin
"""
import math
import os
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

HERE = r"C:\Users\rowan\Desktop\Github\monster-delivery\tools\blender"
_g = globals()
exec(open(os.path.join(HERE, "museum_rooms.py"), encoding="utf-8").read(), _g)

EXPORT = r"C:\Users\rowan\Desktop\Roblox Assets\Skullduggery\Lobby"
BLEND = os.path.join(REPO, "art", "skullduggery", "lobby.blend")
NAME = "Lobby"

W, D = 50.0, 40.0  # inner half sizes
WALL_T = 2.0
WALL_H = 16.0
TREE = Vector((0.0, 4.0, 0.0))
CURB_R = 5.0
RING_R = 16.0
GATE_W = 9.0  # half the gate opening
STALL = {"x0": 41.0, "y0": -2.5, "y1": 14.5}
LEADERBOARD_WALL = {"x": -W, "y0": -16.0, "y1": 16.0, "z0": 3.0, "z1": 14.0}
LIGHTS = []  # printed as LobbyLayout.Model.lights
TRI_CAP = 19000  # a MeshPart's triangles (Roblox's import limit is 20k)


# ------------------------------------------------------------------ meshes that split themselves
class Roll(Mesh):
    """A Mesh that starts a new object (Name_2, Name_3..) before it passes TRI_CAP triangles."""
    ALL = []

    def __init__(self, name):
        super().__init__(name)
        self.base = name
        self.part = 1
        self.tris = 0
        self.done = []
        Roll.ALL.append(self)

    def _commit(self, t, colour, M):
        n = sum(len(f.verts) - 2 for f in t.faces)
        if self.tris + n > TRI_CAP and self.tris > 0:
            self.done.append(super().finish(COLL, MAT))
            self.part += 1
            self.name = "%s_%d" % (self.base, self.part)
            self.bm = bmesh.new()
            self.bm.loops.layers.uv.new("UVMap")
            self._scratch = bpy.data.meshes.new("_scratch")
            self.tris = 0
        self.tris += n
        super()._commit(t, colour, M)

    def skull(self, *a, **k):
        self.tris += 4000  # rough: the decimated skull
        super().skull(*a, **k)

    def finish(self, coll, mat):
        self.done.append(super().finish(coll, mat))
        return self.done


def rnd(i, j=0, seed=0.0):
    return _rnd(i, j, seed)


def light(kind, at, rng, brightness, size=None):
    d = {"kind": kind, "at": tuple(round(v, 2) for v in at), "range": rng, "brightness": brightness}
    if size:
        d["size"] = size
    LIGHTS.append(d)


# ------------------------------------------------------------------ small pieces
def lantern(fr, gl, c, s=1.0, rz=0.0, hang=0.0):
    """A square carriage lantern standing on c (its foot): base, four corner posts, frosted glass
    (glows), a pyramid roof, a finial and a ring. hang > 0 adds a chain of that length above it."""
    x, y, z = c
    R = Matrix.Translation(Vector(c)) @ Matrix.Rotation(math.radians(rz), 4, "Z") @ Matrix.Diagonal((s, s, s, 1))
    def P(px, py, pz):
        return tuple(R @ Vector((px, py, pz)))
    fr.cyl(P(0, 0, 0.05), 0.22 * s, 0.1 * s, "Black", seg=8)
    obox(fr, R, (0, 0, 0.16), (0.78, 0.78, 0.12), "Black")
    obox(fr, R, (0, 0, 0.24), (0.66, 0.66, 0.06), "Brass")
    gl.box(P(0, 0, 0.78), (0.6 * s, 0.6 * s, 1.0 * s), "Cream", rz=rz)
    for sx in (-1, 1):
        for sy in (-1, 1):
            fr.rod(P(sx * 0.34, sy * 0.34, 0.2), P(sx * 0.34, sy * 0.34, 1.36), 0.045 * s, "Black", seg=4)
    for sx in (-1, 1):  # thin glazing bars across the middle of each pane
        obox(fr, R, (sx * 0.31, 0, 0.78), (0.03, 0.66, 0.04), "Black")
        obox(fr, R, (0, sx * 0.31, 0.78), (0.66, 0.03, 0.04), "Black")
    obox(fr, R, (0, 0, 1.34), (0.82, 0.82, 0.08), "Black")
    obox(fr, R, (0, 0, 1.4), (0.7, 0.7, 0.04), "Brass")
    t = bmesh.new()
    bmesh.ops.create_cone(t, cap_ends=True, cap_tris=False, segments=4, radius1=0.62, radius2=0.08, depth=0.5)
    fr._commit(t, "Black", R @ Matrix.Translation((0, 0, 1.67)) @ Matrix.Rotation(math.radians(45), 4, "Z"))
    fr.sphere(P(0, 0, 1.98), 0.09 * s, "Brass", seg=6)
    fr.torus(P(0, 0, 2.12), 0.12 * s, 0.03 * s, "Black", axis="Y", seg=10, ring=4)
    if hang > 0:
        chain(fr, P(0, 0, 2.2), (x, y, z + 2.2 * s + hang))


def chain(m, a, b, link=0.22):
    """Alternating small rings from a down to b."""
    a, b = Vector(a), Vector(b)
    n = max(1, int((b - a).length / link))
    for k in range(n):
        p = a + (b - a) * ((k + 0.5) / n)
        m.torus(tuple(p), 0.07, 0.02, "Black", axis="X" if k % 2 else "Y", seg=8, ring=4)


def bracket_lantern(fr, gl, at, normal, s=1.0):
    """A wall lantern hung from a curled iron bracket. at: the bracket's foot on the wall face;
    normal: out of the wall (unit, horizontal)."""
    n = Vector(normal)
    a = Vector(at)
    side = Vector((-n.y, n.x, 0))
    M = Matrix((side, n, Vector((0, 0, 1)))).transposed().to_4x4()
    M = Matrix.Translation(a) @ M
    obox(fr, M, (0, 0.045, 0), (0.6, 0.15, 1.2), "Black", bevel=0.03)  # the wall plate, let 0.03 into the wall
    arm = 1.7 * s
    fr.rod(M @ Vector((0, 0.1, 0.3)), M @ Vector((0, arm, 0.3)), 0.07, "Black", seg=6)
    for k in range(10):  # the brace curling from the plate up under the arm
        t0, t1 = k / 10, (k + 1) / 10
        def q(t):
            ang = math.pi * 0.5 * t
            return M @ Vector((0, 0.1 + (arm * 0.65) * math.sin(ang), -0.45 + 0.75 * (1 - math.cos(ang))))
        fr.rod(q(t0), q(t1), 0.045, "Black", seg=4)
    fr.torus(tuple(M @ Vector((0, arm * 0.55, 0.05))), 0.16, 0.03, "Black", axis="X", seg=10, ring=4)
    fr.sphere(tuple(M @ Vector((0, arm + 0.05, 0.3))), 0.09, "Brass", seg=6)
    tip = M @ Vector((0, arm - 0.1, 0.3))
    foot = tip - Vector((0, 0, 0.5 + 2.2 * s))
    lantern(fr, gl, tuple(foot), s=s, rz=0.0, hang=0.5)
    return foot + Vector((0, 0, 0.8 * s))


# ------------------------------------------------------------------ the ground
def flagstones(m, x0, x1, y0, y1, skip, seed=0.0):
    """Rows of slate flags with dark mortar gaps; skip(x, y) leaves a spot bare; a flag that runs
    into a skipped spot breaks into small square setts round it."""
    cols = ("Slate", "SlateLight", "Slate", "Lead", "SlateLight")
    y = y0
    row = 0
    while y < y1 - 0.2:
        h = min(2.6 + 0.9 * rnd(row, 1, seed), y1 - y)
        x = x0 - (1.4 * rnd(row, 2, seed))
        k = 0
        while x < x1 - 0.2:
            w = 2.4 + 2.4 * rnd(row, k, seed + 3)
            a, b = max(x, x0), min(x + w, x1)
            if b - a > 0.3:
                corners = [(a, y), (b, y), (a, y + h), (b, y + h)]
                inside = [skip(cx, cy) for cx, cy in corners]
                col = cols[int(rnd(row, k, seed + 7) * len(cols)) % len(cols)]
                top = 0.12 - 0.04 * rnd(row, k, seed + 9)
                if not any(inside):
                    m.box(((a + b) / 2, y + h / 2, top / 2), (b - a - 0.14, h - 0.14, top), col)
                elif not all(inside):
                    sx = a
                    while sx < b - 0.05:
                        sy = y
                        sw = min(1.0, b - sx)
                        while sy < y + h - 0.05:
                            sh = min(1.0, y + h - sy)
                            if not skip(sx + sw / 2, sy + sh / 2):
                                m.box((sx + sw / 2, sy + sh / 2, 0.05), (sw - 0.12, sh - 0.12, 0.1), "SlateLight"
                                      if rnd(int(sx * 7), int(sy * 7), seed) > 0.5 else "Slate")
                            sy += 1.0
                        sx += 1.0
            x += w
            k += 1
        y += h
        row += 1


def cobble_ring(m, c, r0, r1, seed=0.0):
    """Cobbles laid in rings round c from r0 to r1, with a slate edging band at r1."""
    r = r0 + 0.55
    ring = 0
    while r < r1 - 0.5:
        n = max(8, int(2 * math.pi * r / 1.05))
        off = rnd(ring, 0, seed)
        for k in range(n):
            a = 2 * math.pi * (k + off) / n
            p = (c.x + r * math.cos(a), c.y + r * math.sin(a), 0.06)
            col = ("BrickDark", "Brick", "BrickDark", "Slate")[int(rnd(ring, k, seed + 1) * 4) % 4]
            m.box(p, (0.92, 2 * math.pi * r / n - 0.14, 0.12 - 0.03 * rnd(ring, k, seed + 2)), col,
                  rz=math.degrees(a))
        r += 1.05
        ring += 1
    n = int(2 * math.pi * r1 / 1.6)
    for k in range(n):  # the edging: long curved slate kerbs
        a = 2 * math.pi * (k + 0.5) / n
        rr = r1 - 0.35
        m.box((c.x + rr * math.cos(a), c.y + rr * math.sin(a), 0.08), (0.62, 2 * math.pi * rr / n - 0.1, 0.16),
              "SlateLight", rz=math.degrees(a))


def ground(coll):
    g = Roll(NAME + "_Ground")
    g.box((0, 0, -0.25), (2 * W + 1.0, 2 * D + 1.0, 0.5), "Black")  # mortar bed under everything
    flagstones(g, -W, W, -D, D, lambda x, y: (Vector((x, y, 0)) - TREE).length < RING_R + 0.05, seed=1.0)
    rg = Roll(NAME + "_Ring")
    cobble_ring(rg, TREE, CURB_R, RING_R, seed=2.0)
    return [g, rg]


# ------------------------------------------------------------------ walls
def ashlar(m, wall, ends, z0, z1, ops, seed, row_h=1.3):
    """Squared stone blocks standing 0.12 proud of the wall core (wall: museum wall tuple)."""
    axis, face, inward, u0, u1 = wall
    cols = ("Stone", "RuneStone", "Stone", "Travertine", "TravertineDark", "Stone")
    z = z0
    row = 0
    while z < z1 - 0.1:
        h = min(row_h, z1 - z)
        u = u0 - 1.6 * rnd(row, 0, seed)
        k = 0
        while u < u1:
            w = 2.0 + 1.8 * rnd(row, k, seed + 1)
            a, b = max(u, u0), min(u + w, u1)
            blocked = any(oa < b and ob > a and oz0 < z + h and oz1 > z for oa, ob, oz0, oz1 in ops)
            if b - a > 0.4 and not blocked:
                proud = 0.12 + 0.05 * rnd(row, k, seed + 2)
                p = wall_point(wall, (a + b) / 2, z + h / 2, proud / 2)
                col = cols[int(rnd(row, k, seed + 3) * len(cols)) % len(cols)]
                if axis == "x":
                    m.box(tuple(p), (b - a - 0.1, proud, h - 0.1), col, bevel=0.04)
                else:
                    m.box(tuple(p), (proud, b - a - 0.1, h - 0.1), col, bevel=0.04)
            u += w
            k += 1
        z += h
        row += 1


def pier(m, wall, u, top=WALL_H + 1.2, w=3.0, out=1.2):
    """A buttress pier on a wall's inner face, with a plinth and a capstone."""
    axis, face, inward, u0, u1 = wall
    def B(z0, z1, ww, oo, col, bevel=0.06):
        p = wall_point(wall, u, (z0 + z1) / 2, oo / 2)
        s = (ww, oo, z1 - z0) if axis == "x" else (oo, ww, z1 - z0)
        m.box(tuple(p), s, col, bevel=bevel)
    B(0, 2.6, w + 0.6, out + 0.35, "SlateLight")
    B(2.6, 2.9, w + 0.3, out + 0.2, "TravertineDark")
    for k in range(math.ceil((top - 2.9) / 1.3 - 1e-6)):  # the shaft in its own courses (all the way up to the cap)
        z = 2.9 + k * 1.3
        B(z + 0.05, min(z + 1.25, top), w - (0.12 if k % 2 else 0.0), out, ("Stone", "Travertine")[k % 2])
    B(top, top + 0.35, w + 0.4, out + 0.3, "TravertineDark")
    B(top + 0.35, top + 0.75, w + 0.1, out + 0.1, "Stone")
    return wall_point(wall, u, 0, out)


def coping(m, wall, ops):
    axis, face, inward, u0, u1 = wall
    for a, b, z0, z1 in band_pieces(u0 - WALL_T, u1 + WALL_T, WALL_H, WALL_H + 0.6, ops):
        uc = (a + b) / 2
        d = face - inward * (WALL_T / 2)
        if axis == "x":
            m.box((uc, d, WALL_H + 0.3), (b - a, WALL_T + 0.7, 0.6), "TravertineDark", bevel=0.08)
        else:
            m.box((d, uc, WALL_H + 0.3), (WALL_T + 0.7, b - a, 0.6), "TravertineDark", bevel=0.08)


def ivy(m, wall, u, width, drop, seed):
    """Ivy spilling over the wall top: stems hanging down the face with leaves along them."""
    axis, face, inward, u0, u1 = wall
    n = Vector(wall_normal(wall))
    along = Vector((1, 0, 0)) if axis == "x" else Vector((0, 1, 0))
    for s in range(int(width / 0.9)):
        su = u - width / 2 + s * 0.9 + 0.4 * rnd(s, 0, seed)
        length = drop * (0.35 + 0.65 * rnd(s, 1, seed)) * (1 - 0.6 * abs((su - u) / (width / 2 + 0.01)) ** 2)
        if length < 0.8:
            continue
        prev = None
        z = WALL_H + 0.4
        k = 0
        while z > WALL_H + 0.4 - length:
            wob = 0.35 * math.sin(z * 1.3 + s)
            p = wall_point(wall, su + wob, z, 0.26)
            if prev is not None:
                m.rod(prev, p, 0.035, "WalnutDark", seg=3)
            prev = p
            for side in (-1, 1):
                if rnd(s, k * 2 + side, seed + 4) < 0.45:
                    continue
                base = p + along * side * 0.1
                ang = rnd(s, k, seed + 5) * 60 - 30 + (90 if side > 0 else -90)
                Mf = facing(tuple(base + n * (0.06 + 0.06 * rnd(s, k, seed + 6))), n, spin=ang)
                size = 0.42 + 0.25 * rnd(s, k, seed + 7)
                m.blade(ivy_leaf(size), 0.04, "Leaf" if rnd(s, k, seed + 8) > 0.45 else "LeafDark", Mf)
            z -= 0.6
            k += 1


def ivy_leaf(s):
    """A three-lobed ivy leaf, stalk at the origin pointing +x."""
    pts = []
    for k in range(9):
        a = math.pi * 2 * k / 9
        r = s * (0.55 + 0.28 * math.cos(3 * a) ** 2)
        pts.append((s * 0.6 + r * math.cos(a), r * math.sin(a)))
    return pts


TAGSEED = {"N": 11, "S": 23, "W": 37, "E": 53}


def walls(coll, fr, gl):
    out = []
    north = ("x", D, -1, -W, W)
    south = ("x", -D, 1, -W, W)
    west = ("y", -W, 1, -D, D)
    east = ("y", W, -1, -D, D)
    house = (-15.0, 15.0, 0, 40)  # the lodge front fills the north wall here
    gate = (-GATE_W - 4.0, GATE_W + 4.0, 0, 40)  # the gate and its pillars
    spec = [
        (north, [house], [-40.0, -24.0, 24.0, 40.0], "N"),
        (south, [gate], [-40.0, -26.0, 26.0, 40.0], "S"),
        (west, [], [-30.0, -18.0, 18.0, 30.0], "W"),
        (east, [], [-30.0, -12.0, 24.0, 33.0], "E"),
    ]
    ivy_m = Roll(NAME + "_Ivy")
    for wall, ops, piers, tag in spec:
        m = Roll(NAME + "_Wall" + tag)
        axis, face, inward, u0, u1 = wall
        for a, b, z0, z1 in band_pieces(u0 - WALL_T, u1 + WALL_T, 0, WALL_H, ops):  # the core
            d = face - inward * (WALL_T / 2)
            uc = (a + b) / 2
            if axis == "x":
                m.box((uc, d, WALL_H / 2), (b - a, WALL_T, WALL_H), "TravertineDark")
            else:
                m.box((d, uc, WALL_H / 2), (WALL_T, b - a, WALL_H), "TravertineDark")
        pops = [(p - 1.9, p + 1.9, 0, 40) for p in piers]
        # a plinth of big dark blocks, then ashlar to the top
        ashlar(m, wall, None, 0, 2.6, ops + pops, seed=TAGSEED[tag] % 97 + 0.5, row_h=1.3)
        ashlar(m, wall, None, 2.6, WALL_H, ops + pops, seed=TAGSEED[tag] % 89 + 7.5)
        coping(m, wall, ops)
        for p in piers:
            foot = pier(m, wall, p)
            if tag == "W" and abs(p) < 20:
                continue  # the leaderboard bay's piers get lamps below, closer in
            n = wall_normal(wall)
            lamp = bracket_lantern(fr, gl, tuple(foot + Vector((0, 0, 10.4))), n, s=1.0)
            light("Glow", lamp, 22, 1.6, size=(4,))
        for k, p in enumerate(piers):  # ivy over the wall top between some of the piers
            if tag == "W" and abs(p) < 20:
                continue
            mid = p + (7.0 if p < 0 else -7.0)
            if tag == "E" and STALL["y0"] - 6 < mid < STALL["y1"] + 6:
                continue  # not over the stall's awning
            if rnd(k, 0, TAGSEED[tag] % 13) > 0.35:
                ivy(ivy_m, wall, mid, 6.0 + 4 * rnd(k, 1, 3.0), 7.0 + 6 * rnd(k, 2, 4.0), seed=k + TAGSEED[tag] % 31)
        out.append(m)
    # the leaderboard bay on the west wall: two lamps on the wall either side of it
    for y in (-17.0, 17.0):
        lamp = bracket_lantern(fr, gl, (-W + 0.2, y, 11.2), (1, 0, 0), s=0.9)
        light("Glow", lamp, 20, 1.4, size=(3.5,))
    # corner blocks where the walls meet
    for sx in (-1, 1):
        for sy in (-1, 1):
            m = out[0]
            m.box((sx * (W - 0.9), sy * (D - 0.9), WALL_H / 2 + 0.6), (2.2, 2.2, WALL_H + 1.2), "Stone", bevel=0.08)
            m.box((sx * (W - 0.9), sy * (D - 0.9), WALL_H + 1.4), (2.8, 2.8, 0.5), "TravertineDark", bevel=0.08)
    out.append(ivy_m)
    return out


# ------------------------------------------------------------------ the gate
def gate(coll, fr, gl):
    iron = Roll(NAME + "_Gate")
    st = Roll(NAME + "_GatePiers")
    Y = -D - WALL_T / 2  # the gate stands in the middle of the wall's thickness
    for sx in (-1, 1):  # the gate pillars: rusticated stone, a cornice, a lantern on top
        cx = sx * (GATE_W + 2.0)
        st.box((cx, Y, 0.9), (4.8, 4.8, 1.8), "SlateLight", bevel=0.1)
        st.box((cx, Y, 2.0), (4.4, 4.4, 0.4), "TravertineDark", bevel=0.06)
        z = 2.2
        k = 0
        while z < 19.0:
            h = 1.35
            inset = 0.0 if k % 2 == 0 else 0.18
            st.box((cx, Y, z + h / 2), (4.0 - inset, 4.0 - inset, h - 0.12), ("Stone", "Travertine")[k % 2], bevel=0.12)
            z += h
            k += 1
        st.box((cx, Y, 19.3), (4.7, 4.7, 0.5), "TravertineDark", bevel=0.08)
        st.box((cx, Y, 19.8), (4.3, 4.3, 0.5), "Stone", bevel=0.08)
        lathe(st, (cx, Y, 20.05), [(1.2, 0), (1.25, 0.25), (0.8, 0.5), (0.65, 1.0), (0.9, 1.25), (0.9, 1.45), (0, 1.45)],
              "Stone", seg=16)
        lantern(fr, gl, (cx, Y, 21.5), s=1.7, rz=45)
        light("Glow", (cx, Y, 23.0), 30, 2.0, size=(6,))
    # the two iron leaves, closed, meeting in the middle under a rising arch
    def arch_z(x):
        return 13.6 + 2.6 * math.cos(abs(x) / GATE_W * math.pi / 2) ** 1.5
    for sx in (-1, 1):
        def X(u):
            return sx * u  # u from the middle (0) out to the hinge (GATE_W)
        x_in, x_out = 0.12, GATE_W - 0.12
        iron.box((X(x_out), Y, 7.4), (0.3, 0.3, 14.6), "Black")  # hinge stile
        iron.box((X(x_in), Y, 8.3), (0.26, 0.3, 16.4), "Black")  # meeting stile
        for zr in (0.7, 5.4, 7.0, 12.0):
            iron.box((X((x_in + x_out) / 2), Y, zr), (x_out - x_in, 0.24, 0.22), "Black")
        prev = None
        for k in range(17):  # the arched top rail
            u = x_in + (x_out - x_in) * k / 16
            p = Vector((X(u), Y, arch_z(u)))
            if prev is not None:
                iron.rod(prev, p, 0.12, "Black", seg=6)
            prev = p
        n_bars = 13
        for k in range(1, n_bars):
            u = x_in + (x_out - x_in) * k / n_bars
            top = arch_z(u)
            iron.rod((X(u), Y, 0.7), (X(u), Y, top + 0.55), 0.075, "Black", seg=6)
            t = bmesh.new()  # a gilded spear finial
            bmesh.ops.create_cone(t, cap_ends=True, cap_tris=False, segments=4, radius1=0.17, radius2=0.0, depth=0.55)
            iron._commit(t, "Gold", Matrix.Translation((X(u), Y, top + 0.85)))
            iron.sphere((X(u), Y, top + 0.55), 0.1, "Gold", seg=6)
            if k < n_bars:  # dog bars between them low down
                u2 = u - (x_out - x_in) / n_bars / 2
                iron.rod((X(u2), Y, 0.7), (X(u2), Y, 2.6), 0.05, "Black", seg=4)
        iron.box((X((x_in + x_out) / 2), Y, 2.6), (x_out - x_in, 0.2, 0.14), "Black")
        for k in range(10):  # C-scrolls between the middle rails
            u = x_in + 0.45 + k * (x_out - x_in - 0.9) / 9
            iron.torus((X(u), Y, 6.2), 0.36, 0.05, "Black", axis="Y", seg=12, ring=4)
        # the medallion: an iron ring with a gilded crescent moon
        mc = (X(GATE_W / 2), Y, 9.5)
        iron.torus(mc, 1.45, 0.11, "Black", axis="Y", seg=28, ring=6)
        iron.torus(mc, 1.15, 0.05, "Gold", axis="Y", seg=24, ring=4)
        for k in range(8):
            a = 2 * math.pi * k / 8
            iron.rod((mc[0] + 1.45 * math.cos(a), Y, mc[2] + 1.45 * math.sin(a)),
                     (mc[0] + 2.05 * math.cos(a), Y, mc[2] + 2.05 * math.sin(a)) if False else
                     (mc[0] + 1.15 * math.cos(a), Y, mc[2] + 1.15 * math.sin(a)), 0.05, "Black", seg=4)
        for face in (-1, 1):
            Mm = facing((mc[0], Y + face * 0.12, mc[2]), (0, face, 0))
            crescent(iron, Mm @ Matrix.Translation((0.12, 0, 0)), 0.85, 0.08, "Gold")
        for hz in (2.0, 12.6):  # hinge collars
            iron.cyl((X(GATE_W + 0.05), Y, hz), 0.24, 0.6, "Black", seg=8)
    # the overthrow: an iron arch between the pillars with a lantern hanging in the middle
    prev_a = prev_b = None
    for k in range(25):
        x = -GATE_W + 2 * GATE_W * k / 24
        za = 17.2 + 3.2 * math.cos(x / GATE_W * math.pi / 2)
        zb = 16.8 + 1.4 * math.cos(x / GATE_W * math.pi / 2)
        pa, pb = Vector((x, Y, za)), Vector((x, Y, zb))
        if prev_a is not None:
            iron.rod(prev_a, pa, 0.11, "Black", seg=6)
            iron.rod(prev_b, pb, 0.09, "Black", seg=6)
        if k % 3 == 0 and 0 < k < 24:
            iron.torus((x, Y, (za + zb) / 2), min(0.45, (za - zb) / 2 - 0.05), 0.045, "Black", axis="Y", seg=12, ring=4)
        prev_a, prev_b = pa, pb
    iron.sphere((0, Y, 20.5), 0.2, "Gold", seg=8)
    lantern(fr, gl, (0, Y, 14.9 + 0.0), s=0.9, hang=0.4)
    light("Glow", (0, Y, 15.8), 18, 1.2, size=(3,))
    return [iron, st]


def crescent(m, M, r, th, colour, horns=55.0, fat=0.5, n=24):
    """A crescent moon about 2r across in M's local XY plane, its horns pointing +x: quads
    between the outer circle and an inner curve that meets it at the horns (concave outlines
    don't triangulate reliably, so it is built from convex pieces)."""
    h = math.radians(horns)
    def outer(a):
        return (r * math.cos(a), r * math.sin(a))
    def inner(a):  # the same height, pulled toward the horns' x: thickest at the back
        return (r * math.cos(a) * (1 - fat) + r * math.cos(h) * fat, r * math.sin(a))
    for k in range(n):
        a0 = h + (2 * math.pi - 2 * h) * k / n
        a1 = h + (2 * math.pi - 2 * h) * (k + 1) / n
        pts = [outer(a0), outer(a1), inner(a1), inner(a0)]
        if k == 0:
            pts = [outer(a0), outer(a1), inner(a1)]
        elif k == n - 1:
            pts = [outer(a0), outer(a1), inner(a0)]
        m.blade(pts, th, colour, M)


# ------------------------------------------------------------------ the lane past the gate
def lane(coll, fr, gl):
    m = Roll(NAME + "_Lane")
    y0, y1 = -D - WALL_T - 0.5, -D - 70.0
    m.box((0, (y0 + y1) / 2, -0.25), (60, abs(y1 - y0), 0.5), "Black")
    flagstones(m, -6.5, 6.5, y1, y0, lambda x, y: False, seed=5.0)
    for sx in (-1, 1):
        m.box((sx * 7.0, (y0 + y1) / 2, 0.2), (0.8, abs(y1 - y0), 0.4), "SlateLight")
        for k in range(14):  # hedges either side, lumpy
            y = y0 - 2.5 - k * 4.8
            lump(m, (sx * (10.0 + 1.2 * rnd(k, sx, 2.0)), y, 1.6), 3.0, k * 3 + sx, colour="LeafDark")
            lump(m, (sx * (11.5 + 1.0 * rnd(k, sx, 3.0)), y - 2.2, 2.4), 3.2, k * 5 + sx, colour="Leaf" if k % 3 else "LeafDark")
    for k, (sx, y) in enumerate(((-1, -54.0), (1, -70.0), (-1, -88.0))):  # lamp posts fading into the dark
        x = sx * 7.6
        m.cyl((x, y, 0.5), 0.6, 1.0, "Black", seg=8)
        m.cyl((x, y, 1.2), 0.4, 0.4, "Black", seg=8)
        m.cyl((x, y, 4.5), 0.16, 7.0, "Black", seg=8, r2=0.12)
        m.box((x, y, 8.1), (1.0, 1.0, 0.15), "Black")
        lantern(fr, gl, (x, y, 8.2), s=1.1)
        light("Glow", (x, y, 9.2), 18, 1.4, size=(3.5,))
    return [m]


# ------------------------------------------------------------------ outside: tree tops over the walls
def outside_trees(coll):
    """Trees outside the walls, their crowns seen over the top (the user, 2026-11-25: "give them a
    bit more detail if they're gonna be seen"): a tapering, slightly bent trunk with a few
    branches, a crown of three or four clumps covered in big leaves (they're seen from afar). Each
    tree is one mesh, Lobby_OutsideTreeN, so the user can replace any of them (2026-11-25)."""
    spots = []
    for k in range(9):
        spots.append((-W - 10 - 8 * rnd(k, 1, 9.0), -D + 6 + k * 9.5))
        spots.append((W + 10 + 8 * rnd(k, 2, 9.0), -D + 4 + k * 9.5))
    for k in range(7):  # behind the north wall, not where the hall stands
        x = -W + 6 + k * 14.5
        if abs(x) > 22:
            spots.append((x, D + 14 + 8 * rnd(k, 3, 9.0)))
    for k in range(6):
        x = -W + 4 + k * 8.0 if k < 3 else W - 4 - (k - 3) * 8.0
        spots.append((x, -D - 12 - 6 * rnd(k, 4, 9.0)))
    out = []
    for i, (x, y) in enumerate(spots):
        # each tree its own mesh (trunk, branches and leaves), so any one can be swapped out
        m = lv = Roll("%s_OutsideTree%d" % (NAME, i + 1))
        out.append(m)
        h = 16 + 10 * rnd(i, 5, 9.0)
        lean = Vector((rnd(i, 6, 9.0) - 0.5, rnd(i, 7, 9.0) - 0.5, 0)) * 2.0
        base = Vector((x, y, -2.0))
        trunk = cr_path([base, base + Vector((0, 0, h * 0.4)) + lean * 0.4, base + Vector((0, 0, h * 0.8)) + lean,
                         base + Vector((0, 0, h + 1.5)) + lean * 1.3], 8)
        sweep(m, trunk, [1.3 - 0.85 * (k / 7) for k in range(8)], "WalnutDark", seg=7)
        crown = trunk[-1]
        clumps = [(crown + Vector((0, 0, 1.0)), 5.0 + 1.5 * rnd(i, 8, 9.0))]
        for j in range(3):
            a_ = j * 2.1 + i
            d = Vector((math.cos(a_), math.sin(a_), 0))
            p0 = trunk[5]
            tip = p0 + d * (3.5 + 1.5 * rnd(i, j, 8.0)) + Vector((0, 0, 3.0 + 1.5 * rnd(i, j, 7.0)))
            sweep(m, [p0, (p0 + tip) / 2 + Vector((0, 0, 0.6)), tip], [0.55, 0.38, 0.2], "WalnutDark", seg=5)
            clumps.append((tip + Vector((0, 0, 0.8)), 3.6 + 1.6 * rnd(i, j, 6.0)))
        for k, (p, r) in enumerate(clumps):
            t = bmesh.new()
            bmesh.ops.create_icosphere(t, subdivisions=1, radius=r * 0.74)
            lv._commit(t, "LeafDark", Matrix.Translation(p) @ Matrix.Diagonal((1.0, 1.0, 0.8, 1)))
            for j in range(int(r * r * 0.55)):
                zc = 1 - 2 * rnd(i * 7 + k, j, 21.0)
                if zc < -0.4:
                    continue
                ang = 2 * math.pi * rnd(i * 7 + k, j, 22.0)
                rr = math.sqrt(max(0.0, 1 - zc * zc))
                d = Vector((rr * math.cos(ang), rr * math.sin(ang), zc))
                q = p + Vector((d.x, d.y, d.z * 0.8)) * r * (0.78 + 0.16 * rnd(i * 7 + k, j, 23.0))
                if q.z < WALL_H - 1.0:
                    continue
                tilt = Vector((rnd(i, j, 24.0) - 0.5, rnd(i, j, 25.0) - 0.5, rnd(i, j, 26.0) - 0.3))
                col = ("LeafDark", "Leaf", "LeafDark", "BankerGreen")[int(rnd(i * 7 + k, j, 27.0) * 4) % 4]
                lv.blade(leaf_shape(2.6 + 1.0 * rnd(i, j, 28.0)), 0.04, col,
                         facing(tuple(q), tuple((d + tilt).normalized()), spin=rnd(i, j, 29.0) * 360) @ Matrix.Translation((-1.0, 0, 0)))
    return out


# ------------------------------------------------------------------ the tree's bed
def tree_bed(coll):
    """The bed in the middle, a piece of its own: the user puts a tree from the Toolbox in it
    (2026-11-25: "remove the tree ill put one from the toolbox")."""
    bed = Roll(NAME + "_TreeBed")
    c = TREE
    # the bed: a round stone curb, dark soil with moss
    n = 22
    for k in range(n):
        a = 2 * math.pi * (k + 0.5) / n
        rr = CURB_R - 0.45
        bed.box((c.x + rr * math.cos(a), c.y + rr * math.sin(a), 0.38), (0.9, 2 * math.pi * rr / n - 0.08, 0.76),
                ("Stone", "Travertine", "RuneStone")[k % 3], rz=math.degrees(a), bevel=0.1)
        bed.box((c.x + rr * math.cos(a), c.y + rr * math.sin(a), 0.82), (1.05, 2 * math.pi * rr / n - 0.04, 0.14),
                "TravertineDark", rz=math.degrees(a), bevel=0.04)
    bed.cyl((c.x, c.y, 0.3), CURB_R - 0.85, 0.5, "CoirDark", seg=24)
    for k in range(16):
        a = k * 2.4
        r = 1.6 + 2.2 * rnd(k, 0, 1.0)
        lump(bed, (c.x + r * math.cos(a), c.y + r * math.sin(a), 0.55), 0.35 + 0.3 * rnd(k, 1, 1.0), k,
             colour="LeafDark" if k % 2 else "Leaf")
    return [bed]


# ------------------------------------------------------------------ the tree
def leaf_shape(s):
    """A leaf s long, its stalk at the origin, pointing +x: broad near the stalk, a pointed tip."""
    return [(0.0, 0.0), (0.3 * s, -0.26 * s), (0.72 * s, -0.17 * s), (s, 0.0), (0.72 * s, 0.17 * s), (0.3 * s, 0.26 * s)]


def tree(coll):
    """The courtyard's tree, standing in the bed: a stout, slightly leaning trunk, roots over the
    curb, two long limbs running level east and west about 17 up (for swings later), a rounded
    crown of leafy clumps kept above 18 over the conga ring. Stylised, but the clumps are covered
    in real leaf shapes (the user, 2026-11-25: the Toolbox tree is "too realistic ... make sure
    the tree has realistic leaves a bit")."""
    T = Roll(NAME + "_Tree")
    L = Roll(NAME + "_TreeLeaves")
    c = TREE
    trunk = cr_path([c + Vector(p) for p in ((0, 0, -0.3), (0.15, 0, 3.0), (0.5, 0.3, 7.5), (0.3, 0.6, 11.5), (0.6, 0.5, 14.5))], 14)
    radii = [3.0 - 1.45 * (k / 13) ** 0.45 for k in range(14)]
    sweep(T, trunk, radii, "Walnut", seg=14)
    for k in range(5):  # the bark's furrows: darker ridges up the trunk
        a = 2 * math.pi * k / 5 + 0.4
        pts = [p + Vector((math.cos(a), math.sin(a), 0)) * (r * 0.96) for p, r in zip(trunk[1:12], radii[1:12])]
        sweep(T, pts, [0.22] * len(pts), "WalnutDark", seg=4)
    for k in range(7):  # roots over the curb
        a = 2 * math.pi * k / 7 + 0.3
        d = Vector((math.cos(a), math.sin(a), 0))
        pts = [c + d * 1.6 + Vector((0, 0, 1.6)), c + d * 3.0 + Vector((0, 0, 0.9)), c + d * 4.3 + Vector((0, 0, 0.95)),
               c + d * (5.2 + 0.6 * rnd(k, 0, 2.0)) + Vector((0, 0, 0.35)), c + d * (6.0 + 0.8 * rnd(k, 1, 2.0)) + Vector((0, 0, 0.02))]
        sweep(T, cr_path(pts, 8), [1.0, 0.8, 0.65, 0.5, 0.4, 0.3, 0.2, 0.1], "Walnut", seg=8)
    top = trunk[-1]
    limbs = [  # (control points, start radius, end radius); the first two run level for swings
        ([top + Vector((0, 0, -2.5)), c + Vector((4.0, 0.4, 14.6)), c + Vector((7.5, 0.3, 16.8)), c + Vector((11.0, 0.1, 17.3)),
          c + Vector((14.5, -0.2, 17.2)), c + Vector((17.0, -0.4, 17.7))], 1.25, 0.32),
        ([top + Vector((-0.5, 0, -2.0)), c + Vector((-4.2, -0.2, 15.2)), c + Vector((-7.8, -0.4, 17.4)), c + Vector((-11.2, -0.3, 17.9)),
          c + Vector((-14.6, 0.1, 17.8)), c + Vector((-17.2, 0.4, 18.4))], 1.2, 0.3),
        ([top, c + Vector((0.8, 5.0, 18.5)), c + Vector((1.5, 9.5, 22.0)), c + Vector((2.5, 12.5, 25.5))], 1.15, 0.3),
        ([top + Vector((0, 0, -0.5)), c + Vector((-0.8, -4.5, 18.6)), c + Vector((-2.0, -9.0, 22.4)), c + Vector((-3.0, -12.0, 25.0))], 1.1, 0.3),
        ([top, c + Vector((0.2, 0.8, 20.0)), c + Vector((-0.4, 1.0, 25.5)), c + Vector((-0.2, 1.5, 31.0))], 1.25, 0.35),
        ([top + Vector((0, 0, 0.5)), c + Vector((4.5, 4.2, 20.5)), c + Vector((8.0, 8.0, 24.0))], 0.8, 0.25),
        ([top + Vector((0, 0, 0.3)), c + Vector((-4.2, 4.5, 20.0)), c + Vector((-8.5, 8.5, 23.5))], 0.8, 0.25),
        ([top + Vector((0, 0, 0.2)), c + Vector((4.0, -4.0, 20.2)), c + Vector((8.5, -8.0, 23.0))], 0.8, 0.25),
        ([top + Vector((0, 0, 0.4)), c + Vector((-4.0, -4.2, 20.6)), c + Vector((-8.0, -8.6, 24.2))], 0.8, 0.25),
    ]
    tips = []
    for i, (ctrl, r0, r1) in enumerate(limbs):
        path = cr_path(ctrl, 14)
        rr = [r0 + (r1 - r0) * (k / (len(path) - 1)) ** 0.8 for k in range(len(path))]
        sweep(T, path, rr, "Walnut", seg=9)
        tips.append(path[-1])
        for j in range(3):  # twigs off the outer half up into the crown
            k = int(len(path) * (0.55 + 0.15 * j))
            if k >= len(path) - 1:
                continue
            p = path[k]
            d = (path[k + 1] - p).normalized()
            out = Vector((d.y, -d.x, 0)) * (1 if j % 2 else -1)
            q = p + out * 3.0 + Vector((0, 0, 3.5 + 1.5 * rnd(i, j, 4.0)))
            sweep(T, [p, p + (q - p) * 0.5 + Vector((0, 0, 0.4)), q], [rr[k] * 0.55, rr[k] * 0.38, 0.12], "Walnut", seg=5)
            tips.append(q)
    # the crown: rounded clumps, each a dark core covered in leaves turned every way
    clumps = []
    for k in range(30):
        a = k * 2.399 + 0.3
        rh = 2.5 + 13.5 * math.sqrt((k + 0.5) / 30)
        z = 31.0 - (rh / 16.0) ** 2 * 8.0 + 1.5 * rnd(k, 0, 6.0)
        r = 4.0 + 1.6 * rnd(k, 1, 6.0)
        clumps.append((c + Vector((rh * math.cos(a), rh * math.sin(a), max(z, 18.5 + r * 0.55))), r))
    for tp in tips:
        if all((tp - q).length > 3.5 for q, _ in clumps):
            clumps.append((tp + Vector((0, 0, 1.2)), 3.2))
    for k, (p, r) in enumerate(clumps):
        t = bmesh.new()
        bmesh.ops.create_icosphere(t, subdivisions=2, radius=r * 0.7)
        for v in t.verts:
            v.co *= 1 + 0.12 * math.sin(v.co.x * 1.7 + k) * math.cos(v.co.y * 1.5 - k) + 0.08 * math.sin(v.co.z * 2.3 + k)
        L._commit(t, "LeafDark", Matrix.Translation(p) @ Matrix.Diagonal((1.0, 1.0, 0.66, 1)))
        n = int(r * r * 2.4)
        for j in range(n):
            # an even scatter over the clump, fewer underneath
            u, v = rnd(k, j, 11.0), rnd(k, j, 12.0)
            zc = 1 - 2 * u
            if zc < -0.55 and rnd(k, j, 13.0) > 0.35:
                continue
            ang = 2 * math.pi * v
            rr = math.sqrt(max(0.0, 1 - zc * zc))
            d = Vector((rr * math.cos(ang), rr * math.sin(ang), zc))
            rr2 = r * (0.74 + 0.2 * rnd(k, j, 20.0))  # leaves in a layer over the core, not one shell
            q = p + Vector((d.x * rr2, d.y * rr2, d.z * rr2 * 0.66))
            tilt = Vector((rnd(k, j, 14.0) - 0.5, rnd(k, j, 15.0) - 0.5, rnd(k, j, 16.0) - 0.3)) * 1.2
            s = 2.1 + 0.9 * rnd(k, j, 17.0)
            col = ("Leaf", "Leaf", "LeafDark", "BankerGreen")[int(rnd(k, j, 18.0) * 4) % 4]
            L.blade(leaf_shape(s), 0.03, col, facing(tuple(q), tuple((d + tilt).normalized()), spin=rnd(k, j, 19.0) * 360)
                    @ Matrix.Translation((-0.4 * s, 0, 0)))
    return [T, L]


# ------------------------------------------------------------------ the courtyard's details
def weed(m, x, y, s, seed):
    """A tuft of weeds: a few blades fanned out of a crack."""
    for k in range(4 + int(3 * rnd(seed, 0, 31.0))):
        a = 2 * math.pi * rnd(seed, k, 32.0)
        tilt = 0.35 + 0.4 * rnd(seed, k, 33.0)
        d = Vector((math.cos(a) * tilt, math.sin(a) * tilt, 1.0)).normalized()
        side = Vector((-math.sin(a), math.cos(a), 0))
        M = axes_frame((x, y, 0.1), d, side)
        m.blade(leaf_shape(s * (0.6 + 0.5 * rnd(seed, k, 34.0))), 0.02, "Leaf" if k % 3 else "LeafDark", M)


def lamp_post(m, fr, gl, x, y):
    """A cast-iron lamp post: a stepped base, a fluted column, a collar, a carriage lantern."""
    m.cyl((x, y, 0.3), 0.75, 0.6, "Black", seg=8)
    m.cyl((x, y, 0.75), 0.55, 0.3, "Black", seg=8)
    m.cyl((x, y, 1.4), 0.38, 1.0, "Black", seg=8, r2=0.3)
    for k in range(8):
        a = 2 * math.pi * k / 8
        m.rod((x + 0.24 * math.cos(a), y + 0.24 * math.sin(a), 1.9), (x + 0.17 * math.cos(a), y + 0.17 * math.sin(a), 8.6), 0.05, "Black", seg=3)
    m.cyl((x, y, 5.2), 0.2, 6.8, "Black", seg=8, r2=0.16)
    m.torus((x, y, 8.7), 0.26, 0.07, "Brass", axis="Z", seg=10, ring=4)
    for sx in (-1, 1):  # the ladder bar under the lantern
        m.rod((x, y, 8.4), (x + sx * 0.7, y, 8.85), 0.05, "Black", seg=4)
    lantern(fr, gl, (x, y, 8.85), s=1.05, rz=0)
    light("Glow", (x, y, 9.7), 22, 1.4, size=(3.5,))


def details(coll, fr, gl):
    """What makes the courtyard feel lived in (the user, 2026-11-25: "it just feels flat ... too
    empty"; the usual causes are a single flat level, surfaces too clean and nothing at human
    scale): a raised terrace before the lodge, moss along the wall feet, weeds in the paving,
    fallen leaves, lamp posts round the tree, an old well, a notice board by the gate, a hand
    cart by the stall, a woodpile, crates and sacks, and a curtained alcove with a tall mirror
    for dressing up (the user's mirror customisation, 2026-11-25)."""
    m = Roll(NAME + "_Details")
    wear = Roll(NAME + "_Wear")
    # the terrace before the lodge: flags on a stone plinth, two steps (collision: the layout)
    TY0, TY1, TH = 34.5, D, 0.8
    m.box((0, (TY0 + TY1) / 2, TH / 2 - 0.05), (28.0, TY1 - TY0, TH - 0.1), "TravertineDark")
    for i in range(7):
        for j in range(2):
            xa, xb = -14.0 + i * 4.0, -14.0 + (i + 1) * 4.0
            ya, yb = TY0 + j * (TY1 - TY0) / 2, TY0 + (j + 1) * (TY1 - TY0) / 2
            m.box(((xa + xb) / 2, (ya + yb) / 2, TH - 0.05), (xb - xa - 0.1, yb - ya - 0.1, 0.1), ("Stone", "Travertine")[(i + j) % 2])
    m.box((0, TY0 - 0.4, 0.2), (28.0, 0.8, 0.4), "Stone", bevel=0.04)
    m.box((0, TY0 + 0.05, 0.5), (28.0, 0.3, 0.2), "TravertineDark", bevel=0.03)  # the nosing
    for sx in (-1, 1):
        m.box((sx * 14.6, (TY0 + TY1) / 2, 0.6), (1.2, TY1 - TY0 + 0.8, 1.2), "Stone", bevel=0.06)  # its cheeks
        m.box((sx * 14.6, TY0 - 0.1, 1.5), (1.4, 1.4, 0.6), "TravertineDark", bevel=0.06)
        m.sphere((sx * 14.6, TY0 - 0.1, 2.25), 0.55, "Stone", seg=10)
    # moss along the walls' feet, weeds in the paving and against the walls
    for wall_y, sx_rng in ((D - 0.25, (-W, W)), (-D + 0.25, (-W, W))):
        x = sx_rng[0] + 1.0
        k = 0
        while x < sx_rng[1] - 1.0:
            if not (-15.5 < x < 15.5 and wall_y > 0) and not (-12 < x < 12 and wall_y < 0):
                lump(wear, (x, wall_y + (-0.35 if wall_y > 0 else 0.35), 0.05), 0.45 + 0.35 * rnd(k, 0, 41.0), k, colour="LeafDark" if k % 3 else "CoirDark")
                if rnd(k, 1, 42.0) > 0.55:
                    weed(wear, x + 0.6, wall_y + (-0.7 if wall_y > 0 else 0.7), 0.9, k + 100)
            x += 2.2 + 1.6 * rnd(k, 2, 43.0)
            k += 1
    for wall_x in (-W + 0.25, W - 0.25):
        y = -D + 1.0
        k = 0
        while y < D - 1.0:
            if not (wall_x > 0 and -4 < y < 21):  # not behind the stall
                lump(wear, (wall_x + (0.35 if wall_x < 0 else -0.35), y, 0.05), 0.45 + 0.35 * rnd(k, 3, 44.0), k + 50, colour="LeafDark" if k % 3 else "CoirDark")
                if rnd(k, 4, 45.0) > 0.55:
                    weed(wear, wall_x + (0.7 if wall_x < 0 else -0.7), y + 0.5, 0.9, k + 200)
            y += 2.2 + 1.6 * rnd(k, 5, 46.0)
            k += 1
    for k in range(70):  # weeds in the cracks across the yard (not on the cobbled ring)
        x, y = -W + 3 + (2 * W - 6) * rnd(k, 6, 47.0), -D + 3 + (2 * D - 8) * rnd(k, 7, 48.0)
        if (Vector((x, y, 0)) - TREE).length < RING_R + 1.0 or (abs(x) < 15 and y > 33):
            continue
        weed(wear, x, y, 0.7 + 0.4 * rnd(k, 8, 49.0), k + 300)
    # fallen leaves: thick under the tree, blown into the corners and along the walls
    spots = [(TREE.x, TREE.y, 15.0, 220)] + [(sx * (W - 4), sy * (D - 4), 5.0, 30) for sx in (-1, 1) for sy in (-1, 1)]
    n = 0
    for cx, cy, r, count in spots:
        for k in range(count):
            a = 2 * math.pi * rnd(n, k, 51.0)
            rr = r * math.sqrt(rnd(n, k, 52.0))
            x, y = cx + rr * math.cos(a), cy + rr * math.sin(a)
            if (Vector((x, y, 0)) - TREE).length < CURB_R + 0.3 or abs(x) > W - 0.6 or abs(y) > D - 0.6:
                continue
            z = 0.14 + 0.03 * rnd(n, k, 53.0)
            col = ("Leaf", "LeafDark", "Ochre", "CardYellow", "Terracotta")[int(rnd(n, k, 54.0) * 5) % 5]
            M = Matrix.Translation((x, y, z)) @ Matrix.Rotation(rnd(n, k, 55.0) * 6.283, 4, "Z") @ Matrix.Rotation((rnd(n, k, 56.0) - 0.5) * 0.5, 4, "X")
            wear.blade(leaf_shape(0.55 + 0.3 * rnd(n, k, 57.0)), 0.02, col, M)
        n += 1
    # lamp posts round the cobbled ring
    for a in (45, 135, 225, 315):
        lamp_post(m, fr, gl, TREE.x + 19.0 * math.cos(math.radians(a)), TREE.y + 19.0 * math.sin(math.radians(a)))
    # an old well: a ring of stones, a timber frame and roof, the winding drum, a bucket
    wx, wy = -30.0, -20.0
    for k in range(16):
        a = 2 * math.pi * (k + 0.5) / 16
        for row in range(3):
            aa = a + (math.pi / 16 if row % 2 else 0)
            m.box((wx + 2.0 * math.cos(aa), wy + 2.0 * math.sin(aa), 0.25 + row * 0.45), (0.75, 0.8, 0.42),
                  ("Stone", "Travertine", "RuneStone")[(k + row) % 3], rz=math.degrees(aa) + 90, bevel=0.05)
    m.cyl((wx, wy, 1.45), 2.35, 0.2, "TravertineDark", seg=16)
    m.cyl((wx, wy, 1.0), 1.6, 0.1, "Ink", seg=16)  # the dark water far down
    for sx in (-1, 1):
        m.box((wx + sx * 2.1, wy, 3.0), (0.35, 0.35, 4.0), "Oak", bevel=0.04)
    m.cyl((wx, wy, 3.6), 0.25, 4.4, "OakLight", seg=8, axis="X")  # the drum
    m.rod((wx + 2.4, wy, 3.6), (wx + 2.4, wy - 0.7, 3.2), 0.06, "Black", seg=4)  # the crank
    m.rod((wx, wy, 3.4), (wx, wy, 2.1), 0.04, "CoirDark", seg=4)
    lathe(m, (wx, wy, 1.5), [(0.0, 0.0), (0.35, 0.0), (0.42, 0.55), (0.0, 0.55)], "Oak", seg=10)  # the bucket
    m.torus((wx, wy, 2.07), 0.4, 0.03, "Black", axis="Z", seg=10, ring=4)
    for sx in (-1, 1):  # the little roof
        m.box((wx + sx * 1.15, wy, 5.4), (2.6, 3.4, 0.18), "Slate", ry=sx * 32, bevel=0.03)
    m.box((wx, wy, 6.05), (0.35, 3.6, 0.3), "Oak")
    # a notice board by the gate: posts, a little roof, posters pinned up
    nx, ny = -21.0, -36.8
    for sx in (-1, 1):
        m.box((nx + sx * 2.0, ny, 2.9), (0.3, 0.3, 5.8), "Oak", bevel=0.03)
    m.box((nx, ny, 3.6), (4.0, 0.16, 2.6), "Walnut")
    for sx in (-1, 1):
        m.box((nx + sx * 1.15, ny, 6.0), (2.5, 1.2, 0.12), "Slate", ry=sx * 22)
    posters = [(-1.25, 3.9, 1.0, 1.4, "Paper", -4), (0.15, 4.2, 1.3, 1.0, "ClockFace", 3), (1.4, 3.6, 0.9, 1.2, "Paper", 6),
               (-0.3, 2.85, 1.6, 0.8, "CardYellow", -2)]
    for k, (px, pz, pw, ph, col, rot) in enumerate(posters):
        M = Matrix.Translation((nx + px, ny + 0.1 + 0.015 * k, pz)) @ Matrix.Rotation(math.radians(rot), 4, "Y")
        obox(m, M, (0, 0, 0), (pw, 0.03, ph), col)
        m.sphere(tuple(M @ Vector((0, 0.03, ph / 2 - 0.12))), 0.05, "Velvet", seg=4)  # its pin
    sign_face("NoticeMain", ["TONIGHT", "THE BONE MUSEUM"], (nx - 0.3, ny + 0.155, 2.85), (0, 1, 0), (0, 0, 1), 1.5, 0.7, "card")
    # a hand cart by the stall, loaded
    cx, cy = 34.5, -15.0
    m.box((cx, cy, 1.6), (2.6, 4.2, 0.2), "Oak", bevel=0.03)
    for sx in (-1, 1):
        m.box((cx + sx * 1.25, cy, 2.0), (0.12, 4.2, 0.6), "OakLight")
        m.torus((cx + sx * 1.5, cy + 0.6, 1.0), 0.95, 0.1, "WalnutDark", axis="X", seg=16, ring=4)
        for k in range(6):
            a = math.pi * k / 3
            m.rod((cx + sx * 1.5, cy + 0.6, 1.0), (cx + sx * 1.5, cy + 0.6 + 0.9 * math.cos(a), 1.0 + 0.9 * math.sin(a)), 0.05, "Oak", seg=3)
        m.rod((cx + sx * 0.9, cy - 2.1, 1.6), (cx + sx * 0.8, cy - 4.0, 0.9), 0.08, "Oak", seg=4)  # the handles
    m.rod((cx - 1.6, cy + 0.6, 1.0), (cx + 1.6, cy + 0.6, 1.0), 0.07, "Black", seg=4)
    m.rod((cx, cy + 1.9, 1.6), (cx, cy + 1.9, 0.0), 0.08, "Oak", seg=4)  # the prop leg
    for k, (dx, dy_, s_) in enumerate(((-0.55, 1.0, 1.0), (0.55, 0.9, 0.9), (0.0, -0.9, 1.1))):
        m.box((cx + dx, cy + dy_, 1.7 + s_ / 2), (s_, s_, s_), ("Oak", "OakLight")[k % 2], rz=8 * k, bevel=0.05)
    lump(m, (cx + 0.6, cy - 1.6, 2.1), 0.6, 7, colour="Coir")
    # a woodpile against the north wall, under a lean-to
    fx, fy = 19.5, 37.6
    for row in range(4):
        for k in range(6 - row % 2):
            m.cyl((fx - 1.75 + k * 0.7 + 0.35 * (row % 2), fy, 0.35 + row * 0.62), 0.32, 1.5, ("Walnut", "WalnutDark", "Oak")[(k + row) % 3], seg=6, axis="Y")
    for sx in (-1, 1):
        m.box((fx + sx * 2.3, fy - 0.6, 1.8), (0.2, 0.2, 3.6), "Oak")
    m.box((fx, fy + 0.2, 3.85), (5.2, 2.4, 0.14), "Slate", rx=-14)
    # crates and sacks by the gate, a lantern left on top
    for k, (dx, dy_, s_, rz) in enumerate(((0.0, 0.0, 1.6, 4), (1.7, 0.2, 1.4, -6), (0.8, 0.1, 1.2, 12), (-1.5, -0.3, 1.0, 0))):
        z_ = s_ / 2 + (1.6 if k == 2 else 0.0)
        m.box((21.0 + dx, -36.5 + dy_, z_), (s_, s_, s_), ("Oak", "OakLight")[k % 2], rz=rz, bevel=0.05)
        m.box((21.0 + dx, -36.5 + dy_, z_), (s_ + 0.04, s_ * 0.2, s_ * 0.2), "WalnutDark", rz=rz)
    for k in range(3):
        lump(m, (23.6 + 0.5 * k, -36.0 + 0.4 * (k % 2), 0.6), 0.75, 20 + k, colour="Coir")
    lantern(fr, gl, (20.8, -36.5, 2.8), s=0.6, rz=20)
    # the dressing alcove on the west wall: a timber canopy, curtains, a tall gilt mirror and a
    # wardrobe (where the mirror customisation will be)
    ax_, ay0, ay1 = -W, 19.6, 28.4
    am = (ay0 + ay1) / 2
    for y_ in (ay0, ay1):
        m.box((ax_ + 3.6, y_, 4.7), (0.4, 0.4, 9.4), "Oak", bevel=0.04)
        drape(m, (ax_ + 3.3, y_ + (0.9 if y_ == ay0 else -0.9), 8.9), 0.0, 3.6, along_x=False, seed=int(y_), width=1.3)
    m.box((ax_ + 2.0, am, 9.55), (4.2, ay1 - ay0 + 0.8, 0.3), "Oak", bevel=0.04)
    m.box((ax_ + 3.75, am, 9.0), (0.25, ay1 - ay0 + 0.6, 0.9), "Walnut", bevel=0.04)
    for k in range(int(ay1 - ay0)):
        m.box((ax_ + 2.0, ay0 + 0.5 + k, 10.0), (4.4, 0.9, 0.16), "Slate", ry=-8)
    M = facing((ax_ + 0.35, am, 4.7), (1, 0, 0))
    obox(m, M, (0, 0, 0), (3.4, 7.2, 0.3), "Gold", bevel=0.06)
    obox(m, M, (0, 0, 0.14), (2.9, 6.7, 0.1), "MirrorDark")
    m.sphere(tuple(M @ Vector((0, 3.85, 0.1))), 0.35, "Gold", seg=8)
    m.box((ax_ + 1.0, ay1 - 1.4, 3.4), (1.6, 2.2, 6.8), "Walnut", bevel=0.08)  # the wardrobe
    m.box((ax_ + 1.82, ay1 - 1.4, 3.4), (0.06, 0.04, 6.0), "WalnutDark")
    for dy_ in (-0.25, 0.25):
        m.sphere((ax_ + 1.86, ay1 - 1.4 + dy_, 3.6), 0.07, "Brass", seg=5)
    m.box((ax_ + 1.0, ay1 - 1.4, 6.95), (1.8, 2.4, 0.3), "Oak", bevel=0.04)
    m.box((ax_ + 1.7, ay0 + 1.4, 0.4), (1.6, 1.6, 0.8), "Velvet", bevel=0.2)  # a stool
    sign_face("DressingSign", ["DRESSING ROOM", "OPENS SOON"], (ax_ + 3.88, am, 9.0), (1, 0, 0), (0, 0, 1), 4.0, 0.8, "card")
    return [m, wear]


# ------------------------------------------------------------------ string lights
def festoons(coll):
    """Strings of lights from over the bed out to the walls, each strand two pieces of its own
    (Lobby_FestoonN, its wire, and Lobby_FestoonNBulbs, which glow and hold its light: services/
    Lobby), so they can be moved to fit the tree the user puts in the bed."""
    out = []
    c = TREE
    ends = [((-24.0, D - 1.2), 0.0), ((24.0, D - 1.2), 0.0), ((-26.0, -D + 1.2), 0.0), ((26.0, -D + 1.2), 0.0),
            ((W - 1.2, -12.0), 0.0), ((W - 1.2, 24.0), 0.0), ((-W + 1.2, -30.0), 0.0), ((-W + 1.2, 30.0), 0.0)]
    for i, ((ex, ey), _) in enumerate(ends):
        wire = Roll("%s_Festoon%d" % (NAME, i + 1))
        bulbs = Roll("%s_Festoon%dBulbs" % (NAME, i + 1))
        out += [wire, bulbs]
        e = Vector((ex, ey, WALL_H + 1.9))
        d = Vector((ex - c.x, ey - c.y, 0)).normalized()
        s = c + d * 9.0 + Vector((0, 0, 19.0))
        L = (e - s).length
        n = int(L / 0.9)
        pts = []
        for k in range(n + 1):
            t = k / n
            p = s + (e - s) * t
            p.z -= 3.0 * 4 * t * (1 - t) * (L / 40.0)
            pts.append(p)
        for a, b in zip(pts, pts[1:]):
            wire.rod(a, b, 0.035, "Black", seg=3)
        for k in range(1, n, 2):
            p = pts[k]
            wire.cyl(tuple(p - Vector((0, 0, 0.18))), 0.07, 0.2, "Black", seg=6)
            bulbs.sphere(tuple(p - Vector((0, 0, 0.42))), 0.17, "Cream", seg=6, sz=1.25)
    return out


def wall_pieces(u0, u1, a, b, ops):
    """Like band_pieces, for a wall with openings stacked one over another (a window over a
    window): the run is cut at every opening's sides, and each strip keeps what no opening covers."""
    xs = sorted({u0, u1} | {v for o in ops for v in (o[0], o[1]) if u0 < v < u1})
    out = []
    for ua, ub in zip(xs, xs[1:]):
        holes = sorted((o[2], o[3]) for o in ops if o[0] < ub - 1e-6 and o[1] > ua + 1e-6)
        z = a
        for h0, h1 in holes:
            if h0 > z:
                out.append((ua, ub, z, min(h0, b)))
            z = max(z, h1)
        if z < b:
            out.append((ua, ub, z, b))
    return [p for p in out if p[1] - p[0] > 0.01 and p[3] - p[2] > 0.01]


def wall_band_stacked(m, wall, a, b, depth, colour, ops):
    """wall_band over wall_pieces."""
    axis, face, inward, u0, u1 = wall
    for pu0, pu1, z0, z1 in wall_pieces(u0, u1, a, b, ops):
        d = face + inward * depth / 2
        c = ((pu0 + pu1) / 2, d, (z0 + z1) / 2) if axis == "x" else (d, (pu0 + pu1) / 2, (z0 + z1) / 2)
        m.box(c, (pu1 - pu0, depth, z1 - z0) if axis == "x" else (depth, pu1 - pu0, z1 - z0), colour)


# ------------------------------------------------------------------ curtains
def drape(m, top, bottom_z, tie_z, along_x, seed, width=0.9):
    """A velvet curtain hung from `top`, gathered and tied back at tie_z, falling in folds to
    bottom_z: a few soft tubes, full at the rod, pinched at the tie, flaring to the hem; a gold
    tie-back round them. along_x: the curtain spreads along x (a north or south wall), else y."""
    x, y, zt = top
    folds = 4
    for k in range(folds):
        off = (k - (folds - 1) / 2) * width / folds
        jit = 0.06 * math.sin(k * 2.3 + seed)
        pts, radii = [], []
        for j in range(9):
            t = j / 8  # 0 at the rod, 1 at the hem
            z = zt + (bottom_z - zt) * t
            pinch = 1.0 - 0.75 * math.exp(-((z - tie_z) / 0.9) ** 2)  # tight at the tie
            spread = (0.55 + 0.75 * t) * pinch  # fuller toward the hem
            o = off * spread + jit
            pts.append((x + o, y, z) if along_x else (x, y + o, z))
            radii.append(0.13 + 0.05 * t)
        sweep(m, pts, radii, "Velvet", seg=6, squash=1.6 if along_x else 0.6)
    tz = (x, y, tie_z)
    m.torus(tz, 0.32, 0.05, "Gold", axis="Z", seg=12, ring=4)


# ------------------------------------------------------------------ a lodge window
GLASS = {}  # "mesh": the lobby's glass while it is built


def window(h, hi, fr, a, b, z0, z1, Y, FT, shutters):
    """A window through the lodge's front wall (opening x a..b, z z0..z1): a pane of real glass in
    the middle of the wall, diamond leading over it, an oak casement with a mullion and transom;
    inside, the reveal lined in oak, a sill board, a brass rod with velvet curtains tied back;
    outside, painted shutters folded back against the wall (ground floor)."""
    gy = Y + FT / 2
    GLASS["mesh"].box(((a + b) / 2, gy, (z0 + z1) / 2), (b - a, 0.06, z1 - z0), "Glass")
    ly = gy - 0.07  # the leading, on the pane's outer face
    step = 0.62
    for sgn in (1, -1):  # lines x - z = c and x + z = c, clipped to the pane
        c = -(z1 - z0) - (b - a)
        while c < (b - a) + (z1 - z0):
            pts = []
            for x in (0.0, b - a):
                z = (x - c) if sgn > 0 else (c - x) + (z1 - z0)
                if 0 <= z <= z1 - z0:
                    pts.append((x, z))
            for z in (0.0, z1 - z0):
                x = (z + c) if sgn > 0 else (c - z + (z1 - z0))
                if 0 <= x <= b - a:
                    pts.append((x, z))
            pts = sorted(set((round(px, 4), round(pz, 4)) for px, pz in pts))
            if len(pts) >= 2 and (Vector(pts[0]) - Vector(pts[-1])).length > 0.2:
                fr.rod((a + pts[0][0], ly, z0 + pts[0][1]), (a + pts[-1][0], ly, z0 + pts[-1][1]), 0.022, "Lead", seg=3)
            c += step
    fy = gy - 0.16  # the casement: frame, mullion, transom
    for x_, w_ in ((a + 0.09, 0.18), (b - 0.09, 0.18), ((a + b) / 2, 0.14)):
        h.box((x_, fy, (z0 + z1) / 2), (w_, 0.22, z1 - z0), "Oak")
    for z_ in (z0 + 0.09, z1 - 0.09, z0 + (z1 - z0) * 0.68):
        h.box(((a + b) / 2, fy, z_), (b - a, 0.22, 0.16), "Oak")
    # inside: the reveal lined with oak boards (0.08 in from the stone, so never flush), the sill
    iy0, iy1 = gy + 0.05, Y + FT
    for x_ in (a + 0.12, b - 0.12):
        hi.box((x_, (iy0 + iy1) / 2, (z0 + z1) / 2), (0.08, iy1 - iy0, z1 - z0 - 0.2), "OakLight")
    hi.box(((a + b) / 2, (iy0 + iy1) / 2, z1 - 0.12), (b - a - 0.2, iy1 - iy0, 0.08), "OakLight")
    hi.box(((a + b) / 2, (iy0 + iy1 + 0.5) / 2, z0 + 0.05), (b - a + 0.8, iy1 - iy0 + 0.5, 0.18), "Oak", bevel=0.04)
    ry = Y + FT + 0.45
    hi.rod((a - 1.1, ry, z1 + 0.55), (b + 1.1, ry, z1 + 0.55), 0.06, "Brass", seg=6)
    for x_ in (a - 1.15, b + 1.15):
        hi.sphere((x_, ry, z1 + 0.55), 0.12, "Brass", seg=6)
    for side, x_ in ((-1, a - 0.55), (1, b + 0.55)):  # the curtains, gathered and tied back
        drape(hi, (x_, ry, z1 + 0.5), z0 - 0.6, z0 + (z1 - z0) * 0.42, along_x=True, seed=int(x_ * 10))
    if shutters:  # painted shutters folded back outside, Z-braced, on black hinges
        sw = (b - a) / 2
        for side, x_ in ((-1, a - 0.6 - sw / 2), (1, b + 0.6 + sw / 2)):
            h.box((x_, Y - 0.6, (z0 + z1) / 2), (sw, 0.12, z1 - z0 + 0.2), "BankerGreen")
            for zz in (z0 + 0.4, z1 - 0.4):
                h.box((x_, Y - 0.68, zz), (sw - 0.1, 0.05, 0.22), "Oak")
                h.box((x_ - side * sw * 0.45, Y - 0.62, zz), (0.4, 0.14, 0.12), "Black")
            h.rod((x_ - sw / 2 + 0.1, Y - 0.68, z0 + 0.5), (x_ + sw / 2 - 0.1, Y - 0.68, z1 - 0.5), 0.07, "Oak", seg=4)


# ------------------------------------------------------------------ the lodge: the hall where votes are cast
HALL = {"x0": -15.0, "x1": 15.0, "y0": D, "y1": D + 30.0, "front": 2.0, "wall": 1.0, "eave": 20.9}
HALL_DOOR = (-3.5, 3.5, 0.0, 9.6)  # wide and tall enough for a skeleton (7.7 tall)


def lodge(coll, fr, gl):
    """The lodge on the north side, now a hall you walk into (the user, 2026-11-25: "make it
    enterable ... inside is where the voting will be taking place. So this outside area is just
    for people to chill"). Outside: the stone ground floor and the jettied timber upper floor of
    before, with a door a skeleton fits through. Inside: an oak-floored hall open to its roof
    trusses, panelled walls, a fireplace, two iron chandeliers, wall lanterns, and at the back a
    stage with three framed boards where the maps to vote for will show (only their places: no
    voting is built), under a CHOOSE THE NEXT MAP sign."""
    h = Roll(NAME + "_Lodge")
    hi = Roll(NAME + "_Hall")
    X0, X1, Y, YB = HALL["x0"], HALL["x1"], HALL["y0"], HALL["y1"]
    FT, WT, E = HALL["front"], HALL["wall"], HALL["eave"]
    XI0, XI1, YI0, YI1 = X0 + WT, X1 - WT, Y + FT, YB - WT  # the hall's inside
    door = HALL_DOOR
    win_l, win_r = (-10.0, -6.0, 3.0, 7.6), (6.0, 10.0, 3.0, 7.6)
    up0, up1 = 11.6, 20.6  # the jettied upper floor
    upper = [(wx - 1.4, wx + 1.4, 15.3, 18.7) for wx in (-8.1, 0.0, 8.1)]
    front_ops = [door, win_l, win_r] + upper
    # the shell: the front wall (as thick as the courtyard's), side walls, the back wall
    for a, b, z0, z1 in wall_pieces(XI0, XI1, 0, E, front_ops):
        h.box(((a + b) / 2, Y + FT / 2, (z0 + z1) / 2), (b - a, FT, z1 - z0), "TravertineDark")
    for sx in (-1, 1):
        h.box((sx * (X1 - WT / 2), (Y + YB) / 2, E / 2), (WT, YB - Y, E), "TravertineDark")
    h.box((0, YB - WT / 2, E / 2), (XI1 - XI0, WT, E), "TravertineDark")
    # outside, the ground floor: ashlar like the walls, round the door's stone surround
    wall = ("x", Y, -1, X0, X1)
    surround = (door[0] - 0.9, door[1] + 0.9, 0, 11.0)
    ashlar(h, wall, None, 0, 2.4, [surround], seed=21.0)
    ashlar(h, wall, None, 2.4, 11.0, [surround, win_l, win_r], seed=23.0)
    for sx in (-1, 1):  # the door's jambs and a flat arch of voussoirs over it
        h.box((sx * (door[1] + 0.45), Y - 0.2, door[3] / 2), (0.9, 0.4, door[3]), "Stone", bevel=0.05)
    n_v = 11
    for k in range(n_v):
        a = math.pi * (0.2 + 0.6 * k / (n_v - 1))
        x = -math.cos(a) * (door[1] + 0.6)
        z = door[3] + 0.35 + 0.35 * math.sin(a)
        h.box((x, Y - 0.25, z), (0.7 + (0.25 if k == n_v // 2 else 0.0), 0.5, 1.2 + (0.3 if k == n_v // 2 else 0.0)),
              "Stone" if k != n_v // 2 else "Travertine", ry=-(math.degrees(a) - 90) * 0.6, bevel=0.05)
    h.box((0, Y - 0.6, 0.15), (door[1] - door[0] + 2.6, 1.2, 0.3), "Stone", bevel=0.05)  # the step
    # the doors, shut while there is no vote (the user, 2026-11-25): oak planks, iron straps and
    # studs, ring pulls, and a sign hung on them (LobbyLayout.HallOpen; the collision is the layout's)
    dy = Y + FT / 2
    for sx in (-1, 1):
        for k in range(6):
            x0_ = sx * (0.04 + k * (door[1] - 0.04) / 6)
            x1_ = sx * (0.04 + (k + 1) * (door[1] - 0.04) / 6)
            h.box(((x0_ + x1_) / 2, dy, door[3] / 2), (abs(x1_ - x0_) - 0.05, 0.35, door[3]), ("Oak", "OakLight")[k % 2])
        for zz in (1.5, door[3] - 1.6):
            h.box((sx * door[1] / 2, dy - 0.21, zz), (door[1] - 0.5, 0.08, 0.34), "Black")
            for k in range(5):
                h.sphere((sx * (0.5 + k * (door[1] - 1.0) / 4), dy - 0.26, zz), 0.07, "Black", seg=5)
        h.torus((sx * 0.55, dy - 0.28, 4.6), 0.32, 0.05, "Brass", axis="Y", seg=12, ring=4)
        h.box((sx * 0.55, dy - 0.2, 5.1), (0.3, 0.06, 0.4), "Brass")
    sgn = Matrix.Translation((0, dy - 0.32, 6.8))
    for sx in (-1, 1):
        chain(fr, (sx * 0.9, dy - 0.3, 7.6), (sx * 0.9, dy - 0.3, 8.9))
    obox(h, sgn, (0, 0, 0), (2.6, 0.12, 1.35), "Walnut", bevel=0.04)
    obox(h, sgn, (0, -0.07, 0), (2.4, 0.04, 1.15), "Velvet")
    sign_face("HallClosed", ["THE HALL", "OPENS SOON"], (0, dy - 0.42, 6.8), (0, -1, 0), (0, 0, 1), 2.2, 1.05, "velvet")
    # the jettied upper floor: plaster between oak timbers, its windows open to the hall
    h.box((0, Y - 0.5, up0 - 0.3), (31.0, 1.4, 0.6), "Oak", bevel=0.05)  # the bressummer
    for a, b, z0, z1 in band_pieces(X0 + 0.2, X1 - 0.2, up0, up1, upper):
        h.box(((a + b) / 2, Y - 0.62, (z0 + z1) / 2), (b - a, 0.3, z1 - z0), "Cream")
    for px in (-15.0, -11.2, -5.0, -1.6, 1.6, 5.0, 11.2, 15.0):
        h.box((px, Y - 0.85, (up0 + up1) / 2), (0.55, 0.3, up1 - up0), "Oak")
    for zz in (up0, 13.2, up1):
        h.box((0, Y - 0.86, zz), (30.4, 0.32, 0.45), "Oak")
    for a, b in ((-15.0, -11.2), (11.2, 15.0)):  # braces in the end bays
        for z0 in (up0, 15.2):
            h.rod((a, Y - 0.85, z0 + 0.2), (b, Y - 0.85, z0 + 3.4), 0.18, "Oak", seg=4)
            h.rod((b, Y - 0.85, z0 + 0.2), (a, Y - 0.85, z0 + 3.4), 0.18, "Oak", seg=4)
    # the windows: real glass with diamond leading in oak casements, a deep oak-lined reveal, a sill
    # and curtains on rods inside; shutters folded back outside the ground floor's (the user,
    # 2026-11-25: the windows "even on the inside ... feels so flat")
    for (a, b, z0, z1) in upper:
        window(h, hi, fr, a, b, z0, z1, Y, FT, shutters=False)
        wx = (a + b) / 2
        h.box((wx, Y - 1.05, z0 - 0.15), (b - a + 0.6, 0.5, 0.25), "Oak")
        h.box((wx, Y - 1.02, z1 + 0.15), (b - a + 0.5, 0.35, 0.25), "Oak")
    for (a, b, z0, z1) in (win_l, win_r):
        window(h, hi, fr, a, b, z0, z1, Y, FT, shutters=True)
        wx = (a + b) / 2
        h.box((wx, Y - 0.35, z0 - 0.2), (b - a + 1.0, 0.9, 0.4), "Stone", bevel=0.06)
        h.box((wx, Y - 0.25, z1 + 0.35), (b - a + 0.8, 0.7, 0.7), "Stone", bevel=0.06)
        for sx in (a - 0.3, b + 0.3):
            h.box((sx, Y - 0.2, (z0 + z1) / 2), (0.6, 0.6, z1 - z0), "Stone", bevel=0.05)
        h.box((wx, Y - 0.8, z0 - 0.75), (b - a + 0.4, 1.0, 0.7), "Oak")  # a window box of flowers
        for k in range(6):
            lump(h, (a + 0.4 + k * (b - a - 0.8) / 5, Y - 0.85, z0 - 0.2), 0.45, k + int(wx), colour="Leaf")
            h.sphere((a + 0.3 + k * (b - a - 0.6) / 5, Y - 1.15, z0 - 0.05), 0.16, ("Velvet", "CardYellow", "Paper")[k % 3], seg=6)
    for sx in (-1, 1):  # lanterns either side of the door
        lamp = bracket_lantern(fr, gl, (sx * (door[1] + 1.6), Y - 0.12, 7.6), (0, -1, 0), s=0.8)
        light("Glow", lamp, 18, 1.4, size=(3,))
    # the gables and the roof, open inside to its trusses
    gz0, gz1 = E, E + 9.2
    tri = [(X0 - 0.4, gz0), (X1 + 0.4, gz0), (0, gz1)]
    h.prism(tri, Y - 0.6, Y + 0.6, "Cream")
    h.prism([(X0 + WT, gz0), (X1 - WT, gz0), (0, gz1 - 1.3)], Y + 0.6, Y + FT, "TravertineDark")
    h.prism([(X0, gz0), (X1, gz0), (0, gz1)], YB - WT, YB, "TravertineDark")
    h.box((0, Y - 0.86, gz0), (31.0, 0.35, 0.5), "Oak")
    h.box((0, Y - 0.86, (gz0 + gz1) / 2), (0.5, 0.32, gz1 - gz0 - 0.6), "Oak")
    for sx in (-1, 1):
        h.rod((sx * 7.0, Y - 0.86, gz0 + 0.2), (sx * 2.0, Y - 0.86, gz0 + 6.6), 0.2, "Oak", seg=4)
    gl.box((0, Y - 0.72, gz0 + 3.0), (1.6, 0.1, 2.0), "Cream")  # a small attic window
    h.box((0, Y - 0.9, gz0 + 3.0), (0.12, 0.12, 2.0), "WalnutDark")
    h.box((0, Y - 0.9, gz0 + 3.0), (1.6, 0.12, 0.12), "WalnutDark")
    slope = math.degrees(math.atan2(gz1 - gz0, X1 + 0.4))
    half = math.hypot(X1 + 1.8, gz1 - gz0) / 2
    RL = YB - Y + 1.6  # the roof's length
    for sx in (-1, 1):  # slate courses down each side, the bargeboards, a plank lining underneath
        for k in range(11):
            t = (k + 0.5) / 11
            px = sx * (X1 + 1.8) * (1 - t)
            pz = gz0 - 0.6 + (gz1 - gz0 + 0.6) * t + 0.35
            h.box((px, (Y + YB) / 2, pz), (2 * half / 11 + 0.35, RL, 0.28), "Slate" if k % 2 else "SlateLight", ry=sx * slope, bevel=0.03)
        h.box((sx * (X1 + 1.4) / 2, Y - 1.25, (gz0 + gz1) / 2 + 0.25), (2 * half, 0.35, 0.8), "OakLight", ry=sx * slope)
        h.box((sx * (X1 + 1.4) / 2, YB + 0.85, (gz0 + gz1) / 2 + 0.25), (2 * half, 0.35, 0.8), "OakLight", ry=sx * slope)
        lx = sx * XI1 / 2
        lz = gz0 + (gz1 - gz0) * 0.5 - 0.55
        hi.box((lx, (YI0 + YI1) / 2, lz), (math.hypot(XI1, gz1 - gz0) + 0.2, YI1 - YI0, 0.2), "OakLight", ry=sx * slope)
    h.box((0, (Y + YB) / 2, gz1 + 0.6), (1.0, RL + 0.2, 0.6), "SlateLight")  # ridge
    # the trusses: tie beams across the hall, king posts, rafters, posts down the walls
    TRUSS = [YI0 + 2.5 + k * (YI1 - YI0 - 5.0) / 4 for k in range(5)]
    for ty in TRUSS:
        hi.box((0, ty, E - 0.45), (XI1 - XI0, 0.8, 0.9), "Oak", bevel=0.05)
        hi.box((0, ty, (E + gz1 - 1.2) / 2), (0.7, 0.7, gz1 - 1.2 - E), "Oak")
        for sx in (-1, 1):
            hi.rod((sx * XI1, ty, E), (0, ty, gz1 - 1.1), 0.32, "Oak", seg=4)
            hi.rod((0, ty, E + 2.5), (sx * XI1 * 0.55, ty, E + (gz1 - E) * 0.42), 0.22, "Oak", seg=4)
            if not (sx > 0 and 48.0 < ty < 55.0):  # not through the fireplace
                hi.box((sx * (XI1 - 0.2), ty, (4.3 + E) / 2), (0.4, 0.6, E - 4.3), "Oak")
    # inside the walls: oak panelling to a rail, plaster above
    inner = [(("x", YI0, 1, XI0, XI1), [door, win_l, win_r] + upper), (("x", YI1, -1, XI0, XI1), []),
             (("y", XI0, 1, YI0, YI1), []), (("y", XI1, -1, YI0, YI1), [(48.7, 55.3, 0, 7.8)])]
    for wl, ops in inner:
        wall_band_stacked(hi, wl, 0, 4.0, 0.25, "Walnut", ops)
        wall_band_stacked(hi, wl, 4.0, 4.3, 0.4, "Oak", ops)
        wall_band_stacked(hi, wl, 4.3, E, 0.12, "Cream", ops)
        axis, face, inward, u0, u1 = wl
        for a, b, z0, z1 in wall_pieces(u0, u1, 0.6, 3.4, ops):  # raised panels
            n_p = max(1, int((b - a) / 2.4))
            st = (b - a) / n_p
            for k in range(n_p):
                pa, pb = a + k * st + 0.3, a + (k + 1) * st - 0.3
                if pb - pa < 0.5:
                    continue
                p = wall_point(wl, (pa + pb) / 2, 2.0, 0.3)
                hi.box(tuple(p), (pb - pa, 0.1, 2.6) if axis == "x" else (0.1, pb - pa, 2.6), "WalnutDark")
    # the floor: oak boards with dark joints, a velvet runner up to the stage
    hi.box((0, (YI0 + YI1) / 2, 0.03), (XI1 - XI0, YI1 - YI0, 0.06), "WalnutDark")
    nb = int(XI1 - XI0)
    for k in range(nb):
        x = XI0 + (k + 0.5) * (XI1 - XI0) / nb
        hi.box((x, (YI0 + YI1) / 2, 0.1), ((XI1 - XI0) / nb - 0.06, YI1 - YI0, 0.2), ("Oak", "OakLight", "Oak")[k % 3])
    ST0 = YB - 10.0  # the stage's front
    hi.box((0, (YI0 + 1.5 + ST0 - 1.6) / 2, 0.22), (6.0, ST0 - 1.6 - YI0 - 1.5, 0.04), "Velvet")
    for sx in (-1, 1):
        hi.box((sx * 3.05, (YI0 + 1.5 + ST0 - 1.6) / 2, 0.225), (0.1, ST0 - 1.6 - YI0 - 1.5, 0.05), "Gold")
    # the stage: stone, an oak top, two steps the width of the hall
    hi.box((0, (ST0 + YI1) / 2, 0.5), (XI1 - XI0, YI1 - ST0, 1.0), "TravertineDark")
    hi.box((0, (ST0 + YI1) / 2, 1.1), (XI1 - XI0, YI1 - ST0, 0.2), "Oak")
    hi.box((0, ST0 - 0.06, 1.0), (XI1 - XI0, 0.12, 0.25), "Gold")
    for k, (y0_, top) in enumerate(((ST0 - 1.6, 0.4), (ST0 - 0.8, 0.8))):
        hi.box((0, y0_ + 0.4, top / 2), (XI1 - XI0, 0.8, top), ("Oak", "OakLight")[k])
    # the three boards where the maps to vote for will show, and the sign over them
    back = ("x", YI1, -1, XI0, XI1)
    for u in (-8.2, 0.0, 8.2):
        M = facing(tuple(wall_point(back, u, 7.0, 0.5)), (0, -1, 0))
        chart_frame(hi, hi, M, 6.4, 4.4, back="Ink")
        obox(hi, M, (0, -3.15, 0.15), (2.0, 0.5, 0.12), "Brass")
        light("Lamp", tuple(wall_point(back, u, 11.5, 2.6)), 12, 0.8)
    M = facing(tuple(wall_point(back, 0, 12.4, 0.5)), (0, -1, 0))
    obox(hi, M, (0, 0, 0), (13.2, 1.9, 0.3), "Walnut", bevel=0.06)
    obox(hi, M, (0, 0, 0.12), (12.8, 1.5, 0.12), "GoldDark")
    obox(hi, M, (0, 0, 0.2), (12.4, 1.2, 0.06), "Velvet")
    sign_face("VoteSign", ["CHOOSE THE NEXT MAP"], tuple(M @ Vector((0, 0, 0.24))), (0, -1, 0), (0, 0, 1), 12.0, 1.1, "velvet")
    for sx in (-1, 1):  # velvet drapes either side of the stage, a pelmet over it
        for k in range(4):
            hi.cyl((sx * (XI1 - 0.5 - k * 0.42), YI1 - 0.6 - 0.2 * (k % 2), (1.2 + 17.5) / 2), 0.32, 17.5 - 1.2, "Velvet", seg=8)
        hi.box((sx * (XI1 - 1.4), YI1 - 1.0, 8.0), (0.2, 0.2, 0.2), "Gold")
    hi.box((0, YI1 - 0.9, 17.9), (XI1 - XI0, 0.6, 1.0), "Velvet")
    hi.box((0, YI1 - 1.22, 17.4), (XI1 - XI0, 0.06, 0.12), "Gold")
    # the fireplace on the east wall (the user, 2026-11-25: "that fireplace, you can definitely put
    # more details"): a stone surround with an arch of voussoirs, a firebox of brick in courses,
    # iron firedogs with logs burning on them, a slate hearth and a brass fender, an oak mantel on
    # corbels with candlesticks, a clock, a skull and a little stack of doubloons, a painting of
    # the moon over it, fire irons and a log basket either side; the chimney stack outside
    fy = 52.0

    def F(d, y, z):  # d out of the wall into the hall
        return (XI1 - d, fy + y, z)
    for sy in (-1, 1):  # the surround's pillars, in courses of stone
        hi.box(F(0.75, sy * 2.5, 0.2), (1.5, 1.6, 0.4), "TravertineDark", bevel=0.05)
        for k in range(5):
            z0 = 0.4 + k * 0.84
            hi.box(F(0.7, sy * 2.5, z0 + 0.4), (1.4 - 0.08 * (k % 2), 1.4 - 0.1 * (k % 2), 0.78),
                   ("Stone", "Travertine")[k % 2], bevel=0.07)
    for k in range(3):  # over the arch, in courses too
        hi.box(F(0.7, 0, 4.75 + k * 0.82 + 0.4), (1.4, 6.4 - 0.15 * (k % 2), 0.76), ("Travertine", "Stone", "Travertine")[k], bevel=0.07)
    AR = (1.95 ** 2 + 0.55 ** 2) / (2 * 0.55)  # the arch's circle: through the jambs' tops, 0.55 higher in the middle
    AZ = 4.6 - AR
    half = math.degrees(math.asin(1.95 / AR))
    for k in range(9):  # the arch's voussoirs, a keystone in the middle
        th = math.radians(-half + 2 * half * k / 8)
        key = k == 4
        rr = AR + 0.45
        hi.box(F(0.75, rr * math.sin(th), AZ + rr * math.cos(th)), (1.5, 0.62 if key else 0.5, 1.2 if key else 0.9),
               "Travertine" if key else "TravertineDark", rx=-math.degrees(th), bevel=0.04)
    # the firebox: brick in courses with dark mortar behind, sides splayed
    hi.box(F(0.08, 0, 2.3), (0.16, 3.6, 4.6), "BrickDark")
    for row in range(11):
        z0 = 0.05 + row * 0.42
        off = 0.45 if row % 2 else 0.0
        y = -1.8 - off
        while y < 1.8:
            ya, yb = max(y, -1.8), min(y + 0.9, 1.8)
            if yb - ya > 0.15:
                hi.box(F(0.2, (ya + yb) / 2, z0 + 0.18), (0.1, yb - ya - 0.06, 0.36), "Brick")
            y += 0.9
    for sy in (-1, 1):
        hi.box(F(0.75, sy * 1.62, 2.1), (1.2, 0.2, 4.2), "BrickDark", rz=sy * 14)
    hi.box(F(0.75, 0, 0.06), (1.3, 3.4, 0.12), "Black")  # ash
    gl.box(F(0.8, 0, 0.2), (0.9, 2.6, 0.18), "Cream")  # the bed of embers
    for sy in (-1, 1):  # the firedogs: iron legs, a bar back to the wall, brass knobs
        hi.rod(F(1.25, sy * 1.15, 0.0), F(1.25, sy * 1.15, 1.1), 0.07, "Black", seg=5)
        hi.rod(F(1.25, sy * 1.15, 0.5), F(0.3, sy * 1.15, 0.5), 0.06, "Black", seg=5)
        hi.sphere(F(1.25, sy * 1.15, 1.2), 0.13, "Brass", seg=8)
        for dy in (-0.2, 0.2):
            hi.rod(F(1.25, sy * 1.15, 0.1), F(1.4, sy * 1.15 + dy, 0.0), 0.05, "Black", seg=4)
    for k, (d, z, rz) in enumerate(((0.95, 0.72, 4), (0.65, 0.72, -6), (0.8, 1.05, 10))):  # logs, burning
        hi.cyl(F(d, 0, z), 0.2, 2.6, ("WalnutDark", "Walnut", "WalnutDark")[k], seg=7, axis="Y", rz=rz)
    for k, (y, hgt, w) in enumerate(((-0.75, 1.3, 0.42), (0.0, 1.8, 0.5), (0.7, 1.2, 0.4), (-0.35, 0.9, 0.3), (0.38, 1.0, 0.32))):
        c_ = F(0.8 + 0.1 * (k % 2), y, 0.9)  # the flames: rounded tongues of fire
        lathe(gl, c_, [(0.0, 0.0), (w * 0.8, 0.08), (w, hgt * 0.25), (w * 0.7, hgt * 0.55), (w * 0.3, hgt * 0.82), (0.0, hgt)], "Cream", seg=8)
    light("Glow", F(1.2, 0, 1.4), 20, 1.6, size=(4.5,))
    # the hearth and its fender
    hi.box(F(2.0, 0, 0.12), (1.3, 7.0, 0.24), "Slate", bevel=0.04)
    hi.rod(F(2.45, -3.2, 0.62), F(2.45, 3.2, 0.62), 0.06, "Brass", seg=6)
    for y in (-3.2, -1.6, 0.0, 1.6, 3.2):
        hi.rod(F(2.45, y, 0.24), F(2.45, y, 0.62), 0.04, "Brass", seg=4)
    # the mantel: an oak shelf on carved corbels, a moulding under it
    hi.box(F(1.0, 0, 7.55), (2.0, 7.4, 0.35), "Oak", bevel=0.06)
    hi.box(F(0.85, 0, 7.25), (1.6, 6.8, 0.25), "OakLight", bevel=0.04)
    for sy in (-1, 1):
        for k in range(4):
            hi.box(F(0.4 + 0.2 * k, sy * 3.0, 6.95 - 0.2 * k), (0.25, 0.5, 0.25 + 0.2 * k), "Oak")
    top = 7.72
    for sy in (-1, 1):  # brass candlesticks with lit candles
        p = F(1.0, sy * 3.0, top)
        hi.cyl((p[0], p[1], top + 0.06), 0.28, 0.12, "Brass", seg=10)
        hi.cyl((p[0], p[1], top + 0.5), 0.07, 0.8, "Brass", seg=6)
        hi.cyl((p[0], p[1], top + 0.95), 0.15, 0.1, "Brass", seg=8)
        hi.cyl((p[0], p[1], top + 1.4), 0.09, 0.8, "Paper", seg=8)
        gl.cyl((p[0], p[1], top + 1.95), 0.06, 0.25, "Cream", seg=6, r2=0.01)
    ck = F(1.0, -1.6, top + 0.75)  # the clock
    hi.box(ck, (0.6, 1.2, 1.5), "Walnut", bevel=0.06)
    hi.cyl((ck[0] - 0.31, ck[1], ck[2] + 0.2), 0.42, 0.04, "Paper", seg=16, axis="X")
    hi.rod((ck[0] - 0.34, ck[1], ck[2] + 0.2), (ck[0] - 0.34, ck[1], ck[2] + 0.5), 0.025, "Black", seg=4)
    hi.rod((ck[0] - 0.34, ck[1], ck[2] + 0.2), (ck[0] - 0.34, ck[1] + 0.22, ck[2] + 0.3), 0.025, "Black", seg=4)
    hi.skull(F(1.0, 1.2, top + 0.42), 0.85, "Ivory", rz=90, detail="lo")
    for k in range(4):  # a little stack of doubloons
        doubloon(hi, Matrix.Translation(F(1.1, 2.2 + 0.05 * (k % 2), top + 0.06 + 0.1 * k)), r=0.32, detail="lo")
    # the painting over it: the moon over the hills, in a gilt frame
    M = facing(F(0.95, 0, 12.6), (-1, 0, 0))
    paint = chart_frame(hi, hi, M, 4.4, 3.2, back="Ink")
    crescent(hi, paint @ Matrix.Translation((0.6, 0.45, 0.04)), 0.75, 0.06, "Paper")
    hi.blade([(-2.2, -1.6), (2.2, -1.6), (2.2, -0.7), (1.2, -0.35), (0.2, -0.8), (-0.9, -0.3), (-2.2, -0.9)], 0.06, "LeafDark",
             paint @ Matrix.Translation((0, 0, 0.04)))
    for k in range(6):
        hi.sphere(tuple(paint @ Vector((-1.8 + 0.55 * k, 1.1 - 0.25 * (k % 3), 0.05))), 0.05, "Paper", seg=4)
    hi.box(F(0.45, 0, (7.8 + E) / 2), (0.9, 5.6, E - 7.8), "Cream")  # the chimney breast
    for sy in (-1, 1):
        hi.box(F(0.95, sy * 2.75, (7.8 + E) / 2), (0.12, 0.25, E - 7.8), "Oak")
    # the fire irons on their stand, and a basket of logs
    st = F(1.2, 4.3, 0)
    hi.cyl((st[0], st[1], 0.08), 0.35, 0.16, "Black", seg=10)
    hi.rod((st[0], st[1], 0.1), (st[0], st[1], 3.0), 0.05, "Black", seg=5)
    hi.sphere((st[0], st[1], 3.05), 0.1, "Brass", seg=6)
    for dy, dd in ((0.18, 0.0), (-0.12, 0.15), (0.0, -0.18)):
        hi.rod((st[0] + dd, st[1] + dy, 0.35), (st[0] + dd * 0.4, st[1] + dy * 0.4, 2.7), 0.035, "Black", seg=4)
        hi.sphere((st[0] + dd * 0.4, st[1] + dy * 0.4, 2.75), 0.07, "Brass", seg=5)
    lb = F(1.3, -4.6, 0)
    for k in range(4):
        for sx in (-0.7, 0.7):
            hi.rod((lb[0] + sx, lb[1] - 0.7 + 0.47 * k, 0.0), (lb[0] + sx, lb[1] - 0.7 + 0.47 * k, 1.0), 0.04, "Black", seg=4)
    hi.box((lb[0], lb[1], 0.15), (1.5, 1.5, 0.1), "Black")
    for k in range(6):
        hi.cyl((lb[0] + (-0.4 + 0.4 * (k % 3)), lb[1], 0.45 + 0.35 * (k // 3)), 0.2, 1.5, ("Walnut", "WalnutDark")[k % 2], seg=6, axis="Y")
    h.box((X1 + 1.3, fy, (gz1 + 3.0) / 2), (2.6, 2.6, gz1 + 3.0), "Brick")
    h.box((X1 + 1.3, fy, gz1 + 3.3), (3.0, 3.0, 0.5), "Stone")
    for sx in (-0.5, 0.5):  # chimney pots
        h.cyl((X1 + 1.3 + sx, fy, gz1 + 4.1), 0.35, 1.2, "Terracotta", seg=8, r2=0.28)
    # light: two iron chandeliers on chains from the tie beams, lanterns down the side walls
    for cy in (TRUSS[1], TRUSS[3]):
        cz = 13.8
        hi.torus((0, cy, cz), 3.0, 0.12, "Black", axis="Z", seg=24, ring=4)
        hi.torus((0, cy, cz + 0.6), 2.2, 0.08, "Black", axis="Z", seg=20, ring=4)
        for k in range(4):
            a = math.pi / 2 * k + math.pi / 4
            chain(hi, (2.9 * math.cos(a), cy + 2.9 * math.sin(a), cz + 0.1), (0, cy, cz + 3.0))
        chain(hi, (0, cy, cz + 3.0), (0, cy, E - 0.9))
        for k in range(8):
            a = 2 * math.pi * k / 8
            p = Vector((3.0 * math.cos(a), cy + 3.0 * math.sin(a), cz + 0.15))
            hi.cyl(tuple(p + Vector((0, 0, 0.1))), 0.2, 0.12, "Brass", seg=8)
            hi.cyl(tuple(p + Vector((0, 0, 0.55))), 0.12, 0.8, "Paper", seg=8)
            gl.cyl(tuple(p + Vector((0, 0, 1.1))), 0.08, 0.3, "Cream", seg=6, r2=0.01)
        light("Glow", (0, cy, cz + 1.0), 30, 1.6, size=(7,))
    for sx in (-1, 1):
        for ly in (TRUSS[0] + 2.0, TRUSS[2], TRUSS[4] - 2.0):
            if sx > 0 and abs(ly - fy) < 4.0:
                continue
            lamp = bracket_lantern(fr, gl, (sx * (XI1 - 0.12), ly, 9.2), (-sx, 0, 0), s=0.8)
            light("Glow", lamp, 18, 1.2, size=(3,))
    return [h, hi]


# ------------------------------------------------------------------ planters (no benches: the user puts in Roblox's own)
def urn(m, x, y, s=1.0):
    lathe(m, (x, y, 0), [(1.1 * s, 0), (1.15 * s, 0.35 * s), (0.7 * s, 0.6 * s), (0.6 * s, 1.1 * s), (1.0 * s, 1.5 * s),
                         (1.45 * s, 2.6 * s), (1.6 * s, 2.9 * s), (1.5 * s, 3.05 * s), (0, 3.05 * s)], "Stone", seg=16)
    for k in range(7):
        a = k * 2.4
        rr = 0.7 * s * (k > 0)
        lump(m, (x + rr * math.cos(a), y + rr * math.sin(a), 3.4 * s + 0.4 * (k == 0)), 0.9 * s, k + int(x * 3),
             colour="Leaf" if k % 2 else "LeafDark")


def corner_bed(m, sx, sy):
    """A stone-edged flower bed in a corner of the courtyard."""
    L = 9.0
    x0, y0 = sx * (W - 0.1), sy * (D - 0.1)
    for along in ("x", "y"):
        if along == "x":
            cx, cy, s = x0 - sx * L / 2, y0 - sy * 3.2, (L, 0.6, 1.2)
        else:
            cx, cy, s = x0 - sx * 3.2, y0 - sy * L / 2, (0.6, L, 1.2)
        m.box((cx, cy, 0.6), s, "Stone", bevel=0.08)
    m.box((x0 - sx * 1.6, y0 - sy * L / 2 + sy * 1.6, 0.4), (3.0, L - 3.2, 0.6), "CoirDark")
    m.box((x0 - sx * L / 2 + sx * 1.6, y0 - sy * 1.6, 0.4), (L - 3.2, 3.0, 0.6), "CoirDark")
    for k in range(14):
        t = k / 13
        if k % 2:
            p = (x0 - sx * (1.4 + 0.6 * rnd(k, 0, 1.0)), y0 - sy * (1.0 + t * (L - 2)), 1.2)
        else:
            p = (x0 - sx * (1.0 + t * (L - 2)), y0 - sy * (1.4 + 0.6 * rnd(k, 1, 1.0)), 1.2)
        lump(m, p, 0.9 + 0.5 * rnd(k, 2, 1.0), k + sx * 3 + sy * 7, colour="Leaf" if k % 3 else "LeafDark")
        m.sphere((p[0] + 0.3, p[1] - 0.2, p[2] + 0.9), 0.18, ("Velvet", "CardYellow", "Paper", "Amethyst")[k % 4], seg=6)


def props(coll):
    m = Roll(NAME + "_Props")
    urn(m, -GATE_W - 6.0, -D + 2.6)
    urn(m, GATE_W + 6.0, -D + 2.6)
    for sx in (-1, 1):
        for sy in (-1, 1):
            corner_bed(m, sx, sy)
    return [m]


# ------------------------------------------------------------------ the doubloon
def doubloon(m, M, r=1.0, detail="hi"):
    """Skullduggery's coin: a gold doubloon, a beaded rim, the game's skull over crossed bones on
    the front (+Z of M), a crescent moon and stars on the back. r: its radius."""
    S = M @ Matrix.Diagonal((r, r, r, 1))
    th = 0.09
    t = bmesh.new()
    prof = [(0, -0.06), (0.84, -0.06), (0.86, -th), (0.97, -th), (1.0, -0.07), (1.0, 0.07), (0.97, th), (0.86, th),
            (0.84, 0.06), (0, 0.06)]
    seg = 48 if detail == "hi" else 24
    rings = []
    for rr, z in prof:
        if rr < 1e-4:
            rings.append([t.verts.new((0, 0, z))])
        else:
            rings.append([t.verts.new((rr * math.cos(2 * math.pi * k / seg), rr * math.sin(2 * math.pi * k / seg), z))
                          for k in range(seg)])
    for a, b in zip(rings, rings[1:]):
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
    m._commit(t, "Gold", S)
    # milled edge: little ridges round the rim
    for k in range(60 if detail == "hi" else 0):
        a = 2 * math.pi * k / 60
        m.box(tuple(S @ Vector((1.0 * math.cos(a), 1.0 * math.sin(a), 0))), (0.03 * r, 0.05 * r, 0.12 * r), "GoldDark",
              rz=math.degrees(a) + math.degrees(math.atan2(M[1][0], M[0][0])) * 0)
    # beads on both faces
    nb = 40 if detail == "hi" else 24
    for face in (1, -1):
        for k in range(nb):
            a = 2 * math.pi * k / nb
            m.sphere(tuple(S @ Vector((0.76 * math.cos(a), 0.76 * math.sin(a), face * 0.06))), 0.035 * r, "Gold", seg=6)
    # the front: crossed bones, then the skull over them
    n = (M.to_3x3() @ Vector((0, 0, 1))).normalized()
    for sgn in (-1, 1):
        a = S @ Vector((-0.5 * sgn, -0.5, 0.085))
        b = S @ Vector((0.5 * sgn, 0.28, 0.085))
        d = (b - a)
        bone(m, a, b, r=0.075 * r, colour="Gold", side=tuple(n.cross(d)))
    t = bmesh.new()
    t.from_mesh(skull_source("hi" if detail == "hi" else "lo"))
    bmesh.ops.transform(t, matrix=Matrix.Rotation(math.radians(-90), 4, "X"), verts=t.verts)
    zs = [v.co.z for v in t.verts]
    z0, z1 = min(zs), max(zs)
    k = 0.2 / (z1 - z0)  # flattened into a relief 0.2 deep
    bmesh.ops.transform(t, matrix=Matrix.Translation((0, 0.06, 0.05)) @ Matrix.Diagonal((0.8, 0.8, k, 1))
                        @ Matrix.Translation((0, 0, -z0)), verts=t.verts)
    bmesh.ops.transform(t, matrix=S, verts=t.verts)
    uv = t.loops.layers.uv.get("UVMap") or t.loops.layers.uv.new("UVMap")
    ub, us = uv_of("Gold"), uv_of("GoldDark")
    for f in t.faces:
        u = us if f.material_index == 1 else ub
        f.material_index = 0
        for l in f.loops:
            l[uv].uv = u
    if isinstance(m, Roll):
        m.tris += len(t.faces) * 2
    t.to_mesh(m._scratch)
    t.free()
    m.bm.from_mesh(m._scratch)
    # the back: a crescent moon and three stars
    B = S @ Matrix.Translation((0, 0, -0.075)) @ Matrix.Rotation(math.pi, 4, "Y")
    crescent(m, B @ Matrix.Translation((-0.1, 0.0, 0.01)), 0.42, 0.07, "Gold")
    for (sx, sy, sr) in ((0.32, 0.3, 0.16), (0.42, -0.1, 0.11), (0.16, -0.42, 0.09)):
        star4(m, B @ Matrix.Translation((sx, sy, 0.01)), sr, "Gold", th=0.07, points=5)


# ------------------------------------------------------------------ the stall
def stall(coll, fr, gl):
    s = Roll(NAME + "_Stall")
    g = Roll(NAME + "_StallGoods")
    X0 = STALL["x0"]  # the front posts
    Y0, Y1 = STALL["y0"], STALL["y1"]
    XB = W - 0.6  # the back panel, just off the wall
    CF, CB, CT = X0 + 0.6, X0 + 2.6, 3.6  # the counter: front face, back, top
    YM = (Y0 + Y1) / 2
    # the keeper's deck behind the counter
    s.box(((CB + XB) / 2, YM, 0.2), (XB - CB, Y1 - Y0, 0.4), "Oak")
    for k in range(int((Y1 - Y0) / 0.8)):
        s.box(((CB + XB) / 2, Y0 + 0.4 + k * 0.8, 0.41), (XB - CB - 0.1, 0.05, 0.02), "WalnutDark")
    # posts: square oak with chamfers, stone pads, carved brackets under the front beam
    FT, BT = 11.6, 14.0
    for (px, top) in ((X0, FT), (XB - 0.4, BT)):
        for py in (Y0, Y1):
            s.box((px, py, 0.3), (1.2, 1.2, 0.6), "Stone", bevel=0.08)
            s.box((px, py, (0.6 + top) / 2), (0.7, 0.7, top - 0.6), "Oak", bevel=0.1)
            s.box((px, py, top - 0.2), (0.9, 0.9, 0.4), "OakLight", bevel=0.06)
    for py, d in ((Y0, 1), (Y1, -1)):
        for k in range(6):  # a curved bracket from post to beam
            a0, a1 = k / 6 * math.pi / 2, (k + 1) / 6 * math.pi / 2
            p0 = (X0, py + d * (2.0 - 2.0 * math.cos(a0)), FT - 2.0 + 2.0 * math.sin(a0) - 0.4)
            p1 = (X0, py + d * (2.0 - 2.0 * math.cos(a1)), FT - 2.0 + 2.0 * math.sin(a1) - 0.4)
            s.rod(p0, p1, 0.2, "Oak", seg=6)
    s.box((X0, YM, FT - 0.1), (0.8, Y1 - Y0 + 1.2, 0.7), "Oak", bevel=0.06)  # front beam
    s.box((XB - 0.4, YM, BT - 0.1), (0.8, Y1 - Y0 + 1.2, 0.7), "Oak", bevel=0.06)  # back beam
    for py in (Y0, Y1):  # side rails
        s.rod((X0, py, FT - 0.4), (XB - 0.4, py, BT - 0.4), 0.25, "Oak", seg=6)
    # the counter: oak planks, a red painted band with a gold doubloon, a thick walnut top
    s.box(((CF + CB) / 2, YM, CT / 2), (CB - CF - 0.2, Y1 - Y0 - 0.8, CT), "Walnut")
    for k in range(int((Y1 - Y0 - 0.8) / 0.55)):
        y = Y0 + 0.4 + 0.275 + k * 0.55
        s.box((CF, y, 1.6), (0.18, 0.5, 3.0), ("Oak", "OakLight")[k % 2])
    s.box((CF - 0.1, YM, 0.25), (0.3, Y1 - Y0 - 0.6, 0.5), "WalnutDark")  # kick board
    s.box((CF - 0.12, YM, 2.25), (0.14, Y1 - Y0 - 0.9, 1.0), "Velvet")  # painted band
    for zz in (1.72, 2.78):
        s.box((CF - 0.16, YM, zz), (0.1, Y1 - Y0 - 0.9, 0.08), "Gold")
    for y in (YM - 4.5, YM + 4.5):
        g.box((CF - 0.2, y, 2.25), (0.06, 0.5, 0.5), "Gold", rx=45)  # little gilt diamonds on the band
    doubloon(g, Matrix.Translation((CF - 0.3, YM, 2.25)) @ facing((0, 0, 0), (-1, 0, 0)), r=0.95, detail="lo")
    s.box(((CF + CB) / 2 - 0.15, YM, CT + 0.18), (CB - CF + 0.7, Y1 - Y0 - 0.2, 0.36), "Walnut", bevel=0.08)
    s.box(((CF + CB) / 2 - 0.15, YM, CT - 0.05), (CB - CF + 0.5, Y1 - Y0 - 0.4, 0.12), "WalnutDark")
    # low side boards and the back panel
    for py in (Y0, Y1):
        s.box(((CB + XB) / 2, py, 2.2), (XB - CB, 0.3, 3.6), "OakLight")
        s.box(((CB + XB) / 2, py, 4.05), (XB - CB + 0.2, 0.45, 0.2), "Oak")
    for k in range(int((Y1 - Y0) / 0.6)):
        s.box((XB + 0.05, Y0 + 0.3 + k * 0.6, (0.4 + BT) / 2), (0.25, 0.56, BT - 0.4), ("Oak", "OakLight", "Oak")[k % 3])
    # the awning: striped canvas sloping down from the back beam over the front, scalloped edge
    stripes = 11
    sw = (Y1 - Y0 + 1.6) / stripes
    xa, za = XB - 0.2, BT + 0.35
    xf, zf = X0 - 1.6, FT - 0.25
    ang = math.degrees(math.atan2(za - zf, xa - xf))
    Lc = math.hypot(xa - xf, za - zf)
    for k in range(stripes):
        y = Y0 - 0.8 + sw * (k + 0.5)
        col = "Velvet" if k % 2 == 0 else "Paper"
        s.box(((xa + xf) / 2, y, (za + zf) / 2), (Lc, sw, 0.12), col, ry=-ang)
        # the valance: a hanging scallop under each stripe, front and back faces
        pts = [(-sw / 2, 0)] + [((sw / 2) * math.cos(math.pi - math.pi * j / 8), -0.5 - 0.55 * math.sin(math.pi * j / 8))
                                for j in range(9)] + [(sw / 2, 0)]
        pts = [(x, z) for x, z in pts]
        M = Matrix.Translation((xf - 0.02, y, zf + 0.05)) @ Matrix.Rotation(math.radians(90), 4, "Y") @ Matrix.Rotation(math.radians(-90), 4, "Z")
        s.blade([(x, z) for x, z in pts], 0.08, col, Matrix.Translation((xf - 0.03, y, zf + 0.02)) @ facing((0, 0, 0), (-1, 0, 0)))
    for py, d in ((Y0 - 0.8, -1), (Y1 + 0.8, 1)):  # side valances along the slope
        for k in range(8):
            t0 = (k + 0.5) / 8
            p = Vector((xf + (xa - xf) * t0, py, zf + (za - zf) * t0 - 0.05))
            col = "Velvet" if k % 2 == 0 else "Paper"
            seglen = Lc / 8
            pts = [(-seglen / 2, 0)] + [((seglen / 2) * math.cos(math.pi - math.pi * j / 8), -0.4 - 0.45 * math.sin(math.pi * j / 8))
                                        for j in range(9)] + [(seglen / 2, 0)]
            Mv = Matrix.Translation(p) @ facing((0, 0, 0), (0, d, 0)) @ Matrix.Rotation(math.radians(-ang * d), 4, "Z")
            s.blade(pts, 0.08, col, Mv)
    s.box((xf, YM, zf - 0.02), (0.18, Y1 - Y0 + 1.7, 0.18), "Gold")  # a gilt rod along the front edge
    # the hanging sign: walnut board, gilt rim, velvet field, a doubloon at each end
    sy0, sy1, sz0, sz1 = YM - 3.6, YM + 3.6, 8.7, 10.6
    sx = X0 - 0.55
    for yy in (sy0 + 0.6, sy1 - 0.6):
        chain(fr, (sx, yy, sz1 + 0.05), (sx, yy, FT - 0.45))
    s.box((sx, YM, (sz0 + sz1) / 2), (0.3, sy1 - sy0, sz1 - sz0), "Walnut", bevel=0.08)
    s.box((sx - 0.12, YM, (sz0 + sz1) / 2), (0.1, sy1 - sy0 - 0.3, sz1 - sz0 - 0.3), "Gold")
    s.box((sx - 0.15, YM, (sz0 + sz1) / 2), (0.1, sy1 - sy0 - 0.6, sz1 - sz0 - 0.6), "Velvet")
    for yy in (sy0 + 0.95, sy1 - 0.95):
        doubloon(g, Matrix.Translation((sx - 0.22, yy, (sz0 + sz1) / 2)) @ facing((0, 0, 0), (-1, 0, 0)), r=0.62, detail="lo")
        doubloon(g, Matrix.Translation((sx + 0.22, yy, (sz0 + sz1) / 2)) @ facing((0, 0, 0), (1, 0, 0)), r=0.62, detail="lo")
    sign_face("StallSign", ["SHOP"], (sx - 0.21, YM, (sz0 + sz1) / 2), (-1, 0, 0), (0, 0, 1), 4.6, 1.3, "velvet")
    sign_face("StallSignBack", ["SHOP"], (sx + 0.16, YM, (sz0 + sz1) / 2), (1, 0, 0), (0, 0, 1), 4.6, 1.3, "velvet")
    # lanterns on the front posts, one hanging inside
    for py in (Y0, Y1):
        lamp = bracket_lantern(fr, gl, (X0 - 0.36, py, 8.4), (-1, 0, 0), s=0.75)
        light("Glow", lamp, 18, 1.5, size=(3,))
    lantern(fr, gl, (XB - 3.0, YM, 9.0), s=0.8)
    chain(fr, (XB - 3.0, YM, 9.0 + 1.8), (XB - 3.0, YM, BT - 0.6))
    light("Lamp", (XB - 3.0, YM, 9.6), 14, 1.0)
    for yy in (Y0 + 3.5, Y1 - 3.5):  # warm light over the counter from under the awning
        light("Lamp", (X0 + 0.6, yy, 9.8), 14, 1.1)
    # --- the goods
    # on the counter: an open chest of doubloons, coin stacks, a brass scale, a ledger, a bell
    cx, cy, cz = CF + 1.1, Y0 + 2.6, CT + 0.36
    R = Matrix.Translation((cx, cy, cz)) @ Matrix.Rotation(math.radians(-90), 4, "Z")
    obox(g, R, (0, 0, 0.5), (2.2, 1.3, 1.0), "Oak", bevel=0.05)
    for zz in (0.12, 0.88):
        obox(g, R, (0, 0, zz), (2.26, 1.36, 0.12), "Black")
    obox(g, R, (0, 0, 0.5), (0.3, 1.38, 0.3), "Gold")  # the lock plate
    lid = R @ Matrix.Translation((0, 0.65, 1.0)) @ Matrix.Rotation(math.radians(-105), 4, "X")
    obox(g, lid, (0, -0.65, 0.12), (2.2, 1.3, 0.24), "Oak", bevel=0.05)
    obox(g, lid, (0, -0.65, 0.26), (2.26, 0.12, 0.06), "Black")
    for k in range(26):  # the heap of coins, spilling a little
        a = k * 2.4
        rr = 0.75 * math.sqrt(k / 26)
        p = R @ Vector((rr * 1.3 * math.cos(a), rr * 0.7 * math.sin(a), 1.02 + 0.22 * (1 - rr / 0.75)))
        g.cyl(tuple(p), 0.22, 0.05, "Gold", seg=10)
    for k, (dx, dy) in enumerate(((0.0, -1.6), (0.35, -1.95), (-0.3, -2.0))):
        for j in range(4 + k * 2):
            g.cyl((cx + dx, cy + 1.5 + dy * -1 + 0.6, CT + 0.39 + j * 0.06), 0.2, 0.05, "Gold" if j % 2 else "GoldDark", seg=10)
    bx, by = CF + 1.0, YM + 3.4  # the balance scale
    g.cyl((bx, by, CT + 0.45), 0.4, 0.15, "Brass", seg=12)
    g.rod((bx, by, CT + 0.5), (bx, by, CT + 2.0), 0.05, "Brass", seg=6)
    g.rod((bx, by - 0.9, CT + 1.9), (bx, by + 0.9, CT + 1.9), 0.04, "Brass", seg=6)
    for sgn in (-1, 1):
        for k in range(3):
            a = 2 * math.pi * k / 3
            g.rod((bx, by + sgn * 0.9, CT + 1.9), (bx + 0.3 * math.cos(a), by + sgn * 0.9 + 0.3 * math.sin(a), CT + 1.05), 0.012, "Brass", seg=3)
        lathe(g, (bx, by + sgn * 0.9, CT + 0.95), [(0.05, 0), (0.38, 0.08), (0.4, 0.14), (0, 0.1)], "Brass", seg=12)
    g.cyl((bx, by - 0.9, CT + 1.13), 0.2, 0.05, "Gold", seg=10)
    lx, ly = CF + 1.2, YM + 5.8  # the ledger and quill
    g.box((lx, ly, CT + 0.48), (1.4, 1.9, 0.2), "CardRed", rz=8)
    g.box((lx + 0.05, ly, CT + 0.6), (1.3, 1.8, 0.06), "Paper", rz=8)
    g.rod((lx - 0.3, ly + 0.3, CT + 0.65), (lx + 0.5, ly + 1.4, CT + 1.6), 0.03, "Paper", seg=4)
    g.blade(leaf_outline(1.0, 0.25), 0.03, "Paper", Matrix.Translation((lx + 0.1, ly + 0.85, CT + 1.1)) @ Matrix.Rotation(math.radians(55), 4, "Y"))
    g.cyl((CF + 1.0, Y1 - 1.6, CT + 0.42), 0.3, 0.12, "Black", seg=10)  # a counter bell
    lathe(g, (CF + 1.0, Y1 - 1.6, CT + 0.48), [(0.28, 0), (0.25, 0.15), (0.12, 0.3), (0, 0.32)], "Brass", seg=12)
    # shelves on the back panel: hats on stands, hat boxes, jars of coins, folded cloth
    for zs in (4.8, 7.5, 10.2):
        g.box((XB - 0.75, YM, zs), (1.5, Y1 - Y0 - 1.2, 0.18), "Walnut")
        for yy in (Y0 + 1.5, YM, Y1 - 1.5):
            g.box((XB - 0.3, yy, zs - 0.5), (0.5, 0.18, 0.8), "WalnutDark")
    def hat_stand(x, y, z):
        lathe(g, (x, y, z), [(0.3, 0), (0.3, 0.06), (0.06, 0.12), (0.05, 0.75), (0.25, 0.85), (0, 0.9)], "Walnut", seg=10)
        return z + 0.9
    sh = 4.89
    top = hat_stand(XB - 0.8, Y0 + 2.0, sh)  # a top hat
    g.cyl((XB - 0.8, Y0 + 2.0, top + 0.04), 0.62, 0.06, "Black", seg=16)
    g.cyl((XB - 0.8, Y0 + 2.0, top + 0.6), 0.38, 1.1, "Black", seg=14, r2=0.42)
    g.cyl((XB - 0.8, Y0 + 2.0, top + 0.22), 0.4, 0.2, "Velvet", seg=14)
    top = hat_stand(XB - 0.8, Y0 + 4.6, sh)  # a tricorn with gilt trim
    for k in range(3):
        a = 2 * math.pi * k / 3 + 0.5
        g.rod((XB - 0.8 + 0.55 * math.cos(a), Y0 + 4.6 + 0.55 * math.sin(a), top + 0.1),
              (XB - 0.8 + 0.55 * math.cos(a + 2.094), Y0 + 4.6 + 0.55 * math.sin(a + 2.094), top + 0.1), 0.12, "Black", seg=6)
        g.rod((XB - 0.8 + 0.6 * math.cos(a), Y0 + 4.6 + 0.6 * math.sin(a), top + 0.22),
              (XB - 0.8 + 0.6 * math.cos(a + 2.094), Y0 + 4.6 + 0.6 * math.sin(a + 2.094), top + 0.22), 0.04, "Gold", seg=4)
    g.sphere((XB - 0.8, Y0 + 4.6, top + 0.15), 0.4, "Black", seg=12, sz=0.8)
    top = hat_stand(XB - 0.8, YM + 1.0, sh)  # a bowler
    g.cyl((XB - 0.8, YM + 1.0, top + 0.03), 0.55, 0.05, "WalnutDark", seg=16)
    g.sphere((XB - 0.8, YM + 1.0, top + 0.06), 0.38, "WalnutDark", seg=12, sz=1.0)
    for k, yy in enumerate((YM + 3.6, YM + 5.2, Y1 - 2.0)):  # striped hat boxes
        h = 0.9 + 0.3 * (k % 2)
        g.cyl((XB - 0.8, yy, sh + 0.09 + h / 2), 0.62, h, ("CardBlue", "Teal", "CardGreen")[k], seg=16)
        g.cyl((XB - 0.8, yy, sh + 0.09 + h + 0.06), 0.66, 0.14, "Paper", seg=16)
    sh = 7.59
    for k in range(6):  # glass jars of doubloons
        yy = Y0 + 1.4 + k * 2.6
        lathe(g, (XB - 0.8, yy, sh), [(0.35, 0), (0.42, 0.1), (0.42, 0.9), (0.3, 1.05), (0, 1.05)], "Glass", seg=12)
        g.cyl((XB - 0.8, yy, sh + 0.4), 0.38, 0.6, "Gold", seg=12)
        g.cyl((XB - 0.8, yy, sh + 1.12), 0.3, 0.14, "Brass", seg=12)
    sh = 10.29
    for k in range(5):  # folded cloth: scarves and capes
        yy = Y0 + 1.8 + k * 3.0
        for j in range(3):
            g.box((XB - 0.8, yy, sh + 0.12 + j * 0.24), (1.1, 1.8, 0.22), ("Velvet", "CardBlue", "Amethyst", "CardGreen", "Teal")[(k + j) % 5], bevel=0.06)
    # beside the stall: barrels, a crate of coins and a hat tree
    for k, (bx, by) in enumerate(((44.5, Y1 + 2.0), (47.0, Y1 + 2.4), (45.8, Y1 + 4.4))):
        lathe(s, (bx, by, 0), [(0.9, 0), (1.05, 0.9), (1.1, 1.5), (1.05, 2.1), (0.9, 3.0), (0, 3.0)], "Oak", seg=14)
        for zz in (0.35, 1.0, 2.0, 2.65):
            g.torus((bx, by, zz), 0.97 + 0.12 * math.sin(zz / 3.0 * math.pi), 0.05, "Black", axis="Z", seg=16, ring=4)
    g.box((47.5, Y0 - 2.2, 0.9), (2.0, 2.0, 1.8), "OakLight", bevel=0.05)
    for k in range(3):
        g.box((47.5, Y0 - 2.2, 0.3 + k * 0.6), (2.04, 2.04, 0.1), "Oak")
    for k in range(12):
        a = k * 2.4
        g.cyl((47.5 + 0.6 * math.cos(a) * math.sqrt(k / 12), Y0 - 2.2 + 0.6 * math.sin(a) * math.sqrt(k / 12), 1.85), 0.22, 0.05, "Gold", seg=10)
    hx, hy = X0 + 0.2, Y0 - 2.8  # the hat tree
    g.cyl((hx, hy, 0.12), 0.8, 0.24, "Walnut", seg=12)
    g.rod((hx, hy, 0.2), (hx, hy, 7.6), 0.12, "Walnut", seg=8)
    g.sphere((hx, hy, 7.75), 0.22, "Brass", seg=8)
    for k in range(4):
        a = 2 * math.pi * k / 4 + 0.4
        g.rod((hx, hy, 6.9), (hx + 0.9 * math.cos(a), hy + 0.9 * math.sin(a), 7.5), 0.06, "Walnut", seg=4)
        g.sphere((hx + 0.9 * math.cos(a), hy + 0.9 * math.sin(a), 7.5), 0.09, "Brass", seg=6)
    a = 0.4  # a captain's hat hung on one hook, a scarf over another
    g.cyl((hx + 0.85 * math.cos(a), hy + 0.85 * math.sin(a), 7.55), 0.55, 0.3, "Black", seg=14)
    g.cyl((hx + 0.85 * math.cos(a), hy + 0.85 * math.sin(a), 7.7), 0.62, 0.06, "Gold", seg=14)
    a2 = 0.4 + math.pi
    g.box((hx + 0.85 * math.cos(a2), hy + 0.85 * math.sin(a2), 6.6), (0.35, 0.5, 1.9), "Teal", rz=math.degrees(a2))
    return [s, g]


# ------------------------------------------------------------------ build / preview / export
COLL = None
MAT = None


def build_lobby():
    global COLL, MAT
    fresh_scene()
    Roll.ALL.clear()
    SIGNS.clear()
    LIGHTS.clear()
    COLL = collection(NAME)
    MAT = palette_material()
    fr = Roll(NAME + "_Lanterns")
    gl = Roll(NAME + "_LampGlow")
    GLASS["mesh"] = Roll(NAME + "_Glass")
    ground(COLL)
    walls(COLL, fr, gl)
    gate(COLL, fr, gl)
    lane(COLL, fr, gl)
    outside_trees(COLL)
    tree_bed(COLL)
    tree(COLL)
    festoons(COLL)
    lodge(COLL, fr, gl)
    props(COLL)
    details(COLL, fr, gl)
    stall(COLL, fr, gl)
    objs = []
    for r in Roll.ALL:
        objs += r.finish(COLL, MAT)
    anchor = bpy.data.objects.new(NAME + "_Anchor", bpy.data.meshes.new(NAME + "_Anchor"))
    t = bmesh.new()
    bmesh.ops.create_cube(t, size=0.2)
    uv = t.loops.layers.uv.new("UVMap")
    for f in t.faces:
        for l in f.loops:
            l[uv].uv = uv_of("Black")
    t.to_mesh(anchor.data)
    t.free()
    anchor.data.materials.append(MAT)
    COLL.objects.link(anchor)
    objs.append(anchor)
    tris = {o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in objs}
    print("BUILT objects", len(objs), "tris", sum(tris.values()))
    for k, v in sorted(tris.items()):
        print("  ", k, v)
    return objs


def lights_luau():
    out = ["\t\tlights = {"]
    for l in LIGHTS:
        size = (", size = { %s }" % ", ".join(str(v) for v in l["size"])) if "size" in l else ""
        out.append("\t\t\t{ kind = \"%s\", at = { %s }, range = %s, brightness = %s%s }," % (
            l["kind"], ", ".join(str(v) for v in l["at"]), l["range"], l["brightness"], size))
    out.append("\t\t},")
    return "\n".join(out)


def preview(out_dir, only=None):
    shots = None
    S = bpy.context.scene
    lc = collection("LobbyPreview")
    for ob in list(lc.objects):
        bpy.data.objects.remove(ob, do_unlink=True)
    def add(name, kind, loc, energy, colour, size=1.0):
        L = bpy.data.lights.new(name, kind)
        L.energy = energy
        L.color = colour
        if kind == "AREA":
            L.size = size
        else:
            L.shadow_soft_size = 0.3
        ob = bpy.data.objects.new(name, L)
        ob.location = loc
        lc.objects.link(ob)
    # the lobby is lit at the day brightness in the game (LobbyLayout.DayBright): a soft sun
    sun = bpy.data.lights.new("Moon", "SUN")
    sun.energy = 2.2
    sun.color = (0.85, 0.88, 1.0)
    so = bpy.data.objects.new("Moon", sun)
    so.rotation_euler = (math.radians(50), 0, math.radians(30))
    lc.objects.link(so)
    for l in LIGHTS:
        add("L", "POINT", l["at"], 900 * l["brightness"] if l["kind"] == "Glow" else 500 * l["brightness"], (1.0, 0.62, 0.32))
    world = bpy.data.worlds.get("LobbyNight") or bpy.data.worlds.new("LobbyNight")
    S.world = world
    world.use_nodes = True
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value = (0.45, 0.48, 0.58, 1)
    bg.inputs[1].default_value = 1.4
    for eng in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE"):
        try:
            S.render.engine = eng
            break
        except TypeError:
            pass
    try:
        S.view_settings.view_transform = "Standard"
    except TypeError:
        pass
    # the glowing parts glow
    gmat = bpy.data.materials.get("PreviewGlow") or bpy.data.materials.new("PreviewGlow")
    gmat.use_nodes = True
    p = next(n for n in gmat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    p.inputs["Base Color"].default_value = (1.0, 0.55, 0.22, 1)
    for nm in ("Emission Color", "Emission"):
        if nm in p.inputs:
            p.inputs[nm].default_value = (1.0, 0.5, 0.2, 1)
    if "Emission Strength" in p.inputs:
        p.inputs["Emission Strength"].default_value = 6.0
    for o in bpy.data.collections[NAME].objects:
        if o.name.startswith(NAME + "_LampGlow"):
            o.data.materials.clear()
            o.data.materials.append(gmat)
    S.render.resolution_x, S.render.resolution_y = 1280, 720
    S.render.film_transparent = False
    shots = shots or {
        "gate_in": ((0, -34, 6.5), (0, 4, 9), 20),
        "tree": ((-22, -20, 7), (0, 4, 14), 20),
        "stall": ((22, 2, 6.5), (46, 6, 5.5), 22),
        "lodge": ((0, 8, 7), (0, 40, 11), 20),
        "hall": ((0, 44.5, 7.5), (0, 69, 8), 16),
        "hall_back": ((-10, 66, 9), (6, 44, 6), 16),
        "stall_side": ((30, -12, 10), (44, 6, 8), 22),
        "crown": ((-14, -16, 13), (0, 4, 22), 24),
        "fireplace": ((3.5, 47.0, 6.5), (14, 52.5, 6.0), 20),
        "outside": ((10, -30, 4), (-30, 30, 22), 18),
        "terrace": ((6, 20, 6), (0, 40, 7), 20),
        "well": ((-22, -12, 6), (-31, -21, 2.5), 22),
        "notice": ((-17, -28, 5.5), (-21, -37, 3.5), 22),
        "alcove": ((-36, 23, 6), (-50, 24, 4.5), 20),
        "window_in": ((-2, 50, 6), (-8, 42, 6.5), 20),
        "gate_out": ((0, -14, 7), (0, -42, 10), 22),
        "high": ((-48, -36, 34), (4, 6, 2), 16),
    }
    os.makedirs(out_dir, exist_ok=True)
    for name, (loc, tgt, lens) in shots.items():
        if only and name not in only:
            continue
        preview_camera("Cam_" + name, loc, tgt, lens=lens)
        S.render.filepath = os.path.join(out_dir, name + ".png")
        bpy.ops.render.render(write_still=True)
        print("RENDERED", S.render.filepath)


def export_lobby(objs):
    global EXPORT
    os.makedirs(EXPORT, exist_ok=True)
    # the glow parts go out with the palette material, like the museum's LampGlow
    for o in objs:
        o.data.materials.clear()
        o.data.materials.append(MAT)
    path = export_objects(objs, NAME + ".fbx")
    print("EXPORTED", path)


def coin_only(out_dir):
    """The doubloon on its own (Doubloon.fbx, one mesh, front facing up) and a render for an icon."""
    global COLL, MAT
    fresh_scene()
    COLL = collection("Doubloon")
    MAT = palette_material()
    m = Mesh("Doubloon")
    doubloon(m, Matrix.Identity(4), r=1.0, detail="hi")
    ob = m.finish(COLL, MAT)
    tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
    print("COIN tris", tris)
    os.makedirs(EXPORT, exist_ok=True)
    print("EXPORTED", export_objects([ob], "Doubloon.fbx"))
    # an icon render: real gold for the picture only
    S = bpy.context.scene
    gold = bpy.data.materials.new("IconGold")
    gold.use_nodes = True
    nt = gold.node_tree
    p = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images["museum_palette.png"]
    tex.interpolation = "Closest"
    hsv = nt.nodes.new("ShaderNodeHueSaturation")
    hsv.inputs["Saturation"].default_value = 1.35
    hsv.inputs["Value"].default_value = 1.7
    nt.links.new(tex.outputs["Color"], hsv.inputs["Color"])
    nt.links.new(hsv.outputs["Color"], p.inputs["Base Color"])
    p.inputs["Metallic"].default_value = 1.0
    p.inputs["Roughness"].default_value = 0.32
    ob.data.materials.clear()
    ob.data.materials.append(gold)
    ob.rotation_euler = (math.radians(0), 0, 0)
    world = bpy.data.worlds.new("IconWorld")
    S.world = world
    world.use_nodes = True
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value = (0.55, 0.5, 0.45, 1)
    bg.inputs[1].default_value = 0.6
    for name, loc, e, col in (("Key", (-2.5, -3.0, 4.0), 260, (1.0, 0.92, 0.8)), ("Rim", (3.0, 2.5, 2.0), 160, (1.0, 0.8, 0.6)),
                              ("Fill", (2.5, -3.0, 1.5), 60, (0.8, 0.85, 1.0)),
                              ("Under", (-2.0, -2.5, -4.0), 220, (1.0, 0.92, 0.8))):
        L = bpy.data.lights.new(name, "AREA")
        L.energy = e
        L.size = 2.5
        L.color = col
        lo = bpy.data.objects.new(name, L)
        lo.location = loc
        lo.rotation_euler = (Vector((0, 0, 0)) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
        COLL.objects.link(lo)
    for eng in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE"):
        try:
            S.render.engine = eng
            break
        except TypeError:
            pass
    try:
        S.view_settings.view_transform = "Standard"
    except TypeError:
        pass
    S.render.film_transparent = True
    S.render.resolution_x = S.render.resolution_y = 512
    os.makedirs(out_dir, exist_ok=True)
    for name, loc, lens in (("coin_front", (0, -0.9, 5.2), 50), ("coin_back", (0, 0.9, -5.2), 50), ("coin_angle", (2.6, -3.0, 2.6), 60)):
        preview_camera("Cam_" + name, loc, (0, 0, 0), lens=lens)
        S.render.filepath = os.path.join(out_dir, name + ".png")
        bpy.ops.render.render(write_still=True)
        print("RENDERED", S.render.filepath)
    # the icon the game will use: straight on, saved with the exports
    preview_camera("Cam_icon", (0, 0, 5.6), (0, 0, 0), lens=50)
    bpy.context.scene.camera.rotation_euler = (0, 0, 0)
    S.render.filepath = os.path.join(EXPORT, "DoubloonIcon.png")
    bpy.ops.render.render(write_still=True)
    print("RENDERED", S.render.filepath)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["build"]
    out = args[1] if len(args) > 1 else os.path.join(os.environ.get("TEMP", "."), "lobby_renders")
    if args[0] == "coin":
        coin_only(out)
    else:
        objs = build_lobby()
        print("SIGNS-LUAU\n" + signs_luau())
        print("LIGHTS-LUAU\n" + lights_luau())
        if "export" in args[0]:
            export_lobby(objs)
            os.makedirs(os.path.dirname(BLEND), exist_ok=True)
            bpy.ops.wm.save_as_mainfile(filepath=BLEND)
        if "render" in args[0]:
            preview(out, args[2].split(",") if len(args) > 2 else None)
