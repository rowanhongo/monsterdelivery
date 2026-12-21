"""Skullduggery "Mystery Board" round sim (2026-11-26).

The round the user proposed after dropping talking and voting: one long night, everyone hunts
clues, a clue picked up HIGHLIGHTS its carrier to the killer, clues delivered to the board cross
suspects off for everyone, and the night is won by UNMASKING the killer (a torch held on them),
not by a vote. The killer hunts, can kill anyone, and is exposed by being seen in hunt mode, by a
witnessed kill, or by the stress glow.

It is an agent simulation on the real museum (config/MuseumLayout.luau: the nine rooms, the two
corridors and every door, scaled 0.5 to studs). Every skeleton walks at the game's WalkSpeed
(25.6 studs/s, measured in Play 2026-11-26) along door-to-door routes, sees only within SIGHT
studs in its own room, and acts every DT seconds. Nothing is scripted to an outcome; each run
is random (seeded per round).

Run (from this folder):  python -I mystery_sim.py MODE
  base    the proposed design, 2000 rounds at 5..12 players     -> out/mystery_base.json
  sweep   the design's knobs one at a time, 500 rounds/size      -> out/mystery_sweep.json
  grid    cooldown x torch slow x unmask x grouping, smart killer -> out/mystery_grid.json
  best    a chosen config (JSON arg), both killer strategies      -> out/mystery_best.json
"""
import json
import math
import os
import random
import sys
from multiprocessing import Pool

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "out")
S = 0.5  # plan units -> studs (MuseumLayout.Scale)

# ---------------------------------------------------------------- the museum (MuseumLayout)
ROOMS = {  # name: plan box {x, z, w, d}
    "DinoHall": (210, 40, 240, 140),
    "Egypt": (40, 50, 170, 110),
    "Space": (450, 50, 190, 120),
    "Cafe": (40, 230, 272, 100),
    "Storeroom": (356, 230, 94, 90),
    "OceanHall": (480, 170, 160, 200),
    "Baths": (40, 330, 190, 120),
    "Foyer": (230, 380, 210, 80),
    "Viking": (440, 370, 200, 100),
}
CORRIDORS = {  # name: (plan polyline, plan width)
    "TombTunnel": ([(90, 160), (90, 172), (150, 172), (150, 218), (110, 218), (110, 230)], 16),
    "LongGallery": ([(334, 180), (334, 345), (385, 345), (385, 380)], 20),
}
DOORS = [  # (a, b, plan point)
    ("Egypt", "DinoHall", (210, 103)),
    ("DinoHall", "Space", (450, 108)),
    ("Space", "OceanHall", (560, 170)),
    ("OceanHall", "Viking", (560, 370)),
    ("Cafe", "Baths", (120, 330)),
    ("Baths", "Foyer", (230, 413)),
    ("Foyer", "Viking", (440, 418)),
    ("Egypt", "TombTunnel", (90, 160)),
    ("TombTunnel", "Cafe", (110, 230)),
    ("DinoHall", "LongGallery", (334, 180)),
    ("LongGallery", "Foyer", (385, 380)),
    ("Cafe", "LongGallery", (313, 277)),
    ("LongGallery", "Storeroom", (355, 275)),
]
AREAS = list(ROOMS) + list(CORRIDORS)


def studs(p):
    return (p[0] * S, p[1] * S)


def dist(a, b):
    return math.hypot(a[0] - b[0], a[1] - b[1])


def area_centre(name):
    if name in ROOMS:
        x, z, w, d = ROOMS[name]
        return studs((x + w / 2, z + d / 2))
    pts = CORRIDORS[name][0]
    return studs(pts[len(pts) // 2])


def random_point(name, rng):
    if name in ROOMS:
        x, z, w, d = ROOMS[name]
        m = 6  # plan units off the walls
        return studs((rng.uniform(x + m, x + w - m), rng.uniform(z + m, z + d - m)))
    pts = CORRIDORS[name][0]
    i = rng.randrange(len(pts) - 1)
    t = rng.random()
    a, b = pts[i], pts[i + 1]
    return studs((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))


# area graph: neighbours through doors, routes by Dijkstra over door points
NEIGH = {a: [] for a in AREAS}
for a, b, p in DOORS:
    NEIGH[a].append((b, studs(p)))
    NEIGH[b].append((a, studs(p)))


def route(a_area, a_pos, b_area):
    """door points to pass, in order, from a_pos in a_area to anywhere in b_area"""
    if a_area == b_area:
        return []
    best = {a_area: (0.0, a_pos, [])}
    frontier = [(0.0, a_area)]
    while frontier:
        frontier.sort()
        d, here = frontier.pop(0)
        if here == b_area:
            return best[here][2]
        _, pos, path = best[here]
        for nb, door in NEIGH[here]:
            nd = d + dist(pos, door)
            if nb not in best or nd < best[nb][0]:
                best[nb] = (nd, door, path + [(door, nb)])
                frontier.append((nd, nb))
    return []


ROUTES = {}  # cached by (area, area) using the area centre as start (good enough for planning)
for a in AREAS:
    for b in AREAS:
        ROUTES[(a, b)] = route(a, area_centre(a), b)

# ---------------------------------------------------------------- the design and its knobs
DESIGN = {
    "night": 420.0,  # s; one long night (no chapters)
    "timeout_winner": "killer",  # at sunrise the monster gets away ("killer") or the gang lives ("innocents")
    "walk": 25.6,  # studs/s, everyone (measured WalkSpeed)
    "sight": 32.0,  # studs a skeleton sees in the dark (torch), same room only
    "kill_range": 6.0,
    "cooldown": 35.0,
    "first_kill": 20.0,
    "stress": 70.0,  # s without a kill while able -> glow
    "glow": 20.0,
    "clues_active": 6,  # clue spots out at once
    "clue_respawn": 8.0,  # s after a pickup before a new one appears
    "dig": 6.0,  # s to dig one up (like a job)
    "highlight": "until_delivered",  # "until_delivered", or a number of seconds, or 0
    "deliver": "board",  # "board" (Foyer), "boxes" (Foyer, DinoHall, Cafe), "instant"
    "elim_per_clue": 1,  # innocent suspects each delivered clue crosses off the board
    "killer_destroys": True,  # the killer may break a clue it walks past (2 s)
    "unmask_range": 25.0,
    "unmask_time": 3.0,  # s of torch held on them
    "wrong_penalty": 45.0,  # s the torch is broken after a wrong unmask (that suspect is cleared)
    "gamble_at": 2,  # innocents start trying unmasks when this many suspects remain
    "spot_hunt": 0.35,  # per second: chance an innocent who can see the killer in hunt mode knows it's them
    "spot_kill": 0.6,  # chance someone who sees a kill clocks the killer
    "brave": 0.6,  # chance a witness goes for the unmask rather than keeps clue hunting
    "shield_every": 60.0,  # s between ghost shields (0 = off); a shield blocks one kill
    "killer_strategy": "chase",  # "chase" highlighted carriers, "roam", "camp" the board
    "torch_slow": 1.0,  # the killer's speed while someone holds a torch on it (Luigi's Mansion style)
    "group": 0.0,  # chance an innocent picks a clue near another innocent (sticking together)
    "out_to_win": {5: 3, 6: 3, 7: 3, 8: 4, 9: 4, 10: 4, 11: 5, 12: 5},
}
DT = 0.25
BOARD = area_centre("Foyer")
BOXES = [area_centre("Foyer"), area_centre("DinoHall"), area_centre("Cafe")]
BOX_AREAS = ["Foyer", "DinoHall", "Cafe"]


class Agent:
    __slots__ = ("id", "killer", "area", "pos", "path", "goal", "goal_area", "alive", "dead_at",
                 "task", "task_t", "carrying", "knows", "torch_ok_at", "unmask_t", "target",
                 "shield", "delivered", "hunting", "replan_at")

    def __init__(self, i, killer, area, pos):
        self.id, self.killer, self.area, self.pos = i, killer, area, pos
        self.path, self.goal, self.goal_area = [], pos, area
        self.alive, self.dead_at = True, None
        self.task, self.task_t = None, 0.0
        self.carrying = None
        self.knows = False
        self.torch_ok_at = 0.0
        self.unmask_t = 0.0
        self.target = None
        self.shield = False
        self.delivered = 0
        self.hunting = False
        self.replan_at = 0.0


def go(ag, area, pos):
    ag.goal_area, ag.goal = area, pos
    ag.path = list(ROUTES[(ag.area, area)])


def step_move(ag, speed):
    budget = speed * DT
    while budget > 0:
        if ag.path:
            door, nxt = ag.path[0]
            d = dist(ag.pos, door)
            if d <= budget:
                ag.pos, ag.area = door, nxt
                ag.path.pop(0)
                budget -= d
                continue
            t = budget / d
            ag.pos = (ag.pos[0] + (door[0] - ag.pos[0]) * t, ag.pos[1] + (door[1] - ag.pos[1]) * t)
            return
        d = dist(ag.pos, ag.goal)
        if d <= budget:
            ag.pos = ag.goal
            return
        t = budget / d
        ag.pos = (ag.pos[0] + (ag.goal[0] - ag.pos[0]) * t, ag.pos[1] + (ag.goal[1] - ag.pos[1]) * t)
        return


def sees(a, b, sight):
    return a.area == b.area and dist(a.pos, b.pos) <= sight


def play(n, cfg, seed):
    rng = random.Random(seed)
    need = cfg["out_to_win"][n]
    ags = []
    for i in range(n):
        ar = "Foyer"
        ags.append(Agent(i, i == 0, ar, random_point(ar, rng)))
    killer = ags[0]
    inn = ags[1:]
    suspects = set(range(n))  # the board: everyone, the killer included
    clues = []  # [area, pos, taken_by]
    pending = []  # respawn times
    for _ in range(cfg["clues_active"]):
        a = rng.choice(AREAS)
        clues.append([a, random_point(a, rng), None])
    t = 0.0
    kill_ready = cfg["first_kill"]
    last_kill_or_ready = cfg["first_kill"]
    glow_until = -1.0
    frozen_until = 0.0
    next_shield = cfg["shield_every"] if cfg["shield_every"] else 1e9
    st = {"kills": 0, "first_kill": None, "chases": 0, "chase_escapes": 0, "deliveries": 0,
          "unmask_tries": 0, "wrong_unmasks": 0, "blocked": 0, "glows": 0, "destroyed": 0,
          "spotted": 0, "events": 0}
    chasing = None
    winner, reason = None, None

    def deliver_point(ag):
        if cfg["deliver"] == "boxes":
            k = min(range(3), key=lambda k: dist(ag.pos, BOXES[k]) + 300 * (ag.area != BOX_AREAS[k]))
            return BOX_AREAS[k], BOXES[k]
        return "Foyer", BOARD

    owed = [0.0]  # crossings earned but not yet made (elim_per_clue may be a fraction: 0.5 = two clues each)

    def cross_off():
        owed[0] += cfg["elim_per_clue"]
        while owed[0] >= 1:
            owed[0] -= 1
            cands = [i for i in suspects if i != killer.id]
            if cands:
                suspects.discard(rng.choice(cands))

    while winner is None:
        t += DT
        if t >= cfg["night"]:
            winner, reason = cfg["timeout_winner"], "sunrise"
            break
        living = [a for a in inn if a.alive]
        if len(living) == 0 or st["kills"] >= need:
            winner, reason = "killer", "kills"
            break
        # clue respawns
        while pending and pending[0] <= t:
            pending.pop(0)
            a = rng.choice(AREAS)
            clues.append([a, random_point(a, rng), None])
        # ghost shield
        if t >= next_shield:
            next_shield += cfg["shield_every"]
            if any(not a.alive for a in inn):
                c = [a for a in living if not a.shield]
                if c:
                    rng.choice(c).shield = True
        glowing = t < glow_until
        # ------------------------------------------------ innocents
        for a in living:
            # who sees the killer, and do they clock it
            if sees(a, killer, cfg["sight"]) and not a.knows:
                p = 0.0
                if glowing:
                    p = 1.0
                elif killer.hunting:
                    p = cfg["spot_hunt"] * DT
                if p and rng.random() < p:
                    a.knows = True
                    st["spotted"] += 1
            # an unmask in progress
            if a.task == "unmask":
                tgt = ags[a.target]
                if not tgt.alive or tgt.id not in suspects:
                    a.task = None
                elif tgt.area == a.area and dist(a.pos, tgt.pos) <= cfg["unmask_range"]:
                    a.unmask_t += DT
                    if a.unmask_t >= cfg["unmask_time"]:
                        st["unmask_tries"] += 1
                        st["events"] += 1
                        if tgt.killer:
                            winner, reason = "innocents", "unmasked"
                            break
                        st["wrong_unmasks"] += 1
                        suspects.discard(tgt.id)
                        a.torch_ok_at = t + cfg["wrong_penalty"]
                        a.task = None
                    continue
                else:
                    a.unmask_t = 0.0
                    if t >= a.replan_at:
                        go(a, tgt.area, tgt.pos)
                        a.replan_at = t + 1.0
                    step_move(a, cfg["walk"])
                    continue
            # choose what to do
            if a.task is None:
                can_torch = t >= a.torch_ok_at
                remaining = [i for i in suspects if ags[i].alive and i != a.id]
                if can_torch and a.knows and rng.random() < cfg["brave"]:
                    a.task, a.target, a.unmask_t = "unmask", killer.id, 0.0
                elif can_torch and len(remaining) <= cfg["gamble_at"] and remaining:
                    a.task, a.target, a.unmask_t = "unmask", rng.choice(remaining), 0.0
                elif a.carrying is not None:
                    a.task = "deliver"
                    ar, p = deliver_point(a)
                    go(a, ar, p)
                else:
                    free = [c for c in clues if c[2] is None]
                    buddies = [b for b in living if b is not a]
                    anchor = a
                    if buddies and rng.random() < cfg["group"]:
                        anchor = min(buddies, key=lambda b: dist(a.pos, b.pos) + 200 * (b.area != a.area))
                    if free:
                        c = min(free, key=lambda c: dist(anchor.pos, c[1]) + 200 * (c[0] != anchor.area) + rng.random() * 60)
                        c[2] = a.id
                        a.task, a.target = "fetch", c
                        a.task_t = 0.0
                        go(a, c[0], c[1])
                    else:
                        a.task = "wander"
                        ar = rng.choice(AREAS)
                        go(a, ar, random_point(ar, rng))
            if a.task == "fetch":
                c = a.target
                if c not in clues:
                    a.task = None
                    continue
                if a.area == c[0] and dist(a.pos, c[1]) < 2:
                    a.task_t += DT
                    if a.task_t >= cfg["dig"]:
                        clues.remove(c)
                        pending.append(t + cfg["clue_respawn"])
                        pending.sort()
                        a.carrying = t
                        st["events"] += 1
                        if cfg["deliver"] == "instant":
                            a.carrying = None
                            a.delivered += 1
                            st["deliveries"] += 1
                            cross_off()
                        a.task = None
                else:
                    step_move(a, cfg["walk"])
            elif a.task == "deliver":
                ar, p = deliver_point(a)
                if a.area == ar and dist(a.pos, p) < 4:
                    a.carrying = None
                    a.delivered += 1
                    st["deliveries"] += 1
                    st["events"] += 1
                    if chasing is a:
                        st["chase_escapes"] += 1
                        chasing = None
                    cross_off()
                    a.task = None
                else:
                    step_move(a, cfg["walk"])
            elif a.task == "wander":
                step_move(a, cfg["walk"])
                if not a.path and dist(a.pos, a.goal) < 1:
                    a.task = None
        if winner:
            break
        # ------------------------------------------------ the killer
        if t < frozen_until:
            continue
        able = t >= kill_ready
        if able and t - last_kill_or_ready >= cfg["stress"] and not glowing:
            glow_until = t + cfg["glow"]
            st["glows"] += 1
            last_kill_or_ready = t  # the meter starts again after the glow
        living = [a for a in inn if a.alive]
        # whom it's after
        def highlighted(a):
            if a.carrying is None:
                return False
            h = cfg["highlight"]
            return h == "until_delivered" or (isinstance(h, (int, float)) and t - a.carrying <= h)

        targets = [a for a in living if highlighted(a)]
        lit = any(a.task == "unmask" and a.target == killer.id and a.area == killer.area
                  and dist(a.pos, killer.pos) <= cfg["unmask_range"] for a in living)
        kspeed = cfg["walk"] * (cfg["torch_slow"] if lit else 1.0)
        # someone is holding a torch on it: charge them if it can kill, else run for it
        unmaskers = [a for a in living if a.task == "unmask" and a.target == killer.id
                     and a.area == killer.area and dist(a.pos, killer.pos) <= cfg["unmask_range"] + 5]
        if unmaskers and not able:
            if not killer.path:
                nb = rng.choice(NEIGH[killer.area])
                go(killer, nb[0], random_point(nb[0], rng))
            killer.hunting = False
            step_move(killer, kspeed)
            continue
        prey = None
        if unmaskers:
            prey = min(unmaskers, key=lambda a: dist(killer.pos, a.pos))
        elif cfg["killer_strategy"] == "chase" and targets:
            prey = min(targets, key=lambda a: dist(killer.pos, a.pos) + 150 * (a.area != killer.area))
        if prey is None:
            near = [a for a in living if a.area == killer.area]
            if near and able:
                prey = min(near, key=lambda a: dist(killer.pos, a.pos))
        if prey is not None and prey is not chasing and highlighted(prey):
            st["chases"] += 1
            chasing = prey
        # watched by anyone but its prey: it blends in (upright, no hunt mode) and holds the kill,
        # unless stress is nearly full or the prey is about to unmask it
        watchers = [a for a in living if a is not prey and sees(a, killer, cfg["sight"])]
        desperate = able and t - last_kill_or_ready >= 0.8 * cfg["stress"]
        bold = prey is not None and (not watchers or desperate or prey in unmaskers)
        killer.hunting = prey is not None and bold
        if prey is not None:
            if t >= killer.replan_at or killer.goal_area != prey.area:
                go(killer, prey.area, prey.pos)
                killer.replan_at = t + 0.5
            step_move(killer, kspeed)
            if bold and able and killer.area == prey.area and dist(killer.pos, prey.pos) <= cfg["kill_range"]:
                if prey.shield:
                    prey.shield = False
                    st["blocked"] += 1
                    kill_ready = t + cfg["cooldown"]
                    frozen_until = t + 1.5
                    continue
                witnesses = [a for a in living if a is not prey and sees(a, killer, cfg["sight"])]
                prey.alive, prey.dead_at = False, t
                for c in clues:
                    if c[2] == prey.id:
                        c[2] = None  # the clue they were going for is free again
                if prey.carrying is not None:
                    prey.carrying = None  # the clue is lost with them
                if chasing is prey:
                    chasing = None
                st["kills"] += 1
                st["events"] += 1
                if st["first_kill"] is None:
                    st["first_kill"] = t
                kill_ready = t + cfg["cooldown"]
                last_kill_or_ready = kill_ready
                suspects.discard(prey.id)
                for w in witnesses:
                    if rng.random() < cfg["spot_kill"]:
                        w.knows = True
                        st["spotted"] += 1
        else:
            # roam (or camp the board), breaking clues it passes
            if cfg["killer_strategy"] == "camp":
                if killer.area != "Foyer" or dist(killer.pos, BOARD) > 12:
                    if not killer.path:
                        go(killer, "Foyer", BOARD)
                    step_move(killer, kspeed)
            else:
                if not killer.path and dist(killer.pos, killer.goal) < 1:
                    ar = rng.choice(AREAS)
                    go(killer, ar, random_point(ar, rng))
                step_move(killer, kspeed)
            if cfg["killer_destroys"]:
                for c in clues:
                    if c[2] is None and c[0] == killer.area and dist(c[1], killer.pos) < 4:
                        clues.remove(c)
                        pending.append(t + cfg["clue_respawn"])
                        pending.sort()
                        st["destroyed"] += 1
                        break
    # the round's numbers
    end = t
    dead = [a for a in inn if not a.alive]
    dead_share = sum(end - a.dead_at for a in dead) / (len(inn) * end)
    delivered_any = sum(1 for a in inn if a.delivered > 0) / len(inn)
    close = (winner == "innocents" and st["kills"] >= need - 1) or (
        winner == "killer" and len([i for i in suspects if ags[i].alive]) <= 2)
    return {
        "killer_win": 1 if winner == "killer" else 0,
        "reason": reason,
        "length": end,
        "first_kill": st["first_kill"] if st["first_kill"] is not None else end,
        "kills": st["kills"],
        "chases": st["chases"],
        "chase_escapes": st["chase_escapes"],
        "deliveries": st["deliveries"],
        "delivered_any": delivered_any,
        "dead_share": dead_share,
        "unmask_tries": st["unmask_tries"],
        "wrong_unmasks": st["wrong_unmasks"],
        "blocked": st["blocked"],
        "glows": st["glows"],
        "destroyed": st["destroyed"],
        "close": 1 if close else 0,
        "events_per_min": st["events"] / (end / 60),
        "suspects_left": len(suspects),
    }


def summarise(rows):
    out = {}
    keys = rows[0].keys()
    for k in keys:
        if k == "reason":
            reasons = {}
            for r in rows:
                reasons[r["reason"]] = reasons.get(r["reason"], 0) + 1
            out["reasons"] = {a: round(b / len(rows), 3) for a, b in reasons.items()}
            continue
        vals = sorted(r[k] for r in rows)
        out[k] = round(sum(vals) / len(vals), 3)
        if k == "length":
            out["length_median"] = round(vals[len(vals) // 2], 1)
    return out


def run_cfg(args):
    n, cfg, rounds, base_seed = args
    rows = [play(n, cfg, base_seed * 100003 + k) for k in range(rounds)]
    return summarise(rows)


def evaluate(cfg, sizes, rounds, seed=1):
    with Pool() as pool:
        res = pool.map(run_cfg, [(n, cfg, rounds, seed + n) for n in sizes])
    return {n: r for n, r in zip(sizes, res)}


# the targets a fun round should hit (stated, so the ranking can be checked)
TARGETS = {
    "killer_win": (0.45, 0.55),  # either side can win
    "length_median": (240, 420),  # 4-7 minutes
    "dead_share": (0.0, 0.30),  # innocents spend under 30% of the round dead
    "delivered_any": (0.6, 1.0),  # most innocents carry a clue home
    "close": (0.35, 1.0),  # a good share of rounds come down to the wire
}


def score(res):
    """distance from the targets, summed over sizes (0 = every target met at every size)"""
    total = 0.0
    for r in res.values():
        for k, (lo, hi) in TARGETS.items():
            v = r[k]
            span = hi - lo if hi > lo else 1
            if v < lo:
                total += (lo - v) / span
            elif v > hi:
                total += (v - hi) / span
    return round(total, 3)


SIZES = [5, 6, 8, 10, 12]

SWEEP = {
    "night": [300.0, 360.0, 420.0, 480.0],
    "timeout_winner": ["killer", "innocents"],
    "highlight": [0, 5, 10, "until_delivered"],
    "deliver": ["instant", "board", "boxes"],
    "elim_per_clue": [1, 2],
    "cooldown": [25.0, 35.0, 45.0],
    "dig": [4.0, 6.0, 9.0],
    "clues_active": [4, 6, 9],
    "gamble_at": [1, 2, 3],
    "spot_hunt": [0.15, 0.35, 0.6],
    "shield_every": [0, 60.0, 90.0],
    "killer_strategy": ["chase", "roam", "camp"],
}


def main():
    os.makedirs(OUT, exist_ok=True)
    mode = sys.argv[1] if len(sys.argv) > 1 else "base"
    if mode == "base":
        res = evaluate(DESIGN, list(range(5, 13)), 2000)
        out = {"design": DESIGN, "score": score({n: res[n] for n in SIZES}), "by_size": res}
        json.dump(out, open(os.path.join(OUT, "mystery_base.json"), "w"), indent=1, default=str)
        print(json.dumps(out, indent=1, default=str))
    elif mode == "sweep":
        results = {}
        for knob, values in SWEEP.items():
            for v in values:
                cfg = dict(DESIGN)
                cfg[knob] = v
                res = evaluate(cfg, SIZES, 500)
                key = f"{knob}={v}"
                results[key] = {"score": score(res), "by_size": res}
                kw = {n: res[n]["killer_win"] for n in SIZES}
                ln = {n: res[n]["length_median"] for n in SIZES}
                print(key, "score", results[key]["score"], "killer_win", kw, "median_len", ln, flush=True)
        json.dump(results, open(os.path.join(OUT, "mystery_sweep.json"), "w"), indent=1, default=str)
    elif mode == "grid":
        import itertools
        results = {}
        grid = {
            "cooldown": [45.0, 60.0],
            "torch_slow": [1.0, 0.5],
            "unmask": [(25.0, 3.0), (40.0, 2.0)],
            "group": [0.0, 0.6],
        }
        for cd, slow, (rng_, tm), grp in itertools.product(*grid.values()):
            cfg = dict(DESIGN)
            cfg.update({"cooldown": cd, "torch_slow": slow, "unmask_range": rng_, "unmask_time": tm,
                        "group": grp, "killer_strategy": "roam"})
            res = evaluate(cfg, SIZES, 500)
            key = f"cd={cd} slow={slow} unmask={rng_}/{tm} group={grp}"
            results[key] = {"score": score(res), "by_size": res}
            kw = {n: res[n]["killer_win"] for n in SIZES}
            ln = {n: res[n]["length_median"] for n in SIZES}
            print(key, "score", results[key]["score"], "killer_win", kw, "median_len", ln, flush=True)
        json.dump(results, open(os.path.join(OUT, "mystery_grid.json"), "w"), indent=1, default=str)
    elif mode == "best":
        cfg = dict(DESIGN)
        cfg.update(json.loads(sys.argv[2]) if len(sys.argv) > 2 else {})
        res = evaluate(cfg, list(range(5, 13)), 4000, seed=7)
        out = {"design": cfg, "score": score({n: res[n] for n in SIZES}), "by_size": res}
        json.dump(out, open(os.path.join(OUT, "mystery_best.json"), "w"), indent=1, default=str)
        print(json.dumps(out, indent=1, default=str))


if __name__ == "__main__":
    main()
