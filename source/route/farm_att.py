"""Where AllTheThings (MIT) files an item, for the items nothing else places.

Reads its compiled Forever database (db/Camelot/Categories at commit 490cb085, in
questdb/.sources/att-items/): what ATT ships, so entries commented out in its source files are
not here. ATT gives no drop chance and none is made up. Anything marked removed or never made is
left out. read() returns {item: [(kind, id, place)]}: kind is 'drop' or 'sold' (id a creature),
'object', 'reward' or 'wants' (id a quest), 'zone' or 'starter' (id 0); place is a uiMap id, an instance's name, or None.
"""
import glob
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'questdb', 'tools'))
import lualit  # noqa: E402

C = lualit.Call
VENDORS, STARTER = -58, -796          # ATT's header ids
# Forever's own instances have no map in ATT's data: named as ATT's source files name them
NEW_INSTANCES = {2959: 'City of Dalaran', 3065: 'Hall of Thanes', 3039: "Krol'dok Stronghold", 2970: 'The Drowned City',
	2998: 'Excavation Site: Wetlands', 2994: 'Alcaz Prison', 2999: 'Ruins of Lordaeron', 3109: 'Manor Mistmantle'}


def _ids(props, one, many):
    got = props.get(many)
    out = [x for x in got if isinstance(x, int)] if isinstance(got, list) else []
    if isinstance(props.get(one), int):
        out.insert(0, props[one])
    return out


def _props(node):
    return next((a for a in node.args if isinstance(a, dict)), {})


def read(folder):
    out = {}
    files = sorted(glob.glob(os.path.join(folder, '*.lua')))
    if not files:
        raise SystemExit('AllTheThings is missing: put its db/Camelot/Categories in ' + folder)

    def add(item, kind, ident, place):
        got = out.setdefault(item, [])
        if (kind, ident, place) not in got:
            got.append((kind, ident, place))

    def walk(node, ctx):
        if isinstance(node, (list, dict)):
            for x in node if isinstance(node, list) else node.values():
                walk(x, ctx)
            return
        if not isinstance(node, C):
            return
        name, p = node.name, _props(node)
        if p.get('u') in (1, 2) or p.get('rwp'):
            return                                        # never made, or taken out again
        head = node.args[0] if node.args else None
        sub = dict(ctx)
        if name == 'm' and isinstance(head, int):
            sub['place'] = head
        elif name == 'inst':
            maps = _ids(p, 'mapID', 'maps')
            sub['place'] = NEW_INSTANCES.get(head) or (maps[0] if maps else None)
        elif name == 'h' and head == VENDORS:
            sub['vendor'] = True
        elif name == 'h' and head == STARTER:
            sub['starter'] = True
        elif name == 'n' and isinstance(head, int) and head > 0:
            sub['npcs'] = [head]
        elif name == 'e':
            sub['npcs'] = _ids(p, 'npcID', 'crs') or _ids(p, 'creatureID', 'cr') or None
        elif name == 'o' and isinstance(head, int):
            sub['object'] = head
        elif name == 'qo':
            sub['object'] = None
            for v in p.get('providers') or []:
                if isinstance(v, list) and len(v) > 1 and v[0] == 'i' and sub.get('quest'):
                    add(v[1], 'wants', sub['quest'], sub.get('place'))
                    for n in _ids(p, 'cr', 'crs')[:3]:
                        add(v[1], 'drop', n, sub.get('place'))
        elif name == 'prof':
            sub['craft'] = True                           # listed by what makes it: not a place
        elif name == 'q' and isinstance(head, int):
            sub = dict(ctx, quest=head, npcs=None, object=None)
            for v in p.get('providers') or []:
                if isinstance(v, list) and len(v) > 1 and v[0] == 'i':
                    add(v[1], 'wants', head, ctx.get('place'))
        for cost in p.get('cost') or [] if isinstance(p.get('cost'), list) else []:
            if isinstance(cost, list) and len(cost) > 1 and cost[0] == 'i' and sub.get('quest'):
                add(cost[1], 'wants', sub['quest'], sub.get('place'))
        item = None
        if name == 's' and len(node.args) > 1 and isinstance(node.args[1], int):
            item = node.args[1]
        elif name in ('i', 'toy') and isinstance(head, int):
            item = head
        elif name == 'r' and isinstance(p.get('itemID'), int) and _ids(p, 'cr', 'crs'):
            item = p['itemID']                            # a recipe, filed with who drops it
        if item:
            where = sub.get('place')
            npcs = _ids(p, 'cr', 'crs') or sub.get('npcs') or []
            sold = sub.get('vendor') or bool(p.get('cost'))
            if sub.get('object') and sub.get('quest'):
                add(item, 'object', sub['object'], where)        # picked up for the quest, not its reward
                add(item, 'wants', sub['quest'], where)
            elif sub.get('quest'):
                add(item, 'reward', sub['quest'], where)
            elif sub.get('starter'):
                add(item, 'starter', 0, None)
            elif sub.get('craft'):
                pass
            elif sub.get('object'):
                add(item, 'object', sub['object'], where)
            elif npcs:
                for n in npcs[:3]:
                    add(item, 'sold' if sold else 'drop', n, where)
            elif where and not sold:
                add(item, 'zone', 0, where)
        for a in node.args:
            walk(a, sub)

    for f in files:
        if os.path.basename(f)[:-4] in ('HiddenQuestTriggers', 'NeverImplemented', 'Unsorted'):
            continue
        with open(f, encoding='utf-8') as fh:
            walk(lualit.parse_expr_at(fh.read(), r'categories\.\w+\s*='), {})
    return out
