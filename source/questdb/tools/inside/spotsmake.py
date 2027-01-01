"""spotsmake.py : from the list of every place the arrow can be asked for (floors/places.json) to the ten bytes each the addon reads
(r/spots.pkl). Left out: places under the sky where the land has one floor only, no building's floor is near
and whoever is looked for stands within five yards of the guide's spot (the addon needs no telling).
A record: the place asked for (2 x 2, eighths of a square), from there to where one has to stand (2 x 1, half yards), the building (65535: the
open land), its piece or the level of the land; + 8192: one of several it could be, + 16384: only once the others were tried, + 32768: the way
from the one to the other in whole yards"""
import sys,os,json,pickle,struct,math,collections
import here
import numpy as np, world, tidy as T, mesh, meshcheck as MC
from ground_land import Land
SC=T.SC
def said(s):
    """the two bytes a name comes to (Inside.lua makes the same of it)"""
    h=0
    for b in s.encode('utf-8'): h=(h*31+b)%65521
    return h
def whom(e,quests):
    """what the addon calls whoever is looked for: the name, or for the work of a quest its number"""
    import re
    if e['kind']=='guide do': return ['q%d'%q for q in sorted(quests.get(e['name'],()))]
    m=re.match(r'^Accept .+ from (.+)$',e['name']) if e['kind']=='guide accept' else re.match(r'^Turn in .+ to (.+)$',e['name']) if e['kind']=='guide turnin' else None
    return [m[1] if m else e['name']]
def main(src=SC+'/floors/places.json'):
    quests=collections.defaultdict(set); each={}
    for s in pickle.load(open(SC+'/stops.pkl','rb')): quests[s['text']].add(s['q'])
    M=mesh.kinds(); R=[r for r in T.places() if r['polys'] and M.get(r['id'],{}).get('P')]; CV=pickle.load(open(SC+'/r/cover35.pkl','rb')); P=json.load(open(src)); out={}; n=collections.Counter(); bad=[]; rgh=[]; why=collections.defaultdict(list)
    for c in (0,1,2991):
        land=Land.get(c); up=256*land.up; mine=sorted((r for r in R if r['c']==c),key=lambda r:r['uid']); pi={r['uid']:k for k,r in enumerate(mine)}; Q={}; cov=set(CV[c].tolist()); recs={}; boxes=[]
        def placed(u):
            if u not in Q: Q[u]=MC.Placed(c,u)
            return Q[u]
        grid=collections.defaultdict(list)
        for r in mine:
            B=placed(r['uid']); l,h=B.V.min(0),B.V.max(0)
            for a in range(int((l[0]-8)//64),int((h[0]+8)//64)+1):
                for b in range(int((l[1]-8)//64),int((h[1]+8)//64)+1): grid[a,b].append(r['uid'])
        def piece(u,x,y,z,o=2.5,dz=2.5):
            B=placed(u); near=np.nonzero((B.lo[:,0]<=x+o)&(B.hi[:,0]>=x-o)&(B.lo[:,1]<=y+o)&(B.hi[:,1]>=y-o))[0]; best=None
            for p in near.tolist():
                f=B.off(p,x,y)
                if f>o: continue
                d=abs(B.z(p,x,y)-z)
                if d<=dz and (best is None or d+2*f<best[0]): best=(d+2*f,p,f,d)
            return best
        def rough(u,x,y,z):
            """the pieces are flatter than a cave's floor, some lie ten yards over it: the one there, when its storey cannot be mistaken"""
            if u not in pi: return None
            B=placed(u); g=sorted((abs(B.z(p,x,y)-z),p,B.off(p,x,y),B.z(p,x,y)) for p in range(len(B.poly)) if B.lo[p,0]<=x+1 and B.hi[p,0]>=x-1 and B.lo[p,1]<=y+1 and B.hi[p,1]>=y-1 and B.off(p,x,y)<=1)
            if not g or g[0][0]>12 or any(q[0]<2*g[0][0]+2 and abs(q[3]-g[0][3])>3 for q in g[1:]): return None
            if any(abs(q[0]-z)>2.5 and abs(q[0]-g[0][3])<2.5 for q in world.region(c,x-8,y-8,x+8,y+8).floors(x,y)): return None          # (that piece is another floor: the barn's roof)
            return (g[0][0],u,g[0][1],g[0][2],g[0][0])
        def any_piece(x,y,z,o=2.5,dz=2.5,first=None):
            best=None
            for u in ([first] if first in pi else [])+[u for u in grid.get((int(x//64),int(y//64)),()) if u!=first]:
                e=piece(u,x,y,z,o,dz)
                if e and (best is None or e[0]+(0 if u==first else 0.3)<best[0]): best=(e[0]+(0 if u==first else 0.3),u,e[1],e[2],e[3])
            return best
        def level(x,y,z,lim=8.0):
            gx,gy=land.square(x,y); best=None
            for l in land.levels(gx,gy):
                if ((gx*65536+gy)*8+l) in cov: continue
                h=land.height(gx,gy,l); d=abs((h-z+up/2)%up-up/2) if h is not None else 3
                if d<=lim and (best is None or d<best[0]): best=(d,l)
            return best
        def put(ask,x,y,where,p,flag,row):
            ax,ay=(ask[0]-land.x0)/land.cs*8,(ask[1]-land.y0)/land.cs*8; sx,sy=int(math.floor(ax)),int(math.floor(ay)); mx,my=land.x0+(sx+.5)/8*land.cs,land.y0+(sy+.5)/8*land.cs
            dx,dy=round((x-mx)*2),round((y-my)*2)
            if max(abs(dx),abs(dy))>254: n['too far to say']+=1; return
            k=(sx,sy); e=(where,p,dx,dy); L=recs.setdefault(k,{})
            if (where,p) not in L or flag<L[where,p][0]: L[where,p]=(flag,dx,dy,row)
        rows={}
        def one(ask,s,uid,inside,flag,row):
            """-> True when a record was made of it"""
            x,y,z=s
            if inside:
                e=any_piece(x,y,z,2.5,2.5,uid) or any_piece(x,y,z,4.5,3.5,uid)
                if not e and flag==0:
                    e=rough(uid,x,y,z)
                    if e: n['a rough floor']+=1; rgh.append((c,row,s,e[2],round(e[4],1)))
                if not e: return False
                put(ask,x,y,pi[e[1]],e[2],flag,row); return True
            e=level(x,y,z)
            if e: put(ask,x,y,65535,e[1],flag,row); return True
            e=any_piece(x,y,z,2.5,2.5)          # (a floor of a building the list calls land)
            if e: put(ask,x,y,pi[e[1]],e[2],flag,row); return True
            return False
        for k_,r in enumerate(P):
            if r['c']!=c: continue
            x,y=r['ask']; gx,gy=land.square(x,y); lv=[l for l in land.levels(gx,gy) if ((gx*65536+gy)*8+l) not in cov]; under=any(piece(u,x,y,0,0.7,1e9) for u in grid.get((int(x//64),int(y//64)),()))
            if r['status']=='outside' and r['sure'] and not r.get('moved') and math.hypot(r['spot'][0]-x,r['spot'][1]-y)<=5 and len(lv)<2 and lv and not under and land.height(gx,gy,lv[0]) is not None: n['needs no telling']+=1; continue
            if r['status']=='unknown':
                c_=[]
                if r.get('each'):
                    c_=[(e['spot'],e.get('uid'),e['status']=='inside') for e in r['each'] if e.get('spot')]
                    for e in r['each']:                      # (people upstairs and downstairs at one spot of the map: told apart by who is looked for)
                        if not e.get('spot'): continue
                        keep=dict(recs); recs.clear()
                        if one(r['ask'],e['spot'],e.get('uid'),e['status']=='inside',0,k_) and recs:
                            (k,L),=recs.items(); ((w,p),v),=L.items()
                            if max(abs(v[1]),abs(v[2]))>127: n['too far to say']+=1; recs.clear(); recs.update(keep); continue
                            for a in whom(e,quests):
                                was=rows.setdefault((k,said(a)),(w,p,v[1],v[2],a))
                                if was[4]!=a: print('  two names come to the same two bytes',was,a)
                                elif was[:2]!=(w,p): n['one name on two floors']+=1
                        recs.clear(); recs.update(keep)
                if not c_: c_=[((x,y,f['z']),f['uid'],f['uid'] is not None) for f in r['floors'] if f['off']<=2.5] or [((x,y,f['z']),f['uid'],f['uid'] is not None) for f in r['floors'][:6]]
                ok=0
                for s,u,i in c_: ok+=one(r['ask'],s,u,i,1 if len(c_)>1 else 0,k_)
                n['one of several' if ok>1 else 'unknown, one floor' if ok else 'unknown, nothing to say']+=1
                if not ok: bad.append((c,r['name'],r['ask'],r['why'],len(r['floors'])))
                continue
            f=0 if r['sure'] else 1
            if not one(r['ask'],r['spot'],r['uid'],r['status']=='inside',f,k_): n['no piece there']+=1; bad.append((c,r['name'],r['spot'],r['status'],r['uid'])); continue
            n[r['status']+(' sure' if r['sure'] else ' best')]+=1
            if not r['sure'] and math.hypot(r['spot'][0]-x,r['spot'][1]-y)<=20:          # (a way off: then the guide's own point is no second try, whoever is looked for was never there)
                for g in r['floors']:
                    if g['off']<=2.5 and abs(g['z']-r['spot'][2])>2.5: one(r['ask'],(x,y,g['z']),g['uid'],g['uid'] is not None,2,k_)
        # the same spot asked for by several lines of the list: when one of them is sure and the others not, the sure one counts
        o=[]
        for k in sorted(recs):
            L=recs[k]; sure=[e for e in L.items() if e[1][0]==0]
            if len(sure)==1: L=dict(sure); 
            elif len(sure)>1: n['spots with two sure floors']+=1; L={a:(1 if len({s[0] for s in sure})>0 else 0,*b[1:]) for a,b in sure}; why['two'].append((c,[(P[b[3]]['name'],P[b[3]]['spot']) for a,b in sure]))
            # one of several that lies a good way off counts only when none of them is at the spot itself
            if any(e[0]<2 and math.hypot(e[1],e[2])<=24 for e in L.values()):
                q={a:b for a,b in L.items() if math.hypot(b[1],b[2])<=40}; n['of several, far off, left out']+=len(L)-len(q); L=q
            if len(L)==1 and next(iter(L.values()))[0]==2: L={a:(1,*b[1:]) for a,b in L.items()}
            for (w,p),(fl,dx,dy,row) in sorted(L.items(),key=lambda e:(e[1][0],e[0])):
                far=max(abs(dx),abs(dy))>127; n['in whole yards']+=far          # (+ 32768: the way there counted in yards, not in halves)
                o.append(struct.pack('>HHbbHH',k[0],k[1],*((round(dx/2),round(dy/2)) if far else (dx,dy)),w,p+8192*fl+32768*far))
        each[c]=b''.join(struct.pack('>HHHbbHH',k[0],k[1],h,dx,dy,w,p) for (k,h),(w,p,dx,dy,_) in sorted(rows.items())); n['people told apart']+=len(rows)
        out[c]=b''.join(o); n['records']+=len(o); n['spots']+=len(recs)
        import zlib; print(c,'records',len(o),'packed',len(zlib.compress(out[c],9)))
    pickle.dump(each,open(SC+'/r/each.pkl','wb')); pickle.dump(out,open(SC+'/r/spots.pkl','wb')); print(dict(n)); print('nothing found for',len(bad)); [print(' ',b) for b in bad]; [print('  rough',P[r[1]]['name'],r[2:],P[r[1]]['sure']) for r in rgh]; print('two sure',len(why['two'])); [print(' ',w) for w in why['two'][:12]]
if __name__=='__main__': main(*sys.argv[1:])
