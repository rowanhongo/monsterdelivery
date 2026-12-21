"""Skeleton round-rules Monte Carlo, rules v2 (2026-11-23).

Reads the round as written in docs/skeleton/rules-v2.md:
  fixed night clock (pauses in meetings), passive detective prints on mess only,
  bone-dust patch at each kill that holds prints until the meeting, no crowd
  cover, no closets, Play Dead (once per night, 15 s), 1 Bell usable any time,
  45 s meetings, detective claims with killer counter-claims, auto-notes,
  killer mess avoidance (costs hunting time), dead detective = no detective.

Event-driven like bonked_sim.py: between events every hazard is constant, so
each loop draws the next kill / sighting / discovery / bell from exponentials
and takes the earliest event. Two clocks: `roam` (night clock) and `wall`
(role card + roam + meetings).

DESIGN = the game's numbers (ours to tune). BEHAVIOUR = how players act
(estimates; stress-tested by `sens`).

Run (from this folder):  python -I skeleton_sim_v2.py MODE
  baseline    rules as written (1 vs 1, fade 8) and three contrasts -> out/v2_baseline.json
  explore     win threshold K x cooldown x night grid        -> out/v2_explore.json
  explore2    "3 out" rule x mess x fade x cooldown x night   -> out/v2_explore2.json
  explore3    per-size cooldown x mess x fade (night 150)     -> out/v2_explore3.json
  explore4    pure "3 out", mess 1/3, night 165/180           -> out/v2_explore4.json
  candidates  four near-final designs, 20k rounds per size    -> out/v2_candidates.json
  final       RECOMMENDED, 40k rounds per size                -> out/v2_final.json
  sens        every behaviour value x0.5 and x1.5             -> out/v2_sensitivity.json
  recover     can the cooldown alone undo the worst shifts?   -> out/v2_recover.json
  all         baseline + final + sens
"""
import json
import math
import os
import random
import sys
from multiprocessing import Pool

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "out")
NS = [4, 5, 6, 7, 8, 9, 10, 11, 12]

# ---------------------------------------------------------------- parameters
# Design values. A value can be a number, or a dict {n: value} to scale with
# lobby size. Win rule: the Bad Bone wins when living skeletons (itself
# included) <= max(2, n - out_to_win). out_to_win=None means 1 vs 1.
DESIGN = {
    "night": 180.0,        # s of night clock to sunrise (pauses in meetings)
    "cd": 25.0,            # kill cooldown s (also applied after every meeting)
    "kill_unlock": 20.0,   # first clonk unlocks at this night time
    "mess": 1 / 3,         # share of floor that is messy
    "fade": 8.0,           # s a print lasts on mess
    "out_to_win": None,    # None = 1 vs 1; X = "X skeletons out, or 1 vs 1"
    "win_living": None,    # optional explicit K (living <= K); overrides out_to_win
    "floor_1v1": True,     # with out_to_win: also win at 1 vs 1 (False: X out, even if that is everyone)
    "pd_len": 15.0,        # Play Dead max length
    "meet": 45.0,          # meeting length
    "splash": 3.0,         # BONES FOUND / bell card before the meeting
    "card": 4.0,           # cannon + "WAS / WAS NOT" card after the meeting
    "bells": 1,
    "role_card": 3.0,
}

BEHAVIOUR = {
    # --- hunting
    "t_hunt6": 20.0,       # mean s for a ready killer to find+catch a lone victim (6 players)
    "zones": 8,            # museum zones; lone-victim count = m*(1-1/Z)^(m-1)
    "avoid": 0.5,          # share of mess steps the killer manages to avoid
    "avoid_cost": 1.5,     # hunt time x (1 + avoid_cost*avoid*mess)
    "p_witness6": 0.08,    # chance a clonk is seen, at 6 players; per-other scaling
    "victim_w_claimer": 2.5,  # killer prefers a public detective claimer
    "pd_w": 2.0,           # a skeleton playing dead is this much likelier to be the victim
    # --- bodies and Play Dead
    "d6": 15.0,            # mean s scream -> report with 5 living searchers; scales 5/m
    "det_find_w": 1.5,     # detective's weight among searchers (goes looking for dust)
    "p_self_report": 0.05,
    "p_bell_missing": 0.3,  # scream heard, no pile after 30 s -> bell
    "troll_bell_per_s": 1 / 300,  # per lobby at 8 players, scales n/8
    "p_pd": 0.5,           # share of innocents who play dead once in a night
    "fake_vis": 0.5,       # fake piles found at this share of a real pile's rate (no scream)
    "c_sike": 4.0,         # s a SIKE costs the search for any real pile that is out
    # --- detective
    "t_see": 90.0,         # mean s between live odd-print sightings (no avoidance, mess 1/3, fade 8)
    "t_view": 4.0,         # killer still in view if the freshest print is younger than this
    "q_near": 0.15,        # each other skeleton is near the trail end with this chance
    "p_dir": 0.3,          # killer out of view: trail direction still splits suspects
    "dir_frac": 0.5,
    "acc1": 0.9, "acc2": 0.7, "acc3": 0.45, "acc_noinfo": 0.15,
    "p_det_bell": 0.5,     # detective with <=2 suspects rings the bell
    # --- claims
    "p_counter": 0.4,      # killer named by a detective claim counter-claims
    "p_fake_claim": 0.08,  # killer claims detective unprompted
    "p_det_vs_fake": 0.8,
    "p_troll_claim": 0.05,
    "p_det_vs_troll": 0.5,
    "p_k_dodge": 0.5,      # killer about to be pinned by a sighting plays dead (once a night)
    # --- voting (v1 values, calibrated to AU-like meeting outcomes)
    "lift": 1.5, "f_crowd": 0.38, "p_skip": 0.45,
    "f_det": 0.55, "f_contested": 0.5, "f_witness": 0.6, "trust_hit": 0.3,
}

# Parameters the sensitivity sweep moves (+/-50 %). zones is an integer.
SENS_KEYS = ["t_hunt6", "zones", "avoid", "avoid_cost", "p_witness6", "victim_w_claimer", "pd_w",
             "d6", "det_find_w", "p_self_report", "p_bell_missing", "troll_bell_per_s",
             "p_pd", "fake_vis", "c_sike", "t_see", "t_view", "q_near", "p_dir", "dir_frac",
             "acc1", "acc2", "acc3", "acc_noinfo", "p_det_bell", "p_counter", "p_fake_claim",
             "p_det_vs_fake", "p_troll_claim", "p_det_vs_troll", "p_k_dodge",
             "lift", "f_crowd", "p_skip", "f_det", "f_contested", "f_witness", "trust_hit"]
PROB_KEYS = {"avoid", "p_witness6", "p_self_report", "p_bell_missing", "p_pd", "fake_vis", "q_near",
             "p_dir", "dir_frac", "acc1", "acc2", "acc3", "acc_noinfo", "p_det_bell", "p_counter",
             "p_fake_claim", "p_det_vs_fake", "p_troll_claim", "p_det_vs_troll", "p_k_dodge",
             "f_crowd", "p_skip", "f_det", "f_contested", "f_witness", "trust_hit"}


def val(d, key, n):
    v = d[key]
    return v[n] if isinstance(v, dict) else v


# ------------------------------------------------------------------ one round
def sim_round(n, d, b, rng):
    night = val(d, "night", n)
    cd = val(d, "cd", n)
    mess = val(d, "mess", n)
    fade = val(d, "fade", n)
    K = val(d, "win_living", n) if d.get("win_living") is not None else None
    if K is None:
        X = val(d, "out_to_win", n)
        K = 2 if X is None else (max(2, n - X) if d.get("floor_1v1", True) else max(1, n - X))
    meet_dt = d["splash"] + d["meet"] + d["card"]
    Z = b["zones"]
    iso5 = 5 * (1 - 1 / Z) ** 4
    expo = rng.expovariate
    rnd = rng.random
    hunt_mult = 1 + b["avoid_cost"] * b["avoid"] * mess
    lam_see = (mess * (1 - b["avoid"]) * 3) * (fade / 8.0) / b["t_see"]
    w1 = 1 - (1 - b["p_witness6"]) ** (1 / 4)   # per-other witness chance

    B = 0
    alive = [True] * n
    det = None if b.get("no_det") else 1
    S = set(range(n)) - {1}               # detective's suspects (all but self)
    claimed = [False] * n
    trust = [1.0] * n
    k_pd_used = False
    # Play Dead schedule for innocents (detective included)
    pd_sched = []
    for i in range(1, n):
        if rnd() < b["p_pd"]:
            pd_sched.append((rng.uniform(d["kill_unlock"] * 0.5, night), i))
    pd_sched.sort()
    pi = 0
    fakes = {}                            # player -> [end_time, disc_time]
    bodies = []
    roam = 0.0
    wall = d["role_card"]
    kill_ready = d["kill_unlock"]
    bell_left = d["bells"]
    troll_rate = b["troll_bell_per_s"] * n / 8
    res = dict(kills=0, meetings=0, bells=0, wrong_ej=0, first_acc=None, first_acc_meeting=None,
               saw=0, saw_live=0, saw_scene=0, solo=0, sikes=0, dodges=0, end=None, kwin=None, det_died=False)
    meeting_no = 0

    def living():
        return sum(alive)

    def m_inn():
        return sum(alive[1:])

    def sighting(in_view):
        """Detective saw odd prints; update S. Returns resulting set size."""
        nonlocal S, k_pd_used, kill_ready
        res["saw"] += 1
        others = [x for x in range(n) if alive[x] and x != det and x != B]
        new = None
        if in_view:
            new = {B} | {x for x in others if rnd() < b["q_near"]}
        elif rnd() < b["p_dir"]:
            k = max(1, round(b["dir_frac"] * len(others)))
            new = {B} | set(rng.sample(others, min(len(others), k)))
        if new is not None:
            cand = S & new
            cand.add(B)
            live_c = {x for x in cand if alive[x] and x != det}
            if len(live_c) <= 2 and not k_pd_used and rnd() < b["p_k_dodge"]:
                k_pd_used = True          # flops into a pile: the trail ends at "a victim"
                res["dodges"] += 1
                kill_ready = max(kill_ready, roam + d["pd_len"])
            else:
                S = cand
                if len(live_c) == 1:
                    res["solo"] += 1
        return len({x for x in S if alive[x] and x != det})

    def meeting(reason):
        nonlocal det, S, kill_ready, wall, bodies, meeting_no, fakes
        meeting_no += 1
        res["meetings"] += 1
        if reason == "bell":
            res["bells"] += 1
        witnesses = [bo["witness"] for bo in bodies if bo["witness"] is not None and alive[bo["witness"]]]
        bodies = []
        fakes = {}
        ids = [x for x in range(n) if alive[x]]
        na = len(ids)
        claims = {}
        if det is not None and alive[det]:
            Se = [x for x in S if alive[x] and x != det]
            k = len(Se)
            pa = {1: b["acc1"], 2: b["acc2"], 3: b["acc3"]}.get(k, b["acc_noinfo"])
            if rnd() < pa:
                tgt = rng.choice(Se) if k <= 3 else rng.choice([x for x in ids if x != det])
                claims[det] = tgt
        if any(t == B for t in claims.values()):
            if rnd() < b["p_counter"]:
                claims[B] = det
        elif not claims and rnd() < b["p_fake_claim"]:
            claims[B] = rng.choice([x for x in ids if x != B])
            if det is not None and alive[det] and rnd() < b["p_det_vs_fake"]:
                claims[det] = B
                S = {B}
        if rnd() < b["p_troll_claim"]:
            inn = [x for x in ids if x != B and x != det and x not in claims]
            if inn:
                tr = rng.choice(inn)
                claims[tr] = rng.choice([x for x in ids if x != tr])
                if det is not None and alive[det] and det not in claims and rnd() < b["p_det_vs_troll"]:
                    claims[det] = tr
        if det is not None and det in claims and res["first_acc"] is None:
            res["first_acc"] = claims[det] == B
            res["first_acc_meeting"] = meeting_no
        for c in claims:
            claimed[c] = True
        a = min(0.95, b["lift"] / max(1, na - 1))
        C = B if rnd() < a else rng.choice([x for x in ids if x != B])
        votes, skip = {}, 0
        for v in ids:
            if v == B:
                continue
            tgt = None
            if v in claims:
                tgt = claims[v]
            elif v in witnesses:
                tgt = B
            else:
                if witnesses and rnd() < b["f_witness"]:
                    tgt = B
                if tgt is None and claims:
                    cl = [c for c in claims if claims[c] != v and c != v]
                    if cl:
                        if len(claims) == 1:
                            if rnd() < b["f_det"] * trust[cl[0]]:
                                tgt = claims[cl[0]]
                        elif rnd() < b["f_contested"]:
                            c = rng.choices(cl, weights=[trust[c] for c in cl])[0]
                            tgt = claims[c]
                if tgt is None:
                    r = rnd()
                    if r < b["f_crowd"]:
                        tgt = C if C != v else rng.choice([x for x in ids if x != v])
                    elif r < b["f_crowd"] + b["p_skip"]:
                        tgt = "skip"
                    else:
                        tgt = rng.choice([x for x in ids if x != v])
            if tgt == "skip" or tgt is None:
                skip += 1
            else:
                votes[tgt] = votes.get(tgt, 0) + 1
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
        wall += meet_dt
        if ejected == B:
            res["end"], res["kwin"] = "ejected", False
            return True
        if ejected is not None:
            res["wrong_ej"] += 1
            alive[ejected] = False
            for c, t in claims.items():
                if t == ejected:
                    trust[c] *= b["trust_hit"]
            if ejected == det:
                det = None
        if living() <= K:
            res["end"], res["kwin"] = "threshold", True
            return True
        kill_ready = roam + cd
        return False

    guard = 0
    while True:
        guard += 1
        if guard > 5000:
            raise RuntimeError("runaway round")
        m = m_inn()
        nfake = len(fakes)
        # kill
        iso = m * (1 - 1 / Z) ** (m - 1) / iso5 if m > 0 else 0
        lam = iso / (b["t_hunt6"] * hunt_mult)
        t_kill = max(roam, kill_ready) + expo(lam) if lam > 0 else math.inf
        # live sighting
        det_up = det is not None and alive[det] and det not in fakes
        t_see = roam + expo(lam_see) if det_up and lam_see > 0 else math.inf
        # real-pile discovery
        t_disc, body_i = math.inf, None
        for j, bo in enumerate(bodies):
            if bo["disc"] < t_disc:
                t_disc, body_i = bo["disc"], j
        # fake piles: found or get up
        t_fake, fake_p, fake_kind = math.inf, None, None
        for p, (te, td) in fakes.items():
            if td < t_fake:
                t_fake, fake_p, fake_kind = td, p, "found"
            if te < t_fake:
                t_fake, fake_p, fake_kind = te, p, "up"
        # play dead starts
        while pi < len(pd_sched) and not alive[pd_sched[pi][1]]:
            pi += 1
        t_pd = max(roam, pd_sched[pi][0]) if pi < len(pd_sched) else math.inf
        # bell
        t_bell, bell_kind = math.inf, None
        if bell_left > 0:
            for bo in bodies:
                if bo["mbell"] is not None and max(roam, bo["mbell"]) < t_bell:
                    t_bell, bell_kind = max(roam, bo["mbell"]), "missing"
            tt = roam + expo(troll_rate)
            if tt < t_bell:
                t_bell, bell_kind = tt, "troll"
        t_next = min(t_kill, t_see, t_disc, t_fake, t_pd, t_bell)
        if night <= t_next:
            wall += max(0.0, night - roam)
            roam = night
            res["end"], res["kwin"] = "sunrise", False
            break
        wall += t_next - roam
        roam = t_next
        if t_next == t_pd:
            _, i = pd_sched[pi]
            pi += 1
            mm = max(1, m)
            fakes[i] = [roam + d["pd_len"], roam + 2 + expo(1 / (b["d6"] * 5 / mm * Z / 8 / b["fake_vis"]))]
        elif t_next == t_fake:
            del fakes[fake_p]
            if fake_kind == "found":
                res["sikes"] += 1
                for bo in bodies:
                    bo["disc"] += b["c_sike"]
        elif t_next == t_see:
            res["saw_live"] += 1
            age = rng.uniform(0, fade)
            k = sighting(age < b["t_view"])
            if k <= 2 and bell_left > 0 and rnd() < b["p_det_bell"]:
                bell_left -= 1
                if meeting("bell"):
                    break
        elif t_next == t_kill:
            cands = [x for x in range(1, n) if alive[x]]
            w = [(b["victim_w_claimer"] if claimed[x] else 1.0) * (b["pd_w"] if x in fakes else 1.0) for x in cands]
            v = rng.choices(cands, weights=w)[0]
            alive[v] = False
            fakes.pop(v, None)
            res["kills"] += 1
            kill_ready = roam + cd
            if v == det:
                det = None
                res["det_died"] = True
            others = [x for x in range(1, n) if alive[x]]
            witness = None
            if others and rnd() < 1 - (1 - w1) ** len(others):
                witness = rng.choice(others)
            mm = max(1, m_inn())
            if witness is not None:
                disc, rep = roam + 3, witness
            elif rnd() < b["p_self_report"]:
                disc, rep = roam + rng.uniform(3, 8), B
            else:
                disc, rep = roam + 2 + expo(1 / (b["d6"] * 5 / mm * Z / 8)), None
            mbell = roam + 30 if (disc > roam + 30 and rnd() < b["p_bell_missing"]) else None
            bodies.append(dict(t=roam, witness=witness, disc=disc, rep=rep, mbell=mbell))
            if living() <= K:
                res["end"], res["kwin"] = "threshold", True
                break
        elif t_next == t_disc:
            bo = bodies[body_i]
            rep = bo["rep"]
            if rep is None or not alive[rep]:
                cands = [x for x in range(1, n) if alive[x] and x not in fakes]
                if not cands:
                    cands = [x for x in range(1, n) if alive[x]]
                w = [b["det_find_w"] if x == det else 1.0 for x in cands]
                rep = rng.choices(cands, weights=w)[0]
            if det is not None and rep == det:
                # bone dust holds the killer's trail until the meeting
                res["saw_scene"] += 1
                sighting(roam - bo["t"] < b["t_view"] + 1)
            if meeting("body"):
                break
        elif t_next == t_bell:
            bell_left -= 1
            if meeting("bell"):
                break
    res["wall"] = wall
    res["roam"] = roam
    return res


# ------------------------------------------------------------- aggregation
def pct(xs, q):
    xs = sorted(xs)
    if not xs:
        return float("nan")
    i = min(len(xs) - 1, max(0, int(round(q * (len(xs) - 1)))))
    return xs[i]


def run(n, d, b, R, seed):
    rng = random.Random(seed)
    W, L, K, M, FA, ACC, SAW, SAWL, SAWS, SOLO, WE, DD, SIKE, DODGE = ([] for _ in range(14))
    ends = {}
    for _ in range(R):
        r = sim_round(n, d, b, rng)
        W.append(1 if r["kwin"] else 0)
        L.append(r["wall"])
        K.append(r["kills"])
        M.append(r["meetings"])
        WE.append(r["wrong_ej"])
        ACC.append(1 if r["first_acc"] is not None else 0)
        FA.append(1 if r["first_acc"] else 0)
        SAW.append(1 if r["saw"] > 0 else 0)
        SAWL.append(r["saw_live"])
        SAWS.append(r["saw_scene"])
        SOLO.append(1 if r["solo"] > 0 else 0)
        DD.append(1 if r["det_died"] else 0)
        SIKE.append(r["sikes"])
        DODGE.append(r["dodges"])
        ends[r["end"]] = ends.get(r["end"], 0) + 1
    acc_n = sum(ACC)
    return dict(
        n=n, R=R,
        kwin=sum(W) / R,
        saw=sum(SAW) / R,
        acc_right=sum(FA) / R,
        accuses=acc_n / R,
        acc_right_given=sum(FA) / acc_n if acc_n else float("nan"),
        wall_p50=pct(L, .5), wall_p90=pct(L, .9), wall_mean=sum(L) / R,
        kills=sum(K) / R, meetings=sum(M) / R, wrong_ej=sum(WE) / R,
        live_sightings=sum(SAWL) / R, scene_sightings=sum(SAWS) / R, solo=sum(SOLO) / R,
        det_killed=sum(DD) / R, sikes=sum(SIKE) / R, dodges=sum(DODGE) / R,
        ends={k: v / R for k, v in ends.items()},
    )


def _job(args):
    n, d, b, R, seed = args
    return run(n, d, b, R, seed)


def sweep(pool, d, b, R, seed=1, ns=NS):
    return pool.map(_job, [(n, d, b, R, seed * 1000 + n) for n in ns])


def dmerge(**over):
    d = json.loads(json.dumps(DESIGN))
    d.update(over)
    return d


def bmerge(**over):
    bb = dict(BEHAVIOUR)
    bb.update(over)
    return bb


def save(name, obj):
    os.makedirs(OUT, exist_ok=True)
    with open(os.path.join(OUT, name), "w", encoding="utf-8") as f:
        json.dump(obj, f, indent=1, default=str)


def fmt(rows):
    h = " n  Kwin  saw   accR  accR|a  p50  p90  kills meet wrongEj  live scene det_dead  ends"
    out = [h]
    for r in rows:
        e = r["ends"]
        out.append(f"{r['n']:>2} {r['kwin']:.3f} {r['saw']:.3f} {r['acc_right']:.3f} {r['acc_right_given']:.3f} "
                   f"{r['wall_p50']:4.0f} {r['wall_p90']:4.0f}  {r['kills']:.2f} {r['meetings']:.2f} {r['wrong_ej']:.2f}   "
                   f"{r['live_sightings']:.2f} {r['scene_sightings']:.2f} {r['det_killed']:.2f}   "
                   f"sun {e.get('sunrise', 0):.2f} ej {e.get('ejected', 0):.2f} thr {e.get('threshold', 0):.2f}")
    return "\n".join(out)


# ------------------------------------------------------------------ targets
def checks(r):
    return dict(win=0.40 <= r["kwin"] <= 0.55, saw=r["saw"] >= 0.70, acc=r["acc_right"] <= 0.35,
                p50=165 <= r["wall_p50"] <= 255, p90=r["wall_p90"] <= 300)


def score(rows):
    pen = 0.0
    for r in rows:
        w = r["kwin"]
        pen += 4 * (max(0.0, abs(w - 0.475) - 0.03) / 0.05) ** 2 + (5 if not 0.40 <= w <= 0.55 else 0)
        pen += 3 * max(0.0, 0.72 - r["saw"]) * 20
        pen += 3 * max(0.0, r["acc_right"] - 0.34) * 20
        pen += 3 * (max(0.0, r["wall_p90"] - 295) / 15) ** 2
        pen += 2 * (max(0.0, 180 - r["wall_p50"], r["wall_p50"] - 240) / 20) ** 2
    return pen


# ------------------------------------------------------------------ the recommended design
# Filled in from `tune` output (see r2-balance.md).
CD_A = {4: 5, 5: 25, 6: 35, 7: 35, 8: 40, 9: 40, 10: 40, 11: 40, 12: 40}
RECOMMENDED = dmerge(
    night=165.0,           # 2:45 of night clock
    mess=1 / 3,            # a third of the floor (unchanged from the rules)
    fade=30.0,             # the one footprint knob turned (rules said 8)
    out_to_win=3,          # "3 skeletons out (clonked or fired) and the Bad Bone wins"
    floor_1v1=False,       # no 1-vs-1 exception: at 4 players that means all 3
    cd={k: float(v) for k, v in CD_A.items()},
)


def mode_candidates(pool, R=20000):
    cands = {
        "A cd 5/20/35/35/40..": dmerge(**{**RECOMMENDED, "cd": {**RECOMMENDED["cd"], 5: 20.0}}),
        "B (recommended) cd 5/25/35/35/40..": RECOMMENDED,
        "C cd 5/20/35x3/40..": dmerge(**{**RECOMMENDED, "cd": {**RECOMMENDED["cd"], 5: 20.0, 8: 35.0}}),
        "D 3-out-or-1v1, cd 55 at 4": dmerge(**{**RECOMMENDED, "floor_1v1": True, "cd": {**RECOMMENDED["cd"], 4: 55.0}}),
    }
    out = {}
    for label, d in cands.items():
        rows = sweep(pool, d, BEHAVIOUR, R, seed=41)
        print(label)
        print(fmt(rows))
        out[label] = dict(design=d, rows=rows)
    save("v2_candidates.json", out)


# ------------------------------------------------------------------ drivers
def mode_baseline(pool, R=10000):
    out = {}
    for label, d in [("rules as written: 1v1, night 180, cd 25, fade 8", DESIGN),
                     ("1v1, night 240, cd 15, fade 8", dmerge(night=240.0, cd=15.0)),
                     ("recommended but 1v1 win rule", dmerge(**{**RECOMMENDED, "out_to_win": None})),
                     ("recommended but fade 8", dmerge(**{**RECOMMENDED, "fade": 8.0}))]:
        rows = sweep(pool, d, BEHAVIOUR, R, seed=11)
        print(label)
        print(fmt(rows))
        out[label] = rows
    save("v2_baseline.json", out)


def _tune_job(args):
    d, ns, R, seed = args
    return [run(n, d, BEHAVIOUR, R, seed + n) for n in ns]


def mode_explore(pool, R=2000):
    """Per lobby size, scan the win threshold K and the cooldown, for a few nights."""
    out = []
    for night in (120.0, 150.0, 180.0):
        for mess in (0.35,):
            jobs, keys = [], []
            for n in NS:
                for K in range(2, max(3, n - 1)):
                    for cd in (10, 15, 20, 25, 30):
                        d = dmerge(night=night, cd=float(cd), mess=mess, win_living=K)
                        jobs.append((d, [n], R, 77))
                        keys.append((n, K, cd))
            res = pool.map(_tune_job, jobs, chunksize=8)
            for (n, K, cd), rows in zip(keys, res):
                r = rows[0]
                out.append(dict(night=night, mess=mess, n=n, K=K, cd=cd, **{k: r[k] for k in
                                ("kwin", "saw", "acc_right", "wall_p50", "wall_p90", "kills", "meetings")}))
            print(f"night={night} mess={mess} done")
    save("v2_explore.json", out)


def mode_explore2(pool, R=3000):
    """Fixed 'X out' rule; scan mess, fade, cooldown, night."""
    out = []
    jobs, keys = [], []
    for night in (135.0, 150.0, 165.0):
        for mess in (0.35, 0.45):
            for fade in (8.0, 12.0, 16.0):
                for cd in (20.0, 25.0, 30.0):
                    for floor in (True, False):
                        d = dmerge(night=night, cd=cd, mess=mess, fade=fade, out_to_win=3, floor_1v1=floor)
                        for n in NS:
                            if floor is False and n > 4:
                                continue
                            jobs.append((d, [n], R, 91))
                            keys.append(dict(night=night, mess=mess, fade=fade, cd=cd, floor=floor, n=n))
    res = pool.map(_tune_job, jobs, chunksize=4)
    for k, rows in zip(keys, res):
        r = rows[0]
        out.append(dict(**k, **{kk: r[kk] for kk in ("kwin", "saw", "acc_right", "wall_p50", "wall_p90", "kills", "meetings", "det_killed")}))
    save("v2_explore2.json", out)


CD_GRID = {4: (30, 35, 40, 45, 50), 5: (10, 15, 20, 25)}


def mode_explore3(pool, R=3000, night=150.0, messes=(0.35, 0.40, 0.45), fades=(16.0, 20.0, 24.0, 30.0),
                  name="v2_explore3.json"):
    """'3 out, or 1 vs 1'; per-size cooldown grid; scan mess and fade."""
    out = []
    jobs, keys = [], []
    for mess in messes:
        for fade in fades:
            for n in NS:
                for cd in CD_GRID.get(n, (20, 25, 30)):
                    d = dmerge(night=night, cd=float(cd), mess=mess, fade=fade, out_to_win=3)
                    jobs.append((d, [n], R, 93))
                    keys.append(dict(night=night, mess=mess, fade=fade, cd=cd, n=n))
    res = pool.map(_tune_job, jobs, chunksize=4)
    for k, rows in zip(keys, res):
        r = rows[0]
        out.append(dict(**k, **{kk: r[kk] for kk in ("kwin", "saw", "acc_right", "wall_p50", "wall_p90", "kills", "meetings", "det_killed")}))
    save(name, out)


def mode_explore4(pool, R=3000):
    """Pure '3 out' rule (no 1 vs 1 exception), mess a third; scan night, fade, per-size cooldown."""
    grid = {4: (3, 5, 8, 12), 5: (10, 15, 20, 25)}
    jobs, keys = [], []
    for night in (165.0, 180.0):
        for fade in (24.0, 30.0):
            for n in NS:
                for cd in grid.get(n, (25, 30, 35, 40)):
                    d = dmerge(night=night, cd=float(cd), mess=1 / 3, fade=fade, out_to_win=3, floor_1v1=False)
                    jobs.append((d, [n], R, 95))
                    keys.append(dict(night=night, mess=1 / 3, fade=fade, cd=cd, n=n))
    res = pool.map(_tune_job, jobs, chunksize=4)
    out = []
    for k, rows in zip(keys, res):
        r = rows[0]
        out.append(dict(**k, **{kk: r[kk] for kk in ("kwin", "saw", "acc_right", "wall_p50", "wall_p90", "kills", "meetings", "det_killed")}))
    save("v2_explore4.json", out)


def mode_final(pool, d=None, R=40000, name="v2_final.json", label="RECOMMENDED"):
    d = d or RECOMMENDED
    rows = sweep(pool, d, BEHAVIOUR, R, seed=21)
    print(label)
    print(fmt(rows))
    for r in rows:
        r["checks"] = checks(r)
    save(name, dict(design=d, behaviour=BEHAVIOUR, rows=rows))
    return rows


def mode_sens(pool, d=None, R=5000):
    d = d or RECOMMENDED
    jobs, keys = [], []
    for k in SENS_KEYS:
        for f in (0.5, 1.5):
            v = BEHAVIOUR[k] * f
            if k == "zones":
                v = int(round(v))
            if k in PROB_KEYS:
                v = min(v, 0.99)
            bb = bmerge(**{k: v})
            if k in ("f_crowd", "p_skip") and bb["f_crowd"] + bb["p_skip"] > 1:
                other = "p_skip" if k == "f_crowd" else "f_crowd"
                bb[other] = 1 - bb[k]
            for n in NS:
                jobs.append((n, d, bb, R, 31000 + n))
                keys.append((k, f, v, n))
    res = pool.map(_job, jobs, chunksize=4)
    table = {}
    for (k, f, v, n), r in zip(keys, res):
        table.setdefault(k, {}).setdefault(str(f), dict(value=v, rows=[]))["rows"].append(
            {kk: r[kk] for kk in ("n", "kwin", "saw", "acc_right", "wall_p50", "wall_p90")})
    summary = []
    for k in SENS_KEYS:
        for f in ("0.5", "1.5"):
            rows = table[k][f]["rows"]
            ws = [r["kwin"] for r in rows]
            fails = sum(1 for r in rows for c in checks(r).values() if not c)
            summary.append(dict(key=k, factor=f, value=table[k][f]["value"], kwin_min=min(ws), kwin_max=max(ws),
                                saw_min=min(r["saw"] for r in rows), acc_max=max(r["acc_right"] for r in rows),
                                p50_min=min(r["wall_p50"] for r in rows), p50_max=max(r["wall_p50"] for r in rows),
                                p90_max=max(r["wall_p90"] for r in rows), fails=fails))
    for s in summary:
        print(f"{s['key']:>18} x{s['factor']} ({s['value']:.3g}): win {s['kwin_min']:.2f}-{s['kwin_max']:.2f} "
              f"saw>={s['saw_min']:.2f} acc<={s['acc_max']:.2f} p50 {s['p50_min']:.0f}-{s['p50_max']:.0f} "
              f"p90<={s['p90_max']:.0f} fails={s['fails']}")
    save("v2_sensitivity.json", dict(design=d, table=table, summary=summary))


def mode_recover(pool, R=2000):
    """For the behaviour shifts that break the targets: can the one scaled knob (cooldown) win it back?"""
    cases = {"t_hunt6 x0.5": dict(t_hunt6=10.0), "t_hunt6 x1.5": dict(t_hunt6=30.0), "zones x0.5": dict(zones=4),
             "p_skip x0.5": dict(p_skip=0.225), "p_skip x1.5": dict(p_skip=0.675)}
    grid = (0, 5, 10, 15, 20, 25, 30, 35, 40, 45, 50, 60, 75)
    jobs, keys = [], []
    for label, over in cases.items():
        bb = bmerge(**over)
        for n in NS:
            for cd in grid:
                jobs.append((n, dmerge(**{**RECOMMENDED, "cd": float(cd)}), bb, R, 51000 + n))
                keys.append((label, n, cd))
    for fade in (30.0, 40.0, 50.0):
        for n in NS:
            jobs.append((n, dmerge(**{**RECOMMENDED, "fade": fade}), bmerge(avoid=0.75), R, 52000 + n))
            keys.append((f"avoid x1.5, fade {fade:.0f}", n, None))
    res = pool.map(_job, jobs, chunksize=4)
    by = {}
    for (label, n, cd), r in zip(keys, res):
        by.setdefault(label, {}).setdefault(n, []).append((cd, r))
    out = {}
    for label, per in by.items():
        line = []
        for n in NS:
            cands = per[n]
            if cands[0][0] is None:
                r = cands[0][1]
                line.append(dict(n=n, kwin=r["kwin"], saw=r["saw"], acc_right=r["acc_right"], wall_p50=r["wall_p50"]))
                continue
            cd, r = min(cands, key=lambda c: abs(c[1]["kwin"] - 0.475))
            line.append(dict(n=n, best_cd=cd, kwin=r["kwin"], saw=r["saw"], acc_right=r["acc_right"], wall_p50=r["wall_p50"],
                             wall_p90=r["wall_p90"]))
        out[label] = line
        print(label)
        for x in line:
            print("   ", {k: (round(v, 3) if isinstance(v, float) else v) for k, v in x.items()})
    save("v2_recover.json", out)


if __name__ == "__main__":
    mode = sys.argv[1] if len(sys.argv) > 1 else "baseline"
    with Pool(max(1, (os.cpu_count() or 2))) as pool:
        if mode in ("baseline", "all"):
            mode_baseline(pool)
        if mode in ("explore",):
            mode_explore(pool)
        if mode == "explore3":
            mode_explore3(pool)
        if mode == "explore4":
            mode_explore4(pool)
        if mode in ("explore2",):
            mode_explore2(pool)
        if mode == "recover":
            mode_recover(pool)
        if mode == "candidates":
            mode_candidates(pool)
        if mode in ("final", "all"):
            mode_final(pool)
        if mode in ("sens", "all"):
            mode_sens(pool)
