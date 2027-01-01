"""places.py part of: every placed building in the real world: what of it people can walk to, and where its doors are.
-> r/places35/<job>.pkl: [dict(uid, id, c, polys={reached polygon: share}, doors=[(polygon, x,y,z on the sill, x,y,z outside, yards wide, what lies outside)])]"""
import sys,os,pickle,time,math,collections,glob,traceback
import here
import numpy as np, world, casc, ctypes as C
from ground_land import Land
WK=os.environ.get('WK',''); OUTD=casc.SC+'/r/places'+WK; M=16.0; lib=world.lib; p=world.p; T,MID=world.T,world.MID
_k={}
def kind(i):
    if i not in _k:
        f=casc.SC+'/r/kinds'+WK+'/%d.pkl'%i; o=pickle.load(open(f,'rb')) if os.path.exists(f) else dict(polys=[],verts=[])
        _k[i]=(np.array(o['verts'],float).reshape(-1,3),[q[2] for q in o['polys']],[q[0] for q in o['polys']],[q[3] for q in o['polys']])
    return _k[i]
def corners(v): i,pos,ro,sc=v[2],v[3],v[4],v[8]; return world.put(kind(i)[0],pos,world.rot(*ro),sc)
def jobs():
    """placements that share one piece of the world: [(c, box, [placement])], small ones by map tile, large ones alone"""
    W=pickle.load(open(casc.SC+'/r/wmos.pkl','rb')); J=collections.defaultdict(list); big=[]
    for v in W:
        if not kind(v[2])[1]: continue
        X=corners(v); b=(X[:,0].min()-M,X[:,1].min()-M,X[:,0].max()+M,X[:,1].max()+M); s=max(b[2]-b[0],b[3]-b[1])
        if s>420: big.append((v[0],b,[v]))
        else: J[v[0],int((MID-(b[0]+b[2])/2)//T),int((MID-(b[1]+b[3])/2)//T)].append((b,v))
    out=[]
    for k,l in sorted(J.items()): bs=[a for a,_ in l]; out.append((k[0],(min(b[0] for b in bs),min(b[1] for b in bs),max(b[2] for b in bs),max(b[3] for b in bs)),[v for _,v in l]))
    return out+big
_sp=None
def spawns():
    global _sp
    if _sp is None:
        D=pickle.load(open(casc.SC+'/r/db.pkl','rb')); _sp={0:[],1:[],2991:[]}
        for t in (D['cre'],D['gob']):
            for i,l in t.items():
                for a in l:
                    if a[0] in _sp: _sp[a[0]].append(a[1:4])
        for i,l in D['path'].items():
            for a in l:
                if a[0] in _sp: _sp[a[0]].append(a[1:4])
        _sp={k:np.array(v,float).reshape(-1,3) for k,v in _sp.items()}
    return _sp
def cluster(P,far=1.6):
    """points that hang together -> lists of their numbers"""
    n=len(P); g=collections.defaultdict(list); lab=[-1]*n
    for i,a in enumerate(P): g[int(a[0]//far),int(a[1]//far)].append(i)
    out=[]
    for i in range(n):
        if lab[i]>=0: continue
        k=len(out); out.append([]); st=[i]; lab[i]=k
        while st:
            a=st.pop(); out[k].append(a); cx,cy=int(P[a][0]//far),int(P[a][1]//far)
            for x in (cx-1,cx,cx+1):
                for y in (cy-1,cy,cy+1):
                    for b in g.get((x,y),()):
                        if lab[b]<0 and (P[a][0]-P[b][0])**2+(P[a][1]-P[b][1])**2<=far*far and abs(P[a][2]-P[b][2])<2: lab[b]=k; st.append(b)
    return out
def job(c,box,L,say=False,grow=1.0,tol=1.3):
    W=world.region(c,*box); off,z,ce,tag=W.every(); n=len(z); land=Land.get(c)
    if not n: return []
    # where to start: the open ground all round, where our own map says one can be; and wherever people of the game stand
    ny=W.ny; cell=np.repeat(np.arange(W.nx*W.ny),np.diff(off)); ci,cj=cell//ny,cell%ny; X=W.x0+(ci+.5)*.5; Y=W.y0+(cj+.5)*.5
    rim=((ci<2)|(cj<2)|(ci>=W.nx-2)|(cj>=W.ny-2))&(tag<=0); seeds=np.nonzero(rim)[0]; gx=((X[seeds]-land.x0)//land.cs).astype(int); gy=((Y[seeds]-land.y0)//land.cs).astype(int); mem={}
    def known(a,b):
        if (a,b) not in mem: mem[a,b]=bool(land.levels(a,b))
        return mem[a,b]
    seeds=seeds[np.array([known(a,b) for a,b in zip(gx,gy)],bool)] if len(seeds) else seeds
    S=spawns()[c]; S=S[(S[:,0]>box[0])&(S[:,0]<box[2])&(S[:,1]>box[1])&(S[:,1]<box[3])]; f=W.many(S,2.0) if len(S) else np.zeros(0,np.int32); seeds=np.concatenate([seeds.astype(np.int32),f[f>=0].astype(np.int32)])
    import reach2; ok=reach2.reachable(W,c,box,S=seeds)          # (on foot, with a hop onto a low ledge, and over the lifts)
    # which polygon every floor belongs to
    V=[];st=[0];ix=[];own=[]; base=0
    for k,v in enumerate(L):
        Q=corners(v); V.append(Q)
        for q,cs in enumerate(kind(v[2])[1]): ix+= [base+a for a in cs]; st.append(len(ix)); own.append((k,q))
        base+=len(Q)
    V=np.ascontiguousarray(np.concatenate(V)); st=np.array(st,np.int32); ix=np.array(ix,np.int32); lab=np.zeros(n,np.int32); lib.w_label(W.h,len(own),p(st),p(ix),p(V),grow,tol,p(lab))
    reach2.grow(W,st,ix,V,grow,ok,tag,lab,[v[1] for v in L])          # (over a bowl or a hump a piece lies yards off the real floor: what one walks on from its rim is its floor too)
    has=np.zeros(len(own),np.int32); al=np.zeros(len(own),np.int32); lib.w_covered(W.h,p(lab),p(ok),p(has),p(al))
    good=has>=np.maximum(np.minimum(4,np.maximum(1,0.5*al)),0.15*al)
    # a crumb too small to have a half yard of its own counts when it lies between two that do (the only way through may lead over it)
    num={o:i for i,o in enumerate(own)}; hit=True
    while hit:
        hit=False
        for i in np.nonzero(~good&(al<4))[0].tolist():
            k,q=own[i]
            if sum(1 for x in set(kind(L[k][2])[3][q]) if x>=0 and good[num[k,x]])>=2: good[i]=True; hit=True
    # polygons nobody comes to do not count: their floors are outside for us
    lab2=np.where((lab>0)&good[np.maximum(lab,1)-1],lab,0).astype(np.int32)
    comp=np.zeros(n,np.int32); cap=n; size=np.zeros(cap,np.int32); edge=np.zeros(cap,np.uint8); nc=lib.w_comps(W.h,p(lab2),p(ok),p(comp),cap,p(size),p(edge)); size=size[:nc]; edge=edge[:nc]
    soil=np.bincount(comp[tag==0],minlength=nc+1)[1:nc+1] if nc else np.zeros(0,int)          # (how much of it is the land itself)
    isle=(edge==0)&(soil<0.3*np.maximum(size,1))                                              # a hole in the pieces, not the open air
    counts=((edge>0)|((size>=80)&~isle)).astype(np.uint8); cap=400000; out=np.zeros((cap,4),np.int32); m=lib.w_contacts(W.h,p(lab2),p(ok),p(comp),p(np.ascontiguousarray(counts)),p(out),cap); out=out[:min(m,cap)]
    R=[dict(uid=v[1],id=v[2],c=c,polys={},doors=[]) for v in L]
    for q in np.nonzero(good)[0]: k,a=own[q]; R[k]['polys'][a]=round(float(has[q])/max(1,int(al[q])),2) if al[q] else 1.0
    # which polygons really touch, in one building and from one building to the next
    cap=300000; ab=np.zeros((cap,2),np.int32); w4=np.zeros((cap,4)); m=min(cap,lib.w_pairs(W.h,p(lab2),p(ok),p(ab),p(w4),cap))
    for r in R: r['pairs']=[]; r['next']=[]
    for (a,b),(cnt,x_,y_,z_) in zip(ab[:m].tolist(),w4[:m].tolist()):
        (k1,q1),(k2,q2)=own[a],own[b]; e=(int(cnt),round(x_,1),round(y_,1),round(z_,1))
        if k1==k2: R[k1]['pairs'].append((q1,q2)+e)
        else: R[k1]['next'].append((q1,L[k2][1],q2)+e); R[k2]['next'].append((q2,L[k1][1],q1)+e)
    # over the holes: from which piece one walks into which
    for r in R: r['over']=[]; r['nextover']=[]
    if isle.any():
        cap=60000; K=2+3*24; ab=np.zeros((cap,2),np.int32); wk=np.zeros((cap,K)); m=min(cap,lib.w_bridge(W.h,p(lab2),p(ok),p(comp),p(np.ascontiguousarray(isle.astype(np.uint8))),60.0,p(ab),p(wk),K,cap))
        for (a,b_),o in zip(ab[:m].tolist(),wk[:m]):
            (k1,q1),(k2,q2)=own[a],own[b_]; way=[tuple(round(float(v),2) for v in o[2+3*t:5+3*t]) for t in range(int(o[1]))]; l=round(float(o[0]),1)
            if k1==k2: R[k1]['over'].append((q1,q2,l,way))
            else: R[k1]['nextover'].append((q1,L[k2][1],q2,l,way)); R[k2]['nextover'].append((q2,L[k1][1],q1,l,way[::-1]))
    # contacts of one building with one outside, that hang together = a door
    par=list(range(len(own))); at={o:i for i,o in enumerate(own)}
    def root(a):
        while par[a]!=a: par[a]=par[par[a]]; a=par[a]
        return a
    for i,(k,q) in enumerate(own):
        if good[i]:
            for x in kind(L[k][2])[3][q]:
                j=at.get((k,x)) if x>=0 else None
                if j is not None and good[j]: par[root(j)]=root(i)
    for k,r in enumerate(R):
        for e in r['pairs']:
            if e[2]>=2: par[root(at[k,e[0]])]=root(at[k,e[1]])
        for e in r['over']:
            if e[2]<=4: par[root(at[k,e[0]])]=root(at[k,e[1]])
    D=collections.defaultdict(list)
    for q,f,g,k in out.tolist(): D[own[q][0],k,root(q)].append((q,f,g))
    for (k,comp_,_),l in D.items():
        P=[(X[f],Y[f],float(z[f])) for _,f,_ in l]
        for cl in cluster(P):
            A=np.array([P[a] for a in cl]); 
            # a long open side: pieces of 8 yards
            d=A[:,:2]-A[:,:2].mean(0); 
            if len(A)>1:
                u=np.linalg.svd(d,full_matrices=False)[2][0]; t=d@u; span=float(t.max()-t.min())
            else: t=np.zeros(1); span=0.0
            parts=max(1,int(math.ceil((span+.5)/8.0))); lo=t.min()
            for h in range(parts):
                w=(t>=lo+h*(span+1e-6)/parts-1e-9)&(t<=lo+(h+1)*(span+1e-6)/parts+1e-9)
                if not w.any(): continue
                idx=[cl[a] for a in np.nonzero(w)[0]]; B=A[w]; mid=B.mean(0); a=min(range(len(idx)),key=lambda a:(P[idx[a]][0]-mid[0])**2+(P[idx[a]][1]-mid[1])**2+(P[idx[a]][2]-mid[2])**2); q,f,g=l[idx[a]]
                o=lib.w_away(W.h,p(lab2),p(comp),g,3.5); R[k]['doors'].append((own[q][1],float(X[f]),float(Y[f]),float(z[f]),float(X[o]),float(Y[o]),float(z[o]),span/parts,int(tag[o]),len(idx)))
    if say: print('floors',n,'reached',int(ok.sum()),'outsides',nc,[(int(s),int(e)) for s,e in zip(size,edge) if s>=80 or e][:10])
    return R
if __name__=='__main__':
    part,of=int(sys.argv[1]),int(sys.argv[2]); os.makedirs(OUTD,exist_ok=True); J=jobs(); J=list(enumerate(J)); J.sort(key=lambda a:(a[1][1][2]-a[1][1][0])*(a[1][1][3]-a[1][1][1])); t0=time.time(); print(len(J),'jobs'); mine=J[part::of]; mine.sort(key=lambda a:a[0] if (a[1][1][2]-a[1][1][0])*(a[1][1][3]-a[1][1][1])<900*900 else 10**9)
    for n,(j,(c,box,L)) in enumerate(mine):
        f=OUTD+'/%d.pkl'%j
        if os.path.exists(f): continue
        try: r=job(c,box,L)
        except Exception as x: traceback.print_exc(); r=dict(err=repr(x)[:300],L=[v[:3] for v in L])
        pickle.dump(r,open(f,'wb'))
        if n%20==0: print(n,'of',len(mine),round(time.time()-t0),'s',flush=True)
        if len(world._ground)>60: world._ground.clear(); world._obj.clear()
        if len(world._m2)>3000: world._m2.clear()
        if len(world._wmo)>120: world._wmo.clear()
