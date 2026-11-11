import sys
# base Tips per PLAY HOUR on Sweet Town with the proposed payouts (from plan.py), per archetype
BASE={k:float(v) for k,v in (a.split("=") for a in sys.argv[1:])}
# play habits: hours per day, days per week
HABIT={"casual":(0.5,4),"engaged":(1,6),"skilled":(2.5,7),"whale":(2.5,7)}
WHALE_MULT=2*1.4*1.2
# islands: (name, Tips multiplier, unlock cost, day it ships). Launch = 3 islands as built (side-grades:
# x1, x1.08, x1.15); one new island every 60 days at x1.08 the last, unlock cost x4 (D67)
ISL=[("Sweet Town",1,0,0),("River",1.08,1_000_000,0),("Lava",1.15,15_000_000,0)]
for i in range(1,6):
    prev=ISL[-1]; ISL.append((f"Update {i}",prev[1]*1.08,prev[2]*4,60*i))
REB_FIRST,REB_MULT,REB_BONUS=100_000,4.5,0.05
def sim(arch,days):
    base=BASE["skilled" if arch=="whale" else arch]*(WHALE_MULT if arch=="whale" else 1)
    h,dpw=HABIT[arch]
    tips=earned=0;reb=0;isl=0
    for d in range(days):
        if d%7>=dpw: continue
        for _ in range(int(h*4)): # 15-min steps
            inc=base*ISL[isl][1]*(1+REB_BONUS*reb)/4
            tips+=inc;earned+=inc
            nxt=isl+1
            if nxt<len(ISL) and ISL[nxt][3]<=d and tips>=ISL[nxt][2]*2:
                tips-=ISL[nxt][2];isl=nxt
            cost=REB_FIRST*REB_MULT**reb
            if tips>=cost*1.5: tips=0;reb+=1
    return earned,reb,ISL[isl][0]
for days,label in [(1,"day 1"),(30,"1 month"),(91,"3 months"),(182,"6 months"),(365,"1 year")]:
    print(label)
    for a in HABIT:
        e,r,i=sim(a,days); print(f"   {a:8s} earned {e:>22,.0f}  rebirths {r:2d}  best island {i}")
