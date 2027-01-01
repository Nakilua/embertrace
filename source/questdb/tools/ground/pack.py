"""Writes a ground file as Ground.lua reads it."""
import base64, bisect, collections, itertools, os, re, struct, sys, time, zlib
import numpy as np
from . import places
from .bake import prep, shift
from .base import BIG, DX, DY, OPP, ROOT, work
from .web import Web, kinds


def tiles(d,cover=None):
    """per tile: 67x67 wall bytes (bit k: the neighbour at direction k exists but cannot step into this cell), packed kinds (2 bits: 0 none, 1 ground, 2 road, 3 water), then the extra surfaces' records"""
    C,GX,GY,N=d['C'],d['GX'],d['GY'],d['N']; has,m=d['has'],d['m']; wall=np.zeros((GX,GY),np.uint8)
    for k in range(8):
        nb=shift(has,DX[k],DY[k]); can=shift(m,DX[k],DY[k])>>OPP[k]&1; wall|=((has&nb&(can==0)).astype(np.uint8)<<k)
    kind=kinds(d); kind[kind==4]=1
    # extras: records per node that has links in from or to extras. slot j (1..) of a cell = the j-th extra there
    slot=np.zeros(len(d['excell']),int); seen=collections.Counter()
    for i,c in enumerate(d['excell'].tolist()): seen[c]+=1; slot[i]=seen[c]
    rec=collections.defaultdict(lambda: collections.defaultdict(int)); roof=set()
    if cover is not None:
        r=d['rep']; roof={c for c in set(d['excell'].tolist()) if r[c]>=0 and has.ravel()[c] and cover[r[c]]>0}
        for c in roof: rec[(c,0)]
    opn=set()
    for i,c in enumerate(d['excell'].tolist()):
        rec[(c,int(slot[i]))]
        if cover is not None and cover[d['exn'][i]]==0: opn.add((c,int(slot[i])))
    ce=np.concatenate([np.arange(N),d['excell']]); sl=np.concatenate([np.zeros(N,int),slot])
    for a,k,b in zip(d['la'].tolist(),d['lk'].tolist(),d['lb'].tolist()): rec[(int(ce[b]),int(sl[b]))][int(sl[a])]|=1<<OPP[k]
    by=collections.defaultdict(list)
    for (c,s),r in sorted(rec.items()): x,y=divmod(c,GY); by[(x//C,y//C)].append(((x%C)*C+y%C,s|(8 if s and (c,s) in opn else 0),sorted(r.items())))
    lowroof=collections.defaultdict(set)
    for c in roof: x,y=divmod(c,GY); lowroof[(x//C,y//C)].add((x%C)*C+y%C)
    out={}
    for i in range(0,GX,C):
        for j in range(0,GY,C):
            K=kind[i:i+C,j:j+C]; key=(i//C,j//C)
            if not K.any() and key not in by: continue
            kb=K
            x=b''.join(struct.pack('<HB',c,s|(8 if s==0 and c+0 in lowroof[key] else 0)|len(r)<<4)+b''.join(bytes((f,mk)) for f,mk in r) for c,s,r in by.get(key,()))
            out[key]=(wall[i:i+C,j:j+C].tobytes(),kb.tobytes(),x,K)
    return out,slot
def split(x):
    i=0; a=[];b=[];f=[];m=[]; last=0
    while i<len(x):
        c,s=struct.unpack_from('<HB',x,i); i+=3; n=s>>4; dl=c-last; last=c
        while dl>=255: a.append(255); dl-=255
        a.append(dl); b.append(s)
        for _ in range(n): f.append(x[i]); m.append(x[i+1]); i+=2
    return bytes(a),bytes(b),bytes(f),bytes(m)
def docks(d,g):
    """lift landings: [(cell node top/bottom pairs)]"""
    x0,y0,cs=d['meta'][4:7]; N,GX,GY=d['N'],d['GX'],d['GY']; out={}
    byc={}
    for i,c in enumerate(d['excell'].tolist()): byc.setdefault(c,[]).append(N+i)
    has=d['has'].ravel(); z=g['z']
    for q in places.wanted()['docks']:
        if q[1]!=d['c']: continue
        best=None; ci,cj=int((q[2]-x0)//cs),int((q[3]-y0)//cs)
        for r in range(0,6):
            for i in range(ci-r,ci+r+1):
                for j in range(cj-r,cj+r+1):
                    if max(abs(i-ci),abs(j-cj))!=r: continue
                    c=i*GY+j; ns=([c] if has[c] else [])+byc.get(c,[])
                    for n in ns:
                        rn=d['rep'][c] if n<N else d['exn'][n-N]
                        if rn<0: continue
                        dz=abs(float(z[rn])-q[4])
                        if dz<9:
                            k=(r,dz)
                            if best is None or k<best[0]: best=(k,n)
            if best: break
        out.setdefault(q[0] if isinstance(q[0],(str,int)) else str(q[0]),[]).append((q,best and best[1]))
    return out
RIDE=2047
def stands(c,d,g,slot):
    """which floor things stand on, where a square has more than one: gx, gy, where in the square (eighths), level"""
    a=dict(g); N0=places.Nodes(a); lab=np.load(work('l%d.npy'%c)); big=np.bincount(lab)[lab]>=BIG; N,GY=d['N'],d['GY']; at={}; byc={}
    for i,q in enumerate(d['excell'].tolist()): byc.setdefault(q,[]).append((int(slot[i]),int(d['exn'][i])))
    has=d['has'].ravel(); out=set(); miss=0
    for x,y,z in places.things(c):
        n=N0.of(x,y,z)
        if n is None or not big[n]: continue
        q=int(N0.cell[n]); l=([(0,int(d['rep'][q]))] if has[q] else [])+byc.get(q,[])
        if len(l)<2 and not (l and any((q+dx*GY+dy) in byc for dx in (-1,0,1) for dy in (-1,0,1))): continue
        k=min(l,key=lambda e:abs(float(a['z'][e[1]])-float(a['z'][n]))); 
        if abs(float(a['z'][k[1]])-float(a['z'][n]))>5: miss+=1; continue
        i,j=divmod(q,GY); f=lambda v,o,k: min(7,max(0,int(((v-o)/N0.cs-k)*8))); out.add((i,j,f(x,N0.x0,i)<<3|f(y,N0.y0,j),k[0]))
    town=places.intown(c)
    if town:
        near={(i,j) for i,j,_,_ in out}; n0=len(out)
        for q,l in byc.items():
            i,j=divmod(q,GY)
            if has[q] and (i,j) not in near and town(N0.x0+(i+.5)*N0.cs,N0.y0+(j+.5)*N0.cs): out.add((i,j,4<<3|4,0))
        print('  squares of a town over a cave',len(out)-n0)
    print('  things on floors',len(out),'on a floor not kept',miss); return b''.join(struct.pack('>HHBB',*e) for e in sorted(out))
def restand(c,out):
    """only what stands where, over again, in a file that is there"""
    d=prep(c,24); g=np.load(work('g%d.npz'%c)); T,slot=tiles(d,np.load(work('c%d.npy'%c))); s=open(out,encoding='latin-1').read()
    s,n=re.subn(r'(\tstands = ")[^"]*(",)',lambda m:m[1]+base64.b64encode(zlib.compress(stands(c,d,g,slot),9)).decode()+m[2],s); assert n==1
    open(out,'w',encoding='latin-1',newline='\n').write(s)
UP=3.0
def heights(C,nx,ny,T,H,ex):
    """how high every square and further floor lies, in steps of UP yards that start over at 256: a tile's squares, then its records in
    the order tiles() lays them. T: { tile: its records }, H: the yards of every square (nan: none), ex: { (square, level): yards }.
    A square you can't stand on repeats the one beside it (it squeezes better, and nobody asks)."""
    GY=ny*C; blob=[]; dr=[]; ok=~np.isnan(H); H=np.rint(np.where(ok,H,0)/UP).astype(np.int64)
    for i in range(nx):
        for j in range(ny):
            if (i,j) not in T: blob.append(b''); continue
            h,o=H[i*C:i*C+C,j*C:j*C+C].copy(),ok[i*C:i*C+C,j*C:j*C+C]
            for x in range(C):
                y=np.arange(C); at=np.maximum.accumulate(np.where(o[x],y,-1)); up=h[x-1] if x else np.full(C,h[o][0] if o.any() else 0); h[x]=np.where(at>=0,h[x][np.maximum(at,0)],up)
            m=[int(round(ex[((i*C+q//C)*GY+j*C+q%C,l)]/UP)) if l else int(h[q//C,q%C]) for q,l in T[i,j]]
            blob.append(zlib.compress((h&255).astype(np.uint8).tobytes()+bytes(v&255 for v in m),9))
    off=0
    for q in blob: dr.append(struct.pack('>I',off)[1:]+struct.pack('>H',len(q))); off+=len(q)
    assert off<1<<24; b=lambda s: base64.b64encode(s).decode(); print('  heights',off)
    return ['\tup = %r,'%UP,'\thdir = "%s",'%b(zlib.compress(b''.join(dr),9)),'\thigh = "%s",'%b(b''.join(blob))]
def floors(s,C,nx,ny):
    """a ground file that is there, floor by floor: walls and kinds (GX, GY), { (square, level): { from level: sides } }, { tile: [(square in it, level)] }"""
    un=lambda k: base64.b64decode(re.search(r'\t%s = "([^"]*)"'%k,s)[1]); dr=zlib.decompress(un('dir')); raw=un('tiles'); GX,GY=nx*C,ny*C
    wall,kind=np.zeros((GX,GY),np.uint8),np.zeros((GX,GY),np.uint8); rec={}; T={}
    for q in range(nx*ny):
        at,n=int.from_bytes(dr[q*7:q*7+3],'big'),int.from_bytes(dr[q*7+3:q*7+5],'big')
        if not n: continue
        i,j=divmod(q,ny); t=zlib.decompress(raw[at:at+n]); N=C*C; wall[i*C:i*C+C,j*C:j*C+C]=np.frombuffer(t[:N],np.uint8).reshape(C,C); kind[i*C:i*C+C,j*C:j*C+C]=np.frombuffer(t[N:2*N],np.uint8).reshape(C,C)
        cnt=struct.unpack_from('>H',t,2*N)[0]; p=2*N+2; c=0; cs=[]
        while len(cs)<cnt:
            c+=t[p]
            if t[p]<255: cs.append(c)
            p+=1
        hd=t[p:p+cnt]; p+=cnt; m=sum(v>>4 for v in hd); k=0; T[i,j]=[]
        for c,v in zip(cs,hd):
            rec[(i*C+c//C)*GY+j*C+c%C,v&7]={t[p+e]:t[p+m+e] for e in range(k,k+(v>>4))}; k+=v>>4; T[i,j].append((c,v&7))
    return wall,kind,rec,T
def reheight(c,out):
    """only the heights, over again (or for the first time), in a file that is there, whatever bake it came from. A floor this bake
    has just the same lies as high as there; any other is the spot of the full map in its square that fits the floors it leads to."""
    d=prep(c,24); g=np.load(work('g%d.npz'%c)); z=g['z']; T0,slot=tiles(d,np.load(work('c%d.npy'%c))); s=open(out,encoding='latin-1').read(); s=re.sub(r'\t(up|hdir|high) = [^\n]*\n','',s)
    C,GX,GY=d['C'],d['GX'],d['GY']; nx,ny=GX//C,GY//C; wall,kind,rec,T=floors(s,C,nx,ny); W0,K0=np.zeros_like(wall),np.zeros_like(kind); rec0={}
    for (i,j),(w,k,x,_) in T0.items():
        W0[i*C:i*C+C,j*C:j*C+C]=np.frombuffer(w,np.uint8).reshape(C,C); K0[i*C:i*C+C,j*C:j*C+C]=np.frombuffer(k,np.uint8).reshape(C,C); p=0
        while p<len(x):
            q,v=struct.unpack_from('<HB',x,p); p+=3; rec0[(i*C+q//C)*GY+j*C+q%C,v&7]={x[p+2*e]:x[p+2*e+1] for e in range(v>>4)}; p+=2*(v>>4)
    of=lambda r: (lambda o: [o[q].append((l,m)) for (q,l),m in r.items()] and o)(collections.defaultdict(list))
    mine,theirs=of(rec),of(rec0); same={q for q in mine.keys()|theirs.keys() if sorted(map(repr,mine.get(q,())))==sorted(map(repr,theirs.get(q,())))}
    r=d['rep']; H=np.full(GX*GY,np.nan); ok=(kind.ravel()>0)&(K0.ravel()>0)&(r>=0)&((wall==W0).ravel()); ok[[q for q in mine.keys()|theirs.keys() if q not in same]]=False; H[ok]=z[r[ok]]
    exn={(int(q),int(slot[i])):float(z[d['exn'][i]]) for i,q in enumerate(d['excell'].tolist())}; ex={(q,l):exn[q,l] for q,l in rec if l and q in same}
    todo={(int(q),0) for q in np.nonzero((kind.ravel()>0)&~ok)[0]}|{k for k in rec if k[1] and k not in ex}; n0=len(todo); NN=places.Nodes(dict(g)); at=lambda q,l: ex.get((q,l)) if l else None if np.isnan(H[q]) else float(H[q])
    def beside(q,l):
        """the floors that lead here or are led to from here, whose height is known"""
        x,y=divmod(q,GY)
        for k in range(8):
            a,b=x+DX[k],y+DY[k]
            if not (0<=a<GX and 0<=b<GY): continue
            v=a*GY+b
            if l==0 and kind[a,b] and not wall[x,y]>>k&1: yield at(v,0)
            for f,m in rec.get((q,l),{}).items():
                if m>>k&1: yield at(v,f)
            if l==0 and kind[a,b] and not wall[a,b]>>OPP[k]&1: yield at(v,0)
            for lv,m in mine.get(v,()):
                if m.get(l,0)>>OPP[k]&1: yield at(v,lv)
    while todo:                       # those with the most to go by first
        got=[]
        for q,l in todo:
            near=[h for h in beside(q,l) if h is not None]
            if near: got.append(((q,l),near))
        most=max((len(n) for _,n in got),default=0)
        if not most: break
        for (q,l),near in got:
            if len(near)<min(most,3): continue
            taken=[at(q,o) for o in range(8) if o!=l and at(q,o) is not None]; zs=[float(z[n]) for n in NN.at(q) if NN.val[n]>0]
            free=[h for h in zs if all(abs(h-t)>.01 for t in taken)] or zs or [sum(near)/len(near)]; h=min(free,key=lambda h: sum(abs(h-v) for v in near))
            if l: ex[q,l]=h
            else: H[q]=h
            todo.discard((q,l))
    for q,l in todo:                  # stands by itself: nothing leads there
        h=max([float(z[n]) for n in NN.at(q) if NN.val[n]>0],default=0.0)
        if l: ex[q,l]=h
        else: H[q]=h
    print('  floors',int((kind>0).sum())+sum(l>0 for _,l in rec),'told by what is beside them',n0-len(todo),'by themselves',len(todo))
    s=s.rstrip(); assert s.endswith('}'); open(out,'w',encoding='latin-1',newline='\n').write(s[:-1]+'\n'.join(heights(C,nx,ny,T,H.reshape(GX,GY),ex))+'\n}\n')
def build(c,out,S=200,SW=300,R=1700,slack=1.05,say=True):
    if c==1: slack=1.07
    t0=time.time(); d=prep(c,24); g=np.load(work('g%d.npz'%c)); C,GX,GY,N=d['C'],d['GX'],d['GY'],d['N']; cv=np.load(work('c%d.npy'%c)); T,slot=tiles(d,cv); w=Web(d); w.seen=set()
    lifts=[]; first=[]
    dk=[(q,n) for v in docks(d,g).values() for q,n in v]
    for q,n in dk:
        if n is None: print('  no landing for',q)
    bysite={}
    for q,n in dk:
        if n is not None: bysite.setdefault(q[5],[]).append((q,n))
    order={'Bottom':0,'Level 2':1,'Level 3':2,'Top':3}
    for site,l in bysite.items():
        l.sort(key=lambda a:order[a[0][6]]); names=sorted({a[0][6] for a in l},key=order.get)
        for a,b in zip(names,names[1:]):
            for q,n in l:
                if q[6]!=a: continue
                r=min((x for x in l if x[0][6]==b),key=lambda x:(x[0][2]-q[2])**2+(x[0][3]-q[3])**2)
                if n!=r[1]: lifts.append((n,r[1]))
                else: print('  same cell for',site,a,b)
    ports=[]                      # portals between two spots of one land (Rut'theran and Darnassus)
    a=dict(g); NN=places.Nodes(a); byc2={}
    for i,q in enumerate(d['excell'].tolist()): byc2.setdefault(q,[]).append(i)
    def node(x,y,z):
        n=NN.of(x,y,z,8); q=int(NN.cell[n]); l=([(q,int(d['rep'][q]))] if d['has'].ravel()[q] else [])+[(N+i,int(d['exn'][i])) for i in byc2.get(q,[])]
        return min(l,key=lambda e:abs(float(a['z'][e[1]])-float(a['z'][n])))[0]
    for q in places.portals(places.tab()):
        if q[3] is None and q[4]==c and q[8]==c: ports.append((node(*q[5:8]),node(*q[9:12]))); print('  portal',q[0],ports[-1])
    first=sorted({n for l in lifts+ports for n in l}); lm,e=w.web(S,SW,R,slack,first=first); add=0; hn,hc=w.hints(lm,e)
    # by tile, so a window finds its points at once
    ce=np.where(lm<N,lm,0); ce[lm>=N]=d['excell'][lm[lm>=N]-N]; px,py=ce//GY,ce%GY; sl=np.zeros(len(lm),int); sl[lm>=N]=slot[lm[lm>=N]-N]; ny=GY//C; nx=GX//C
    tk=(px//C)*ny+py//C; o=np.argsort(tk,kind='stable'); new=np.empty(len(o),int); new[o]=np.arange(len(o)); at={int(n):int(new[i]) for i,n in enumerate(lm)}; px,py,sl,tk=px[o],py[o],sl[o],tk[o]
    ea,eb,ec,ey=new[e[0]],new[e[1]],e[2],e[3]
    assert len(lm)<8192 and ec.max()<RIDE, (len(lm),ec.max())
    hcell=np.where(hn<N,hn,0); hcell[hn>=N]=d['excell'][hn[hn>=N]-N]; hl=np.zeros(len(hn),int); hl[hn>=N]=slot[hn[hn>=N]-N]
    ox=ce[e[0]]; dx=hcell//GY-ox//GY; dy=hcell%GY-ox%GY; assert abs(dx).max()<=20 and abs(dy).max()<=20 and hc.max()<2048 and hl.max()<8,(hc.max(),hl.max())
    hint=((dx+20)*41+dy+20)<<13|hl<<10|hc>>1
    print('  lines that end within the box',int((hn==lm[e[1]]).sum()),'of',len(hn),'level 0',int((hl==0).sum()))
    L=[(int(b),int(a),int(k),int(min(255,round(y/8))),int(h)) for a,b,k,y,h in zip(ea,eb,ec,ey,hint)]
    for a,b in lifts: L+=[(at[b],at[a],RIDE,8,0),(at[a],at[b],RIDE,8,0)]
    for a,b in ports: L+=[(at[b],at[a],RIDE,1,0)]
    L.sort(); start=np.zeros(len(lm)+1,int)
    for q in L: start[q[0]+1]+=1
    start=np.cumsum(start); assert start[-1]<65536
    lines=b''.join(struct.pack('>I',(a<<19)|(k<<8)|y)+struct.pack('>I',h)[1:] for b,a,k,y,h in L)
    pts=b''.join(struct.pack('>HHBB',int(x)*1,int(y),int(s),0)[:5]+struct.pack('>H',int(st)) for x,y,s,st in zip(px,py,sl,start))+struct.pack('>HHBH',0,0,0,int(start[-1]))
    blob=[]; off=0; dr=[]; npt=0; cnt=np.bincount(tk,minlength=nx*ny); ex=0
    for i in range(nx):
        for j in range(ny):
            t=T.get((i,j)); z=b''
            if t: z=zlib.compress(t[0]+t[1]+struct.pack('>H',len(split(t[2])[1]))+b''.join(split(t[2])),9)
            blob.append(z)
    for q,z in enumerate(blob): dr.append(struct.pack('>I',off)[1:]+struct.pack('>HH',len(z),npt)); off+=len(z); npt+=int(cnt[q])
    dr.append(struct.pack('>I',off)[1:]+struct.pack('>HH',0,npt)); assert off<1<<24
    x0,y0,cs=d['meta'][4:7]; b=lambda s: base64.b64encode(s).decode(); zz=lambda s: b(zlib.compress(s,9))
    f=['-- Made by questdb/tools/build_ground.py from Shortest Path Forever\'s walking maps (Cillian Berragan,','-- GPL-3.0-or-later; see THIRD_PARTY.md). Do not edit by hand. The ground of continent %d: where you can'%c,'-- walk, swim or not go at all, in squares of %.2f yards, and the ways between places. Read by Ground.lua.'%cs,
      'NakisRoadGround = NakisRoadGround or {}','NakisRoadGround[%d] = {'%c,'\tv = 1, side = %d, nx = %d, ny = %d, x0 = %r, y0 = %r, cs = %r,'%(C,nx,ny,float(x0),float(y0),float(cs)),
      '\tdir = "%s",'%zz(b''.join(dr)),'\tpts = "%s",'%zz(pts),'\tlines = "%s",'%zz(lines),'\tstands = "%s",'%zz(stands(c,d,g,slot)),'\ttiles = "%s",'%b(b''.join(blob)),'}','']
    open(out,'w',newline='\n').write('\n'.join(f))
    print(c,'points',len(lm),'lines',len(L),'joined',add,'lifts',len(lifts),'tiles',len(T),'raw',off,'file',os.path.getsize(out),'%.0fs'%(time.time()-t0),flush=True)
    return d,w,lm,e
