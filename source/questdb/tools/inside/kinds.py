"""kinds.py part of : every kind of building as walkable polygons in its own space (r/kinds/<id>.pkl). A kind = its walls and floors, and the big things of its first set."""
import sys,os,pickle,time,math,collections,json,traceback
import here
import numpy as np, world, casc, meshes as M
WK=os.environ.get('WK',''); OUTD=casc.SC+'/r/kinds'+WK; os.makedirs(OUTD,exist_ok=True); BIG=5.0
CFG=dict(cs=0.35,ch=0.2,error=1.6,minRegion=16,mergeRegion=3200,radius=1,median=False) if WK=='35' else dict(cs=0.5,ch=0.2,error=1.6,minRegion=40,mergeRegion=1600,radius=1,median=False)
def soup(i,ns=0,big=BIG):
    """triangles of building kind i: V (n,9), area (n); model space (x, y, z up). area 2 outside, 3 inside, 4 water"""
    o=world.wmo(i); fl=world.wmoflags(); Vs,As=[],[]; k=0
    for V,F,flags,gid in o['groups']:
        f,name=fl.get((o['id'],ns,gid)) or fl.get((o['id'],0,gid)) or fl.get((o['id'],ns,-1)) or fl.get((o['id'],0,-1)) or (0,''); out=bool(flags&0x8)
        if f&4: out=True
        elif f&2: out=False
        if len(F): Vs.append(V[F].reshape(-1,9)); As.append(np.full(len(F),2 if out else 3,np.uint8))
    S=set()
    if o['sets']: a,n=o['sets'][0]; S=set(range(a,a+n))
    for q in S:
        if q>=len(o['doodads']): continue
        di,dp,dq,ds=o['doodads'][q]; r=world.m2(di) if di else None
        if r is None: continue
        V=(r[0]*ds)@world.quat(*dq).T+np.array(dp); lo,hi=V.min(0),V.max(0); 
        if max(hi[0]-lo[0],hi[1]-lo[1])<big: continue
        T=V[r[1]].reshape(-1,9); u=T[:,3:6]-T[:,0:3]; v=T[:,6:9]-T[:,0:3]; down=(u[:,0]*v[:,1]-u[:,1]*v[:,0])<0; t=T[down][:,3:6].copy(); T[down,3:6]=T[down,6:9]; T[down,6:9]=t; Vs.append(T); As.append(np.full(len(T),2,np.uint8)); k+=1
    for cx,cy,H,flg,gl in o['liquids']:
        for a in range(flg.shape[0]):
            for b in range(flg.shape[1]):
                if flg[a,b]&15==15: continue
                z=float(H[a:a+2,b:b+2].mean())-1.2; x0,y0,x1,y1=cx+b*4.16667,cy+a*4.16667,cx+(b+1)*4.16667,cy+(a+1)*4.16667; Vs.append(np.array([[x0,y0,z,x1,y0,z,x1,y1,z],[x0,y0,z,x1,y1,z,x0,y1,z]])); As.append(np.full(2,4,np.uint8))
    return (np.concatenate(Vs),np.concatenate(As),k) if Vs else (np.zeros((0,9)),np.zeros(0,np.uint8),0)
def make(i,**cfg):
    V,A,k=soup(i); t=time.time()
    if len(V)<2: return dict(id=i,polys=[],verts=[],tris=0,things=0)
    if A.max()>0 and (V[:,2::3].max()-V[:,2::3].min()>3000 or V[:,0::3].max()-V[:,0::3].min()>3000): return dict(id=i,polys=[],verts=[],tris=len(V),things=k,huge=True)
    o=M.polygons(V,A,name='k%d'%i,**dict(CFG,**cfg)); o.update(id=i,tris=len(V),things=k,box=[float(v) for v in (V[:,0::3].min(),V[:,1::3].min(),V[:,2::3].min(),V[:,0::3].max(),V[:,1::3].max(),V[:,2::3].max())],secs=time.time()-t); return o
if __name__=='__main__':
    part,of=int(sys.argv[1]),int(sys.argv[2]); W=pickle.load(open(casc.SC+'/r/wmos.pkl','rb')); n=collections.Counter(v[2] for v in W); ids=sorted(n)[part::of]
    for i in ids:
        f='%s/%d.pkl'%(OUTD,i)
        if os.path.exists(f) and len(sys.argv)<4: continue
        try: o=make(i)
        except Exception as x: o=dict(id=i,err=repr(x)[:300],polys=[],verts=[]); traceback.print_exc()
        pickle.dump(o,open(f,'wb'))
