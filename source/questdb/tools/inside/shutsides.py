"""shutsides.py part of: can one really get over every side between two pieces of every building where it stands (land, rocks, crates in the way)?
Only floors count that somebody can really get to (from the open land, or from where somebody lives). -> r/shut35/<job>.pkl ({(c, uid):
dict(shut=[(piece a, side k or -1-joint, piece b, floors of a near, floors of b near, length of the side, yards of the way over it in the building by itself or -1)], gone=[pieces without any floor], cut={piece: (half yards of its four biggest lumps, and by itself)})}, counts)"""
import sys,os,time,traceback,pickle,collections
import here
import numpy as np, world, casc, places as PL, meshcheck as MC, tidy as T, mesh, doors4
from ground_land import Land
lib=world.lib; p=world.p; OUTD=os.environ.get('SHUT') or casc.SC+'/r/shut35'
def reachable(W,c,box,hop=True):
    """which floors people get to (hops onto low ledges too, and over the lifts): from the open land round about, or from where somebody lives"""
    import reach2
    return reach2.reachable(W,c,box,hop=hop)
def parted(v):
    """does the line of w_buried really part floor from land?"""
    return v[0]>0 and v[1]>=6 and v[5]>=0.8 and v[4]<0.3*(v[0]+v[1]) and v[4]<v[1]
def decks(W,own,st,ix,V,off,z,tag,lab,sure,on):
    """a long piece is flat, a bridge's deck is an arch: in its middle the deck lies yards over the piece, and the bank, the water or the foot of a pillar under it is nearer to the
    piece's height. So a building's floors over a piece (5.5 yards) that nothing else claims, and that one walks onto from it, are the piece's too; and where two in one spot are, one is not: the land under a deck,
    or of two floors of the building the one of the kind the piece has less of.
    And beyond its edge a floor is a piece's only when one gets to it from the piece in a step or three: not through a wall or a window (a sill, a ledge outside) -> the labels put right"""
    n=len(lab); m=len(own)+1; high=np.zeros(n,np.int32); U=np.ascontiguousarray(V+(0,0,2.75)); lib.w_label(W.h,len(own),p(st),p(ix),p(U),0.0,2.75,p(high)); new=(lab==0)&(tag>1)&(high>0); lab=np.where(new,high,lab).astype(np.int32)
    lib.w_grown(W.h,m-1,p(((lab==sure)&~new).astype(np.uint8)),400,p(lab)); new&=lab>0; cell=np.repeat(np.arange(len(off)-1),np.diff(off)); few=np.bincount(lab[new],minlength=m)<=np.bincount(sure,minlength=m)
    for s in (1,2):
        f=np.arange(n-s); g=f+s; k=(lab[f]>0)&(lab[g]==lab[f])&(cell[f]==cell[g]); f,g=f[k],g[k]; drop=np.where((tag[f]>1)&few[lab[f]],g,f); drop=drop[(new[f]|new[g])|(tag[f]<1)]; lab[drop]=0
    arch=np.bincount(lab[new],minlength=m)>0; lab=lab.astype(np.int32); lib.w_grown(W.h,m-1,p(((lab==sure)|new|(lab==on)&~arch[lab]).astype(np.uint8)),3,p(lab)); return lab          # (on: half a yard's square touches it; a piece can be thinner than that)
def job(c,box,L,near=1.6,far=9.0,grow=1.0,tol=1.3,W=None):
    W=W or world.region(c,*box); off,z,ce,tag=W.every(); n=len(z)
    if not n: return None
    V=[];st=[0];ix=[];own=[];base=0;Bs=[]
    for k,v in enumerate(L):
        B=MC.Placed(v[0],v[1]); Bs.append(B); b0=len(own)
        for q,P in enumerate(B.poly): V.append(P); ix+=range(base,base+len(P)); base+=len(P); st.append(len(ix)); own.append((k,q))
        B.base=b0
    V=np.ascontiguousarray(np.concatenate(V)); st=np.array(st,np.int32); ix=np.array(ix,np.int32); lab=np.zeros(n,np.int32); lib.w_label(W.h,len(own),p(st),p(ix),p(V),grow,tol,p(lab)); sure=np.zeros(n,np.int32); lib.w_label(W.h,len(own),p(st),p(ix),p(V),0.0,tol,p(sure)); on=np.zeros(n,np.int32); lib.w_label(W.h,len(own),p(st),p(ix),p(V),0.36,tol,p(on)); lab=decks(W,own,st,ix,V,off,z,tag,lab,sure,on)
    import reach2; sd=reach2.seeds(W,c,box)[0]; ok=reach2.reachable(W,c,box,S=sd); walk=reach2.reachable(W,c,box,hop=False,S=sd)
    full=lab; lab=np.where(ok>0,lab,0).astype(np.int32); had=np.bincount(lab,minlength=len(own)+1)[1:]; all_=np.bincount(full,minlength=len(own)+1)[1:]; onfoot=np.bincount(np.where(walk>0,full,0),minlength=len(own)+1)[1:]
    lump=np.zeros(n,np.int32); size=np.zeros((len(own),4),np.int32); lib.w_lumps(W.h,p(lab),len(own),6,p(lump),p(size))
    S=[];A=[];Bb=[];what=[]
    for k,B in enumerate(Bs):
        for a,C in enumerate(B.poly):
            m=len(C)
            for q,b in enumerate(B.k['N'][a]):
                if b>a: S.append([*C[q],*C[(q+1)%m]]); A.append(B.base+a); Bb.append(B.base+b); what.append((k,a,q,b))
        for j,l in enumerate(B.k['L']):
            pt=[t for b,t in B.L[l[0]] if b==l[1]][0]; S.append([*pt,*pt]); A.append(B.base+l[0]); Bb.append(B.base+l[1]); what.append((k,l[0],-1-j,l[1]))
    if not S: return {},collections.Counter()
    S=np.ascontiguousarray(S,np.float64); A=np.array(A,np.int32); Bb=np.array(Bb,np.int32); o=np.zeros((len(S),3)); nr=near
    lib.w_passes(W.h,p(lab),len(S),p(S),p(A),p(Bb),nr,far,1.5,p(o))
    # the same buildings by themselves, without land and things of the map: open there, shut here = the land or a thing is in the way
    W2=world.region(c,*box,only={v[1] for v in L}); n2=W2.count(); lab2=np.zeros(max(1,n2),np.int32); o2=np.zeros((len(S),3)); o2[:,2]=-1; size2=np.zeros((len(own),4),np.int32)
    if n2: lib.w_label(W2.h,len(own),p(st),p(ix),p(V),grow,tol,p(lab2)); lib.w_passes(W2.h,p(lab2),len(S),p(S),p(A),p(Bb),nr,far,1.5,p(o2)); lump2=np.zeros(n2,np.int32); lib.w_lumps(W2.h,p(lab2),len(own),6,p(lump2),p(size2))
    r=collections.defaultdict(lambda:dict(shut=[],gone=[],hop=[],cut={},bury={},doors=[])); cnt=collections.Counter()
    bu=np.zeros((len(own),8)); lib.w_buried(W.h,p(lab),p(ok),len(own),p(st),p(ix),p(V),-3.0,12.0,p(bu))
    for (k,a,q,b),e,s,e2 in zip(what,o.tolist(),S.tolist(),o2.tolist()):
        cnt['sides']+=1; ln=((s[0]-s[3])**2+(s[1]-s[4])**2)**.5
        if e[2]>=0: cnt['open']+=1; continue
        cnt['unseen' if e[0]==0 or e[1]==0 else 'shut']+=1; r[L[k][0],L[k][1]]['shut'].append((a,q,b,int(e[0]),int(e[1]),round(ln,2),round(e2[2],1))); cnt['of these open by itself']+=e2[2]>=0
    X=W.x0+(np.repeat(np.arange(W.nx*W.ny),np.diff(off))//W.ny+.5)*.5; Y=W.y0+(np.repeat(np.arange(W.nx*W.ny),np.diff(off))%W.ny+.5)*.5
    dr,ds=doors4.find(W,c,lab,ok,z,tag,X,Y,own,Bs,{i:bu[i].tolist() for i in range(len(own)) if parted(bu[i])},Land.get(c)); cnt.update(ds)
    for k,l in dr.items(): r[L[k][0],L[k][1]]['doors']=l
    for i,(k,q) in enumerate(own):
        cnt['pieces']+=1; key=(L[k][0],L[k][1])
        if parted(bu[i]): r[key]['bury'][q]=tuple(round(v,2) for v in bu[i].tolist()); cnt['land comes up through it']+=1
        if had[i]==0: r[key]['gone'].append(q); cnt['gone']+=1; cnt['gone, nobody gets there']+=all_[i]>0
        elif onfoot[i]==0: r[key]['hop'].append(q); cnt['only with a hop']+=1
        elif size[i][1]>=8: r[key]['cut'][q]=(tuple(size[i].tolist()),tuple(size2[i].tolist())); cnt['cut']+=1; cnt['cut, whole by itself']+=size2[i][1]<8
    return dict(r),cnt
def jobs():
    M=mesh.kinds(); ok={(r['c'],r['uid']) for r in T.places() if r['polys'] and M.get(r['id'],{}).get('P')}
    return [(c,box,[v for v in L if (v[0],v[1]) in ok]) for c,box,L in PL.jobs()]
if __name__=='__main__':
    part,of=int(sys.argv[1]),int(sys.argv[2]); os.makedirs(OUTD,exist_ok=True); J=[(i,j) for i,j in enumerate(jobs()) if j[2]]; J.sort(key=lambda a:(a[1][1][2]-a[1][1][0])*(a[1][1][3]-a[1][1][1])); t0=time.time(); mine=J[part::of]; mine.sort(key=lambda a:a[0]); N=collections.Counter()
    for n,(j,(c,box,L)) in enumerate(mine):
        if 'KEEP' in os.environ and os.path.exists(OUTD+'/%d.pkl'%j): continue          # (going on with a run that was stopped)
        try: r=job(c,box,L)
        except Exception as x: traceback.print_exc(); r=None
        if r: pickle.dump(r,open(OUTD+'/%d.pkl.part'%j,'wb')); os.replace(OUTD+'/%d.pkl.part'%j,OUTD+'/%d.pkl'%j); N.update(r[1])
        if n%60==0: print(n,'of',len(mine),round(time.time()-t0),'s',dict(N),flush=True)
        if len(world._ground)>30: world._ground.clear(); world._obj.clear()
        if len(world._m2)>1000: world._m2.clear()
        if len(world._wmo)>40: world._wmo.clear()
    print('done',part,round(time.time()-t0),dict(N),flush=True)
