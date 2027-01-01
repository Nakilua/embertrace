"""tidy.py: fewer pieces for the same floors. Takes a kind's polygons (only the ones people can reach), adds the joins the mesh maker missed,
drops the slivers along the walls, and melts neighbours into bigger pieces as long as those stay (nearly) convex and flat."""
import sys,os,pickle,glob,collections,math
import here; SC=here.SC
DEEP=2.4       # yards: a dead-end sliver no deeper than this is as good as its neighbour
BEND=0.55      # yards: a corner bent inward (or a wall corner) no more than this is straightened
FLAT=0.8       # yards: how far a melted piece may lie off the real floor
CORNERS=9
def area(P): return sum(P[i][0]*P[(i+1)%len(P)][1]-P[(i+1)%len(P)][0]*P[i][1] for i in range(len(P)))/2
def seg(p,a,b):
    dx,dy=b[0]-a[0],b[1]-a[1]; l=dx*dx+dy*dy; t=0 if l==0 else max(0,min(1,((p[0]-a[0])*dx+(p[1]-a[1])*dy)/l)); return math.hypot(a[0]+t*dx-p[0],a[1]+t*dy-p[1]),t
class Mesh:
    """polygons as lists of corners (all turned the same way) and what lies over each side: P[q]=[corner], N[q]=[neighbour or None], A[q]=1..4"""
    def __init__(s,o,ok):
        s.v=o['verts']; s.P={};s.N={};s.A={}; s.links=collections.defaultdict(list); ar={q:area([s.v[c] for c in o['polys'][q][2]]) for q in ok}; turn=sum((a>0)-(a<0) for a in ar.values())<0
        for q in ok:
            a,_,cs,ns=o['polys'][q]; ns=[n if n in ok else None for n in ns]; cs=list(cs)
            if turn: cs=cs[::-1]; ns=ns[::-1]; ns=ns[1:]+ns[:1]       # (side k lies between corner k and k+1)
            s.P[q],s.N[q],s.A[q]=cs,ns,a
        s.into={q:q for q in s.P}; s.eaten={}          # (eaten: how deep what was dropped already reaches beyond a piece)
        # a piece folded over (next to nothing to stand on): gone, and what it joined is joined without it
        for q in [q for q in s.P if (-ar[q] if turn else ar[q])<=0.01]:
            C=s.P[q]; M=sorted({m for m in s.N[q] if m is not None and m in s.P}); at=tuple(sum(s.v[c][k] for c in C)/len(C) for k in range(3)); s.drop(q,M[0] if M else q)
            for b in M[1:]: s.links[M[0]].append((b,)+at); s.links[b].append((M[0],)+at)
    def deg(s,q): return len({n for n in s.N[q] if n is not None})+len(s.links[q])
    def home(s,q):
        while s.into.get(q,q)!=q: q=s.into[q]
        return q
    def drop(s,q,to):
        for k,n in enumerate(s.N[q]):
            if n is not None and n in s.P: s.N[n]=[None if m==q else m for m in s.N[n]]
        del s.P[q],s.N[q]; s.into[q]=to
    def near(s,m,n):
        """still one step or two apart without the piece between?"""
        A={x for x in s.N[m] if x is not None}|{l[0] for l in s.links[m]}
        return n in A or any(n in s.N[x] for x in A if x in s.N)
    def slivers(s,keep=()):
        n=0
        while True:
            hit=0
            for q in sorted(s.P,key=lambda q:abs(area([s.v[c] for c in s.P[q]]))):
                if q in keep or s.links[q] or q not in s.P: continue
                ns=[(k,m) for k,m in enumerate(s.N[q]) if m is not None]; M=sorted({m for _,m in ns})
                if not 1<=len(M)<=3: continue
                P=[s.v[c] for c in s.P[q]]; ar=abs(area(P))
                if ar>(30 if len(M)==1 else 9) or ar>4 and any(s.A[m]!=s.A[q] for m in M): continue
                E=[(P[k],P[(k+1)%len(P)]) for k,_ in ns]; d=max(min(seg(p,a,b)[0] for a,b in E) for p in P)
                if d+s.eaten.get(q,0)>DEEP: continue            # (one after the other, a whole corridor would go)
                old=s.N[q]; s.N[q]=[None]*len(old); cut=[(m,s.N[m]) for m in M]
                for m,_ in cut: s.N[m]=[None if x==q else x for x in s.N[m]]
                if all(s.near(M[0],m) for m in M[1:]): s.N[q]=old; to=max(M,key=lambda m:sum(math.dist(e[0][:2],e[1][:2]) for (k,x),e in zip(ns,E) if x==m)); s.eaten[to]=max(s.eaten.get(to,0),d+s.eaten.get(q,0)); del s.P[q],s.N[q]; s.into[q]=to; hit+=1
                else:
                    s.N[q]=old
                    for m,o in cut: s.N[m]=o
            n+=hit
            if not hit: return n
    def joined(s,a,b):
        """a and b as one piece (corners, sides) or None"""
        if s.A[a]!=s.A[b] or s.links[a] or s.links[b]: return None
        ks=[k for k,m in enumerate(s.N[a]) if m==b]
        if len(ks)!=1: return None
        k=ks[0]; A,NA=s.P[a],s.N[a]; js=[j for j,m in enumerate(s.N[b]) if m==a]
        if len(js)!=1: return None
        j=js[0]; B,NB=s.P[b],s.N[b]
        if A[k]!=B[(j+1)%len(B)] or A[(k+1)%len(A)]!=B[j]: return None
        C=[];M=[]
        for t in range(1,len(A)): i=(k+t)%len(A); C.append(A[i]); M.append(NA[i])      # from the far end of the shared side round to its near end
        for t in range(1,len(B)): i=(j+t)%len(B); C.append(B[i]); M.append(NB[i])
        gone=[]
        # corners that may go: between two walls, or bent inward a little
        while True:
            n=len(C); best=None
            if n<=3: break
            for i in range(n):
                p,c,q=s.v[C[i-1]],s.v[C[i]],s.v[C[(i+1)%n]]; wall=M[i-1] is None and M[i] is None; cr=(c[0]-p[0])*(q[1]-c[1])-(c[1]-p[1])*(q[0]-c[0]); d,t=seg(c,p,q)
                if wall and (cr<=1e-9 and d<=BEND*1.6 or cr>0 and d<=BEND*.8): 
                    if best is None or (cr>1e-9,d)<best[0]: best=((cr>1e-9,d),i)
            if best is None: break
            i=best[1]; gone.append(C[i]); C.pop(i); M.pop(i)
        n=len(C)
        if n>CORNERS or n<3 or len(set(C))!=n: return None
        for i in range(n):
            p,c,q=s.v[C[i-1]],s.v[C[i]],s.v[C[(i+1)%n]]; cr=(c[0]-p[0])*(q[1]-c[1])-(c[1]-p[1])*(q[0]-c[0])
            if cr<0 and seg(c,p,q)[0]>BEND*.35: return None
        for c in set(A)|set(B)|set(gone):
            if abs(s.zat(C,s.v[c])-s.v[c][2])>FLAT: return None
        return C,M
    def zat(s,C,p):
        """the height of the piece with corners C at p"""
        o=s.v[C[0]]; best=None
        for k in range(1,len(C)-1):
            a,b=s.v[C[k]],s.v[C[k+1]]; d00,d01,d10,d11=a[0]-o[0],b[0]-o[0],a[1]-o[1],b[1]-o[1]; det=d00*d11-d01*d10
            if abs(det)<1e-9: continue
            u=((p[0]-o[0])*d11-d01*(p[1]-o[1]))/det; v=(d00*(p[1]-o[1])-(p[0]-o[0])*d10)/det; m=min(u,v,1-u-v)
            if best is None or m>best[0]: best=(m,o[2]+u*(a[2]-o[2])+v*(b[2]-o[2]))
        return best[1] if best else o[2]
    def melt(s):
        import heapq
        def size(q): return abs(area([s.v[c] for c in s.P[q]]))
        H=[]
        for a in s.P:
            for k,b in enumerate(s.N[a]):
                if b is not None and a<b: H.append((-math.dist(s.v[s.P[a][k]][:2],s.v[s.P[a][(k+1)%len(s.P[a])]][:2])/ (1+min(size(a),size(b)))**.25,a,b))
        heapq.heapify(H); n=0; ver=collections.Counter()
        while H:
            _,a,b=heapq.heappop(H)
            if a not in s.P or b not in s.P: continue
            r=s.joined(a,b)
            if not r: continue
            C,M=r
            for m in s.N[b]:
                if m is not None and m!=a: s.N[m]=[a if x==b else x for x in s.N[m]]
            s.P[a],s.N[a]=C,M; del s.P[b],s.N[b]; s.into[b]=a; n+=1; s.eaten[a]=max(s.eaten.get(a,0),s.eaten.get(b,0))
            for k,m in enumerate(M):
                if m is not None: H_=(-math.dist(s.v[C[k]][:2],s.v[C[(k+1)%len(C)]][:2])/(1+min(size(a),size(m)))**.25,min(a,m),max(a,m)); heapq.heappush(H,H_)
        return n
    def walls(s):
        """wall corners that say next to nothing"""
        n=0
        for q in s.P:
            C,M=s.P[q],s.N[q]
            while len(C)>3:
                best=None
                for i in range(len(C)):
                    if M[i-1] is None and M[i] is None:
                        d,_=seg(s.v[C[i]],s.v[C[i-1]],s.v[C[(i+1)%len(C)]])
                        if d<=BEND*.8 and (best is None or d<best[0]) and abs(s.zat(C[:i]+C[i+1:],s.v[C[i]])-s.v[C[i]][2])<=FLAT: best=(d,i)
                if best is None: break
                C.pop(best[1]); M.pop(best[1]); n+=1
        return n
SHORT=1.7      # yards: sides shorter than this are pulled together
def pull(m,short=SHORT):
    """short sides pulled together into one corner, where every piece round them stays whole"""
    own=collections.defaultdict(set)
    for q,C in m.P.items():
        for c in C: own[c].add(q)
    m.v=[tuple(v) for v in m.v]; import heapq
    def wall(c): return any(m.N[q][k] is None or m.N[q][k-1] is None for q in own[c] for k in [m.P[q].index(c)])
    def good(C,at,old):
        """still one piece, turned the same way and bent inward next to nothing"""
        n=len(C); P=[at.get(c,m.v[c]) for c in C]
        if area(P)<=0.02: return False
        for i in range(n):
            p,c,q=P[i-1],P[i],P[(i+1)%n]; cr=(c[0]-p[0])*(q[1]-c[1])-(c[1]-p[1])*(q[0]-c[0])
            if cr<0 and seg(c,p,q)[0]>BEND*.35: return False
        return True
    H=[]
    def push(q):
        C=m.P[q]
        for k in range(len(C)):
            a,b=C[k],C[(k+1)%len(C)]; d=math.dist(m.v[a][:2],m.v[b][:2])
            if d<short and abs(m.v[a][2]-m.v[b][2])<1.2: heapq.heappush(H,(d,min(a,b),max(a,b)))
    for q in m.P: push(q)
    n=0
    while H:
        d,u,w=heapq.heappop(H)
        if not own[u] or not own[w] or abs(math.dist(m.v[u][:2],m.v[w][:2])-d)>1e-9: continue
        both=own[u]&own[w]
        if not both: continue
        side=[];bad=False
        for q in both:
            C=m.P[q]; i,j=C.index(u),C.index(w); l=len(C)
            if (i+1)%l==j: side.append((q,i))
            elif (j+1)%l==i: side.append((q,j))
            else: bad=True
        if bad or not side: continue
        inner=any(m.N[q][k] is not None for q,k in side); wu,ww=wall(u),wall(w)
        if inner and wu and ww: continue                        # (a way through between two walls: stays open)
        # a piece of three corners goes: it must not be a joint of its own (links) nor leave two pieces joined twice
        gone=[q for q in both if len(m.P[q])==3]
        if any(m.links[q] for q in gone): continue
        if any(all(x is None for x in m.N[q]) and abs(area([m.v[c] for c in m.P[q]]))>1 for q in gone): continue      # (all there is of that floor)
        A,B=m.v[u],m.v[w]; mid=tuple((A[k]+B[k])/2 for k in range(3)); tries=[A] if wu and not ww else [B] if ww and not wu else [mid,A,B]
        for at in tries:
            ok=True
            for q in (own[u]|own[w])-set(gone):
                C=[c for c in m.P[q] if not (c==w and q in both)]
                C=[u if c==w else c for c in C]
                if not good(C,{u:at},None): ok=False; break
                if abs(m.zat([c for c in m.P[q]],at)-at[2])>FLAT and q in both: ok=False; break
            if ok: break
        else: continue
        # two pieces may touch along one side only after it
        for q in gone:
            C,M=m.P[q],m.N[q]; k=[k for x,k in side if x==q][0]; x,y=M[(k+1)%3],M[(k+2)%3]
            if x is not None and y is not None and (x==y or y in [z for z in m.N[x] if z is not None]): ok=False
        if not ok: continue
        for q,k in side:
            if q in gone:
                M=m.N[q]; x,y=M[(k+1)%3],M[(k+2)%3]
                if x is not None: m.N[x]=[y if z==q else z for z in m.N[x]]
                if y is not None: m.N[y]=[x if z==q else z for z in m.N[y]]
                for c in m.P[q]: own[c].discard(q)
                m.into[q]=x if x is not None else y if y is not None else q; del m.P[q],m.N[q]
            else:
                C,M=m.P[q],m.N[q]; C=C[k:]+C[:k]; M=M[k:]+M[:k]          # (turned so that the side that goes is the first)
                C.pop(1 if C[1]==w else 0); M.pop(0); m.P[q],m.N[q]=C,M
                own[w].discard(q); own[u].add(q)
        for q in list(own[w]):
            m.P[q]=[u if c==w else c for c in m.P[q]]; own[u].add(q)
        own[w]=set(); m.v[u]=at; n+=1
        for q in own[u]: push(q)
    return n
def check(m):
    """every side shared by two pieces has the same two corners in both"""
    bad=0
    for q in m.P:
        C,M=m.P[q],m.N[q]
        if len(C)!=len(M) or len(set(C))!=len(C): bad+=1; continue
        for k,x in enumerate(M):
            if x is None: continue
            if x not in m.P: bad+=1; continue
            D,L=m.P[x],m.N[x]; e=(C[(k+1)%len(C)],C[k])
            if not any(L[j]==q and (D[j],D[(j+1)%len(D)])==e for j in range(len(D))): bad+=1
    return bad
def places():
    R=[]
    for f in glob.glob(SC+'/r/places'+os.environ.get('WK','')+'/*.pkl'): R+=pickle.load(open(f,'rb'))
    return R
def reached(R):
    U=collections.defaultdict(set)
    for r in R: U[r['id']]|=set(r['polys'])
    return U
def tidy(o,ok,pairs=()):
    m=Mesh(o,ok); n0=len(m.P)
    # joins the mesh maker missed
    par={q:q for q in m.P}
    def find(a):
        while par[a]!=a: par[a]=par[par[a]]; a=par[a]
        return a
    for q in m.P:
        for x in m.N[q]:
            if x is not None: par[find(x)]=find(q)
    for a,b,n,x,y,z in sorted(pairs,key=lambda e:-e[2]):
        if a in m.P and b in m.P and find(a)!=find(b): par[find(a)]=find(b); m.links[a].append((b,x,y,z)); m.links[b].append((a,x,y,z))
    for _ in range(3): m.slivers(); m.melt(); pull(m)
    m.slivers(); m.melt(); m.walls(); return m
if __name__=='__main__':
    KD=sys.argv[1] if len(sys.argv)>1 else 'kinds'; R=places(); U=reached(R); tot=collections.Counter(); only=[int(a) for a in sys.argv[2:]]
    for i in sorted(U):
        if only and i not in only or not U[i]: continue
        o=pickle.load(open(SC+'/r/%s/%d.pkl'%(KD,i),'rb')); m=tidy(o,U[i]); tot['bad sides']+=check(m); a=(len(U[i]),len(m.P),sum(len(c) for c in m.P.values()),len({c for q in m.P.values() for c in q})); tot.update(dict(zip(('before','after','sides','corners'),a)))
        if only: print(i,a); pickle.dump(dict(id=i,verts=o['verts'],polys=[(m.A[q],0,m.P[q],[-1 if n is None else 0 for n in m.N[q]]) for q in m.P]),open(SC+'/r/tidy%d.pkl'%i,'wb'))
    print(dict(tot))
