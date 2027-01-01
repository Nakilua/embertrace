"""mesh.py: every kind of building as few flat pieces that fit together (tidy.py), with the joins the mesh maker missed and without the ones it made up.
    kinds() -> {kind: dict(P=[[corner numbers]], N=[[neighbour or -1]], A=[1..4], V=[(x,y,z)], L=[(a, b, x,y,z)], old={polygon of r/kinds: piece})}"""
import sys,os,pickle,collections,math
import numpy as np
import here
import tidy as T, world, casc, twins
SC=T.SC; WK=os.environ.get('WK',''); OUT=SC+'/r/mesh'+WK+'.pkl'
def wmos(): return {(v[0],v[1]):v for v in pickle.load(open(SC+'/r/wmos.pkl','rb'))}
def back(v,p):
    """a world point in the building's own space"""
    R=world.rot(*v[4]); pos=v[3]; Q=np.array([world.MID-p[0]-pos[2],world.MID-p[1]-pos[0],p[2]-pos[1]]); return (Q@R)/v[8]
LEAF=16; LONG=[]
def order(m):
    """the pieces in blocks of 16 that lie close together: small when packed, and quick to look up by where they lie"""
    C={q:tuple(sum(m.v[c][k] for c in cs)/len(cs) for k in range(3)) for q,cs in m.P.items()}
    def near(l):
        S=set(l); seen=set(); out=[]
        for s in l:
            if s in seen: continue
            q=collections.deque([s]); seen.add(s)
            while q:
                a=q.popleft(); out.append(a)
                for x in m.N[a]:
                    if x in S and x not in seen: seen.add(x); q.append(x)
        return out
    def split(l):
        if len(l)<=LEAF: return near(l)
        s=[max(C[q][k] for q in l)-min(C[q][k] for q in l) for k in range(3)]; s[2]*=1.5; k=s.index(max(s)); l=sorted(l,key=lambda q:(C[q][k],q)); h=-(-(len(l)//2)//LEAF)*LEAF; return split(l[:h])+split(l[h:])
    return split(sorted(m.P))
def nearest(m,o,ok,far=2.6,high=1.4):
    """crumbs of floor the tidying dropped with nothing beside them -> {polygon: the piece that lies nearest}"""
    out={}; lost=[q for q in ok if m.home(q) not in m.P]
    if not lost: return out
    g=collections.defaultdict(list)
    for q,cs in m.P.items():
        X=[m.v[c][0] for c in cs]; Y=[m.v[c][1] for c in cs]
        for i in range(int((min(X)-far)//8),int((max(X)+far)//8)+1):
            for j in range(int((min(Y)-far)//8),int((max(Y)+far)//8)+1): g[i,j].append(q)
    for q in lost:
        P=[o['verts'][c] for c in o['polys'][q][2]]; best=None; T_=P+[tuple(sum(a[k] for a in P)/len(P) for k in range(3))]
        for p in T_:
            for r in g.get((int(p[0]//8),int(p[1]//8)),()):
                C=[m.v[c] for c in m.P[r]]; n=len(C); ins=all((C[(k+1)%n][0]-C[k][0])*(p[1]-C[k][1])-(C[(k+1)%n][1]-C[k][1])*(p[0]-C[k][0])>=0 for k in range(n)); d=0.0 if ins else min(T.seg(p,C[k],C[(k+1)%n])[0] for k in range(n))
                if d>far: continue
                dz=abs(m.zat(m.P[r],p)-p[2])
                if dz>high: continue
                e=d+dz*1.2
                if best is None or e<best[0]: best=(e,r)
        if best: out[q]=best[1]
    return out
HOLLOW=0.35      # yards: a piece may be hollow by no more than this
def hollow(P):
    """how deep a corner of the piece lies inside the line of one of its sides"""
    n=len(P); d=0.0
    for a in range(n):
        u,w=P[a],P[(a+1)%n]; l=math.hypot(w[0]-u[0],w[1]-u[1]) or 1.0
        for b in range(n): d=max(d,-((w[0]-u[0])*(P[b][1]-u[1])-(w[1]-u[1])*(P[b][0]-u[0]))/l)
    return d
def crosses(a,b,c,d):
    o=lambda p,q,r:(q[0]-p[0])*(r[1]-p[1])-(q[1]-p[1])*(r[0]-p[0])
    return o(a,b,c)*o(a,b,d)<0 and o(c,d,a)*o(c,d,b)<0
def convex(m):
    """pieces bent like a sickle are cut until none is hollow: where you stand is asked of a piece side by side, which only full ones answer rightly -> {piece: its parts}"""
    parts={}; todo=list(m.P)
    while todo:
        q=todo.pop(); C=m.P[q]; P=[m.v[c] for c in C]; n=len(C); h=hollow(P)
        if h<=HOLLOW or n<4: continue
        best=None
        for a in range(n):
            for b in range(a+2,n):
                if a==0 and b==n-1: continue
                A=P[a:b+1]; B=P[b:]+P[:a+1]; x,y=T.area(A),T.area(B)
                if x<=0.05 or y<=0.05 or any(crosses(P[a],P[b],P[k],P[(k+1)%n]) for k in range(n) if k not in (a,b) and (k+1)%n not in (a,b)): continue
                e=(round(max(hollow(A),hollow(B),HOLLOW),2),math.dist(P[a][:2],P[b][:2]))
                if best is None or e<best[0]: best=(e,a,b)
        if best is None or best[0][0]>=h-0.02: continue
        a,b=best[1:]; N=m.N[q]; r=max(max(m.P),max(m.into))+1; o=next((k for k,v in parts.items() if q in v),q); parts.setdefault(o,[q]).append(r); m.into[r]=r
        m.P[r],m.N[r],m.A[r]=C[b:]+C[:a+1],N[b:]+N[:a]+[q],m.A[q]; m.P[q],m.N[q]=C[a:b+1],N[a:b]+[r]
        for k,x in enumerate(m.N[r][:-1]):
            if x is None: continue
            D=m.P[x]; e=(m.P[r][k+1],m.P[r][k]); m.N[x]=[r if y==q and (D[j],D[(j+1)%len(D)])==e else y for j,y in enumerate(m.N[x])]
        todo+=[q,r]
    # joins of a piece that was cut belong to the part they lie on
    for o,l in parts.items():
        L=m.links.pop(o,[]); m.links[o]=[]
        for b,x,y,z in L:
            p=part(m,l,(x,y)); m.links[p].append((b,x,y,z)); m.links[b]=[(p,)+tuple(e[1:]) if e[0]==o and tuple(e[1:4])==(x,y,z) else e for e in m.links[b]]
    return parts
def part(m,l,p):
    """of the parts l of a piece the one that lies nearest to p"""
    def far(q):
        C=[m.v[c] for c in m.P[q]]; n=len(C)
        if all((C[(k+1)%n][0]-C[k][0])*(p[1]-C[k][1])-(C[(k+1)%n][1]-C[k][1])*(p[0]-C[k][0])>=0 for k in range(n)): return 0.0
        return min(T.seg(p,C[k],C[(k+1)%n])[0] for k in range(n))
    return min(l,key=far)
def steps(m,a,b,most):
    s={a};q=[a]
    for d in range(1,most+1):
        n=[]
        for x in q:
            for y in [z for z in m.N[x] if z is not None]+[l[0] for l in m.links[x]]:
                if y not in s:
                    if y==b: return d
                    s.add(y); n.append(y)
        q=n
    return 99
def walk(m,a,b,most):
    """yards from the middle of piece a to the middle of b over neighbours (middles of the sides), up to `most`"""
    import heapq
    mid=lambda q:tuple(sum(m.v[c][k] for c in m.P[q])/len(m.P[q]) for k in range(3)); D={a:0.0}; H=[(0.0,a,mid(a))]; done=set()
    while H:
        d,q,p=heapq.heappop(H)
        if q in done: continue
        done.add(q)
        if q==b: return d
        if d>most: return 1e9
        C=m.P[q]
        for k,n in enumerate(m.N[q]):
            if n is None or n in done: continue
            u,w=m.v[C[k]],m.v[C[(k+1)%len(C)]]; e=tuple((u[j]+w[j])/2 for j in range(3)); dd=d+math.dist(p,e)
            if dd<D.get(n,1e18): D[n]=dd; heapq.heappush(H,(dd,n,e))
        for l in m.links[q]:
            if l[0] in done: continue
            e=l[1:4]; dd=d+math.dist(p,e)
            if dd<D.get(l[0],1e18): D[l[0]]=dd; heapq.heappush(H,(dd,l[0],e))
    return 1e9
def make(say=True):
    R=T.places(); U=T.reached(R); W=wmos(); by=collections.defaultdict(list)
    for r in R:
        if r['polys']: by[r['id']].append(r)
    out={}; n=collections.Counter()
    for i in sorted(by):
        o=pickle.load(open(SC+'/r/kinds'+WK+'/%d.pkl'%i,'rb')); ok=U[i]; seen=collections.Counter(); touch=collections.Counter(); at={}
        for r in by[i]:
            have=set(r['polys']); t=set()
            for a,b,c,x,y,z in r['pairs']:
                k=(min(a,b),max(a,b)); t.add(k); e=at.get(k)
                if e is None or c>e[0]: at[k]=(c,r['uid'],r['c'],x,y,z)
            for a in have:
                for b in o['polys'][a][3]:
                    if b in have and a<b: seen[a,b]+=1; touch[a,b]+=(a,b) in t
        made=[k for k in seen if not touch[k]]; P=[list(q) for q in o['polys']]; n['made up']+=len(made)
        for a,b in made:
            for x,y in ((a,b),(b,a)): P[x][3]=[-1 if m==y else m for m in P[x][3]]
        m=T.tidy(dict(o,polys=P),ok); laid=[]; m.v=list(m.v); k0=len(m.P); cut=convex(m); n['cut to be full']+=len(m.P)-k0; n['bad sides']+=T.check(m) if cut else 0
        near_=nearest(m,o,ok); own={}
        def home(q):
            h=m.home(q)
            if h not in m.P: return near_.get(q,-1)
            if h in cut:
                if q not in own: C=[o['verts'][c] for c in o['polys'][q][2]]; own[q]=part(m,cut[h],(sum(a[0] for a in C)/len(C),sum(a[1] for a in C)/len(C)))
                return own[q]
            return h
        # the joins that are missing: those that touch in the world and lie far apart over the pieces
        L=[]
        for (a,b),(c,uid,cc,x,y,z) in sorted(at.items(),key=lambda e:-e[1][0]):
            u,w=home(a),home(b)
            if u==w or u not in m.P or w not in m.P or w in m.N[u] or any(l[0]==w for l in m.links[u]): continue
            p=back(W[cc,uid],(x,y,z)); mid=lambda q:tuple(sum(m.v[t][k] for t in m.P[q])/len(m.P[q]) for k in range(3))
            if steps(m,u,w,2)<99: n['two steps']+=1; continue
            straight=math.dist(mid(u),p)+math.dist(mid(w),p); far=walk(m,u,w,straight+14)
            if far<straight+(4 if c>=4 else 8) or c<2: n['no great detour']+=1; continue
            m.links[u].append((w,)+tuple(p)); m.links[w].append((u,)+tuple(p)); n['joins added']+=1; n['apart before']+=far>1e8
        # and those with a hole of the pieces between them (over: [(a, b, yards, way)])
        hole={}
        for r in by[i]:
            for a,b,l,way in r['over']:
                k=(min(a,b),max(a,b)); 
                if k not in hole or l<hole[k][0]: hole[k]=(l,r['uid'],r['c'],way if a<b else way[::-1])
        par={q:q for q in m.P}
        def root(a):
            while par[a]!=a: par[a]=par[par[a]]; a=par[a]
            return a
        for q in m.P:
            for x in [x for x in m.N[q] if x is not None]+[l[0] for l in m.links[q]]: par[root(x)]=root(q)
        for (a,b),(l,uid,cc,way) in sorted(hole.items(),key=lambda e:e[1][0]):
            u,w=home(a),home(b)
            if u==w or u not in m.P or w not in m.P or w in m.N[u] or any(x[0]==w for x in m.links[u]): continue
            apart=root(u)!=root(w)
            if l>4 and not apart: n['long way over a hole, not needed']+=1; continue
            W_=[back(W[cc,uid],p) for p in way]; mid=lambda q:tuple(sum(m.v[t][k] for t in m.P[q])/len(m.P[q]) for k in range(3)); straight=math.dist(mid(u),W_[0])+l+math.dist(mid(w),W_[-1])
            if not apart:
                if steps(m,u,w,2)<99: n['over: two steps']+=1; continue
                far=walk(m,u,w,straight+14)
                if far<straight+4: n['over: no great detour']+=1; continue
            if l<=5: p=W_[len(W_)//2]; m.links[u].append((w,)+tuple(p)); m.links[w].append((u,)+tuple(p)); n['over: joins added']+=1; n['over: apart before']+=apart
            else:
                # a long one: small steps of floor along the way, one every two or three yards
                k=max(1,round(l/2.6)); last=u; n['long ways laid']+=1; LONG.append((round(l,1),i,a,b,k))
                for t in range(1,k+1):
                    f=(len(W_)-1)*t/(k+1); g=int(f); p=tuple(W_[g][j]+(W_[min(g+1,len(W_)-1)][j]-W_[g][j])*(f-g) for j in range(3)); q=max(m.P)+1+len(m.into); c0=len(m.v); m.v.extend([(p[0]-.6,p[1]-.6,p[2]),(p[0]+.6,p[1]-.6,p[2]),(p[0]+.6,p[1]+.6,p[2]),(p[0]-.6,p[1]+.6,p[2])]); m.P[q]=[c0,c0+1,c0+2,c0+3]; m.N[q]=[None]*4; m.A[q]=m.A[u]; m.into[q]=q; par[q]=q; laid.append(q)
                    e=tuple((p[j]+(prev[j] if t>1 else W_[0][j]))/2 for j in range(3)); m.links[last].append((q,)+e); m.links[q].append((last,)+e); par[root(q)]=root(last); last=q; prev=p
                e=tuple((prev[j]+W_[-1][j])/2 for j in range(3)); m.links[last].append((w,)+e); m.links[w].append((last,)+e)
            par[root(w)]=root(u)
        od=order(m)
        new={q:k for k,q in enumerate(od)}; vi={}; V=[]
        for q in od:
            for c in m.P[q]:
                if c not in vi: vi[c]=len(V); V.append(tuple(float(t) for t in m.v[c]))
        S=set()
        for q in od:
            for l in m.links[q]:
                if l[0] in new and (l[0],q)+l[1:4] not in S: S.add((q,)+l)
        old={}
        for q in ok:
            h=home(q)
            if h in new: old[q]=new[h]; n['crumbs given to the piece beside them']+=q in near_
            else: n['lost pieces']+=1
        # a piece is read as a fan of flat triangles from its first corner: the corner that brings it nearest to the real floor comes first
        real=collections.defaultdict(list)
        for q,h in old.items(): real[od[h]]+= [o['verts'][c] for c in o['polys'][q][2]]
        for q in od:
            C=m.P[q]; l=len(C)
            if l<4 or q not in real: continue
            Z=[m.v[c] for c in C]; e=[]
            for k in range(l):
                D=C[k:]+C[:k]; e.append((max(abs(m.zat(D,p)-p[2]) for p in real[q]),k))
            b,k=min(e); w=e[0][0]; n['fan off by more than a yard']+=b>1; n['fan was off by more than a yard']+=w>1
            if k: m.P[q],m.N[q]=C[k:]+C[:k],m.N[q][k:]+m.N[q][:k]
        out[i]=dict(P=[[vi[c] for c in m.P[q]] for q in od],N=[[-1 if x is None or x not in new else new[x] for x in m.N[q]] for q in od],A=[m.A[q] for q in od],V=V,L=[(new[a],new[b],float(x),float(y),float(z)) for a,b,x,y,z in S],old=old,box=o['box']); at_=twins.touches(by[i],W,back); n['sides joined that touch']+=twins.fix(out[i],at_); n['joins against a detour']+=twins.around(out[i],at_); n['joins over a hole']+=len(twins.gaps(out[i],[(u_,v_,l_,[back(W[r['c'],r['uid']],p) for p in w_]) for r in by[i] for u_,v_,l_,w_ in r['over']])) if i in twins.HOLES else 0; n['kinds']+=1; n['pieces']+=len(od); n['bad']+=T.check(m); n['sides']+=sum(len(m.P[q]) for q in od); n['corners']+=len(V); n['links']+=len(S)
        # is every piece still joined to the others it was joined to?
        par=list(range(len(od)))
        def find(a):
            while par[a]!=a: par[a]=par[par[a]]; a=par[a]
            return a
        for a,ns in enumerate(out[i]['N']):
            for b in ns:
                if b>=0: par[find(b)]=find(a)
        for a,b,*_ in out[i]['L']: par[find(a)]=find(b)
        n['separate parts']+=len({find(a) for a in range(len(od))})
    if say: print(dict(n))
    pickle.dump(out,open(OUT,'wb')); return out
_M=None
def kinds():
    global _M
    if _M is None: _M=pickle.load(open(OUT,'rb'))
    return _M
if __name__=='__main__': make()
