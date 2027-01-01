"""What the ground must keep: the places the guides send you to, the ends of every lift, boat, zeppelin and portal, and the
floor people and things stand on where there is more than one."""
import json, math, os, re, sys
import numpy as np
import lupa.lua51 as lua51
from .base import ROOT, SPF, work

CAMP = 120.0      # yards: route spots this near one another are one place
MAPS = {int(k): v for k, v in json.load(open(os.path.join(ROOT, 'route', 'map_sizes.json')))['maps'].items() if len(v) >= 7}


def world(m, x, y):
	w, h, c, x0, y0, x1, y1 = MAPS[m]
	return c, x1 - (y / 100) * (x1 - x0), y1 - (x / 100) * (y1 - y0)


def lua_rows(path, pat):
	with open(path, encoding='utf-8') as fh:
		return re.findall(pat, fh.read())


def places():
	"""{continent: [(x, y, kind)]} in world yards."""
	data = os.path.join(ROOT, 'addon', 'NakisEmber', 'Data')
	pts = []

	def add(m, x, y, kind):
		if m in MAPS:
			c, wx, wy = world(m, x, y)
			pts.append((c, wx, wy, kind))
	for m, x, y in lua_rows(os.path.join(data, 'Flights.lua'), r'\[\d+\] = \{ (\d+), ([\d.]+), ([\d.]+),'):
		add(int(m), float(x), float(y), 'flight')
	for m, x, y in lua_rows(os.path.join(data, 'Inns.lua'), r'\{ (\d+), ([\d.]+), ([\d.]+), "'):
		add(int(m), float(x), float(y), 'inn')
	towns = lua_rows(os.path.join(data, 'Towns.lua'), r'NR\.towns = "([^"]*)"')[0]
	for m, x, y in re.findall(r'(\d+),([\d.]+),([\d.]+),\d+,[HA],', towns):
		add(int(m), float(x), float(y), 'town')
	seeds = lua_rows(os.path.join(data, 'Gates.lua'), r'NR\.gateSeeds = "([^"]*)"')[0]
	for a, ax, ay, b, bx, by in re.findall(r'(\d+),([\d.]+),([\d.]+),(\d+),([\d.]+),([\d.]+);', seeds):
		add(int(a), float(ax), float(ay), 'gate')
		add(int(b), float(bx), float(by), 'gate')
	for d in (json.load(open(os.path.join(ROOT, 'questdb', 'data', 'dungeons.json'))).get('instances') or {}).values():
		for p in d.get('doors') or []:
			add(int(p[0]), float(p[1]), float(p[2]), 'door')
	fixed = len(pts)
	import ledger
	spots = []
	for r in ledger.load_routes().values():
		for s in r['steps']:
			p = s.get('pos')
			if p and int(p[0]) in MAPS:
				c, wx, wy = world(int(p[0]), float(p[1]), float(p[2]))
				spots.append((c, wx, wy))
	# group route spots into camps (a place already listed counts as the camp's middle)
	grid = {}
	for c, x, y, k in pts:
		grid.setdefault((c, int(x // CAMP), int(y // CAMP)), []).append((x, y))
	for c, x, y in spots:
		i, j = int(x // CAMP), int(y // CAMP)
		if any(math.hypot(x - a, y - b) <= CAMP for di in (-1, 0, 1) for dj in (-1, 0, 1) for a, b in grid.get((c, i + di, j + dj), ())):
			continue
		grid.setdefault((c, i, j), []).append((x, y))
		pts.append((c, x, y, 'spot'))
	out = {}
	for c, x, y, k in pts:
		out.setdefault(c, []).append((x, y, k))
	print('places', {c: len(v) for c, v in out.items()}, 'of which fixed', fixed)
	return out


def landings():
	"""Every landing of every lift and tram: (number, continent, x, y, z, site, which end)."""
	out = []
	text = open(os.path.join(SPF, 'Data', 'Transports.lua'), encoding='utf-8').read().split('ns.Lifts')[0]
	for m in re.finditer(r'ns\.Docks\[(\d+)\] = \{(.*?)\n?\}\n\n', text, re.S):
		b = m.group(2)
		f = lambda k: re.search(r'\b' + k + r' = ("?)([^",}\n]+)\1', b).group(2)
		at = re.search(r'walk = \{ map = (\d+), x = ([-\d.]+), y = ([-\d.]+), z = ([-\d.]+)', b)
		x = [float(at.group(i)) for i in (2, 3, 4)] if at else [float(f(k)) for k in 'xyz']
		out.append((int(m.group(1)), int(f('map')), *x, re.search(r'site = "([^"]*)"', b).group(1), re.search(r'name = "([^"]*)"', b).group(1)))
	return out


def wanted():
	"""{ places, docks }, made once a build."""
	path = work('places.json')
	if not os.path.exists(path):
		json.dump({'places': {str(k): v for k, v in places().items()}, 'docks': landings()}, open(path, 'w'))
	return json.load(open(path))


# --- boats, zeppelins, portals ----------------------------------------------------------------------
def tab():
    L=lua51.LuaRuntime(unpack_returned_tuples=True); ns=L.eval('{}')
    for f in ('Routes.lua','Transports.lua','Portals.lua'): L.eval('function(s,ns) assert(loadstring(s))("x",ns) end')(open(os.path.join(SPF, 'Data', f)).read(),ns)
    return ns
def boats(ns): return {i:(ns.Docks[i].map,)+(tuple(ns.Docks[i].walk[k] for k in 'xyz') if ns.Docks[i].walk else tuple(ns.Docks[i][k] for k in 'xyz'))+(ns.Docks[i].walk is not None,) for i in range(1,26)}
def portals(ns): return [(p.name,p.kind,p.faction,p.raceID,p['from'].map,p['from'].x,p['from'].y,p['from'].z,p.to.map,p.to.x,p.to.y,p.to.z) for p in ns.Portals.values()]


# --- the floors things stand on ---------------------------------------------------------------------
# Towns that stand right over a cave, in zones whose people's heights nobody has written down: what a quest there wants is
# up in the town. { continent, map, x, y (percent), yards round it }
TOWNS=[(0,2548,47.3,49.6,150.0)]      # Sunnyglade in Riverglades ("Help Fuzzle escape Sunnyglade"), over the ogres' halls
def intown(c):
    """-> f(x, y): does the spot lie in one of them?"""
    l=[]
    for k,m,x,y,r in TOWNS:
        if k==c: x0,y0,x1,y1=MAPS[m][3:7]; l.append((x1-y/100*(x1-x0),y1-x/100*(y1-y0),r))
    return (lambda x,y: any((x-a)**2+(y-b)**2<=r*r for a,b,r in l)) if l else None
CITIES=(1453,1454,1455,1456,1457,1458)
def incity(c,x,y):
    """which of the spots (arrays) lie in a capital: there every floor counts, a terrace over the edge of another too"""
    o=np.zeros(len(x),bool)
    for m in CITIES:
        k,x0,y0,x1,y1=MAPS[m][2:7]
        if k==c: o|=(x>x0)&(x<x1)&(y>y0)&(y<y1)
    return o
NEAR=60.0      # yards: a quest giver our data puts this near the spawn whose height is known stands as high as there
def givers(c):
    """Who gives and takes quests, as high as cMaNGOS has them (questdb/data/spawn-heights.lua): the maps' own list leaves many of them
    out (William Pestle in Goldshire's inn, Gar'Thok in Razor Hill). At the spawn, and where our own data puts them."""
    with open(os.path.join(ROOT,'questdb','data','spawn-heights.lua'),encoding='utf-8') as fh: text=fh.read()
    npcs=json.load(open(os.path.join(ROOT,'questdb','data','npcs.json'),encoding='utf-8')); out=[]
    for i,v in re.findall(r'^(\d+):([-\d.,]+)$',text,re.M):
        v=[float(x) for x in v.split(',')]; sp=[tuple(v[k+1:k+4]) for k in range(0,len(v)-3,4) if v[k]==c]; out+=sp
        for m,x,y in (npcs.get(i) or {}).get('pos') or []:
            if m not in MAPS: continue
            k,wx,wy=world(m,x,y); l=[(math.hypot(a-wx,b-wy),z) for a,b,z in sp] if k==c else []
            if l and min(l)[0]<=NEAR: out.append((wx,wy,min(l)[1]))
    return out
def things(c):
    out=givers(c); m=None
    for l in open(os.path.join(SPF, 'Data', 'Heights.lua')):
        a=re.match(r'\t\[(\d+)\] = \{',l)
        if a: m=int(a[1]); continue
        a=re.match(r'\t\t\[\d+\] = "(.*)",?',l)
        if a and m==c: v=[int(x) for x in a[1].split()]; out+=[tuple(v[i:i+3]) for i in range(0,len(v),3)]
    ns=tab()
    for i,(m,x,y,z,w) in boats(ns).items():
        if m==c: x,y,z=(ns.Docks[i].x,ns.Docks[i].y,ns.Docks[i].z-17) if i in (3,4,11,12,13,14) else (x,y,z); out.append((x,y,z))
    for q in portals(ns):
        if q[3]: continue
        for m,x,y,z in (q[4:8],q[8:12]):
            if m==c: out.append((x,y,z))
    return sorted(set(out))
class Nodes:
    def __init__(s,a):
        s.x0,s.y0,s.cs=a['meta'][4:7]; s.GY=int(a['meta'][3]); s.cell=a['gx'].astype(np.int64)*s.GY+a['gy']; s.o=np.argsort(s.cell,kind='stable'); s.sc=s.cell[s.o]; s.z=a['z']; s.val=a['val']
    def at(s,q): i,j=np.searchsorted(s.sc,q),np.searchsorted(s.sc,q,'right'); return s.o[i:j]
    def of(s,x,y,z,lim=5.0):
        """the full map's node a thing at x, y, z stands on (its own square first, then the ones round it)"""
        ci,cj=int((x-s.x0)//s.cs),int((y-s.y0)//s.cs); best=None
        for r in (0,1):
            for i in range(ci-r,ci+r+1):
                for j in range(cj-r,cj+r+1):
                    if max(abs(i-ci),abs(j-cj))!=r: continue
                    for n in s.at(i*s.GY+j):
                        dz=abs(float(s.z[n])-z)
                        if s.val[n]>0 and dz<=lim and (best is None or dz<best[0]): best=(dz,int(n))
            if best: return best[1]
