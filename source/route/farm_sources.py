"""farm_sources.py: where every item comes from, read from the cMaNGOS classic world database.

Used by build_farm_drops.py. Reads questdb/.sources/cmangos/ClassicDB_*.sql.gz (cMaNGOS classic-db,
GPL-3; gitignored, see questdb/.sources/) and works out, for every item a foe, a skinning, a
pickpocket, a node or chest drops, or a vendor sells: the chance of one from a kill (or a node), the
reference tables and loot groups worked through as the server rolls them. Where foes stand comes from
pfQuest's spawns, read by the caller. No Wowhead, no Polestar.
"""
import collections
import glob
import gzip
import os
import re

TABLES = ('creature_template', 'gameobject_template', 'creature_loot_template', 'reference_loot_template',
	'gameobject_loot_template', 'skinning_loot_template', 'pickpocketing_loot_template', 'npc_vendor', 'item_template',
	'creature', 'gameobject', 'fishing_loot_template', 'item_loot_template', 'disenchant_loot_template', 'mail_loot_template',
	'npc_vendor_template', 'quest_template', 'creature_questrelation', 'gameobject_questrelation', 'spell_template',
	'npc_trainer', 'npc_trainer_template', 'game_event_creature',
	'game_event', 'creature_template_addon', 'gameobject_spawn_entry', 'spawn_group', 'spawn_group_spawn', 'spawn_group_entry')
# The instances of 1.12, by the server's map number: a source that only stands inside one is named by it
INSTANCES = {33: 'Shadowfang Keep', 34: 'The Stockade', 36: 'The Deadmines', 43: 'Wailing Caverns', 47: 'Razorfen Kraul',
	48: 'Blackfathom Deeps', 70: 'Uldaman', 90: 'Gnomeregan', 109: 'Sunken Temple', 129: 'Razorfen Downs', 189: 'Scarlet Monastery',
	209: "Zul'Farrak", 229: 'Blackrock Spire', 230: 'Blackrock Depths', 249: "Onyxia's Lair", 289: 'Scholomance', 309: "Zul'Gurub",
	329: 'Stratholme', 349: 'Maraudon', 389: 'Ragefire Chasm', 409: 'Molten Core', 429: 'Dire Maul', 469: 'Blackwing Lair',
	509: "Ruins of Ahn'Qiraj", 531: "Temple of Ahn'Qiraj", 533: 'Naxxramas', 30: 'Alterac Valley', 489: 'Warsong Gulch', 529: 'Arathi Basin'}


def _tuples(s):
	i, n, out = 0, len(s), []
	while i < n:
		if s[i] != '(':
			i += 1
			continue
		i += 1
		vals, tok, inq = [], [], False
		while i < n:
			c = s[i]
			if inq:
				if c == '\\':
					tok.append(s[i + 1])
					i += 2
					continue
				if c == "'":
					if i + 1 < n and s[i + 1] == "'":
						tok.append("'")
						i += 2
						continue
					inq = False
				else:
					tok.append(c)
				i += 1
				continue
			if c == "'":
				inq = True
			elif c == ',':
				vals.append(''.join(tok))
				tok = []
			elif c == ')':
				vals.append(''.join(tok))
				out.append(vals)
				i += 1
				break
			else:
				tok.append(c)
			i += 1
	return out


def read_dump(src_dir):
	paths = sorted(glob.glob(os.path.join(src_dir, 'cmangos', 'ClassicDB_*.sql.gz')))
	if not paths:
		return None
	cols, rows, cur = {}, {t: [] for t in TABLES}, None
	with gzip.open(paths[-1], 'rt', encoding='utf-8', errors='replace') as fh:
		for line in fh:
			m = re.match(r'CREATE TABLE `(\w+)`', line)
			if m:
				cur = m.group(1) if m.group(1) in TABLES else None
				if cur:
					cols[cur] = []
				continue
			if cur and line.startswith('  `'):
				cols[cur].append(line.split('`')[1])
				continue
			m = re.match(r'INSERT INTO `(\w+)`', line)
			if m and m.group(1) in TABLES:
				rows[m.group(1)].extend(_tuples(line[line.index('VALUES') + 6:]))
	return {t: [dict(zip(cols[t], r)) for r in rows[t]] for t in TABLES}


def _loot(rows):
	out = collections.defaultdict(list)
	for r in rows:
		out[int(r['entry'])].append((int(r['item']), float(r['ChanceOrQuestChance']), int(r['groupid']), int(r['mincountOrRef']), int(r['maxcount'])))
	return out


def sources(src_dir):
	"""{item: [(how, id, chance percent)]}, creatures {id: (name, lo, hi, rank)}, objects {id: (name, type)},
	items {id: (name, class, subclass, quality, required level)}; how is u (drop), s (skinning),
	p (pickpocket), o (node or chest), v (vendor). None when the dump is not there."""
	D = read_dump(src_dir)
	if D is None:
		return None
	REF = _loot(D['reference_loot_template'])
	memo = {}

	def resolve(rows, depth=0, quest=False):
		"""{item: chance (0-1) that one roll of these rows gives it at least once}; quest: a quest's drops too"""
		miss = collections.defaultdict(lambda: 1.0)      # chance it does not drop, over every independent way

		def add(it, mc, rolls, p):
			if mc < 0:
				ref = -mc
				if depth > 6:
					return
				if (ref, quest) not in memo:
					memo[(ref, quest)] = resolve(REF.get(ref, []), depth + 1, quest)
				for i2, p2 in memo[(ref, quest)].items():
					miss[i2] *= (1 - p * p2) ** max(1, rolls)    # a reference row is rolled maxcount times
			else:
				miss[it] *= 1 - p
		groups = collections.defaultdict(list)
		for it, ch, g, mc, mx in rows:
			if ch < 0:
				if not quest:
					continue                      # a quest's drop: only while you are on it
				ch = -ch
			if g:
				groups[g].append((it, ch, mc, mx))
			else:
				add(it, mc, mx, (ch or 100) / 100)
		for lst in groups.values():               # one of a group drops: unpriced ones share what is left
			ex = sum(ch for _, ch, _, _ in lst if ch > 0)
			zero = [x for x in lst if x[1] == 0]
			share = max(0.0, 100 - ex) / len(zero) if zero else 0
			for it, ch, mc, mx in lst:
				add(it, mc, mx, min(1.0, (ch if ch > 0 else share) / 100))
		return {it: 1 - m for it, m in miss.items()}

	def table(name, quest=False):
		return {e: resolve(rows, 0, quest) for e, rows in _loot(D[name]).items()}
	CL, SK, PP, GO = (table(t) for t in ('creature_loot_template', 'skinning_loot_template', 'pickpocketing_loot_template', 'gameobject_loot_template'))
	cre = {int(r['Entry']): (r['Name'], int(r['MinLevel']), int(r['MaxLevel']), int(r['Rank'])) for r in D['creature_template']}
	obj = {int(r['entry']): (r['name'], int(r['type'])) for r in D['gameobject_template']}
	src = collections.defaultdict(list)
	for r in D['creature_template']:
		e = int(r['Entry'])
		for how, tab, lid in (('u', CL, int(r['LootId'])), ('s', SK, int(r['SkinningLootId'])), ('p', PP, int(r['PickpocketLootId']))):
			for it, p in (tab.get(lid, {}).items() if lid else ()):
				if p > 0:
					src[it].append((how, e, p * 100))
	for r in D['gameobject_template']:
		if int(r['type']) in (3, 25) and int(r['data1']):
			for it, p in GO.get(int(r['data1']), {}).items():
				if p > 0:
					src[it].append(('o', int(r['entry']), p * 100))
	for r in D['npc_vendor']:
		src[int(r['item'])].append(('v', int(r['entry']), 100.0))
	by_tpl = collections.defaultdict(list)                 # vendors that sell a shared list
	for r in D['npc_vendor_template']:
		by_tpl[int(r['entry'])].append(int(r['item']))
	for r in D['creature_template']:
		for it in by_tpl.get(int(r.get('VendorTemplateId') or 0), ()):
			src[it].append(('v', int(r['Entry']), 100.0))
	items = {int(r['entry']): (r['name'], int(r['class']), int(r['subclass']), int(r['Quality']), int(r['RequiredLevel'])) for r in D['item_template']}
	# where the server puts them: ('u'|'o', id) -> the instance's name when every spawn is inside one
	inst = {}
	for kind, tab in (('u', 'creature'), ('o', 'gameobject')):
		maps = collections.defaultdict(set)
		for r in D[tab]:
			maps[int(r['id'])].add(int(r['map']))
		for e, ms in maps.items():
			if ms and not ms & {0, 1}:
				m = min(ms)
				inst[(kind, e)] = INSTANCES.get(m, 'an instance')
	sources.instances = inst
	sources.extra = _extra(D, table, CL, GO, items)
	return src, cre, obj, items


def _extra(D, table, CL, GO, items):
	"""Every other way to get an item: a quest's drops, quests (reward, given), fishing, opening a bag or
	clam, disenchanting, holiday mail, a spell that makes it, PvP rank."""
	x = {}
	# a quest's drops: only while you are on the quest (chance from the loot table, as the server rolls it)
	CLQ, GOQ = table('creature_loot_template', True), table('gameobject_loot_template', True)
	qdrop = collections.defaultdict(list)
	for r in D['creature_template']:
		lid = int(r['LootId'])
		for it, p in (CLQ.get(lid, {}).items() if lid else ()):
			if p > 0 and CL.get(lid, {}).get(it, 0) <= 0:
				qdrop[it].append(('u', int(r['Entry']), p * 100))
	for r in D['gameobject_template']:
		if int(r['type']) in (3, 25) and int(r['data1']):
			for it, p in GOQ.get(int(r['data1']), {}).items():
				if p > 0 and GO.get(int(r['data1']), {}).get(it, 0) <= 0:
					qdrop[it].append(('o', int(r['entry']), p * 100))
	x['qdrop'] = qdrop
	# quests: who gives them, what they need, give and reward
	givers = collections.defaultdict(list)
	for r in D['creature_questrelation']:
		givers[int(r['quest'])].append(('n', int(r['id'])))
	for r in D['gameobject_questrelation']:
		givers[int(r['quest'])].append(('o', int(r['id'])))
	quests, reward, given, needed = {}, collections.defaultdict(list), collections.defaultdict(list), collections.defaultdict(list)
	for r in D['quest_template']:
		q = int(r['entry'])
		quests[q] = (r['Title'], int(r['QuestLevel']), int(r['ZoneOrSort']), givers.get(q, []))
		for c in ('RewChoiceItemId1', 'RewChoiceItemId2', 'RewChoiceItemId3', 'RewChoiceItemId4', 'RewChoiceItemId5', 'RewChoiceItemId6',
				'RewItemId1', 'RewItemId2', 'RewItemId3', 'RewItemId4'):
			if int(r[c]):
				reward[int(r[c])].append(q)
		if int(r['SrcItemId']):
			given[int(r['SrcItemId'])].append(q)
		for c in ('ReqItemId1', 'ReqItemId2', 'ReqItemId3', 'ReqItemId4'):
			if int(r[c]):
				needed[int(r[c])].append(q)
	x['quests'], x['reward'], x['given'], x['needed'] = quests, reward, given, needed
	# fishing: by the area or zone you fish in
	fish = collections.defaultdict(list)
	for area, got in table('fishing_loot_template').items():
		for it, p in got.items():
			if area and p > 0:
				fish[it].append((area, p * 100))
	x['fish'] = fish
	# found inside another item (a bag, a clam, a box)
	inside = collections.defaultdict(list)
	for box, got in table('item_loot_template').items():
		for it, p in got.items():
			if p > 0 and it != box:
				inside[it].append((box, p * 100))
	x['inside'] = inside
	# disenchanting: the item levels of the gear that gives it
	de_lv = collections.defaultdict(list)
	for r in D['item_template']:
		if int(r['DisenchantID']):
			de_lv[int(r['DisenchantID'])].append(int(r['ItemLevel']))
	dis = {}
	for de, got in table('disenchant_loot_template').items():
		lv = de_lv.get(de)
		for it, p in (got.items() if lv else ()):
			lo, hi = min(lv), max(lv)
			o = dis.get(it)
			dis[it] = (min(lo, o[0]), max(hi, o[1])) if o else (lo, hi)
	x['disenchant'] = dis
	x['mail'] = {int(r['item']) for r in D['mail_loot_template']}
	# a spell that makes it (a class's own: healthstones, conjured food; professions come from the recipe list)
	spell = {}
	for r in D['spell_template']:
		for c in ('EffectItemType1', 'EffectItemType2', 'EffectItemType3'):
			it = int(r[c] or 0)
			if it and it not in spell and r['SpellName']:
				spell[it] = (int(r['Id']), r['SpellName'])
	x['spell'] = spell
	# the skill a recipe is learned at: its trainer's requirement, or the recipe item's (the client's own
	# tables only say where it turns orange)
	learns = {}
	for r in D['spell_template']:
		for c in ('EffectTriggerSpell1', 'EffectTriggerSpell2', 'EffectTriggerSpell3'):
			if int(r[c] or 0):
				learns.setdefault(int(r['Id']), int(r[c]))
	need = {}
	def put(sp, v):
		if v > 0 and (sp not in need or v < need[sp]):
			need[sp] = v
	for r in D['npc_trainer'] + D['npc_trainer_template']:
		sp = int(r['spell'])
		v = int(r['reqskillvalue']) if int(r['reqskill']) else 1
		put(sp, v)
		if sp in learns:
			put(learns[sp], v)
	for r in D['item_template']:
		if int(r['class']) == 9 and int(r['RequiredSkillRank']):
			for c in ('spellid_1', 'spellid_2'):
				sp = int(r[c] or 0)
				if sp and sp != 483:
					put(sp, int(r['RequiredSkillRank']))
					if sp in learns:
						put(learns[sp], int(r['RequiredSkillRank']))
	x['craft_need'] = need
	x['honor'] = {int(r['entry']): int(r['requiredhonorrank']) for r in D['item_template'] if int(r['requiredhonorrank'])}
	x['item_level'] = {int(r['entry']): int(r['ItemLevel']) for r in D['item_template']}
	return x
