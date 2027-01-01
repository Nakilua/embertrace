"""truth_db.py: cMaNGOS classic-db (GPL v3) as plain tables -> r/db.pkl
cre  {entry: [(map,x,y,z,spawndist,movetype)]}   (random-entry spawns under each entry they may be)
gob  {entry: [(map,x,y,z)]}
cname/gname {entry: name}, gtype {entry: type}
move {guid?...} left out: waypoints as extra spots under 'path' {entry: [(map,x,y,z)]}"""
import gzip,re,pickle,csv,collections,sys
import here
SRC=here.dump(); OUT=here.SC+'/r/db.pkl'
T=re.compile(r"\(((?:'(?:\\.|[^'\\])*'|[^()'])*)\)")
def rows(line):
    for m in T.finditer(line):
        yield next(csv.reader([m[1]],quotechar="'",escapechar='\\'))
cre=collections.defaultdict(list); gob=collections.defaultdict(list); cname={}; gname={}; gtype={}; cs={}; gs={}; cse=collections.defaultdict(set); gse=collections.defaultdict(set); path=collections.defaultdict(list); mv=[]; quest_at={}
with gzip.open(SRC,'rt',encoding='utf-8',errors='replace') as f:
    for l in f:
        if not l.startswith('INSERT INTO'): continue
        t=l[13:l.index('`',13)]
        if t=='creature':
            for r in rows(l): cs[int(r[0])]=(int(r[1]),int(r[2]),float(r[4]),float(r[5]),float(r[6]),float(r[10]),int(r[11]))
        elif t=='gameobject':
            for r in rows(l): gs[int(r[0])]=(int(r[1]),int(r[2]),float(r[4]),float(r[5]),float(r[6]))
        elif t=='creature_spawn_entry':
            for r in rows(l): cse[int(r[0])].add(int(r[1]))
        elif t=='gameobject_spawn_entry':
            for r in rows(l): gse[int(r[0])].add(int(r[1]))
        elif t=='creature_template':
            for r in rows(l): cname[int(r[0])]=r[1]
        elif t=='gameobject_template':
            for r in rows(l): gtype[int(r[0])]=int(r[1]); gname[int(r[0])]=r[3]
        elif t=='creature_movement':
            for r in rows(l): mv.append((int(r[0]),float(r[2]),float(r[3]),float(r[4])))
        elif t=='areatrigger_involvedrelation':
            for r in rows(l): quest_at[int(r[0])]=int(r[1])
for g,(e,m,x,y,z,sd,mt) in cs.items():
    if m not in (0,1): continue
    for i in {e}|cse.get(g,set()):
        if i: cre[i].append((m,x,y,z,sd,mt))
for g,(e,m,x,y,z) in gs.items():
    if m not in (0,1): continue
    for i in {e}|gse.get(g,set()):
        if i: gob[i].append((m,x,y,z))
for g,x,y,z in mv:
    if g in cs and cs[g][1] in (0,1):
        for i in {cs[g][0]}|cse.get(g,set()):
            if i: path[i].append((cs[g][1],x,y,z))
pickle.dump(dict(cre=dict(cre),gob=dict(gob),cname=cname,gname=gname,gtype=gtype,path=dict(path),quest_at=quest_at),open(OUT,'wb'))
print('creatures',len(cre),sum(map(len,cre.values())),'objects',len(gob),sum(map(len,gob.values())),'names',len(cname),len(gname),'paths',len(path),'quest triggers',len(quest_at))
