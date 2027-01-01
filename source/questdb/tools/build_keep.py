"""build_keep.py: which items each quest on the roads asks you to bring.
Keep.lua reads it so the junk seller never sells them and their
tooltip says to keep them. Our own quest data only (questdb/data/quests.json).

Run after the routes change: python3 questdb/tools/build_keep.py
Writes addon/NakisEmber/Data/QuestNeeds.lua: NR.questNeeds = ";quest:item,item;..." (parsed once, when first asked).
"""
import glob, json, os, re

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
DATA = os.path.join(REPO, 'addon', 'NakisEmber', 'Data')


def main():
	with open(os.path.join(HERE, '..', 'data', 'quests.json'), encoding='utf-8') as fh:
		quests = json.load(fh)
	on_road = set()
	for f in glob.glob(os.path.join(REPO, 'addon', 'NakisEmber_Routes', 'Route_*.lua')):
		with open(f, encoding='utf-8') as fh:
			on_road |= {int(x) for x in re.findall(r'\bq = (\d+),', fh.read())}
	rows = []
	for q in sorted(on_road):
		obs = (quests.get(str(q)) or {}).get('objectives') or []
		items = sorted({int(o['target'][5:]) for o in obs
		                if str(o.get('target') or '').startswith('item:') and not o.get('extra')})
		if items:
			rows.append(f"{q}:{','.join(map(str, items))}")
	with open(os.path.join(DATA, 'QuestNeeds.lua'), 'w', encoding='utf-8', newline='\n') as fh:
		fh.write('-- Made by questdb/tools/build_keep.py from questdb. Do not edit by hand. GPL v3.\n'
		         '-- The items each quest on the roads asks you to bring: ";quest:item,item;...". Keep.lua keeps them.\n'
		         'local _, NR = ...\nNR.questNeeds = ";' + ';'.join(rows) + ';"\n')
	print(f'{len(rows)} quests with items to bring, of {len(on_road)} on the roads')


if __name__ == '__main__':
	main()
