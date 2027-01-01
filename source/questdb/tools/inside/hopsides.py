"""hopsides.py part of: over which sides between two pieces does one get only with a jump (up onto a rail, a wall top, a crate), and which way? Where a building stands.
-> r/hop35/<job>.pkl {(c, uid): [(a, b, metres up)]}: from a to b nobody walks, but somebody who jumps gets there. (shutsides.py says over which nobody gets at all.)"""
import sys,os,time,traceback,pickle,collections,ctypes as C
import here
import numpy as np, world, casc, meshcheck as MC, shutsides as SS, reach2
lib=world.lib; p=world.p; OUTD=casc.SC+'/r/hop35'; L_=C.CDLL(here.so('world_hop')); P=C.c_void_p; D=C.c_double; L_.w_passdir.argtypes=[P,P,C.c_long,P,P,P,D,D,D,D,P]; L_.w_passdir.restype=None
UP,DOWN,HOP=1.0,2.5,1.5
def job(c,box,L,near=1.6,far=9.0,grow=1.0,tol=1.3):
    W=world.region(c,*box); n=W.count()
    if not n: return {},collections.Counter()
    V=[];st=[0];ix=[];base=0;Bs=[];nown=0
    for k,v in enumerate(L):
        B=MC.Placed(v[0],v[1]); Bs.append(B); B.base=nown
        for q,Q in enumerate(B.poly): V.append(Q); ix+=range(base,base+len(Q)); base+=len(Q); st.append(len(ix)); nown+=1
    V=np.ascontiguousarray(np.concatenate(V)); st=np.array(st,np.int32); ix=np.array(ix,np.int32); lab=np.zeros(n,np.int32); lib.w_label(W.h,nown,p(st),p(ix),p(V),grow,tol,p(lab)); ok=reach2.reachable(W,c,box); lab=np.where(ok>0,lab,0).astype(np.int32)
    S=[];A=[];Bb=[];what=[]
    for k,B in enumerate(Bs):
        for a,Q in enumerate(B.poly):
            m=len(Q)
            for q,b in enumerate(B.k['N'][a]):
                if b>a: S.append([*Q[q],*Q[(q+1)%m]]); A.append(B.base+a); Bb.append(B.base+b); what.append((k,a,b))
        for j,l in enumerate(B.k['L']):
            pt=[t for b,t in B.L[l[0]] if b==l[1]][0]; S.append([*pt,*pt]); A.append(B.base+l[0]); Bb.append(B.base+l[1]); what.append((k,l[0],l[1]))
    r=collections.defaultdict(list); N=collections.Counter()
    if not S: return {},N
    S=np.ascontiguousarray(S,np.float64); A=np.array(A,np.int32); Bb=np.array(Bb,np.int32); o=np.zeros((4,len(S)))
    for j,(a,b,up) in enumerate(((A,Bb,UP),(Bb,A,UP),(A,Bb,HOP),(Bb,A,HOP))): L_.w_passdir(W.h,p(lab),len(S),p(S),p(a),p(b),near,far,up,DOWN,o[j].ctypes.data_as(P))
    al=collections.defaultdict(lambda:[False]*4)
    for i,w in enumerate(what):
        for j in range(4): al[w][j]|=bool(o[j][i]>=0)
    for (k,a,b),(f,g,hf,hg) in al.items():
        N['pairs']+=1
        for x,y,foot,hop in ((a,b,f,hf),(b,a,g,hg)):
            if not foot and hop: r[L[k][0],L[k][1]].append((x,y)); N['only with a jump']+=1
            elif not hop: N['not that way at all']+=1
    return dict(r),N
if __name__=='__main__':
    part,of=int(sys.argv[1]),int(sys.argv[2]); os.makedirs(OUTD,exist_ok=True); J=[(i,j) for i,j in enumerate(SS.jobs()) if j[2]]; J.sort(key=lambda a:(a[1][1][2]-a[1][1][0])*(a[1][1][3]-a[1][1][1])); t0=time.time(); mine=J[part::of]; mine.sort(key=lambda a:a[0]); N=collections.Counter()
    for n,(j,(c,box,L)) in enumerate(mine):
        try: r=job(c,box,L)
        except Exception as x: traceback.print_exc(); r=None
        if r: pickle.dump(r,open(OUTD+'/%d.pkl.part'%j,'wb')); os.replace(OUTD+'/%d.pkl.part'%j,OUTD+'/%d.pkl'%j); N.update(r[1])
        if n%60==0: print(n,'of',len(mine),round(time.time()-t0),'s',dict(N),flush=True)
        if len(world._ground)>60: world._ground.clear(); world._obj.clear()
        if len(world._m2)>3000: world._m2.clear()
        if len(world._wmo)>120: world._wmo.clear()
    print('done',part,round(time.time()-t0),dict(N),flush=True)
