"""Read forever-db's ForeverDB addon data (GPL-3.0, https://github.com/foreverfraddons/forever-db).

forever-db merges QuestieDB's WoW: Forever data, VMaNGOS, cMaNGOS, pfQuest, AllTheThings,
the Forever client tables and players' in-game recordings. We read the two data addons it
ships, ForeverDB/ and ForeverDB_Full/, which are plain Lua:

  ;(function() local t = D.quest
  t[2]={"Sharptalon's Claw",30,20}
  ...
  end)()

Tables we use (keys as forever-db writes them):
  quest  [id] = {title, level, minLevel}
  qg/qe  [id] = {"c123", "o45", "i67"}   givers / takers: creature, object, item
  qx     [id] = QuestieDB detail list (see FIELDS below)
  qtext  [id] = {d=details, o=objectives, ot={objective lines}, ...}   (ForeverDB_Full)
  npc    [id] = {name, sub, minLv, maxLv, rank}
  obj    [id] = {name}
  nfac   [id] = "A" / "H" / "AH"
  spm    ["c123"] = {[uiMap] = {x, y, x, y, ...}}   Forever map spots, 0-1000
  spz    the same, every Forever map position (ForeverDB_Full)
  qsp    [quest] = {[uiMap] = {x, y, ...}}  where players made progress on its objectives (recordings)
  qsrc   [quest] = {"c123", "o45"}  what players looted just before an objective counted up
  qrw    [quest] = {copper, full XP, {choice items}, {items}}  rewards (MaNGOS dumps; XP before the grey cut)
  spw    ["c123"] = {{map, wx, wy, wx, wy, ...}, ...}  world spawns per map, dungeon maps included
  area   [areaId] = {name, map, parent, ...}      dng [areaId] = {name, parentArea, {uiMap, x, y, ...}}  entrances
  umaa   UI map placements {uiMap, map, area, ...}: the maps listed here are the open world
"""
import glob
import os
import re

import lualit

BLOCK = re.compile(r';\(function\(\) local t = D\.(\w+)\n(.*?)\nend\)\(\)', re.S)
TABLES = {'quest', 'qg', 'qe', 'qx', 'qtext', 'npc', 'obj', 'nfac', 'spm', 'spz', 'item', 'qsp', 'qsrc', 'qinfo', 'qrw',
          'spw', 'area', 'dng', 'umaa'}

# qx: positions in QuestieDB's quest detail list (1-based in Lua, 0-based here)
QX = {'races': 0, 'classes': 1, 'pre_single': 2, 'pre_group': 3, 'exclusive': 4, 'breadcrumb_for': 5,
      'next': 6, 'creatures': 7, 'objects': 8, 'items': 9, 'zone': 10, 'flags': 11, 'special': 12,
      'skill': 13, 'rep_rewards': 14, 'explore': 15, 'parent': 16, 'source_item': 17, 'min_rep': 18}


def _parse_block(body):
	body = re.sub(r'(?m)^t\[', ',[', body)
	p = lualit.Parser(lualit.tokenize('{' + body.lstrip(',') + '}'))
	v = p.expr()
	if isinstance(v, list):
		v = {i: x for i, x in enumerate(v, 1)}
	return v


def read(root, want=TABLES):
	"""Returns {table: {key: value}} for the tables in `want`, merged over all data files."""
	out = {k: {} for k in want}
	files = sorted(glob.glob(os.path.join(root, 'ForeverDB', 'ForeverDB*.lua'))) + \
		sorted(glob.glob(os.path.join(root, 'ForeverDB_Full', 'ForeverDB_Full*.lua')))
	if not files:
		raise FileNotFoundError(f'no ForeverDB data files under {root}')
	for f in files:
		with open(f, encoding='utf-8') as fh:
			text = fh.read()
		for m in BLOCK.finditer(text):
			name = m.group(1)
			if name not in out:
				continue
			for k, v in _parse_block(m.group(2)).items():
				out[name].setdefault(k, v)  # the slim ForeverDB comes first; Full only adds
	return out
