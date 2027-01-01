"""patch_ground.py PATCHES.json|none OUTDIR [c ...]: the shipped ground files with single squares and steps put right, and the web of far ways worked out again over them.
 Reads addon/NakisEmber_Ground*/Ground_<c>.lua of the addon GROUND_ADDON names (never writes there), writes OUTDIR/Ground_<c>.lua. A patch: {c, gx, gy, level: 0, what, from, to, why}
   what 'walls': the square's wall byte (bit k: the neighbour on side k cannot step into it), 'kind': 0 nothing 1 ground 2 road 3 water, 'height': yards (start over at 768)
   what 'sides': steps to or from the further floors (over and under level 0). gx, gy, level = the square and floor stepped INTO, 'floor' = the floor stepped FROM, from/to = its byte (bit k: the neighbour on side k, at that floor, may step in).
     Only bytes that are there can be changed (0 shuts them all); a link between two floors that has no byte yet needs a bake.
 Sides k: 0 +x, 1 -x, 2 +y, 3 -y, 4 +x+y, 5 +x-y, 6 -x+y, 7 -x-y (world x is north, y is west). A step a->b over side k is shut by bit BACK[k] = (1,0,3,2,7,6,5,4)[k] of b. Shut b->a too if nobody can go either way.
 KEEP=40 holds on to every way point there is, so far ways elsewhere stay as they are; PIECES=1 no new points on scraps of ground.
 Floors over and under the ground, who stands where, lifts and portals stay as they are."""
import sys,os,re,json,struct,zlib,base64,time,itertools
import here; os.environ.setdefault('GROUND_WORK',here.SC+'/ground')
import numpy as np
from ground2 import *
from ground import pack
from ground.web import Web
from ground.base import OPP
from route import extras
from scipy.sparse import csr_matrix
from scipy.sparse.csgraph import connected_components
from ground_land import path as shipped
RIDE=2047
class Pieces(Web):
    """way points only on ground that hangs together over 150 squares or more: a ledge you can only slide off needs none (the window you stand in shows the way off it)"""
    def pick(s,S,SW,first=(),seed=1):
        import ctypes as C
        from ground.web import lib,p
        big=np.bincount(s.d['lab'][s.d['lab']>=0]); ok=(s.d['lab']>=0)&(big[np.maximum(s.d['lab'],0)]>=150); rnd=np.random.default_rng(seed); h,wet,road,_=[x>0 for x in s.a]
        a=np.nonzero(h&road&ok[:s.N])[0]; b=np.nonzero(h&~road&~wet&ok[:s.N])[0]; c=np.nonzero(wet&ok[:s.N])[0]; e=np.arange(s.E)[ok[s.N:]]+s.N
        for x in (a,b,c,e): rnd.shuffle(x)
        o=np.concatenate([np.array(first,np.int64),a,b,e,c]).astype(np.int64); sz=np.full(len(o),S,np.int32); sz[len(first)+len(a)+len(b)+len(e):]=SW; out=np.empty(60000,np.int64)
        n=lib.w_pick(s.w,p(o),C.c_long(len(o)),len(first),p(sz),p(out),60000); return out[:n].copy()
def kept_(node,n,L,P,GY,N):
    """the way points there are, but for those within KEEP (40) squares of a patch, which are chosen anew (there is room for 8191 only)"""
    if not os.environ.get('KEEP'): return set()
    Q=np.array([(q['gx'],q['gy']) for q in P]); r=max(2,int(os.environ['KEEP'])); return {q for q in map(node,range(n)) if L[q]>=0 and (q>=N or not len(Q) or np.abs(Q-(q//GY,q%GY)).max(1).min()>r)}
def field(s,k): return base64.b64decode(re.search(r'\t%s = "([^"]*)"'%k,s)[1])
def patch(c,P,out,say=print,web=True):
    t0=time.time(); s=open(shipped(c),encoding='latin-1').read(); G=level0(c); S=G['S']; nx,ny=G['nx'],G['ny']; GX,GY=nx*S,ny*S; N=GX*GY; dr=zlib.decompress(field(s,'dir')); raw=field(s,'tiles'); hdr=zlib.decompress(field(s,'hdir')); high=field(s,'high'); up=float(re.search(r'\tup = ([\d.]+)',s)[1])
    kind,wall=G['kind'].copy(),G['wall'].copy(); hv={}
    for q in P:
        x,y=q['gx'],q['gy']
        if q['what']=='walls': assert wall[x,y]==q['from'],q; wall[x,y]=q['to']
        elif q['what']=='kind': assert kind[x,y]==q['from'],q; kind[x,y]=q['to']
        elif q['what']=='height': hv[x,y]=q['to']
        elif q['what']!='sides': raise ValueError(q)
    touched={(q['gx']//S,q['gy']//S) for q in P if q['what']!='height'}; rest={}; old={}
    for q in range(nx*ny):
        at,n=int.from_bytes(dr[q*7:q*7+3],'big'),int.from_bytes(dr[q*7+3:q*7+5],'big'); old[q]=raw[at:at+n]
        if n and (q//ny,q%ny) in touched: rest[q]=zlib.decompress(old[q])[2*S*S:]
    cell,level,lk=extras(c); no_={(int(a),int(b)):N+i for i,(a,b) in enumerate(zip(cell,level))}; cut,more=set(),[]
    for p in P:
        if p['what']!='sides': continue
        x,y,l,f=p['gx'],p['gy'],p['level'],p['floor']; assert l or f,'level 0 to level 0 is a wall byte'; q=(x//S)*ny+y//S; t=bytearray(rest[q]); at=side_at(t,(x%S)*S+y%S,l,f); assert t[at]==p['from'],(p,t[at]); t[at]=p['to']; rest[q]=bytes(t); b=no_[x*GY+y,l] if l else x*GY+y
        for k in range(8):
            u=(x+DX[k])*GY+y+DY[k]; a=no_.get((u,f)) if f else u
            if p['from']>>k&1 and not p['to']>>k&1: cut.add((a,b))
            elif p['to']>>k&1 and not p['from']>>k&1: assert a is not None and (f or kind[x+DX[k],y+DY[k]]),p; more.append((a,int(BACK[k]),b))
    if cut: lk=lk[[(int(a),int(b)) not in cut for a,_,b in lk]]
    if more: lk=np.concatenate([lk,np.array(more,lk.dtype)])
    blob=[]
    for q in range(nx*ny):
        i,j=divmod(q,ny)
        if q in rest: a=slice(i*S,i*S+S),slice(j*S,j*S+S); blob.append(zlib.compress(wall[a].tobytes()+kind[a].tobytes()+rest[q],9))
        else: assert (i,j) not in touched,'a new tile'; blob.append(old[q])
    # the web over it: the same points and lines the build makes
    allow=allowed(kind,wall); E=len(cell); has=kind>0; wet=kind==3; road=kind==2; tight=np.zeros((GX,GY),bool)
    for k in range(8): nb=shift(has,DX[k],DY[k]); tight|=~nb; tight|=nb&((shift(allow,DX[k],DY[k])>>OPP[k]&1)==0)
    tight&=has&~wet&~road; A=[lk[:,0].astype(np.int64)]; B=[lk[:,2].astype(np.int64)]
    for k in range(8): i=np.nonzero((allow>>k&1).ravel())[0]; A.append(i); B.append(i+DX[k]*GY+DY[k])
    A,B=np.concatenate(A),np.concatenate(B); _,L=connected_components(csr_matrix((np.ones(len(A),np.int8),(A,B)),shape=(N+E,)*2),directed=True,connection='strong'); L[:N][~has.ravel()]=-1
    pt=zlib.decompress(field(s,'pts')); ln=zlib.decompress(field(s,'lines')); np_=len(pt)//7-1; node=lambda i:(lambda x,y,l: (x*GY+y) if not l else no[x*GY+y,l])(*struct.unpack_from('>HHB',pt,i*7)); no={(int(a),int(b)):N+i for i,(a,b) in enumerate(zip(cell,level))}; st=[struct.unpack_from('>H',pt,i*7+5)[0] for i in range(np_+1)]; rides=[]
    for b in range(np_):
        for o in range(st[b],st[b+1]):
            v=struct.unpack_from('>I',ln,o*7)[0]
            if (v>>8)&2047==RIDE: rides.append((node(v>>19),node(b),v&255))
    new=s
    if web:
        d=dict(c=c,C=S,GX=GX,GY=GY,N=N,has=has,wet=wet,road=road,tight=tight,m=allow,excell=cell.astype(np.int64),la=lk[:,0].astype(np.int64),lk=lk[:,1].astype(int),lb=lk[:,2].astype(np.int64),lab=L,meta=np.array([S,ny,GX,GY,G['x0'],G['y0'],G['cs']])); w=(Pieces if len(P)>5000 or os.environ.get('PIECES') else Web)(d); w.seen=set(); slack=1.07 if c==1 else 1.05
        lm,e=w.web(200,300,1700,slack,first=sorted({n for r in rides for n in r[:2]}|kept_(node,np_,L,P,GY,N)),say=False); hn,hc=w.hints(lm,e)
        ce=np.where(lm<N,lm,0); ce[lm>=N]=cell[lm[lm>=N]-N]; px,py=ce//GY,ce%GY; sl=np.zeros(len(lm),int); sl[lm>=N]=level[lm[lm>=N]-N]; tk=(px//S)*ny+py//S; o=np.argsort(tk,kind='stable'); nw=np.empty(len(o),int); nw[o]=np.arange(len(o)); at={int(n):int(nw[i]) for i,n in enumerate(lm)}; px,py,sl,tk=px[o],py[o],sl[o],tk[o]; ea,eb,ec,ey=nw[e[0]],nw[e[1]],e[2],e[3]; assert len(lm)<8192 and ec.max()<RIDE,(len(lm),ec.max())
        hcell=np.where(hn<N,hn,0); hcell[hn>=N]=cell[hn[hn>=N]-N]; hl=np.zeros(len(hn),int); hl[hn>=N]=level[hn[hn>=N]-N]; ox=ce[e[0]]; dx=hcell//GY-ox//GY; dy=hcell%GY-ox%GY; hint=((dx+20)*41+dy+20)<<13|hl<<10|hc>>1
        Ls=[(int(b),int(a),int(k),int(min(255,round(y/8))),int(h)) for a,b,k,y,h in zip(ea,eb,ec,ey,hint)]+[(at[b],at[a],RIDE,y,0) for a,b,y in rides]; Ls.sort(); start=np.zeros(len(lm)+1,int)
        for q in Ls: start[q[0]+1]+=1
        start=np.cumsum(start); assert start[-1]<65536; lines=b''.join(struct.pack('>I',(a<<19)|(k<<8)|y)+struct.pack('>I',h)[1:] for b,a,k,y,h in Ls); pts=b''.join(struct.pack('>HHB',int(x),int(y),int(q))+struct.pack('>H',int(v)) for x,y,q,v in zip(px,py,sl,start))+struct.pack('>HHBH',0,0,0,int(start[-1])); cnt=np.bincount(tk,minlength=nx*ny)
    else: pts,lines=pt,ln; cnt=np.array([int.from_bytes(dr[q*7+12:q*7+14],'big')-int.from_bytes(dr[q*7+5:q*7+7],'big') for q in range(nx*ny)])
    off=npt=0; D=[]
    for q,z in enumerate(blob): D.append(struct.pack('>I',off)[1:]+struct.pack('>HH',len(z),npt)); off+=len(z); npt+=int(cnt[q])
    D.append(struct.pack('>I',off)[1:]+struct.pack('>HH',0,npt)); assert off<1<<24
    zz=lambda b:base64.b64encode(zlib.compress(b,9)).decode(); put=lambda k,v:re.sub(r'(\t%s = ")[^"]*(",)'%k,lambda m:m[1]+v+m[2],new,count=1)
    new=put('dir',zz(b''.join(D))); new=put('pts',zz(pts)); new=put('lines',zz(lines)); new=put('tiles',base64.b64encode(b''.join(blob)).decode())
    if hv:
        by={}
        for (x,y),v in hv.items(): by.setdefault((x//S)*ny+y//S,[]).append(((x%S)*S+y%S,v))
        hb=[]
        for q in range(nx*ny):
            a,n=int.from_bytes(hdr[q*5:q*5+3],'big'),int.from_bytes(hdr[q*5+3:q*5+5],'big'); b=high[a:a+n]
            if q in by:
                v=bytearray(zlib.decompress(b)); t=rest.get(q) or zlib.decompress(old[q])[2*S*S:]; recs=records(t)
                for i,z in by[q]:
                    v[i]=int(round(z/up))&255
                    for r,(cc,l) in enumerate(recs):
                        if cc==i and not l: v[S*S+r]=v[i]
                b=zlib.compress(bytes(v),9)
            hb.append(b)
        off=0; D=[]
        for b in hb: D.append(struct.pack('>I',off)[1:]+struct.pack('>H',len(b))); off+=len(b)
        assert off<1<<24; new=put('hdir',zz(b''.join(D))); new=put('high',base64.b64encode(b''.join(hb)).decode())
    os.makedirs(out,exist_ok=True); f=out+'/Ground_%d.lua'%c; open(f,'w',encoding='latin-1',newline='\n').write(new); say(c,'patches',len(P),'tiles redone',len(rest),'points',npt,'lines',len(lines)//7,'(were',np_,len(ln)//7,') size',os.path.getsize(f),'was',os.path.getsize(shipped(c)),'%.0fs'%(time.time()-t0),flush=True)
def records(t):
    n=struct.unpack_from('>H',t,0)[0]; p=2; c=0; cs=[]
    while len(cs)<n:
        c+=t[p]
        if t[p]<255: cs.append(c)
        p+=1
    return [(q,v&7) for q,v in zip(cs,t[p:p+n])]
def side_at(t,c,l,f):
    """where in a tile's records the byte lies: into square c at floor l, from floor f"""
    recs=records(t); n=len(recs); p=2; k=0
    while k<n: k+=t[p]<255; p+=1
    heads=t[p:p+n]; p+=n; marks=sum(v>>4 for v in heads); i=0
    for (cc,_),v in zip(recs,heads):
        if cc==c and v&7==l:
            for j in range(i,i+(v>>4)):
                if t[p+j]==f: return p+marks+j
        i+=v>>4
    raise KeyError('no link from floor %d into floor %d of this square'%(f,l))
if __name__=='__main__':
    P=[] if sys.argv[1]=='none' else json.load(open(sys.argv[1]))
    for c in map(int,sys.argv[3:] or (2991,0,1)): patch(c,[q for q in P if q['c']==c],sys.argv[2])
