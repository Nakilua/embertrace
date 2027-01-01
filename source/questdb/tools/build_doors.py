"""The doors players learned by walking them: addon/NakisEmber/Data/Doors_Learned.lua.

Doors.lua learns, from where you stand when a quest is offered, handed in or ticked off while
you are indoors, the way in (the last place you stood outside) and the spot inside, one fact per
"<quest>:<accept|turnin|do>". What our own play recorded is kept as one file per game build ("doors"),
and this puts every recorded file's doors into one table the addon ships, so a player who never walked
that quest's door still gets led to it first. A door of your own walking wins.

Up to three ways in per quest, the first recorded file's first. Nothing but map spots and heights.
Run: python3 questdb/tools/build_doors.py
"""
import glob
import json
import math
import os

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, '..', '..'))
OUT = os.path.join(REPO, 'addon', 'NakisEmber', 'Data', 'Doors_Learned.lua')
KEEP = 3
SAME = 0.4          # map units: two doors nearer than this are one (Doors.lua's SAME_DOOR)
FAR = 400           # yards: a door further than this from the spot inside was learned wrong (Doors.lua's D.FAR)
with open(os.path.join(REPO, 'route', 'map_sizes.json'), encoding='utf-8') as _fh:
	MAPS = {int(k): v for k, v in json.load(_fh)['maps'].items() if len(v) >= 7}


def world(m, x, y):
	"""(continent, x, y) in world yards, or None for a map with no known size."""
	v = MAPS.get(m)
	if not v:
		return None
	c, x0, y0, x1, y1 = v[2:7]
	return c, x1 - (y / 100) * (x1 - x0), y1 - (x / 100) * (y1 - y0)


def too_far(door, at):
	"""True when the door is on the same continent as the spot inside and more than FAR yards from it.
	The addon never leads to one of those (D.FAR), so it is not shipped (7 such rows,
	most a Stranglethorn door 2,700 yards from Booty Bay)."""
	a, b = at and world(at[0], at[1], at[2]), world(door[0], door[1], door[2])
	return bool(a and b and a[0] == b[0] and math.hypot(a[1] - b[1], a[2] - b[2]) > FAR)


def merged(files):
	"""{key: {doors: [[map, x, y]], at: [map, x, y, z]}} from the recorded files, in name order."""
	out = {}
	for f in sorted(files):
		with open(f, encoding='utf-8') as fh:
			data = json.load(fh)
		for key, rec in (data.get('doors') or {}).items():
			if not key.split(':')[0].isdigit() or int(key.split(':')[0]) <= 0:      # no quest attached
				continue
			e = out.setdefault(key, {'doors': []})
			at = e.get('at') or rec.get('at')
			for d in rec.get('doors') or []:
				if too_far(d, at):
					continue
				if len(e['doors']) < KEEP and not any(o[0] == d[0] and abs(o[1] - d[1]) < SAME and abs(o[2] - d[2]) < SAME for o in e['doors']):
					e['doors'].append(d[:3])
			if rec.get('at') and 'at' not in e:
				e['at'] = rec['at']
	return {k: e for k, e in out.items() if e['doors']}


def num(v):
	return ('%.2f' % v).rstrip('0').rstrip('.')


def lua(book):
	"""One string, a line "<key>=<doors>@<at>" per quest: doors are "m x y" joined by "/", at is "m x y[ z]".
	Read with a match when a quest's door is wanted (Doors.lua), so no table per door is held
	at login (99 doors as tables were about 10 KB of the memory guard)."""
	rows = ['-- Made by questdb/tools/build_doors.py from what our own play recorded. Do not edit by hand.',
	        '-- The ways in that players learned by walking them: "<quest>:<accept|turnin|do>".',
	        '-- One string, a line "key=m x y/m x y@m x y z" each, read by NR.doors.entryOf when a door is wanted.',
	        'local _, NR = ...']
	parts = []
	for key in sorted(book, key=lambda k: (int(k.split(':')[0]), k)):
		e = book[key]
		doors = '/'.join('%d %s %s' % (d[0], num(d[1]), num(d[2])) for d in e['doors'])
		at = e.get('at')
		if at:
			doors += '@%d %s %s%s' % (at[0], num(at[1]), num(at[2]), (' ' + num(at[3])) if len(at) > 3 else '')
		parts.append('%s=%s' % (key, doors))
	rows.append('NR.doorText = "\\\n' + ''.join(p + '\\\n' for p in parts) + '"')
	return '\n'.join(rows) + '\n'


def main():
	book = merged(glob.glob(os.path.join(REPO, 'questdb', 'recorded', '*.json')))
	with open(OUT, 'w', encoding='utf-8', newline='\n') as fh:
		fh.write(lua(book))
	print(f'{os.path.relpath(OUT, REPO)}: {len(book)} quests with a learned door')


if __name__ == '__main__':
	main()
