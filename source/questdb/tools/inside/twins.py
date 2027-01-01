"""twins.py: pieces that share a whole side, that people really walk across (their floors touch in the world), and that were not joined: joined.
    fix(k, at, back) changes one kind k in place -> how many; at = {(old, old): [(count, x, y, z in the building's space)]}"""
import collections, math
import tidy as T
HOLES=(7873738,)          # kinds of building whose cracks between two pieces get a join (gaps): the Inner Sanctum on Zephras Isle, where nobody got through one doorway without. See README.md
def fix(k,at):
    P,N,V=k['P'],k['N'],k['V']; E=collections.defaultdict(list)
    for q,p in enumerate(P):
        for s in range(len(p)):
            if N[q][s]<0: E[p[s],p[(s+1)%len(p)]].append((q,s))
    old=k['old']; near=collections.defaultdict(list)
    for (a,b),l in at.items():
        u,w=old.get(a),old.get(b)
        if u is None or w is None or u==w: continue
        near[min(u,w),max(u,w)]+=l
    n=0; gone=set()
    for (a,b),l in list(E.items()):
        r=E.get((b,a),[])
        if len(l)!=1 or len(r)!=1: continue
        (q,s),(w,t)=l[0],r[0]
        if q>=w: continue
        for c,x,y,z in near.get((q,w),()):
            if T.seg((x,y,z),V[a],V[b])[0]<1.6 and c>=2: N[q][s]=w; N[w][t]=q; n+=1; gone.add((q,w)); break
    if gone: k['L']=[l for l in k['L'] if (min(l[0],l[1]),max(l[0],l[1])) not in gone]
    return n
def around(k,at):
    """pieces that touch in the world, with a detour between them over the pieces: a join where they touch -> how many"""
    import heapq
    P,N,V=k['P'],k['N'],k['V']; lk=collections.defaultdict(list); n=0
    for a,b,x,y,z in k['L']: lk[a].append((b,x,y,z)); lk[b].append((a,x,y,z))
    pr={}
    for (a,b),l in at.items():
        u,w=k['old'].get(a),k['old'].get(b)
        if u is None or w is None or u==w: continue
        c=max(l); key=(min(u,w),max(u,w))
        if key not in pr or c>pr[key]: pr[key]=c
    mid=lambda q:tuple(sum(V[c][j] for c in P[q])/len(P[q]) for j in range(3))
    def way(a,b,most):
        D={a:0.0}; H=[(0.0,a,mid(a))]; done=set()
        while H:
            d,q,p=heapq.heappop(H)
            if q in done: continue
            done.add(q)
            if q==b: return d
            if d>most: return 999
            C=P[q]
            for s,x in enumerate(N[q]):
                if x<0 or x in done: continue
                e=tuple((V[C[s]][j]+V[C[(s+1)%len(C)]][j])/2 for j in range(3)); dd=d+math.dist(p,e)
                if dd<D.get(x,1e18): D[x]=dd; heapq.heappush(H,(dd,x,e))
            for b_,x,y,z in lk[q]:
                if b_ in done: continue
                dd=d+math.dist(p,(x,y,z))
                if dd<D.get(b_,1e18): D[b_]=dd; heapq.heappush(H,(dd,b_,(x,y,z)))
        return 999
    for (u,w),(c,x,y,z) in sorted(pr.items(),key=lambda e:(-e[1][0],e[0])):
        if c<4 or w in N[u] or any(e[0]==w for e in lk[u]): continue
        p=(x,y,z); st=math.dist(mid(u),p)+math.dist(mid(w),p); f=way(u,w,st+6)
        if f-st<(3 if c>=8 else 4): continue
        k['L'].append((u,w,float(x),float(y),float(z))); lk[u].append((w,x,y,z)); lk[w].append((u,x,y,z)); n+=1
    return n
def touches(rs,W,back):
    at=collections.defaultdict(list)
    for r in rs:
        for a,b,c,x,y,z in r['pairs']: at[min(a,b),max(a,b)].append((c,)+tuple(float(v) for v in back(W[r['c'],r['uid']],(x,y,z))))
    return at
def near(k,u,w,p,q,most=60.0):
    """yards from the spot p on piece u over the pieces to the spot q on piece w, over every side where it lies nearest -> yards (999: no way), the pieces"""
    import heapq
    P,N,V=k['P'],k['N'],k['V']; lk=k.get('_lk')
    if lk is None:
        lk=k['_lk']=collections.defaultdict(list)
        for a,b,x,y,z in k['L']: lk[a].append((b,x,y,z)); lk[b].append((a,x,y,z))
    D={u:0.0}; F={u:None}; H=[(0.0,u,p)]; done=set()
    while H:
        d,c,e0=heapq.heappop(H)
        if c in done: continue
        done.add(c)
        if c==w:
            r=[c]
            while F[r[-1]] is not None: r.append(F[r[-1]])
            return d+math.dist(e0,q),r[::-1]
        if d>most: break
        C=P[c]
        for s,n in enumerate(N[c]):
            if n<0 or n in done: continue
            a,b=V[C[s]],V[C[(s+1)%len(C)]]; l2=sum((b[j]-a[j])**2 for j in range(3)); t=sum((e0[j]-a[j])*(b[j]-a[j]) for j in range(3))/max(1e-9,l2); g=min(0.5,0.5/max(1e-9,math.sqrt(l2))); t=max(g,min(1-g,t)); e=tuple(a[j]+t*(b[j]-a[j]) for j in range(3)); dd=d+math.dist(e0,e)
            if dd<D.get(n,1e18): D[n]=dd; F[n]=c; heapq.heappush(H,(dd,n,e))
        for n,x,y,z in lk[c]:
            if n in done: continue
            dd=d+math.dist(e0,(x,y,z))
            if dd<D.get(n,1e18): D[n]=dd; F[n]=c; heapq.heappush(H,(dd,n,(x,y,z)))
    return 999,[]
def gaps(k,over,most=5.0,more=6.0,step=0.9):
    """A hole of the pieces between two of them that people really walk over, level enough to go both ways, where the way over the pieces leads far round (from the very spot, not from the middle of
    the pieces as mesh.py measures it: a doorway whose floor was drawn on top of its kerbs; the arrow led round over the kerbs, for ever): a join in the middle of the hole.
    over: [(old, old, yards, [spots in the building's space])] -> [(piece, piece, yards, yards round, the spot)]"""
    k.pop('_lk',None); got=[]
    for a,b,l,w in sorted(over,key=lambda e:(e[2],e[0],e[1])):
        u,v=k['old'].get(a),k['old'].get(b)
        if u is None or v is None or u==v or l>most or v in k['N'][u] or u in k['N'][v] or any(abs(w[t+1][2]-w[t][2])>step for t in range(len(w)-1)): continue
        if any({e[0],e[1]}=={u,v} and math.dist(e[2:],w[len(w)//2])<4 for e in k['L']): continue
        d,_=near(k,u,v,w[0],w[-1])
        if d-l<more: continue
        m=w[len(w)//2]; k['L'].append((u,v,*map(float,m))); k['_lk'][u].append((v,*m)); k['_lk'][v].append((u,*m)); got.append((u,v,l,round(d,1),tuple(round(float(c),1) for c in m)))
    k.pop('_lk',None); return got
