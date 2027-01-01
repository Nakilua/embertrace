"""ground2.py: level 0 of a walking map as flat tables, from the ground file that here.ADDON holds (kept in ground/, by that very file's own sum)
    G = level0(c)  -> dict(kind, h (yards, wraps at 768), allow (bit k: you may step out of the square over side k), x0,y0,cs,nx,ny,S)"""
import sys,os
import hashlib,here
import numpy as np
from ground_land import Land,DX,DY,BACK,path
def kept(what,c):
    """where the tables of this very ground file are kept: another ground has others"""
    return '%s/ground/%s%d_%s.npz'%(here.SC,what,c,hashlib.md5(open(path(c),'rb').read()).hexdigest()[:10])
def shift(a,dx,dy,fill=0):
    o=np.full_like(a,fill); X,Y=a.shape; xs=slice(max(0,-dx),min(X,X-dx)); ys=slice(max(0,-dy),min(Y,Y-dy)); xt=slice(max(0,dx),min(X,X+dx)); yt=slice(max(0,dy),min(Y,Y+dy)); o[xs,ys]=a[xt,yt]; return o
def allowed(kind,wall):
    al=np.zeros_like(wall)
    for k in range(8): al|=((kind>0)&(shift(kind,DX[k],DY[k])>0)&((shift(wall,DX[k],DY[k])>>BACK[k]&1)==0)).astype(np.uint8)<<k
    return al
def level0(c):
    p=kept('lv',c)
    if not os.path.exists(p):
        L=Land.get(c); S=L.side; kind=np.zeros((L.nx*S,L.ny*S),np.uint8); wall=kind.copy(); h=np.full(kind.shape,np.nan,np.float32); extra=kind.copy()
        for tx in range(L.nx):
            for ty in range(L.ny):
                t=L.of(tx,ty)
                if not t: continue
                a,b=tx*S,ty*S; kind[a:a+S,b:b+S]=np.frombuffer(t[1],np.uint8).reshape(S,S); wall[a:a+S,b:b+S]=np.frombuffer(t[0],np.uint8).reshape(S,S)
                for q in t[2]:
                    if any(l for l in t[2][q]): extra[a+q//S,b+q%S]=1
                t0=np.argwhere(kind[a:a+S,b:b+S])
                if len(t0): L.height(a+int(t0[0][0]),b+int(t0[0][1]),0); h[a:a+S,b:b+S]=np.frombuffer(L.tall[tx,ty][0][:S*S],np.uint8).reshape(S,S).astype(np.float32)*float(L.up)
        np.savez(p,kind=kind,wall=wall,h=h,extra=extra,meta=np.array([L.x0,L.y0,L.cs,L.nx,L.ny,S]))
    d=np.load(p); m=d['meta']; o=dict(kind=d['kind'],wall=d['wall'],h=d['h'],extra=d['extra'],x0=m[0],y0=m[1],cs=m[2],nx=int(m[3]),ny=int(m[4]),S=int(m[5]),c=c); o['allow']=allowed(o['kind'],o['wall']); return o
