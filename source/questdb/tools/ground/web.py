"""The web: way points over the ground and the ways between them, so a far place is found without looking at every square."""
import ctypes as C
import numpy as np
from scipy.sparse import csr_matrix
from scipy.sparse.csgraph import connected_components
from . import base
from .base import p

lib=base.lib('web'); lib.w_new.restype=C.c_void_p; lib.w_edges.restype=C.c_long


def kinds(d): return np.where(d['has'],np.where(d['wet'],3,np.where(d['road'],2,np.where(d['tight'],4,1))),0).astype(np.uint8)
class Web:
    def __init__(s,d):
        s.d=d; s.N=d['N']; s.E=len(d['excell']); s.a=[np.ascontiguousarray(a.astype(np.uint8)).ravel() for a in (kinds(d),d['wet'],d['road'],d['m'])]; s.l=[d['la'].astype(np.int64),d['lk'].astype(np.int32),d['lb'].astype(np.int64)]
        s.w=C.c_void_p(lib.w_new(d['GX'],d['GY'],s.E,*[p(x) for x in s.a],C.c_long(len(s.l[0])),*[p(x) for x in s.l]))
    def pick(s,S,SW,first=(),seed=1):
        rnd=np.random.default_rng(seed); h,wet,road,_=[x>0 for x in s.a]
        a=np.nonzero(h&road)[0]; b=np.nonzero(h&~road&~wet)[0]; c=np.nonzero(wet)[0]; e=np.arange(s.E)+s.N
        for x in (a,b,c,e): rnd.shuffle(x)
        o=np.concatenate([np.array(first,np.int64),a,b,e,c]).astype(np.int64); sz=np.full(len(o),S,np.int32); sz[len(first)+len(a)+len(b)+len(e):]=SW; out=np.empty(60000,np.int64)
        n=lib.w_pick(s.w,p(o),C.c_long(len(o)),len(first),p(sz),p(out),60000); return out[:n].copy()
    def edges(s,lm,R,slack,most=9999,loose=1.0):
        xc=np.ascontiguousarray(s.d['excell'].astype(np.int32)); cap=len(lm)*120; e=[np.empty(cap,np.int32) for _ in range(4)]; m=lib.w_edges(s.w,p(lm),len(lm),R,C.c_double(slack),most,C.c_double(loose),p(xc),*[p(x) for x in e],C.c_long(cap)); return [x[:m].copy() for x in e]
    def join(s,lm,e):
        """lines the reach left out, until every land hangs together both ways as the ground does"""
        lab=s.d['lab'][lm]; e=[list(x) for x in e]; add=0
        for R in (1200,2400,4800,9600,19200):
            while True:
                n=len(lm); nc,g=connected_components(csr_matrix((np.ones(len(e[0]),np.int8),(e[0],e[1])),shape=(n,n)),directed=True,connection='strong'); g=g.astype(np.int32); cnt=np.bincount(g); todo=[]
                for l in np.unique(lab):
                    gs=np.unique(g[lab==l])
                    if len(gs)>1: big=gs[np.argmax(cnt[gs])]; todo+=[q for q in gs if q!=big]
                if not todo: return [np.array(x,np.int32) for x in e],add
                got=False
                for q in todo:
                    for rev in (0,1):
                        best=None
                        for i in np.nonzero(g==q)[0][:60]:
                            j,c,y=C.c_int(),C.c_int(),C.c_int(); b=lib.w_near(s.w,p(lm),n,p(g),int(i),R,bool(rev),C.byref(j),C.byref(c),C.byref(y))
                            if j.value>=0 and lab[j.value]==lab[i] and (best is None or b<best[0]): best=(b,int(i),j.value,y.value)
                        if best:
                            b,i,j,y=best; a,z=(j,i) if rev else (i,j)
                            if not any(True for q0 in [0] if (a,z) in s.seen): s.seen.add((a,z)); e[0].append(a);e[1].append(z);e[2].append(b);e[3].append(y); add+=1; got=True
                if not got: break
        return [np.array(x,np.int32) for x in e],add
    seen=set()
    def web(s,S,SW,R,slack,first=(),most=40,loose=1.1,say=True):
        """points and lines, no line reaching farther than `most` squares over: a window round any spot on it then shows one of its ends"""
        d=s.d; N,GY=s.N,d['GY']; first=list(first); extra=[]
        for turn in range(16):
            s.seen=set(); lm=s.pick(S,SW,first=first+extra); e=s.edges(lm,R,slack,most,loose); e,add=s.join(lm,e); ce=np.where(lm<N,lm,0); ce[lm>=N]=d['excell'][lm[lm>=N]-N]; X,Y=ce//GY,ce%GY
            far=np.maximum(abs(X[e[0]]-X[e[1]]),abs(Y[e[0]]-Y[e[1]])); lo=np.nonzero(far>most)[0]
            if say: print('  web turn',turn,'points',len(lm),'lines',len(e[0]),'joined',add,'long',len(lo),'farthest',int(far.max()),flush=True)
            if not len(lo): break
            a=[np.ascontiguousarray(x[lo].astype(np.int32)) for x in e[:3]]; mid=np.empty(len(lo),np.int32); lib.w_middles(s.w,p(lm),len(lm),*[p(x) for x in a],C.c_long(len(lo)),p(mid))
            got=0; grid=set()
            for i in np.argsort(-far[lo],kind='stable'):
                n=int(mid[i]); c=n if n<N else int(d['excell'][n-N]); x,y=divmod(c,GY); k=(x//4,y//4)
                if any((k[0]+i1,k[1]+j1) in grid for i1 in (-1,0,1) for j1 in (-1,0,1)): continue
                grid.add(k); extra.append(n); got+=1
            if not got: break
        return lm,e
    def hints(s,lm,e,box=20):
        m=len(e[0]); hn=np.empty(m,np.int32); hc=np.empty(m,np.int32); a=[np.ascontiguousarray(x.astype(np.int32)) for x in e[:3]]; xc=np.ascontiguousarray(s.d['excell'].astype(np.int32))
        lib.w_hints(s.w,p(lm),len(lm),*[p(x) for x in a],C.c_long(m),box,p(hn),p(hc),p(xc)); return hn,hc
    def full(s,src,rev=1):
        o=np.empty(s.N+s.E,np.int32); lib.w_full(s.w,C.c_long(src),p(o),rev); return o
