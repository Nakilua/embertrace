"""world.py: a piece of the real game world (ground, buildings, caves, things you bump into) as somebody on foot finds it.
    W = world.region(c, x0, y0, x1, y1)          continent and world yards (x north, y west)
    W.floors(x, y) -> [(z, ceiling, tag)]        every floor there, lowest first
    W.at(x, y, z)  -> floor number (or -1)       W.run(...) W.plan(...) W.field(...)
Everything comes from the game's own files (casc.py), read at run time."""
import os,sys,math,struct,ctypes as C,collections,csv,pickle
import numpy as np
import here,casc
SC=casc.SC; WDT={0:775971,1:782779,2991:7198644};          # (the number of each land's own list of map tiles)
T=1600/3; MID=32*T; CS=0.5; COSW=math.cos(math.radians(50))
lib=C.CDLL(here.so('world')); P=C.c_void_p; D=C.c_double; I=C.c_int
lib.w_new.restype=P; lib.w_new.argtypes=[D,D,I,I,D]; lib.w_free.argtypes=[P]; lib.w_tris.argtypes=[P,C.c_long,P,P,P,D]; lib.w_water.argtypes=[P,D,D,D,D,D,I]; lib.w_dry.argtypes=[P,I,P]; lib.w_done.argtypes=[P]; lib.w_done.restype=C.c_long; lib.w_count.argtypes=[P]; lib.w_count.restype=C.c_long; lib.w_get.argtypes=[P,P,P,P,P]
lib.w_load.restype=P; lib.w_load.argtypes=[D,D,I,I,D,P,P,P,P]; lib.w_at.argtypes=[P,D,D,D,D]; lib.w_floors.argtypes=[P,D,D,P,I]; lib.w_info.argtypes=[P,I,P]; lib.w_run.argtypes=[P,P,P,D,D,D,I,P]; lib.w_field.argtypes=[P,I,P,D]; lib.w_field.restype=C.c_long; lib.w_left.argtypes=[P,I]; lib.w_left.restype=C.c_float; lib.w_plan.argtypes=[P,D,D,I,D,D,D,D,D,D,P,I]; lib.w_big.argtypes=[D]; lib.w_fieldcopy.argtypes=[P,P]; lib.w_down.argtypes=[P,I,D,P]
lib.w_reach.argtypes=[P,I,P,P]; lib.w_reach.restype=C.c_long; lib.w_atmany.argtypes=[P,C.c_long,P,D,P]; lib.w_outmany.argtypes=[P,C.c_long,P,P,P,D,P]; lib.w_others.argtypes=[P,C.c_long,P,P,D,P]
lib.w_label.argtypes=[P,I,P,P,P,D,D,P]; lib.w_comps.argtypes=[P,P,P,P,I,P,P]; lib.w_contacts.argtypes=[P,P,P,P,P,P,C.c_long]; lib.w_contacts.restype=C.c_long; lib.w_covered.argtypes=[P,P,P,P,P]; lib.w_away.argtypes=[P,P,P,I,D]
lib.w_buried.argtypes=[P,P,P,I,P,P,P,D,D,P]; lib.w_spread.argtypes=[P,P,P,D,P]; lib.w_pierce.argtypes=[P,I]; lib.w_cuts.argtypes=[P,P]; lib.w_passes.argtypes=[P,P,C.c_long,P,P,P,D,D,D,P]; lib.w_grown.argtypes=[P,I,P,I,P]; lib.w_near.argtypes=[P,I,P,D,D,I,P,D,D,D,P]; lib.w_lumps.argtypes=[P,P,I,I,P,P]; lib.w_reachhop.argtypes=[P,I,P,P]; lib.w_reachhop.restype=C.c_long; lib.w_sheet.argtypes=[P,I]; lib.w_shy.argtypes=[P,D]; lib.w_hop.argtypes=[P,I]; lib.w_walk.argtypes=[P,I,P,D]; lib.w_walk.restype=C.c_long
lib.w_pairs.argtypes=[P,P,P,P,P,C.c_long]; lib.w_pairs.restype=C.c_long
lib.w_bridge.argtypes=[P,P,P,P,P,D,P,P,I,C.c_long]; lib.w_bridge.restype=C.c_long
p=lambda a:a.ctypes.data_as(P)

_maid={}
def maid(c):
    if c not in _maid:
        d=casc.get(WDT[c])
        for tag,s,n in casc.chunks(d):
            if tag=='MAID': a=np.frombuffer(d,'<u4',n//4,s); _maid[c]=a.reshape(64,64,-1)
    return _maid[c]
def ids(c,row,col):
    m=maid(c)[row,col]; return [int(v) for v in m[:3]]
BURNS=set()
def burns(k):
    """is liquid number k (the game's own list) lava?"""
    if not BURNS:
        BURNS.add(-1)
        for r in csv.DictReader(open(SC+'/db2/LiquidType.csv',encoding='utf-8-sig')):
            if int(r['SoundBank'])==2: BURNS.add(int(r['ID']))
    return k in BURNS
_ground={}
def ground(c,row,col):
    """terrain of one map tile: triangles (n,9), and water: [(x0,y0,x1,y1,z,kind)]"""
    k=(c,row,col)
    if k in _ground: return _ground[k]
    root=ids(c,row,col)[0]; tris=[]; water=[]
    if root:
        d=casc.get(root); n=0; X0=MID-row*T; Y0=MID-col*T; u=T/16/8
        for tag,s,size in casc.chunks(d):
            if tag=='MCNK':
                flags,ix,iy=struct.unpack_from('<3I',d,s); z=struct.unpack_from('<f',d,s+0x70)[0]; low=struct.unpack_from('<H',d,s+0x3c)[0]; hi=struct.unpack_from('<Q',d,s+0x14)[0]
                for t2,s2,n2 in casc.chunks(d,s+128,s+size):
                    if t2=='MCVT':
                        h=np.frombuffer(d,'<f4',145,s2)+z; ox,oy=X0-iy*T/16,Y0-ix*T/16
                        o=np.empty((9,9)); i=np.empty((8,8))
                        for r in range(9): o[r]=h[r*17:r*17+9]
                        for r in range(8): i[r]=h[r*17+9:r*17+17]
                        for r in range(8):
                            for q in range(8):
                                hole=(hi>>(r*8+q)&1) if flags&0x10000 else (low>>((r//2)*4+q//2)&1)
                                if hole: continue
                                a=(ox-r*u,oy-q*u,o[r,q]); b=(ox-r*u,oy-(q+1)*u,o[r,q+1]); cc=(ox-(r+1)*u,oy-(q+1)*u,o[r+1,q+1]); e=(ox-(r+1)*u,oy-q*u,o[r+1,q]); m=(ox-(r+.5)*u,oy-(q+.5)*u,i[r,q])
                                tris+= [a+b+m,b+cc+m,cc+e+m,e+a+m]
            elif tag=='MH2O':
                for k2 in range(256):
                    oi,nl,oa=struct.unpack_from('<3I',d,s+12*k2); iy,ix=divmod(k2,16); ox,oy=X0-iy*T/16,Y0-ix*T/16
                    for l in range(nl):
                        typ,lvf,lo,hi_,xo,yo,w,h,eb,vd=struct.unpack_from('<HHffBBBBII',d,s+oi+24*l); full=typ==2 or False
                        bits=None
                        if eb: nb=(w*h+7)//8; bits=int.from_bytes(d[s+eb:s+eb+nb],'little')
                        H=None
                        if vd and (lvf in(0,1,3)) : H=np.frombuffer(d,'<f4',(w+1)*(h+1),s+vd).reshape(h+1,w+1)
                        for yy in range(h):
                            for xx in range(w):
                                if bits is not None and not bits>>(yy*w+xx)&1: continue
                                zz=lo if H is None else float(H[yy:yy+2,xx:xx+2].mean())
                                if not -5000<zz<5000: zz=lo
                                water.append((ox-(yo+yy+1)*u,oy-(xo+xx+1)*u,ox-(yo+yy)*u,oy-(xo+xx)*u,zz,typ))
    _ground[k]=(np.array(tris,np.float64).reshape(-1,9),water); return _ground[k]
_wmo={}
FLAGS={}
def wmoflags():
    if not FLAGS:
        f=SC+'/db2/WMOAreaTable.csv'
        for r in csv.DictReader(open(f,encoding='utf-8-sig')): FLAGS[int(r['WMOID']),int(r['NameSetID']),int(r['WMOGroupID'])]=(int(r['Flags']),r.get('AreaName_lang') or '')
        FLAGS[None]=1
    return FLAGS
def wmo(i):
    """a building: dict(id, groups=[(verts, tris, flags, groupid)], liquids=[...], doodads, sets)"""
    if i in _wmo: return _wmo[i]
    pk=SC+'/wmo/%d.pkl'%i
    if os.path.exists(pk):
        _wmo[i]=o=pickle.load(open(pk,'rb'))
        if o['liquids'] and 'rows' not in o:
            d=casc.get(i); o['rows']=next(bool(struct.unpack_from('<H',d,s+60)[0]&4) for tag,s,n in casc.chunks(d) if tag=='MOHD')
        return o
    d=casc.get(i); o=dict(id=0,groups=[],liquids=[],doodads=[],sets=[]); gf=[]; ng=0; modi=[]; modn=b''; modd=[]
    for tag,s,n in casc.chunks(d):
        if tag=='MOHD': ng=struct.unpack_from('<I',d,s+4)[0]; o['id']=struct.unpack_from('<I',d,s+32)[0]; o['rows']=bool(struct.unpack_from('<H',d,s+60)[0]&4)
        elif tag=='GFID': gf=list(struct.unpack_from('<%dI'%(n//4),d,s))
        elif tag=='MODI': modi=struct.unpack_from('<%dI'%(n//4),d,s)
        elif tag=='MODD': modd=[struct.unpack_from('<I3f4ffI',d,s+40*k) for k in range(n//40)]
        elif tag=='MODS': o['sets']=[struct.unpack_from('<20sIII',d,s+32*k)[1:3] for k in range(n//32)]
    for q in modd:
        k=q[0]&0xffffff; o['doodads'].append((modi[k] if k<len(modi) else 0,q[1:4],q[4:8],q[8]))
    files=casc.many(gf[:ng],4) if ng else {}
    for g in gf[:ng]:
        b=files.get(g) or b''
        for tag,s,n in casc.chunks(b):
            if tag!='MOGP': continue
            flags=struct.unpack_from('<I',b,s+8)[0]; gid=struct.unpack_from('<I',b,s+0x38)[0]; gl=struct.unpack_from('<I',b,s+0x34)[0]; V=I_=M=None; liq=None
            for t2,s2,n2 in casc.chunks(b,s+68,s+n):
                if t2=='MOPY': M=np.frombuffer(b,np.uint8,n2,s2).reshape(-1,2)[:,0].astype(int)
                elif t2=='MPY2': M=np.frombuffer(b,'<u2',n2//2,s2).reshape(-1,2)[:,0].astype(int)
                elif t2=='MOVI': I_=np.frombuffer(b,'<u2',n2//2,s2).astype(np.int64)
                elif t2=='MOVX': I_=np.frombuffer(b,'<u4',n2//4,s2).astype(np.int64)
                elif t2=='MOVT': V=np.frombuffer(b,'<f4',n2//4,s2).reshape(-1,3).astype(np.float64)
                elif t2=='MLIQ':
                    vx,vy,tx,ty=struct.unpack_from('<4i',b,s2); cx,cy,cz=struct.unpack_from('<3f',b,s2+16); mat=struct.unpack_from('<H',b,s2+28)[0]; hv=np.frombuffer(b,np.dtype([('f','<u4'),('h','<f4')]),vx*vy,s2+30)['h'].reshape(vy,vx); fl=np.frombuffer(b,np.uint8,tx*ty,s2+30+8*vx*vy).reshape(ty,tx); liq=(cx,cy,hv.copy(),fl.copy(),gl)
            if V is None or I_ is None or M is None: continue
            F=I_.reshape(-1,3); k=min(len(F),len(M)); F,M=F[:k],M[:k]; hit=((M&0x20)>0)&((M&0x04)==0)|((M&0x08)>0); o['groups'].append((V,F[hit],flags,gid))
            if liq: o['liquids'].append(liq)
    _wmo[i]=o; pickle.dump(o,open(pk+'.part%d'%os.getpid(),'wb')); os.replace(pk+'.part%d'%os.getpid(),pk); return o
_m2={}
def m2(i):
    """what you bump into of a thing: (verts, tris) or None"""
    if i in _m2: return _m2[i]
    d=casc.get(i) if i else b''; r=None; a=0
    if d[:4]==b'MD21': a=8
    elif d[:4]!=b'MD20': 
        for tag,s,n in ([] if len(d)<8 else [(d[q:q+4],q+8,0) for q in range(0,min(len(d)-8,64),4) if d[q:q+4]==b'MD21']): a=s; break
        else: a=None
    if a is not None and len(d)>a+0xf0:
        ni,oi,nv,ov=struct.unpack_from('<4I',d,a+0xd8)
        if ni and nv and a+oi+2*ni<=len(d) and a+ov+12*nv<=len(d):
            F=np.frombuffer(d,'<u2',ni,a+oi).reshape(-1,3).astype(np.int64); V=np.frombuffer(d,'<f4',3*nv,a+ov).reshape(-1,3).astype(np.float64)
            if F.max()<len(V): r=(V,F)
    _m2[i]=r; return r
def rot(rx,ry,rz):
    """a placement's turn: about the upright axis by ry, then rx and rz (degrees)"""
    a,b,c=math.radians(ry),math.radians(rx),math.radians(rz); ca,sa,cb,sb,cc,sc=math.cos(a),math.sin(a),math.cos(b),math.sin(b),math.cos(c),math.sin(c)
    Z=np.array([[ca,-sa,0],[sa,ca,0],[0,0,1]]); Y=np.array([[cb,0,sb],[0,1,0],[-sb,0,cb]]); X=np.array([[1,0,0],[0,cc,-sc],[0,sc,cc]]); return Z@Y@X
def quat(x,y,z,w):
    n=x*x+y*y+z*z+w*w or 1; s=2/n; return np.array([[1-s*(y*y+z*z),s*(x*y-z*w),s*(x*z+y*w)],[s*(x*y+z*w),1-s*(x*x+z*z),s*(y*z-x*w)],[s*(x*z-y*w),s*(y*z+x*w),1-s*(x*x+y*y)]])
_obj={}
def objects(c,row,col):
    """placements on one tile: buildings [(uid, id, pos, rot, box, set, nameset, scale)], things [(uid,id,pos,rot,scale)]"""
    k=(c,row,col)
    if k in _obj: return _obj[k]
    o0=ids(c,row,col)[1]; B=[];M=[]
    if o0:
        d=casc.get(o0)
        for tag,s,n in casc.chunks(d):
            if tag=='MODF':
                for q in range(n//64):
                    v=struct.unpack_from('<II3f3f6f4H',d,s+64*q); B.append((v[1],v[0],v[2:5],v[5:8],v[8:14],v[15],v[16],(v[17]/1024 if v[14]&4 else 1.0),v[14]))
            elif tag=='MDDF':
                for q in range(n//36):
                    v=struct.unpack_from('<II3f3f2H',d,s+36*q); M.append((v[1],v[0],v[2:5],v[5:8],v[8]/1024,v[9]))
    _obj[k]=(B,M); return _obj[k]
def put(V,pos,R,scale):
    """model points -> world: the model's own x, y, z turned and laid at the placement (x north, y west, z up)"""
    Q=(V*scale)@R.T; out=np.empty_like(Q); out[:,0]=MID-(pos[2]+Q[:,0]); out[:,1]=MID-(pos[0]+Q[:,1]); out[:,2]=pos[1]+Q[:,2]; return out
class World:
    def __init__(s,h,c,x0,y0,nx,ny,tags): s.h,s.c,s.x0,s.y0,s.nx,s.ny,s.tags=h,c,x0,y0,nx,ny,tags; s.b=np.zeros(3*64); s.b2=np.zeros(5)
    def __del__(s):
        try: lib.w_free(s.h)
        except Exception: pass
    def inside(s,x,y,m=2): return s.x0+m<x<s.x0+s.nx*CS-m and s.y0+m<y<s.y0+s.ny*CS-m
    def floors(s,x,y):
        n=lib.w_floors(s.h,x,y,p(s.b),64); return [(s.b[3*i],s.b[3*i+1],int(s.b[3*i+2])) for i in range(n)]
    def at(s,x,y,z,lim=2.0): return lib.w_at(s.h,x,y,z,lim)
    def info(s,f): lib.w_info(s.h,f,p(s.b2)); return tuple(s.b2)
    def indoors(s,tag): return tag>0 and s.tags[tag][0]
    def run(s,x,y,f,tx,ty,yards,mayfall=True):
        xy=np.array([x,y]); g=np.array([f],np.int32); fell=np.zeros(1); m=lib.w_run(s.h,p(xy),p(g),tx,ty,yards,1 if mayfall else 0,p(fell)); return xy[0],xy[1],int(g[0]),m/1000,fell[0]
    def field(s,goals,lim=3000.0): g=np.array(goals,np.int32); return lib.w_field(s.h,len(g),p(g),lim)
    def walk(s,goals,lim=3000.0): g=np.array(goals,np.int32); return lib.w_walk(s.h,len(g),p(g),lim)      # (field() without jumping off ledges)
    def shy(s,v): lib.w_shy(s.h,v)          # (from now on the ways of field() keep off walls and ledges where they can; 0: the shortest)
    def left(s,f): return lib.w_left(s.h,f)
    def down(s,f,yards):
        """along the shortest way to the goals of field(): (floor there, x, y, z, highest and lowest on the way against here)"""
        g=lib.w_down(s.h,f,yards,p(s.b2)); return (g,)+tuple(s.b2)
    def count(s): return lib.w_count(s.h)
    def reach(s,floors):
        """every floor one can walk to from these and back: a mark for each"""
        f=np.ascontiguousarray(floors,np.int32); o=np.zeros(s.count(),np.uint8); lib.w_reach(s.h,len(f),p(f),p(o)); return o
    def many(s,xyz,lim=1.2): q=np.ascontiguousarray(xyz,np.float64).reshape(-1,3); o=np.empty(len(q),np.int32); lib.w_atmany(s.h,len(q),p(q),lim,p(o)); return o
    def out(s,f,xy,way,yards):
        f=np.ascontiguousarray(f,np.int32); xy=np.ascontiguousarray(xy,np.float64); way=np.ascontiguousarray(way,np.float64); o=np.zeros((len(f),5)); lib.w_outmany(s.h,len(f),p(f),p(xy),p(way),yards,p(o)); return o
    def others(s,f,ok,apart=2.5): f=np.ascontiguousarray(f,np.int32); o=np.zeros(len(f),np.uint8); lib.w_others(s.h,len(f),p(f),p(ok),apart,p(o)); return o
    def every(s):
        """(off, z, ceil, tag) of every floor"""
        n=s.count(); off=np.empty(s.nx*s.ny+1,np.int32); z=np.empty(n,np.float32); ce=np.empty(n,np.float32); tag=np.empty(n,np.int32); lib.w_get(s.h,p(off),p(z),p(ce),p(tag)); return off,z,ce,tag
    def plan(s,x,y,f,ux,uy,dist,tilt,far=14.0,wz=1.2):
        # the nose points down: whoever finds steps or a slope down there takes them, and jumps off a ledge only when there is no such way (JUMPY=1: jumps at once)
        o=np.zeros(3*200)
        for big in ((2.5,9.0) if tilt<-0.05 and not JUMPY else (9.0,)):
            lib.w_big(big); n=lib.w_plan(s.h,x,y,f,ux,uy,dist,tilt,far,wz,p(o),200)
            if n and o[3*n-1]<s.info(f)[2]-1.0: break
        return o[:3*n].reshape(-1,3).copy()
JUMPY=os.environ.get('JUMPY')=='1'
SHEET=int(os.environ.get('SHEET','1'))          # 1: the land is a sheet nobody steps through from above to below, but where there is a hole in it
PIERCE=int(os.environ.get('PIERCE','0'))          # where the land is not solid: 0 nowhere (as in the game: of 28,000 people and beasts in buildings 1 more can be reached without it, 600 fewer), 1 inside rooms, 2 under every roof
def _trim():
    """(tiles and models read long ago go again: a walker that sees the whole world would hold all of it)"""
    for d,n in ((_ground,36),(_obj,64),(_wmo,90),(_m2,500)):
        while len(d)>n: d.pop(next(iter(d)))
def region(c,x0,y0,x1,y1,things=True,say=False,sink=None,only=None,hop=False):
    """the world between two corners (sink: a dict that takes the bare triangles too: sink['tris'] = [(V, tag, flag, why)], ['water'], ['tags']; only: just these buildings (uids), without land and things of the map; hop: one jumps over what is low and narrow, see hops() in world.cpp)"""
    _trim()
    x0,x1=min(x0,x1),max(x0,x1); y0,y1=min(y0,y1),max(y0,y1); x0=math.floor(x0/CS)*CS; y0=math.floor(y0/CS)*CS; nx,ny=int(math.ceil((x1-x0)/CS)),int(math.ceil((y1-y0)/CS)); h=lib.w_new(x0,y0,nx,ny,CS); lib.w_pierce(h,PIERCE); lib.w_sheet(h,SHEET); lib.w_hop(h,1 if hop else 0); fl=wmoflags()
    rows=range(int((MID-x1)//T),int((MID-x0)//T)+1); cols=range(int((MID-y1)//T),int((MID-y0)//T)+1); tags=[(False,'ground',0,0)]; dry=[0,0]; seen=set(); counts=collections.Counter()
    def tris(V,tag,flag):
        if not len(V): return
        lo=np.minimum(np.minimum(V[:,0:2],V[:,3:5]),V[:,6:8]); hi=np.maximum(np.maximum(V[:,0:2],V[:,3:5]),V[:,6:8]); k=(hi[:,0]>=x0)&(lo[:,0]<=x1)&(hi[:,1]>=y0)&(lo[:,1]<=y1); V=np.ascontiguousarray(V[k]); 
        if len(V) and sink is not None: sink.setdefault('tris',[]).append((V,tag,flag))
        if len(V): lib.w_tris(h,len(V),p(V),p(np.full(len(V),tag,np.int32)),p(np.full(len(V),flag,np.uint8)),COSW)
    def thing(i,V2W,why):
        r=m2(i)
        if r is None: return
        V=V2W(r[0]); tris(V[r[1]].reshape(-1,9),THING,1); counts[why]+=1
    tags.append((False,'thing',0,0)); THING=1; water=[]
    near=[(r,q) for r in range(max(0,rows[0]-1),min(64,rows[-1]+2)) for q in range(max(0,cols[0]-1),min(64,cols[-1]+2))]          # (buildings reach over a tile's edge)
    casc.many([i for r,q in near for i in ids(c,r,q)[1:2] if i]+[ids(c,r,q)[0] for r in rows for q in cols if 0<=r<64 and 0<=q<64 and ids(c,r,q)[0]])
    for r in rows:
        for q in cols:
            if 0<=r<64 and 0<=q<64 and only is None: g,w=ground(c,r,q); tris(g,0,1); water+=[v for v in w if v[2]>=x0 and v[0]<=x1 and v[3]>=y0 and v[1]<=y1]
    for r,q in near:
        B,M=objects(c,r,q)
        for uid,i,pos,ro,box,ds,ns,sc,fg in B:
            if ('b',uid) in seen or only is not None and uid not in only: continue
            seen.add(('b',uid))
            if MID-box[5]>x1 or MID-box[2]<x0 or MID-box[3]>y1 or MID-box[0]<y0: continue            # (the box: x,z,y lower and upper)
            o=wmo(i); R=rot(*ro); counts['building']+=1
            for V,F,flags,gid in o['groups']:
                f,name=fl.get((o['id'],ns,gid)) or fl.get((o['id'],0,gid)) or fl.get((o['id'],ns,-1)) or fl.get((o['id'],0,-1)) or (0,''); out=bool(flags&0x8)
                if f&4: out=True
                elif f&2: out=False
                tags.append((not out,name or 'building %d'%i,i,gid,uid)); dry.append(1 if flags&0x2000 and not flags&0x8 else 0); W=put(V,pos,R,sc); tris(W[F].reshape(-1,9),len(tags)-1,0)
            for cx,cy,H,flg,gl in o['liquids']:
                for a in range(flg.shape[0]):
                    for b in range(flg.shape[1]):
                        if flg[a,b]&15==15: continue
                        z=float(H[a:a+2,b:b+2].mean()); L=put(np.array([[cx+b*4.16667,cy+a*4.16667,z],[cx+(b+1)*4.16667,cy+(a+1)*4.16667,z]]),pos,R,sc); water.append((min(L[:,0]),min(L[:,1]),max(L[:,0]),max(L[:,1]),float(L[0,2]),gl,3 if o.get('rows') and burns(gl) else 1))
            if things:
                S=set()
                for k in {0,ds}:
                    if k<len(o['sets']): a,n=o['sets'][k]; S|=set(range(a,a+n))
                for k in S:
                    if k<len(o['doodads']):
                        di,dp,dq,ds_=o['doodads'][k]
                        if di: Q=quat(*dq); thing(di,lambda V,Q=Q,dp=dp,ds_=ds_:put((V*ds_)@Q.T+np.array(dp),pos,R,sc),'thing in a building')
        if things and only is None:
            for uid,i,pos,ro,sc,fg in M:
                if ('m',uid) in seen: continue
                seen.add(('m',uid)); X,Y=MID-pos[2],MID-pos[0]
                if not (x0-60<X<x1+60 and y0-60<Y<y1+60): continue
                thing(i,lambda V,ro=ro,pos=pos,sc=sc:put(V,pos,rot(*ro),sc),'thing')
    for v in water: lib.w_water(h,*v[:5],v[6] if len(v)>6 else (2 if burns(v[5]) else 0))
    d_=np.array(dry,np.uint8); lib.w_dry(h,len(d_),p(d_))
    if sink is not None: sink['water'],sink['tags']=water,tags
    n=lib.w_done(h); 
    if say: print('floors',n,'cells',nx*ny,dict(counts),'water',len(water))
    return World(h,c,x0,y0,nx,ny,tags)
