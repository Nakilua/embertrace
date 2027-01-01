"""build_after60.py: the After 60 page's stories (NakisEmber_Pages/AfterData.lua).

  python3 route/build_after60.py

The routes stop paying at 60, so they leave a few things out on purpose (route/complete_known.json
had them as reasons). The page lists them: the chain that upgrades the dungeon armour
set, each city's cloth hand-ins, the two Timbermaw totems, and the robot on the Tanaris beach. Only the
quests' ids, in order; the addon reads the rest from NakisEmber_QuestDB.

  { name = , about = , A = { ids }, H = { ids },   (or ids = { } for both sides)
    loose = true  each stands on its own; last = true  all but the last do, and it opens after them,
    cloth = { [quest] = item }, how = { [quest] = "where it starts, when nobody gives it" },
    place = { [giver] = "where they stand, when no map has them" } }
"""
import json
import os

import build_side as B
import complete as C

OUT = os.path.join(B.ROOT, 'addon', 'NakisEmber_Pages', 'AfterData.lua')
# who each cloth quartermaster collects for (their own titles where the client shows one)
CLOTH_FOR = {'Clavicus Knavingham': 'Stormwind', 'Raedon Duskstriker': 'Darnassus', 'Mistina Steelshield': 'Ironforge',
	'Bubulo Acerbus': 'Gnomeregan', 'Belanaa Windveil': 'High Order', 'Ralston Farnsley': 'Undercity',
	'Rumstag Proudstrider': 'Thunder Bluff', 'Rashona Straglash': 'Orgrimmar', 'Vehena': 'Darkspear',
	'Oura Stormspinner': 'Windshaper'}
CLOTH = {'Wool': 2592, 'Silk': 4306, 'Mageweave': 4338, 'Runecloth': 14047}
ARMOUR_END = {'A': 8997, 'H': 8998}          # Back to the Beginning: the last quest every class shares
# givers with no spot on a world map, and where the quests' own words (8970) and their dungeon pages put them
PLACE = {'Bodley': 'inside Blackrock Mountain', 'Ysida Harmon': 'inside Stratholme', 'Spirit of Lord Valthalak': 'inside Blackrock Spire'}
ROBOT = [84135, 84137, 84138, 84146, 84211, 84212, 84213]
TOTEMS = {8470: 'Off the Deadwood furbolgs in Felwood', 8471: 'Off the Winterfall furbolgs in Winterspring'}


def main():
	quests, npcs, items = B.load('quests.json'), B.load('npcs.json'), B.load('items.json')
	B.NPCS.update(npcs)

	def live(q):
		return C.out_reason(q) is None
	stories = []
	ends = {}
	for s, last in ARMOUR_END.items():
		tail = sorted(q['id'] for q in quests.values() if q.get('name') == 'Saving the Best for Last' and live(q) and last in (q.get('pre') or []))
		ends[s] = B.chain_of(last, quests, s) + [last] + tail
	stories.append(['name = "Dungeon armor"',
		'about = "A long quest chain. You trade your dungeon armor set for a better one, piece by piece. It takes you through the level 60 dungeons."',
		'A = ' + B.ids(ends['A']), 'H = ' + B.ids(ends['H']),
		'place = { ' + ', '.join(f'[{B.lua_str(k)}] = {B.lua_str(v)}' for k, v in PLACE.items()) + ' }'])
	by = {}
	for q in quests.values():
		if (q.get('name') or '').startswith('A Donation of ') and live(q):
			by.setdefault(B.giver(q, npcs), []).append(q)
	for who in CLOTH_FOR:                 # (a new quartermaster must be named above: KeyError below says so)
		got = sorted(by.pop(who), key=lambda q: (q['min_level'], q['id']))
		cloth = {q['id']: next(i for w, i in CLOTH.items() if q['name'].endswith(w)) for q in got}
		stories.append([f'name = "{CLOTH_FOR[who]} cloth"', 'about = "Hand in 60 of each cloth, once each, for reputation. Runecloth comes after the others."',
			f"{got[0]['faction']} = {B.ids(q['id'] for q in got)}", 'last = true', 'cloth = { ' + ', '.join(f'[{k}] = {v}' for k, v in cloth.items()) + ' }'])
	if by:
		raise SystemExit(f'cloth hand-ins of someone not named in CLOTH_FOR: {sorted(by)}')
	how = {}
	for k, where in TOTEMS.items():
		item = quests[str(k)]['start'][0].split(':')[1]
		rates = [v for v in items[item]['sources'].values()]
		how[k] = f'{where}, about {round(sum(rates) / len(rates))} in 100'
	stories.append(['name = "Timbermaw totems"', 'about = "Two rare drops the furbolgs of Timbermaw Hold want. They only talk to you once you are Neutral with them."',
		'ids = ' + B.ids(TOTEMS), 'loose = true', 'how = { ' + ', '.join(f'[{k}] = {B.lua_str(v)}' for k, v in how.items()) + ' }'])
	stories.append(['name = "Tanaris robot"', 'about = "A broken robot on the south shore of Tanaris, and the quests that come after it."', 'ids = ' + B.ids(ROBOT)])
	with open(OUT, 'w', encoding='utf-8', newline='\n') as fh:
		fh.write('-- Made by route/build_after60.py from questdb. Do not edit by hand.\n'
			'-- The After 60 page (AfterSixty.lua): what the routes leave out on purpose, by story, quest ids in order.\n'
			'local NR = _G.EmbertracePagesHost\nif not NR then return end\nNR.afterData = {\n'
			+ ''.join('\t{ ' + ', '.join(s) + ' },\n' for s in stories) + '}\n')
	print(f'{OUT}: {len(stories)} stories')


if __name__ == '__main__':
	main()
