"""build_lookup.py: what Look up searches ("where does this come from?").

  python3 questdb/tools/build_lookup.py      (after build.py)

Writes addon/NakisEmber_Lookup/, a LoadOnDemand addon that loads the first time you look
something up (/road find) and never before, so playing without it costs nothing.

  NakisRoadLookup.idx = "\\n<name, lower case>\\t<kind><id>\\n..."   one line per name, and one per
      title under a name ("flight master", "weapon master"); kind n = npc, o = object, i = item.
      One string, so a search is a plain find through it and makes no garbage per entry.
  NakisRoadLookup.n[id] = "Name\\tlevel\\trank\\tfaction\\ttitle\\tspots"
  NakisRoadLookup.o[id] = "Name\\tspots"
      spots = "map,x,y;map,x,y"   one spot per map: the middle of its biggest group of spawns
      (the place the arrow can take you), the maps with most spawns first, at most MAX_MAPS
  NakisRoadLookup.i[id] = "Name\\tsources"
      sources = "n40@35,o77@100,v55"   who it comes from, likeliest first (n drops off an npc,
      o from an object, v sold by a vendor), only sources with a spot, at most MAX_SOURCES;
      "@35" the chance in % when known

Quests are not repeated here: Look up asks the quest database addon for them.
Names, levels, ranks and spots are questdb's own (npcs.json, objects.json, items.json), which
is GPL data built from pfQuest, forever-db, AllTheThings and our own recordings, with the
Wowhead-derived rows already cut (tools/taint.py). Credited in THIRD_PARTY.md.
"""
import json
import os
import shutil

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
REPO = os.path.dirname(ROOT)
DATA = os.path.join(ROOT, 'data')
OUT = os.path.join(REPO, 'addon', 'NakisEmber_Lookup')
QDB = os.path.join(REPO, 'addon', 'NakisEmber_QuestDB')
MAX_MAPS = 3
MAX_SOURCES = 5
GROUP = 6.0           # map units: spawns this close are one group


def lua_str(s):
	return '"' + s.replace('\\', '\\\\').replace('"', '\\"').replace('\n', '\\n') + '"'


def spots(pos):
	"""[[map, x, y], ...] -> "map,x,y;..." one spot per map, the middle of its biggest group."""
	by_map = {}
	for p in pos or []:
		if len(p) >= 3 and p[0]:
			by_map.setdefault(int(p[0]), []).append((float(p[1]), float(p[2])))
	out = []
	for m, pts in sorted(by_map.items(), key=lambda kv: (-len(kv[1]), kv[0]))[:MAX_MAPS]:
		best = None
		for cx, cy in pts:
			group = [(x, y) for x, y in pts if (x - cx) ** 2 + (y - cy) ** 2 <= GROUP * GROUP]
			if not best or len(group) > len(best):
				best = group
		x = sum(p[0] for p in best) / len(best)
		y = sum(p[1] for p in best) / len(best)
		# the spawn nearest the middle: the middle of a ring of spawns can be a wall or a lake
		x, y = min(best, key=lambda p: (p[0] - x) ** 2 + (p[1] - y) ** 2)
		out.append('%d,%.1f,%.1f' % (m, x, y))
	return ';'.join(out)


def clean(name):
	return (name or '').replace('\t', ' ').replace('\n', ' ').strip()


def level(v):
	"""As the player reads it: 12, "35-60" from [35, 60], the lower one first whoever wrote it down."""
	both = v if isinstance(v, list) else str(v or '').split('-')
	return '-'.join(sorted({str(x) for x in both}, key=lambda x: int(x or 0)))


def main(out=None):
	out = out or OUT
	npcs = json.load(open(os.path.join(DATA, 'npcs.json'), encoding='utf-8'))
	objs = json.load(open(os.path.join(DATA, 'objects.json'), encoding='utf-8'))
	items = json.load(open(os.path.join(DATA, 'items.json'), encoding='utf-8'))
	meta = json.load(open(os.path.join(DATA, 'meta.json'), encoding='utf-8')) if os.path.exists(os.path.join(DATA, 'meta.json')) else {}
	idx, nrows, orows, irows, door = [], {}, {}, {}, set()
	for k, n in npcs.items():
		name = clean(n.get('name'))
		s = spots(n.get('pos'))
		if not name or not s:
			continue
		nid = int(k)
		if n.get('at_door'):
			door.add(('n', nid))
		title = clean(n.get('title'))
		nrows[nid] = '\t'.join([name, level(n.get('level')), str(n.get('rank') or ''), n.get('faction') or '', title, s])
		idx.append('%s\tn%d' % (name.lower(), nid))
		if title:
			idx.append('%s\tn%d' % (title.lower(), nid))
	for k, o in objs.items():
		name = clean(o.get('name'))
		s = spots(o.get('pos'))
		if not name or not s:
			continue
		oid = int(k)
		if o.get('at_door'):
			door.add(('o', oid))
		orows[oid] = '\t'.join([name, s])
		idx.append('%s\to%d' % (name.lower(), oid))
	for k, it in items.items():
		name = clean(it.get('name'))
		if not name:
			continue
		got = []
		for tag, rate in (it.get('sources') or {}).items():
			kind, _, sid = tag.partition(':')
			if not sid.isdigit():
				continue
			sid = int(sid)
			if kind == 'npc' and sid in nrows:
				got.append(('n', sid, rate))
			elif kind == 'object' and sid in orows:
				got.append(('o', sid, rate))
			elif kind == 'vendor' and sid in nrows:
				got.append(('v', sid, rate))
		got = [g for g in got if ('o' if g[0] == 'o' else 'n', g[1]) not in door] or got      # (a dungeon's door only when nothing outdoors has it)
		if not got:
			continue
		got.sort(key=lambda g: (-(g[2] if g[2] is not None else (100 if g[0] != 'n' else 0)), g[0], g[1]))
		src = ','.join('%s%d%s' % (g[0], g[1], ('@%d' % round(g[2])) if g[2] is not None and g[0] != 'v' else '')
		               for g in got[:MAX_SOURCES])
		iid = int(k)
		irows[iid] = '\t'.join([name, src])
		idx.append('%s\ti%d' % (name.lower(), iid))
	idx.sort()
	os.makedirs(out, exist_ok=True)
	head = '-- Made by questdb/tools/build_lookup.py from questdb. Do not edit by hand. GPL v3, see LICENSE.txt.\n'
	parts = [head, 'NakisRoadLookup = { n = {}, o = {}, i = {} }\nlocal L = NakisRoadLookup\n']
	parts.append('L.idx = ' + lua_str('\n' + '\n'.join(idx) + '\n') + '\n')
	parts.append('local N = L.n\n')
	parts += ['N[%d]=%s\n' % (k, lua_str(v)) for k, v in sorted(nrows.items())]
	parts.append('local O = L.o\n')
	parts += ['O[%d]=%s\n' % (k, lua_str(v)) for k, v in sorted(orows.items())]
	parts.append('local I = L.i\n')
	parts += ['I[%d]=%s\n' % (k, lua_str(v)) for k, v in sorted(irows.items())]
	text = ''.join(parts)
	with open(os.path.join(out, 'Lookup.lua'), 'w', encoding='utf-8', newline='\n') as fh:
		fh.write(text)
	for f in ('LICENSE.txt', 'THIRD_PARTY.md'):
		shutil.copy(os.path.join(QDB, f), os.path.join(out, f))
	version = '0.0.0'
	with open(os.path.join(REPO, 'addon', 'NakisEmber', 'NakisEmber.toc'), encoding='utf-8') as fh:
		for line in fh:
			if line.startswith('## Version:'):
				version = line.split(':', 1)[1].strip()
	toc = ['## Interface: 16001, 16002', '## Title: Embertrace Look Up',
	       '## Notes: Part of Embertrace, so keep it ticked. Where things come from (%d people and mobs, %d objects, %d items), loaded only when you look something up.' % (len(nrows), len(orows), len(irows)),
	       '## Author: Naki', '## Version: ' + version,
	       '## X-License: GPL-3.0 (see LICENSE.txt and THIRD_PARTY.md)', '## LoadOnDemand: 1', '', 'Lookup.lua']
	with open(os.path.join(out, 'NakisEmber_Lookup.toc'), 'w', encoding='utf-8', newline='\n') as fh:
		fh.write('\n'.join(toc) + '\n')
	print('%d npcs, %d objects, %d items, %d names; %.0f KB' % (len(nrows), len(orows), len(irows), len(idx), len(text.encode()) / 1024))


if __name__ == '__main__':
	main()
