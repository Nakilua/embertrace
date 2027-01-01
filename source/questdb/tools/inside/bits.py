"""bits.py: three bits for every piece of every building -> r/bits35.pkl {(c, uid): (open, folk, gone, shut, cuts, hops)}, sets of pieces, pairs of them, and lines.
 open: open land lies over or under it somewhere (so you can be at that spot and yet be outside); folk: somebody lives within a dozen yards on that floor;
 gone: nobody gets to any part of it where this one stands; shut: pairs of pieces that touch, with something in the way at every passage between them (shutsides.py);
 hops: (a, b): from a onto b one gets with a jump only (hopsides.py). And the doors shutsides.py found (doors4.py) -> r/doors35.pkl {(c, uid): [...]}.
 cuts: (piece, direction of 128, how far along it in the world): beyond that line the land has come up through the floor, and one stands on the land."""
import sys,os,glob,pickle,collections,math,time
import here
import numpy as np, casc, mesh, tidy as T, meshcheck as MC, places as PL
SC=casc.SC
def run():
    t0=time.time(); S={}
    for f in glob.glob(SC+'/r/solid35/*.pkl'):
        for k,v in pickle.load(open(f,'rb')).items():
            e=S.setdefault(k,{})
            for q,(a,b,n) in v.items(): o=e.get(q,(0,0,0)); e[q]=(o[0]+a,o[1]+b,o[2]+n)
    M=mesh.kinds(); R=[r for r in T.places() if r['polys'] and M.get(r['id'],{}).get('P')]; out={}; n=collections.Counter(); SP=PL.spawns(); SH={}; dr={}
    for f in glob.glob(SC+'/r/shut35/*.pkl'): SH.update(pickle.load(open(f,'rb'))[0])
    HO={}
    for f in glob.glob(SC+'/r/hop35/*.pkl'): HO.update(pickle.load(open(f,'rb'))[0])
    for r in R:
        c,uid=r['c'],r['uid']; m=M[r['id']]; np_=len(m['P']); tot=np.zeros(np_); op=np.zeros(np_); e=S.get((c,uid),{})
        for q,(a,b,k) in e.items():
            h=m['old'].get(q)
            if h is not None: tot[h]+=a; op[h]+=b
        o={p for p in range(np_) if tot[p]==0 or op[p]>=max(2,0.02*tot[p])}
        n['pieces']+=np_; n['open']+=len(o); n['never seen']+=int((tot==0).sum())
        B=MC.Placed(c,uid); lo,hi=B.V.min(0),B.V.max(0); A=SP[c]; A=A[(A[:,0]>lo[0]-2)&(A[:,0]<hi[0]+2)&(A[:,1]>lo[1]-2)&(A[:,1]<hi[1]+2)&(A[:,2]>lo[2]-3)&(A[:,2]<hi[2]+3)]; k=set(); seen=set()
        for x,y,z in A.tolist():
            g=(round(x/3),round(y/3),round(z/2))
            if g in seen: continue
            seen.add(g); p=B.find(x,y,z,0.8,1.6)
            if p<0: continue
            k.add(p); z0=B.z(p,x,y)
            near=np.nonzero((B.lo[:,0]<=x+12)&(B.hi[:,0]>=x-12)&(B.lo[:,1]<=y+12)&(B.hi[:,1]>=y-12)&(B.lo[:,2]<=z0+2.5)&(B.hi[:,2]>=z0-2.5))[0]
            for q in near.tolist():
                if q not in k and B.off(q,x,y)<=12:
                    X=B.poly[q]; mz=float(np.mean(X[:,2]))
                    if abs(mz-z0)<=2.5: k.add(q)
        e=SH.get((c,uid),{}); g=(set(e.get('gone',()))|set(e.get('hop',())))-k; n['only with a hop, nobody lives there']+=len(set(e.get('hop',()))-k); bad=collections.Counter(); al=collections.Counter()
        for a,q,b,*_ in e.get('shut',()): bad[min(a,b),max(a,b)]+=1
        for a,Nn in enumerate(m['N']):
            for b in Nn:
                if b>a: al[a,b]+=1
        for l in m['L']: al[min(l[0],l[1]),max(l[0],l[1])]+=1
        x=sorted(p for p,q in bad.items() if q>=al[p] and p[0] not in g and p[1] not in g)
        hs=sorted({(a,b) for a,b in HO.get((c,uid),()) if a not in g and b not in g}-set(x)-{(b,a) for a,b in x}); n['only with a jump']+=len(hs)
        n['folk']+=len(k); n['gone']+=len(g); n['shut']+=len(x)
        w=sorted((q,int(v[2]),v[3]) for q,v in e.get('bury',{}).items() if q not in g); n['cut']+=len(w); out[c,uid]=(o,k,g,x,w,hs); dr[c,uid]=[d for d in e.get('doors',()) if d[0] not in g]; n['doors']+=len(dr[c,uid])
    pickle.dump(out,open(SC+'/r/bits35.pkl','wb')); pickle.dump(dr,open(SC+'/r/doors35.pkl','wb')); print(dict(n),round(time.time()-t0),'s')
if __name__=='__main__': run()
