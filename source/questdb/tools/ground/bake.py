"""From the full walking map to squares: one ground a square and the floors over or under it, what you can step onto from
where, and the squares put back that a walk between two places needs."""
import ctypes as C, json
import numpy as np
from scipy import ndimage
from scipy.sparse import csr_matrix
from scipy.sparse.csgraph import connected_components, dijkstra
from . import places
from .base import BIG, DX, DY, OPP, lib, p, work
from .read import load


def choose(a,c,verbose=True):
    """the pieces of land that matter: the mainland, and every piece that alone holds guide places or a lift's landing"""
    C_,ny,GX,GY=[int(v) for v in a['meta'][:4]]; x0,y0,cs=a['meta'][4:7]; lab,val=a['lab'],a['val']; cnt=np.bincount(lab); main=cnt.argmax()
    cell=a['gx'].astype(np.int64)*GY+a['gy']; keep=lab==main; pick={}
    order=np.argsort(cell,kind='stable'); sc=cell[order]
    def nodes(x,y,r=0):
        i,j=int((x-x0)//cs),int((y-y0)//cs); out=[]
        for di in range(-r,r+1):
            for dj in range(-r,r+1):
                q=(i+di)*GY+j+dj; l=np.searchsorted(sc,q); h=np.searchsorted(sc,q,side='right'); out+=[int(n) for n in order[l:h] if val[n]>0]
        return out
    mainnear=0
    for x,y,k in places.wanted()['places'].get(str(c),[]):
        ns=nodes(x,y,1)
        if any(lab[n]==main for n in ns): mainnear+=1; continue
        for l in {int(lab[n]) for n in ns if cnt[lab[n]]>=150}: pick.setdefault(l,[]).append(k)
    for d in places.wanted()['docks']:
        if d[1]!=c: continue
        ns=[n for n in nodes(d[2],d[3],2) if abs(a['z'][n]-d[4])<8]
        for l in {int(lab[n]) for n in ns if cnt[lab[n]]>=40 and lab[n]!=main}: pick.setdefault(l,[]).append('lift '+d[5]+' '+d[6])
    for l,ks in pick.items():
        if verbose: print('  piece',l,int(cnt[l]),ks[:6],len(ks))
        keep|=lab==l
    print(' main holds',mainnear,'places')
    return keep&(val>0)
def run(c,openx,same=24.0,to=20.0,td=24.0,force=(),a=None,keep=None):
    if a is None: a=load(c); keep=choose(a,c,False).astype(np.uint8)
    zf=np.ascontiguousarray(a['z'].astype(np.float32)); force=np.array(sorted(set(force)),np.int32); GX,GY=int(a['meta'][2]),int(a['meta'][3]); N=GX*GY
    rep=np.empty(N,np.int32); ex=np.empty(900000,np.int32); nex=C.c_int(); m00=np.zeros(N,np.uint8); cap=9000000; la=np.empty(cap,np.int32); lb=np.empty(cap,np.int32); lk=np.empty(cap,np.uint8)
    fn=lib('bake').bake2; fn.restype=C.c_long; L=fn(len(a['gx']),GX,GY,p(a['gx']),p(a['gy']),p(a['val']),p(a['cover']),p(keep),p(zf),C.c_long(len(a['s'])),p(a['s']),p(a['d']),p(a['w']),C.c_double(to),C.c_double(td),C.c_double(same),openx,len(force),p(force),p(rep),p(ex),900000,C.byref(nex),p(m00),p(la),p(lk),p(lb),C.c_long(cap))
    ex=ex[:nex.value].copy(); return a,rep,ex,m00,la[:L].copy(),lk[:L].copy(),lb[:L].copy()
def shift(a,dx,dy,fill=0):
    """value of the neighbour at (+dx,+dy)"""
    o=np.full_like(a,fill); X,Y=a.shape
    xs=slice(max(0,-dx),min(X,X-dx)); ys=slice(max(0,-dy),min(Y,Y-dy)); xt=slice(max(0,dx),min(X,X+dx)); yt=slice(max(0,dy),min(Y,Y+dy))
    o[xs,ys]=a[xt,yt]; return o
def prep(c, crop=12, fillmax=3, minpiece=40, say=True, b=None):
    g=np.load(work('g%d.npz'%c)); b=np.load(work('e%d.npz'%c)) if b is None else b; C,ny,GX,GY=[int(v) for v in g['meta'][:4]]; val=g['val']; N=GX*GY
    rep=b['rep']; ex=b['ex']; has=(rep>=0).reshape(GX,GY); wet=np.zeros((GX,GY),bool); r=rep.reshape(GX,GY); wet[has]=val[r[has]]==2
    road=np.zeros((GX,GY),bool); road[has]=g['road'][r[has]]>0.3; road&=~wet; m=b['m00'].reshape(GX,GY).copy()
    excell=g['gx'][ex].astype(np.int64)*GY+g['gy'][ex]; E=len(ex); la,lk,lb=b['la'].astype(np.int64),b['lk'].astype(int),b['lb'].astype(np.int64)
    hasx=np.zeros(N,bool); hasx[excell]=True; hasx=hasx.reshape(GX,GY); dry=has&~wet
    d=ndimage.distance_transform_edt(~(dry|hasx)); drop=wet&(d>crop); has&=~drop; wet&=~drop
    def clean():
        m[~has]=0
        for k in range(8): m[~shift(has,DX[k],DY[k])]&=np.uint8(255^(1<<k))
    clean()
    # small things you just run round
    st=np.ones((3,3),int); lab,n=ndimage.label(~has,structure=st); size=np.bincount(lab.ravel()); small=np.nonzero(size<=fillmax)[0]; small=small[small>0]; objs=ndimage.find_objects(lab); filled=0
    for l in small:
        sl=objs[l-1]; x0,x1,y0,y1=sl[0].start-1,sl[0].stop+1,sl[1].start-1,sl[1].stop+1
        if x0<0 or y0<0 or x1>GX or y1>GY: continue
        L=lab[x0:x1,y0:y1]==l; ring=ndimage.binary_dilation(L,st)&~L
        if not dry[x0:x1,y0:y1][ring].all() or hasx[x0:x1,y0:y1].any(): continue
        S={(x0+i,y0+j) for i,j in zip(*np.nonzero(ring))}; a=next(iter(S)); seen={a}; q=[a]
        while q:
            x,y=q.pop(); mk=m[x,y]
            for k in range(8):
                v=(x+DX[k],y+DY[k])
                if v in S and v not in seen and mk>>k&1 and m[v]>>OPP[k]&1: seen.add(v); q.append(v)
        if len(seen)<len(S): continue
        for i,j in zip(*np.nonzero(L)):
            x,y=x0+i,y0+j; has[x,y]=True; m[x,y]=255; filled+=1
            for k in range(8): m[x+DX[k],y+DY[k]]|=1<<OPP[k]
    keepE=np.ones(E,bool)
    def ok(): 
        nd=np.concatenate([has.ravel(),keepE]); return nd[la]&nd[lb]
    for _ in range(1):
        o=ok(); la,lk,lb=la[o],lk[o],lb[o]
        S=[la];D=[lb]
        for k in range(8):
            x,y=np.nonzero(m>>k&1); S.append(x*GY+y); D.append((x+DX[k])*GY+y+DY[k])
        S=np.concatenate(S);D=np.concatenate(D); nc,L=connected_components(csr_matrix((np.ones(len(S),np.int8),(S,D)),shape=(N+E,)*2),directed=True,connection='strong')
        cnt=np.bincount(L); good=cnt[L]>=minpiece; has&=good[:N].reshape(GX,GY); keepE&=good[N:]; wet&=has; road&=has; clean(); o=ok(); la,lk,lb=la[o],lk[o],lb[o]
    # tight ground: beside a wall, a drop or the edge of what can be walked (you keep off it when there is room)
    tight=np.zeros((GX,GY),bool)
    for k in range(8):
        nb=shift(has,DX[k],DY[k]); tight|=~nb; tight|=nb&((shift(m,DX[k],DY[k])>>OPP[k]&1)==0)      # (as the addon works it out: into the cell only)
    tight&=has&~wet&~road
    # renumber extras
    ren=np.cumsum(keepE)-1; f=lambda a:np.where(a<N,a,N+ren[np.maximum(a-N,0)]); la,lb=f(la),f(lb); excell=excell[keepE]; exn=ex[keepE]; L=np.concatenate([L[:N],L[N:][keepE]]); L[:N][~has.ravel()]=-1
    big=np.argsort(cnt)[::-1][:16]
    if say: print(c,'cells',int(has.sum()),'wet',int(wet.sum()),'filled',filled,'extras',len(excell),'extra links',len(la),'pieces',[int(cnt[i]) for i in big if cnt[i]>=minpiece])
    return dict(c=c,C=C,GX=GX,GY=GY,N=N,has=has,wet=wet,road=road,tight=tight,m=m,excell=excell,exn=exn,la=la,lk=lk,lb=lb,lab=L,big=big,cnt=cnt,meta=g['meta'],rep=rep)
class Full:
    """plain-step graph of everything, both ways, for paths"""
    def __init__(s,a):
        w=a['w']; cost=(w&65535).astype(np.float32); ok=((w&65535)==0)|((w&131072)>0); s.n=len(a['val']); cs=a['meta'][6]; sw=3.0
        S,D=a['s'][ok],a['d'][ok]; c=cost[ok]; l=np.hypot(a['gx'][S]-a['gx'][D],a['gy'][S]-a['gy'][D])*cs; c=np.where(c>0,c,l); c=np.where(a['val'][D]==2,c*sw,c)
        s.A=csr_matrix((c.astype(np.float32),(S,D)),shape=(s.n,s.n)); s.B=s.A.T.tocsr()
    def way(s,src,targets,rev=False,lim=1500):
        """the cheapest walk from any of src to any of targets (or back): list of nodes, or None"""
        d,pr,so=dijkstra(s.B if rev else s.A,indices=src,return_predecessors=True,min_only=True,limit=lim)
        t=targets[np.argmin(d[targets])]
        if not np.isfinite(d[t]): return None
        out=[int(t)]
        while pr[out[-1]]>=0: out.append(int(pr[out[-1]]))
        return out
def nodes_of(d,ids):
    N=d['N']; o=np.empty(len(ids),np.int64); lo=ids<N; o[lo]=d['rep'][ids[lo]]; o[~lo]=d['exn'][ids[~lo]-N]; return o
def citylots(a,c,keep,have):
    """the floors of the capitals that had been dropped, but for another part of one that is there (within 4 yards of its height)"""
    x0,y0,cs=a['meta'][4:7]; GY=int(a['meta'][3]); i=np.nonzero((keep>0)&(a['val']==1)&places.incity(c,x0+(a['gx']+.5)*cs,y0+(a['gy']+.5)*cs))[0]
    cell=a['gx'][i].astype(np.int64)*GY+a['gy'][i]; got={}; out=set()
    for n,q in zip(i.tolist(),cell.tolist()):
        if n in have: got.setdefault(q,[]).append(float(a['z'][n]))
    for n,q in zip(i.tolist(),cell.tolist()):
        z=float(a['z'][n])
        if n not in have and all(abs(z-v)>4 for v in got.get(q,())): out.add(n); got.setdefault(q,[]).append(z)
    return out
def mend(c,turns=8,say=True,start=()):
    a=load(c); keep=choose(a,c,False).astype(np.uint8); lab=a['lab']; full=Full(a); force=set(start); SN=places.Nodes(a); big0=np.bincount(lab)[lab]>=BIG; stand={n for n in (SN.of(*q) for q in places.things(c)) if n is not None and big0[n]}
    for turn in range(turns):
        a_,rep,ex,m00,la,lk,lb=run(c,0,force=force,a=a,keep=keep)
        if not turn:                       # floors somebody stands on that had been dropped
            have=set(rep.tolist())|set(ex.tolist()); new={int(n) for n in stand if n not in have and not any(m in have and abs(float(a['z'][m])-float(a['z'][n]))<5 for m in SN.at(SN.cell[n]))}; city=citylots(a,c,keep,have|new); force|=new|city; print('  floors put back',len(new),'in the capitals',len(city)); a_,rep,ex,m00,la,lk,lb=run(c,0,force=force,a=a,keep=keep)
        b=dict(rep=rep,ex=ex,m00=m00,la=la,lk=lk,lb=lb)
        d=prep(c,24,minpiece=1,say=False,b=b); L=d['lab']; cnt=d['cnt']; big=d['big'][0]; new=set()
        ids=np.nonzero(L>=0)[0]; nd=nodes_of(d,ids); ok=nd>=0; ids,nd=ids[ok],nd[ok]
        comp=L[ids]; order=np.argsort(comp,kind='stable'); comp=comp[order]; ns=nd[order]; st=np.r_[0,np.nonzero(np.diff(comp))[0]+1,len(comp)]
        # per land of the full map: its largest piece here, and the pieces that ought to be part of it
        pieces=[(comp[st[i]],ns[st[i]:st[i+1]]) for i in range(len(st)-1) if st[i+1]-st[i]>=6 or force and not force.isdisjoint(ns[st[i]:st[i+1]].tolist())]
        byland={}
        for q,x in pieces: byland.setdefault(int(lab[x[0]]),[]).append((q,x))
        cut=0
        for l,ps in byland.items():
            ps.sort(key=lambda p:-len(p[1]))
            if len(ps)<2 or len(ps[0][1])<150: continue
            main=ps[0][1]; cut+=len(ps)-1
            for q,x in ps[1:]:
                for rev in (False,True):
                    w=full.way(x[:400],main,rev)
                    if w: new|=set(w)
        have=set(rep.tolist())|set(ex.tolist()); new={int(n) for n in new if int(n) not in have and a['val'][n]>0}
        if say: print(c,'turn',turn,'extras',len(ex),'pieces apart',cut,'squares to add',len(new),flush=True)
        if not new: break
        force|=new
    for turn in range(turns):              # and where what is left goes a long way round what you can walk straight over
        new=detours(a,keep,full,prep(c,24,minpiece=1,say=False,b=b))-force
        if say: print(c,'detours, turn',turn,'squares to add',len(new),flush=True)
        if not new: break
        force|=new; a_,rep,ex,m00,la,lk,lb=run(c,0,force=force,a=a,keep=keep); b=dict(rep=rep,ex=ex,m00=m00,la=la,lk=lk,lb=lb)
    return a,b,force,full,keep
def detours(a,keep,full,d,far=60,more=40,grid=4):
    from .web import Web, lib as wl
    w=Web(d); N=d['N']; id_=np.full(full.n,-1,np.int32); at=np.nonzero(d['has'].ravel()&(d['rep']>=0))[0]; id_[d['rep'][at]]=at; id_[d['exn']]=N+np.arange(len(d['exn']))
    crop=(~d['has'].ravel())&(d['rep']>=0); may=(keep>0)&(a['val']>0); may[d['rep'][crop]]=False
    o=np.nonzero(id_>=0)[0].astype(np.int32); np.random.default_rng(3).shuffle(o); out=np.empty(200000,np.int32); f=lambda x,t:np.ascontiguousarray(x.astype(t))
    fs,fd=f(full.A.indptr,np.int32),f(full.A.indices,np.int32); m8=f(may,np.uint8); gx,gy=f(a['gx'],np.int32),f(a['gy'],np.int32)
    n=wl.w_detours(w.w,p(o),len(o),p(fs),p(fd),p(id_),p(m8),p(gx),p(gy),far,more,grid,p(out),len(out)); return {int(x) for x in out[:n]}


def bake(c):
	_, b, force, _, _ = mend(c)
	np.savez(work('e%d.npz' % c), **b)
	json.dump(sorted(force), open(work('force%d.json' % c), 'w'))
