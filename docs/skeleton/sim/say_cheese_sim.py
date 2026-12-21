"""Say Cheese: a rough round sim (2026-11-26, the user: "simulate for a very short time, like maybe 5
minutes, and then we see"). One killer among N skeletons in the museum's rooms for 6 minutes.

Not a physics sim: a room graph, one-second steps, guessed odds. It answers two things:
  1. with badges of 6 symbols drawn from S, how many monster photos it takes before the killer is the
     only match (the user: three should leave doubt, the fourth should settle it);
  2. roughly how often the killer wins with its target (3 / 4 / 5), the 15 s body window (2 photos a
     body), close-only monster photos on a 6 s cooldown, and meetings anyone can call.

Usage: python docs/skeleton/sim/say_cheese_sim.py
"""

import random
import statistics

ROUND = 360
FIRST_KILL = 20
KILL_COOLDOWN = 35
BODY_WINDOW = 15
BODY_PHOTOS = 2
PHOTO_COOLDOWN = 6
BADGE = 6

# the museum as a room graph: the Foyer hub, wings off it (names don't matter, the shape does)
ROOMS = {
    0: [1, 2, 3, 4],  # Foyer
    1: [0, 5, 6], 2: [0, 7], 3: [0, 8, 9], 4: [0, 10],
    5: [1, 11], 6: [1], 7: [2, 12], 8: [3], 9: [3, 13], 10: [4], 11: [5], 12: [7], 13: [9],
}

# guessed odds, per second
WANDER = 0.07  # an innocent moves to a next room (tasks hold them a while)
CLOSE_SNAP_GROUP = 0.10  # each innocent sharing a room with the monster gets a close photo
CLOSE_SNAP_ALONE = 0.03  # the victim, alone, snaps it before the pounce
ROAM_EXPOSE = 0.015  # the monster roaming, per innocent in its room
MONSTER_SECONDS = 8  # in monster form per kill, in the victim's room


def target(n):
    return 3 if n <= 7 else 4 if n <= 10 else 5


DEALT = False  # the server deals badges: DECOYS share the killer's first 3 symbols, not the 4th
DECOYS = 2


def badges(n, s, rng, order=None):
    bad = [[rng.randrange(s) for _ in range(BADGE)] for _ in range(n)]
    if DEALT and order is not None:
        for d in range(1, min(n, 1 + DECOYS)):
            for i in order[:3]:
                bad[d][i] = bad[0][i]
            while bad[d][order[3]] == bad[0][order[3]]:
                bad[d][order[3]] = rng.randrange(s)
        # nobody else matches the first 3 by chance
        for d in range(1 + DECOYS, n):
            while all(bad[d][i] == bad[0][i] for i in order[:3]):
                bad[d][order[0]] = rng.randrange(s)
    return bad


def matches(badge, revealed):
    return all(badge[i] == v for i, v in revealed.items())


def round_(n, s, rng):
    room = {p: rng.randrange(len(ROOMS)) for p in range(n)}
    killer = 0
    alive = set(range(n))
    order = list(range(BADGE))
    rng.shuffle(order)  # the order the killer's symbols come out in
    bad = badges(n, s, rng, order)
    revealed = {}
    out = 0  # kills plus innocents voted out
    next_kill = FIRST_KILL
    snap_ready = {p: 0 for p in range(n)}
    bodies = []  # (room, time, photos)
    meetings_left = n
    reveal_times = []

    def reveal(t):
        if len(revealed) < BADGE:
            i = order[len(revealed)]
            revealed[i] = bad[killer][i]
            reveal_times.append(t)

    def suspects():
        return [p for p in alive if matches(bad[p], revealed)]

    for t in range(ROUND):
        # innocents wander
        for p in alive:
            if p != killer and rng.random() < WANDER:
                room[p] = rng.choice(ROOMS[room[p]])
        # the killer heads for someone alone
        others = [p for p in alive if p != killer]
        alone = [p for p in others if sum(1 for q in others if room[q] == room[p]) == 1]
        if t >= next_kill and alone:
            v = min(alone, key=lambda p: 0 if room[p] == room[killer] else 1 if room[p] in ROOMS[room[killer]] else 2)
            if room[v] != room[killer]:
                room[killer] = room[v] if room[v] in ROOMS[room[killer]] else rng.choice(ROOMS[room[killer]])
            else:
                # monster form in the victim's room: a chance to be snapped first
                for _ in range(MONSTER_SECONDS):
                    if rng.random() < CLOSE_SNAP_ALONE and snap_ready[v] <= t:
                        snap_ready[v] = t + PHOTO_COOLDOWN
                        reveal(t)
                alive.discard(v)
                out += 1
                bodies.append([room[v], t, 0])
                next_kill = t + KILL_COOLDOWN
        else:
            if rng.random() < 0.1:
                room[killer] = rng.choice(ROOMS[room[killer]])
            # roaming in monster form now and then
            for p in others:
                if room[p] == room[killer] and snap_ready[p] <= t and rng.random() < ROAM_EXPOSE:
                    snap_ready[p] = t + PHOTO_COOLDOWN
                    reveal(t)
        # a group sharing a room with the monster as it kills (two or more there)
        for b in bodies:
            if b[1] == t:
                witnesses = [p for p in others if p in alive and room[p] == b[0]]
                for p in witnesses:
                    if rng.random() < CLOSE_SNAP_GROUP * MONSTER_SECONDS / 2:
                        snap_ready[p] = t + PHOTO_COOLDOWN
                        reveal(t)
        # everyone hears the kill; those a room away get there in ~8-12 s, the same room at once
        for b in bodies:
            age = t - b[1]
            if 0 <= age <= BODY_WINDOW and b[2] < BODY_PHOTOS:
                for p in list(alive):
                    if p == killer or b[2] >= BODY_PHOTOS:
                        continue
                    near = room[p] == b[0] or (room[p] in ROOMS[b[0]] and age >= rng.randint(8, 12))
                    if near and snap_ready[p] <= t:
                        room[p] = b[0]
                        snap_ready[p] = t + PHOTO_COOLDOWN
                        b[2] += 1
                        reveal(t)
        if out >= target(n):
            return "killer", reveal_times
        # a meeting: certain, or a coin flip late
        sus = suspects()
        if meetings_left > 0 and (len(sus) == 1 or (len(sus) == 2 and (ROUND - t < 60 or out == target(n) - 1))):
            meetings_left -= 1
            pick = sus[0] if len(sus) == 1 and rng.random() < 0.95 else rng.choice(sus)
            if pick == killer:
                return "innocents", reveal_times
            alive.discard(pick)
            out += 1
            if out >= target(n):
                return "killer", reveal_times
    return "innocents", reveal_times


def certain_after(n, s, rng, trials=4000):
    """How many revealed symbols until the killer is the only match among n players."""
    need = []
    for _ in range(trials):
        order = list(range(BADGE))
        rng.shuffle(order)
        bad = badges(n, s, rng, order)
        revealed = {}
        k = 0
        while k < BADGE:
            i = order[k]
            revealed[i] = bad[0][i]
            k += 1
            if sum(1 for b in bad if matches(b, revealed)) == 1:
                break
        need.append(k)
    return need


def main():
    global DEALT, BODY_PHOTOS
    rng = random.Random(7)
    if __import__("sys").argv[1:] == ["dealt"]:
        DEALT = True
        print("DEALT badges, symbols from 10")
        for n in (5, 8, 12):
            need = certain_after(n, 10, rng)
            share = {k: sum(1 for x in need if x == k) / len(need) for k in range(1, 7)}
            print(f"  N={n:2d}  " + " ".join(f"{k}:{share[k] * 100:3.0f}%" for k in range(1, 7)))
        for bp in (2, 1):
            BODY_PHOTOS = bp
            for n in (5, 8, 12):
                res = [round_(n, 10, rng) for _ in range(2000)]
                kw = sum(1 for r, _ in res if r == "killer") / len(res)
                reveals = [len(rt) for _, rt in res]
                print(f"  body photos {bp}  N={n:2d}  killer wins {kw * 100:3.0f}%  symbols per round {statistics.mean(reveals):.1f}")
        return
    print("symbols needed before the killer is the only match (badge of 6)")
    for s in (2, 3, 4, 10):
        for n in (5, 8, 12):
            need = certain_after(n, s, rng)
            share = {k: sum(1 for x in need if x == k) / len(need) for k in range(1, 7)}
            print(f"  S={s:2d} N={n:2d}  mean {statistics.mean(need):.1f}  "
                  + " ".join(f"{k}:{share[k] * 100:3.0f}%" for k in range(1, 7)))
    print("\nrounds (2000 each)")
    for s in (2, 3):
        for n in (5, 8, 12):
            res = [round_(n, s, rng) for _ in range(2000)]
            kw = sum(1 for r, _ in res if r == "killer") / len(res)
            reveals = [len(rt) for _, rt in res]
            print(f"  S={s} N={n:2d}  killer wins {kw * 100:3.0f}%  symbols revealed per round {statistics.mean(reveals):.1f}")


main()
