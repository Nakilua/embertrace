"""Which places of the guide lie under water, and how deep: addon/NakisEmber_Inside/Dive.lua, so the arrow can say "dive".

How it is found. The arrow knows a place's map spot, never its height, so for every place of the guide:
  1. What you look for there (the thing, the person, the foes; for a drop, those that drop it) and where it is known to stand,
     with its height: cMaNGOS classic-db and the game's own tables of placed things and trigger spots. For work ("do") every
     known spot within 60 yards counts, for a person or a thing to click only the nearest one.
  2. The water at each of those spots, from the game's own files: the water of the land (MH2O), its ground (MCVT), and the
     buildings, ships and caves standing there with their floors and their own water (WMO, MLIQ). Water below the floor the
     thing stands on does not count, nor water with a floor or the ground between it and the thing, nor the land's water when
     the thing is in a cave below the ground or inside a building: Ironforge does not lie under a lake.
  3. Surface less height = how far under it is. 4 yards or more: you have to dive. 2 to 4: you nearly reach it from above.
     Less: you stand or swim.
  4. The place is surely under water when nine in ten of its known spots are 2 yards under or more, and half of them 4 or more;
     the depth written down is the middle one of those. Seven places were looked at one by one (HAND below).
  5. And the arrow leads to its own spot and says "dive" right there, so there too the water is 4 yards deep or more, from the
     surface to the ground (a wreck or a dam standing in it does not count as ground). Two places fall to this: "Fresh Meat"
     (1.5 yards: you wade; one crawler is 4 yards under, 32 yards off) and "A Solvent Spirit" (3.9 yards, the nearest crawler
     2.5 under); and the raft of "It's a Secret to Everybody", which is dry.
  6. Where the height is not known, nothing is said, however deep the lake: it may float, stand on a rock or lie in a boat. And
     where another goal of the guide has the very same spot and is not under water, nothing is said either, as the arrow tells
     them apart by their spot alone.
Of 7,911 places 30 are surely under water (game build 1.60.1.71619), two of them on one spot. Of the others, 20 have deep
water and no known height, 4 are not certain, 3 fall to rule 5. Those stay out.

Needs numpy and a folder of your own, WORK, with:
  stops.pkl   every place of the guide and what is known to stand there: make_stops.py, beside this file, writes it
  casc.py     only if you have a reader of your own; else the one beside this file is used (it keeps what it fetches in WORK/files)
  db2/        the game's tables LiquidType.csv, LiquidObject.csv, LiquidMaterial.csv (casc.py gets them too)
Reads only what is on disk or what casc.py fetches. One process, well under a minute once the files are on disk; --part 0/6 ... 5/6 does it in pieces.

    python3 questdb/tools/inside/casc.py WORK                      (the tables, once)
    python3 questdb/tools/inside/make_stops.py WORK CMANGOS.sql.gz
    python3 questdb/tools/inside/make_dive.py WORK --part 0/6      (each part: WORK/dive-0.json)
    python3 questdb/tools/inside/make_dive.py WORK --write         (all parts there: writes Dive.lua)
"""
import argparse, csv, functools, glob, json, math, os, pickle, struct, sys

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
OUT = os.path.join(ROOT, 'addon', 'NakisEmber_Inside', 'Dive.lua')
DEEP, UNDER, REACH, SAME = 4, 2, 60, 1.5      # yards: you dive; it is under at all; known spots counted; two goals on one spot

# Looked at one by one: place -> (yards under or None, why)
HAND = {
	(1440, 50.8, 71.6, 'accept', 1918): (30.3, 'the globe drops from the water elemental Tideress; her rounds pass 12 yards from here, 30 yards under'),
	(1449, 63.1, 69.2, 'do', 3845): (4.7, 'these lie in A Small Pack, known height, under water here (same pack as the turn in)'),
	(1440, 12.7, 25.2, 'do', 6442): (None, 'naga all along the strand: the nearest known one is 6 yards under, others stand up to the sand; the spot is on land'),
	(1434, 38.4, 12.2, 'do', 575): (None, 'the spot is on land; one river crocolisk is 4 yards under, the others known around stand on the banks'),
	(1437, 10.7, 67.9, 'do', 324): (None, 'the spot is on land; murlocs 48 yards off are 13 to 16 yards under, others on the shore'),
	(1434, 37.0, 69.7, 'do', 8551): (None, 'Gorlash stands on the sea floor 8 yards under, but he is a sea giant: his head may be near the surface'),
	(1413, 45.0, 22.6, 'do', 870): (None, 'the circle to touch is 9 yards wide around a point 10 yards under: going down 1 or 2 yards is enough'),
}

# --- the game's own files: water, ground and buildings at a spot ---------------------------------------------------------
WORLD = {0: 775971, 1: 782779, 2991: 7198644}      # the map files of the three lands
U = 533.0 + 1 / 3; CH = U / 16; Q = CH / 8; MID = 32 * U
casc, LT, LO, LM = None, {}, {}, {}


def open_work(work):
	global casc
	sys.path.insert(0, work)      # (a reader of your own there comes first)
	os.environ.setdefault('EMBER_WORK', os.path.abspath(work))
	import casc as reader
	casc = reader
	def rows(name):
		with open(os.path.join(work, 'db2', name + '.csv'), encoding='utf-8') as fh: return list(csv.DictReader(fh))
	LT.update((int(r['ID']), r) for r in rows('LiquidType'))
	LO.update((int(r['ID']), int(r['LiquidTypeID'])) for r in rows('LiquidObject'))
	LM.update((int(r['ID']), int(r['LVF'])) for r in rows('LiquidMaterial'))


@functools.lru_cache(None)
def tiles(c):
	d = casc.get(WORLD[c])
	return next(d[a:a + n] for k, a, n in casc.chunks(d) if k == 'MAID')


def tile(x, y): return int(32 - x / 533.33333), int(32 - y / 533.33333)


BANK={'0':'water','1':'sea','2':'lava','3':'slime'}
def lname(t):
	n=LT[t]['Name'] if t in LT else ''
	if ' Fel ' in n: return 'fel'
	if 'Ocean' in n: return 'sea'
	return BANK.get(LT[t]['SoundBank'],'?'+LT[t]['Name']) if t in LT else '?%d'%t
@functools.lru_cache(None)
def adt(c,r,k):
	"""(heights 256x145 or None, holes, water list per chunk, buildings)"""
	f=struct.unpack_from('<8I',tiles(c),(r*64+k)*32); H={}; wat={}
	d=casc.get(f[0]) if f[0] else b''; i=0
	for t,a,n in casc.chunks(d):
		if t=='MCNK':
			fl,ix,iy=struct.unpack_from('<3I',d,a); pz=struct.unpack_from('<3f',d,a+0x68)
			hole=struct.unpack_from('<Q',d,a+0x14)[0] if fl&0x10000 else None; low=struct.unpack_from('<H',d,a+0x3C)[0]
			for t2,a2,n2 in casc.chunks(d,a+128,a+n):
				if t2=='MCVT': H[(iy,ix)]=(np.frombuffer(d,'<f4',145,a2)+pz[2],hole,low,pz)
			i+=1
		elif t=='MH2O':
			for j in range(256):
				o,m,at=struct.unpack_from('<3I',d,a+12*j)
				for l in range(m):
					ty,lvo,lo,hi,xo,yo,w,h,eb,ev=struct.unpack_from('<HHffBBBBII',d,a+o+24*l)
					if lvo>=42: lvf=LM.get(int(LT[LO.get(lvo,ty)]['MaterialID']),0) if lvo!=42 else 2
					else: lvf=lvo
					if ty==2 and lvo==42: lvf=2
					if lvo==42: xo,yo,w,h=(xo,yo,w,h) if w else (0,0,8,8)
					ex=None
					if eb: ex=np.unpackbits(np.frombuffer(d,'u1',(w*h+7)//8,a+eb),bitorder='little')[:w*h].reshape(h,w)
					hs=None
					if ev and lvf in(0,1,3): hs=np.frombuffer(d,'<f4',(w+1)*(h+1),a+ev).reshape(h+1,w+1)
					if hs is not None and not(np.isfinite(hs).all() and hs.min()>=lo-1 and hs.max()<=hi+1): BAD.append((c,r,k,j)); hs=np.where(np.isfinite(hs)&(hs>=lo-1)&(hs<=hi+1),hs,lo)   # corners of squares without water hold 0
					wat.setdefault((j//16,j%16),[]).append((lname(ty),lo,hi,xo,yo,w,h,ex,hs))
	b=[]; d=casc.get(f[1]) if f[1] else b''
	for t,a,n in casc.chunks(d):
		if t=='MODF':
			for j in range(n//64):
				v=struct.unpack_from('<II3f3f6fHHHH',d,a+64*j); b.append(v)
	return H,wat,b
BAD=[]
def where(x,y):
	r,k=tile(x,y); fx=(MID-x)-r*U; fy=(MID-y)-k*U
	cx=min(15,int(fx/CH)); cy=min(15,int(fy/CH)); return r,k,cx,cy,(fx-cx*CH)/Q,(fy-cy*CH)/Q
def ground(c,x,y):
	r,k,cx,cy,u,v=where(x,y); H=adt(c,r,k)[0].get((cx,cy))
	if not H: return None
	h,hole,low,_=H; i=min(7,int(u)); j=min(7,int(v))
	if (hole is not None and hole>>(i*8+j)&1) or (hole is None and low>>((i//2)*4+j//2)&1): return None
	u-=i; v-=j; A=lambda a,b:float(h[a*17+b]); m=float(h[i*17+9+j]); a,b,e,g=A(i,j),A(i,j+1),A(i+1,j),A(i+1,j+1)
	# four triangles round the middle
	du,dv=u-.5,v-.5
	if abs(du)>=abs(dv): p,q=(a,b) if du<0 else (e,g); w=abs(du)*2; s=(p+q)/2; return m+(s-m)*w+(q-p)*dv
	p,q=(a,e) if dv<0 else (b,g); w=abs(dv)*2; s=(p+q)/2; return m+(s-m)*w+(q-p)*du
def seas(c,x,y):
	"""terrain waters at x,y: [(kind, surface)]"""
	r,k,cx,cy,u,v=where(x,y); o=[]
	for n,lo,hi,xo,yo,w,h,ex,hs in adt(c,r,k)[1].get((cx,cy),()):
		i,j=int(u)-yo,int(v)-xo
		if 0<=i<h and 0<=j<w and (ex is None or ex[i,j]):
			if hs is None: s=lo
			else:
				a,b=u-int(u),v-int(v); s=float(hs[i,j]*(1-a)*(1-b)+hs[i+1,j]*a*(1-b)+hs[i,j+1]*(1-a)*b+hs[i+1,j+1]*a*b)
			o.append((n,s))
	return o
# ---- buildings
@functools.lru_cache(None)
def root(i):
	d=casc.get(i); g=[]; ids=[]; fl=0; n0=0; mats=None
	for t,a,n in casc.chunks(d):
		if t=='MOHD': n0=struct.unpack_from('<I',d,a+4)[0]; fl=struct.unpack_from('<H',d,a+60)[0]
		elif t=='MOGI': g=[struct.unpack_from('<I6fi',d,a+32*j) for j in range(n//32)]
		elif t=='GFID': ids=list(struct.unpack_from('<%dI'%(n//4),d,a))
	return fl,g[:n0],ids[:n0]
@functools.lru_cache(None)
def group(i,rf):
	"""flags, triangles (n,3,3) one can bump into, water (kind, corner, tiles, heights, there)"""
	d=casc.get(i); fl=0; V=I=P=None; liq=None; gl=0
	for t,a,n in casc.chunks(d):
		if t!='MOGP': continue
		fl=struct.unpack_from('<I',d,a+8)[0]; gl=struct.unpack_from('<I',d,a+52)[0]
		for t2,b,m in casc.chunks(d,a+68,a+n):
			if t2=='MOVT': V=np.frombuffer(d,'<f4',m//12*3,b).reshape(-1,3)
			elif t2=='MOVI': I=np.frombuffer(d,'<u2',m//6*3,b).reshape(-1,3)
			elif t2=='MOVX': I=np.frombuffer(d,'<u4',m//12*3,b).reshape(-1,3)
			elif t2=='MOPY': P=np.frombuffer(d,'u1',m//2*2,b).reshape(-1,2)[:,0]
			elif t2=='MPY2': P=np.frombuffer(d,'<u2',m//4*2,b).reshape(-1,2)[:,0]
			elif t2=='MLIQ':
				vx,vy,tx,ty,X,Y,Z,mt=struct.unpack_from('<4i3fH',d,b)
				hs=np.frombuffer(d,'u1',vx*vy*8,b+30).reshape(-1,8)[:,4:].copy().view('<f4').reshape(vy,vx)
				tf=np.frombuffer(d,'u1',tx*ty,b+30+vx*vy*8).reshape(ty,tx); liq=(X,Y,Z,hs,tf)
	T=np.zeros((0,3,3),'f8')
	if V is not None and I is not None and len(I):
		T=V[I.astype('i8')].astype('f8')
		if P is not None and len(P)>=len(T): p=P[:len(T)]; T=T[((p&8)>0)|(((p&0x20)>0)&((p&4)==0))]
	if liq:
		tf=liq[4]
		if rf&4 or gl>20: kind=lname(gl) if gl else None
		else: kind=None
		if kind is None:
			u=tf[(tf&15)!=15]; k=(int(np.bincount(u&3).argmax()) if len(u) else 0) if not (0<gl<=20 and gl!=15) else (gl-1)&3
			kind={0:'water',1:'sea',2:'lava',3:'slime'}[k]
			if fl&0x80000 and kind=='water': kind='sea'
		liq=(kind,)+liq
	return fl,T,liq,gl
@functools.lru_cache(None)
def mat(v):
	rx,ry,rz=(math.radians(a) for a in v[5:8]); ry+=math.pi
	c,s=math.cos,math.sin
	Z=np.array([[c(ry),-s(ry),0],[s(ry),c(ry),0],[0,0,1]]); Y=np.array([[c(rx),0,s(rx)],[0,1,0],[-s(rx),0,c(rx)]]); X=np.array([[1,0,0],[0,c(rz),-s(rz)],[0,s(rz),c(rz)]])
	sc=v[17]/1024 if v[14]&4 and v[17] else 1.0
	return Z@Y@X,np.array([MID-v[4],MID-v[2],v[3]]),sc
def box(v):
	"""the extents the file gives, in world yards"""
	a=v[8:14]; return MID-a[5],MID-a[2],MID-a[3],MID-a[0],a[1],a[4]   # x0,x1,y0,y1,z0,z1
def houses(c,x,y):
	"""everything of buildings above and under x,y: hits [(z, inside?, building, group)], waters [(kind, surface, building, group)]"""
	r,k=tile(x,y); hits=[]; wat=[]
	for v in adt(c,r,k)[2]:
		b=box(v)
		if not(b[0]-1<=x<=b[1]+1 and b[2]-1<=y<=b[3]+1): continue
		R,T,sc=mat(v); o=R.T@(np.array([x,y,0.])-T)/sc; dr=R.T@np.array([0,0,1.])/sc      # local point = o + z*dr
		rf,g,ids=root(v[0])
		z0,z1=b[4]-5,b[5]+5; pa,pb=o+z0*dr,o+z1*dr; lo=np.minimum(pa,pb)-1.; hi=np.maximum(pa,pb)+1.
		for gi,(q,i) in enumerate(zip(g,ids)):
			if not i or any(q[1+a]>hi[a] or q[4+a]<lo[a] for a in range(3)): continue
			fl,Tr,liq,gl=group(i,rf)
			if len(Tr):
				e1=Tr[:,1]-Tr[:,0]; e2=Tr[:,2]-Tr[:,0]; h=np.cross(dr,e2); a=(e1*h).sum(1); ok=np.abs(a)>1e-9; f=np.where(ok,1/np.where(ok,a,1),0)
				s=o-Tr[:,0]; u=f*(s*h).sum(1); qv=np.cross(s,e1); w=f*(qv@dr); t=f*(e2*qv).sum(1)
				for z in np.unique(np.round(t[ok&(u>=-1e-6)&(w>=-1e-6)&(u+w<=1+1e-6)],2)): hits.append((float(z),bool(fl&0x2000),v[1],gi))
			if liq:
				kind,X,Y,Z,hs,tf=liq
				# water lies nearly level: take local x,y at the height of the water's corner
				zz=((Z-o[2])/dr[2]) if abs(dr[2])>1e-6 else 0; p=o+zz*dr; a=(p[0]-X)/(Q); e=(p[1]-Y)/(Q)
				i,j=int(math.floor(e)),int(math.floor(a))
				if 0<=i<tf.shape[0] and 0<=j<tf.shape[1] and (tf[i,j]&15)!=15:
					z=(float(hs[i,j])-o[2])/dr[2]; wat.append((kind,float(z),v[1],gi))
	return hits,wat


# --- how far under ------------------------------------------------------------------------------------------------------
def under(c, x, y, z):
	"""Yards from the water's surface down to a thing at height z, or None when no water is over it."""
	g, (floors, pools) = ground(c, x, y), houses(c, x, y)
	below = [(a[0], a[1]) for a in floors if a[0] <= z + 1.5] + ([(g, False)] if g is not None and g <= z + 1.5 else [])
	floor, inside = max(below, default=(None, False))
	over = []
	for s in (a[1] for a in pools):
		if s < z - 1.5 and floor is not None and s < floor - .3: continue           # below the floor it stands on
		if any(z + 2 < a[0] < s - .3 for a in floors) or (g is not None and z + 3 < g < s): continue      # a floor between
		over.append(s)
	if not (g is not None and z < g - 3) and not inside:                       # (in a cave, in a house: not the land's water)
		over += [s for _, s in seas(c, x, y) if not (floor is not None and s < floor - .3)]
	return max(over) - z if over else None


def water(c, x, y):
	"""How deep the water is at x, y: from its surface down to the ground, through whatever stands in it. None: there is none."""
	g, (floors, pools) = ground(c, x, y), houses(c, x, y)
	tops = [s for _, s in seas(c, x, y)] + [a[1] for a in pools]
	if not tops: return None
	return max(tops) - min([z for z in [a[0] for a in floors] + ([g] if g is not None else []) if z < max(tops)], default=max(tops))


def depth(e):
	"""Yards under the surface for a place of the guide, or None when it is not surely under water."""
	if (water(e['c'], e['x'], e['y']) or 0) < DEEP: return None      # the arrow's own spot: you would wade there, or stand
	if e['id'] in HAND: return HAND[e['id']][0]
	spots = {}
	for x, y, z, who, _ in e['known']:
		k = (round(x, 1), round(y, 1), round(z, 1))
		if k not in spots or not who.startswith('item'): spots[k] = (math.hypot(x - e['x'], y - e['y']), x, y, z, who)
	near = [s for s in sorted(spots.values()) if s[0] <= REACH]
	if e['k'] != 'do': near = near[:1]
	yards = [under(e['c'], x, y, z) for _, x, y, z, _ in near]
	wet, deep = [u for u in yards if u is not None and u >= UNDER], sorted(u for u in yards if u is not None and u >= DEEP)
	if not deep or len(wet) < .9 * len(near) or len(deep) * 2 < len(near): return None
	return round(deep[len(deep) // 2], 1)


def write(places):
	"""places: [(c, x, y, yards or None, text)] of the whole guide"""
	wet = sorted((c, x, y, u, text) for c, x, y, u, text in places if u is not None)
	rows, left = [], []
	for c, x, y, u, text in wet:
		if any(a[0] == c and a[3] is None and math.hypot(a[1] - x, a[2] - y) <= SAME for a in places): left.append(text); continue
		if any(r[0] == c and math.hypot(r[1] - x, r[2] - y) < .1 for r in rows): continue      # two goals, one spot
		rows.append((c, x, y, u, text))
	with open(OUT, 'w', encoding='utf-8') as fh:
		fh.write(LUA % '\n'.join('\t%d, %.1f, %.1f, %.1f,%s-- %s' % (c, x, y, u, ' ' * max(1, 34 - len('%d, %.1f, %.1f, %.1f,' % (c, x, y, u))), text.split(':')[0]) for c, x, y, u, text in rows))
	print(len(wet), 'surely under water,', len(rows), 'spots written; left out, the spot is shared with something dry:', left)


LUA = """-- The places of the guide that lie under water, and how deep: the arrow says "dive" there (Arrow.lua, NR.roads.dive).
-- Only those that surely do: where the thing stands is known with its height (cMaNGOS classic-db and the game's own files),
-- and so is the water over it (the game's own files). Made by questdb/tools/inside/make_dive.py; how, is told there.
local NR = _G.EmbertraceInsideHost or select(2, ...)
if not NR then return end

-- land, world x, world y, yards under the surface
local SEA = {
%s
}

-- How many yards under the surface the place at x, y lies; nil: not at all, or nobody knows.
function NR.dives(c, x, y)
	for i = 1, #SEA, 4 do
		if SEA[i] == c and (SEA[i + 1] - x) ^ 2 + (SEA[i + 2] - y) ^ 2 <= 1 then return SEA[i + 3] end
	end
end
"""


def main():
	a = argparse.ArgumentParser()
	a.add_argument('work')
	a.add_argument('--part', default=None)
	a.add_argument('--write', action='store_true')
	a = a.parse_args()
	if not a.write:
		part, parts = (int(v) for v in (a.part or '0/1').split('/'))
		open_work(a.work)
		with open(os.path.join(a.work, 'stops.pkl'), 'rb') as fh: stops = pickle.load(fh)
		out = []
		for e in stops:
			t = tile(e['x'], e['y'])
			if (t[0] * 64 + t[1]) % parts == part: out.append((e['c'], e['x'], e['y'], depth(e), e['text']))      # (by map tile: each is read once)
		with open(os.path.join(a.work, 'dive-%d.json' % part), 'w', encoding='utf-8') as fh: json.dump({'parts': parts, 'places': out}, fh)
		print(len(out), 'places,', sum(p[3] is not None for p in out), 'under water')
		return
	got = []
	for f in glob.glob(os.path.join(a.work, 'dive-*.json')):
		with open(f, encoding='utf-8') as fh: got.append(json.load(fh))
	assert got and len(got) == got[0]['parts'], 'not every part is there'
	write([tuple(p) for g in got for p in g['places']])


if __name__ == '__main__': main()
