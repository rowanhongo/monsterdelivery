import random,math,collections
# crate mechanics as built (config/Crate)
CRUISE,SAFE,GAIN,TAPER,DRAIN,SG,EASE,KEEP,T=3.5,5.5,0.145,0.85,0.18,3.0,0.08,0.5,8
RANGES=[("Rare",14,24),("Epic",8,16),("Legendary",4,10),("Mythic",2,9)]
def zones(rng):
    w={r:rng.uniform(a,b) for r,a,b in RANGES}; o=sum(w.values()); sq=min(1,55/o)
    at=100-o*sq; z=[(0,"Common")]
    for r,a,b in RANGES: z.append((at/100,r)); at+=w[r]*sq
    return z
def crate(mean,rng,sd=0.7):
    luck=strain=peak=rate=dev=0;t=0;dt=1/30
    while t<T:
        dev+=-dev*dt+rng.gauss(0,1)*sd*math.sqrt(2*dt); pace=max(0,mean+dev)
        rate+=(pace-rate)*(1-math.exp(-dt/0.5))
        if rate>=CRUISE: luck+=(rate-CRUISE)*GAIN*dt*(1-TAPER*luck)
        else: luck-=(CRUISE-rate)*DRAIN*dt
        luck=min(1,max(0,luck))
        if rate>SAFE: strain+=(rate-SAFE)*SG*dt; peak=max(peak,strain)
        else: strain=max(peak*KEEP,strain-EASE*dt)
        if strain>=1: break
        t+=dt
    return luck
def rarity(l,z):
    r="Common"
    for f,n in z:
        if l>=f: r=n
    return r
def dist(mean,n=4000,seed=1):
    rng=random.Random(seed);c=collections.Counter()
    for _ in range(n): c[rarity(crate(mean,rng),zones(rng))]+=1
    return {k:v/n for k,v in c.items()}
if __name__=="__main__":
    for m in [4.5,4.8,5.0]:
        d=dist(m); print(m,{k:round(v*100,1) for k,v in sorted(d.items(),key=lambda x:-x[1])})
