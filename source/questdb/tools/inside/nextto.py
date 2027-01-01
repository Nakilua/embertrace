"""nextto.py OUT: where two buildings touch that places.py never saw together. It works through the world a job at a time (the buildings of one map
tile, the big ones by themselves) and tells only those of one job which of their floors touch: a pier that begins at the inn's door, a ship at a
quay, a bridge that ends in a city, stood by themselves when the middle of the one lay on the next tile. Here every pair of two different jobs whose
pieces come within a yard of each other is looked at once more in the real world. -> OUT: {c: [(uid, piece, uid of the other, its piece, half yards that touch, x, y, z)]}"""
import sys,os,pickle,collections
import here
import numpy as np, world, casc, places as PL, meshcheck as MC, tidy as T, mesh
lib=world.lib; p=world.p; M=6.0; LONG=60.0          # yards round the spot that are looked at; no more than so much in one go
def pairs():
    """the buildings of two different jobs whose pieces come that near, and where: [(c, uid, uid, box)]"""
    K=mesh.kinds(); R=[r for r in T.places() if r['polys'] and K.get(r['id'],{}).get('P')]; job={(v[0],v[1]):n for n,(c,box,L) in enumerate(PL.jobs()) for v in L}; out=[]
    for c in (0,1,2991):
        U=sorted(r['uid'] for r in R if r['c']==c); B=[MC.Placed(c,u) for u in U]; lo=np.array([b.lo.min(0) for b in B]); hi=np.array([b.hi.max(0) for b in B])
        for i,a in enumerate(B):
            for j in np.nonzero((lo<=hi[i]+1).all(1)&(hi>=lo[i]-1).all(1))[0].tolist():
                if j<=i or job[c,U[i]]==job[c,U[j]]: continue
                b=B[j]; l=np.maximum(a.lo[:,None],b.lo[None]); h=np.minimum(a.hi[:,None],b.hi[None]); m=(l<=h+1).all(2)
                if m.any(): out.append((c,U[i],U[j],a,b,m,np.minimum(l,h)[m],np.maximum(l,h)[m]))
    return out
def touch(c,u,v,a,b,m,lo,hi):
    """-> [(piece of the one, piece of the other, half yards, x, y, z)]"""
    x0,y0=lo.min(0)[:2]-M; x1,y1=hi.max(0)[:2]+M; F={}
    qa,qb=np.nonzero(m.any(1))[0].tolist(),np.nonzero(m.any(0))[0].tolist(); V=[];st=[0];ix=[];own=[]
    for k,(B,Q) in enumerate(((a,range(len(a.poly))),(b,range(len(b.poly))))):
        for q in Q: ix+=range(len(ix),len(ix)+len(B.poly[q])); V.append(B.poly[q]); st.append(len(ix)); own.append((k,q))
    V=np.ascontiguousarray(np.concatenate(V)); st=np.array(st,np.int32); ix=np.array(ix,np.int32)
    for gx in range(int((x1-x0)//LONG)+1):
        for gy in range(int((y1-y0)//LONG)+1):          # (in squares, each with a rim that is only looked at)
            X0,Y0=x0+gx*LONG,y0+gy*LONG; X1,Y1=min(x1,X0+LONG),min(y1,Y0+LONG)
            if not ((lo[:,0]<=X1)&(hi[:,0]>=X0)&(lo[:,1]<=Y1)&(hi[:,1]>=Y0)).any(): continue
            W=world.region(c,X0-1,Y0-1,X1+1,Y1+1); n=W.count()
            if not n: continue
            lab=np.zeros(n,np.int32); lib.w_label(W.h,len(own),p(st),p(ix),p(V),1.0,1.3,p(lab)); ok=np.ones(n,np.uint8); cap=100000; ab=np.zeros((cap,2),np.int32); w4=np.zeros((cap,4)); m_=min(cap,lib.w_pairs(W.h,p(lab),p(ok),p(ab),p(w4),cap))
            for (i,j),(cnt,x,y,z) in zip(ab[:m_].tolist(),w4[:m_].tolist()):
                if own[i][0]==own[j][0]: continue
                if own[i][0]: i,j=j,i
                o=F.setdefault((own[i][1],own[j][1]),[0,0,0,0]); o[0]+=cnt; o[1]+=cnt*x; o[2]+=cnt*y; o[3]+=cnt*z
    return [(q,r,int(o[0]),o[1]/o[0],o[2]/o[0],o[3]/o[0]) for (q,r),o in sorted(F.items())]
def run(out):
    R={0:[],1:[],2991:[]}; N=collections.Counter()
    for t in pairs():
        c,u,v=t[:3]; l=touch(*t); N['pairs']+=1; N['that touch']+=bool(l); N['pieces that touch']+=len(l)
        if l: print(c,u,v,world_name(c,u),'|',world_name(c,v),[(q,r,n,round(x),round(y),round(z)) for q,r,n,x,y,z in l][:6],flush=True)
        for q,r,n,x,y,z in l: R[c]+=[(u,q,v,r,n,x,y,z),(v,r,u,q,n,x,y,z)]
        if len(world._ground)>60: world._ground.clear(); world._obj.clear()
    pickle.dump(R,open(out,'wb')); print(dict(N))
def world_name(c,u):
    k=MC.W_[c,u][2]
    try:
        import names; return '%d %s'%(k,(names.names(k) or [''])[0])
    except Exception: return str(k)
if __name__=='__main__': run(sys.argv[1])
