"""One continent of Shortest Path Forever's walking maps as flat tables: every node (square, height, kind, road, what is
over it), every step between them, and which piece of land each belongs to."""
import re, sys, time
import numpy as np
from scipy.sparse import csr_matrix
from scipy.sparse.csgraph import connected_components
from .base import SPF, work

LUA = '''
G = NS.PathGrid
function info(map) local st = G.State(map) return st.C, st.ny, st.GX, st.GY, st.x0, st.y0, st.cs, st.fmt, st.swim end
local DX, DY = G.DX, G.DY
local pack = string.pack
function nodesOf(map, k)
  local st = G.State(map)
  local val = G.grid(st, k)
  if not val then return nil end
  local C = st.C
  local z, at = st.z[k], st.at[k]
  local road = G.roads(st, k)
  local out, n = {}, 0
  local N = C * C
  local cnt = #val
  local maxn = N
  while at[maxn + 1] do maxn = maxn + 1 end
  for node = 0, maxn - 1 do
    local lc = node < N and node or at[node + 1]
    n = n + 1
    local r = 0
    if road and (val[node+1] or 0) ~= 0 then r = G.roadNode(st, k, node) end
    out[n] = pack("<i4i4i4f f", lc, node < N and -1 or at[-(lc + 1)], val[node + 1] or 0, z[node + 1] or 0, r)
  end
  return table.concat(out), maxn
end
function edgesOf(map, k)
  local st = G.State(map)
  local val = G.grid(st, k)
  if not val then return nil end
  local C, ny = st.C, st.ny
  local N = C * C
  local out, n = {}, 0
  local at = st.at[k]
  local maxn = N
  while at[maxn + 1] do maxn = maxn + 1 end
  local kx, ky = k // ny, k % ny
  for node = 0, maxn - 1 do
    local lc = node < N and node or at[node + 1]
    val = G.grid(st, k)
    if val[node + 1] ~= 0 then
      local gx, gy = kx * C + lc // C, ky * C + lc % C
      if node < N then
        local mask = st.moves[k][node + 1]
        for d = 0, 7 do
          if (mask >> d) & 1 == 1 then
            local tx, ty = gx + DX[d], gy + DY[d]
            if tx >= 0 and ty >= 0 and tx < st.GX and ty < st.GY then
              n = n + 1
              out[n] = pack("<i4i4i4i4", node, (tx // C) * ny + ty // C, (tx % C) * C + ty % C, 0)
            end
          end
        end
      end
      local l = st.links[k][node + 1]
      if l then
        local h = st.z[k][node + 1]
        for e = 1, #l do
          local entry = l[e]
          local tx, ty = gx + entry % 16 - 8, gy + (entry // 16) % 16 - 8
          if tx >= 0 and ty >= 0 and tx < st.GX and ty < st.GY then
            local tk, tlc = (tx // C) * ny + ty // C, (tx % C) * C + ty % C
            if G.grid(st, tk) then
              local v = G.surface(st, tk, tlc, (entry // 256) % 64 - 1, h)
              if v then
                n = n + 1
                out[n] = pack("<i4i4i4i4", node, tk, v, (entry // 16384) % 4096 + ((entry >= G.FREE) and 65536 or 0) + (((entry // 2^26) % 2 == 1) and 131072 or 0))
              end
            end
          end
        end
      end
    end
  end
  return table.concat(out), n
end
function coverOf(map, k)
  local st = G.State(map)
  local val = G.grid(st, k)
  if not val then return nil end
  local C, N = st.C, st.C * st.C
  local z, at = st.z[k], st.at[k]
  local maxn = N
  while at[maxn + 1] do maxn = maxn + 1 end
  local kx, ky = k // st.ny, k % st.ny
  local out = {}
  for node = 0, maxn - 1 do
    local r = 0
    if val[node + 1] ~= 0 then
      local lc = node < N and node or at[node + 1]
      local x = st.x0 + (kx * C + lc // C + 0.5) * st.cs
      local y = st.y0 + (ky * C + lc % C + 0.5) * st.cs
      local h, kind = G.ceiling(map, x, y, z[node + 1])
      if h and h - z[node + 1] > 3 then r = kind == "structure" and 1 or kind == "terrain" and 2 or 3 end
    end
    out[node + 1] = string.char(r)
  end
  return table.concat(out)
end
'''


def router(m):
	import spf_router
	L, _ = spf_router.make((m,), root=SPF)
	L.execute(LUA)
	return L


def read(m):
	t = time.time()
	L = router(m)
	C, ny, GX, GY, x0, y0, cs, fmt, swim = L.globals().info(m)
	C, ny, GX, GY = int(C), int(ny), int(GX), int(GY)
	print(C, ny, GX, GY, x0, y0, cs, 'fmt', fmt, 'swim', swim, flush=True)
	K = (GX // C) * ny
	nodes, off = [], np.zeros(K + 1, np.int64)
	for k in range(K):
		r = L.globals().nodesOf(m, k)
		if r:
			b, n = r
			a = np.frombuffer(b, dtype=np.dtype([('lc', '<i4'), ('first', '<i4'), ('val', '<i4'), ('z', '<f4'), ('road', '<f4')])).copy()
			gx = (k // ny) * C + a['lc'] // C
			gy = (k % ny) * C + a['lc'] % C
			nodes.append(np.rec.fromarrays([gx.astype('<i4'), gy.astype('<i4'), a['val'], a['z'], a['road']], names='gx,gy,val,z,road'))
			off[k + 1] = len(a)
	off = np.cumsum(off)
	print('nodes', off[-1], time.time() - t, flush=True)
	src_, dst_, cost_ = [], [], []
	for k in range(K):
		if off[k + 1] == off[k]: continue
		r = L.globals().edgesOf(m, k)
		b, n = r
		if not n: continue
		e = np.frombuffer(b, dtype='<i4').reshape(-1, 4)
		ok = off[e[:, 1] + 1] > off[e[:, 1]]
		e = e[ok]
		src_.append(off[k] + e[:, 0]); dst_.append(off[e[:, 1]] + e[:, 2]); cost_.append(e[:, 3])
	N = np.concatenate(nodes)
	S = np.concatenate(src_).astype(np.int32); D = np.concatenate(dst_).astype(np.int32); W = np.concatenate(cost_).astype(np.int32)
	np.savez(work('g%d.npz' % m), gx=N['gx'], gy=N['gy'], val=N['val'].astype(np.int8), z=N['z'], road=N['road'], s=S, d=D, w=W, meta=np.array([C, ny, GX, GY, x0, y0, cs, swim], float))
	print('edges', len(S), 'nonzero cost', (W & 65535 > 0).sum(), time.time() - t)
	parts = []
	for k in range(K):
		b = L.globals().coverOf(m, k)
		if b: parts.append(np.frombuffer(b, np.uint8))
	a = np.concatenate(parts); assert len(a) == len(N)
	np.save(work('c%d.npy' % m), a)
	plain = ((W & 65535) == 0) | ((W & 131072) > 0)              # (steps on foot: no drop, no swim that costs)
	_, lab = connected_components(csr_matrix((np.ones(plain.sum(), np.int8), (S[plain], D[plain])), shape=(len(N), len(N))), directed=True, connection='strong')
	np.save(work('l%d.npy' % m), lab.astype(np.int32))


def load(c):
	g = np.load(work('g%d.npz' % c)); a = {k: g[k] for k in g.files}
	a['lab'], a['cover'] = np.load(work('l%d.npy' % c)), np.load(work('c%d.npy' % c))
	return a
