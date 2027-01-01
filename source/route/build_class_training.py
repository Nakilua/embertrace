"""build_class_training.py: what your class trainer teaches, when, and where the trainers stand.

  python route/build_class_training.py
  python route/build_class_training.py --in-place     # only the spells, from EG Link and the client's tables, onto
                                                      # the file that stands (when the other sources aren't here)

Writes addon/NakisEmber/Data/ClassTraining.lua for Train.lua (class steps: "new spells at your
trainer"). Every fact is a game fact, from licence-clean sources (questdb/sources.json):

  * which spells a class trainer teaches, at what level and for how much: EG Link's trainers.json
    (CC BY 4.0), real trainer windows players opened on Forever. Every build is read, and the newest
    record of a spell gives its name, rank, level, what it asks for first, and the price at Neutral or
    Friendly (a better standing pays less, so those prices are not taken)
  * where no window showed a spell: cMaNGOS classic-db (GPL-3.0) npc_trainer / npc_trainer_template on
    the class trainers (TrainerType 0) of creature_template; the taught spell is the "learn" spell's
    EffectTriggerSpell. What Forever's trainers plainly don't teach any more is left out (see settle)
  * who may learn it, and which spells the game still has: the game client's SkillLineAbility and
    SpellName (wago.tools, game facts)
  * which NPCs are class trainers: classic-db's TrainerClass, the titles the game shows (questdb's
    npcs.json) and Shortest Path Forever's
    Data/Services.lua ClassTrainers (GPL-3.0-or-later), which also types Forever's own trainers
  * where they stand: questdb's npcs.json first, then EG Link's positions, then the classic-db
    spawn turned into map units with the game's own map boxes (forever-db umaa)

No Wowhead, no guide routes. Inputs (gitignored, see questdb/.sources/):
  questdb/.sources/cmangos/ClassicDB_1_12_1_z2815.sql.gz
  questdb/.sources/eglink/                 (eg-link-output-wowf at the pinned commit; or EGLINK_ROOT)
  questdb/.sources/client/<build>/SkillLineAbility.csv, SpellName.csv      (or CLIENT_ROOT: the folder with the tables)
  questdb/.sources/foreverdb/              (for umaa map boxes)
  questdb/.sources/spf/                    (Shortest Path Forever: its clone, or Data/Services.lua alone; or SPF_ROOT)
"""
import csv
import glob
import gzip
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
QDB = os.path.join(ROOT, 'questdb')
SRC = os.path.join(QDB, '.sources')
OUT = os.path.join(ROOT, 'addon', 'NakisEmber', 'Data', 'ClassTraining.lua')
REPORT = os.path.join(HERE, 'out', 'class_training.json')
BUILD = '1.60.1.71139'
sys.path.insert(0, os.path.join(QDB, 'tools'))

CLASSES = {1: 'Warrior', 2: 'Paladin', 3: 'Hunter', 4: 'Rogue', 5: 'Priest', 7: 'Shaman', 8: 'Mage', 9: 'Warlock', 11: 'Druid'}
CITIES = {1453, 1454, 1455, 1456, 1457, 1458}
# Where a new character begins: the trainers there teach the first lessons only. Every one of them a player has recorded
# (23 of 41) stops at level 6, and no recorded trainer outside these boxes does. {uiMap: (x from, to, y from, to)}
FIRST_LESSONS = 6
BEGIN = {1429: (46, 53, 36, 46), 1426: (26, 32, 64, 72), 1411: (39, 46, 65, 72), 1412: (41, 48, 74, 82), 1420: (27, 35, 62, 69),
	1438: (55, 62, 35, 46), 2521: (38, 50, 15, 32)}
TRAINER = re.compile(r'(\{ \d+, "[^"]*", "[AHB]", (\d+), ([\d.]+), ([\d.]+))(?:, \d+)? \}')
BESIDE = {262558: 'H'}     # Palah Thunderhoof: nobody has seen the side, but the Horde's Hana Lighthoof stands four yards away
TABLES = ('creature_template', 'npc_trainer', 'npc_trainer_template', 'creature', 'spell_template')
TUPLES = re.compile(r"\(((?:'(?:\\.|[^'\\])*'|[^()'])*)\)")
LEARN = '36'     # SPELL_EFFECT_LEARN_SPELL
TRAVEL = ('Teleport:', 'Portal:')     # portal trainers teach these, not the trainer on your road
ROW = re.compile(r'\{ (\d+), (\d+), "([^"]*)", (\d+), (\d+), (-?\d+), (\d+) \}')


def classicdb(path):
	if not os.path.exists(path):
		raise SystemExit(f'no cMaNGOS database at {path}: put ClassicDB_1_12_1_z2815.sql.gz there (questdb/sources.json says which one)')
	heads = {n: [] for n in TABLES}
	rows = {n: [] for n in TABLES}
	table = None
	with gzip.open(path, 'rt', encoding='utf-8') as fh:
		for line in fh:
			m = re.match(r'CREATE TABLE `([^`]+)`', line)
			if m:
				table = m.group(1) if m.group(1) in heads else None
				continue
			if table:
				c = re.match(r'\s+`([^`]+)`', line)
				if c:
					heads[table].append(c.group(1))
				elif line.startswith(')'):
					table = None
				continue
			m = re.match(r'INSERT INTO `([^`]+)` VALUES ', line)
			if m and m.group(1) in rows:
				name = m.group(1)
				for t in TUPLES.finditer(line):
					v = next(csv.reader([t[1]], quotechar="'", escapechar='\\'))
					if len(v) != len(heads[name]):
						raise ValueError(f'classic-db {name}: {len(v)} values for {len(heads[name])} columns')
					rows[name].append(dict(zip(heads[name], v)))
	for n in TABLES:
		if not rows[n]:
			raise ValueError('classic-db: missing ' + n)
	return rows


def eglink_builds():
	"""The folders of EG Link's builds, oldest first: in its clone, or in EGLINK_ROOT (a clone, or the builds alone)."""
	root = os.environ.get('EGLINK_ROOT') or os.path.join(SRC, 'eglink')
	found = glob.glob(os.path.join(root, 'data', 'wowf', '*', 'trainers.json')) or glob.glob(os.path.join(root, '*', 'trainers.json'))
	return sorted((os.path.dirname(p) for p in found), key=lambda d: [int(n) for n in re.findall(r'\d+', os.path.basename(d))])


def eglink_windows():
	"""[(npc, trainer), ...]: every trainer's list in every build, oldest first."""
	out = []
	for b in eglink_builds():
		with open(os.path.join(b, 'trainers.json'), encoding='utf-8') as fh:
			out += [(int(i), t) for i, t in (json.load(fh).get('trainers') or {}).items()]
	return out


def eglink_trainers():
	"""{npc: its newest record (the newest with a place, if any has one)} and the class each class trainer teaches (from its title)."""
	tr = {}
	for i, t in eglink_windows():
		if t.get('positions') or not (tr.get(str(i)) or {}).get('positions'):
			tr[str(i)] = t
	byname = {v + ' Trainer': k for k, v in CLASSES.items()}
	cls = {}
	for b in eglink_builds():
		p = os.path.join(b, 'creature_details.enUS.json')
		if not os.path.exists(p):
			continue
		with open(p, encoding='utf-8') as fh:
			det = json.load(fh).get('creatures') or {}
		for i, t in tr.items():
			c = byname.get((det.get(i) or {}).get('title'))
			if c and t.get('trainerType') == 0:
				cls[int(i)] = c
	return tr, cls


def recorded(windows, trainer_cls):
	"""What players saw class trainers teach: {class: {spell: {lv, cost, name, rank, needs, bound, last}}} and {class: [spells of each window]}.

	The newest record wins, field by field: a window says level 0 for a spell its player already knew, now and then
	leaves the rank out, and shows a lower price from Honored up. `needs` is what it asks you to know first (`bound`:
	it asks for something, in whatever language), `last` the newest window that had the spell."""
	rec, lists = {c: {} for c in CLASSES}, {c: [] for c in CLASSES}
	for i, t in windows:
		c = trainer_cls.get(i)
		if not c or t.get('trainerType') != 0:
			continue
		lists[c].append({int(x) for x in t.get('services') or {}})
		for sid, s in (t.get('services') or {}).items():
			d = rec[c].setdefault(int(sid), {'lv': 0, 'cost': None, 'name': None, 'rank': 0, 'needs': []})
			d['last'] = len(lists[c]) - 1
			d['lv'] = s.get('level') or d['lv']
			costs = s.get('costs') or {}
			d['cost'] = costs.get('5', costs.get('4', d['cost']))      # 4 Neutral, 5 Friendly: the same price
			d['rank'] = rank_of(s.get('rankText')) or d['rank']
			d['bound'] = d.get('bound') or bool(s.get('abilities'))
			if (s.get('name') or '').isascii():                        # (some windows were open in another language)
				d['name'] = s.get('name') or d['name']
				d['needs'] = s.get('abilities') or d['needs']
	return rec, lists


def settle(old, rec, lists, races, real):
	"""One class's rows: what the windows showed, and the old rows nobody recorded that can still be true.

	old = {spell: {lv, cost, name, rank, prev}} from classic-db (or the file that stands), races = [spell] = race mask of
	every class ability, real = the spells the game still has. Returns {spell: row}, the dropped names and the counts."""
	full = [n for n, x in enumerate(lists) if len(x) * 3 >= len(rec) * 2]      # a new trainer in a starting valley shows a handful
	n = {'recorded': 0, 'added': 0, 'old': 0}
	out, dropped = {}, []
	for s, r in rec.items():
		was = old.get(s)
		v = {'lv': r['lv'] or (was or {}).get('lv', 0), 'cost': r['cost'] if r['cost'] is not None else (was or {}).get('cost'),
			'name': r['name'] or (was or {}).get('name'), 'rank': r['rank'] or (was or {}).get('rank', 0),
			'prev': (was or {}).get('prev', 0), 'needs': r['needs'], 'free': not r.get('bound')}
		gone = not races.get(s) and sum(1 for k in full if k > r['last']) >= 3      # Forever had it once and took it back
		if not v['name'] or v['name'].startswith(TRAVEL) or gone:
			dropped.append(f"{v['name'] or s} {v['rank']}")
		elif v['lv'] and v['cost'] is not None:          # else nobody has seen the level or the price yet
			out[s] = v
			n['recorded' if was else 'added'] += v['lv'] > 1
	for s, v in old.items():
		if s in rec:
			continue
		# A window lists every rank of its class, far ones and talents' too, but not another race's spells. So where whole
		# windows were seen, one they never showed isn't taught, unless it is some race's own and the game still has it:
		# that one stays, at the old price, until a player of that race opens a trainer.
		gone = len(full) >= 3 and not (races.get(s) and s in real)
		if gone or v['name'].startswith(TRAVEL):
			dropped.append(f"{v['name']} {v['rank']}")
		else:
			out[s] = dict(v)
			n['old'] += v['lv'] > 1
	# what you must know first: the rank under it, or what the trainer's window asked for. (An old id may be gone from the
	# game, or stand for a later rank now: then it is -1 and the game is asked by name, or the spell would never count.)
	ids = {(v['name'], v['rank']): s for s, v in out.items()}
	for v in out.values():
		needs = [(m[1], rank_of(m[2])) for m in (re.match(r'(.*?)(?: \((.*)\))?$', x) for x in v.get('needs') or [])]
		asks = [ids[k] for k in needs if k in ids and k[0] != v['name']]
		if v['rank'] <= 1 or v.get('free'):
			v['prev'] = asks[0] if asks else 0          # (a form or a stance is no row here: the spell counts without it)
		else:
			was = v.get('prev') or -1
			v['prev'] = ids.get((v['name'], v['rank'] - 1)) or (was if was in races and was in real and was not in out else -1)
	return out, dropped, n


def services():
	"""Shortest Path Forever's Data/Services.lua, or None: the file alone or a clone in questdb/.sources/spf, else SPF_ROOT."""
	for p in [os.path.join(SRC, 'spf', 'Services.lua'), os.path.join(SRC, 'spf', 'Data', 'Services.lua')] + \
			([os.path.join(os.environ['SPF_ROOT'], 'Data', 'Services.lua')] if os.environ.get('SPF_ROOT') else []):
		if os.path.isfile(p):
			return p


NO_SERVICES = ('no Shortest Path Forever here: clone https://github.com/cjber/shortest-path-forever into questdb/.sources/spf, '
		'or set SPF_ROOT to your copy')


def spf_trainers():
	p = services()
	if not p:
		print(NO_SERVICES + '. Its class trainers are left out.')
		return {}
	s = open(p, encoding='utf-8').read()
	m = re.search(r'ns\.ClassTrainers = \{(.*?)\n\}', s, re.S)
	return {int(k): int(v) for k, v in re.findall(r'\[(\d+)\]\s*=\s*(\d+)', m.group(1))} if m else {}


def by_title(npcs):
	"""{npc: class}: whom the game itself titles a class trainer (questdb's npcs.json)."""
	title = {v + ' Trainer': k for k, v in CLASSES.items()}
	return {int(i): title[n['title']] for i, n in npcs.items() if n.get('title') in title}


def quest_sides(quests):
	"""{npc: "A" | "H"}: who starts and ends quests of one side only stands on that side."""
	out = {}
	for q in quests.values():
		for tag in (q.get('start') or []) + (q.get('end') or []):
			kind, _, i = tag.partition(':')
			if kind == 'npc':
				out.setdefault(int(i), set()).add(q.get('faction'))
	return {i: next(iter(s)) for i, s in out.items() if s in ({'A'}, {'H'})}


def stands(n):
	"""Where they stand, on the city's own map when they are seen on it: the card names the place."""
	return next((p for p in n['pos'] if p[0] in CITIES), n['pos'][0])


def client(name):
	"""One of the client's own tables: in questdb/.sources/client/<build>, or in CLIENT_ROOT."""
	return os.path.join(os.environ.get('CLIENT_ROOT') or os.path.join(SRC, 'client', BUILD), name)


def table(name):
	with open(client(name), encoding='utf-8') as fh:
		return list(csv.DictReader(fh))


def real_spells():
	"""The spells the game still has a name for."""
	return {int(r['ID']) for r in table('SpellName.csv')}


def race_masks():
	"""[spell] = race mask (0 = any race), from the class skill lines of SkillLineAbility."""
	out = {}
	for r in table('SkillLineAbility.csv'):
		m = int(r.get('RaceMasks_0') or 0) & 0xFFFFFFFF
		if m == 0xFFFFFFFF:
			m = 0          # every race, Forever's new ones too
		s = int(r['Spell'])
		if m and int(r.get('ClassMask') or 0):
			out[s] = out.get(s, 0) | m
		elif s not in out:
			out[s] = 0
	return out


def faction_sides():
	"""[faction template] = "A" | "H" | None, from the client's FactionTemplate (FactionGroup 2 Alliance, 4 Horde)."""
	out = {}
	p = client('FactionTemplate.csv')
	if not os.path.exists(p):
		return out
	for r in csv.DictReader(open(p, encoding='utf-8')):
		g = int(r.get('FactionGroup') or 0) | int(r.get('FriendGroup') or 0)
		a, h = bool(g & 2), bool(g & 4)
		out[int(r['ID'])] = 'A' if a and not h else 'H' if h and not a else None
	return out


def map_boxes():
	import read_foreverdb
	u = read_foreverdb.read(os.path.join(SRC, 'foreverdb'), {'umaa'})['umaa']
	boxes = {}
	for r in u.values():
		boxes.setdefault(r[0], r)
	return boxes


def to_map(boxes, cont, wx, wy):
	"""World yards on a continent -> the smallest open-world map holding them, as [uiMap, x, y]."""
	best = None
	for m, b in boxes.items():
		if b[1] != cont:
			continue
		x0, y0, x1, y1 = b[7], b[8], b[10], b[11]
		if not (min(x0, x1) <= wx <= max(x0, x1) and min(y0, y1) <= wy <= max(y0, y1)):
			continue
		area = abs((x1 - x0) * (y1 - y0))
		if best is None or area < best[0]:
			x = (y1 - wy) / (y1 - y0) * 100
			y = (x1 - wx) / (x1 - x0) * 100
			best = (area, [m, round(x, 1), round(y, 1)])
	return best and best[1]


def lua_str(s):
	return '"' + str(s).replace('\\', '\\\\').replace('"', '\\"') + '"'


def rank_of(text):
	m = re.search(r'(\d+)', text or '')
	return int(m.group(1)) if m else 0


HEAD = ('-- Made by route/build_class_training.py. Do not edit by hand.',
	'-- What a class trainer teaches and where class trainers stand (Train.lua).',
	'-- Sources: EG Link (CC BY 4.0, efficient.games), cMaNGOS classic-db (GPL-3.0), the game client\'s SkillLineAbility',
	'-- and SpellName (wago.tools), Shortest Path Forever ClassTrainers (GPL-3.0-or-later).',
	'-- spells[class] = { {level, spell, "Name", rank, cost in copper, what comes before (0 nothing, -1 a talent rank, unknown id), race mask}, ... }',
	'-- trainers[class] = { {npc, "Name", "A"|"H"|"B", uiMap, x, y, up to this level (nil: all there is)}, ... }',
	'local _, NR = ...',
	'NR.trainData = { spells = {')


def first_lessons(text):
	"""The trainers' lines, with a 7th value for those who only teach beginners."""
	def one(m):
		b, x, y = BEGIN.get(int(m.group(2))), float(m.group(3)), float(m.group(4))
		few = b and b[0] <= x <= b[1] and b[2] <= y <= b[3]
		return m.group(1) + (', %d }' % FIRST_LESSONS if few else ' }')
	return TRAINER.sub(one, text)


def spell_rows(teaches, trainer_cls):
	"""{class: rows of the file}, what each class's rows come from, and what was left out."""
	rec, lists = recorded(eglink_windows(), trainer_cls)
	races, real = race_masks(), real_spells()
	rows, src, dropped = {}, {}, {}
	for c in CLASSES:
		d, dropped[c], src[c] = settle(teaches[c], rec[c], lists[c], races, real)
		rows[c] = sorted((v['lv'], v['name'], v['rank'], s, v['cost'], v['prev'], races.get(s, 0))
			for s, v in d.items() if v['lv'] > 1)          # level 1 spells come with the character
	return rows, src, dropped


def spell_lines(rows):
	out = []
	for c in sorted(rows):
		out.append(f'\t[{c}] = {{  -- {CLASSES[c]}')
		for lv, nm, rk, s, cost, prev, rm in rows[c]:
			out.append(f'\t\t{{ {lv}, {s}, {lua_str(nm)}, {rk}, {cost}, {prev}, {rm} }},')
		out.append('\t},')
	return out


def in_place():
	"""The spells of the file that stands, settled again; its trainers stay where they are."""
	if not eglink_builds():
		raise SystemExit('no EG Link here: clone eg-link-output-wowf into questdb/.sources/eglink, or set EGLINK_ROOT to your copy')
	with open(OUT, encoding='utf-8') as fh:
		spells, trainers = fh.read().split('\n}, trainers = {\n')
	teaches, trainer_cls = {}, {}
	for c, body in re.findall(r'\n\t\[(\d+)\] = \{[^\n]*\n(.*?)\n\t\}', spells, re.S):
		teaches[int(c)] = {int(s): {'lv': int(lv), 'name': nm, 'rank': int(rk), 'cost': int(cost), 'prev': int(prev)}
			for lv, s, nm, rk, cost, prev, _ in ROW.findall(body)}
	for c, body in re.findall(r'\t\[(\d+)\] = \{\n(.*?)\n\t\}', trainers, re.S):
		trainer_cls.update({int(i): int(c) for i in re.findall(r'\{ (\d+), "', body)})
	for e, c in eglink_trainers()[1].items():
		trainer_cls.setdefault(e, c)
	rows, src, dropped = spell_rows(teaches, trainer_cls)
	with open(OUT, 'w', encoding='utf-8', newline='\n') as fh:
		fh.write('\n'.join([*HEAD, *spell_lines(rows)]) + '\n}, trainers = {\n' + first_lessons(trainers))
	with open(REPORT, encoding='utf-8') as fh:
		report = json.load(fh)
	report.update(spells={CLASSES[c]: len(rows[c]) for c in rows}, sources={CLASSES[c]: v for c, v in src.items()},
		dropped={CLASSES[c]: v for c, v in dropped.items()})
	with open(REPORT, 'w', encoding='utf-8') as fh:
		json.dump(report, fh, indent=1)
	return report


def build():
	db = classicdb(os.path.join(SRC, 'cmangos', 'ClassicDB_1_12_1_z2815.sql.gz'))
	spells = {r['Id']: r for r in db['spell_template']}
	ct = {int(r['Entry']): r for r in db['creature_template']}
	teach = {}
	for r in db['npc_trainer']:
		teach.setdefault(('n', r['entry']), []).append(r)
	for r in db['npc_trainer_template']:
		teach.setdefault(('t', r['entry']), []).append(r)
	eg, eg_cls = eglink_trainers()
	spf = spf_trainers()
	npcs = json.load(open(os.path.join(QDB, 'data', 'npcs.json'), encoding='utf-8'))
	meta = json.load(open(os.path.join(QDB, 'data', 'meta.json'), encoding='utf-8'))
	names = meta.get('map_names') or {}

	# ---- who trains which class
	trainer_cls = {}
	for e, r in ct.items():
		if r.get('TrainerType') == '0' and r.get('TrainerClass') not in ('0', None, '') and int(r['TrainerClass']) in CLASSES:
			trainer_cls[e] = int(r['TrainerClass'])
	for e, c in spf.items():
		if c in CLASSES:
			trainer_cls.setdefault(e, c)
	for e, c in eg_cls.items():
		trainer_cls.setdefault(e, c)
	for e, c in by_title(npcs).items():
		trainer_cls.setdefault(e, c)

	# ---- what each class learned in 2004: {spell: {lv, cost, name, rank, rank before}}
	teaches = {c: {} for c in CLASSES}
	by_name = {}
	for r in db['spell_template']:
		rk = rank_of(r.get('Rank1'))
		if rk and r.get('SpellName'):
			by_name.setdefault((r['SpellName'], rk), int(r['Id']))
	for e, c in trainer_cls.items():
		r = ct.get(e)
		if not r:
			continue
		for row in teach.get(('n', str(e)), []) + teach.get(('t', r.get('TrainerTemplateId') or '0'), []):
			sp = spells.get(row['spell'])
			real = sp['EffectTriggerSpell1'] if sp and sp.get('Effect1') == LEARN and sp.get('EffectTriggerSpell1') not in (None, '0') else row['spell']
			rs = spells.get(real) or {}
			s = int(real)
			if s not in teaches[c] and rs.get('SpellName'):
				rk = rank_of(rs.get('Rank1'))
				teaches[c][s] = {'lv': int(row['reqlevel'] or 0), 'cost': int(row['spellcost'] or 0), 'name': rs['SpellName'], 'rank': rk,
					'prev': (by_name.get((rs['SpellName'], rk - 1)) or -1) if rk > 1 else 0}
	rows, src, dropped = spell_rows(teaches, trainer_cls)

	# ---- where the trainers stand, and for which side
	boxes = map_boxes()
	sides = faction_sides()
	on_side = quest_sides(json.load(open(os.path.join(QDB, 'data', 'quests.json'), encoding='utf-8')))
	spawns = {}
	for r in db['creature']:
		e = int(r['id'])
		if e in trainer_cls and r['map'] in ('0', '1'):
			spawns.setdefault(e, (int(r['map']), float(r['position_x']), float(r['position_y'])))
	trainers = {c: [] for c in CLASSES}
	nospot = []
	for e, c in sorted(trainer_cls.items()):
		n = npcs.get(str(e)) or {}
		at, how = None, None
		if n.get('pos'):
			at, how = stands(n), 'questdb'
		else:
			p = ((eg.get(str(e)) or {}).get('positions') or [None])[0]
			if p and p.get('uiMap') and p.get('mapX') is not None:
				at, how = [p['uiMap'], round(p['mapX'] * 100, 1), round(p['mapY'] * 100, 1)], 'eglink'
			elif e in spawns:
				at = to_map(boxes, *spawns[e])
				how = 'classicdb' if at else None
		name = n.get('name') or (ct.get(e) or {}).get('Name') or (eg.get(str(e)) or {}).get('name')
		side = n.get('faction')
		if side not in ('A', 'H'):
			side = sides.get(int((ct.get(e) or {}).get('Faction') or 0))
			if not side and not n.get('faction'):          # ('AH': seen by both)
				side = on_side.get(e) or BESIDE.get(e)
		if not name or '[' in name or 'UNUSED' in name or name.startswith(('World ', 'Undead ')):
			continue          # classic-db's placeholders, never spawned
		if not at:
			nospot.append({'npc': e, 'name': name, 'class': CLASSES[c]})
			continue
		trainers[c].append({'npc': e, 'name': name, 'side': side if side in ('A', 'H') else 'B', 'at': at, 'how': how,
			'zone': names.get(str(at[0])) or ''})

	# ---- write
	lines = list(HEAD)
	lines += spell_lines(rows)
	lines.append('}, trainers = {')
	for c in sorted(trainers):
		lines.append(f'\t[{c}] = {{')
		for t in trainers[c]:
			lines.append(f'\t\t{{ {t["npc"]}, {lua_str(t["name"])}, "{t["side"]}", {t["at"][0]}, {t["at"][1]}, {t["at"][2]} }},')
		lines.append('\t},')
	lines.append('} }')
	with open(OUT, 'w', encoding='utf-8', newline='\n') as fh:
		fh.write(first_lessons('\n'.join(lines)) + '\n')
	report = {'spells': {CLASSES[c]: len(rows[c]) for c in rows}, 'sources': {CLASSES[c]: v for c, v in src.items()},
		'trainers': {CLASSES[c]: len(v) for c, v in trainers.items()}, 'no_spot': nospot, 'dropped': {CLASSES[c]: v for c, v in dropped.items()},
		'sides': {k: sum(1 for c in trainers.values() for t in c if t['side'] == k) for k in ('A', 'H', 'B')},
		'spot_from': {k: sum(1 for c in trainers.values() for t in c if t['how'] == k) for k in ('questdb', 'eglink', 'classicdb')}}
	os.makedirs(os.path.dirname(REPORT), exist_ok=True)
	json.dump(report, open(REPORT, 'w'), indent=1)
	return report


if __name__ == '__main__':
	r = in_place() if '--in-place' in sys.argv[1:] else build()
	print(json.dumps({k: r[k] for k in ('spells', 'trainers', 'spot_from', 'sides')}))
	print('dropped:', {k: len(v) for k, v in r['dropped'].items()})
	print('no spot:', len(r['no_spot']))
