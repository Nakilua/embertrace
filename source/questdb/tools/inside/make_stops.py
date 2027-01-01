"""Every place the guide sends you to, and how high what you look for there really stands: WORK/stops.pkl, for make_dive.py,
spotsmake.py and floors/.

    python3 questdb/tools/inside/make_stops.py WORK CMANGOS.sql.gz

CMANGOS.sql.gz is the full database of cMaNGOS classic-db (GPL v3; github.com/cmangos/classic-db, Full_DB), read as text, never
run. WORK/db2 holds the game's own tables (casc.py). The rest is the guide itself and questdb/data. Under a minute.

A place: dict(id = (map, x, y, kind, quest), c, x, y (land and spot in the world), k, q, text,
known = [(x, y, z, who, source)]): each known spot of those you look for, with its height, within 60 yards (for work: 130).
"""
import collections, csv, gzip, json, math, os, pickle, re, sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
sys.path.insert(0, os.path.join(ROOT, 'route'))
ROW = re.compile(r"\(((?:'(?:\\.|[^'\\])*'|[^()'])*)\)")
WANT = ('creature', 'gameobject', 'creature_spawn_entry', 'gameobject_spawn_entry', 'creature_template', 'gameobject_template', 'areatrigger_involvedrelation')


def cmangos(path):
	"""(where each npc stands, where each object stands, their names, which quest a trigger spot belongs to)"""
	t = {k: [] for k in WANT}
	with gzip.open(path, 'rt', encoding='utf-8', errors='replace') as fh:
		for line in fh:
			if not line.startswith('INSERT INTO'): continue
			name = line[13:line.index('`', 13)]
			if name in t: t[name] += (next(csv.reader([m[1]], quotechar="'", escapechar='\\')) for m in ROW.finditer(line))
	def stand(rows, more):
		also, out = collections.defaultdict(set), collections.defaultdict(list)      # (some spots are one of several, by chance)
		for r in more: also[int(r[0])].add(int(r[1]))
		for r in rows:
			if int(r[2]) in (0, 1):
				for i in {int(r[1])} | also.get(int(r[0]), set()):
					if i: out[i].append((int(r[2]), float(r[4]), float(r[5]), float(r[6])))
		return out
	return (stand(t['creature'], t['creature_spawn_entry']), stand(t['gameobject'], t['gameobject_spawn_entry']),
		{int(r[0]): r[1] for r in t['creature_template']}, {int(r[0]): r[3] for r in t['gameobject_template']},
		{int(r[0]): int(r[1]) for r in t['areatrigger_involvedrelation']})


def main(work, dump):
	import ledger
	with open(os.path.join(ROOT, 'route', 'map_sizes.json'), encoding='utf-8') as fh: MAPS = {int(k): v for k, v in json.load(fh)['maps'].items() if len(v) >= 7}
	def world(m, x, y):      # percent of a map -> yards (north, west), as in tests/test_arrow_steady.py
		x0, y0, x1, y1 = MAPS[m][3:7]
		return x1 - y / 100 * (x1 - x0), y1 - x / 100 * (y1 - y0)
	npcs, objects, npc_names, object_names, quest_at = cmangos(dump)
	def data(n):
		with open(os.path.join(ROOT, 'questdb', 'data', n + '.json'), encoding='utf-8') as fh: return json.load(fh)
	def table(n):
		with open(os.path.join(work, 'db2', n + '.csv'), encoding='utf-8') as fh: return list(csv.DictReader(fh))
	Q, N, O, I = data('quests'), data('npcs'), data('objects'), data('items')
	spot = lambda r, *k: tuple(float(r[a]) for a in k)
	triggers, hints, placed = collections.defaultdict(list), collections.defaultdict(list), collections.defaultdict(list)
	for r in table('AreaTrigger'):
		if int(r['ID']) in quest_at: triggers[quest_at[int(r['ID'])]].append((int(r['ContinentID']), *spot(r, 'Pos_0', 'Pos_1', 'Pos_2', 'Radius')))
	blobs = {r['ID']: r for r in table('QuestPOIBlob')}
	for r in table('QuestPOIPoint'):
		b = blobs.get(r['QuestPOIBlobID'])
		if b: hints[int(b['QuestID'])].append((int(b['MapID']), *spot(r, 'X', 'Y', 'Z')))
	for r in table('GameObjects'): placed[r['Name_lang']].append((int(r['OwnerID']), *spot(r, 'Pos_0', 'Pos_1', 'Pos_2')))

	def name(ref):
		kind, i = ref.split(':')
		return ({'npc': N, 'object': O, 'item': I}.get(kind, {}).get(i) or {}).get('name') or {'npc': npc_names, 'object': object_names}.get(kind, {}).get(int(i))
	def stands(ref):
		kind, i = ref.split(':')
		if kind == 'item': return [a for s in (I.get(i) or {}).get('sources') or {} for a in stands(s)]
		return {'npc': npcs, 'object': objects}.get(kind, {}).get(int(i), ())

	out = {}
	for route in ledger.load_routes().values():
		for s in route['steps']:
			p = s.get('pos')
			if not p or int(p[0]) not in MAPS or s['k'] == 'note': continue
			m, q = int(p[0]), Q.get(str(s.get('q'))) or {}
			c, (x, y) = MAPS[m][2], world(m, float(p[1]), float(p[2]))
			if c not in (0, 1, 2991): continue
			who = []
			if s['k'] == 'accept' and s.get('npc'): who = ['npc:%d' % s['npc']]
			elif s['k'] == 'turnin' and s.get('tnpc'): who = ['npc:%d' % s['tnpc']]
			elif s['k'] in ('accept', 'turnin'): who = list(q.get('start' if s['k'] == 'accept' else 'end') or [])
			elif s['k'] == 'do':
				goals, want = q.get('objectives') or [], s['text'].split(': ', 1)[-1].strip().lower()
				for o in [o for o in goals if (name(o['target']) or '').lower() == want or (o.get('said') or '').lower() == want] or goals:
					who += ([o['target']] if o.get('target') else []) + (o.get('from') or [])
			i = (m, float(p[1]), float(p[2]), s['k'], s.get('q'))
			out.setdefault(i, dict(id=i, c=c, x=x, y=y, k=s['k'], q=s.get('q'), text=s['text'], who=sorted(set(who))))
	for e in out.values():
		known, reach = [], 60 if e['k'] != 'do' else 130
		near = lambda a, r=reach: a[0] == e['c'] and math.hypot(a[1] - e['x'], a[2] - e['y']) <= r
		for w in e['who']:
			known += ((*a[1:4], w, 'cmangos') for a in stands(w) if near(a))
			if w.startswith('object') and name(w) and not known: known += ((*a[1:4], w, 'client-object') for a in placed.get(name(w), ()) if near(a))
		if e['k'] == 'do': known += ((*a[1:4], 'trigger', 'client-trigger') for a in triggers.get(e['q'], ()) if near(a, max(reach, a[4])))
		known += ((*a[1:4], 'poi', 'client-poi') for a in hints.get(e['q'], ()) if near(a))
		e['known'] = known
	with open(os.path.join(work, 'stops.pkl'), 'wb') as fh: pickle.dump(list(out.values()), fh)
	print(len(out), 'places,', sum(bool(e['known']) for e in out.values()), 'with a known height')


if __name__ == '__main__': main(*sys.argv[1:3])
