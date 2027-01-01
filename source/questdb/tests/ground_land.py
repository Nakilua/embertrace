"""The shipped ground, read by itself (not by the addon's Lua), and somebody who runs over it.

`Land(c)` unpacks addon/NakisRoad_Ground*/Ground_<c>.lua; `Runner` runs over it square by square at a set
speed, turning to wherever the arrow points: it cannot go where the ground says no, slides along what it
runs into, and changes floors only where the ground has a way. Made for test_ground.py and test_arrow_steady.py.
"""
import base64, collections, heapq, math, os, re, struct, zlib
import lupa.lua51 as lua51

HERE = os.path.dirname(os.path.abspath(__file__))
ADDONS = os.path.join(HERE, '..', '..', 'addon')
FILES = {0: 'NakisEmber_GroundEast', 2991: 'NakisEmber_GroundEast', 1: 'NakisEmber_GroundWest'}
DX, DY, BACK = (1, -1, 0, 0, 1, 1, -1, -1), (0, 0, 1, -1, 1, -1, 1, -1), (1, 0, 3, 2, 7, 6, 5, 4)
SIDE_COST = {1: (12, 17), 2: (8, 11), 3: (24, 34)}      # ground, road, water: straight and aslant


def path(c):
	return os.path.join(ADDONS, FILES[c], 'Ground_%d.lua' % c)


class Land:
	kept = {}

	@classmethod
	def get(cls, c):
		if c not in cls.kept: cls.kept[c] = cls(c)
		return cls.kept[c]

	def __init__(self, c):
		L = lua51.LuaRuntime(encoding='latin-1')
		with open(path(c), encoding='latin-1') as fh: L.execute(fh.read())
		t = L.eval('NakisRoadGround[%d]' % c)
		self.c, self.side, self.nx, self.ny, self.x0, self.y0, self.cs = c, t.side, t.nx, t.ny, t.x0, t.y0, t.cs
		un = lambda s: base64.b64decode(s)
		self.dir, self.pts, self.lines = (zlib.decompress(un(t[k])) for k in ('dir', 'pts', 'lines'))
		self.stands, self.raw = zlib.decompress(un(t.stands)), un(t.tiles)
		self.up, self.hdir, self.high = t.up, t.hdir and zlib.decompress(un(t.hdir)), t.high and un(t.high)
		self.tile, self.tall = {}, {}

	def of(self, tx, ty):
		"""One tile: walls, kinds, { square: { level: { from level: sides } } }"""
		key = (tx, ty)
		if key in self.tile: return self.tile[key]
		out = None
		if 0 <= tx < self.nx and 0 <= ty < self.ny:
			o = (tx * self.ny + ty) * 7
			at, n = int.from_bytes(self.dir[o:o + 3], 'big'), int.from_bytes(self.dir[o + 3:o + 5], 'big')
			if n:
				s, N = zlib.decompress(self.raw[at:at + n]), self.side ** 2
				p, count, recs, c = 2 * N + 2, struct.unpack_from('>H', s, 2 * N)[0], [], 0
				while len(recs) < count:
					c += s[p]
					if s[p] < 255: recs.append(c)
					p += 1
				heads, p = s[p:p + count], p + count
				marks, extra, i = sum(v >> 4 for v in heads), collections.defaultdict(dict), 0
				for c, v in zip(recs, heads):
					extra[c][v & 7] = {s[p + j]: s[p + marks + j] for j in range(i, i + (v >> 4))}
					i += v >> 4
				out = (s[:N], s[N:2 * N], extra)
		self.tile[key] = out
		return out

	def square(self, x, y): return int((x - self.x0) // self.cs), int((y - self.y0) // self.cs)
	def middle(self, gx, gy): return self.x0 + (gx + 0.5) * self.cs, self.y0 + (gy + 0.5) * self.cs

	def look(self, gx, gy):
		t = self.of(gx // self.side, gy // self.side)
		c = (gx % self.side) * self.side + gy % self.side
		return t, c

	def height(self, gx, gy, level=0):
		"""How high this floor of this square lies, in yards that start over every 256 steps (None: not there)."""
		t, c = self.look(gx, gy)
		if not t or level not in self.levels(gx, gy): return None
		key = (gx // self.side, gy // self.side)
		if key not in self.tall:
			o = (key[0] * self.ny + key[1]) * 5
			at, n = int.from_bytes(self.hdir[o:o + 3], 'big'), int.from_bytes(self.hdir[o + 3:o + 5], 'big')
			self.tall[key] = zlib.decompress(self.high[at:at + n]), {q: i for i, q in enumerate((c, l) for c in sorted(t[2]) for l in sorted(t[2][c]))}
		h, slot = self.tall[key]
		return self.up * (h[self.side ** 2 + slot[c, level]] if level else h[c])

	def over(self, a, b):
		"""Yards b lies above a (each gx, gy, level)."""
		p, q = self.height(*a), self.height(*b)
		w = 256 * self.up
		return None if p is None or q is None else (q - p + w / 2) % w - w / 2

	def levels(self, gx, gy):
		t, c = self.look(gx, gy)
		if not t: return []
		return ([0] if t[1][c] else []) + sorted(k for k in t[2].get(c, {}) if k)

	def kind(self, gx, gy, level):
		t, c = self.look(gx, gy)
		return 1 if level else t[1][c] if t else 0

	def steps(self, gx, gy, level):
		"""Every step from this floor of this square: [(side, level there)]"""
		for k in range(8):
			nx, ny = gx + DX[k], gy + DY[k]
			t, c = self.look(nx, ny)
			if not t: continue
			back = 1 << BACK[k]
			if level == 0 and t[1][c] and not t[0][c] & back: yield k, 0
			for there, frm in t[2].get(c, {}).items():
				if frm.get(level, 0) & back: yield k, there

	def cost(self, gx, gy, level, k):
		return SIDE_COST[self.kind(gx, gy, level)][k > 3]

	def field(self, goals, limit=1e9, stop=None):
		"""The cost to the goals from every (gx, gy, level) round them, walked backwards."""
		D, q = {}, []
		for g in goals: D[g] = 0; heapq.heappush(q, (0, g))
		while q:
			d, u = heapq.heappop(q)
			if d > D[u] or d > limit: continue
			if stop is not None and u == stop: break
			gx, gy, level = u
			t, c = self.look(gx, gy)
			for k in range(8):                       # from the neighbour at side k into u
				nx, ny = gx + DX[k], gy + DY[k]
				if level == 0:
					ok = [0] if self.kind(nx, ny, 0) and not t[0][c] >> k & 1 else []
				else: ok = []
				ok += [f for f, mask in t[2].get(c, {}).get(level, {}).items() if mask >> k & 1 and (f or self.kind(nx, ny, 0))]
				for f in set(ok):
					v, w = (nx, ny, f), d + (self.cost(nx, ny, f, k) + self.cost(gx, gy, level, k)) / 2
					if w < D.get(v, 1e18): D[v] = w; heapq.heappush(q, (w, v))
		return D


class Runner:
	"""Runs over the land at `speed` yards a second toward wherever it is told, as far as the ground lets it."""
	def __init__(self, land, x, y, level=0, D=None):
		self.land, self.x, self.y, self.level = land, x, y, level
		self.ran, self.D = 0, D

	def into(self, x, y):
		"""The floor stepped onto from here to (x, y), or None: a wall, a drop, no ground. Where two begin side by side
		you see which of them goes on (D, what it costs from there); else you stay on your own."""
		a, b = self.land.square(self.x, self.y), self.land.square(x, y)
		if a == b: return self.level
		best, D = None, self.D or {}
		for k, there in self.land.steps(a[0], a[1], self.level):
			if (a[0] + DX[k], a[1] + DY[k]) == b and (best is None or there == self.level): best = there
		for k, there in self.land.steps(a[0], a[1], self.level) if D else ():
			if (a[0] + DX[k], a[1] + DY[k]) == b and D.get((*b, there), 1e9) < D.get((*b, best), 1e9) - 15: best = there
		return best

	def run(self, tx, ty, yards):
		"""-> yards gained; slides along what is in the way."""
		left, gained = yards, 0
		while left > 1e-6:
			s = min(left, 1.0)
			left -= s
			d = math.hypot(tx - self.x, ty - self.y)
			if d < 0.3: break
			ux, uy = (tx - self.x) / d, (ty - self.y) / d
			for turn in (0, 20, -20, 45, -45, 70, -70):      # straight on, else along the wall with what is left of the speed
				a = math.radians(turn)
				vx, vy = ux * math.cos(a) - uy * math.sin(a), ux * math.sin(a) + uy * math.cos(a)
				n = s * math.cos(a)
				x, y = self.x + vx * n, self.y + vy * n
				level = self.into(x, y)
				if level is not None:
					self.x, self.y, self.level = x, y, level
					self.ran += n; gained += n
					break
		return gained
