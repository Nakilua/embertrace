"""solid.py part of: is there open land (a floor people reach that is no building's) over or under the pieces of each building? -> r/solid35/<job>.pkl {(c, uid): {polygon: (half-yard cells of it, those with open land over or under)}}"""
import sys,os,time,traceback,pickle
import here
import numpy as np, world, casc, places as PL
from ground_land import Land
lib=world.lib; p=world.p; OUTD=casc.SC+'/r/solid35'
def job(c,box,L,grow=1.0,tol=1.3):
    W=world.region(c,*box); off,z,ce,tag=W.every(); n=len(z); land=Land.get(c)
    if not n: return None
    ny=W.ny; cell=np.repeat(np.arange(W.nx*W.ny),np.diff(off)); ci,cj=cell//ny,cell%ny; X=W.x0+(ci+.5)*.5; Y=W.y0+(cj+.5)*.5
    rim=((ci<2)|(cj<2)|(ci>=W.nx-2)|(cj>=W.ny-2))&(tag<=0); seeds=np.nonzero(rim)[0]; gx=((X[seeds]-land.x0)//land.cs).astype(int); gy=((Y[seeds]-land.y0)//land.cs).astype(int); mem={}
    def known(a,b):
        if (a,b) not in mem: mem[a,b]=bool(land.levels(a,b))
        return mem[a,b]
    seeds=seeds[np.array([known(a,b) for a,b in zip(gx,gy)],bool)] if len(seeds) else seeds
    S=PL.spawns()[c]; S=S[(S[:,0]>box[0])&(S[:,0]<box[2])&(S[:,1]>box[1])&(S[:,1]<box[3])]; f=W.many(S,2.0) if len(S) else np.zeros(0,np.int32); seeds=np.concatenate([seeds.astype(np.int32),f[f>=0].astype(np.int32)])
    ok=W.reach(seeds); V=[];st=[0];ix=[];own=[]; base=0
    for k,v in enumerate(L):
        Q=PL.corners(v); V.append(Q)
        for q,cs in enumerate(PL.kind(v[2])[1]): ix+=[base+a for a in cs]; st.append(len(ix)); own.append((k,q))
        base+=len(Q)
    V=np.ascontiguousarray(np.concatenate(V)); st=np.array(st,np.int32); ix=np.array(ix,np.int32); lab=np.zeros(n,np.int32); lib.w_label(W.h,len(own),p(st),p(ix),p(V),grow,tol,p(lab))
    has=np.zeros(len(own),np.int32); al=np.zeros(len(own),np.int32); lib.w_covered(W.h,p(lab),p(ok),p(has),p(al)); good=has>=np.maximum(4,0.15*al)
    piece=(lab>0)&good[np.maximum(lab,1)-1]&(ok>0); out=(~((lab>0)&good[np.maximum(lab,1)-1]))&(ok>0)
    # open land in the cell itself or right beside it (not a step of the piece itself: a yard and a half over or under)
    lo=np.full(W.nx*W.ny,1e9); hi=np.full(W.nx*W.ny,-1e9); np.minimum.at(lo,cell[out],z[out]); np.maximum.at(hi,cell[out],z[out])
    m=piece; far=np.maximum(hi[cell]-z,z-lo[cell]); far=np.where(lo[cell]>1e8,0,far); same=(hi[cell]>-1e8)
    k=lab[m]-1; tot=np.bincount(k,minlength=len(own)); op=np.bincount(k,(same[m]&(far[m]>1.5)),minlength=len(own)); near=np.bincount(k,(same[m]&(far[m]<=1.5)),minlength=len(own)); r={}
    for j in np.nonzero(tot)[0].tolist():
        kk,q=own[j]; v=L[kk]; r.setdefault((v[0],v[1]),{})[q]=(int(tot[j]),int(op[j]),int(near[j]))
    return r
if __name__=='__main__':
    part,of=int(sys.argv[1]),int(sys.argv[2]); os.makedirs(OUTD,exist_ok=True); J=list(enumerate(PL.jobs())); J.sort(key=lambda a:(a[1][1][2]-a[1][1][0])*(a[1][1][3]-a[1][1][1])); t0=time.time(); mine=J[part::of]; mine.sort(key=lambda a:a[0])
    for n,(j,(c,box,L)) in enumerate(mine):
        f=OUTD+'/%d.pkl'%j
        if os.path.exists(f): continue
        try: r=job(c,box,L)
        except Exception as x: traceback.print_exc(); r=None
        if r: pickle.dump(r,open(f+'.part','wb')); os.replace(f+'.part',f)
        if n%60==0: print(n,'of',len(mine),round(time.time()-t0),'s',flush=True)
        if len(world._ground)>60: world._ground.clear(); world._obj.clear()
        if len(world._m2)>3000: world._m2.clear()
        if len(world._wmo)>120: world._wmo.clear()
    print('done',part,round(time.time()-t0),flush=True)
