"""Skeleton round-rules Monte Carlo, v3: night jobs and the job board (2026-11-23).

Same round as skeleton_sim_v2.py (rules-v2.md plus the user's decisions at the
top of draft-v2.md: 3 out at 4-9 players, 4 out at 10-12, cooldown 15 s at
10-12). New in v3, switched on with DESIGN["jobs"] = True:

  * Milk pickups are replaced by night JOBS. Each innocent gets 3 jobs in 3
    different zones, 3 s each at a station plus walking. Every finished job is
    logged (player, zone, time) on a public job board.
  * Jobs make a player easier to find: the killer's hunt rate rises with the
    share of living innocents who still have jobs left, and they are likelier
    victims.
  * The Bad Bone can fake jobs for an alibi ("alibi" killer) or ignore them
    ("hunt" killer). A fake job right before a clonk costs hunting time; one
    right after a clonk is done during the cooldown. It never does a job while
    clonking, so its log can never put it out of reach of a scream.
  * At a meeting the board is read against every scream:
      cleared  - a job in a zone too far to walk from the pile in the time
                 between the job and the scream. Permanent (one killer).
      gap      - no job within +-read_win s of the scream. Suspicious.
      at scene - a job in the pile's own zone within +-read_win s. Suspicious.
    The crowd's suspect and the random votes are re-weighted by this. The
    detective may also cross board-cleared players off its suspect list.

With DESIGN["jobs"] = False the round is exactly v2 (same random stream).

Run (from this folder):  python -I skeleton_sim_v3.py MODE
  base      developer's design, jobs off vs on, 20k rounds/size     -> out/v3_base.json
  strategy  killer strategy and board-reading contrasts, 20k/size  -> out/v3_strategy.json
  tune      per-size cooldown grid x fade x mess, jobs on          -> out/v3_tune.json
  refine    narrow cooldown grid at 10k rounds for the best fade/mess -> out/v3_refine.json
  board_round  option: job times shown rounded to 0/15/30 s, 20k/size -> out/v3_board_round.json
  refine15  same, with job times shown rounded to 15 s (option B)  -> out/v3_refine15.json
  final15   OPTION_B, 40k rounds/size                              -> out/v3_final_option_b.json
  sens15    sensitivity sweep for OPTION_B                         -> out/v3_sensitivity_option_b.json
  final     RECOMMENDED (jobs on), 40k rounds/size                 -> out/v3_final.json
  sens      every behaviour value x0.5 and x1.5 (old + job values)  -> out/v3_sensitivity.json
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
DESIGN = {
    "night": 165.0,        # s of night clock to sunrise (pauses in meetings)
    "cd": 25.0,            # kill cooldown s (also applied after every meeting)
    "kill_unlock": 20.0,   # first clonk unlocks at this night time
    "mess": 1 / 3,         # share of floor that is messy
    "fade": 30.0,          # s a print lasts on mess
    "out_to_win": 3,       # Bad Bone wins when this many skeletons are out (number or {n: X})
    "win_living": None,    # optional explicit K (living <= K); overrides out_to_win
    "floor_1v1": False,    # with out_to_win: also win at 1 vs 1
    "pd_len": 15.0,
    "meet": 45.0,
    "splash": 3.0,
    "card": 4.0,
    "bells": 1,
    "role_card": 3.0,
    # --- v3: night jobs
    "jobs": False,         # False = v2 round (milk pickups), True = jobs + job board
    "jobs_n": 3,           # jobs per player, each in a different zone
    "job_len": 3.0,        # s at the station
    "board_round": 0.0,    # board shows job times rounded to this many s (0 = exact); option, not the rule
    # --- stress meter (the user, 2026-11-25): fills only while the killer can clonk, empties on a
    # clonk; full = the killer glows for `glow` s to anyone who sees them, then refills from half
    "stress": None,        # s to fill (number or {n: s}); None = no meter (the v3 round)
}

BEHAVIOUR = {
    # --- v2 values, unchanged (see r2-balance.md section 6)
    "t_hunt6": 20.0, "zones": 8, "avoid": 0.5, "avoid_cost": 1.5, "p_witness6": 0.08,
    "victim_w_claimer": 2.5, "pd_w": 2.0,
    "d6": 15.0, "det_find_w": 1.5, "p_self_report": 0.05, "p_bell_missing": 0.3,
    "troll_bell_per_s": 1 / 300, "p_pd": 0.5, "fake_vis": 0.5, "c_sike": 4.0,
    "t_see": 90.0, "t_view": 4.0, "q_near": 0.15, "p_dir": 0.3, "dir_frac": 0.5,
    "acc1": 0.9, "acc2": 0.7, "acc3": 0.45, "acc_noinfo": 0.15, "p_det_bell": 0.5,
    "p_counter": 0.4, "p_fake_claim": 0.08, "p_det_vs_fake": 0.8, "p_troll_claim": 0.05,
    "p_det_vs_troll": 0.5, "p_k_dodge": 0.5,
    "lift": 1.5, "f_crowd": 0.38, "p_skip": 0.45,
    "f_det": 0.55, "f_contested": 0.5, "f_witness": 0.6, "trust_hit": 0.3,
    # --- v3: jobs (see r3-jobs-balance.md section 6 for the one-line reasons)
    "job_hop": 9.0,        # s to walk one zone (zone ~150 studs at WalkSpeed 16)
    "job_start": 5.0,      # mean s after the role card before a player heads to job 1
    "job_idle": 20.0,      # mean s of wandering between jobs (coins, chat, looking around)
    "p_job_skip": 0.1,     # share of innocents who never do a job (new, AFK-ish, ignoring it)
    "read_win": 15.0,      # a job within +-this many s of the scream counts as "around then"
    "p_board": 0.5,        # chance the crowd's suspect (and each random vote) uses the board
    "w_clear": 0.25,       # suspicion weight left on a board-cleared player
    "w_gap": 2.0,          # suspicion multiplier for no job around a scream
    "w_scene": 1.5,        # suspicion multiplier for a job in the pile's zone around a scream
    "p_alibi": 0.5,        # share of Bad Bones who fake jobs (the rest just hunt)
    "t_k_job": 12.0,       # hunting s an alibi killer loses to a fake job done before a clonk
    "p_k_after": 0.5,      # share of fake jobs done right after the clonk (free: cooldown is running)
    "p_k_same": 0.4,       # share of fake jobs done in the pile's own zone (rest: next zone)
    "job_iso": 0.3,        # hunt-rate bonus when every living innocent still has jobs (stations are known)
    "p_det_board": 0.5,    # chance per meeting the detective crosses board-cleared players off
    # --- stress meter
    "p_glow6": 0.6,        # chance someone sees the glowing killer in its 20 s, with 5 innocents alive
    "p_glow_bell": 0.5,    # chance a player who saw the glow rings the bell at once
}

V2_SENS = ["t_hunt6", "zones", "avoid", "avoid_cost", "p_witness6", "victim_w_claimer", "pd_w",
           "d6", "det_find_w", "p_self_report", "p_bell_missing", "troll_bell_per_s",
           "p_pd", "fake_vis", "c_sike", "t_see", "t_view", "q_near", "p_dir", "dir_frac",
           "acc1", "acc2", "acc3", "acc_noinfo", "p_det_bell", "p_counter", "p_fake_claim",
           "p_det_vs_fake", "p_troll_claim", "p_det_vs_troll", "p_k_dodge",
           "lift", "f_crowd", "p_skip", "f_det", "f_contested", "f_witness", "trust_hit"]
JOB_SENS = ["job_hop", "job_start", "job_idle", "p_job_skip", "read_win", "p_board", "w_clear",
            "w_gap", "w_scene", "p_alibi", "t_k_job", "p_k_after", "p_k_same", "job_iso", "p_det_board"]
SENS_KEYS = JOB_SENS + V2_SENS
PROB_KEYS = {"avoid", "p_witness6", "p_self_report", "p_bell_missing", "p_pd", "fake_vis", "q_near",
             "p_dir", "dir_frac", "acc1", "acc2", "acc3", "acc_noinfo", "p_det_bell", "p_counter",
             "p_fake_claim", "p_det_vs_fake", "p_troll_claim", "p_det_vs_troll", "p_k_dodge",
             "f_crowd", "p_skip", "f_det", "f_contested", "f_witness", "trust_hit",
             "p_job_skip", "p_board", "w_clear", "p_alibi", "p_k_after", "p_k_same", "p_det_board"}


def val(d, key, n):
    v = d[key]
    return v[n] if isinstance(v, dict) else v


_HOPS = {}


def hops(Z):
    """Zones on a 2-row grid (the museum's two wings); walking distance in zone hops."""
    if Z not in _HOPS:
        cols = (Z + 1) // 2
        pos = [(z % cols, z // cols) for z in range(Z)]
        H = [[abs(a[0] - c[0]) + abs(a[1] - c[1]) for c in pos] for a in pos]
        nb = [[z for z in range(Z) if H[k][z] == 1] or [k] for k in range(Z)]
        _HOPS[Z] = (H, nb)
    return _HOPS[Z]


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
    w1 = 1 - (1 - b["p_witness6"]) ** (1 / 4)

    B = 0
    alive = [True] * n
    det = None if b.get("no_det") else 1
    S = set(range(n)) - {1}
    claimed = [False] * n
    trust = [1.0] * n
    k_pd_used = False
    pd_sched = []
    for i in range(1, n):
        if rnd() < b["p_pd"]:
            pd_sched.append((rng.uniform(d["kill_unlock"] * 0.5, night), i))
    pd_sched.sort()
    pi = 0
    fakes = {}
    bodies = []
    roam = 0.0
    wall = d["role_card"]
    bell_left = d["bells"]
    troll_rate = b["troll_bell_per_s"] * n / 8
    res = dict(kills=0, meetings=0, bells=0, wrong_ej=0, first_acc=None, first_acc_meeting=None,
               saw=0, saw_live=0, saw_scene=0, solo=0, sikes=0, dodges=0, end=None, kwin=None, det_died=False,
               alibi=None, bmeet=0, bgap=0, bscene=0, cleared=0, det_pruned=0)
    meeting_no = 0

    # ---- v3 job schedule
    J = bool(d.get("jobs"))
    jobs_of = [[] for _ in range(n)]
    last_job = [-1.0] * n
    cleared = set()
    kills_all, period = [], []
    alibi = False
    k_left = 0
    k_mode = None
    if J:
        H, NB = hops(Z)
        nj, jl, hop_s, W = d["jobs_n"], d["job_len"], b["job_hop"], b["read_win"]
        RB = d.get("board_round", 0.0)       # coarse times: a clear needs the walk to beat dt + RB
        WB = max(W, RB)                       # and "around the scream" widens to the rounding step
        for i in range(1, n):
            if rnd() < b["p_job_skip"]:
                continue
            t = expo(1 / b["job_start"])
            here = rng.randrange(Z)
            for z in rng.sample(range(Z), min(nj, Z)):
                t += H[here][z] * hop_s + jl
                jobs_of[i].append((t, z))
                here = z
                t += expo(1 / b["job_idle"])
            last_job[i] = jobs_of[i][-1][0]
        alibi = rnd() < b["p_alibi"]
        k_left = nj
        res["alibi"] = alibi

    def arm(t):
        """Set when the next clonk can start; an alibi killer may first spend time on a fake job."""
        nonlocal kill_ready, k_mode
        kill_ready = t
        k_mode = None
        if alibi and k_left > 0:
            k_mode = "post" if rnd() < b["p_k_after"] else "pre"
            if k_mode == "pre":
                kill_ready += b["t_k_job"]

    kill_ready = 0.0
    arm(d["kill_unlock"])

    # ---- stress meter: seconds the killer has been able to clonk since its last clonk
    ST = val(d, "stress", n) if d.get("stress") is not None else None
    stress_used = 0.0
    glow_wit = set()                       # saw the killer glowing since the last meeting
    q_glow = 1 - (1 - b["p_glow6"]) ** (1 / 5)
    res["exposed"] = 0
    res["glow_seen"] = 0

    def living():
        return sum(alive)

    def m_inn():
        return sum(alive[1:])

    def sighting(in_view):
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
                k_pd_used = True
                res["dodges"] += 1
                kill_ready = max(kill_ready, roam + d["pd_len"])
            else:
                S = cand
                if len(live_c) == 1:
                    res["solo"] += 1
        return len({x for x in S if alive[x] and x != det})

    def board(ids):
        """Read the job board against every scream. Returns suspicion weights; updates `cleared`."""
        nonlocal k_left
        # a fake job planned for after the clonk never happened if the meeting came first
        kj = jobs_of[B]
        late = [e for e in kj if e[0] > roam]
        if late:
            jobs_of[B] = [e for e in kj if e[0] <= roam]
            k_left += len(late)
        for x in ids:
            if x == B or x in cleared:      # the Bad Bone can never be out of reach of its own clonk
                continue
            ent = [e for e in jobs_of[x] if e[0] <= roam]
            for tk, kz in kills_all:
                if any(H[z][kz] * hop_s > abs(t - tk) + RB for t, z in ent):
                    cleared.add(x)
                    break
        w = {}
        for x in ids:
            wx = b["w_clear"] if x in cleared else 1.0
            ent = [e for e in jobs_of[x] if e[0] <= roam]
            for tk, kz in period:
                near = [z for t, z in ent if abs(t - tk) <= WB]
                if not near:
                    wx *= b["w_gap"]
                    if x == B:
                        res["bgap"] += 1
                elif kz in near:
                    wx *= b["w_scene"]
                    if x == B:
                        res["bscene"] += 1
            w[x] = wx
        if period:
            res["bmeet"] += 1
        return w

    def meeting(reason):
        nonlocal det, S, wall, bodies, meeting_no, fakes, period
        meeting_no += 1
        res["meetings"] += 1
        if reason == "bell":
            res["bells"] += 1
        witnesses = [bo["witness"] for bo in bodies if bo["witness"] is not None and alive[bo["witness"]]]
        witnesses += [x for x in glow_wit if alive[x]]
        glow_wit.clear()
        bodies = []
        fakes = {}
        ids = [x for x in range(n) if alive[x]]
        na = len(ids)
        bw = None
        if J:
            bw = board(ids)
            period = []
            if det is not None and alive[det] and rnd() < b["p_det_board"]:
                before = len(S)
                S = S - cleared
                S.add(B)
                if len(S) < before:
                    res["det_pruned"] += 1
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
        if J and rnd() < b["p_board"]:
            base_b = a / (1 - a) * (na - 1)
            C = rng.choices(ids, weights=[(base_b if x == B else 1.0) * bw[x] for x in ids])[0]
        else:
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
                        pool_ = [x for x in ids if x != v]
                        if J and rnd() < b["p_board"]:
                            tgt = rng.choices(pool_, weights=[bw[x] for x in pool_])[0]
                        else:
                            tgt = rng.choice(pool_)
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
        arm(roam + cd)
        return False

    guard = 0
    while True:
        guard += 1
        if guard > 5000:
            raise RuntimeError("runaway round")
        m = m_inn()
        # kill
        iso = m * (1 - 1 / Z) ** (m - 1) / iso5 if m > 0 else 0
        t_jend = math.inf
        if J and m > 0:
            left = 0
            for x in range(1, n):
                if alive[x] and last_job[x] > roam:
                    left += 1
                    if last_job[x] < t_jend:
                        t_jend = last_job[x]
            iso *= 1 + b["job_iso"] * left / m
        lam = iso / (b["t_hunt6"] * hunt_mult)
        t_kill = max(roam, kill_ready) + expo(lam) if lam > 0 else math.inf
        det_up = det is not None and alive[det] and det not in fakes
        t_see = roam + expo(lam_see) if det_up and lam_see > 0 else math.inf
        t_disc, body_i = math.inf, None
        for j, bo in enumerate(bodies):
            if bo["disc"] < t_disc:
                t_disc, body_i = bo["disc"], j
        t_fake, fake_p, fake_kind = math.inf, None, None
        for p, (te, td) in fakes.items():
            if td < t_fake:
                t_fake, fake_p, fake_kind = td, p, "found"
            if te < t_fake:
                t_fake, fake_p, fake_kind = te, p, "up"
        while pi < len(pd_sched) and not alive[pd_sched[pi][1]]:
            pi += 1
        t_pd = max(roam, pd_sched[pi][0]) if pi < len(pd_sched) else math.inf
        t_bell, bell_kind = math.inf, None
        if bell_left > 0:
            for bo in bodies:
                if bo["mbell"] is not None and max(roam, bo["mbell"]) < t_bell:
                    t_bell, bell_kind = max(roam, bo["mbell"]), "missing"
            tt = roam + expo(troll_rate)
            if tt < t_bell:
                t_bell, bell_kind = tt, "troll"
        t_exp = max(roam, kill_ready) + max(0.0, ST - stress_used) if ST is not None else math.inf
        t_next = min(t_kill, t_see, t_disc, t_fake, t_pd, t_bell, t_jend, t_exp)
        if night <= t_next:
            wall += max(0.0, night - roam)
            roam = night
            res["end"], res["kwin"] = "sunrise", False
            break
        wall += t_next - roam
        if ST is not None:
            stress_used += max(0.0, t_next - max(roam, kill_ready))
        roam = t_next
        if t_next == t_exp:
            # full: the killer glows; someone may see it, and may ring the bell on the spot
            res["exposed"] += 1
            stress_used = ST / 2
            seers = [x for x in range(1, n) if alive[x]]
            if seers and rnd() < 1 - (1 - q_glow) ** len(seers):
                s = rng.choice(seers)
                glow_wit.add(s)
                res["glow_seen"] += 1
                if s == det:
                    S = {B}
                if bell_left > 0 and rnd() < b["p_glow_bell"]:
                    bell_left -= 1
                    if meeting("bell"):
                        break
        elif t_next == t_pd:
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
            w = [(b["victim_w_claimer"] if claimed[x] else 1.0) * (b["pd_w"] if x in fakes else 1.0)
                 * ((1 + b["job_iso"]) if J and last_job[x] > roam else 1.0) for x in cands]
            v = rng.choices(cands, weights=w)[0]
            alive[v] = False
            fakes.pop(v, None)
            res["kills"] += 1
            stress_used = 0.0
            if J:
                kz = rng.randrange(Z)
                if k_mode is not None and k_left > 0:
                    k_left -= 1
                    if rnd() < b["p_k_same"]:
                        z, hp = kz, 0
                    else:
                        z, hp = rng.choice(NB[kz]), 1
                    dmin = hp * hop_s + (jl if k_mode == "post" else 0.0) + 1.0
                    dt = rng.uniform(dmin, max(dmin, W))
                    jobs_of[B].append((roam + dt if k_mode == "post" else roam - dt, z))
                    jobs_of[B].sort()
                kills_all.append((roam, kz))
                period.append((roam, kz))
            arm(roam + cd)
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
                res["saw_scene"] += 1
                sighting(roam - bo["t"] < b["t_view"] + 1)
            if meeting("body"):
                break
        elif t_next == t_bell:
            bell_left -= 1
            if meeting("bell"):
                break
        # t_jend: someone just finished their last job; the loop redraws the hunt rate
    res["cleared"] = len(cleared)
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
    al_n = al_w = hu_n = hu_w = 0
    bmeet = bgap = bscene = clr = pruned = 0
    exposed = glow_seen = 0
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
        if r["alibi"] is True:
            al_n += 1
            al_w += 1 if r["kwin"] else 0
        elif r["alibi"] is False:
            hu_n += 1
            hu_w += 1 if r["kwin"] else 0
        bmeet += r["bmeet"]
        bgap += r["bgap"]
        bscene += r["bscene"]
        clr += r["cleared"]
        pruned += 1 if r["det_pruned"] else 0
        exposed += r["exposed"]
        glow_seen += r["glow_seen"]
    acc_n = sum(ACC)
    nan = float("nan")
    return dict(
        n=n, R=R,
        kwin=sum(W) / R,
        saw=sum(SAW) / R,
        acc_right=sum(FA) / R,
        accuses=acc_n / R,
        acc_right_given=sum(FA) / acc_n if acc_n else nan,
        wall_p50=pct(L, .5), wall_p90=pct(L, .9), wall_mean=sum(L) / R,
        kills=sum(K) / R, meetings=sum(M) / R, wrong_ej=sum(WE) / R,
        live_sightings=sum(SAWL) / R, scene_sightings=sum(SAWS) / R, solo=sum(SOLO) / R,
        det_killed=sum(DD) / R, sikes=sum(SIKE) / R, dodges=sum(DODGE) / R,
        ends={k: v / R for k, v in ends.items()},
        kwin_alibi=al_w / al_n if al_n else nan, kwin_hunt=hu_w / hu_n if hu_n else nan,
        bad_gap=bgap / bmeet if bmeet else nan, bad_scene=bscene / bmeet if bmeet else nan,
        cleared=clr / R, det_pruned=pruned / R,
        exposed=exposed / R, glow_seen=glow_seen / R,
    )


def _job(args):
    n, d, b, R, seed = args
    return run(n, d, b, R, seed)


def sweep(pool, d, b, R, seed=1, ns=NS):
    return pool.map(_job, [(n, d, b, R, seed * 1000 + n) for n in ns])


def dmerge(base=None, **over):
    d = dict(base or DESIGN)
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
    h = (" n  Kwin  saw   accR  accR|a  p50  p90  kills meet wrongEj det_dead  ends              "
         "| alibi  hunt  Bgap  clr")
    out = [h]
    for r in rows:
        e = r["ends"]
        out.append(f"{r['n']:>2} {r['kwin']:.3f} {r['saw']:.3f} {r['acc_right']:.3f} {r['acc_right_given']:.3f} "
                   f"{r['wall_p50']:4.0f} {r['wall_p90']:4.0f}  {r['kills']:.2f} {r['meetings']:.2f} {r['wrong_ej']:.2f}"
                   f"    {r['det_killed']:.2f}   "
                   f"sun {e.get('sunrise', 0):.2f} ej {e.get('ejected', 0):.2f} thr {e.get('threshold', 0):.2f} "
                   f"| {r['kwin_alibi']:.3f} {r['kwin_hunt']:.3f} {r['bad_gap']:.2f} {r['cleared']:.2f}")
    return "\n".join(out)


# ------------------------------------------------------------------ targets
def checks(r):
    return dict(win=0.40 <= r["kwin"] <= 0.55, saw=r["saw"] >= 0.70, acc=r["acc_right"] <= 0.35,
                p50=180 <= r["wall_p50"] <= 210, p90=r["wall_p90"] <= 300)


def pen1(r):
    """Penalty for one lobby size (0 = every target met with margin)."""
    w = r["kwin"]
    p = 4 * (max(0.0, abs(w - 0.475) - 0.03) / 0.05) ** 2 + (5 if not 0.40 <= w <= 0.55 else 0)
    p += 3 * max(0.0, 0.72 - r["saw"]) * 20
    p += 3 * max(0.0, r["acc_right"] - 0.335) * 20
    p += 3 * (max(0.0, r["wall_p90"] - 295) / 15) ** 2
    p += 2 * (max(0.0, 183 - r["wall_p50"], r["wall_p50"] - 207) / 10) ** 2
    return p


# ------------------------------------------------------------------ designs
OUT_DEV = {n: (3 if n <= 9 else 4) for n in NS}
CD_DEV = {4: 5.0, 5: 25.0, 6: 35.0, 7: 35.0, 8: 40.0, 9: 40.0, 10: 15.0, 11: 15.0, 12: 15.0}
CURRENT = dmerge(night=165.0, mess=1 / 3, fade=30.0, out_to_win=OUT_DEV, floor_1v1=False, cd=CD_DEV)
CURRENT_JOBS = dmerge(CURRENT, jobs=True)

# Filled in from `tune` (see r3-jobs-balance.md).
CD_REC = {4: 5.0, 5: 20.0, 6: 25.0, 7: 30.0, 8: 35.0, 9: 35.0, 10: 5.0, 11: 5.0, 12: 5.0}
RECOMMENDED = dmerge(CURRENT_JOBS, cd=CD_REC)
# Option B: same, but the job board shows times rounded to 15 s (a presentation change, not a tuning knob).
CD_B = {4: 5.0, 5: 25.0, 6: 30.0, 7: 35.0, 8: 40.0, 9: 40.0, 10: 10.0, 11: 10.0, 12: 10.0}
OPTION_B = dmerge(RECOMMENDED, board_round=15.0, cd=CD_B)


# ------------------------------------------------------------------ drivers
def mode_base(pool, R=20000):
    out = {}
    for label, d in [("developer's design, milk pickups (v2 round)", CURRENT),
                     ("developer's design, jobs + job board", CURRENT_JOBS)]:
        rows = sweep(pool, d, BEHAVIOUR, R, seed=61)
        print(label)
        print(fmt(rows))
        out[label] = dict(design=d, rows=rows)
    save("v3_base.json", out)


def mode_strategy(pool, d=None, R=20000):
    d = d or RECOMMENDED
    cases = [("default mix (p_alibi 0.5)", {}),
             ("every Bad Bone fakes jobs (p_alibi 1)", dict(p_alibi=1.0)),
             ("no Bad Bone fakes jobs (p_alibi 0)", dict(p_alibi=0.0)),
             ("alibi jobs always after the clonk (free)", dict(p_alibi=1.0, p_k_after=1.0)),
             ("nobody reads the board (p_board 0, p_det_board 0)", dict(p_board=0.0, p_det_board=0.0)),
             ("everyone reads the board (p_board 1, p_det_board 1)", dict(p_board=1.0, p_det_board=1.0)),
             ("jobs not predictable (job_iso 0)", dict(job_iso=0.0))]
    out = {}
    for label, over in cases:
        rows = sweep(pool, d, bmerge(**over), R, seed=71)
        print(label)
        print(fmt(rows))
        out[label] = dict(behaviour_over=over, rows=rows)
    rows = sweep(pool, dmerge(d, jobs=False), BEHAVIOUR, R, seed=71)
    print("same design, milk pickups instead of jobs")
    print(fmt(rows))
    out["same design, milk pickups instead of jobs"] = dict(behaviour_over={}, rows=rows)
    save("v3_strategy.json", dict(design=d, cases=out))


def _tune_job(args):
    n, d, R, seed = args
    return run(n, d, BEHAVIOUR, R, seed)


CD_GRID = (0, 5, 10, 15, 20, 25, 30, 35, 40, 45)


def mode_tune(pool, R=4000, fades=(20.0, 24.0, 30.0, 36.0), messes=(0.30, 1 / 3, 0.40)):
    """Jobs on. Per lobby size: cooldown grid, for each (fade, mess). Picks the best cooldown per size."""
    jobs, keys = [], []
    for fade in fades:
        for mess in messes:
            for n in NS:
                for cd in CD_GRID:
                    d = dmerge(CURRENT_JOBS, cd=float(cd), fade=fade, mess=mess)
                    jobs.append((n, d, R, 81000 + n))
                    keys.append((fade, mess, n, cd))
    res = pool.map(_tune_job, jobs, chunksize=4)
    grid = []
    for (fade, mess, n, cd), r in zip(keys, res):
        grid.append(dict(fade=fade, mess=mess, n=n, cd=cd, pen=pen1(r), **{k: r[k] for k in (
            "kwin", "saw", "acc_right", "wall_p50", "wall_p90", "kills", "meetings", "kwin_alibi", "kwin_hunt")}))
    best = []
    for fade in fades:
        for mess in messes:
            per = {}
            tot = 0.0
            for n in NS:
                c = min((g for g in grid if g["fade"] == fade and g["mess"] == mess and g["n"] == n),
                        key=lambda g: g["pen"])
                per[n] = c
                tot += c["pen"]
            best.append(dict(fade=fade, mess=mess, total_pen=tot, per={n: per[n] for n in NS}))
            print(f"fade {fade:.0f} mess {mess:.3f} pen {tot:6.2f}  cd " +
                  " ".join(f"{n}:{per[n]['cd']}" for n in NS))
            print("    win " + " ".join(f"{per[n]['kwin']:.2f}" for n in NS) +
                  " | saw " + " ".join(f"{per[n]['saw']:.2f}" for n in NS) +
                  " | acc " + " ".join(f"{per[n]['acc_right']:.2f}" for n in NS) +
                  " | p50 " + " ".join(f"{per[n]['wall_p50']:.0f}" for n in NS))
    save("v3_tune.json", dict(grid=grid, best=best))


REFINE_CD = {4: (0, 5, 10), 5: (10, 15, 20, 25, 30), 6: (20, 25, 30, 35), 7: (25, 30, 35, 40),
             8: (25, 30, 35, 40), 9: (30, 35, 40), 10: (0, 5, 10), 11: (0, 5, 10), 12: (0, 5, 10)}


REFINE15_CD = {4: (5, 10, 15), 5: (20, 25, 30, 35), 6: (25, 30, 35, 40), 7: (30, 35, 40, 45),
               8: (35, 40, 45, 50), 9: (35, 40, 45, 50), 10: (5, 10, 15), 11: (5, 10, 15), 12: (5, 10, 15)}


def mode_refine(pool, R=10000, combos=((30.0, 1 / 3), (30.0, 0.30), (27.0, 0.30)), grid_cd=None,
                board_round=0.0, name="v3_refine.json"):
    """Narrow cooldown grid at 10k rounds for the best (fade, mess) pairs from `tune`."""
    grid_cd = grid_cd or REFINE_CD
    jobs, keys = [], []
    for fade, mess in combos:
        for n in NS:
            for cd in grid_cd[n]:
                jobs.append((n, dmerge(CURRENT_JOBS, cd=float(cd), fade=fade, mess=mess, board_round=board_round),
                             R, 82000 + n))
                keys.append((fade, mess, n, cd))
    res = pool.map(_tune_job, jobs, chunksize=2)
    grid = []
    for (fade, mess, n, cd), r in zip(keys, res):
        grid.append(dict(fade=fade, mess=mess, n=n, cd=cd, pen=pen1(r), **{k: r[k] for k in (
            "kwin", "saw", "acc_right", "wall_p50", "wall_p90", "kwin_alibi", "kwin_hunt")}))
    for fade, mess in combos:
        print(f"fade {fade:.0f} mess {mess:.3f}")
        for n in NS:
            print(f"  {n:>2}: " + "  ".join(
                f"cd{g['cd']:>2} w{g['kwin']:.3f} s{g['saw']:.2f} a{g['acc_right']:.3f} p{g['wall_p50']:.0f}/{g['wall_p90']:.0f}"
                for g in grid if g["fade"] == fade and g["mess"] == mess and g["n"] == n))
    save(name, dict(board_round=board_round, grid=grid))


def mode_board_round(pool, d=None, R=20000):
    """Design option outside the allowed knobs: show job times rounded (exact, 15 s, 30 s)."""
    d = d or RECOMMENDED
    out = {}
    for rb in (0.0, 15.0, 30.0):
        rows = sweep(pool, dmerge(d, board_round=rb), BEHAVIOUR, R, seed=91)
        print(f"board times rounded to {rb:.0f} s")
        print(fmt(rows))
        out[str(rb)] = rows
    save("v3_board_round.json", dict(design=d, rows=out))


def mode_final(pool, d=None, R=40000, name="v3_final.json", label="RECOMMENDED (jobs on)"):
    d = d or RECOMMENDED
    rows = sweep(pool, d, BEHAVIOUR, R, seed=21)
    print(label)
    print(fmt(rows))
    for r in rows:
        r["checks"] = checks(r)
    save(name, dict(design=d, behaviour=BEHAVIOUR, rows=rows))
    return rows


def mode_sens(pool, d=None, R=4000, name="v3_sensitivity.json"):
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
            failed = [(r["n"], c) for r in rows for c, ok in checks(r).items() if not ok]
            summary.append(dict(key=k, factor=f, value=table[k][f]["value"], kwin_min=min(ws), kwin_max=max(ws),
                                saw_min=min(r["saw"] for r in rows), acc_max=max(r["acc_right"] for r in rows),
                                p50_min=min(r["wall_p50"] for r in rows), p50_max=max(r["wall_p50"] for r in rows),
                                p90_max=max(r["wall_p90"] for r in rows), fails=len(failed), failed=failed))
    for s in summary:
        print(f"{s['key']:>18} x{s['factor']} ({s['value']:.3g}): win {s['kwin_min']:.2f}-{s['kwin_max']:.2f} "
              f"saw>={s['saw_min']:.2f} acc<={s['acc_max']:.2f} p50 {s['p50_min']:.0f}-{s['p50_max']:.0f} "
              f"p90<={s['p90_max']:.0f} fails={s['fails']} {s['failed'] if s['fails'] else ''}")
    save(name, dict(design=d, table=table, summary=summary))


if __name__ == "__main__":
    mode = sys.argv[1] if len(sys.argv) > 1 else "base"
    with Pool(max(1, (os.cpu_count() or 2))) as pool:
        if mode == "base":
            mode_base(pool)
        if mode == "strategy":
            mode_strategy(pool)
        if mode == "tune":
            mode_tune(pool)
        if mode == "refine":
            mode_refine(pool)
        if mode == "refine15":
            mode_refine(pool, combos=((30.0, 1 / 3),), grid_cd=REFINE15_CD, board_round=15.0,
                        name="v3_refine15.json")
        if mode == "final15":
            mode_final(pool, d=OPTION_B, name="v3_final_option_b.json", label="OPTION B (board times rounded to 15 s)")
        if mode == "sens15":
            mode_sens(pool, d=OPTION_B, name="v3_sensitivity_option_b.json")
        if mode == "board_round":
            mode_board_round(pool)
        if mode == "final":
            mode_final(pool)
        if mode == "sens":
            mode_sens(pool)
