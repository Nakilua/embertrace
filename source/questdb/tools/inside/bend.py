"""bend.py [kind ...]: a stair that runs straight as seen from above, but climbs, goes over a top and down again, comes out of the mesh maker as ONE flat piece, many yards off the real floor.
Such a piece is cut where the real floor bends, and the new corners lie on the real floor: r/kinds<WK>/<kind>.pkl is written anew (between kinds.py and places.py). Running it again changes nothing."""
import sys,os,pickle,math,collections
import here
import numpy as np, world, casc, mesh
WK=os.environ.get('WK',''); STEP=0.5; OFF=1.5; GOOD=0.8      # yards: between two spots looked at; a piece this far off (over a fifth of it) is cut; and is good when this near
BENT=(114602,114604)                                         # the two stairs of Jintha'Alor
def inside(P,X,Y,m=0.0):
    """which of the spots lie in the (full) piece with corners P, m yards off its sides"""
    n=len(P); a=sum(P[k][0]*P[(k+1)%n][1]-P[(k+1)%n][0]*P[k][1] for k in range(n)); t=1 if a>0 else -1; ok=np.ones(len(X),bool)
    for k in range(n):
        u,w=P[k],P[(k+1)%n]; l=math.hypot(w[0]-u[0],w[1]-u[1])
        if l>1e-6: ok&=((w[0]-u[0])*(Y-u[1])-(w[1]-u[1])*(X-u[0]))*t/l>=m
    return ok
def flat(P,X,Y):
    """the height of the piece at the spots: a fan of flat triangles from its first corner, as the addon reads it"""
    o=P[0]; best=np.full(len(X),-1e9); z=np.full(len(X),float(o[2]))
    for k in range(1,len(P)-1):
        a,b=P[k],P[k+1]; d00,d01,d10,d11=a[0]-o[0],b[0]-o[0],a[1]-o[1],b[1]-o[1]; det=d00*d11-d01*d10
        if abs(det)<1e-9: continue
        u=((X-o[0])*d11-d01*(Y-o[1]))/det; v=(d00*(Y-o[1])-(X-o[0])*d10)/det; m=np.minimum(np.minimum(u,v),1-u-v); t=m>best; best[t]=m[t]; z[t]=(o[2]+u*(a[2]-o[2])+v*(b[2]-o[2]))[t]
    return z
def floor(W,P):
    """the real floor of the piece: from its corners on from spot to spot, never more than a step up or down at once -> x, y, z"""
    a=np.array(P); x0,y0=a[:,0].min(),a[:,1].min(); nx,ny=int((a[:,0].max()-x0)/STEP)+1,int((a[:,1].max()-y0)/STEP)+1; I,J=np.meshgrid(np.arange(nx),np.arange(ny),indexing='ij'); X,Y=(x0+(I+.5)*STEP).ravel(),(y0+(J+.5)*STEP).ravel(); ok=inside(P,X,Y); F={}; Z={}
    S=[k for k in range(nx*ny) if ok[k]]
    for k in S: F[k]=[f[0] for f in W.floors(X[k],Y[k])]
    Q=collections.deque()
    for p in P:
        for k in sorted(S,key=lambda k:(X[k]-p[0])**2+(Y[k]-p[1])**2)[:1]:
            z=min(F[k],key=lambda z:abs(z-p[2]),default=None)
            if z is not None and abs(z-p[2])<1.2 and k not in Z: Z[k]=z; Q.append(k)
    while Q:
        k=Q.popleft(); i,j=divmod(k,ny)
        for a,b in ((i+1,j),(i-1,j),(i,j+1),(i,j-1)):
            t=a*ny+b
            if not(0<=a<nx and 0<=b<ny) or t in Z or t not in F: continue
            z=min(F[t],key=lambda z:abs(z-Z[k]),default=None)
            if z is not None and abs(z-Z[k])<=0.8: Z[t]=z; Q.append(t)
    l=sorted(Z); return X[l],Y[l],np.array([Z[k] for k in l])
def off(P,S):
    """how far the piece lies off the real floor: over four fifths of it no more than this"""
    X,Y,Z=S; m=inside(P,X,Y); return float(np.percentile(np.abs(flat(P,X[m],Y[m])-Z[m]),80)) if m.sum()>=4 else 0.0
def best(P,S):
    """the cut straight across the piece that brings both parts nearest to the real floor -> (side, how far along it, height), twice"""
    X,Y,Z=S; n=len(P); a,b=max(((u,w) for u in P for w in P),key=lambda e:math.dist(e[0][:2],e[1][:2])); l=max(range(n),key=lambda k:math.dist(P[k][:2],P[(k+1)%n][:2])); u,w=P[l],P[(l+1)%n]; d=math.dist(u[:2],w[:2]); dx,dy=(w[0]-u[0])/d,(w[1]-u[1])/d; s=[p[0]*dx+p[1]*dy for p in P]; out=None
    for c in np.arange(min(s)+1.0,max(s)-1.0,0.25):
        E=[]
        for k in range(n):
            p,q=s[k],s[(k+1)%n]
            if (p<c)!=(q<c): t=(c-p)/(q-p); g,h=P[k],P[(k+1)%n]; x,y=g[0]+t*(h[0]-g[0]),g[1]+t*(h[1]-g[1]); i=int(np.argmin((X-x)**2+(Y-y)**2)); E.append((k,t,(x,y,float(Z[i]))))
        if len(E)!=2: continue
        (i,_,A),(j,_,B)=E; p1=[A]+P[i+1:j+1]+[B]; p2=[B]+P[j+1:]+P[:i+1]+[A]; e=0.0
        for q in (p1,p2):
            m=inside(q,X,Y)
            if m.any(): e+=float(np.abs(flat(q,X[m],Y[m])-Z[m]).sum())
        if out is None or e<out[0]: out=(e,E)
    return out and out[1]
def corner(o,q,k,v):
    """a new corner v in side k of piece q, and in the same side of the piece beyond it"""
    C,N=o['polys'][q][2],o['polys'][q][3]; b=N[k]; e=(C[(k+1)%len(C)],C[k])
    if b>=0:
        D,M=o['polys'][b][2],o['polys'][b][3]
        for j in range(len(D)):
            if M[j]==q and (D[j],D[(j+1)%len(D)])==e: D.insert(j+1,v); M.insert(j+1,q); break
    C.insert(k+1,v); N.insert(k+1,b)
def halve(o,q,a,b):
    """piece q in two, along the line between its corners a and b (a<b) -> the new one"""
    p=o['polys'][q]; C,N=p[2],p[3]; r=len(o['polys']); o['polys'].append([p[0],p[1],C[b:]+C[:a+1],N[b:]+N[:a]+[q]]); p[2],p[3]=C[a:b+1],N[a:b]+[r]; D,M=o['polys'][r][2],o['polys'][r][3]
    for k,n in enumerate(M[:-1]):
        if n<0: continue
        e=(D[k+1],D[k]); E,K=o['polys'][n][2],o['polys'][n][3]
        for j in range(len(E)):
            if K[j]==q and (E[j],E[(j+1)%len(E)])==e: K[j]=r
    return r
def bend(i,say=True):
    f=casc.SC+'/r/kinds'+WK+'/%d.pkl'%i; o=pickle.load(open(f,'rb')); v=min((w for w in mesh.wmos().values() if w[2]==i),key=lambda w:(w[0],w[1])); turn=world.rot(*v[4])
    at=lambda l:[tuple(p) for p in world.put(np.array([o['verts'][c] for c in l],float).reshape(-1,3),v[3],turn,v[8])]; V=np.array(at(range(len(o['verts'])))); W=world.region(v[0],V[:,0].min()-4,V[:,1].min()-4,V[:,0].max()+4,V[:,1].max()+4,only={v[1]},things=False); n=0; todo=list(range(len(o['polys'])))
    for q in todo:
        P=at(o['polys'][q][2])
        if max(math.dist(a[:2],b[:2]) for a in P for b in P)<4: continue
        S=floor(W,P)
        if len(S[0])<8: continue
        work=[(q,OFF)]
        while work:
            a,lim=work.pop(); P=at(o['polys'][a][2]); d=off(P,S)
            if d<=lim: continue
            E=best(P,S)
            if not E: continue
            new=[]
            for k,t,p in sorted(E,key=lambda e:-e[0]):
                C=o['polys'][a][2]; g,h=o['verts'][C[k]],o['verts'][C[(k+1)%len(C)]]; z=float(mesh.back(v,p)[2]); c=len(o['verts']); o['verts'].append(tuple(round(float(e),3) for e in (g[0]+t*(h[0]-g[0]),g[1]+t*(h[1]-g[1]),z))); corner(o,a,k,c); new.append(c)
            C=o['polys'][a][2]; x,y=sorted(C.index(c) for c in new); r=halve(o,a,x,y); n+=1
            if say: print('kind %d piece %d, %.1f yd off the real floor: cut at %s, now %.1f and %.1f'%(i,a,d,' / '.join('%.1f %.1f %.1f'%p for p in at(new)),off(at(o['polys'][a][2]),S),off(at(o['polys'][r][2]),S)))
            if len(o['polys'])<len(todo)+40: work+=[(a,GOOD),(r,GOOD)]
    if n: pickle.dump(o,open(f+'.part','wb')); os.replace(f+'.part',f)
    return n
if __name__=='__main__':
    for i in [int(a) for a in sys.argv[1:]] or BENT: print('kind',i,'cuts',bend(i))
