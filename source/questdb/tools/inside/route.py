"""route.py: extras(c) -> the floors over and under level 0 of a walking map: (square of each, its level, the steps to and from them [(from, side, to)])"""
import os
import numpy as np
from ground2 import Land,BACK,kept
def extras(c):
    p=kept('ex',c)
    if not os.path.exists(p):
        L=Land.get(c); S=L.side; GY=L.ny*S; node={}; lk=[]
        rec=[]
        for tx in range(L.nx):
            for ty in range(L.ny):
                t=L.of(tx,ty)
                if t:
                    for q,ls in t[2].items():
                        cc=(tx*S+q//S)*GY+ty*S+q%S
                        for l,fr in ls.items():
                            if l: node[cc,l]=len(node)
                            rec.append((cc,l,fr))
        N=L.nx*S*GY; X=(1,-1,0,0,1,1,-1,-1); Y=(0,0,1,-1,1,-1,1,-1)
        for cc,l,fr in rec:
            b=N+node[cc,l] if l else cc
            for f,m in fr.items():
                for k in range(8):
                    if m>>k&1:
                        s=cc+X[k]*GY+Y[k]; a=N+node[s,f] if f and (s,f) in node else s if not f else -1
                        if a>=0: lk.append((a,BACK[k],b))
        it=sorted(node.items(),key=lambda e:e[1]); lk=np.array(lk,np.int32).reshape(-1,3); np.savez(p,cell=np.array([k[0] for k,_ in it],np.int32),level=np.array([k[1] for k,_ in it],np.int32),lk=lk)
    d=np.load(p); return d['cell'],d['level'],d['lk']
