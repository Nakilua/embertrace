// mesh.mjs in.bin out.json cfg.json : triangles -> polygons people can walk on (Recast). in.bin: uint32 n, float32 9*n (x, y up, z), uint8 n (0 only in the way, else the kind of floor)
import fs from 'fs';
import { init, Recast, createRcConfig, RecastBuildContext, VerticesArray, TrianglesArray, TriangleAreasArray, allocHeightfield, createHeightfield, markWalkableTriangles, rasterizeTriangles, filterLowHangingWalkableObstacles, filterLedgeSpans, filterWalkableLowHeightSpans, allocCompactHeightfield, buildCompactHeightfield, freeHeightfield, erodeWalkableArea, medianFilterWalkableArea, buildDistanceField, buildRegions, buildRegionsMonotone, buildLayerRegions, allocContourSet, buildContours, allocPolyMesh, buildPolyMesh, calcGridSize, freeCompactHeightfield, freeContourSet, freePolyMesh } from '@recast-navigation/core';
await init();
export function mesh(pos, area, cfg) {
  const n = area.length, idx = new Int32Array(3 * n); for (let i = 0; i < 3 * n; i++) idx[i] = i;
  let lo = [Infinity, Infinity, Infinity], hi = [-Infinity, -Infinity, -Infinity];
  for (let i = 0; i < pos.length; i++) { const k = i % 3; if (pos[i] < lo[k]) lo[k] = pos[i]; if (pos[i] > hi[k]) hi[k] = pos[i]; }
  if (cfg.bounds) { lo[0] = cfg.bounds[0]; lo[2] = cfg.bounds[1]; hi[0] = cfg.bounds[2]; hi[2] = cfg.bounds[3]; }
  lo[1] -= 1; hi[1] += 4;
  const ctx = new RecastBuildContext(), g = calcGridSize(lo, hi, cfg.cs), V = new VerticesArray(), T = new TrianglesArray(), A = new TriangleAreasArray();
  V.copy(pos); T.copy(idx); A.resize(n); const hf = allocHeightfield(); const climb = Math.round(cfg.climb / cfg.ch), head = Math.ceil(cfg.head / cfg.ch);
  if (!createHeightfield(ctx, hf, g.width, g.height, lo, hi, cfg.cs, cfg.ch)) throw new Error('heightfield');
  markWalkableTriangles(ctx, cfg.slope, V, 3 * n, T, n, A);
  for (let i = 0; i < n; i++) if (A.raw.get_data ? A.get(i) : A.get(i)) A.set(i, area[i]);
  rasterizeTriangles(ctx, V, 3 * n, T, A, n, hf, climb); A.destroy(); V.destroy(); T.destroy();
  filterLowHangingWalkableObstacles(ctx, climb, hf); if (cfg.ledges) filterLedgeSpans(ctx, head, climb, hf); filterWalkableLowHeightSpans(ctx, head, hf);
  const chf = allocCompactHeightfield(); if (!buildCompactHeightfield(ctx, head, climb, hf, chf)) throw new Error('compact'); freeHeightfield(hf);
  if (cfg.radius > 0) erodeWalkableArea(ctx, cfg.radius, chf);
  if (cfg.median) medianFilterWalkableArea(ctx, chf);
  buildDistanceField(ctx, chf); (cfg.monotone ? buildRegionsMonotone : buildRegions)(ctx, chf, 0, cfg.minRegion, cfg.mergeRegion);
  const cs = allocContourSet(); buildContours(ctx, chf, cfg.error, cfg.maxEdge || 0, cs, Recast.RC_CONTOUR_TESS_WALL_EDGES);
  const pm = allocPolyMesh(); if (!buildPolyMesh(ctx, cs, 6, pm)) throw new Error('polymesh');
  const nv = pm.nverts(), np = pm.npolys(), verts = [], polys = [], b = pm.bmin();
  for (let i = 0; i < nv; i++) verts.push([+(b.x + pm.verts(3 * i) * cfg.cs).toFixed(3), +(b.y + pm.verts(3 * i + 1) * cfg.ch).toFixed(3), +(b.z + pm.verts(3 * i + 2) * cfg.cs).toFixed(3)]);
  for (let i = 0; i < np; i++) { const p = [], q = []; for (let k = 0; k < 6; k++) { const v = pm.polys(12 * i + k); if (v === 0xffff) break; p.push(v); q.push(pm.polys(12 * i + 6 + k)); } polys.push([pm.areas(i), pm.regs(i), p, q.map(v => v >= 0x8000 ? -1 : v)]); }
  freeCompactHeightfield(chf); freeContourSet(cs); freePolyMesh(pm); ctx.destroy();
  return { verts, polys, grid: [g.width, g.height] };
}
if (process.argv[2]) {
  const b = fs.readFileSync(process.argv[2]), n = b.readUInt32LE(0), pos = new Float32Array(b.buffer.slice(b.byteOffset + 4, b.byteOffset + 4 + 36 * n)), area = new Uint8Array(b.buffer.slice(b.byteOffset + 4 + 36 * n, b.byteOffset + 4 + 37 * n));
  fs.writeFileSync(process.argv[3], JSON.stringify(mesh(pos, area, JSON.parse(fs.readFileSync(process.argv[4])))));
}
