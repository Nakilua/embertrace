"""doors3.py [c ...]: which floors of the walking map are a building's own (cover), and for every door the square of the open land before it.
-> r/cover35.pkl {c: sorted array of (gx*65536+gy)*8+level}, r/doors35.pkl {(c, uid): [(piece, x, y, z, direction out, yards wide, level or None, how far out, cells, size of the land there)]}"""
import sys,os,glob,pickle,math,collections,time
import here,casc; SC=casc.SC
import numpy as np, mesh, tidy as T, meshcheck as MC
from ground_land import Land
FARS=(3.5,3,4,2.5,5,2,6,1.5,7,8,9,10,11,12,13,14)
def cover():
    A={}
    for f in glob.glob(SC+'/r/skin35/*.npz'):
        d=np.load(f); c=int(d['c'])
        for k,a,b in zip(d['key'].tolist(),d['np'].tolist(),d['no'].tolist()):
            e=A.get((c,k))
            if e is None: A[c,k]=[a,a+b]
            else: e[0]+=a; e[1]=max(e[1],a+b)
    out=collections.defaultdict(list)
    for (c,k),(a,t) in A.items():
        o=max(0,t-a); s=a/max(1,a+o)
        if o<48 and s>=0.5 or s>=0.9: out[c].append(k)
    return {c:np.array(sorted(v),np.int64) for c,v in out.items()}
def parts(c,cov):
    """how big the piece of open land is that every floor belongs to, with the covered ones gone -> f(gx, gy, level) -> size"""
    from ground2 import level0
    from route import extras
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    G=level0(c); GX,GY=G['kind'].shape; N=GX*GY; cell,level,lk=extras(c); no={(int(a),int(b)):N+i for i,(a,b) in enumerate(zip(cell,level))}; gone=np.zeros(N+len(cell),bool)
    for k in cov.tolist():
        q,l=k//8,k%8; cc=(q//65536)*GY+q%65536; n=no.get((cc,l)) if l else cc
        if n is not None: gone[n]=True
    al=G['allow']; op=G['kind'].ravel()>0; a=[];b=[]
    DX,DY=(1,-1,0,0,1,1,-1,-1),(0,0,1,-1,1,-1,1,-1)
    for k in range(8):
        q=np.nonzero((al>>k&1).ravel())[0]; r=q+DX[k]*GY+DY[k]; m=~gone[q]&~gone[r]; a.append(q[m].astype(np.int32)); b.append(r[m].astype(np.int32))
    m=~gone[lk[:,0]]&~gone[lk[:,2]]; a.append(lk[m,0].astype(np.int32)); b.append(lk[m,2].astype(np.int32)); a=np.concatenate(a); b=np.concatenate(b); n=N+len(cell)
    _,lab=connected_components(coo_matrix((np.ones(len(a),np.int8),(a,b)),(n,n)).tocsr(),directed=False); size=np.bincount(lab)
    def f(gx,gy,l):
        cc=gx*GY+gy; q=no.get((cc,l)) if l else cc
        return 0 if q is None or gone[q] or (q<N and not op[q]) else int(size[lab[q]])
    return f
def outer(land,size,x,y,z,ox,oy,oz):
    """-> (score, far, direction, (gx, gy, level), size) of the best square before a door"""
    d0=math.atan2(oy-y,ox-x); best=None; w=256*land.up; zz=(oz-z)/3.5
    for a in (0,15,-15,30,-30,45,-45,65,-65):
        d=d0+math.radians(a)
        for far in FARS:
            s=far+abs(a)*0.06+(0 if far>=2.5 else 1.5)
            if best and s>=best[0]: continue
            px,py=x+far*math.cos(d),y+far*math.sin(d); gx,gy=land.square(px,py); want=z+max(-6,min(6,zz*far))
            for l in land.levels(gx,gy):
                h=land.height(gx,gy,l)
                if h is None: continue
                dz=abs((h-want+w/2)%w-w/2)
                if dz>4.5: continue
                n=size(gx,gy,l)
                if not n: continue
                t=s+dz*0.25+(9 if n<150 else 0)+(6 if n<20 else 0)
                if best is None or t<best[0]: best=(t,far,d,(gx,gy,l),n)
    return best
if __name__=='__main__':
    t0=time.time(); cov=cover(); pickle.dump(cov,open(SC+'/r/cover35.pkl','wb')); print({c:len(v) for c,v in cov.items()},round(time.time()-t0),'s',flush=True)
    M=mesh.kinds(); R=[r for r in T.places() if r['polys'] and M.get(r['id'],{}).get('P')]; out={}
    for c in (0,1,2991):
        land=Land.get(c); size=parts(c,cov[c]); n=collections.Counter(); print(c,'parts',round(time.time()-t0),flush=True)
        for r in R:
            if r['c']!=c: continue
            m=M[r['id']]; B=None; l=[]
            for q,x,y,z,ox,oy,oz,wide,tag,cells in r['doors']:
                p=m['old'].get(q)
                if p is None:
                    B=B or MC.Placed(c,r['uid']); p=B.find(x,y,z,2.0,2.0)
                    if p<0: n['door without a piece']+=1; continue
                b=outer(land,size,x,y,z,ox,oy,oz); n['doors']+=1; n['with a square']+=b is not None
                if b: n['far %d'%b[1]]+=1; n['small land']+=b[4]<150
                l.append((p,x,y,z,b[2] if b else math.atan2(oy-y,ox-x),wide,b[3] if b else None,b[1] if b else 3.5,cells,b[4] if b else 0))
            out[c,r['uid']]=l; n['buildings']+=1; n['buildings with a good door']+=any(e[9]>=150 for e in l); n['buildings with doors, none good']+=bool(l) and not any(e[9]>=150 for e in l)
        print(c,dict(n),round(time.time()-t0),flush=True)
    pickle.dump(out,open(SC+'/r/doors35.pkl','wb'))
