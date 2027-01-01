"""client_tables.py: the game client's own tables, for what no addon source has.

AllTheThings lists Forever's recipes and flight points, but not what a recipe makes, its
reagents, the skill where it turns yellow, green and grey, or which flight points
connect. The game client has all of it in its data tables. wago.tools publishes those
tables per client build as CSV.

  python questdb/tools/client_tables.py fetch --build 1.60.1.71037
      downloads the few tables we use into questdb/.sources/client/<build>/
  python questdb/tools/client_tables.py import [--build 1.60.1.71037 | --dir FOLDER]
      reads them and writes questdb/client/tables.json, which build.py lays onto
      data/recipes.json and data/flightpaths.json

Run fetch on a PC with normal internet: cloud sessions cannot reach wago.tools. If the
site is down or lacks your build, export the same tables as CSV any other way, put
them in one folder named <Table>.csv, and run import --dir on it.

Only facts are kept (ids, counts, skill numbers, names). The raw CSVs stay in
.sources/, which git ignores.
"""
import csv
import math
import json
import os
import sys
import urllib.error
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
SRC = os.path.join(ROOT, '.sources', 'client')
OUT = os.path.join(ROOT, 'client', 'tables.json')
URL = 'https://wago.tools/db2/{table}/csv?build={build}'

# table -> needed for the import to mean anything?
TABLES = {
	'SkillLineAbility': True,   # recipe -> profession, skill needed, yellow/grey skill
	'SpellReagents': True,      # recipe -> reagents
	'SpellEffect': True,        # recipe -> the item it makes
	'SpellName': False,         # recipe names
	'ItemSparse': False,        # item names (large)
	'TaxiNodes': True,          # flight point names
	'TaxiPath': True,           # which flight points connect, and the fare
	'TaxiPathNode': False,      # the points each flight flies through: how long it really takes
}
PROFESSIONS = {171, 164, 333, 202, 182, 165, 186, 393, 197, 185, 129, 356, 40}
CREATE_ITEM = 24  # SpellEffect.Effect
# Yards a second a flight path flies. Checked against 15 timed flights
# (Crossroads to Orgrimmar 142 s, Undercity to Hammerfall 301 s, ...): path length / 30 hits
# every one to within a second.
TAXI_SPEED = 30.0


class TableError(Exception):
	pass


def fetch(build, tables=TABLES):
	d = os.path.join(SRC, build)
	os.makedirs(d, exist_ok=True)
	ok = True
	for t, required in tables.items():
		path = os.path.join(d, t + '.csv')
		if os.path.exists(path) and os.path.getsize(path) > 0:
			print(f'have     {t}')
			continue
		req = urllib.request.Request(URL.format(table=t, build=build), headers={'User-Agent': 'questdb-fetch/1.0'})
		try:
			with urllib.request.urlopen(req, timeout=120) as r:
				body = r.read()
		except (urllib.error.URLError, OSError) as e:
			print(f'FAILED   {t}: {e}' + ('' if required else ' (optional, names only)'))
			ok = ok and not required
			continue
		head = body[:200].lstrip().lower()
		if not body.strip() or head.startswith((b'<!doctype', b'<html')):
			print(f'FAILED   {t}: the site answered with a page, not a table. Is the build right?')
			ok = ok and not required
			continue
		with open(path, 'wb') as fh:
			fh.write(body)
		print(f'fetched  {t} ({len(body) // 1024} KB)')
	return ok


def _rows(d, table, required=True):
	path = os.path.join(d, table + '.csv')
	if not os.path.exists(path):
		if required:
			raise TableError(f'{table}.csv is missing from {d}')
		return []
	with open(path, encoding='utf-8-sig', newline='') as fh:
		return list(csv.DictReader(fh))


def _col(rows, table, *names, required=True):
	"""The column's real name: table layouts shift a little between client builds."""
	if not rows:
		return None
	have = {k.lower().replace('_', ''): k for k in rows[0]}
	for n in names:
		k = have.get(n.lower().replace('_', ''))
		if k:
			return k
	if required:
		raise TableError(f"{table}.csv has no column {' / '.join(names)}. It has: {', '.join(rows[0])}")
	return None


def _int(v):
	try:
		return int(float(v))
	except (TypeError, ValueError):
		return 0


def colours(low, high, minimum):
	"""Skill where a recipe stops being orange, turns green, and turns grey.
	The client stores yellow-from (low) and grey-at (high); green starts halfway."""
	if high <= 0:
		return None
	return {'orange': minimum, 'yellow': low, 'green': (low + high) // 2, 'grey': high}


def read(d):
	sla = _rows(d, 'SkillLineAbility')
	c_spell = _col(sla, 'SkillLineAbility', 'Spell', 'SpellID')
	c_line = _col(sla, 'SkillLineAbility', 'SkillLine', 'SkillLineID')
	c_min = _col(sla, 'SkillLineAbility', 'MinSkillLineRank')
	c_low = _col(sla, 'SkillLineAbility', 'TrivialSkillLineRankLow')
	c_high = _col(sla, 'SkillLineAbility', 'TrivialSkillLineRankHigh')
	c_ups = _col(sla, 'SkillLineAbility', 'NumSkillUps', required=False)
	recipes = {}
	for r in sla:
		line, spell = _int(r[c_line]), _int(r[c_spell])
		if line not in PROFESSIONS or not spell:
			continue
		rec = {'skill': line, 'learned_at': _int(r[c_min]) or None,
		       'colours': colours(_int(r[c_low]), _int(r[c_high]), _int(r[c_min]))}
		if c_ups and _int(r[c_ups]) > 1:
			rec['skillups'] = _int(r[c_ups])
		recipes[spell] = rec

	rea = _rows(d, 'SpellReagents')
	c_sp = _col(rea, 'SpellReagents', 'SpellID', 'Spell')
	slots = [(_col(rea, 'SpellReagents', f'Reagent_{i}', f'Reagent[{i}]', required=False),
	          _col(rea, 'SpellReagents', f'ReagentCount_{i}', f'ReagentCount[{i}]', required=False)) for i in range(8)]
	slots = [s for s in slots if s[0] and s[1]]
	if rea and not slots:
		raise TableError(f"SpellReagents.csv has no Reagent_0 / ReagentCount_0 columns. It has: {', '.join(rea[0])}")
	for r in rea:
		rec = recipes.get(_int(r[c_sp]))
		if not rec:
			continue
		out = []
		for c_item, c_n in slots:
			item, n = _int(r[c_item]), _int(r[c_n])
			if item > 0 and n > 0:
				out.append([item, n])
		if out:
			rec['reagents'] = out

	eff = _rows(d, 'SpellEffect')
	c_sp = _col(eff, 'SpellEffect', 'SpellID', 'Spell')
	c_eff = _col(eff, 'SpellEffect', 'Effect')
	c_item = _col(eff, 'SpellEffect', 'EffectItemType')
	c_base = _col(eff, 'SpellEffect', 'EffectBasePoints', 'EffectBasePointsF', required=False)
	c_die = _col(eff, 'SpellEffect', 'EffectDieSides', required=False)
	for r in eff:
		rec = recipes.get(_int(r[c_sp]))
		if not rec or _int(r[c_eff]) != CREATE_ITEM or _int(r[c_item]) <= 0:
			continue
		# older tables store count-1 with a die of 1; newer ones store the count itself
		base, die = _int(r[c_base]) if c_base else 0, _int(r[c_die]) if c_die else 0
		lo = base + 1 if die >= 1 else max(base, 1)
		rec.setdefault('makes', []).append([_int(r[c_item]), lo])

	names = _rows(d, 'SpellName', required=False)
	if names:
		c_id, c_n = _col(names, 'SpellName', 'ID'), _col(names, 'SpellName', 'Name_lang', 'Name')
		for r in names:
			rec = recipes.get(_int(r[c_id]))
			if rec and r[c_n]:
				rec['name'] = r[c_n]

	wanted = set()
	for rec in recipes.values():
		wanted.update(i for i, _ in rec.get('reagents', []))
		wanted.update(i for i, _ in rec.get('makes', []))
	item_names = {}
	sparse = _rows(d, 'ItemSparse', required=False)
	if sparse:
		c_id, c_n = _col(sparse, 'ItemSparse', 'ID'), _col(sparse, 'ItemSparse', 'Display_lang', 'Display', 'Name_lang')
		for r in sparse:
			if _int(r[c_id]) in wanted and r[c_n]:
				item_names[_int(r[c_id])] = r[c_n]

	nodes = _rows(d, 'TaxiNodes')
	c_id, c_n = _col(nodes, 'TaxiNodes', 'ID'), _col(nodes, 'TaxiNodes', 'Name_lang', 'Name')
	flightpaths = {_int(r[c_id]): {'name': r[c_n], 'to': {}} for r in nodes if _int(r[c_id])}
	paths = _rows(d, 'TaxiPath')
	c_from = _col(paths, 'TaxiPath', 'FromTaxiNode', 'FromTaxiNodeID')
	c_to = _col(paths, 'TaxiPath', 'ToTaxiNode', 'ToTaxiNodeID')
	c_cost = _col(paths, 'TaxiPath', 'Cost')
	c_pid = _col(paths, 'TaxiPath', 'ID', required=False)
	ends = {}
	for r in paths:
		a, b = _int(r[c_from]), _int(r[c_to])
		if a in flightpaths and b in flightpaths and a != b:
			flightpaths[a]['to'][str(b)] = _int(r[c_cost])  # fare in copper
			if c_pid:
				ends[_int(r[c_pid])] = (a, b)

	# seconds in the air on each path: the length of the line it flies / TAXI_SPEED
	pn = _rows(d, 'TaxiPathNode', required=False) if ends else []
	if pn:
		c_path, c_i = _col(pn, 'TaxiPathNode', 'PathID'), _col(pn, 'TaxiPathNode', 'NodeIndex')
		c_x, c_y, c_z = (_col(pn, 'TaxiPathNode', f'Loc_{k}', f'Loc[{k}]') for k in range(3))
		line = {}
		for r in pn:
			pid = _int(r[c_path])
			if pid in ends:
				line.setdefault(pid, []).append((_int(r[c_i]), float(r[c_x]), float(r[c_y]), float(r[c_z])))
		for pid, pts in line.items():
			pts.sort()
			yd = sum(math.dist(p[1:], q[1:]) for p, q in zip(pts, pts[1:]))
			a, b = ends[pid]
			if yd > 0:
				flightpaths[a].setdefault('secs', {})[str(b)] = round(yd / TAXI_SPEED)

	return {'recipes': recipes, 'item_names': item_names, 'flightpaths': flightpaths}


def write(data, build, path=OUT):
	os.makedirs(os.path.dirname(path), exist_ok=True)
	out = {
		'what': 'Facts read from the game client\'s data tables by questdb/tools/client_tables.py. Made by the tool; do not edit by hand.',
		'build': build,
		'recipes': {str(k): data['recipes'][k] for k in sorted(data['recipes'])},
		'item_names': {str(k): data['item_names'][k] for k in sorted(data['item_names'])},
		'flightpaths': {str(k): data['flightpaths'][k] for k in sorted(data['flightpaths'])},
	}
	with open(path, 'w', encoding='utf-8', newline='\n') as fh:
		for i, (k, v) in enumerate(out.items()):
			fh.write('{\n' if i == 0 else ',\n')
			if isinstance(v, dict):
				fh.write(json.dumps(k) + ':{\n')
				fh.write(',\n'.join(json.dumps(a) + ':' + json.dumps(b, ensure_ascii=False, separators=(',', ':')) for a, b in v.items()))
				fh.write('\n}')
			else:
				fh.write(json.dumps(k) + ':' + json.dumps(v, ensure_ascii=False))
		fh.write('\n}\n')


def _arg(flag):
	return sys.argv[sys.argv.index(flag) + 1] if flag in sys.argv and sys.argv.index(flag) + 1 < len(sys.argv) else None


def main():
	cmd = sys.argv[1] if len(sys.argv) > 1 else ''
	build, d = _arg('--build'), _arg('--dir')
	if cmd == 'fetch' and build:
		sys.exit(0 if fetch(build) else 1)
	if cmd == 'import' and (build or d):
		d = d or os.path.join(SRC, build)
		try:
			data = read(d)
		except TableError as e:
			sys.exit(f'import stopped: {e}')
		write(data, build or os.path.basename(os.path.normpath(d)))
		r, f = data['recipes'], data['flightpaths']
		print(f"wrote client/tables.json: {len(r)} recipes ({sum(1 for x in r.values() if x.get('reagents'))} with reagents, "
		      f"{sum(1 for x in r.values() if x.get('makes'))} with what they make), "
		      f"{len(f)} flight points ({sum(1 for x in f.values() if x['to'])} with routes)")
		return
	sys.exit(__doc__)


if __name__ == '__main__':
	main()
