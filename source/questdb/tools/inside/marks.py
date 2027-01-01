"""marks.py: where a building stands under another name than the plain one (its "name set"), the game may call other rooms of it indoors. The maps of the kinds were made with the plain
name: -> r/marks35.pkl {kind: {name set: {piece: its true mark, 2 open or 3 roofed}}}, only what differs (Undercity: nearly all of it)"""
import sys,os,pickle,collections; import here
import numpy as np, world, casc, mesh
def outdoor(fl,o,ns,gid,flags):
    f,name=fl.get((o['id'],ns,gid)) or fl.get((o['id'],0,gid)) or fl.get((o['id'],ns,-1)) or fl.get((o['id'],0,-1)) or (0,''); q=bool(flags&0x8)
    if f&4: q=True
    elif f&2: q=False
    return q
def make():
    fl=world.wmoflags(); W=mesh.wmos(); K=mesh.kinds(); sets=collections.defaultdict(set); out={}
    for v in W.values(): sets[v[2]].add(v[7])
    for i,S in sorted(sets.items()):
        if i not in K or not len(K[i]['P']): continue
        o=world.wmo(i); base=[outdoor(fl,o,0,g[3],g[2]) for g in o['groups']]; todo=[s for s in S if [outdoor(fl,o,s,g[3],g[2]) for g in o['groups']]!=base]
        if not todo: continue
        T=np.concatenate([g[0][g[1]].reshape(-1,9) for g in o['groups'] if len(g[1])]); G=np.concatenate([np.full(len(g[1]),n) for n,g in enumerate(o['groups']) if len(g[1])]); lo=np.minimum(np.minimum(T[:,0:2],T[:,3:5]),T[:,6:8]); hi=np.maximum(np.maximum(T[:,0:2],T[:,3:5]),T[:,6:8])
        def under(x,y,z):
            k=np.nonzero((lo[:,0]<=x)&(hi[:,0]>=x)&(lo[:,1]<=y)&(hi[:,1]>=y))[0]; best=None
            for t in k:
                a,b,c=T[t,0:3],T[t,3:6],T[t,6:9]; d=(b[0]-a[0])*(c[1]-a[1])-(c[0]-a[0])*(b[1]-a[1])
                if abs(d)<1e-6: continue
                u=((x-a[0])*(c[1]-a[1])-(c[0]-a[0])*(y-a[1]))/d; v=((b[0]-a[0])*(y-a[1])-(x-a[0])*(b[1]-a[1]))/d
                if u<-1e-4 or v<-1e-4 or u+v>1.0001: continue
                h=abs(a[2]+u*(b[2]-a[2])+v*(c[2]-a[2])-z)
                if h<1.5 and (best is None or h<best[0]): best=(h,G[t])
            return None if best is None else int(best[1])
        V=K[i]['V']; home=[]
        for q,C in enumerate(K[i]['P']):
            P=np.array([V[c] for c in C],float); m=P.mean(0); n=collections.Counter()
            for p in [m]+[m+(a-m)*f for a in P for f in (0.45,0.8)]:
                g=under(*p)
                if g is not None: n[g]+=1
            home.append(n)
        for s in todo:
            q_=[outdoor(fl,o,s,g[3],g[2]) for g in o['groups']]; d={}; none=mix=0
            for q,n in enumerate(home):
                if K[i]['A'][q] not in (2,3): continue
                if not n: none+=1; continue
                a=sum(k for g,k in n.items() if q_[g]); b=sum(n.values())-a; mix+=min(a,b)>0.2*(a+b); w=2 if a>b else 3
                if w!=K[i]['A'][q]: d[q]=w
            out.setdefault(i,{})[s]=d; print(i,'name set',s,'pieces',len(home),'other mark',len(d),'mixed',mix,'nothing under',none,'now',collections.Counter(d.get(q,a) for q,a in enumerate(K[i]['A'])),flush=True)
    pickle.dump(out,open(casc.SC+'/r/marks35.pkl','wb')); return out
if __name__=='__main__': make()
