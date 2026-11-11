# Crate restock shop pricing (D69). Price = a share of the crate's expected delivery Tips,
# so every crate pays back in one delivery and better crates raise Tips per hour.
PAY = {"Common": 90, "Rare": 300, "Epic": 1200, "Legendary": 5500, "Mythic": 30000}
CRATES = {  # odds in %, sum 100
    "Starter":   {"Common": 85, "Rare": 14, "Epic": 1},
    "Common":    {"Common": 60, "Rare": 30, "Epic": 8, "Legendary": 1.8, "Mythic": 0.2},
    "Uncommon":  {"Common": 35, "Rare": 40, "Epic": 18, "Legendary": 6, "Mythic": 1},
    "Rare":      {"Common": 10, "Rare": 40, "Epic": 35, "Legendary": 12, "Mythic": 3},
    "Epic":      {"Rare": 25, "Epic": 45, "Legendary": 22, "Mythic": 8},
    "Legendary": {"Epic": 40, "Legendary": 45, "Mythic": 15},
}
MARGIN = 0.4  # price = 40% of expected Tips at a B grade (x1.5)
GRADE = {"B": 1.5, "A": 2, "S": 3}
PER_HOUR = 50  # deliveries an hour (65-80 s cycle)
for name, odds in CRATES.items():
    assert abs(sum(odds.values()) - 100) < 1e-9, name
    ev = sum(PAY[r] * p / 100 for r, p in odds.items())
    price = round(ev * GRADE["B"] * MARGIN, -1)
    line = "  ".join(f"{g} {PER_HOUR*(ev*m - price)/1000:6.0f}k/h" for g, m in GRADE.items())
    print(f"{name:10} EV {ev:7.0f}  price {price:7.0f}   profit  {line}")

# Stock is the throttle: how many of each crate one player can buy per hour.
# 5-min shelf (12 an hour): Common x3 always, Uncommon x1 at 60%, Rare x1 at 25%.
# 30-min shelf (2 an hour): Epic x1 at 50%, Legendary x1 at 15%. Starter fills the rest.
PER_HOUR_STOCK = {"Common": 36, "Uncommon": 7.2, "Rare": 3, "Epic": 1, "Legendary": 0.3}
print()
for g, m in GRADE.items():
    total, n = 0, 0
    for name, k in PER_HOUR_STOCK.items():
        odds = CRATES[name]; ev = sum(PAY[r]*p/100 for r, p in odds.items())
        total += k * (ev*m - round(ev*1.5*MARGIN, -1)); n += k
    s = CRATES["Starter"]; ev = sum(PAY[r]*p/100 for r, p in s.items())
    total += (PER_HOUR - n) * (ev*m - round(ev*1.5*MARGIN, -1))
    print(f"grade {g}: {total/1000:.0f}k per hour, {5*total/1e6:.2f}M in 5 h")
