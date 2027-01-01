"""trainer_ranks.py: the skill a trainer really asks for each recipe, as players' trainer windows showed it.

	python3 questdb/tools/trainer_ranks.py          reads questdb/.sources/eglink, writes questdb/client/trainer-ranks.json

EG Link (CC BY 4.0, data from Efficient Games, https://efficient.games) keeps every trainer window its players
opened. AllTheThings' "learned at" is the 2004 number for a few dozen recipes Forever changed (Black Mageweave
Headband says 205, the trainer teaches it at 190). `apply` lays the seen numbers over recipes.json's; it is read by
route/build_professions.py and route/build_farm_drops.py. A recipe AllTheThings gives no trainer, or that only the
client's tables know, counts as a trainer's once COMMON different trainers were seen teaching it: one or two may
be a specialist's (Borgosh Corebender's weapons).
"""
import glob
import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
COMMON = 3
OUT = os.path.join(ROOT, 'client', 'trainer-ranks.json')


def read(eg):
	out, who = {}, {}
	for path in sorted(glob.glob(os.path.join(eg, 'data', 'wowf', '*', 'trainers.json'))):      # the newest build last: it wins
		with open(path, encoding='utf-8') as fh:
			for npc, t in json.load(fh)['trainers'].items():
				for sid, s in (t.get('services') or {}).items():
					if s.get('skill') and s.get('skillRank') and not s.get('profession'):
						out[int(sid)] = int(s['skillRank'])
						who.setdefault(int(sid), set()).add(npc)
	return out, {i for i, w in who.items() if len(w) >= COMMON}


def kept():
	"""trainer-ranks.json, or a plain word on how to make it."""
	if not os.path.exists(OUT):
		raise SystemExit('no questdb/client/trainer-ranks.json: run python3 questdb/tools/trainer_ranks.py first')
	with open(OUT, encoding='utf-8') as fh:
		return json.load(fh)


def ranks():
	return kept()['ranks']


def apply(recipes):
	"""recipes.json's rows (by text id) with the trainers' own numbers; returns how many changed"""
	got = kept()
	n = 0
	for sid, at in got['ranks'].items():
		r = recipes.get(sid)
		if not r or r.get('rank') is not None:
			continue
		new = {'learned_at': at}
		if int(sid) in got['also_taught']:
			new.update(trainer=True, client_only=None)
		n += any(r.get(k) != v for k, v in new.items())
		r.update(new)
	return n


def main():
	seen, common = read(os.path.join(ROOT, '.sources', 'eglink'))
	with open(os.path.join(ROOT, 'data', 'recipes.json'), encoding='utf-8') as fh:
		known = json.load(fh)
	seen = {i: r for i, r in seen.items() if str(i) in known}
	also = sorted(i for i in common if i in seen and not known[str(i)].get('trainer'))
	what = ("The skill trainers ask for a recipe, as players' trainer windows showed it. Data from Efficient Games "
	        '(https://efficient.games), licensed under CC BY 4.0; we kept the newest number of each spell. '
	        'Made by questdb/tools/trainer_ranks.py.')
	with open(OUT, 'w', encoding='utf-8', newline='\n') as fh:
		json.dump({'what': what, 'also_taught': also, 'ranks': {str(i): seen[i] for i in sorted(seen)}}, fh, indent=1)
		fh.write('\n')
	print(len(seen), 'recipes seen at a trainer,', len(also), 'of them a trainer teaches though our list says none')


if __name__ == '__main__':
	main()
