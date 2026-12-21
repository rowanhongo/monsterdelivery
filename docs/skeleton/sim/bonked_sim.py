"""BONKED round-rules Monte Carlo (draft v1, 2026-11-23).

Event-driven: between events every hazard is constant, so each loop draws the
next kill / discovery / bell from exponentials and takes the earliest event.
Two clocks: `roam` (night time, drives kills, chores, pulses, sunrise) and
`wall` (what a player feels: reveal + roam + meetings).

Run:  python -I bonked_sim.py baseline|sensitivity|tune|robust|calib|all
"""
import json
import math
import os
import random
import sys
from multiprocessing import Pool

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "out")

# ---------------------------------------------------------------- parameters
# Design values: draft v1. Bands are keyed by the smallest player count they
# cover. Draft v1 has no 4-5 band, so 4-5 use the 6-8 numbers.
DESIGN_V1 = {
    "bands": {
        4: dict(cd=25, sun=210, push=5, bells=1, meet=45, pulse_cd=30),
        6: dict(cd=25, sun=210, push=5, bells=1, meet=45, pulse_cd=30),
        9: dict(cd=15, sun=300, push=5, bells=2, meet=55, pulse_cd=20),
    },
    "kill_unlock": 20,
    "post_meet_cd": None,      # None = full cooldown after a meeting (AU rule; draft silent)
    "pulse_unlock": 20,
    "pulse_after_meet": 10,    # prints were wiped; a pulse right away shows nothing
    "bell_after": 45,
    "ghost_push": 5, "ghost_cap": 45,
    "sun_in_meetings": False,  # r1 7.1: sunrise counts roam time only
    "push_mode": "flat",       # "flat": push seconds per chore; "share": push = share*sun/(3*(n-1))
    "push_share": 0.35,
    "splash": 3,               # BONES FOUND / bell card before the meeting
}

BEHAVIOUR = {
    # kills
    "t_hunt6": 20.0,      # mean s for a ready Bonker to find+catch an isolated victim (6 players, chores on)
    "zones": 8,           # named zones; isolation = m*(1-1/Z)^(m-1) (players spread independently)
    "idle_mult": 0.6,     # isolation multiplier once a player's chores are done (they bunch up)
    "p_witnessed": 0.08,  # kill seen by someone (reckless bonk); witness reports at once
    "p_self_report": 0.05,
    "victim_w_claimer": 2.5,  # Bonker prefers a public monocle claimer
    # bodies
    "d6": 20.0,           # mean s from bonk to report with 5 living searchers; scales 5/m
    "p_bell_missing": 0.3,  # scream heard, no pile after 30 s -> bell
    "troll_bell_per_s": 1 / 300,  # per lobby at 8 players, scales n/8
    # chores
    "chore_lo": 15.0, "chore_hi": 40.0,  # roam s per chore incl. travel
    "insp_chore_mult": 1.5,
    "ghost_active": 0.6, "ghost_lo": 12.0, "ghost_hi": 20.0, "ghost_chores": 3,
    # monocle
    "p_near": 0.25,       # Bonker's last-12-s path crosses the 40-stud lens in a pulse
    "c1": 0.10,           # per other-skeleton chance of being within 12 studs of the Bonker
    "s_solo": 0.5,        # red seen -> trail ends on a lone skeleton in view (times 1-crowd)
    "p_group": 0.6,       # of non-solo red sightings: trail ends in a group (else leaves lens)
    "dir_frac": 0.5,      # 'leaves the lens' suspect set = this share of alive others
    "p_use": 0.8,         # Inspector presses the monocle when it comes off cooldown
    "acc1": 0.9, "acc2": 0.7, "acc3": 0.45, "acc_noinfo": 0.15,
    "p_insp_bell": 0.5,   # Inspector with a set of <=2 rings the bell
    "p_pickup": 0.6,      # an innocent picks up a dropped monocle
    # claims
    "p_counter": 0.4,     # Bonker accused by a monocle -> counter-claims
    "p_bonker_fake": 0.08,  # Bonker claims monocle unprompted
    "p_insp_vs_fake": 0.8,  # real Inspector answers a fake claim (and so names the Bonker)
    "p_troll_claim": 0.05,  # an innocent fake-claims for fun
    "p_insp_vs_troll": 0.5,
    # voting
    "lift": 1.5,          # crowd suspect is the Bonker with prob lift/(alive-1)
    "f_crowd": 0.38, "p_skip": 0.45,  # rest votes a random other
    "f_insp": 0.55,       # follow a single monocle claim
    "f_contested": 0.5,   # follow one of two claims (split by trust)
    "f_witness": 0.6,
    "trust_hit": 0.3,     # claimer's trust after their target is cannoned and WAS NOT
    "early_end": 0.4,     # meeting ends early (all voted), at 60-90 % of time
}


def band(design, n):
    keys = sorted(design["bands"])
    k = max(x for x in keys if x <= n)
    return design["bands"][k]


# ------------------------------------------------------------------ one round
def sim_round(n, d, b, rng):
    bd = band(d, n)
    cd = bd["cd"]
    post_cd = bd.get("post_cd", cd if d["post_meet_cd"] is None else d["post_meet_cd"])
    sun = bd["sun"]
    push = bd["push"] if d["push_mode"] == "flat" else d["push_share"] * sun / (3 * (n - 1))
    meet_len = bd["meet"]
    pulse_cd = bd["pulse_cd"]
    bells = bd["bells"]
    win_left = bd.get("win_left", 1)   # Bonker wins when living skeletons <= this
    Z = b["zones"]
    iso5 = 5 * (1 - 1 / Z) ** 4
    expo = rng.expovariate
    rnd = rng.random

    B = 0
    alive = [True] * n
    holder = None if b.get("no_insp") else 1   # monocle holder (None = nobody)
    S = set(range(2, n)) | {B}       # holder's suspect set
    claimed = [False] * n
    trust = [1.0] * n
    chores_left = [0] + [3] * (n - 1)
    sched = []
    for i in range(1, n):
        t = 0.0
        mult = b["insp_chore_mult"] if i == 1 else 1.0
        for _ in range(3):
            t += rng.uniform(b["chore_lo"], b["chore_hi"]) * mult
            sched.append((t, i))
    sched.sort()
    ci = 0
    ghosts = []                      # [next_time, chores_left]
    ghost_push = 0.0
    pushed = 0.0
    sun_extra = 0.0
    roam = 0.0
    wall = 3.0                       # role reveal
    kill_ready = d["kill_unlock"]
    pulse_ready = d["pulse_unlock"]
    bodies = []                      # dicts
    res = dict(kills=0, meetings=0, bells=0, wrong_ej=0, first_kill=None,
               first_acc=None, first_acc_meeting=None, catches=0, solo=0,
               end=None, bonker_win=None, meet_outcomes=[])
    meeting_no = 0

    def nonb_alive():
        return sum(alive[1:])

    def start_ghost(v):
        if v != B and rnd() < b["ghost_active"]:
            ghosts.append([roam + 10 + rng.uniform(b["ghost_lo"], b["ghost_hi"]), b["ghost_chores"]])

    def crowd(m):
        return 1 - (1 - b["c1"]) ** m

    def red_sighting(m, fresh=False):
        """Holder saw red prints: update S, return set size."""
        nonlocal S
        res["catches"] += 1
        others = [x for x in range(n) if alive[x] and x != holder and x != B]
        cr = crowd(m)
        r = rnd()
        p_solo = b["s_solo"] * (1 - cr) * (0.5 if fresh else 1.0)
        if r < p_solo:
            new = {B}
            res["solo"] += 1
        elif r < p_solo + (1 - p_solo) * b["p_group"]:
            k = 2 if rnd() < 0.5 else (3 if rnd() < 0.6 else 4)
            new = {B} | set(rng.sample(others, min(len(others), k - 1)))
        else:
            k = max(2, round(b["dir_frac"] * (len(others) + 1)))
            new = {B} | set(rng.sample(others, min(len(others), k - 1)))
        S = S & new if S else new
        S.add(B)
        return len({x for x in S if alive[x]})

    def meeting(reason, reporter=None):
        nonlocal holder, S, kill_ready, pulse_ready, wall, sun_extra, bodies, meeting_no
        meeting_no += 1
        res["meetings"] += 1
        if reason == "bell":
            res["bells"] += 1
        witnesses = [bd_["witness"] for bd_ in bodies if bd_["witness"] is not None and alive[bd_["witness"]]]
        bodies = []
        alive_ids = [x for x in range(n) if alive[x]]
        na = len(alive_ids)
        claims = {}                  # claimer -> target
        # holder's accusation
        if holder is not None and alive[holder]:
            Se = [x for x in S if alive[x] and x != holder]
            k = len(Se)
            pa = {1: b["acc1"], 2: b["acc2"], 3: b["acc3"]}.get(k, b["acc_noinfo"])
            if rnd() < pa:
                tgt = rng.choice(Se) if k <= 3 else rng.choice([x for x in alive_ids if x != holder])
                claims[holder] = tgt
        # Bonker claim
        if any(t == B for t in claims.values()):
            if rnd() < b["p_counter"]:
                claims[B] = holder
        elif not claims and rnd() < b["p_bonker_fake"]:
            claims[B] = rng.choice([x for x in alive_ids if x != B])
            if holder is not None and alive[holder] and rnd() < b["p_insp_vs_fake"]:
                claims[holder] = B
                S = {B}
        # troll claim
        if rnd() < b["p_troll_claim"]:
            inn = [x for x in alive_ids if x != B and x != holder and x not in claims]
            if inn:
                tr = rng.choice(inn)
                claims[tr] = rng.choice([x for x in alive_ids if x != tr])
                if holder is not None and alive[holder] and holder not in claims and rnd() < b["p_insp_vs_troll"]:
                    claims[holder] = tr
        if holder is not None and holder in claims and res["first_acc"] is None:
            res["first_acc"] = claims[holder] == B
            res["first_acc_meeting"] = meeting_no
        for c in claims:
            claimed[c] = True
        # crowd suspect
        a = min(0.95, b["lift"] / max(1, na - 1))
        C = B if rnd() < a else rng.choice([x for x in alive_ids if x != B])
        witness_acc = len(witnesses) > 0
        votes = {}
        skip = 0
        for v in alive_ids:
            if v == B:
                continue
            tgt = None
            if v in claims:
                tgt = claims[v]
            elif v in witnesses:
                tgt = B
            else:
                if witness_acc and rnd() < b["f_witness"]:
                    tgt = B
                if tgt is None and claims:
                    cl = [c for c in claims if claims[c] != v and c != v]
                    if cl:
                        if len(claims) == 1:
                            c = cl[0]
                            if rnd() < b["f_insp"] * trust[c]:
                                tgt = claims[c]
                        else:
                            if rnd() < b["f_contested"]:
                                w = [trust[c] for c in cl]
                                c = rng.choices(cl, weights=w)[0]
                                tgt = claims[c]
                if tgt is None:
                    r = rnd()
                    if r < b["f_crowd"]:
                        tgt = C if C != v else rng.choice([x for x in alive_ids if x != v])
                    elif r < b["f_crowd"] + b["p_skip"]:
                        tgt = "skip"
                    else:
                        tgt = rng.choice([x for x in alive_ids if x != v])
            if tgt == "skip" or tgt is None:
                skip += 1
            else:
                votes[tgt] = votes.get(tgt, 0) + 1
        # Bonker votes last: pile onto the leading innocent
        inn_votes = [(c, t) for t, c in votes.items() if t != B]
        if B in claims:
            votes[claims[B]] = votes.get(claims[B], 0) + 1
        elif inn_votes:
            mx = max(c for c, _ in inn_votes)
            t = rng.choice([t for c, t in inn_votes if c == mx])
            votes[t] = votes.get(t, 0) + 1
        elif C != B:
            votes[C] = votes.get(C, 0) + 1
        else:
            skip += 1
        ejected = None
        if votes:
            mx = max(votes.values())
            top = [t for t, c in votes.items() if c == mx]
            if len(top) == 1 and mx > skip:
                ejected = top[0]
        # time
        L = meet_len if rnd() > b["early_end"] else meet_len * rng.uniform(0.6, 0.9)
        dt = d["splash"] + L
        wall += dt
        if d["sun_in_meetings"]:
            sun_extra += dt
        res["meet_outcomes"].append(("none" if ejected is None else ("right" if ejected == B else "wrong"), na))
        if ejected == B:
            res["end"], res["bonker_win"] = "ejected", False
            return True
        if ejected is not None:
            res["wrong_ej"] += 1
            alive[ejected] = False
            start_ghost(ejected)
            for c, t in claims.items():
                if t == ejected:
                    trust[c] *= b["trust_hit"]
            if ejected == holder:
                holder = None
                if rnd() < b["p_pickup"]:
                    cand = [x for x in range(1, n) if alive[x]]
                    if cand:
                        holder = rng.choice(cand)
                        S = {x for x in range(n) if alive[x] and x != holder}
        if nonb_alive() <= win_left:
            res["end"], res["bonker_win"] = "1v1", True
            return True
        kill_ready = roam + post_cd
        pulse_ready = roam + d["pulse_after_meet"]
        return False

    bell_left = bells
    troll_rate = b["troll_bell_per_s"] * n / 8
    guard = 0
    while True:
        guard += 1
        if guard > 5000:
            raise RuntimeError("runaway round")
        m = nonb_alive()
        # sunrise
        t_sun = sun - pushed - min(ghost_push, d["ghost_cap"]) - sun_extra
        # kill
        alive_with = sum(1 for i in range(1, n) if alive[i] and chores_left[i] > 0)
        frac = alive_with / m if m else 0
        iso = m * (1 - 1 / Z) ** (m - 1) / iso5 if m > 0 else 0
        lam = iso / b["t_hunt6"] * (b["idle_mult"] + (1 - b["idle_mult"]) * frac)
        t_kill = max(roam, kill_ready) + expo(lam) if lam > 0 else math.inf
        # discovery
        t_disc, body_i = math.inf, None
        for j, bo in enumerate(bodies):
            if bo["disc"] < t_disc:
                t_disc, body_i = bo["disc"], j
        # bells
        t_bell, bell_kind = math.inf, None
        if bell_left > 0:
            for bo in bodies:
                if bo["mbell"] is not None:
                    tb = max(roam, bo["mbell"], d["bell_after"])
                    if tb < t_bell:
                        t_bell, bell_kind = tb, "missing"
            tt = max(roam, d["bell_after"]) + expo(troll_rate)
            if tt < t_bell:
                t_bell, bell_kind = tt, "troll"
        # pulse
        t_pulse = max(roam, pulse_ready) if (holder is not None and alive[holder]) else math.inf
        # chores
        while ci < len(sched) and not alive[sched[ci][1]]:
            ci += 1
        t_chore = sched[ci][0] if ci < len(sched) else math.inf
        t_ghost, gi = math.inf, None
        for j, g in enumerate(ghosts):
            if g[1] > 0 and g[0] < t_ghost:
                t_ghost, gi = g[0], j
        t_next = min(t_kill, t_disc, t_bell, t_pulse, t_chore, t_ghost)
        if t_sun <= t_next:
            wall += max(0.0, t_sun - roam)
            roam = max(roam, t_sun)
            res["end"], res["bonker_win"] = "sunrise", False
            break
        wall += t_next - roam
        roam = t_next
        if t_next == t_chore:
            _, i = sched[ci]
            ci += 1
            chores_left[i] -= 1
            pushed += push
        elif t_next == t_ghost:
            g = ghosts[gi]
            g[1] -= 1
            ghost_push += d["ghost_push"]
            g[0] = roam + rng.uniform(b["ghost_lo"], b["ghost_hi"])
        elif t_next == t_pulse:
            if rnd() < b["p_use"]:
                pulse_ready = roam + pulse_cd
                if rnd() < b["p_near"] * (1 - crowd(m)):
                    k = red_sighting(m)
                    if k <= 2 and bell_left > 0 and roam >= d["bell_after"] and rnd() < b["p_insp_bell"]:
                        bell_left -= 1
                        if meeting("bell"):
                            break
            else:
                pulse_ready = roam + expo(1 / 8)
        elif t_next == t_kill:
            cands = [x for x in range(1, n) if alive[x]]
            w = [b["victim_w_claimer"] if claimed[x] else 1.0 for x in cands]
            v = rng.choices(cands, weights=w)[0]
            alive[v] = False
            res["kills"] += 1
            if res["first_kill"] is None:
                res["first_kill"] = roam
            kill_ready = roam + cd
            start_ghost(v)
            dropped = v == holder
            if dropped:
                holder = None
            witness = None
            others = [x for x in range(1, n) if alive[x]]
            if others and rnd() < b["p_witnessed"]:
                witness = rng.choice(others)
            mm = max(1, nonb_alive())
            if witness is not None:
                disc, rep = roam + 3, witness
            elif rnd() < b["p_self_report"]:
                disc, rep = roam + rng.uniform(3, 8), B
            else:
                disc, rep = roam + 2 + expo(1 / (b["d6"] * 5 / mm * Z / 8)), None
            mbell = roam + 30 if (disc > roam + 30 and rnd() < b["p_bell_missing"]) else None
            bodies.append(dict(t=roam, v=v, witness=witness, disc=disc, rep=rep, mbell=mbell, drop=dropped))
            if nonb_alive() <= win_left:
                res["end"], res["bonker_win"] = "1v1", True
                break
        elif t_next == t_disc:
            bo = bodies[body_i]
            rep = bo["rep"]
            if rep is None or not alive[rep]:
                cands = [x for x in range(1, n) if alive[x]]
                rep = rng.choice(cands)
            if bo["drop"] and rep != B and rnd() < b["p_pickup"]:
                holder = rep
                S = {x for x in range(n) if alive[x] and x != holder}
            # fresh scene: holder reports within print age and the monocle is ready
            if holder is not None and rep == holder and roam - bo["t"] <= 12 and roam >= pulse_ready:
                pulse_ready = roam + pulse_cd
                red_sighting(m, fresh=True)
            if meeting("body", rep):
                break
        elif t_next == t_bell:
            bell_left -= 1
            for bo in bodies:
                bo["mbell"] = None
            if meeting("bell"):
                break
    res["wall"] = wall
    res["roam"] = roam
    return res


# ------------------------------------------------------------- aggregation
def pct(xs, q):
    if not xs:
        return float("nan")
    xs = sorted(xs)
    i = min(len(xs) - 1, max(0, int(round(q * (len(xs) - 1)))))
    return xs[i]


def run(n, d, b, R, seed):
    rng = random.Random(seed)
    W, L, K, M, FA, FA1, ACC, CATCH, SOLO, FK, ENDS, WE, MO = [], [], [], [], [], [], [], [], [], [], {}, [], {"right": 0, "wrong": 0, "none": 0}
    for _ in range(R):
        r = sim_round(n, d, b, rng)
        W.append(1 if r["bonker_win"] else 0)
        L.append(r["wall"])
        K.append(r["kills"])
        M.append(r["meetings"])
        WE.append(r["wrong_ej"])
        ACC.append(1 if r["first_acc"] is not None else 0)
        FA.append(1 if r["first_acc"] else 0)
        FA1.append(1 if (r["first_acc"] and r["first_acc_meeting"] == 1) else 0)
        CATCH.append(1 if r["catches"] > 0 else 0)
        SOLO.append(1 if r["solo"] > 0 else 0)
        if r["first_kill"] is not None:
            FK.append(r["first_kill"])
        ENDS[r["end"]] = ENDS.get(r["end"], 0) + 1
        for o, _na in r["meet_outcomes"]:
            MO[o] += 1
    acc_n = sum(ACC)
    tot_m = sum(MO.values()) or 1
    return dict(
        n=n, R=R,
        bonker_win=sum(W) / R,
        len_mean=sum(L) / R, len_p10=pct(L, .1), len_p50=pct(L, .5), len_p90=pct(L, .9),
        kills=sum(K) / R, meetings=sum(M) / R, wrong_ej=sum(WE) / R,
        insp_first_right_rounds=sum(FA) / R,
        insp_accuses=acc_n / R,
        insp_first_right_given=sum(FA) / acc_n if acc_n else float("nan"),
        insp_right_at_meeting1=sum(FA1) / R,
        insp_catch=sum(CATCH) / R, insp_solo=sum(SOLO) / R,
        first_kill_p50=pct(FK, .5),
        ends={k: v / R for k, v in ENDS.items()},
        meet_right=MO["right"] / tot_m, meet_wrong=MO["wrong"] / tot_m, meet_none=MO["none"] / tot_m,
    )


def _job(args):
    n, d, b, R, seed = args
    return run(n, d, b, R, seed)


def merged(d=None, **over):
    """Copy of the design with top-level or band overrides."""
    dd = json.loads(json.dumps({k: v for k, v in (d or DESIGN_V1).items() if k != "bands"}))
    dd["bands"] = {k: dict(v) for k, v in (d or DESIGN_V1)["bands"].items()}
    for k, v in over.items():
        dd[k] = v
    return dd


def beh(**over):
    bb = dict(BEHAVIOUR)
    bb.update(over)
    return bb


NS = [4, 5, 6, 7, 8, 9, 10, 11, 12]
REPORT_NS = [4, 6, 8, 10, 12]


def sweep(pool, d, b, ns, R, seed=1):
    jobs = [(n, d, b, R, seed * 1000 + n) for n in ns]
    return pool.map(_job, jobs)


# ------------------------------------------------------------------ drivers
def fmt_rows(rows):
    h = "n  Bwin  len_mean p10  p50  p90  kills meet wrongEj  InspRight(rounds) InspAcc% RightGivenAcc meet1Right ends(sun/ej/1v1)  firstKill"
    out = [h]
    for r in rows:
        e = r["ends"]
        out.append(f"{r['n']:<2} {r['bonker_win']:.3f} {r['len_mean']:6.0f} {r['len_p10']:4.0f} {r['len_p50']:4.0f} {r['len_p90']:4.0f}  "
                   f"{r['kills']:.2f} {r['meetings']:.2f} {r['wrong_ej']:.2f}     {r['insp_first_right_rounds']:.3f}         "
                   f"{r['insp_accuses']:.2f}     {r['insp_first_right_given']:.3f}       {r['insp_right_at_meeting1']:.3f}   "
                   f"{e.get('sunrise',0):.2f}/{e.get('ejected',0):.2f}/{e.get('1v1',0):.2f}   {r['first_kill_p50']:.0f}")
    return "\n".join(out)


def save(name, obj):
    os.makedirs(OUT, exist_ok=True)
    with open(os.path.join(OUT, name), "w", encoding="utf-8") as f:
        json.dump(obj, f, indent=1, default=str)


def design_with(bands, **top):
    d = merged(DESIGN_V1, **top)
    d["bands"] = {k: dict(v) for k, v in bands.items()}
    return d


def mode_baseline(pool, R=20000):
    rows = sweep(pool, DESIGN_V1, BEHAVIOUR, NS, R, seed=11)
    print("DRAFT v1 as written (push 5 s/chore flat, 4-5 use 6-8 numbers)")
    print(fmt_rows(rows))
    save("baseline.json", rows)
    # draft v1 with chore push off, to separate the push effect
    rows2 = sweep(pool, design_with({k: dict(v, push=0) for k, v in DESIGN_V1["bands"].items()}), BEHAVIOUR, NS, R // 2, seed=12)
    print("\nDRAFT v1 with chore push 0")
    print(fmt_rows(rows2))
    save("baseline_push0.json", rows2)


def mode_calib(pool, R=20000):
    print("Meeting outcome calibration (share of meetings): right / wrong / none")
    out = {}
    for label, bb in [("no Inspector", beh(no_insp=True, p_bonker_fake=0, p_troll_claim=0, p_witnessed=0)),
                      ("no Inspector, with witnesses", beh(no_insp=True, p_bonker_fake=0, p_troll_claim=0)),
                      ("full model", BEHAVIOUR)]:
        rows = sweep(pool, DESIGN_V1, bb, [6, 8, 10, 12], R // 4, seed=13)
        out[label] = [(r["n"], round(r["meet_right"], 3), round(r["meet_wrong"], 3), round(r["meet_none"], 3)) for r in rows]
        print(label, out[label])
    save("calib.json", out)


def score(rows, tgt_len, len_lo=None):
    pen = 0.0
    for r in rows:
        w = r["bonker_win"]
        pen += 4 * (max(0.0, abs(w - 0.475) - 0.035) / 0.05) ** 2
        if w < 0.40 or w > 0.55:
            pen += 5
        L = r["len_mean"]
        if len_lo is not None and len_lo <= L <= tgt_len:
            pass
        else:
            ref = tgt_len if (len_lo is None or L > tgt_len) else len_lo
            pen += 10 * ((L - ref) / tgt_len) ** 2
        if r["insp_first_right_rounds"] > 0.35:
            pen += 5 + 50 * (r["insp_first_right_rounds"] - 0.35)
    return pen


def _tune_job(args):
    key, combo, top, ns, R, seed = args
    bands = {k: dict(v) for k, v in DESIGN_V1["bands"].items()}
    bands[key] = dict(combo)
    d = design_with(bands, **top)
    return [run(n, d, BEHAVIOUR, R, seed + n) for n in ns]


import itertools


def mode_tune(pool, which, R=1000, keep=12, R2=6000):
    cfg = {
        4: dict(ns=[4, 5], tgt=210, lo=120, grid=dict(cd=[30, 35, 40, 45], sun=[120, 150, 180, 210], push=[0, 2, 4],
                                                      meet=[35, 45], bells=[0, 1], pulse_cd=[30, 40], win_left=[1])),
        6: dict(ns=[6, 7, 8], tgt=210, lo=None, grid=dict(cd=[15, 20, 25, 30], sun=[150, 180, 210, 240], push=[0, 1, 2, 3],
                                                         meet=[35, 45], bells=[1], pulse_cd=[30], win_left=[1])),
        9: dict(ns=[9, 10, 11, 12], tgt=300, lo=None, grid=dict(cd=[8, 10, 12, 15], sun=[240, 300, 360, 420, 480], push=[0, 1, 2],
                                                               meet=[40, 55], bells=[2], pulse_cd=[20], win_left=[1, 2, 3])),
    }[which]
    keys = list(cfg["grid"])
    combos = [dict(zip(keys, vals)) for vals in itertools.product(*[cfg["grid"][k] for k in keys])]
    jobs = []
    for sim_flag in (False, True):
        for c in combos:
            jobs.append((which, c, {"sun_in_meetings": sim_flag}, cfg["ns"], R, 500))
    res = pool.map(_tune_job, jobs, chunksize=4)
    scored = sorted(((score(rows, cfg["tgt"], cfg["lo"]), j[1], j[2]) for j, rows in zip(jobs, res)), key=lambda x: x[0])
    top = scored[:keep]
    jobs2 = [(which, c, t, cfg["ns"], R2, 900) for _, c, t in top]
    res2 = pool.map(_tune_job, jobs2)
    fin = sorted(((score(rows, cfg["tgt"], cfg["lo"]), j[1], j[2], rows) for j, rows in zip(jobs2, res2)), key=lambda x: x[0])
    out = []
    for sc, c, t, rows in fin:
        out.append(dict(score=sc, band=c, top=t, rows=[{k: r[k] for k in ("n", "bonker_win", "len_mean", "len_p50", "kills", "meetings", "insp_first_right_rounds", "insp_first_right_given")} for r in rows]))
        print(f"{sc:7.2f} {c} {t}")
        for r in rows:
            print(f"     n={r['n']:<2} win={r['bonker_win']:.3f} len={r['len_mean']:.0f} p50={r['len_p50']:.0f} kills={r['kills']:.2f} meet={r['meetings']:.2f} insp={r['insp_first_right_rounds']:.3f}/{r['insp_first_right_given']:.3f}")
    save(f"tune_{which}.json", out)
    # also the best combo with win_left forced to 1 (band 9) for comparison
    if which == 9:
        best1 = sorted(((score(rows, cfg["tgt"], cfg["lo"]), j[1], j[2], rows) for j, rows in zip(jobs, res) if j[1]["win_left"] == 1), key=lambda x: x[0])[:5]
        print("\nBest with win_left=1 (draft win rule):")
        for sc, c, t, rows in best1:
            print(f"{sc:7.2f} {c} {t}", [(r['n'], round(r['bonker_win'], 3), round(r['len_mean'])) for r in rows])
        # what 1v1 needs: max-win settings ignoring length
        wins = sorted(((sum(r['bonker_win'] for r in rows) / len(rows), sum(r['len_mean'] for r in rows) / len(rows), j[1], j[2]) for j, rows in zip(jobs, res) if j[1]["win_left"] == 1), key=lambda x: -x[0])[:5]
        print("Highest Bonker win with win_left=1:")
        for w, L, c, t in wins:
            print(f"  win={w:.3f} len={L:.0f} {c} {t}")
        save("tune_9_winleft1.json", dict(best=[(s_, c, t, [(r['n'], r['bonker_win'], r['len_mean']) for r in rows]) for s_, c, t, rows in best1],
                                         maxwin=[(w, L, c, t) for w, L, c, t in wins]))


if __name__ == "__main__":
    mode = sys.argv[1] if len(sys.argv) > 1 else "baseline"
    with Pool(4) as pool:
        if mode == "baseline":
            mode_baseline(pool)
        elif mode == "calib":
            mode_calib(pool)
        elif mode.startswith("tune"):
            mode_tune(pool, int(mode[4:]))
