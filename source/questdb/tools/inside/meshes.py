"""meshes.py: the walkable polygons (Recast) of a piece of the world"""
import os,sys,json,struct,subprocess,numpy as np
import here
import world,casc
SC=casc.SC; CFG=dict(cs=0.4,ch=0.2,slope=50,climb=1.0,head=1.8,radius=1,ledges=False,median=False,monotone=False,minRegion=20,mergeRegion=400,error=1.3,maxEdge=0)
GROUND,OUT,IN,SWIM=1,2,3,4
def soup(c,x0,y0,x1,y1,things=True,small=0):
    """-> V (n,9), area (n)"""
    S={}; W=world.region(c,x0,y0,x1,y1,things=things,sink=S); tags=S['tags']; Vs=[];As=[]
    for V,tag,flag in S.get('tris',[]):
        if tag==1 and small:          # (small things are not worth a way round: a chair, a crate)
            pass
        a=GROUND if tag==0 else OUT if tag==1 or not tags[tag][0] else IN; 
        if flag&1:          # either side can be stood on: turn those that face down
            u=V[:,3:6]-V[:,0:3]; v=V[:,6:9]-V[:,0:3]; down=(u[:,0]*v[:,1]-u[:,1]*v[:,0])<0; V=V.copy(); t=V[down][:,3:6].copy(); V[down,3:6]=V[down,6:9]; V[down,6:9]=t
        Vs.append(V); As.append(np.full(len(V),a,np.uint8))
    for a,b,e,f,z,k in S['water']:
        z-=world.lib and 1.2; Vs.append(np.array([[a,b,z,e,b,z,e,f,z],[a,b,z,e,f,z,a,f,z]],float)); As.append(np.full(2,SWIM,np.uint8))
    return W,np.concatenate(Vs) if Vs else np.zeros((0,9)),np.concatenate(As) if As else np.zeros(0,np.uint8)
def polygons(V,A,bounds=None,name='m',**k):
    cfg=dict(CFG,**k); d=SC+'/r/mesh'; os.makedirs(d,exist_ok=True); f='%s/%s.%d'%(d,name,os.getpid())
    P=np.empty((len(V),9),np.float32); P[:,0],P[:,1],P[:,2]=V[:,0],V[:,2],V[:,1]; P[:,3],P[:,4],P[:,5]=V[:,6],V[:,8],V[:,7]; P[:,6],P[:,7],P[:,8]=V[:,3],V[:,5],V[:,4]          # (y up, and the turn of it kept)
    open(f+'.bin','wb').write(struct.pack('<I',len(V))+P.tobytes()+A.tobytes())
    if bounds: cfg['bounds']=list(bounds)
    json.dump(cfg,open(f+'.cfg','w')); r=subprocess.run(['node',SC+'/recast/mesh.mjs',f+'.bin',f+'.json',f+'.cfg'],capture_output=True,text=True)
    if r.returncode: raise RuntimeError(r.stderr[-800:])
    o=json.load(open(f+'.json')); [os.remove(f+e) for e in ('.bin','.cfg','.json')]; o['verts']=[(v[0],v[2],v[1]) for v in o['verts']]; return o
if __name__=='__main__':
    c=int(sys.argv[1]); x,y=float(sys.argv[2]),float(sys.argv[3]); r=float(sys.argv[4]); kw={k:float(v) if '.' in v else int(v) for k,v in (a.split('=') for a in sys.argv[5:])}
    import time,collections
    t=time.time(); W,V,A=soup(c,x-r,y-r,x+r,y+r); t1=time.time(); o=polygons(V,A,(x-r,y-r,x+r,y+r),**kw); print('triangles',len(V),'polygons',len(o['polys']),collections.Counter(p[0] for p in o['polys']),'corners',len(o['verts']),'grid',o['grid'],round(t1-t,2),round(time.time()-t1,2))
