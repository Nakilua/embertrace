"""scan.py [seconds] [part of]: the real floors at every asked place, and under every known position, one map tile (533 yards) at a time
-> cache/<c>_<row>_<col>.pkl: dict(asks={key: (spot, [floors people reach], [floors no walk gets to, within 2 yards])}, known={(x,y,z): dict(...)})
   a floor: [yards off, z, uid, what, piece, x, y, lowest, highest, cut];  cut: None, or (cells, other) when nobody can walk off that patch of floor: how
   many half-yard cells it has, and the nearest floor beside it people can walk on (within 8 yards and 3 of height)
Slow the first time (about 700 tiles), then only what is new. Reads the real world (../world.py)."""
import sys,os,json,pickle,math,time,collections,hashlib
from look import SC,HERE,R,extra
import numpy as np, world, mesh, tidy as T, meshcheck as MC
from ground_land import Land
MID,TT,CS=world.MID,world.T,world.CS; MARG=60.0; CA=HERE+'/cache'; VER=6
tile=lambda x,y:(int((MID-x)//TT),int((MID-y)//TT))
KM=mesh.kinds(); PL={(r['c'],r['uid']):r for r in T.places() if r['polys'] and KM.get(r['id'],{}).get('P')}
_B={}
def placed(c,uid):
    """a building where it stands, and which of its pieces people reach in this very place"""
    if (c,uid) not in _B:
        B=MC.Placed(c,uid); r=PL[c,uid]; old=KM[r['id']]['old']; ok=np.zeros(len(B.poly),bool)
        for q in r['polys']:
            if q in old: ok[old[q]]=True
        B.ok=ok; B.box=(B.V.min(0),B.V.max(0)); _B[c,uid]=B
    return _B[c,uid]
def piece(B,x,y,z,far,up):
    """(piece, height, yards off) of the reached piece at that spot and height, or None"""
    c=np.nonzero(B.ok&(B.lo[:,0]<=x+far)&(B.hi[:,0]>=x-far)&(B.lo[:,1]<=y+far)&(B.hi[:,1]>=y-far)&(B.lo[:,2]<=z+up+1)&(B.hi[:,2]>=z-up-1))[0]; b=None
    for q in c.tolist():
        d=B.off(q,x,y)
        if d>far: continue
        zz=B.z(q,x,y); h=abs(zz-z)
        if h>up: continue
        if b is None or d*2+h<b[0]: b=(d*2+h,q,zz,d)
    return b and b[1:]
def taguids(c,x0,y0,x1,y1):
    """the building each tag of world.region() belongs to: the same walk through the same tiles"""
    x0=math.floor(x0/CS)*CS; y0=math.floor(y0/CS)*CS; rows=range(int((MID-x1)//TT),int((MID-x0)//TT)+1); cols=range(int((MID-y1)//TT),int((MID-y0)//TT)+1); out=[None,None]; seen=set()
    for r in range(max(0,rows[0]-1),min(64,rows[-1]+2)):
        for q in range(max(0,cols[0]-1),min(64,cols[-1]+2)):
            for uid,i,pos,ro,box,ds,ns,sc,fg in world.objects(c,r,q)[0]:
                if uid in seen: continue
                seen.add(uid)
                if MID-box[5]>x1 or MID-box[2]<x0 or MID-box[3]>y1 or MID-box[0]<y0: continue
                out+=[(uid,i)]*len(world.wmo(i)['groups'])
    return out
class Tile:
    def __init__(s,c,row,col,seeds):
        x1,y1=MID-row*TT,MID-col*TT; b=(x1-TT-MARG,y1-TT-MARG,x1+MARG,y1+MARG); s.c=c; W=s.W=world.region(c,*b); s.uid=taguids(c,*b); land=s.land=Land.get(c)
        assert len(s.uid)==len(W.tags) and all(u is None or u[1]==t[2] for u,t in zip(s.uid,W.tags)),'tags'
        s.off,s.z,s.ce,s.tag=W.every(); n=len(s.z); ny=W.ny; cell=np.repeat(np.arange(W.nx*ny),np.diff(s.off)); ci,cj=cell//ny,cell%ny; X=W.x0+(ci+.5)*CS; Y=W.y0+(cj+.5)*CS
        # where walking starts: open ground the walking map knows, the rim, and where people of the game stand
        w=256*land.up; S=[]; open_=(s.tag==0)&(s.ce>1e8); gx=((X-land.x0)//land.cs).astype(int); gy=((Y-land.y0)//land.cs).astype(int)
        mid=open_&(np.abs((X-land.x0)-(gx+.5)*land.cs)<=0.26)&(np.abs((Y-land.y0)-(gy+.5)*land.cs)<=0.26)
        for i in np.nonzero(mid)[0].tolist():
            for l in land.levels(int(gx[i]),int(gy[i])):
                h=land.height(int(gx[i]),int(gy[i]),l)
                if h is not None and abs((h-float(s.z[i])+w/2)%w-w/2)<=3: S.append(i); break
        open_n=len(S)
        P=seeds[(seeds[:,0]>b[0]+1)&(seeds[:,0]<b[2]-1)&(seeds[:,1]>b[1]+1)&(seeds[:,1]<b[3]-1)] if len(seeds) else seeds
        f=W.many(P,2.0) if len(P) else np.zeros(0,np.int32); f=f[f>=0]; f=f[(s.ce[f]>1e8)|(s.tag[f]>1)] if len(f) else f; S=np.concatenate([np.array(S,np.int32),f.astype(np.int32)])          # (not under a roof on the bare land: an old position may lie under a new town)
        s.ok=W.reach(S) if len(S) else np.zeros(n,np.uint8); s.near=[]
        # what hangs together with the open ground (1), what is a small patch nobody can walk off (-1), not looked at yet (0)
        s.free=(W.reach(np.array(S[:open_n],np.int32)) if open_n else np.zeros(n,np.uint8)).astype(np.int8); s.size=np.zeros(n,np.int32); s.rim=(ci<4)|(cj<4)|(ci>=W.nx-4)|(cj>=ny-4)
        for (cc,uid),r in PL.items():
            if cc!=c: continue
            v=MC.W_[c,uid]; bx=v[5]; 
            if MID-bx[5]>b[2] or MID-bx[2]<b[0] or MID-bx[3]>b[3] or MID-bx[0]<b[1]: continue
            s.near.append(uid)
        s.Bs=[placed(c,u) for u in s.near]; s.lo=np.array([B.box[0] for B in s.Bs]).reshape(-1,3); s.hi=np.array([B.box[1] for B in s.Bs]).reshape(-1,3); s.seeds=len(S)
    def cells(s,x,y):
        W=s.W; i,j=int((x-W.x0)//CS),int((y-W.y0)//CS)
        if not(0<=i<W.nx and 0<=j<W.ny): return range(0)
        c=i*W.ny+j; return range(int(s.off[c]),int(s.off[c+1]))
    def anypiece(s,x,y,z,far,up):
        b=None
        if not len(s.Bs): return None
        for k in np.nonzero((s.lo[:,0]<=x+far)&(s.hi[:,0]>=x-far)&(s.lo[:,1]<=y+far)&(s.hi[:,1]>=y-far)&(s.lo[:,2]<=z+up)&(s.hi[:,2]>=z-up))[0].tolist():
            p=piece(s.Bs[k],x,y,z,far,up)
            if p and (b is None or p[2]*2+abs(p[1]-z)<b[0]): b=(p[2]*2+abs(p[1]-z),s.near[k],p[0])
        return b and b[1:]
    def what(s,i,x,y):
        """a floor of the world in words: (z, uid, what, piece, reached)"""
        z,tag,ok=float(s.z[i]),int(s.tag[i]),bool(s.ok[i])
        if tag>1:
            uid=s.uid[tag][0]; p=None
            if (s.c,uid) in PL: p=piece(placed(s.c,uid),x,y,z,1.0,1.3)
            kind='roofed' if s.W.indoors(tag) else 'open'
            return z,uid,kind,(p[0] if p else -1),bool(p) or ok
        if tag==1:                       # a thing you can stand on: part of a building's small map, or lying about outside
            p=s.anypiece(x,y,z,0.1,0.9)
            if p: return z,p[0],('roofed' if s.ce[i]<1e8 else 'open'),p[1],True
            return z,None,'thing',-1,ok
        if tag==-1:
            p=s.anypiece(x,y,z-1.2,0.5,2.0)
            if p: return z,p[0],'water',p[1],True
            return z,None,'water',-1,ok
        return z,None,'land',-1,ok
    def isfree(s,i):
        if not s.free[i]:
            m=s.W.reach(np.array([i],np.int32)).astype(bool); n=int(m.sum()); big=n>=2000 or bool((m&s.rim).any()); k=m&(s.free==0); s.free[k]=1 if big else -1; s.size[k]=n
            if not s.free[i]: s.free[i]=1 if big else -1; s.size[i]=n
        return s.free[i]>0
    def cut(s,i,x,y,w):
        if w[2]=='water' or s.isfree(i): return None
        m=s.beside(x,y,w[0],free=True); return int(s.size[i]),(dict(spot=m[0],z=round(m[1][0],2),uid=m[1][1],what=m[1][2],piece=m[1][3]) if m else None)
    def stand(s,x,y,z):
        """where somebody at that spot and height really stands"""
        b=None
        for r,m in ((0,1),(0.8,8),(1.6,8)):
            for k in range(m):
                xx,yy=x+r*math.cos(k*math.pi/4),y+r*math.sin(k*math.pi/4)
                for i in s.cells(xx,yy):
                    d=abs(float(s.z[i])-z)
                    if d<=2.5 and (b is None or d<b[0]): b=(d,i,xx,yy)
            if b: break
        if not b:                        # a poster on a wall, a bird, a thing on a shelf: the first floor below
            for r,m in ((0,1),(0.8,8),(1.6,8)):
                for k in range(m):
                    xx,yy=x+r*math.cos(k*math.pi/4),y+r*math.sin(k*math.pi/4)
                    for i in s.cells(xx,yy):
                        d=z-float(s.z[i])
                        if -1<d<=7 and (b is None or d<b[0]): b=(d,i,xx,yy)
                if b: break
        if not b: return None
        d,i,xx,yy=b; w=s.what(i,xx,yy)
        if w[2]=='thing':                # on a chair or a cart: the floor under it, when there is one close below
            for j in s.cells(xx,yy):
                if 0<w[0]-float(s.z[j])<=2.2 and int(s.tag[j])!=1:
                    u=s.what(j,xx,yy)
                    if u[2]!='water' and (u[4] or not w[4]): w=u
        over=sorted({s.uid[int(s.tag[j])][0] for j in s.cells(xx,yy) if int(s.tag[j])>1 and float(s.z[j])>w[0]+8})
        o=dict(own=(round(w[0],2),w[1],w[2],w[3],(round(xx,2),round(yy,2),round(w[0],2))),over=over,cut=s.cut(i,xx,yy,w) if w[4] else None,z=round(w[0],2),uid=w[1],what=w[2],piece=w[3],reached=w[4],spot=(round(xx,2),round(yy,2),round(w[0],2)),err=round(d,2),closed=False)
        if not w[4]:
            m=s.beside(xx,yy,w[0],free=True) or s.beside(xx,yy,w[0])
            o['closed']=True
            if m: o.update(spot=m[0],uid=m[1][1],what=m[1][2],piece=m[1][3],reached=True,z=round(m[1][0],2))
        return o
    def beside(s,x,y,z,far=8.0,high=3.0,want=None,free=False):
        """the nearest spot people can walk to within 8 yards and 3 of height"""
        for r,high in [(r,h) for h in ((1.6,high) if high>1.6 else (high,)) for r in np.arange(0.5,far+.01,0.5)]:          # (first with no more than a step up or down)
            b=None
            for k in range(16):
                xx,yy=x+r*math.cos(k*math.pi/8),y+r*math.sin(k*math.pi/8)
                for i in s.cells(xx,yy):
                    h=abs(float(s.z[i])-z)
                    if h>high or b and h>=b[0]: continue
                    w=s.what(i,xx,yy)
                    if w[4] and w[2] not in('water',) and (want is None or w[1]==want) and (not free or s.isfree(i)): b=(h,(round(xx,2),round(yy,2),round(w[0],2)),w)
            if b: return b[1:]
        return None
    def around(s,x,y,far):
        """every floor people can reach at the spot and round it: [(yards off, z, uid, what, piece)], each floor once at its nearest"""
        L=[]; X=[]; R=[(0,1),(0.7,6),(1.4,8),(2.0,12)]; r=3.0
        while r<=far+.01: R.append((r,16)); r+=1.0
        while r<=15: R.append((-r,24)); r+=1.0              # (only when there is nothing nearer)
        for r,m in R:
            if r<0:
                if L: break
                r=-r
            for k in range(m):
                a=2*math.pi*k/m; xx,yy=x+r*math.cos(a),y+r*math.sin(a)
                for i in s.cells(xx,yy):
                    w=s.what(i,xx,yy)
                    if w[4]: L.append((r,round(w[0],2),w[1],w[2],w[3],round(xx,2),round(yy,2),i))
                    elif (r<=2 or not L) and w[2] not in('thing','water') and s.ce[i]-s.z[i]>1.8: X.append((r,round(w[0],2),w[1],w[2],w[3],round(xx,2),round(yy,2),i))
        # one row for each floor: same building, no more than a step from the last
        def rows(L):
          o=[]
          for e in L:
            for q in o:
                if q[2]==e[2] and (q[3]=='water')==(e[3]=='water') and q[7]-1.3<=e[1]<=q[8]+1.3: q[7]=min(q[7],e[1]); q[8]=max(q[8],e[1]); break
            else: o.append(list(e[:7])+[e[1],e[1],e[7]])
          return o
        A=rows(L)
        for q in A: q[9]=s.cut(q[9],q[5],q[6],(q[1],q[2],q[3]))
        X=rows(X)
        for q in X: q[9]=None
        return A,X
def usable(a):
    """player heights in Stormwind are those of the bare ground under the city, and some in Undercity have lost their minus sign: not used"""
    c,x,y,z=a[:4]; inm=lambda b:c==b[2] and b[3]<=x<=b[5] and b[4]<=y<=b[6]
    return not inm(CITY[0]) and not(inm(CITY[1]) and z>0)
CITY=[json.load(open(R+'/route/map_sizes.json'))['maps'][m] for m in('1453','1458')]
def plan():
    K=pickle.load(open(HERE+'/known.pkl','rb')); J=collections.defaultdict(lambda:[{},set()])
    for k,e in K.items():
        J[(e['c'],)+tile(e['x'],e['y'])][0][k]=(e['x'],e['y'],10.0 if any(i.get('dock') for i in e['items']) else round(max(2.0,min(7.0,e['near']+(0 if e.get('mark') else 2.0))),1))
        for i in e['items']:
            for a in i['known']+i['played']: J[(e['c'],)+tile(a[0],a[1])][1].add((a[0],a[1],a[2]))
    return J
def seeds():
    D=pickle.load(open(SC+'/r/db.pkl','rb')); o=collections.defaultdict(list)
    for t in ('cre','gob','path'):
        for l in D[t].values():
            for a in l: o[a[0]].append(a[1:4])
    for l in extra('hz.json',{}).values():        # (and where players stood)
        for a in l:
            if usable(a): o[a[0]].append(a[1:4])
    return {c:np.array(o.get(c,[]),float).reshape(-1,3) for c in (0,1,2991)}
def one(key,todo,S):
    f=CA+'/%d_%d_%d.pkl'%key; old=pickle.load(open(f,'rb')) if os.path.exists(f) else None
    if not old or old['ver']!=VER: old=dict(ver=VER,asks={},known={})
    A={k:v for k,v in todo[0].items() if k not in old['asks'] or old['asks'][k][0]!=v}; N=[p for p in todo[1] if p not in old['known']]
    if not A and not N: return False
    t=Tile(*key,S[key[0]])
    for k,v in A.items(): old['asks'][k]=(v,)+tuple(t.around(*v))
    for p in N: old['known'][p]=t.stand(*p)
    pickle.dump(old,open(f+'.part','wb')); os.replace(f+'.part',f); return True
def run(secs=50,part=0,of=1,say=True):
    os.makedirs(CA,exist_ok=True); t0=time.time(); J=plan(); S=seeds(); n=0; left=0
    for k in sorted(J)[part::of]:
        if time.time()-t0>secs:
            left+=1; continue
        n+=one(k,J[k],S)
        if len(world._ground)>30: world._ground.clear(); world._obj.clear()
        if len(world._wmo)>150: world._wmo.clear()
        if len(world._m2)>3000: world._m2.clear()
    if say: print('tiles',len(J),'done now',n,'not looked at',left,round(time.time()-t0),'s',flush=True)
    return left
if __name__=='__main__': run(float(sys.argv[1]) if len(sys.argv)>1 else 50,*(int(a) for a in sys.argv[2:4]))
