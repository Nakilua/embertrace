"""pack.py [OUT_ADDON_DIR] : the insides of every building and cave, written down for the addon.
NakisEmber_InsideEast/Inside_0.lua, Inside_2991.lua, NakisEmber_InsideWest/Inside_1.lua. How it is laid out: see Inside.lua."""
import sys,os,pickle,collections,math,struct,zlib,base64
import here
import numpy as np, world, mesh, tidy as T, meshcheck as MC
from ground_land import Land
SC=T.SC; X0=-world.MID; Z0=1000.0; TS=world.T/2; FAR=(3.5,3,4,2.5,5,2,6,1.5,7,8,9,10,11,12,13,14); NEAR=32.0; MANY=48; FOLDER={0:'NakisEmber_InsideEast',2991:'NakisEmber_InsideEast',1:'NakisEmber_InsideWest'}; NAME={0:'the Eastern Kingdoms',1:'Kalimdor',2991:'Zephras Isle'}
HOPS=[(0,(-9023.26,892.398,33.51),(-9014.94,873.326,148.616)),(0,(-9020.09,880.502,151.576),(-9017.46,885.901,29.621))]      # (Stormwind: the Wizard's Sanctum, triggers 702 and 704)
hi=lambda l:bytes((a>>8)&255 for a in l); lo=lambda l:bytes(a&255 for a in l); two=lambda l:hi(l)+lo(l)
def shape(m,road=()):
    """one kind: header, a byte a piece (sides * 8 + what it is), corner and neighbour of every side against the piece's own, the corners, the joins -> bytes, box, {piece: how far its corners were turned}"""
    P,N,V=m['P'],m['N'],m['V']; L=[math.floor(min(v[k] for v in V)*4)-1 for k in range(3)]; H=[math.ceil(max(v[k] for v in V)*4)+1 for k in range(3)]; vi={};Q=[];base=[];cd=[];nd=[];kd=[];turn=[]
    for q,(C,S) in enumerate(zip(P,N)):
        turn.append(0); base.append(len(Q)); kd.append(len(C)*8+m['A'][q]+(3 if q in road and m['A'][q] in (2,3) else 0))          # (the first corner stays the first: heights are read from there)
        for c in C:
            if c not in vi: vi[c]=len(Q); Q.append([round(V[c][k]*4)-L[k] for k in range(3)])
            cd.append((vi[c]-base[-1])&65535)
        for x in S: nd.append((x-q if x>=0 else 0)&65535)
    J=b''.join(struct.pack('>5H',a,b,*[max(0,min(65535,round(v*4)-L[k])) for k,v in enumerate((x,y,z))]) for a,b,x,y,z in sorted(m['L']))
    G=blocks(m,L,H) if len(P)>MANY else b''
    s=struct.pack('>4H',len(P),len(cd),len(Q),len(m['L']))+bytes(kd)+two(cd)+two(nd)+two(base)+b''.join(two([v[k] for v in Q]) for k in range(3))+J+G
    return s,L+H,turn
def blocks(m,L,H):
    """the ground under every 16 pieces: a unit (quarter yards), then low x, low y, high x, high y of each block in it"""
    u=max(1,math.ceil(max(H[0]-L[0],H[1]-L[1])/255)); o=bytes([u])
    for i in range(0,len(m['P']),mesh.LEAF):
        X=[[round(m['V'][c][k]*4)-L[k] for q in m['P'][i:i+mesh.LEAF] for c in q] for k in range(2)]; o+=bytes([min(X[0])//u,min(X[1])//u,-(-max(X[0])//u),-(-max(X[1])//u)])
    return o
def lua(s,z=True):
    b=base64.b64encode(zlib.compress(s,9) if z else s).decode(); return '"%s"'%b
def lonely(land,q): return False
def covers(land,cov):
    """the squares (and floors) of the walking map that are a building's own: for each piece of the ground where its runs begin; the runs: floor * 8192 + square, and how many squares on"""
    C=land.side; T_=collections.defaultdict(list); st=[]; A=[]; L=[]
    for k in cov:
        q,l=k//8,k%8; gx,gy=q//65536,q%65536; T_[gx//C*land.ny+gy//C].append((l,gx%C*C+gy%C))
    for t in range(land.nx*land.ny):
        st.append(len(A)); r=sorted(T_.get(t,[])); i=0
        while i<len(r):
            j=i
            while j+1<len(r) and r[j+1]==(r[j][0],r[j][1]+1) and r[j+1][1]//C==r[i][1]//C: j+=1
            A.append(r[i][0]*8192+r[i][1]); L.append(j-i+1); i=j+1
    st.append(len(A)); return two(st)+two(A)+bytes(L)
def nowhere(c,land,o,at,cars,M,by,DR,n):
    """a lift of the web with an end on open land, where the stop known exactly lies deep in a building (more than 100 yards to the nearest door outside that one walks to from there): the web is never to take it"""
    e=[q for q in o if q not in at]
    if len(e)!=1: return False
    gx,gy,l=struct.unpack_from('>HHB',land.pts,e[0]*7); x,y=land.middle(gx,gy); h=land.height(gx,gy,l); C=min(cars,key=lambda C:math.hypot(C[0]-x,C[1]-y)); s=min(C[4],key=lambda s:abs((s[0]-h+384)%768-384))
    if s[1] is None: return False
    m=M[by[s[1]]['id']]; J=collections.defaultdict(list); [(J[a].append(b),J[b].append(a)) for a,b,*_ in m['L']]; seen={s[2]}; st=[s[2]]
    while st:
        q=st.pop()
        for k in list(m['N'][q])+J[q]:
            if k>=0 and k not in seen: seen.add(k); st.append(k)
    d=min((math.hypot(t[1]-x,t[2]-y) for t in DR[c,s[1]] if t[6] and t[0] in seen),default=1e9); print('lift of the web',c,o,'says open land at',(round(x),round(y),round(h)),'really stop',s[:3],'nearest door %.0f yards'%d,flush=True)
    if d>100: n['lifts of the web that lead nowhere']+=1
    return d>100
def build(out,only=None,say=True):
    f=SC+'/r/next35.pkl'; NX=pickle.load(open(f,'rb')) if os.path.exists(f) else {}
    f=SC+'/r/leaps35.pkl'; LP=pickle.load(open(f,'rb')) if os.path.exists(f) else {}          # (leaps.py: where one jumps into the water)
    M=mesh.kinds(); W=mesh.wmos(); DR=pickle.load(open(SC+'/r/doors35.pkl','rb')); CV=pickle.load(open(SC+'/r/cover35.pkl','rb')); RD=pickle.load(open(SC+'/r/road35.pkl','rb')); BT=pickle.load(open(SC+'/r/bits35.pkl','rb')); MK=pickle.load(open(SC+'/r/marks35.pkl','rb')); RI=pickle.load(open(SC+'/r/rides35.pkl','rb')); named=lambda r:(r['id'],(lambda s:s if MK.get(r['id'],{}).get(s) else 0)(W[r['c'],r['uid']][7])); where=lambda r,k:X0+round((world.MID-W[r['c'],r['uid']][3][k]-X0)*8)/8; px_=lambda r:where(r,2); py_=lambda r:where(r,0); R=[r for r in T.places() if r['polys'] and M.get(r['id'],{}).get('P')]; stat={}
    for c in (0,1,2991):
        land=Land.get(c); mine=sorted((r for r in R if r['c']==c),key=lambda r:r['uid']); K=sorted({named(r) for r in mine}); ki={k:n for n,k in enumerate(K)}; shapes=b''; kd=b''; boxes={}
        for k in K:
            d=MK[k[0]][k[1]] if k[1] else {}; s,b,_=shape(dict(M[k[0]],A=[d.get(q,a) for q,a in enumerate(M[k[0]]['A'])]) if d else M[k[0]],RD.get(k[0],())); z=zlib.compress(s,9); kd+=len(shapes).to_bytes(3,'big')+len(z).to_bytes(3,'big')+struct.pack('>6h',*b); shapes+=z; boxes[k]=b
        pi={r['uid']:n for n,r in enumerate(mine)}; by_={r['uid']:r for r in mine}; nx_=collections.defaultdict(list); [nx_[t[0]].append(t[1:]) for t in NX.get(c,())]; places=b''; doors=b''; joints=[]; nd=0; tiles=collections.defaultdict(list); n=collections.Counter(); placed={}
        for r in mine:
            v=W[c,r['uid']]; L=boxes[named(r)][:3]; m=M[r['id']]; pos,rot,sc=v[3],v[4],v[8]; B=placed[r['uid']]=MC.Placed(c,r['uid']); i=pi[r['uid']]
            X,Y=world.MID-pos[2],world.MID-pos[0]; x,y,z=X,Y,pos[1]
            places+=struct.pack('>H',ki[named(r)])+round((x-X0)*8).to_bytes(3,'big')+round((y-X0)*8).to_bytes(3,'big')+struct.pack('>5HH',round((z+Z0)*16),*[round(a/360*65536)&65535 for a in rot],round(sc*1024),nd)
            kept=[]
            for p,x,y,z,d,half,u,ox,oy,cells,size,walked in sorted(DR[c,r['uid']],key=lambda e:-e[5]):
                if u and any(k[0]==p and k[6]==u and math.cos(k[4]-d)>0.9 and math.hypot(k[1]-x,k[2]-y)<5 for k in kept): n['doors like another']+=1; continue
                kept.append((p,x,y,z,d,half,u,ox,oy,0))
            for e in LP.get((c,r['uid']),()):
                if not any(k[0]==e[0] and k[6]==e[6] and math.hypot(k[1]-e[1],k[2]-e[2])<5 for k in kept): kept.append((*e[:9],64)); n['leaps into the water']+=1          # (a real door there serves as well, and both ways)
            for p,x,y,z,d,half,u,ox,oy,leap in sorted(kept,key=lambda e:(e[0],e[1:4])):
                qx,qy=round((x-X)*8),round((y-Y)*8); db=round(d/2/math.pi*256)&255; dx=dy=0
                if u:          # the spot outside must lie in the very square it is told to, as the addon works it out
                    ax,ay=px_(r)+qx/8,py_(r)+qy/8; mx,my=land.middle(u[0],u[1]); best=None
                    for t in range(9):
                        dx,dy=round((ox+(mx-ox)*t/8-ax)*8),round((oy+(my-oy)*t/8-ay)*8)
                        if abs(dx)<128 and abs(dy)<128 and land.square(ax+dx/8,ay+dy/8)==u[:2]: best=(dx,dy); break
                    if best: dx,dy=best
                    else: u=None; dx=dy=0; n['outer square out of reach']+=1
                if not u: dx,dy=round(math.cos(d)*28),round(math.sin(d)*28)
                doors+=struct.pack('>HhhBBbb',(7 if u is None else min(6,u[2]))*8192+p,qx,qy,db,min(63,max(2,round(half*8)))+leap,dx,dy); nd+=1; n['doors to nowhere']+=u is None
            for q,o,q2,cnt,x,y,z in r['next']:
                p=m['old'].get(q); r2=by_.get(o); p2=r2 and M[r2['id']]['old'].get(q2)
                if p is None or p2 is None or cnt<2: continue
                joints.append((i,p,pi[o],p2,round((x-X)*4),round((y-Y)*4)))
            for q,o,q2,l,way in r['nextover']:
                p=m['old'].get(q); r2=by_[o] if o in by_ else None; p2=r2 and M[r2['id']]['old'].get(q2)
                if p is None or p2 is None or l>4 or any(j[0]==i and j[1]==p and j[2]==pi[o] and j[3]==p2 for j in joints[-40:]): continue
                x,y,z=way[len(way)//2]; joints.append((i,p,pi[o],p2,round((x-X)*4),round((y-Y)*4))); n['joints over a hole']+=1
            for q,o,q2,cnt,x,y,z in nx_[r['uid']]:          # (nextto.py: the neighbours that stand on the next map tile)
                if o in pi and cnt>=2: joints.append((i,q,pi[o],q2,round((x-X)*4),round((y-Y)*4))); n['joints over the edge of a tile']+=1
            lo_,hi_=B.V.min(0),B.V.max(0)
            for a in range(int((lo_[0]-NEAR-X0)//TS),int((hi_[0]+NEAR-X0)//TS)+1):
                for b in range(int((lo_[1]-NEAR-X0)//TS),int((hi_[1]+NEAR-X0)//TS)+1): tiles[a,b].append(i)
        places+=struct.pack('>H',0)+b'\0'*16+struct.pack('>H',nd)
        jt=b''.join(struct.pack('>4H2h',*j) for j in sorted(joints))
        ax,bx=min(k[0] for k in tiles),max(k[0] for k in tiles); ay,by=min(k[1] for k in tiles),max(k[1] for k in tiles); td=[];te=[]
        for a in range(ax,bx+1):
            for b in range(ay,by+1): td.append(len(te)); te+=tiles.get((a,b),[])
        td.append(len(te)); tl=two(td)+two(te)
        # way points of the web that stand in a building
        pts=[]; N=len(land.pts)//7
        T_=collections.defaultdict(list)
        for uid,B in placed.items():
            l,h=B.V.min(0),B.V.max(0)
            for a in range(int(l[0]//64),int(h[0]//64)+1):
                for b in range(int(l[1]//64),int(h[1]//64)+1): T_[a,b].append(uid)
        w=256*land.up
        for q in range(N-1):
            gx,gy,l=struct.unpack_from('>HHB',land.pts,q*7); x,y=land.middle(gx,gy); h=land.height(gx,gy,l); best=None
            if h is None: continue
            for uid in T_.get((int(x//64),int(y//64)),()):
                B=placed[uid]; near=np.nonzero((B.lo[:,0]<=x)&(B.hi[:,0]>=x)&(B.lo[:,1]<=y)&(B.hi[:,1]>=y))[0]
                for p in near.tolist():
                    if B.off(p,x,y)>0: continue
                    d=abs((B.z(p,x,y)-h+w/2)%w-w/2)
                    if d<=4 and (best is None or d<best[0]): best=(d,uid,p)
            if best: pts.append((q,pi[best[1]],best[2]))
        cov=set(CV[c].tolist()); have={p[0] for p in pts}
        for q in range(N-1):
            gx,gy,l=struct.unpack_from('>HHB',land.pts,q*7)
            if ((gx*65536+gy)*8+l) not in cov or q in have: continue
            x,y=land.middle(gx,gy); h=land.height(gx,gy,l); best=None
            for uid in {u for a in (-6,6) for b in (-6,6) for u in T_.get((int((x+a)//64),int((y+b)//64)),())}:
                B=placed[uid]; near=np.nonzero((B.lo[:,0]<=x+6)&(B.hi[:,0]>=x-6)&(B.lo[:,1]<=y+6)&(B.hi[:,1]>=y-6))[0]
                for p in near.tolist():
                    o=B.off(p,x,y)
                    if o>6 or h is None: continue
                    d=abs((B.z(p,x,y)-h+w/2)%w-w/2)
                    if d<=5 and (best is None or d+o<best[0]): best=(d+o,uid,p)
            if best: pts.append((q,pi[best[1]],best[2])); n['way points beside a piece']+=1
            else: cov.discard((gx*65536+gy)*8+l); n['way points kept outside']+=1
        # a way point on a square that stays outside is the outside's
        pts=[p for p in pts if (lambda g:((g[0]*65536+g[1])*8+g[2]) in cov)(struct.unpack_from('>HHB',land.pts,p[0]*7)) or lonely(land,p[0])]
        # three bits a piece: open land over or under it; somebody lives on that floor near there; nobody gets there
        bo=b''; bb=b''
        for r in mine:
            m=len(M[r['id']]['P']); bo+=len(bb).to_bytes(3,'big')
            for k in range((m+7)//8): bb+=bytes(sum((8*k+j in S_)<<j for j in range(8)) for S_ in BT[c,r['uid']][:3])
        bt=bo+bb; sh=b''.join(struct.pack('>3H',pi[r['uid']],a,b) for r in mine for a,b in [*BT[c,r['uid']][3],*((a|0x8000,b) for a,b in BT[c,r['uid']][5])]); cu=b''.join(struct.pack('>2HBh',pi[r['uid']],a,d,round((o-math.cos(d*math.pi/64)*px_(r)-math.sin(d*math.pi/64)*py_(r))*4)) for r in mine for a,d,o in BT[c,r['uid']][4]); n['cuts']=len(cu)//7; n['hops']=sum(len(BT[c,r['uid']][5]) for r in mine); n['shut']=len(sh)//6-n['hops']; n['gone']=sum(len(BT[c,r['uid']][2]) for r in mine)
        cv=covers(land,cov); lf=b''; old={tuple(o) for o in RI[c]['old']}; st_=b''.join(struct.pack('>2H',o[0]+(32768 if nowhere(c,land,o,{p[0]:p[1:] for p in pts},RI[c]['cars'],M,by_,DR,n) else 0),o[1]) for o in sorted(old)); ca=b''
        for x,y,half,turn,S,_,_,quick in RI[c]['cars']:          # (every lift: where its platform stands, how big and how it is turned, and where you step off it at each stop)
            ca+=round((x-X0)*8).to_bytes(3,'big')+round((y-X0)*8).to_bytes(3,'big')+bytes([round(half*8),round(turn/math.pi*128)&255,round(quick*10),len(S)]); n['cars']+=1
            for z,uid,p,sx,sy in S: ca+=struct.pack('>3H2h',round((z+Z0)*16),65535 if uid is None else pi[uid],p,round((sx-x)*4),round((sy-y)*4))
        X_=[struct.unpack_from('>HHBH',land.pts,q*7) for q in range(N)]
        for q in range(N-1):
            for o in range(X_[q][3],X_[q+1][3]):
                a,b_,r_=land.lines[o*7:o*7+3]
                if (b_%8)*256+r_==2047 and (q,a*32+b_//8) not in old:
                    v_=a*32+b_//8; at={p[0]:p[1:] for p in pts}; print('lift of the web',c,v_,at.get(v_),'->',q,at.get(q)); assert not (v_ in at and q in at),'both ends in a building: no join is made for that'
                    if v_ in at: lf+=struct.pack('>2H',v_,q); n['lifts']+=1
        ps=b''.join(struct.pack('>3H',*p) for p in pts)
        # steps that are no steps: a magic door inside a building (placement, piece, dx, dy where you step into it; the same where you come out)
        hp=b''
        for cc,f,t in HOPS:
            if cc!=c: continue
            e=[]
            for x,y,z in (f,t):
                best=None
                for uid,B in placed.items():
                    if B.lo[:,0].min()-2<x<B.hi[:,0].max()+2 and B.lo[:,1].min()-2<y<B.hi[:,1].max()+2:
                        p=B.find(x,y,z,3.0,3.5)
                        if p>=0: d=abs(B.z(p,x,y)-z)+2*B.off(p,x,y); best=min(best or (1e9,),(d,uid,p))
                if best: v=W[c,best[1]]; e.append(struct.pack('>2H2h',pi[best[1]],best[2],round((x-(world.MID-v[3][2]))*4),round((y-(world.MID-v[3][0]))*4)))
            if len(e)==2: hp+=e[0]+e[1]; n['hops']+=1
            else: n['hops without a floor']+=1
        spots=b''
        f=SC+'/r/spots.pkl'
        if os.path.exists(f): spots=pickle.load(open(f,'rb')).get(c,b'')
        each=pickle.load(open(SC+'/r/each.pkl','rb')).get(c,b'')
        t='''-- Made by questdb/tools/inside/pack.py from the game's own files. Do not edit by hand. The insides of every
-- building and cave of %s people can walk into: their floors as flat pieces, where each stands, and
-- its doors, and every lift. Read by NakisEmber_Inside/Inside.lua, which says how it is laid out.
NakisRoadInside = NakisRoadInside or {}
NakisRoadInside[%d] = { v = 7, tx = %d, ty = %d, nx = %d, ny = %d,
	kinds = %s,
	places = %s,
	doors = %s,
	joints = %s,
	tiles = %s,
	points = %s,
	hops = %s,
	lifts = %s,
	stale = %s,
	cars = %s,
	spots = %s,
	each = %s,
	cover = %s,
	bits = %s,
	shut = %s,
	cuts = %s,
	shapes = %s,
}
'''%(NAME[c],c,ax,ay,bx-ax+1,by-ay+1,lua(kd),lua(places),lua(doors),lua(jt),lua(tl),lua(ps),lua(hp),lua(lf),lua(st_),lua(ca),lua(spots),lua(each),lua(cv),lua(bt),lua(sh),lua(cu),lua(shapes,False))
        d=os.path.join(out,FOLDER[c]); open(os.path.join(d,'Inside_%d.lua'%c),'w').write(t); z=lambda b:len(zlib.compress(b,9))
        stat[c]=dict(places=len(mine),kinds=len(K),doors=nd,joints=len(joints),points=len(pts),spots=len(spots)//10,file=len(t),KB={k:round(z(v)/1024,1) if k!='shapes' else round(len(v)/1024,1) for k,v in dict(kinds=kd,places=places,doors=doors,joints=jt,tiles=tl,points=ps,spots=spots,each=each,cover=cv,shut=sh,cuts=cu,bits=bt,shapes=shapes).items()},**n)
        if say: print(c,stat[c],flush=True)
    return stat
if __name__=='__main__': build(sys.argv[1] if sys.argv[1:] else here.ADDON)
