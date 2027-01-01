-- helpers over Shortest Path Forever's decoded grid (GPL-3.0-or-later; read-only use of its public-ish tables)
local G = NS.PathGrid
function layersAt(map, x, y)
  local st = G.State(map)
  if not st then return nil end
  local k, lc = G.locate(st, x, y)
  if not k then return nil end
  local val = G.grid(st, k)
  if not val then return nil end
  local out = {}
  local at = st.at[k]
  local zs = st.z[k]
  if val[lc + 1] ~= 0 then out[#out+1] = { layer = 0, node = lc, z = zs[lc + 1], wet = val[lc+1] == 2 } end
  local first = at and at[-(lc + 1)]
  local node = first
  local i = 1
  while node and at[node + 1] == lc do
    out[#out+1] = { layer = i, node = node, z = zs[node + 1] }
    node = node + 1 i = i + 1
  end
  for _, e in ipairs(out) do
    local h, kind = G.ceiling(map, x, y, e.z)
    e.ceil, e.kind = h, kind
    e.cover = h and (h - e.z) or nil
  end
  return out
end

-- Is this spot under cover (a roof, a cave ceiling, a tree room)? The layer nearest to height z decides.
function coveredAt(map, x, y, z)
  local ls = layersAt(map, x, y)
  if not ls or #ls == 0 then return false, 0 end
  local best, bd
  for _, e in ipairs(ls) do
    local d = math.abs((e.z or 0) - (z or e.z or 0))
    if not bd or d < bd then best, bd = e, d end
  end
  if not best then return false, 0 end
  local cov = (best.kind == "structure" or best.kind == "terrain") and best.cover and best.cover > 3
  return cov and true or false, best.z
end

-- Every layer of the cell at (x, y) that stands under cover: -> { z, ... } (a cave under a hill has one)
function coveredZs(map, x, y)
  local out = {}
  local ls = layersAt(map, x, y)
  if ls then
    for _, e in ipairs(ls) do
      if (e.kind == "structure" or e.kind == "terrain") and e.cover and e.cover > 3 then out[#out + 1] = e.z end
    end
  end
  return out
end

-- The open spot nearest to (x, y) within `reach` yards, for a start point: -> x, y, z or nil
function openNear(map, x, y, reach)
  for r = 0, reach, 6 do
    for k = 0, (r == 0 and 0 or 7) do
      local a = k * math.pi / 4
      local px, py = x + r * math.cos(a), y + r * math.sin(a)
      local ls = layersAt(map, px, py)
      if ls and #ls > 0 then
        local e = ls[1]
        local cov = coveredAt(map, px, py, e.z)
        if cov == false and not e.wet then return px, py, e.z end
      end
    end
  end
end

-- Walk from an open start (sx, sy, sz) to a covered target (tx, ty, tz) and find where the cover that holds the
-- target begins: the last open sample of the walk before cover runs to its end. A building or arch passed on the
-- way is not it. -> mx, my, mz or nil
function wayIn(map, sx, sy, sz, tx, ty, tz)
  local pts = NS.Path.FindSync(map, { map = map, x = sx, y = sy, z = sz }, { map = map, x = tx, y = ty, z = tz })
  if not pts or #pts < 2 then return nil end
  local last = sz or pts[1].z or 0
  local zs = {}
  for i, p in ipairs(pts) do
    if p.z then last = p.z end
    zs[i] = last
  end
  zs[#pts] = pts[#pts].z or tz or zs[#pts]
  local samples = {}
  for i = 1, #pts - 1 do
    local a, b = pts[i], pts[i + 1]
    local az, bz = zs[i], zs[i + 1]
    local len = math.sqrt((b.x - a.x) ^ 2 + (b.y - a.y) ^ 2)
    local n = math.max(1, math.ceil(len / 2))
    for s = 0, n - 1 do
      local u = s / n
      local px, py, pz = a.x + (b.x - a.x) * u, a.y + (b.y - a.y) * u, az + (bz - az) * u
      samples[#samples + 1] = { px, py, pz, (coveredAt(map, px, py, pz)) and true or false, len / n }
    end
  end
  samples[#samples + 1] = { pts[#pts].x, pts[#pts].y, zs[#pts], (coveredAt(map, pts[#pts].x, pts[#pts].y, zs[#pts])) and true or false, 0 }
  local tail = 0
  for i = #samples, 1, -1 do
    local sm = samples[i]
    if not sm[4] then
      if tail >= 2 then return sm[1], sm[2], sm[3] end
      return nil
    end
    tail = tail + sm[5]
  end
  return nil    -- covered from the very start: no way in seen
end
