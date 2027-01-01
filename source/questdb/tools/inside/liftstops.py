"""liftstops.py [first]: where you get on and off every lift, from its platform (r/lifts.pkl, the game's own table) and our pieces round each stop -> r/rides35.pkl
   {continent: dict(cars=[(x, y, half, [deck z])], joins=[(uid, piece, x, y, z, uid2, piece2, x2, y2, z2)], old=[(way point, way point)])}"""
import sys,os,math,pickle,collections; import here
import numpy as np, world, mesh, tidy as T
if sys.argv[1:]!=['first']: import meshcheck as MC          # (it wants the finished pieces)
from ground_land import Land
SC=T.SC
def stops(l):
    P=l['path']; out=[]; i=0
    while i<len(P)-1:
        j=i
        while j+1<len(P) and abs(P[j+1][1]-P[i][1])<0.8: j+=1
        if P[j][0]-P[i][0]>=1.3 and not any(abs(z-P[i][1])<2 for z in out): out.append(P[i][1])
        i=max(j,i+1)
    return sorted(out)
def deck(l):
    """how high over its own spot people stand on it, and its outline in the world"""
    V,F=world.m2(l['file'])[:2]; best=None; c=[]
    for t in F:
        a,b,d=V[t[0]],V[t[1]],V[t[2]]; n=np.cross(b-a,d-a); k=np.linalg.norm(n)
        if k<1e-6 or abs(n[2])/k<0.9: continue
        q=(b[0]-a[0])*(d[1]-a[1])-(d[0]-a[0])*(b[1]-a[1])
        for px,py in ((0,0),(1,0),(-1,0),(0,1),(0,-1)):
            u=((px-a[0])*(d[1]-a[1])-(d[0]-a[0])*(py-a[1]))/q; v=((b[0]-a[0])*(py-a[1])-(px-a[0])*(b[1]-a[1]))/q
            if u>=-.01 and v>=-.01 and u+v<=1.01: z=a[2]+u*(b[2]-a[2])+v*(d[2]-a[2]); c.append(round(float(z),2))
    return sorted(set(c)),V.min(0),V.max(0)
def reach(k,q):
    """how much floor hangs together with piece q"""
    seen={q}; st=[q]; L=collections.defaultdict(list)
    for a,b,*_ in k['L']: L[a].append(b); L[b].append(a)
    while st:
        a=st.pop()
        for b in list(k['N'][a])+L[a]:
            if b>=0 and b not in seen: seen.add(b); st.append(b)
    return seen
# which floor you step off onto at each stop, from the lowest up: (building where it stands, piece); None: the open land. Looked at one by one on pictures of the real shapes
PICK={(0,-5067):[(334514,0),(334514,15)],(1,-11342):[(744531,0),(744531,14)],(1,2264):[(395875,0),(395875,15)],(0,-6905):[None,(394805,10),(394805,15),(394805,14)],(0,-6900):[(394805,41),(394805,65)],
 (0,1544):[(239598,557),(239598,568)],(0,1595):[(239598,422),(239598,447)],(0,1596):[(239598,1452),(239598,1483)],(0,-5164):[(324550,161),(324550,221)],
 (1,-5399):[(399190,0),(399190,1)],(1,-5382):[(399190,11),(399190,10)],(1,-4671):[(283429,11),(283429,10)],(1,-4665):[(283429,0),(283429,1)],
 (1,-1308):[(179656,1),(179656,10)],(1,-1286):[(179656,7),(179656,9)],(1,-1037):[(179660,49),(179660,59)],(1,-1028):[(179660,57),(179660,58)]}
# where those floors are: (x, y, z) of the spot one steps off onto, in the same order (the piece numbers above were those of the first maps)
WHERE={(0, -5067): [(-5067.46, 438.98, 410.97), (-5065.26, 441.11, 424.24)], (0, -6905): [(-6905.47, -1205.97, 178.51), (-6903.38, -1201.41, 194.29), (-6905.65, -1212.3, 214.06), (-6899.25, -1207.05, 240.58)], (0, -6900): [(-6903.1, -1330.76, 213.4), (-6892.5, -1335.31, 240.87)], (0, 1544): [(1544.24, 240.77, -41.31), (1553.19, 240.7, 55.29)], (0, 1595): [(1595.26, 188.64, -41.31), (1595.32, 197.58, 55.29)], (0, 1596): [(1596.15, 291.8, -41.31), (1596.06, 282.93, 55.29)], (0, -5164): [(-5164.24, 650.35, 248.05), (-5158.74, 657.0, 348.66)], (1, -11342): [(-11341.9, -4760.26, 6.31), (-11344.62, -4758.85, 19.4)], (1, 2264): [(2263.7, -5565.56, 21.15), (2261.0, -5566.78, 34.42)], (1, -5399): [(-5402.53, -2509.43, -40.54), (-5404.0, -2501.36, 89.02)], (1, -5382): [(-5377.18, -2486.52, -40.45), (-5386.56, -2485.21, 89.35)], (1, -4671): [(-4674.08, -1854.92, -44.23), (-4665.06, -1850.72, 85.73)], (1, -4665): [(-4665.4, -1821.83, -44.17), (-4659.48, -1827.73, 85.41)], (1, -1308): [(-1312.13, 180.31, 69.06), (-1310.26, 179.73, 130.46)], (1, -1286): [(-1281.03, 192.37, 69.06), (-1283.87, 184.41, 130.46)], (1, -1037): [(-1037.31, -55.07, 69.76), (-1043.08, -48.99, 141.16)], (1, -1028): [(-1024.75, -23.15, 69.65), (-1033.6, -26.58, 141.16)]}
def quick(l):
    """seconds the quickest ride from one stop to another takes"""
    Z=stops(l); P=l['path']+[(l['secs']+t,z) for t,z in l['path'][1:]]; best=99.0
    for i,(t,z) in enumerate(P):
        a=[k for k,s in enumerate(Z) if abs(z-s)<0.9]
        if not a: continue
        for u,v in P[i+1:]:
            b=[k for k,s in enumerate(Z) if abs(v-s)<0.9]
            if b and b[0]==a[0]: break
            if b: best=min(best,u-t); break
    return round(best,1)
def landing(B,p,x,y,half,turn):
    """where one steps off onto piece p: its spot nearest to the middle (x, y) of the platform that is a yard clear of the platform and of the piece's own edges, as far as there is one"""
    if B.off(p,x,y)==0: return x,y,float(B.z(p,x,y))          # (the platform comes down onto it)
    C=B.poly[p]; lo,hi=C.min(0),C.max(0); best=None; a,b=math.cos(turn),math.sin(turn)
    for u in np.arange(max(lo[0],x-half-9),min(hi[0],x+half+9)+.01,0.25):
        for v in np.arange(max(lo[1],y-half-9),min(hi[1],y+half+9)+.01,0.25):
            if B.off(p,u,v)>0: continue
            du,dv=u-x,v-y; out=max(abs(du*a+dv*b),abs(dv*a-du*b))-half; edge=min(T.seg((u,v),C[i],C[(i+1)%len(C)])[0] for i in range(len(C)))
            d=math.hypot(du,dv)+6*max(0,1.0-out)+2*max(0,0.8-edge)
            if best is None or d<best[0]: best=(d,u,v)
    return float(best[1]),float(best[2]),float(B.z(p,best[1],best[2]))
def first():
    """before there are any pieces: only where one steps off, as WHERE tells it. places.py needs the lifts to know which floors people get to, and the pieces come after it"""
    A=[l for l in pickle.load(open(SC+'/r/lifts.pkl','rb')) if 'door' not in l['name'] and l['name']!='Plunger']; out={c:dict(cars=[],old=[]) for c in (0,1,2991)}
    for l in sorted(A,key=lambda l:(l['c'],l['name'],l['x'])): out[l['c']]['cars'].append((l['x'],l['y'],0,0,[(z,None,0,x,y) for x,y,z in WHERE[l['c'],round(l['x'])]],l['path'],l['secs'],0))
    pickle.dump(out,open(SC+'/r/rides35.pkl','wb'))
def make():
    A=[l for l in pickle.load(open(SC+'/r/lifts.pkl','rb')) if 'door' not in l['name'] and l['name']!='Plunger']; out={c:dict(cars=[],old=[]) for c in (0,1,2991)}
    for l in sorted(A,key=lambda l:(l['c'],l['name'],l['x'])):
        c=l['c']; pick=PICK[c,round(l['x'])]; d,lo,hi=deck(l); half=float(min(hi[0]-lo[0],hi[1]-lo[1])/2) if l['name']!='Vator' else 6.0; Z=stops(l); assert len(Z)==len(pick),(l['name'],Z,pick); S=[]; land=Land.get(c)
        for z,q in zip(Z,pick):
            if q is None:          # the open land right under it
                sq=land.square(l['x'],l['y']); lv=min(land.levels(*sq),key=lambda v:abs((land.height(*sq,v)-z+384)%768-384)); m=land.middle(*sq); S.append((z,None,lv,float(m[0]),float(m[1]))); continue
            B=MC.Placed(c,q[0]); w=WHERE[c,round(l['x'])][len(S)]; k=B.find(w[0],w[1],w[2],1.0,1.5); assert k>=0,(l['name'],w); x,y,h=landing(B,k,l['x'],l['y'],half,l['turn']); S.append((h,q[0],k,x,y)); assert abs(h-z)<2.6,(l['name'],z,h)
        out[c]['cars'].append((l['x'],l['y'],half,l['turn']%(math.pi/2),S,l['path'],l['secs'],quick(l))); print(c,l['name'],round(l['x'],1),round(l['y'],1),'half %.1f'%half,[(round(s[0],1),s[1],s[2],round(s[3],1),round(s[4],1)) for s in S],flush=True)
    for c in out:          # the web's own lifts between two stops of one car: gone, ours are exact
        land=Land.get(c); n=len(land.pts)//7; X=[__import__('struct').unpack_from('>HHBH',land.pts,q*7) for q in range(n)]
        for q in range(n-1):
            for o in range(X[q][3],X[q+1][3]):
                a,b_,r_=land.lines[o*7:o*7+3]
                if (b_%8)*256+r_!=2047: continue
                v=a*32+b_//8; x,y=land.middle(*X[q][:2]); x2,y2=land.middle(*X[v][:2]); h,h2=land.height(*X[q][:3]),land.height(*X[v][:3])
                for C in out[c]['cars']:
                    if math.hypot(x-C[0],y-C[1])<20 and math.hypot(x2-C[0],y2-C[1])<20:
                        k=[min(range(len(C[4])),key=lambda j:abs((C[4][j][0]-g+384)%768-384)) for g in (h,h2)]
                        if all(C[4][j][1] is not None for j in k): out[c]['old'].append((q,v)); print('  not the web\'s any more',c,q,v,'car',round(C[0]),round(C[1]),'stops',k); break
                else: print('  stays the web\'s',c,q,v,(round(x),round(y),h),(round(x2),round(y2),h2))
    pickle.dump(out,open(SC+'/r/rides35.pkl','wb')); return out
if __name__=='__main__': first() if sys.argv[1:]==['first'] else make()
