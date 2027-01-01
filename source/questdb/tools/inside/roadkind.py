"""roadkind.py: which pieces of each kind of building the walking map counts as road (streets, bridges) -> r/road35.pkl {kind: set(pieces)}"""
import sys,os,pickle,collections
import here
import casc,mesh,numpy as np,tidy as T,meshcheck as MC
from ground_land import Land
M=mesh.kinds(); R=[r for r in T.places() if r['polys'] and M.get(r['id'],{}).get('P')]; V=collections.defaultdict(lambda:[0.0,0.0]); n=collections.Counter()
for r in R:
    land=Land.get(r['c']); B=MC.Placed(r['c'],r['uid']); w=256*land.up; cache={}
    for q,C in enumerate(B.poly):
        m=C.mean(0); P=[m]+[(m+c)/2 for c in C]; a=abs(T.area([tuple(t) for t in C]))/len(P)
        for p in P:
            g=land.square(p[0],p[1]); k=cache.get(g)
            if k is None:
                k=[]
                for l in land.levels(*g):
                    h=land.height(g[0],g[1],l)
                    if h is not None: k.append((h,l))
                t=land.of(g[0]//land.side,g[1]//land.side); kd=t[1][(g[0]%land.side)*land.side+g[1]%land.side] if t else 0
                cache[g]=k=(k,kd)
            z=float(p[2]); b=min(((abs((h-z+w/2)%w-w/2),l) for h,l in k[0]),default=None); e=V[r['id'],q]
            if b and b[0]<=5: e[0]+=a; e[1]+=a*(b[1]==0 and k[1]==2)
O=collections.defaultdict(set)
for (i,q),(t,s) in V.items():
    if t>0 and s>=0.5*t: O[i].add(q); n['road pieces']+=1
    n['pieces']+=1
print(dict(n),'kinds with some',len(O)); print(sorted(((len(v),i,len(M[i]['P'])) for i,v in O.items()),reverse=True)[:20])
pickle.dump(dict(O),open(casc.SC+'/r/road35.pkl','wb'))
