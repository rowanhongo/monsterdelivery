from econ_crate import dist
# seconds per delivery: crate (whistle 4 + timer 8) + crib/route board 10 + route (T~34 x ratio) + ride back 8
def cycle(ratio): return 4+8+10+34*ratio+8
ARCH={ # pace, grade mult, time ratio
 "casual (B grades)":(4.5,1.5,1.4),
 "engaged (A grades)":(4.8,2.0,1.2),
 "skilled (S grades)":(5.0,3.0,1.05),
}
CUR={"Common":98,"Rare":780,"Epic":6000,"Legendary":44250,"Mythic":300000}
NEW={"Common":90,"Rare":300,"Epic":1200,"Legendary":5500,"Mythic":30000}
def run(tab,mult=1.0,hours=5):
    out=[]
    for name,(pace,g,ratio) in ARCH.items():
        d=dist(pace)
        ev=sum(d.get(r,0)*v for r,v in tab.items())*g*mult
        n=hours*3600/cycle(ratio)
        out.append((name,round(n),round(ev),round(ev*n)))
    return out
for label,tab in [("CURRENT",CUR),("PROPOSED",NEW)]:
    print(label)
    for r in run(tab): print("  %-20s deliveries %d  avg/delivery %d  5h total %s"%(r[0],r[1],r[2],f"{r[3]:,}"))
print("WHALE (skilled + 2x Tips pass x 1.4 Delivery Club x ~1.2 from luck boosts):")
r=run(NEW,2*1.4*1.2)[2]; print("  5h total",f"{r[3]:,}")
for h in [0.5,1,2,3,5]:
    print(h,"h engaged:",f"{run(NEW,1,h)[1][3]:,}")
