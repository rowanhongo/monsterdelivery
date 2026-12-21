import random, statistics as st
random.seed(7)
TIERS = {"Common":(45,4,700),"Uncommon":(35,5,1400),"Rare":(17,3,2800),"Legendary":(2.5,1,6600),"Godly":(0.5,3,16500)}
ITEMS=[(t,i) for t,(w,n,p) in TIERS.items() for i in range(n)]
PRICE={it:TIERS[it[0]][2] for it in ITEMS}
def roll(rng):
    taken=set(); out=[]
    for _ in range(4):
        avail={t:[it for it in ITEMS if it[0]==t and it not in taken] for t in TIERS}
        tot=sum(TIERS[t][0] for t in TIERS if avail[t])
        r=rng.random()*tot
        for t in TIERS:
            if not avail[t]: continue
            r-=TIERS[t][0]
            if r<=0:
                it=rng.choice(avail[t]); taken.add(it); out.append(it); break
    return out
EARN=400/60  # doubloons a minute
TYPES=[("light",0.6,8,0.7),("regular",0.3,20,1.2),("core",0.1,37,2.0)]
def chase(rng):
    # what a player most wants: weighted to the rare end
    r=rng.random()
    if r<0.45: t="Godly"
    elif r<0.65: t="Legendary"
    elif r<0.9: t="Rare"
    else: t="Uncommon"
    return (t,rng.randrange(TIERS[t][1]))
def run(T, players=10000, days=30, convert=0.04):
    rng=random.Random(11)
    res=dict(stocks=[],seen=0,short=0,grind=0,robux=0,godly_owned=0,first_seen=[])
    for _ in range(players):
        r=rng.random(); acc=0
        for name,share,mins,perday in TYPES:
            acc+=share
            if r<=acc: break
        wallet=0; want=chase(rng); owned=set(); stocks=set(); first=None
        cache={}
        for d in range(days):
            n=sum(1 for _ in range(10) if rng.random()<perday/10)
            for _ in range(n):
                start=d*1440+rng.random()*1440
                length=max(2,rng.expovariate(1/mins))
                t=start
                while t<start+length:
                    k=int(t//(T*60))
                    if k not in cache: cache[k]=roll(rng)
                    stocks.add(k)
                    seg_end=min(start+length,(k+1)*T*60)
                    if want in cache[k] and want not in owned:
                        if first is None: first=d
                        res["seen"]+=1
                        # can they afford it by the end of the time they're on during this stock?
                        if wallet+EARN*(seg_end-t)>=PRICE[want]:
                            res["grind"]+=1; wallet=wallet+EARN*(seg_end-t)-PRICE[want]; owned.add(want)
                        else:
                            res["short"]+=1
                            if rng.random()<convert:
                                res["robux"]+=1; owned.add(want); wallet=0
                        if want in owned:
                            if want[0]=="Godly": res["godly_owned"]+=1
                            want=chase(rng)
                            while want in owned: want=chase(rng)
                        wallet_added=0
                    wallet+=EARN*(seg_end-t)
                    t=seg_end
        res["stocks"].append(len(stocks)); res["first_seen"].append(first)
    seenfrac=sum(1 for f in res["first_seen"] if f is not None)/players
    return dict(T=T, stocks_per_week=st.mean(res["stocks"])/days*7, saw_wish=seenfrac,
        short_moments=res["short"]/players, grind_buys=res["grind"]/players, robux_buys=res["robux"]/players*1000,
        godly_owners=res["godly_owned"]/players*100)
print(f"{'refresh':>8} {'stocks/wk':>9} {'saw wish':>9} {'short/plr':>9} {'grind buys':>10} {'Robux buys/1k':>13} {'godly owners %':>14}")
for T in (1,2,4,8,24):
    r=run(T)
    print(f"{str(T)+'h':>8} {r['stocks_per_week']:9.1f} {r['saw_wish']:9.0%} {r['short_moments']:9.2f} {r['grind_buys']:10.2f} {r['robux_buys']:13.1f} {r['godly_owners']:14.2f}")
