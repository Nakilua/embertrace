"""allwmo.py: every building placed on the continents: r/wmos.pkl = [(c, uid, wmo id, pos, rot, box, doodad set, name set, scale, flags)]"""
import sys,os,pickle,time
import here
import world, casc
import numpy as np
from concurrent.futures import ThreadPoolExecutor
out={}; t0=time.time()
for c in (0,1,2991):
    m=world.maid(c); T=[(r,q) for r in range(64) for q in range(64) if m[r,q][1]]
    print(c,'tiles',len(T),flush=True)
    with ThreadPoolExecutor(8) as ex:
        for n,b in enumerate(ex.map(lambda t:casc.get(int(m[t[0],t[1]][1])),T)):
            if n%200==0: print(c,n,round(time.time()-t0),flush=True)
    for r,q in T:
        B,M=world.objects(c,r,q); world._obj.pop((c,r,q),None)
        for v in B: out[c,v[0]]=(c,)+v
pickle.dump(list(out.values()),open(casc.SC+'/r/wmos.pkl','wb')); print('buildings',len(out),'kinds',len({v[2] for v in out.values()}),round(time.time()-t0))
