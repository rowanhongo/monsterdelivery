"""What 20,000 concurrent players takes, and what it earns (2026-11-26).

A day-by-day cohort simulation: every day N new players arrive; each cohort keeps playing at the
retention curve below (fitted through D1, D7 and D30); the game's daily players are the sum of
every cohort still around. Concurrent players follow from daily players and minutes played a day.
Money follows from daily players, the share who pay, what they spend, Roblox's cut and DevEx.

It cannot predict whether a game reaches 20k: it shows how many new players a day, at which
retention, it takes, so the design work can aim at the right numbers. Every input is listed with
where it comes from; the ones marked ASSUMPTION have no published Roblox figure.

  python -I econ_model.py      -> out/econ_model.json and a table on screen
"""
import json
import math
import os

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "out")

# retention (GameAnalytics 2026 Roblox Benchmark Report, 500+ games, Aug 2025 - Jul 2026:
# https://www.gameanalytics.com/reports/2026-roblox-report and the Benchmarks Hub)
RETENTION = {
    "p50 (median game)": {"d1": 0.103, "d7": 0.016, "d30": 0.005},
    "p75": {"d1": 0.129, "d7": 0.030, "d30": 0.012},  # D7/D30 p75 interpolated in the report's spread: ASSUMPTION
    "p90": {"d1": 0.159, "d7": 0.050, "d30": 0.022},  # D7/D30 interpolated: ASSUMPTION
    "p99 (top games)": {"d1": 0.222, "d7": 0.091, "d30": 0.047},
}
MINUTES_PER_DAY = [20, 30, 45]  # minutes a daily player plays this game a day: ASSUMPTION (no public benchmark)
PEAK_OVER_AVERAGE = 1.6  # peak CCU / average CCU over a day: ASSUMPTION (time zones; typical 1.4-2)
TARGET_PEAK_CCU = 20000

# money
PAYER_SHARE = [0.01, 0.02, 0.03]  # share of daily players who buy that day (1-3% "average", third-party
# glossary https://zehn-studio26.com/glossary/conversion-rate/ ; Roblox's own dashboard benchmarks are private)
ARPPU_ROBUX = 150  # Robux a paying player spends that day: ASSUMPTION within the 95-300 R$ reports
CREATOR_SHARE = 0.70  # creators keep 70% of Robux spent on passes and products (Roblox marketplace fee 30%)
DEVEX = 0.0038  # USD per earned Robux (https://create.roblox.com/docs/production/monetization/developer-exchange)


def curve(r):
    """retention on day d (d >= 1), a power law through D1 and D30, D7 checked"""
    d1, d30 = r["d1"], r["d30"]
    k = math.log(d30 / d1) / math.log(30)  # r(d) = d1 * d^k

    def at(d):
        return 0.0 if d < 1 else d1 * d ** k

    return at, k


def simulate(r, new_per_day, days=180):
    at, _ = curve(r)
    dau = []
    for today in range(days):
        total = new_per_day  # today's new players
        for age in range(1, today + 1):
            total += new_per_day * at(age)
        dau.append(total)
    return dau


def main():
    os.makedirs(OUT, exist_ok=True)
    rows = []
    for name, r in RETENTION.items():
        at, k = curve(r)
        # daily players per 1 new player a day, at steady state (day 180)
        per_new = simulate(r, 1.0)[-1]
        for minutes in MINUTES_PER_DAY:
            avg_ccu_per_dau = minutes / 1440
            dau_needed = TARGET_PEAK_CCU / PEAK_OVER_AVERAGE / avg_ccu_per_dau
            new_needed = dau_needed / per_new
            for payer in PAYER_SHARE:
                robux_day = dau_needed * payer * ARPPU_ROBUX
                usd_month = robux_day * CREATOR_SHARE * DEVEX * 30
                rows.append({
                    "retention": name,
                    "d7_check": round(at(7), 4),
                    "minutes_per_day": minutes,
                    "dau_needed": round(dau_needed),
                    "new_players_per_day_needed": round(new_needed),
                    "payer_share": payer,
                    "usd_per_month_at_20k": round(usd_month),
                })
    json.dump({"inputs": {
        "retention": RETENTION, "minutes_per_day": MINUTES_PER_DAY,
        "peak_over_average": PEAK_OVER_AVERAGE, "payer_share": PAYER_SHARE,
        "arppu_robux": ARPPU_ROBUX, "creator_share": CREATOR_SHARE, "devex": DEVEX},
        "rows": rows}, open(os.path.join(OUT, "econ_model.json"), "w"), indent=1)
    print(f"{'retention':18} {'min/day':>7} {'DAU for 20k':>11} {'new/day':>9} {'payers':>6} {'USD/month':>10}")
    for x in rows:
        if x["payer_share"] == 0.02:
            print(f"{x['retention']:18} {x['minutes_per_day']:>7} {x['dau_needed']:>11,} "
                  f"{x['new_players_per_day_needed']:>9,} {x['payer_share']:>6} {x['usd_per_month_at_20k']:>10,}")


if __name__ == "__main__":
    main()
