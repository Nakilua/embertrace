"""leaps.py part of [seconds]: where one can jump off a building into the water: the edge of a jetty, a harbour wall, a low bridge, open (no rail in the
way), deep water below it at most FALL yards down. Down only, nobody climbs up there. Everybody who knows the harbour goes that way; the
addon's jetties ended at their last plank. Goes on where it stopped. -> r/leaps35/<job>.pkl: {(c, uid): [a door as in doors35.pkl]}"""
import sys,os,math,pickle,time,traceback,collections; import here
import numpy as np, world, casc, shutsides as SH, meshcheck as MC, mesh, doors4
from ground_land import Land
OUTD=casc.SC+'/r/leaps35'; FALL=9.0; LEAST=1.0; SPLIT=9.0; APART=6.0; FARS=(4,3.5,5,3,6,7,8)
def job(c,box,L):
    W=world.region(c,*box); off,z,ce,tag=W.every(); n=len(z); land=Land.get(c); R=collections.defaultdict(list); N=collections.Counter()
    if not n or not (tag==-1).any(): return R,N
    ny=W.ny; cell=np.repeat(np.arange(W.nx*W.ny),np.diff(off)); wet=np.zeros(W.nx*ny,bool); wet[cell[tag==-1]]=True; ok=SH.reachable(W,c,box)
    swims=lambda x,y:0<=int((x-W.x0)*2)<W.nx and 0<=int((y-W.y0)*2)<ny and wet[int((x-W.x0)*2)*ny+int((y-W.y0)*2)]
    for v in L:
        B=MC.Placed(v[0],v[1]); A=mesh.kinds()[v[2]]['A']; D=[]
        for q,C in enumerate(B.poly):
            if A[q]==4: continue
            m=C[:,:2].mean(0)
            for k,nb in enumerate(B.k['N'][q]):
                if nb>=0: continue
                a,b=C[k],C[(k+1)%len(C)]; l=math.hypot(b[0]-a[0],b[1]-a[1])
                if l<LEAST: continue
                u=((b[0]-a[0])/l,(b[1]-a[1])/l); nx,ny_=u[1],-u[0]
                if nx*(m[0]-a[0])+ny_*(m[1]-a[1])>0: nx,ny_=-nx,-ny_
                T=np.arange(0.25,l,0.5); good=[]
                for t in T:
                    x,y,zz=a[0]+t*u[0],a[1]+t*u[1],a[2]+t/l*(b[2]-a[2]); e=None
                    if swims(x+3*nx,y+3*ny_):
                        f=W.at(x-.6*nx,y-.6*ny_,zz,1.0)
                        if f>=0 and ok[f] and W.info(f)[4]!=-1:
                            x1,y1,g,_,fell=W.run(x-.6*nx,y-.6*ny_,f,x+3*nx,y+3*ny_,3.6,True); i=W.info(g)
                            if fell>1.6 and i[4]==-1 and zz-i[2]<=FALL and math.hypot(x1-x-3*nx,y1-y-3*ny_)<0.8: e=(x,y,zz,i[2],g)
                    good.append(e)
                i=0
                while i<len(good):
                    j=i
                    while good[i] and j+1<len(good) and good[j+1]: j+=1
                    if good[i] and (j-i+1)*.5>=LEAST:
                        parts=max(1,math.ceil((j-i+1)*.5/SPLIT))
                        for h in range(parts):
                            e=good[i+int((h+.5)/parts*(j-i+1))]; D.append((q,*e[:4],math.atan2(ny_,nx),(j-i+1)*.25/parts)); N['stretches']+=1
                    i=j+1
        kept=[]
        for q,x,y,zz,zw,d,half in sorted(D,key=lambda e:-e[6]):
            if any(math.hypot(r[1]-x,r[2]-y)<APART and abs(r[3]-zz)<2 and math.cos(r[4]-d)>0.5 for r in kept): continue
            w=256*land.up; best=None; f=W.at(x-.6*math.cos(d),y-.6*math.sin(d),zz,1.0)
            for far in FARS:
                px,py=x+far*math.cos(d),y+far*math.sin(d); x1,y1,g,_,fell=W.run(x-.6*math.cos(d),y-.6*math.sin(d),f,px,py,far+.6,True)
                if math.hypot(x1-px,y1-py)>0.8 or W.info(g)[4]!=-1: continue
                gx,gy=land.square(px,py)
                for l in land.levels(gx,gy):
                    hh=land.height(gx,gy,l)
                    if hh is not None and abs((hh-zw+w/2)%w-w/2)<=5 and doors4.size(c,gx,gy,l)>=150: best=(gx,gy,l); break
                if best: break
            if not best: N['no water known there']+=1; continue
            kept.append((q,round(x,3),round(y,3),round(zz,2),d,half,best,round(px,3),round(py,3),int(half*4),doors4.size(c,*best),True))
        if kept: R[c,v[1]]=kept; N['leaps']+=len(kept)
    return R,N
if __name__=='__main__':
    part,of=int(sys.argv[1]),int(sys.argv[2]); lim=float(sys.argv[3]) if len(sys.argv)>3 else 1e9; only=sys.argv[4:] and int(sys.argv[4]); os.makedirs(OUTD,exist_ok=True); t0=time.time(); J=[(j,a) for j,a in enumerate(SH.jobs()) if a[2] and (not only or any(v[1]==only for v in a[2]))]; N=collections.Counter(); n=0
    for j,(c,box,L) in J[part::of]:
        f=OUTD+'/%d.pkl'%j
        if os.path.exists(f): continue
        if time.time()-t0>lim: print('more to do'); break
        try: r,m=job(c,box,L)
        except Exception: traceback.print_exc(); continue
        pickle.dump(dict(r),open(f+'.part','wb')); os.replace(f+'.part',f); N.update(m); n+=1
        if len(world._ground)>60: world._ground.clear(); world._obj.clear()
        if len(world._m2)>3000: world._m2.clear()
        if len(world._wmo)>120: world._wmo.clear()
    print(part,'jobs',n,round(time.time()-t0),'s',dict(N),flush=True)
