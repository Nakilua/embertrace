"""doors4.py prep: how big the open land is that each square of the walking map belongs to, with the buildings' own squares taken out -> r/cover35.pkl, r/parts35.pkl
find(...) (called by shutsides.py for every placed building): its doors, each a straight line on the very border between a piece and the open land:
  (piece, x, y, z of its middle, direction out, half its width, (gx, gy, level) of the square before it or None (no way to any), x, y of the spot in it, how many half yards touch, size of that land, could one walk there straight)"""
import sys,os,math,pickle,collections,time
import here
import numpy as np, world, casc
lib=world.lib; p=world.p; SC=casc.SC; SPLIT=9.0
_parts={}
def prep():
    import doors3; from ground_land import Land
    t0=time.time(); cov=doors3.cover(); pickle.dump(cov,open(SC+'/r/cover35.pkl','wb')); out={}
    from ground2 import level0
    from route import extras
    for c in (0,1,2991):
        f=doors3.parts(c,cov[c]); G=level0(c); GX,GY=G['kind'].shape; land=Land.get(c); base=np.zeros((GX,GY),np.int32); ex={}
        for gx,gy in zip(*[a.tolist() for a in np.nonzero(G['kind']>0)]): base[gx,gy]=f(gx,gy,0)
        cell,level,_=extras(c)
        for a,b in zip(cell.tolist(),level.tolist()): ex[a*8+b]=f(a//GY,a%GY,b)
        out[c]=(base,ex,GY); print(c,'parts',round(time.time()-t0),'s',flush=True)
    pickle.dump(out,open(SC+'/r/parts35.pkl','wb'))
def size(c,gx,gy,l):
    if not _parts: _parts.update(pickle.load(open(SC+'/r/parts35.pkl','rb')))
    base,ex,GY=_parts[c]
    if l: return ex.get((gx*GY+gy)*8+l,0)
    return int(base[gx,gy]) if 0<=gx<base.shape[0] and 0<=gy<base.shape[1] else 0
def lines(C,cut):
    """the lines a piece can end at: (x1, y1, x2, y2, normal out) for each side, and where the land comes up through it (last)"""
    m=C[:,:2].mean(0); out=[]
    for k in range(len(C)):
        a,b=C[k,:2],C[(k+1)%len(C),:2]; d=b-a; l=math.hypot(*d)
        if l<1e-6: continue
        n=np.array([d[1],-d[0]])/l
        if n@(m-a)>0: n=-n
        out.append((a[0],a[1],b[0],b[1],n[0],n[1]))
    if cut:
        a=cut[2]*math.pi/64; u,v=math.cos(a),math.sin(a); o=cut[3]; P=[]
        for k in range(len(C)):
            q,r=C[k,:2],C[(k+1)%len(C),:2]; e,f=q[0]*u+q[1]*v-o,r[0]*u+r[1]*v-o
            if (e>0)!=(f>0): t=e/(e-f); P.append((q[0]+t*(r[0]-q[0]),q[1]+t*(r[1]-q[1])))
        if len(P)==2: out.append((*P[0],*P[1],u,v))
    return out
def runs(L,M,D,Z,gap=1.35):
    """the squares M (x, y; one steps out of the piece there, towards D) told to the lines they lie on, and cut into stretches -> [(x1,y1,x2,y2,nx,ny,z,count,index of the middle one)]"""
    A=np.array(L); d=A[:,2:4]-A[:,:2]; l2=(d**2).sum(1); T=((M[:,None,0]-A[None,:,0])*d[None,:,0]+(M[:,None,1]-A[None,:,1])*d[None,:,1])/l2[None]; Tc=np.clip(T,0,1)
    px=A[None,:,0]+Tc*d[None,:,0]-M[:,None,0]; py=A[None,:,1]+Tc*d[None,:,1]-M[:,None,1]; far=np.sqrt(px**2+py**2); s=far+0.7*(1-(D[:,None,0]*A[None,:,4]+D[:,None,1]*A[None,:,5])); w=s.argmin(1); out=[]; left=[]
    for k in range(len(L)):
        i=np.nonzero(w==k)[0]
        if not len(i): continue
        j=i[far[i,k]>4]; left+=j.tolist(); i=i[far[i,k]<=4]
        if not len(i): continue
        l=math.sqrt(l2[k]); t=T[i,k]*l; o=np.argsort(t); i=i[o]; t=t[o]; cut=np.nonzero(np.diff(t)>gap)[0]+1
        for g in np.split(np.arange(len(i)),cut):
            z=Z[i[g]]; h=np.nonzero(np.abs(np.diff(z))>1.5)[0]+1          # (two floors over each other, on one line)
            for gg in np.split(g,h) if len(h) else [g]:
                a,b=max(0,t[gg[0]]-.25),min(l,t[gg[-1]]+.25)
                if b-a<0.3: m=min(max((a+b)/2,0.15),l-0.15) if l>0.3 else l/2; a,b=max(0,m-.15),min(l,m+.15)
                u=(A[k,2:4]-A[k,:2])/l; e=A[k,:2]+a*u; f=A[k,:2]+b*u; mid=(t[gg]-(a+b)/2); out.append([e[0],e[1],f[0],f[1],A[k,4],A[k,5],float(np.median(Z[i[gg]])),len(gg),int(i[gg[np.abs(mid).argmin()]]),k==len(L)-1])
    return out,left
def join(S,most=SPLIT):
    """stretches that go on in one line over several pieces, as one -> the same rows with the piece in front"""
    S=[list(s) for s in S]; n=len(S)
    def turn(s):          # left end first, seen from inside looking out
        q=s[1:]; x1,y1,x2,y2,nx,ny=q[:6]
        if (x1-x2)*(-ny)+(y1-y2)*nx<0: s[1:5]=[x2,y2,x1,y1]
        return s
    S=[turn(s) for s in S]; G=collections.defaultdict(list)
    for i,s in enumerate(S): G[int(s[1]//4),int(s[2]//4)].append(i)
    dead=set(); big=True
    while big:
        big=False
        for i in range(n):
            if i in dead: continue
            s=S[i]; x,y=s[3],s[4]; best=None          # its right end against the left end of others
            for a in (-1,0,1):
                for b in (-1,0,1):
                    for j in G.get((int(x//4)+a,int(y//4)+b),()):
                        if j==i or j in dead: continue
                        r=S[j]; d=math.hypot(r[1]-x,r[2]-y)
                        if d<0.9 and abs(r[7]-s[7])<1.2 and r[5]*s[5]+r[6]*s[6]>0.97 and math.hypot(r[3]-s[1],r[4]-s[2])<=most and r[-2]==s[-2] and (best is None or d<best[0]): best=(d,j)
            if best:
                r=S[best[1]]; ls=math.hypot(s[3]-s[1],s[4]-s[2]); lr=math.hypot(r[3]-r[1],r[4]-r[2]); q=s if ls>=lr else r; nx,ny=s[5]*ls+r[5]*lr,s[6]*ls+r[6]*lr; l=math.hypot(nx,ny) or 1
                dx,dy=r[3]-s[1],r[4]-s[2]; m=math.hypot(dx,dy) or 1; nn=(-dy/m,dx/m)
                if nn[0]*nx+nn[1]*ny<0: nn=(-nn[0],-nn[1])
                S[i]=[q[0],s[1],s[2],r[3],r[4],nn[0],nn[1],(s[7]*ls+r[7]*lr)/((ls+lr) or 1),s[8]+r[8],q[9],q[10],q[11],q[12]]; dead.add(best[1]); big=True
    return [s for i,s in enumerate(S) if i not in dead]
FARS=(3.5,3,4,2.5,5,2,6,1.5,7,8,9,10,11,12,13,14)
def outer(W,land,c,x,y,z,nx,ny,g,lab):
    """the best square of the open land before a door, and the spot in it -> (square, x, y, size, walked there straight), or None: from the sill one gets to none on foot, or only back
    through the building. The square counts by its middle too: a spot in the corner behind a fence is no way to the rest of it."""
    d0=math.atan2(ny,nx); w=256*land.up; L=[]
    for a in (0,15,-15,30,-30,45,-45,65,-65):
        d=d0+math.radians(a)
        for far in FARS:
            px,py=x+far*math.cos(d),y+far*math.sin(d); gx,gy=land.square(px,py)
            for l in land.levels(gx,gy):
                n=size(c,gx,gy,l)
                if not n: continue
                h=land.height(gx,gy,l)
                if h is None: continue
                dz=abs((h-z+w/2)%w-w/2)
                if dz>4.5+0.5*far: continue
                L.append((far+abs(a)*0.06+(0 if far>=2.5 else 1.5)+max(0,dz-1)*0.25+(9 if n<150 else 0)+(6 if n<20 else 0),far,px,py,(gx,gy,l),n,h))
    if not L: return None
    L.sort(key=lambda e:e[0]); L=L[:120]; m=len(L); Q=np.array([(px,py,h) for _,_,px,py,_,_,h in L]+[(*land.middle(*u[:2]),h) for _,_,_,_,u,_,h in L],float); o=np.zeros(2*m)
    lib.w_near(W.h,g,p(lab),4.0,34.0,m,p(Q),float(w),5.0,0.36,p(o)); lib.w_near(W.h,g,p(lab),4.0,34.0,m,p(np.ascontiguousarray(Q[m:])),float(w),5.0,3.0,p(o[m:])); best=None
    for (s,far,px,py,u,n,h),way,mid in zip(L,o[:m].tolist(),o[m:].tolist()):
        if best and s>=best[0]: break
        if way>1.5*far+8: continue          # (no way, or a long one round: this is not before the door)
        x1,y1,f1,_,fell=W.run(x+nx*0.6,y+ny*0.6,g,px,py,far+3.0,False); end=W.info(f1); good=math.hypot(x1-px,y1-py)<0.9 and abs((end[2]-h+w/2)%w-w/2)<5; t=s+(0 if good else 4+0.5*max(0,way-far))+(0 if mid<1e8 else 12)
        if best is None or t<best[0]: best=(t,u,px,py,n,good)
    return best and best[1:]
def find(W,c,lab,ok,z,tag,X,Y,own,Bs,bury,land):
    """-> {building: doors}"""
    n=len(z); l2=np.zeros(n,np.int32); lib.w_spread(W.h,p(lab),p(ok),6.0,p(l2)); lab=l2; comp=np.zeros(n,np.int32); sz=np.zeros(n,np.int32); edge=np.zeros(n,np.uint8); nc=lib.w_comps(W.h,p(lab),p(ok),p(comp),n,p(sz),p(edge)); sz=sz[:nc]; edge=edge[:nc]; R=collections.defaultdict(list); st=collections.Counter()
    if not nc: return R,st
    # (an isle is no open land: a roof, the top of a wall. Water is: Stormwind's moat is three quarters of it, and a stair comes up there. But a well or a canal under a roof leads nowhere)
    soil=np.bincount(comp[tag==0],minlength=nc+1)[1:nc+1]; damp=soil+np.bincount(comp[tag==-1],minlength=nc+1)[1:nc+1]; isle=(edge==0)&(damp<0.3*np.maximum(sz,1)); wet=(edge==0)&~isle&(soil<0.3*np.maximum(sz,1)); counts=((edge>0)|((sz>=80)&~isle)).astype(np.uint8); cap=600000; out=np.zeros((cap,4),np.int32); m=lib.w_contacts(W.h,p(lab),p(ok),p(comp),p(np.ascontiguousarray(counts)),p(out),cap); out=out[:min(m,cap)]; own_=tag[out[:,2]]>1; st['touching a building that has no map']+=int(own_.sum()); out=out[~own_]
    if not len(out): return R,st
    o=np.lexsort((out[:,3],out[:,0])); out=out[o]; key=out[:,0].astype(np.int64)*1000000+out[:,3]; F,G_=out[:,1],out[:,2]; MX,MY=(X[F]+X[G_])/2,(Y[F]+Y[G_])/2; D=np.stack([X[G_]-X[F],Y[G_]-Y[F]],1)*2; ZZ=z[F].astype(float); S=collections.defaultdict(list)
    for g in np.split(np.arange(len(out)),np.nonzero(np.diff(key))[0]+1):
        a=int(out[g[0],0]); k,q=own[a]; L=lines(Bs[k].poly[q],bury.get(a)); st['touching']+=len(g)
        r,left=runs(L,np.stack([MX[g],MY[g]],1),D[g],ZZ[g]); st['touching, but on no line']+=len(left)
        for e in r: S[k].append([q,*e[:8],int(g[e[8]]),bool(e[9] and bury.get(a)),int(out[g[0],3]),0])
    for k,l in S.items():
        st['stretches']+=len(l); l=join(l); st['joined']+=len(l); good=[s for s in l if s[8]>=2]
        for s in l:
            q,x1,y1,x2,y2,nx,ny,zz,cnt,at=s[:10]; ln=math.hypot(x2-x1,y2-y1)
            if cnt<2 and any(math.hypot((t[1]+t[3]-x1-x2)/2,(t[2]+t[4]-y1-y2)/2)<7 and t[-2]==s[-2] for t in good): st['one half yard, beside a better one']+=1; continue
            parts=max(1,math.ceil(ln/SPLIT))
            for h in range(parts):
                t=(h+.5)/parts; x,y=x1+t*(x2-x1),y1+t*(y2-y1); a0=int(np.abs(MX-x).__add__(np.abs(MY-y)).__add__(np.abs(ZZ-zz)*2).argmin()) if parts>1 else at; zq=float(z[F[a0]]); b=outer(W,land,c,x,y,float(z[G_[a0]]),nx,ny,int(G_[a0]),lab)
                if (b is None or b[3]<20) and wet[comp[G_[a0]]-1]: st['only water']+=1; continue
                st['doors']+=1; st['with a square']+=b is not None; st['walked there']+=bool(b and b[4]); st['small land']+=bool(b and b[3]<150)
                R[k].append((q,round(x,3),round(y,3),round(zq,2),math.atan2(ny,nx),ln/parts/2,b and b[0],b and round(b[1],3),b and round(b[2],3),cnt,b[3] if b else 0,bool(b and b[4])))
    return R,st
if __name__=='__main__': prep()
