"""How many Candy Canes an hour of tours pays (config/Event.Canes), and so how long each event item takes.

Plays tours with config/Night's stage times: 8 guests, a kill or not in each dark, the vote catching
the murderer as often as config/Night.BotRead says. Run: python tools/cane_sim.py
"""
import random

R = random.Random(5)
READ = [0.05, 0.35, 0.6]  # Night.BotRead
KILL = 0.85  # a kill in a given dark (the playtest console: a kill at every stop; some miss)
PICK = 0.75  # of a room's canes a walking player reaches in its 8 lit seconds
LOBBY, OPEN, END = 12, 16, 13 + 2.5  # intermission; intro + role card; end hold + Rounds.EndSeconds
STOP = 2.5 + 3.5 + 5.2 + 17 + 7.2 + 2.2 + 3.2  # flicker, body, ring, vote, shot, suspense, verdict
TRAVEL = 0.35 + 3.4 + 0.9 + 0.4 + 0.35 + 0.5


def tour(c, guests=8):
    """One player's tour: (seconds, canes)."""
    alive = list(range(guests))  # 0 is you
    m = R.randrange(guests)
    t, canes, votes, quiet, win = LOBBY + OPEN, c["played"], 0, 0, None
    while win is None:
        t += 8
        if 0 in alive:
            canes += sum(R.random() < PICK for _ in range(c["perRoom"]))
        if R.random() > KILL:
            t += 2.5 + 8 + TRAVEL
            quiet += 1
            if quiet == 2:
                win = "guests"
            continue
        quiet = 0
        t += R.uniform(1, 6) + 3
        alive.remove(R.choice([a for a in alive if a != m]))
        if len(alive) == 2:
            win = "murderer"
            break
        t += STOP
        votes += 1
        shot = m if R.random() < READ[min(votes, 3) - 1] else R.choice([a for a in alive if a != m])
        alive.remove(shot)
        if shot == m:
            win = "guests"
        elif len(alive) == 2:
            win = "murderer"
        else:
            t += TRAVEL
    if (win == "guests") == (m != 0):
        canes += c["won"]
    return t + END, canes


def main():
    c = dict(played=8, won=6, perRoom=3)  # config/Event.Canes
    runs = [tour(c) for _ in range(40000)]
    secs, canes = sum(r[0] for r in runs), sum(r[1] for r in runs)
    hour = canes / secs * 3600
    print(f"tour {secs/len(runs)/60:.1f} min, {canes/len(runs):.1f} canes; {hour:.0f} canes an hour")
    for name, price in (("knife", 15000), ("revolver", 7500), ("hat", 2000)):
        print(f"  {name:9} {price:6,}: {price/hour:5.1f} h, {price/(hour+100):5.1f} h at an hour a day (+100 a day)")


main()
