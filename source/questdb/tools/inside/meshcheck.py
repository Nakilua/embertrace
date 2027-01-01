"""meshcheck.py part of [n kinds]: ways over the small map against the real shortest ways, inside single buildings"""
import sys,os,pickle,collections,math,random,heapq,json
import here
import numpy as np, world, casc, mesh, places, tidy as T
SC=casc.SC; M=mesh.kinds(); W_=mesh.wmos()
class Placed:
    """one building where it stands: corners in world yards"""
    def __init__(s,c,uid):
        v=W_[c,uid]; k=M[v[2]]; s.k=k; s.V=world.put(np.array(k['V'],float).reshape(-1,3),v[3],world.rot(*v[4]),v[8]); s.L=collections.defaultdict(list)
        lp=world.put(np.array([l[2:5] for l in k['L']],float).reshape(-1,3),v[3],world.rot(*v[4]),v[8]) if k['L'] else []
        for l,p in zip(k['L'],lp): s.L[l[0]].append((l[1],tuple(p))); s.L[l[1]].append((l[0],tuple(p)))
        s.poly=[s.V[q][:, :3] for q in k['P']]; s.turn=1 if sum(np.sign(T.area([tuple(a) for a in q])) for q in s.poly)>0 else -1
        s.lo=np.array([q.min(0) for q in s.poly]); s.hi=np.array([q.max(0) for q in s.poly])
    def off(s,q,x,y):
        """how far (x, y) lies outside piece q (0: in it)"""
        C=s.poly[q]; best=1e9; inn=True; n=len(C)
        for i in range(n):
            a,b=C[i],C[(i+1)%n]; cr=((b[0]-a[0])*(y-a[1])-(b[1]-a[1])*(x-a[0]))*s.turn
            if cr<0: inn=False
            best=min(best,T.seg((x,y),a,b)[0])
        return 0.0 if inn else best
    def z(s,q,x,y):
        C=s.poly[q]; o=C[0]; best=None
        for k in range(1,len(C)-1):
            a,b=C[k],C[k+1]; d00,d01,d10,d11=a[0]-o[0],b[0]-o[0],a[1]-o[1],b[1]-o[1]; det=d00*d11-d01*d10
            if abs(det)<1e-9: continue
            u=((x-o[0])*d11-d01*(y-o[1]))/det; v=(d00*(y-o[1])-(x-o[0])*d10)/det; m=min(u,v,1-u-v)
            if best is None or m>best[0]: best=(m,o[2]+u*(a[2]-o[2])+v*(b[2]-o[2]))
        return best[1] if best else o[2]
    def find(s,x,y,z,far=1.6,up=2.2):
        """the piece at that spot and height, or -1"""
        c=np.nonzero((s.lo[:,0]<=x+far)&(s.hi[:,0]>=x-far)&(s.lo[:,1]<=y+far)&(s.hi[:,1]>=y-far)&(s.lo[:,2]<=z+up+1)&(s.hi[:,2]>=z-up-1))[0]; b=None
        for q in c.tolist():
            d=s.off(q,x,y)
            if d>far: continue
            h=abs(s.z(q,x,y)-z)
            if h>up: continue
            e=d*2+h
            if b is None or e<b[0]: b=(e,q)
        return b[1] if b else -1
    def field(s,q,p):
        """yards to p on piece q from everywhere: D[piece], X[piece] = the spot on its side it leaves by, G[piece] = the next piece"""
        D={q:0.0};X={q:p};G={q:-1};H=[(0.0,q)];done=set()
        while H:
            d,a=heapq.heappop(H)
            if a in done: continue
            done.add(a); C=s.poly[a]; e=X[a]; n=len(C)
            for k,b in enumerate(s.k['N'][a]):
                if b<0 or b in done: continue
                u,w=C[k],C[(k+1)%n]; l=(w[0]-u[0])**2+(w[1]-u[1])**2; t=0.5 if l==0 else ((e[0]-u[0])*(w[0]-u[0])+(e[1]-u[1])*(w[1]-u[1]))/l; g=min(0.5,0.5/math.sqrt(l)) if l>0 else 0.5; t=max(g,min(1-g,t)); r=tuple(u[j]+t*(w[j]-u[j]) for j in range(3)); dd=d+math.dist(e,r)
                if dd<D.get(b,1e18): D[b]=dd;X[b]=r;G[b]=a;heapq.heappush(H,(dd,b))
            for b,r in s.L[a]:
                if b in done: continue
                dd=d+math.dist(e,r)
                if dd<D.get(b,1e18): D[b]=dd;X[b]=r;G[b]=a;heapq.heappush(H,(dd,b))
        s.D,s.X,s.G=D,X,G; return D
    def left(s,q,x,y,z): return s.D[q]+math.dist((x,y,z),s.X[q]) if q in s.D else 1e9
def check(c,uid,goals=2,n=150,seed=1):
    rnd=random.Random(seed); B=Placed(c,uid); lo,hi=B.V.min(0),B.V.max(0); W=world.region(c,lo[0]-12,lo[1]-12,hi[0]+12,hi[1]+12); out=[]; nq=len(B.poly); ar=[abs(T.area([tuple(a) for a in q])) for q in B.poly]
    def spot():
        q=rnd.choices(range(nq),ar)[0]; C=B.poly[q]; k=rnd.randrange(1,len(C)-1); a,b=rnd.random(),rnd.random()
        if a+b>1: a,b=1-a,1-b
        p=C[0]+a*(C[k]-C[0])+b*(C[k+1]-C[0]); return q,p
    miss=0;tries=0
    for g in range(goals):
        for _ in range(30):
            q,p=spot(); f=W.at(p[0],p[1],p[2],1.2)
            if f>=0: break
        else: continue
        W.walk([f],1500.0); B.field(q,tuple(p))
        for _ in range(n):
            q2,p2=spot(); f2=W.at(p2[0],p2[1],p2[2],1.2); tries+=1
            if f2<0: miss+=1; continue
            t=W.left(f2); m=B.left(q2,*p2); out.append((round(float(t),1) if t<1e8 else None,round(float(m),1) if m<1e8 else None,tuple(np.round(p,1).tolist()),tuple(np.round(p2,1).tolist())))
    return out,miss,tries
if __name__=='__main__':
    part,of=int(sys.argv[1]),int(sys.argv[2]); N=int(sys.argv[3]) if len(sys.argv)>3 else 120; R=[r for r in T.places() if r['polys'] and M.get(r['id'],{}).get('P')]; R.sort(key=lambda r:(r['c'],r['uid'])); big={}
    for r in sorted(R,key=lambda r:-len(r['polys'])): big.setdefault(r['id'],r)
    L=list(big.values()); rnd=random.Random(5); L=[r for r in L if len(M[r['id']]['P'])>=12]; L=L[:12]+rnd.sample(L[12:],min(len(L)-12,N)); rows=[]
    for r in L[part::of]:
        o,miss,tries=check(r['c'],r['uid']); a=[x for x in o if x[0] is not None]; s=dict(id=r['id'],c=r['c'],uid=r['uid'],pieces=len(M[r['id']]['P']),n=len(o),nofloor=miss,tries=tries,noway=sum(1 for x in a if x[1] is None),short=sum(1 for x in a if x[1] is not None and x[1]<x[0]*0.85-3),long=sum(1 for x in a if x[1] is not None and x[1]>x[0]*1.25+8),worst=[x for x in a if x[1] is not None and (x[1]<x[0]*.85-3 or x[1]>x[0]*1.25+8)][:4],only=sum(1 for x in o if x[0] is None and x[1] is not None),gone=[x for x in a if x[1] is None][:3]); rows.append(s)
    json.dump(rows,open(SC+'/r/meshcheck.%d.json'%part,'w'))
    t=collections.Counter()
    for s in rows: 
        for k in ('n','nofloor','tries','noway','short','long','only'): t[k]+=s[k]
    print(part,len(rows),dict(t),flush=True)
