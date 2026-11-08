"""Flicker audit for the HQ shell: faces that face the same way and sit within NEAR studs of each
other's plane while overlapping z-fight on camera move (and paint-thin layers flicker at range).

  blender --background art/hq/hq_shell.blend --python tools/blender/hq_audit.py
Prints RESULT lines: object pairs, gap, plane. Exit clean = "RESULT flicker 0".
"""

from collections import defaultdict

import bpy

NEAR = 0.15  # anything proud of a surface by less than this flickers at distance

faces = []
for c in bpy.data.collections["HQ_Shell"].children:
    for o in c.objects:
        if o.type != "MESH":
            continue
        mw = o.matrix_world
        nm = mw.to_3x3().inverted().transposed()
        for p in o.data.polygons:
            n = (nm @ p.normal).normalized()
            vs = [mw @ o.data.vertices[i].co for i in p.vertices]
            ax = max(range(3), key=lambda k: abs(n[k]))
            if abs(n[ax]) < 0.999:
                continue  # only axis-aligned faces (floors, walls, tops): where all the big planes are
            d = sum(v[ax] for v in vs) / len(vs)
            lo = [min(v[k] for v in vs) for k in range(3)]
            hi = [max(v[k] for v in vs) for k in range(3)]
            if p.area < 0.05:
                continue
            faces.append((ax, 1 if n[ax] > 0 else -1, d, lo, hi, o.name))

buckets = defaultdict(list)
for f in faces:
    buckets[(f[0], f[1], round(f[2] / NEAR))].append(f)

hits = {}
for (ax, sg, b), fs in buckets.items():
    near = fs + buckets.get((ax, sg, b + 1), [])
    for i, a in enumerate(fs):
        for c in near:
            if c is a or c[5] == a[5]:
                continue
            gap = abs(a[2] - c[2])
            if gap >= NEAR:
                continue
            o = [k for k in range(3) if k != ax]
            if all(min(a[4][k], c[4][k]) - max(a[3][k], c[3][k]) > 0.05 for k in o):
                key = tuple(sorted((a[5].rstrip("0123456789"), c[5].rstrip("0123456789")))) + (ax, sg)
                if key not in hits:
                    hits[key] = (round(gap, 3), round(a[2], 2), a[5], c[5])
for k, v in sorted(hits.items()):
    print("RESULT", "xyz"[k[2]], "+" if k[3] > 0 else "-", "gap", v[0], "at", v[1], v[2], "|", v[3])
print("RESULT flicker", len(hits))
