"""Jungle town art: leaves, trees, houses and buildings. exec'd by jungle_town.py (uses its
Acc, piece, finish, PAL helpers). Every function builds one kit piece at the origin.

Look: a cartoon jungle village. Leaves are real blades (a raised midrib, a two-tone underside,
split or smooth edges), palms have smooth ringed trunks and big drooping fronds, roofs are
overlapping leaf shingles. Stone is cut blocks with bevels, wood is logs and planks.
A house's door faces its local +Y; each house builder returns the door's distance from centre.
"""

LEAF_PAIRS = [("LeafLime", "LeafMid"), ("LeafBright", "LeafMid"), ("LeafMid", "LeafDeep")]


def _raw(A, m, verts, faces):
    bm = bmesh.new()
    vs = [bm.verts.new(v) for v in verts]
    for f in faces:
        try:
            bm.faces.new([vs[i] for i in f])
        except ValueError:
            pass
    A._put(m, bm, Matrix.Identity(4))


def blade(A, top, under, base, yaw, length, width, lift=0.5, droop=1.0, n=7, serr=0.0, fold=0.3):
    """One leaf: a spine rising at `lift` and bending down by `droop` (radians over its length),
    width tapering to both ends; `serr` splits the edge into leaflets (palm fronds)."""
    d = Vector((math.cos(yaw), math.sin(yaw), 0))
    side = Vector((-math.sin(yaw), math.cos(yaw), 0))
    up = Vector((0, 0, 1))
    p = Vector(base)
    seg = length / n
    S = [p.copy()]
    for i in range(1, n + 1):
        pitch = lift - droop * i / n
        p = p + d * math.cos(pitch) * seg + up * math.sin(pitch) * seg
        S.append(p.copy())
    L, R = [], []
    for i, s in enumerate(S):
        t = i / n
        w = 0.0 if i == n else width * math.sin(math.pi * min(1.0, 0.1 + t * 0.92)) ** 0.7
        if serr and 0 < i < n and i % 2 == 1:
            w *= 1 - serr
        drop = up * (-fold * w * 0.5)
        L.append(s + side * w + drop)
        R.append(s - side * w + drop)
    verts = S + L + R
    k = n + 1
    faces = []
    for i in range(n):
        faces.append((i, i + 1, k + i + 1, k + i))
        faces.append((i, 2 * k + i, 2 * k + i + 1, i + 1))
    _raw(A, top, verts, faces)
    off = up * -0.14
    _raw(A, under, [v + off for v in verts], [tuple(reversed(f)) for f in faces])


def leaf_cluster(A, rng, c, n, length, width, pair=None, lift=(-0.1, 0.9), droop=1.1, serr=0.0):
    for i in range(n):
        a = i / n * math.tau + rng.uniform(-0.25, 0.25)
        t, u = pair or rng.choice(LEAF_PAIRS)
        blade(A, t, u, c, a, length * rng.uniform(0.8, 1.15), width, lift=rng.uniform(*lift),
              droop=droop, n=6, serr=serr)


def shingle_dome(A, rng, c, r, e_min=0.4, pairs=(("LeafLime", "LeafMid"), ("LeafBright", "LeafMid"))):
    """Overlapping leaf shingles over a dome of radius r centred at c, from the top down to
    elevation e_min (radians)."""
    Lf = max(3.0, r * 0.42)
    e = math.radians(84)
    row = 0
    A.ball(pairs[0][1], (c[0], c[1], c[2] + r * 0.98), Lf * 0.45, sc=(1, 1, 0.6), sub=1)
    while e > e_min:
        n = max(6, int(math.tau * r * math.cos(e) / (Lf * 0.5)))
        for i in range(n):
            a = i / n * math.tau + row * 0.37
            base = (c[0] + r * 1.02 * math.cos(e) * math.cos(a), c[1] + r * 1.02 * math.cos(e) * math.sin(a),
                    c[2] + r * 1.02 * math.sin(e))
            t, u = pairs[(i + row) % len(pairs)]
            blade(A, t, u, base, a, Lf, Lf * 0.42, lift=-(math.pi / 2 - e) + 0.3, droop=0.45, n=4, fold=0.15)
        e -= Lf * 0.55 / r
        row += 1


def shingle_cone(A, rng, top, h, rb, pairs=(("LeafLime", "LeafMid"), ("LeafBright", "LeafMid"))):
    """Leaf shingles over a cone: apex at `top`, height h, base radius rb."""
    slope = math.atan2(h, rb)
    Lf = max(3.0, rb * 0.4)
    s = 0.6
    row = 0
    A.cyl(pairs[0][1], (top[0], top[1], top[2] - h * 0.95), top, rb * 0.92, n=12, r2=0.3)
    while s < math.hypot(h, rb):
        rr = s * math.cos(slope)
        z = top[2] - s * math.sin(slope)
        n = max(5, int(math.tau * rr / (Lf * 0.5)))
        for i in range(n):
            a = i / n * math.tau + row * 0.4
            t, u = pairs[(i + row) % len(pairs)]
            blade(A, t, u, (top[0] + rr * math.cos(a), top[1] + rr * math.sin(a), z + 0.3), a, Lf, Lf * 0.42,
                  lift=-slope + 0.2, droop=0.4, n=4, fold=0.15)
        s += Lf * 0.55
        row += 1


# ---------------------------------------------------------------- trees and plants
def ringed_trunk(A, rng, h, r0, lean, dirc, rings_every=2.4):
    """Smooth, slightly bulging trunk segments with darker rings, curving along `dirc`."""
    n = max(3, int(h / rings_every))
    pts = []
    for i in range(n + 1):
        t = i / n
        pts.append(Vector((math.cos(dirc) * lean * t * t, math.sin(dirc) * lean * t * t, h * t)))
    for i in range(n):
        a, b = pts[i], pts[i + 1]
        t = i / n
        r = r0 * (1 - 0.35 * t)
        mid = a + (b - a) * 0.55
        A.cyl("Trunk", a, mid, r, n=12, r2=r * 1.1)
        A.cyl("Trunk", mid, b, r * 1.1, n=12, r2=r * 0.97)
        A.cyl("PalmRing", b - (b - a) * 0.06, b + (b - a) * 0.06, r * 1.0, n=12)
    return pts[-1]


def palm(name, seed, h, lean, fronds, flen):
    A, rng = piece(name, seed)
    top = ringed_trunk(A, rng, h, 1.7, lean, rng.uniform(0, math.tau))
    A.ball("PalmRing", top + Vector((0, 0, 0.4)), 1.6, sc=(1, 1, 0.8), sub=1)
    for i in range(fronds):
        a = i / fronds * math.tau + rng.uniform(-0.15, 0.15)
        t, u = rng.choice(LEAF_PAIRS[:2])
        blade(A, t, u, top + Vector((0, 0, 0.6)), a, flen * rng.uniform(0.85, 1.1), 3.4,
              lift=rng.uniform(0.5, 0.9), droop=rng.uniform(1.9, 2.4), n=9, serr=0.5, fold=0.4)
    for i in range(3):  # young fronds standing up
        a = i / 3 * math.tau + 0.5
        blade(A, "LeafLime", "LeafMid", top + Vector((0, 0, 0.8)), a, flen * 0.5, 2.2, lift=1.25, droop=0.9, n=6, serr=0.4)
    for k in range(4):
        a = k / 4 * math.tau
        A.ball("Coconut", top + Vector((math.cos(a) * 1.3, math.sin(a) * 1.3, -1.0)), 0.95, sub=1)
    finish(name, A)


def jungle_tree(name, seed, h, r, vines=0):
    """Broad-leaf tree: a trunk branching into big clusters of leaves (no blobs)."""
    A, rng = piece(name, seed)
    A.cyl("TrunkBark", (0, 0, 0), (0, 0, h * 0.62), r * 0.13, n=10, r2=r * 0.09)
    for k in range(4):
        a = k / 4 * math.tau + rng.uniform(-0.3, 0.3)
        A.cyl("TrunkBarkDark", (math.cos(a) * r * 0.32, math.sin(a) * r * 0.32, 0), (0, 0, h * 0.16), r * 0.06, n=6)
    clusters = [(0, 0, h * 0.86)]
    for k in range(4):
        a = k / 4 * math.tau + rng.uniform(-0.4, 0.4)
        d = r * rng.uniform(0.45, 0.65)
        z = h * rng.uniform(0.6, 0.78)
        clusters.append((math.cos(a) * d, math.sin(a) * d, z))
        A.cyl("TrunkBark", (0, 0, z - h * 0.18), (math.cos(a) * d, math.sin(a) * d, z), r * 0.05, n=6, r2=r * 0.035)
    for c in clusters:
        leaf_cluster(A, rng, c, 13, r * 0.55, r * 0.17, lift=(-0.2, 0.8), droop=1.2)
        leaf_cluster(A, rng, (c[0], c[1], c[2] + r * 0.12), 7, r * 0.4, r * 0.15, lift=(0.6, 1.2), droop=1.0)
    for _ in range(vines):
        c = rng.choice(clusters[1:])
        L = rng.uniform(h * 0.2, h * 0.45)
        x, y = c[0] + rng.uniform(-2, 2), c[1] + rng.uniform(-2, 2)
        A.cyl("Vine", (x, y, c[2]), (x, y, c[2] - L), 0.22, n=4)
        for k in range(int(L / 2.5)):
            blade(A, "LeafBright", "LeafMid", (x, y, c[2] - 1.5 - k * 2.5), rng.uniform(0, math.tau), 1.6, 0.7,
                  lift=0.2, droop=0.8, n=3)
    return A, rng, clusters


def finish_tree(name, seed, h, r, vines=0):
    A, rng, _ = jungle_tree(name, seed, h, r, vines)
    finish(name, A)


def banana(name, seed):
    A, rng = piece(name, seed)
    for k in range(3):
        a = k / 3 * math.tau
        base = (math.cos(a) * 1.2, math.sin(a) * 1.2, 0)
        tip = (base[0] * 1.6, base[1] * 1.6, rng.uniform(6, 9))
        A.cyl("LeafDeep", base, tip, 0.7, n=8, r2=0.45)
        for i in range(3):
            blade(A, "LeafBright", "LeafMid", tip, a + (i - 1) * 0.9 + rng.uniform(-0.2, 0.2), rng.uniform(9, 12), 4.2,
                  lift=rng.uniform(0.8, 1.2), droop=1.6, n=7, serr=0.12, fold=0.25)
    finish(name, A)


def elephant_ear(name, seed):
    A, rng = piece(name, seed)
    for i in range(7):
        a = i / 7 * math.tau + rng.uniform(-0.2, 0.2)
        L = rng.uniform(2.5, 4.5)
        stem = (math.cos(a) * L * 0.5, math.sin(a) * L * 0.5, L)
        A.cyl("LeafDeep", (0, 0, 0), stem, 0.18, n=5)
        t, u = rng.choice(LEAF_PAIRS)
        blade(A, t, u, stem, a, rng.uniform(5, 7), 3.0, lift=0.3, droop=1.2, n=6, fold=0.4)
    finish(name, A)


def fern(name, seed):
    A, rng = piece(name, seed)
    for i in range(12):
        a = i / 12 * math.tau + rng.uniform(-0.2, 0.2)
        t, u = rng.choice(LEAF_PAIRS)
        blade(A, t, u, (0, 0, 0.3), a, rng.uniform(5, 7.5), 1.3, lift=rng.uniform(0.8, 1.2), droop=1.7, n=8, serr=0.55)
    finish(name, A)


def bush(name, seed, r):
    A, rng = piece(name, seed)
    for k in range(4):
        a = k / 4 * math.tau
        leaf_cluster(A, rng, (math.cos(a) * r * 0.35, math.sin(a) * r * 0.35, r * 0.35), 9, r * 0.75, r * 0.28,
                     lift=(0.1, 1.0), droop=1.3)
    leaf_cluster(A, rng, (0, 0, r * 0.6), 7, r * 0.6, r * 0.25, lift=(0.6, 1.2), droop=1.2)
    if rng.random() < 0.7:
        col = rng.choice(["Flower", "FlowerYellow", "Red"])
        for _ in range(6):
            a = rng.uniform(0, math.tau)
            A.ball(col, (math.cos(a) * r * 0.6, math.sin(a) * r * 0.6, r * rng.uniform(0.6, 0.9)), 0.55, sub=1)
    finish(name, A)


def giant_tree(name):
    """The plaza's centrepiece: three ringed palms on a stone ring, a huge crown."""
    A, rng = piece(name, 7)
    A.cyl("Stone", (0, 0, 0), (0, 0, 1.6), 12, n=24)
    A.cyl("Grass", (0, 0, 1.6), (0, 0, 1.9), 10.5, n=24)
    for k, (h, lean, d) in enumerate(((62, 3, 0.0), (48, 9, 2.1), (42, 8, 4.2))):
        top = ringed_trunk(A, rng, h, 3.6 - 0.7 * k, lean, d, rings_every=3.2)
        top = top + Vector((0, 0, 1.9))
        for i in range(14):
            a = i / 14 * math.tau + rng.uniform(-0.1, 0.1)
            t, u = rng.choice(LEAF_PAIRS[:2])
            blade(A, t, u, top, a, 30 - 5 * k, 6.0, lift=rng.uniform(0.5, 0.8), droop=2.2, n=10, serr=0.5, fold=0.4)
    finish(name, A)


def mega_tree(name, seed, h, r, hut=False):
    """Jungle giant: buttress roots, tall trunk, wide leaf crown, hanging vines; optional treehouse."""
    A, rng, clusters = jungle_tree(name, seed, h, r, vines=10)
    for k in range(5):
        a = k / 5 * math.tau + rng.uniform(-0.2, 0.2)
        A.cyl("TrunkBarkDark", (math.cos(a) * r * 0.45, math.sin(a) * r * 0.45, 0), (0, 0, h * 0.25), r * 0.08, n=6)
    if hut:
        z = h * 0.36
        A.cyl("WoodDark", (0, 0, z), (0, 0, z + 1.2), r * 0.5, n=20)
        for i in range(20):  # rail
            a = i / 20 * math.tau
            A.cyl("Wood", (math.cos(a) * r * 0.48, math.sin(a) * r * 0.48, z + 1.2),
                  (math.cos(a) * r * 0.48, math.sin(a) * r * 0.48, z + 4), 0.3, n=5)
        A.cyl("HouseCream", (0, 0, z + 1.2), (0, 0, z + 9.5), r * 0.3, n=16, r2=r * 0.28)
        shingle_cone(A, rng, (0, 0, z + 17), 8, r * 0.42)
        round_door(A, r * 0.3, 4.2, 6.5, z=z + 1.2)
        for i in range(int(z / 1.6)):
            A.box("Wood", (0, r * 0.5 + 1.5, 0.8 + i * 1.6), (3.5, 0.5, 0.5))
        for sx in (-1, 1):
            A.cyl("WoodDark", (sx * 1.8, r * 0.5 + 1.5, 0), (sx * 1.8, r * 0.5 + 1.5, z + 1), 0.3, n=5)
    finish(name, A)


def vine_span(name, L, seed):
    """A sagging vine along +X from (0,0,0) to (L,0,0), leaves along it: tree to tree."""
    A, rng = piece(name, seed)
    n = int(L / 2.5)
    pts = [(L * i / n, 0, -L * 0.12 * math.sin(math.pi * i / n)) for i in range(n + 1)]
    for a, b in zip(pts, pts[1:]):
        A.cyl("Vine", a, b, 0.35, n=5)
        if rng.random() < 0.85:
            blade(A, "LeafBright", "LeafMid", a, rng.uniform(0, math.tau), 2.2, 0.9, lift=0.3, droop=1.2, n=3)
        if rng.random() < 0.3:
            dl = rng.uniform(2, 7)
            A.cyl("Vine", a, (a[0], 0, a[2] - dl), 0.18, n=4)
            blade(A, "LeafLime", "LeafMid", (a[0], 0, a[2] - dl), rng.uniform(0, math.tau), 1.6, 0.7, lift=0.2, droop=1, n=3)
    finish(name, A)


# ---------------------------------------------------------------- house details
DOORS = {}  # house kit name -> {"piece": door kit name, "hinge": (x, y, z) local to the house}


def door_leaf(A, front, w, h, z=0.0, mat="Door", arch=True):
    """The opening part of a door: its own kit piece "<house>_Door", pivot on the hinge (the
    door's left edge seen from outside), so the game can swing it open. Behind it a dark doorway
    is painted on the house, so an open door shows the inside and a monster can stand in it."""
    r = w / 2
    body = h - r if arch else h
    A.box("DoorDark", (0, front + 0.05, z + body / 2), (w, 0.3, body))
    if arch:
        A.cyl("DoorDark", (0, front - 0.1, z + body), (0, front + 0.2, z + body), r, n=16)
    name = A.name + "_Door"
    D = Acc(name, coll(name, KIT))
    D.box(mat, (r, 0, body / 2), (w - 0.1, 0.8, body))
    if arch:
        D.cyl(mat, (r, -0.4, body), (r, 0.4, body), r - 0.05, n=16)
    for k in range(3):  # planks
        D.box("WoodDark", (r, 0.45, 0.6 + k * (body - 1.2) / 2), (w - 0.6, 0.15, 0.35))
    D.ball("FlowerYellow", (w - 0.9, 0.55, body * 0.55), 0.32, sub=1)
    kit_objs[name] = D.done()
    DOORS[A.name] = {"piece": name, "hinge": (-r, front + 0.6, z)}


def round_door(A, front, w, h, z=0.0, frame="WoodDark", mat="Door"):
    """Arched door (an opening door_leaf) in a frame of bevelled wood pieces, with a doorstep."""
    r = w / 2
    door_leaf(A, front, w, h, z, mat)
    if frame:
        for sx in (-1, 1):
            A.box(frame, (sx * (r + 0.5), front + 0.3, z + (h - r) / 2), (1.0, 1.4, h - r), bevel=0.25)
        for i in range(7):
            a = math.pi * i / 6
            A.box(frame, (math.cos(a) * (r + 0.5), front + 0.3, z + h - r + math.sin(a) * (r + 0.5)),
                  (1.2, 1.4, 1.0), rot=(0, -a, 0), bevel=0.25)
    if z < 1:
        A.box("StoneDark", (0, front + 2.2, 0.25), (w + 3, 4, 0.5), bevel=0.2)


def round_window(A, at, normal_yaw, r=1.6):
    """Round window on a wall facing `normal_yaw` (0 = +Y)."""
    n = Vector((-math.sin(normal_yaw), math.cos(normal_yaw), 0))
    c = Vector(at)
    A.cyl("Window", c - n * 0.4, c + n * 0.4, r, n=14)
    A.cyl("WoodDark", c - n * 0.25, c + n * 0.25, r + 0.55, n=14)
    A.box("WoodDark", tuple(c + n * 0.5), (0.3 if abs(n.x) < 0.5 else 0.2, 0.3, r * 2), rot=(0, 0, normal_yaw))


def mailbox(A, x, y):
    """Delivery houses get a post box by the door."""
    A.cyl("WoodDark", (x, y, 0), (x, y, 4), 0.35, n=6)
    A.box("Red", (x, y, 4.6), (1.4, 2.2, 1.3), bevel=0.3)
    A.box("White", (x + 0.8, y, 5.2), (0.15, 0.8, 0.9))


def flower_box(A, rng, c, w):
    A.box("Wood", c, (w, 1.2, 0.9), bevel=0.2)
    for i in range(int(w / 1.1)):
        A.ball(rng.choice(["Flower", "FlowerYellow", "Red"]), (c[0] - w / 2 + 0.6 + i * 1.1, c[1], c[2] + 0.8), 0.45, sub=1)


def ashlar(A, rng, x0, x1, y0, y1, z0, z1, mats=("Stone", "Stone", "StoneLight", "StoneMoss")):
    """A wall of cut stone blocks filling the box; blocks run along its longer side."""
    alongY = (y1 - y0) >= (x1 - x0)
    A.box("StoneDark", ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), (x1 - x0 - 0.3, y1 - y0 - 0.3, z1 - z0 - 0.2))
    z, k = z0, 0
    while z < z1 - 0.3:
        ch = min(rng.uniform(1.5, 2.3), z1 - z)
        if z1 - (z + ch) < 0.8:
            ch = z1 - z
        s = (y0 if alongY else x0) - (rng.uniform(0.6, 1.8) if k % 2 else 0)
        e = y1 if alongY else x1
        while s < e - 0.2:
            l = rng.uniform(2.4, 4.4)
            a, b = max(s, y0 if alongY else x0), min(s + l, e)
            if b - a > 0.5:
                m = rng.choice(mats)
                if alongY:
                    A.box(m, ((x0 + x1) / 2, (a + b) / 2, z + ch / 2), (x1 - x0, b - a - 0.18, ch - 0.18), bevel=0.25)
                else:
                    A.box(m, ((a + b) / 2, (y0 + y1) / 2, z + ch / 2), (b - a - 0.18, y1 - y0, ch - 0.18), bevel=0.25)
            s += l
        z += ch
        k += 1


def thatch_gable(A, rng, w, d, z, pitch=0.6, over=2.0):
    """Gable roof along X (ridge along X), leaf shingles in rows down both slopes."""
    half = d / 2 + over
    rise = math.tan(pitch) * half
    run = half / math.cos(pitch)
    for sy in (-1, 1):
        A.box("Thatch", (0, sy * half / 2, z + rise / 2), (w + 2 * over, run, 0.8), rot=(sy * -pitch, 0, 0) if sy > 0 else (pitch, 0, 0))
        rows = int(run / 2.4)
        for k in range(rows):
            t = (k + 0.3) / rows
            yy, zz = sy * half * t, z + rise * (1 - t) + 0.6
            n = int((w + 2 * over) / 2.0)
            for i in range(n):
                x = -w / 2 - over + (i + 0.5 + (k % 2) * 0.5) * (w + 2 * over) / n
                if abs(x) > w / 2 + over - 0.5:
                    continue
                pr = rng.choice(LEAF_PAIRS[:2])
                blade(A, pr[0], pr[1], (x, yy - sy * 0.6, zz), math.pi / 2 if sy > 0 else -math.pi / 2, 3.2, 1.3,
                      lift=-pitch + 0.1, droop=0.35, n=3, fold=0.15)
    A.cyl("WoodDark", (-w / 2 - over, 0, z + rise + 0.4), (w / 2 + over, 0, z + rise + 0.4), 0.9, n=8)
    return rise


# ---------------------------------------------------------------- houses
def house_gourd(name, seed, body, r, mail=False):
    """Gourd hut: a round, squat body under a leaf-shingle dome, a post and ring on top."""
    A, rng = piece(name, seed)
    A.ball(body, (0, 0, r * 0.55), r, sc=(1, 1, 0.75), sub=3, cut=-r * 0.72)
    shingle_dome(A, rng, (0, 0, r * 0.62), r * 1.04, e_min=math.radians(22))
    A.cyl("Wood", (0, 0, r * 1.55), (0, 0, r * 2.15), 0.7, n=8)
    A.cyl("HouseOrange" if body != "HouseOrange" else "HouseYellow", (0, 0, r * 2.15), (0, 0, r * 2.35), 2.3, n=14)
    front = r * 0.97
    round_door(A, front, 6.5, 9.5)
    for a in (-0.85, 0.85):
        round_window(A, (math.sin(-a) * r * 0.95, math.cos(a) * r * 0.95, r * 0.55), a)
    flower_box(A, rng, (-r * 0.55, front - 0.6, 2.2), 5)
    if mail:
        mailbox(A, 6.5, front + 4)
    finish(name, A)
    return front


def house_tower(name, seed, h, r, mail=False):
    """Pale tower home: a bulging white trunk on a stone footing, a leaf-shingle cap, a balcony."""
    A, rng = piece(name, seed)
    for i in range(16):
        a = i / 16 * math.tau
        if abs(a - math.pi / 2) < 0.45:  # no footing stone across the door
            continue
        A.box(rng.choice(["Stone", "StoneLight"]), (math.cos(a) * (r + 0.3), math.sin(a) * (r + 0.3), 1.1),
              (2.2, 3.4, 2.2), rot=(0, 0, a), bevel=0.35)
    parts = 3
    for k in range(parts):
        z0, z1 = h * k / parts, h * (k + 1) / parts
        rr = r * (1 - 0.08 * k)
        zm = (z0 + z1) / 2
        A.cyl("HouseWhite", (0, 0, z0), (0, 0, zm), rr, n=18, r2=rr * 1.07)
        A.cyl("HouseWhite", (0, 0, zm), (0, 0, z1), rr * 1.07, n=18, r2=rr * 0.95)
        A.cyl("HouseCream", (0, 0, z1 - 0.3), (0, 0, z1 + 0.3), rr * 0.99, n=18)
    shingle_dome(A, rng, (0, 0, h - 1), r * 1.25, e_min=math.radians(8))
    z = h * 0.55
    A.cyl("Wood", (0, 0, z), (0, 0, z + 0.9), r + 4, n=20)
    for i in range(20):
        a = i / 20 * math.tau
        A.cyl("WoodDark", (math.cos(a) * (r + 3.6), math.sin(a) * (r + 3.6), z + 0.9),
              (math.cos(a) * (r + 3.6), math.sin(a) * (r + 3.6), z + 3.8), 0.28, n=5)
    for i in range(4):
        a = i / 4 * math.tau + 0.4
        A.cyl("WoodDark", (math.cos(a) * r, math.sin(a) * r, z - 3), (math.cos(a) * (r + 3), math.sin(a) * (r + 3), z), 0.35, n=5)
    round_door(A, r * 1.02, 6.5, 10.5)
    round_window(A, (0, r * 0.98, h * 0.8), 0, r=2.0)
    for a in (-1.6, 1.6):
        round_window(A, (math.sin(-a) * r, math.cos(a) * r, h * 0.35), a)
    if mail:
        mailbox(A, 6.5, r + 4)
    finish(name, A)
    return r


def house_stripes(name, seed, r, mail=False):
    """Striped dome hut: alternating wedges of bright green and dark stripe, a leaf tuft on top."""
    A, rng = piece(name, seed)
    segs, rows = 24, 8
    for i in range(segs):
        a0, a1 = i / segs * math.tau, (i + 1) / segs * math.tau
        verts, faces = [], []
        for j in range(rows + 1):
            e = j / rows * (math.pi / 2) * 0.97
            for a in (a0, a1):
                verts.append((math.cos(e) * math.cos(a) * r, math.cos(e) * math.sin(a) * r, math.sin(e) * r * 0.92))
        for j in range(rows):
            faces.append((2 * j, 2 * j + 1, 2 * j + 3, 2 * j + 2))
        _raw(A, "LeafBright" if i % 2 else "Stripe", verts, faces)
    A.ball("Stripe", (0, 0, r * 0.88), r * 0.12, sub=1)
    leaf_cluster(A, rng, (0, 0, r * 0.95), 8, r * 0.45, r * 0.13, pair=("LeafLime", "LeafMid"), lift=(0.6, 1.1), droop=1.3)
    A.cyl("StoneDark", (0, 0, -0.3), (0, 0, 0.5), r + 0.6, n=24)
    round_door(A, r * 0.97, 7, 10)
    for a in (-0.9, 0.9):
        round_window(A, (math.sin(-a) * r * 0.86, math.cos(a) * r * 0.86, r * 0.42), a)
    if mail:
        mailbox(A, 6.5, r + 4)
    finish(name, A)
    return r


def house_stone(name, seed, w, d, mail=False, roof_lift=0.0):
    """Stone cottage: cut-stone walls, a leaf-thatch gable roof, a stone chimney, shutters."""
    A, rng = piece(name, seed)
    hw, hd, wh = w / 2, d / 2, 11.0
    ashlar(A, rng, -hw, hw, hd - 1.6, hd, 0, wh)  # front (+Y)
    ashlar(A, rng, -hw, hw, -hd, -hd + 1.6, 0, wh)
    ashlar(A, rng, -hw, -hw + 1.6, -hd + 1.6, hd - 1.6, 0, wh)
    ashlar(A, rng, hw - 1.6, hw, -hd + 1.6, hd - 1.6, 0, wh)
    A.box("StoneDark", (0, 0, 0.4), (w - 2, d - 2, 0.8))
    rise = thatch_gable(A, rng, w, d, wh + roof_lift, pitch=0.62)
    for sx in (-1, 1):  # gable ends: wood triangle
        verts = [(sx * hw, -hd, wh), (sx * hw, hd, wh), (sx * hw, 0, wh + rise * 0.9)]
        _raw(A, "Wood", verts, [(0, 1, 2) if sx > 0 else (2, 1, 0)])
    ashlar(A, rng, hw - 6, hw - 2.5, -2, 1.5, wh, wh + rise + 4)
    round_door(A, hd + 0.1, 5.5, 8.5)
    for sx in (-1, 1):
        x = sx * hw * 0.55
        A.box("Window", (x, hd + 0.15, 6), (3.4, 0.5, 3.4))
        A.box("WoodDark", (x, hd + 0.4, 6), (3.8, 0.3, 0.4))
        A.box("WoodDark", (x, hd + 0.4, 6), (0.4, 0.3, 3.8))
        for s2 in (-1, 1):
            A.box("Red" if seed % 2 else "LeafDeep", (x + s2 * 2.6, hd + 0.35, 6), (1.6, 0.4, 3.8), bevel=0.15)
        flower_box(A, rng, (x, hd + 0.9, 4.0), 3.8)
    if mail:
        mailbox(A, 5.5, hd + 4)
    finish(name, A)
    return hd


def house_cabin(name, seed, w, d, mail=False):
    """Log cabin: stacked log walls crossing at the corners, a plank gable roof, a porch."""
    A, rng = piece(name, seed)
    hw, hd, lr = w / 2, d / 2, 0.75
    for k in range(8):
        z = 0.75 + k * 1.42
        off = 0.7 if k % 2 else 0
        for sy in (-1, 1):
            A.cyl(rng.choice(["Wood", "WoodLight"]), (-hw - 1.5, sy * hd, z + off * 0.0), (hw + 1.5, sy * hd, z), lr, n=8)
        for sx in (-1, 1):
            A.cyl(rng.choice(["Wood", "WoodLight"]), (sx * hw, -hd - 1.5, z + 0.71), (sx * hw, hd + 1.5, z + 0.71), lr, n=8)
    wh = 0.75 + 8 * 1.42
    half = hd + 2.5
    pitch = 0.58
    rise = math.tan(pitch) * half
    for sy in (-1, 1):  # plank roof
        n = 9
        for i in range(n):
            t = (i + 0.5) / n
            A.box(rng.choice(["WoodDark", "Wood"]), (0, sy * half * t, wh + rise * (1 - t) + 0.4),
                  (w + 4, half / n / math.cos(pitch) + 0.2, 0.6), rot=(-sy * pitch, 0, 0))
        for i in range(int((w + 4) / 2.5)):  # mossy lip
            A.ball("Moss", (-w / 2 - 2 + 1.2 + i * 2.5, sy * half, wh + 0.3), 0.9, sc=(1.3, 1, 0.6), sub=1)
    for sx in (-1, 1):
        verts = [(sx * hw, -hd, wh), (sx * hw, hd, wh), (sx * hw, 0, wh + rise * 0.92)]
        _raw(A, "WoodLight", verts, [(0, 1, 2) if sx > 0 else (2, 1, 0)])
    door_leaf(A, hd + 0.5, 5, 8.6, 0.1, arch=False)
    A.box("WoodDark", (0, hd + 1.2, 8.9), (5.8, 0.6, 0.6))
    for sx in (-1, 1):
        x = sx * hw * 0.6
        A.box("Window", (x, hd + 0.8, 6.5), (3.2, 0.4, 3.2))
        A.box("WoodDark", (x, hd + 1.0, 6.5), (3.6, 0.3, 0.35))
    A.box("WoodDark", (0, hd + 4, 0.45), (w * 0.7, 6, 0.9), bevel=0.2)  # porch
    for sx in (-1, 1):
        A.cyl("Wood", (sx * w * 0.32, hd + 6.6, 0.9), (sx * w * 0.32, hd + 6.6, 8.6), 0.45, n=6)
    A.box("WoodDark", (0, hd + 4.4, 9.0), (w * 0.75, 6.4, 0.5), rot=(0.25, 0, 0))
    if mail:
        mailbox(A, w * 0.42, hd + 9)
    finish(name, A)
    return hd + 7


def house_burrow(name, seed, r, mail=False):
    """Burrow: a grassy mound with a cut-stone arch round a round door, a chimney, ferns on top."""
    A, rng = piece(name, seed)
    A.ball("Grass", (0, 0, 0), r, sc=(1.15, 1, 0.62), sub=3, cut=0)
    for _ in range(8):
        a, e = rng.uniform(0, math.tau), rng.uniform(0.2, 1.2)
        A.ball("Moss", (math.cos(a) * math.cos(e) * r * 1.12, math.sin(a) * math.cos(e) * r, math.sin(e) * r * 0.62),
               rng.uniform(1.5, 2.8), sc=(1, 1, 0.5), sub=1)
    front = r * 0.93
    for i in range(11):  # stone arch
        a = math.pi * i / 10
        A.box(rng.choice(["Stone", "StoneLight"]), (math.cos(a) * 4.6, front, 4.6 + math.sin(a) * 4.6 - 1.2),
              (2.0, 2.4, 1.6), rot=(0, -a, 0), bevel=0.35)
    A.box("StoneLight", (-4.6, front, 1.6), (2.0, 2.4, 3.2), bevel=0.3)
    A.box("StoneLight", (4.6, front, 1.6), (2.0, 2.4, 3.2), bevel=0.3)
    round_door(A, front, 6.4, 6.6, frame=None, mat="DoorRound")
    round_window(A, (r * 0.62, r * 0.68, r * 0.32), -0.75, r=1.5)
    ashlar(A, rng, -r * 0.4 - 1.5, -r * 0.4 + 1.5, -2, 1, r * 0.4, r * 0.62 + 4)
    for _ in range(5):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(0, r * 0.5)
        c = (math.cos(a) * d, math.sin(a) * d - 2, r * 0.6 * math.sqrt(max(0.0, 1 - (d / r) ** 2)) - 0.2)
        leaf_cluster(A, rng, c, 7, 3.5, 1.0, lift=(0.8, 1.2), droop=1.6, serr=0.5)
    for i in range(4):  # path stones
        A.box("Stone", (rng.uniform(-1, 1), front + 3 + i * 3, 0.15), (3, 2.2, 0.4), rot=(0, 0, rng.uniform(-0.3, 0.3)), bevel=0.3)
    if mail:
        mailbox(A, 6, front + 4)
    finish(name, A)
    return front


def house_stilt(name, seed, s, mail=False):
    """Stilt hut: a plank room on log stilts, a leaf-shingle cone roof, a ramp to the street."""
    A, rng = piece(name, seed)
    z = 7
    for sx in (-1, 1):
        for sy in (-1, 1):
            A.cyl("Trunk", (sx * s * 0.42, sy * s * 0.42, 0), (sx * s * 0.42, sy * s * 0.42, z), 1.2, n=8)
            A.cyl("TrunkBarkDark", (sx * s * 0.42, sy * s * 0.42, 1.5), (sx * s * 0.42 * 0.2, sy * s * 0.42 * 0.2, z - 0.5), 0.4, n=5)
    A.box("WoodDark", (0, 0, z + 0.5), (s + 5, s + 5, 1), bevel=0.3)
    for k in range(int(s / 2)):  # vertical plank walls, four sides
        t = -s / 2 + 1 + k * 2
        for sy in (-1, 1):
            A.box(rng.choice(["Wood", "WoodLight"]), (t, sy * s / 2, z + 7), (1.9, 0.8, 12))
            A.box(rng.choice(["Wood", "WoodLight"]), (sy * s / 2, t, z + 7), (0.8, 1.9, 12))
    for i in range(int((s + 5) * 4 / 2.2)):  # rail
        p = i * 2.2
        side, t = int(p // (s + 5)), p % (s + 5) - (s + 5) / 2
        x, y = [(t, -(s + 5) / 2), ((s + 5) / 2, t), (-t, (s + 5) / 2), (-(s + 5) / 2, -t)][side]
        if side == 2 and abs(x) < 4:
            continue
        A.cyl("WoodDark", (x, y, z + 1), (x, y, z + 3.4), 0.25, n=5)
    shingle_cone(A, rng, (0, 0, z + 27), 14, s * 0.85)
    door_leaf(A, s / 2 + 0.5, 5, 8, z + 1, arch=False)
    L = 18
    A.box("Wood", (0, s / 2 + 2.5 + L / 2 * 0.92, z / 2 + 0.6), (7, L, 0.8), rot=(math.atan2(z, L), 0, 0))
    round_window(A, (s / 2 + 0.5, 0, z + 8), -math.pi / 2)
    round_window(A, (-s / 2 - 0.5, 0, z + 8), math.pi / 2)
    if mail:
        mailbox(A, 6, s / 2 + L + 2)
    finish(name, A)
    return s / 2 + L + 2


def market_stall(name, seed, body):
    """Open-fronted gourd stall: a counter, crates of fruit, a leaf-shingle dome."""
    A, rng = piece(name, seed)
    A.ball(body, (0, 0, 0), 15, sc=(1.25, 1, 0.85), sub=3, cut=0)
    shingle_dome(A, rng, (0, 0, 3), 16, e_min=math.radians(30))
    A.box("Window", (0, 11.5, 5.5), (17, 6, 7.5))
    A.box("Wood", (0, 14, 3.2), (20, 2.6, 1.0), bevel=0.2)
    for sx in (-1, 1):
        A.cyl("Wood", (sx * 11, 17.5, 0), (sx * 11, 17.5, 12), 0.6, n=6)
    for i in range(10):  # striped awning
        A.box("Red" if i % 2 else "White", (-11 + i * 2.45 + 1.2, 15.5, 12.4), (2.45, 7, 0.4), rot=(0.3, 0, 0))
    for i in range(4):
        x = -9 + i * 6
        A.box("WoodDark", (x, 18, 1.2), (4, 3, 2.4), bevel=0.2)
        for k in range(3):
            A.ball(rng.choice(["Red", "FlowerYellow", "HouseOrange", "LeafBright"]), (x - 1 + k, 18, 2.9), 0.9, sub=1)
    finish(name, A)


def lookout(name, seed):
    """Stilt lookout tower with a leaf-shingle cone roof and a rope ladder."""
    A, rng = piece(name, seed)
    for sx in (-1, 1):
        for sy in (-1, 1):
            A.cyl("Trunk", (sx * 6, sy * 6, 0), (sx * 4.5, sy * 4.5, 30), 0.9, n=8)
    for z in (10, 20):
        A.cyl("WoodDark", (-6, -6, z), (6, 6, z + 4), 0.4, n=5)
        A.cyl("WoodDark", (6, -6, z), (-6, 6, z + 4), 0.4, n=5)
    A.box("Wood", (0, 0, 30.5), (14, 14, 1), bevel=0.3)
    for sx in (-1, 1):
        A.box("WoodDark", (sx * 6.8, 0, 32.5), (0.6, 14, 3))
        A.box("WoodDark", (0, sx * 6.8, 32.5), (14, 0.6, 3))
    shingle_cone(A, rng, (0, 0, 46), 11, 10.5)
    for i in range(18):
        A.box("Rope", (0, 7.2, 1 + i * 1.65), (2.6, 0.3, 0.3))
    finish(name, A)
