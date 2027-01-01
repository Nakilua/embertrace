"""reach2.py: which floors people get to: from the open land round about or from where somebody lives; on foot, with a hop onto a low ledge (hop), and over the lifts (lifts)."""
import sys,os,pickle; import here
import numpy as np, world, casc, places as PL
from ground_land import Land
lib=world.lib; p=world.p; _R=None
def stops(c):
    """every lift of continent c: the spots one gets on and off [(x, y, z)]"""
    global _R
    if _R is None: _R=pickle.load(open(casc.SC+'/r/rides35.pkl','rb'))
    return [[(s[3],s[4],s[0]) for s in l[4]] for l in _R[c]['cars']]
def seeds(W,c,box):
    off,z,ce,tag=W.every(); ny=W.ny; cell=np.repeat(np.arange(W.nx*W.ny),np.diff(off)); ci,cj=cell//ny,cell%ny; X=W.x0+(ci+.5)*.5; Y=W.y0+(cj+.5)*.5; land=Land.get(c)
    rim=((ci<2)|(cj<2)|(ci>=W.nx-2)|(cj>=W.ny-2))&(tag<=0); s=np.nonzero(rim)[0]; gx=((X[s]-land.x0)//land.cs).astype(int); gy=((Y[s]-land.y0)//land.cs).astype(int); mem={}
    def known(a,b):
        if (a,b) not in mem: mem[a,b]=bool(land.levels(a,b))
        return mem[a,b]
    s=s[np.array([known(a,b) for a,b in zip(gx,gy)],bool)] if len(s) else s
    Q=PL.spawns()[c]; Q=Q[(Q[:,0]>box[0])&(Q[:,0]<box[2])&(Q[:,1]>box[1])&(Q[:,1]<box[3])]; f=W.many(Q,2.0) if len(Q) else np.zeros(0,np.int32)
    return np.concatenate([s.astype(np.int32),f[f>=0].astype(np.int32)]),f
def reachable(W,c,box,hop=True,lifts=True,S=None):
    n=W.count(); ok=np.zeros(n,np.uint8); S=seeds(W,c,box)[0] if S is None else S
    if not len(S): return ok
    L=[]
    if lifts:
        for l in stops(c):
            q=[s for s in l if box[0]<s[0]<box[2] and box[1]<s[1]<box[3]]
            if len(q)>1: f=W.many(np.array(q,float),2.6); L.append([int(a) for a in f if a>=0])
    f=lib.w_reachhop if hop else lib.w_reach
    while True:
        S=np.ascontiguousarray(S,np.int32); f(W.h,len(S),p(S),p(ok)); new=[a for l in L if any(ok[b] for b in l) for a in l if not ok[a]]
        if not new: return ok
        S=np.concatenate([S,np.array(new,np.int32)])

_G=None
def grow(W,st,ix,V,far,ok,tag,lab,uids):
    """the floors under or over a piece that one walks on from its rim become its floors as well (only those of the buildings themselves, never the land)"""
    global _G
    if _G is None:
        import ctypes as C
        _G=C.CDLL(here.so('world_grow')); P=C.c_void_p; _G.w_grow.restype=C.c_long; _G.w_grow.argtypes=[P,P,P,P,C.c_double,P,P]
    u=set(uids); own=np.array([len(t)>4 and t[4] in u for t in W.tags]+[False]); may=((ok>0)&(tag>1)&own[np.where(tag>1,tag,-1)]).astype(np.uint8)
    return _G.w_grow(W.h,p(st),p(ix),p(V),far,p(may),p(lab))
