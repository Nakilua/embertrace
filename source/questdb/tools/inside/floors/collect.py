"""collect.py: every place the arrow can be asked to lead to, as the addon itself writes it -> asked.pkl
    {(m, px, py): {(kind, name, ref): True}}      kind: what it is; ref: 'npc:1' / 'object:1' / 'trigger:..' / None
The addon's own Lua is run (lupa), nothing is copied by hand. Only read."""
import sys,os,re,pickle,json,collections
from look import SC,HERE,R,A
import lupa.lua51 as lua51
OUT=collections.defaultdict(dict); skipped=collections.Counter(); MARKS=collections.defaultdict(dict); MARKS_other=collections.Counter()
MAPS={int(k):v for k,v in json.load(open(R+'/route/map_sizes.json'))['maps'].items() if len(v)>=7}
def add(m,x,y,kind,name,ref=None):
    try: m,x,y=int(m),float(x),float(y)
    except (TypeError,ValueError): skipped['no numbers',kind]+=1; return
    if m not in MAPS or MAPS[m][2] not in (0,1,2991): skipped['inside a dungeon, no land map' if m not in (946,947,1414,1415) else 'whole continent',kind]+=1; return
    if x==0 and y==0: skipped['0,0',kind]+=1; return
    OUT[m,x,y][kind,name or '',ref]=True
def lua(host=None,pre=''):
    L=lua51.LuaRuntime(encoding='latin-1',unpack_returned_tuples=True)
    L.execute('NR={fishing={j={data={}},map={}},kit={},farm={},book={}} setmetatable(NR.fishing.j,{__index=function(t,k) return nil end}) '
      'EmbertraceFishingHost=NR EmbertracePagesHost=NR EmbertraceSixtyHost=NR EmbertraceFarmHost=NR EmbertraceTradesHost=NR EmbertraceTipsHost=NR function UnitFactionGroup() return "Horde" end '+pre)
    return L
def run(L,f,soft=False):
    fn=L.eval('function(s,n) local f,e=loadstring(s,n) if not f then return e end local ok,e=pcall(f,"NakisEmber",NR) if not ok then return e end end')
    e=fn(open(A+f,encoding='latin-1').read(),f)
    if e and not soft: raise SystemExit('%s: %s'%(f,e))
u8=lambda s:s.encode('latin-1').decode('utf-8','replace') if isinstance(s,str) else s
T=lambda t:type(t).__name__.endswith('LuaTable') or hasattr(t,'items') and not isinstance(t,(str,dict))
def arr(t): return [t[i] for i in range(1,len(t)+1)]
def main():
    # --- the guide's own
    for s in pickle.load(open(SC+'/stops.pkl','rb')):
        nm=s['text']; add(*s['id'][:3],'guide '+s['k'],nm,'stop:%s'%(json.dumps(s['id'])))
    L=lua(); D='NakisEmber/Data/'
    for f in ('ProfTrainers','ClassTraining','Inns','Flights','Gates','Gates_Learned','Doors_Learned','Dungeons','Side','Camps','Rounds','Crossings'): run(L,D+f+'.lua')
    N=L.eval('NR')
    for line,t in N.profTrainers.items():
        for r in arr(t): add(r[4],r[5],r[6],'profession trainer',u8(r[2]),'npc:%d'%r[1]) if r[4] else skipped.update([('trainer in a dungeon','profession trainer')])
    for cl,t in N.trainData.trainers.items():
        for r in arr(t): add(r[4],r[5],r[6],'class trainer',u8(r[2]),'npc:%d'%r[1])
    for r in arr(N.inns): add(r[1],r[2],r[3],'innkeeper',u8(r[5]),'name:'+u8(r[5]))
    for k,r in N.flights.items():
        if T(r): add(r[1],r[2],r[3],'flight master',u8(r[5]),'taxi:%d'%k)
    for a in N.gateSeeds.split(';'):
        v=a.split(',')
        if len(v)==6: add(*v[:3],'zone gate','',None); add(*v[3:],'zone gate','',None)
    for r in arr(N.gateBook.gates):
        for q in (r.a,r.b): add(q[1],q[2],q[3],'zone gate','',None)
    for r in arr(N.gateBook.crossings or L.table()):
        for q in (r.a,r.b):
            if q: add(q[1],q[2],q[3],'boat, zeppelin or tram','',None)
    for l in N.doorText.split('\n'):
        k,_,v=l.partition('=')
        for a in re.split('[/@]',v):
            w=a.split()
            if len(w)>=3: add(w[0],w[1],w[2],'learned way in','way in for '+k,None)
    def walk(t,fn,path=()):
        fn(t,path)
        for k,v in t.items():
            if T(v): walk(v,fn,path+(k,))
    def dg(t,p):
        if t.map and t.x and p and p[-1] in ('door','side'): add(t.map,t.x,t.y,'dungeon door',None,'door:%s'%p[0])
        elif p and p[-1]=='side' and t[1] and T(t[1]):
            for q in arr(t): add(q.map,q.x,q.y,'dungeon door',None,'door:%s'%p[0])
    walk(N.dungeonGuides,dg)
    names={}
    for k,t in N.dungeonGuides.items(): names[str(k)]=u8(t.name)
    for v in OUT.values():
        for (a,b,c) in list(v):
            if a=='dungeon door' and not b: del v[a,b,c]; v[a,names[c[5:]],c]=True
    n=[0]
    def sd(t,p):
        if t.q and t.at and T(t.at): add(t.at[1],t.at[2],t.at[3],'side quest giver',u8(t.giver or t.name),'quest-start:%s'%t.q)
        if t.q and t.toAt and T(t.toAt): add(t.toAt[1],t.toAt[2],t.toAt[3],'side quest taker',u8(t.to or t.name),'quest-end:%s'%t.q)
        if p and p[-1]=='at' and not n[0]: pass
    walk(N.sideData,sd)
    for l in N.camps.split('\n'):
        v=l.split(',')
        if len(v)>=6: add(v[2],v[3],v[4],'camp to fight at',u8(v[5]),'name:'+u8(','.join(v[5:])))
    def rd(s,q):
        for g in s.split('|'):
            m=re.match(r'(?:(\d+)@)?(\d+):(.*)',g)
            for x,y in re.findall(r'([\d.]+),([\d.]+)',m[3]): add(m[2],x,y,'one of several spots','quest %s'%q,'quest-any:%s'%q)
    def rr(t,p):
        for k,v in t.items():
            if isinstance(v,str) and re.search(r'\d+:[\d.]+,',v): rd(v,k)
    walk(N.rounds,rr)
    if N.rounds2: walk(N.rounds2,rr)
    for r in arr(N.crossings):
        for q in (r.at,r.land): add(q[1],q[2],q[3],'boat, zeppelin or tram',u8(r.name),None)
    # riding trainers and mount sellers (Train.lua), read as text
    s=open(A+'NakisEmber/Train.lua',encoding='utf-8').read(); a=s[s.index('T.RIDE = {'):s.index('T.MOUNT[96]')]
    for q,nm,m,x,y in re.findall(r'\{ (\d+), "([^"]+)", (\d+), ([\d.]+), ([\d.]+)',a): add(m,x,y,'riding trainer or mount seller',nm,'name:'+nm)
    # nearest: sellers and mailboxes
    run(L,'NakisEmber_Pages/Services.lua')
    for l in N.services.vendors.split('\n'):
        v=l.split(',')
        if len(v)>=7: add(v[1],v[2],v[3],'seller',u8(','.join(v[6:])),'npc:'+v[0])
    for l in N.services.mail.split('\n'):
        v=l.split(',')
        if len(v)==3: add(*v,'mailbox','Mailbox','name:Mailbox')
    # recipe sellers and the rest of the trades
    for f in sorted(os.listdir(A+'NakisEmber_Trades')):
        if f.startswith('Prof_'):
            for l in open(A+'NakisEmber_Trades/'+f,encoding='utf-8'):
                v=l.rstrip('\n').split('|')
                if v[0]=='N' and len(v)>=7 and v[4]: add(v[4],v[5],v[6],'recipe seller or owner',v[2],'npc:'+v[1])
    # the profession pages: "Take me there" to the beasts and sellers of a part (ProfParts.lua, ProfWhere.lua leads)
    for l in open(A+'NakisEmber_Pages/ProfParts.lua',encoding='utf-8'):
        v=l.rstrip('\n').split('|')
        if v[0]=='U' and len(v)>8 and v[6].isdigit() and v[7]:
            w=v[9] if len(v)>9 else ''
            if w[:1]=='@': add(v[6],v[7],v[8],'profession page: dungeon door',w[1:],'doorname:'+w[1:])
            else: add(v[6],v[7],v[8],'profession page: person or foe',v[2],'name:'+v[2])
    # the Level 60 page: the hunt, a stop a line (Sixty.lua, X.hunt)
    s=open(A+'NakisEmber_Sixty/Data.lua',encoding='utf-8').read(); s=s[s.index('NR.sixtyHunt = [['):]; s=s[:s.index(']]')]
    for l in s.split('\n')[1:]:
        v=l.split('|')
        if len(v)>6: add(v[2],v[3],v[4],'level 60 hunt',v[5],'hunt:'+v[5])
    # doors of dungeons when the game and the guide give none (Side.lua, S.DOORS)
    s=open(A+'NakisEmber/Side.lua',encoding='utf-8').read(); s=s[s.index('S.DOORS = {'):]; s=s[:s.index('\n}')]
    for i,m,x,y in re.findall(r'\[(\d+)\] = \{ (\d{4}), ([\d.]+), ([\d.]+) \}',s): add(m,x,y,'dungeon door',names.get(i) or dict(zip('226 240 63 64 227 231 234 316 233 239 241 232 237 228 229 230 246 236 760'.split(),"Ragefire Chasm|Wailing Caverns|The Deadmines|Shadowfang Keep|Blackfathom Deeps|Gnomeregan|Razorfen Kraul|Scarlet Monastery|Razorfen Downs|Uldaman|Zul'Farrak|Maraudon|The Sunken Temple|Blackrock Depths|Blackrock Spire|Dire Maul|Scholomance|Stratholme|Onyxia's Lair".split('|'))).get(i,'dungeon %s'%i),'door:'+i)
    # gathering: the one spot a zone
    ga=lua(); run(ga,'NakisEmber/Data/Gather.lua'); zs=set()
    walk(ga.eval('NR.gather'),lambda t,p:[zs.update(re.findall(r'(\d{4}):\d+',v)) for v in t.values() if isinstance(v,str)])
    for z in sorted(zs): add(z,50,50,'gathering: middle of the zone','the middle of the zone',None)
    # a kill with a handful of spawns: the arrow goes round them (Rounds.lua reads Spawns)
    sp=open(A+'NakisEmber_Spawns/Spawns_Maps_1.lua',encoding='utf-8').read(); qs=open(A+'NakisEmber_Spawns/Spawns_Quests.lua',encoding='utf-8').read(); want=set(re.findall(r'\bn\d+',' '.join(re.findall(r'"([^"]*)"',qs))))
    B="0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz()"; two=lambda a:(B.index(a[0])*64+B.index(a[1]))/10; nn={int(k):v.get('name') for k,v in json.load(open(R+'/questdb/data/npcs.json')).items()}
    for m,t in re.findall(r'\[(\d+)\] ?= ?"([^"]*)"',sp):
        for r in t.split('|'):
            k,_,v=r.partition(':'); pts=[v[i:i+4] for i in range(0,len(v)-3,4)]
            if k in want and 2<=len(pts)<=8:
                for a in pts: add(m,two(a[:2]),two(a[2:]),'one of several spots',nn.get(int(k[1:])) or k,'npc:'+k[1:])
    # every herb, vein, chest and foe the maps show (those the arrow is sent to are in the list already; the rest is kept apart: marks.json)
    fd=open(A+'NakisEmber_Farm/FarmDrops.lua',encoding='utf-8').read(); on={int(k):v.get('name') for k,v in json.load(open(R+'/questdb/data/objects.json')).items()}
    dn=dict(re.findall(r'\n\t\[(\d+)\] = "([^|"]*)\|',fd[fd.index('}, objects = {'):fd.index('}, foes = {')])); un=dict(re.findall(r'\n\t\[(\d+)\] = "([^|"]*)\|',fd[fd.index('}, units = {'):fd.index('}, objects = {')]))
    for txt in (sp,fd[fd.index('}, spots = {'):]):
        for m,t in re.findall(r'\[(\d+)\] ?= ?"([^"]*)"',txt):
            for r in t.split('|'):
                k,_,v=r.partition(':')
                if k[:1] not in 'no' or not k[1:].isdigit(): MARKS_other.update([k[:1]]); continue
                nm=(nn.get(int(k[1:])) or un.get(k[1:])) if k[0]=='n' else (on.get(int(k[1:])) or dn.get(k[1:]))
                if int(m) in MAPS and MAPS[int(m)][2] in (0,1,2991):
                    for i in range(0,len(v)-3,4): MARKS[int(m),two(v[i:i+2]),two(v[i+2:i+4])][({'n':'npc:','o':'object:'}[k[0]]+k[1:],nm)]=True
    # quest database (both sides)
    Q=lua(); 
    for i in range(1,6): run(Q,'NakisEmber_QuestDB/Quests_%d.lua'%i)
    def rows(L2,tag=''):
        db=L2.eval('NakisRoadQuestDB')
        for q,r in db.items():
            for f,k,w in ((6,'quest giver','start'),(7,'quest taker','end')):
                t=r[f]
                if T(t) and t[4]: add(t[4],t[5],t[6],k,u8(t[3]),({'n':'npc:','o':'object:','i':'item:'}[t[1]]+'%d'%t[2]))
    rows(Q); run(Q,'NakisEmber_QuestDB/Horde.lua'); rows(Q); run(Q,'NakisEmber_QuestDB/Open.lua')
    for q,s in Q.eval('NakisRoadQuestAlso').items():
        for g in s.split('|'):
            v=g.split('~')
            if len(v)>=8: add(v[5],v[6],v[7],'quest giver' if v[0]=='g' else 'quest taker',u8(v[4]),{'n':'npc:','o':'object:'}.get(v[2],'item:')+v[3])
    # Look up: everybody and everything it knows
    K=lua(); run(K,'NakisEmber_Lookup/Lookup.lua'); lk=K.eval('NakisRoadLookup')
    jobs={int(k):v.get('jobs') or [] for k,v in json.load(open(R+'/questdb/data/npcs.json')).items()}
    for t,p in ((lk.n,'npc:'),(lk.o,'object:')):
        for i,s in t.items():
            v=s.split('\t')
            for g in v[-1].split(';'):
                w=g.split(',')
                if len(w)==3 and re.fullmatch(r'\d+',w[0]):
                    j=jobs.get(i,[]) if p=='npc:' else []
                    add(*w,'banker' if 'Banker' in j else 'auctioneer' if 'Auctioneer' in j else 'stable master' if 'StableMaster' in j else 'look up: person or foe' if p=='npc:' else 'look up: thing',u8(v[0]),p+'%d'%i)
    # fishing
    F=lua()
    for f in ('Fish','Pools','Tackle','Waters'): run(F,'NakisEmber_FishingFacts/Data/%s.lua'%f)
    run(F,'NakisEmber_FishingMap/Spots.lua'); j=F.eval('NR.fishing.j.data'); fm=F.eval('NR.fishing.map')
    pn={}
    for l in j.pools.split('\n'):
        v=l.split('|')
        if len(v)>2: pn[v[0]]=v[1]
    m=None
    for l in j.spots.split('\n'):
        if l.startswith('#'): m=int(l[1:]); continue
        v=l.split('|')
        if len(v)<3: continue
        ids=[a.split(':')[0] for a in v[0].split(',')]; c=v[2].split(',')
        for k in range(0,len(c)-1,3): add(m,int(c[k])/10,int(c[k+1])/10,'fishing: school or wreck',pn.get(ids[0],ids[0]),'pool:'+','.join(ids))
    for key in fm.keys():
        if key=='POOLS' or not isinstance(fm[key],str): continue
        for l in fm[key].split('\n'):
            if l.startswith('#'): m=int(l[1:]); continue
            v=l.split('|')
            if len(v)<2: continue
            ids=v[0].split(','); c=v[1].split(',')
            for k in range(0,len(c)-1,3): add(m,int(c[k])/10,int(c[k+1])/10,'fishing: school or wreck',pn.get(ids[0],ids[0]),'pool:'+','.join(ids))
    for l in j.waters.split('\n'):
        if l.startswith('#'): m=int(l[1:]); continue
        v=l.split('|')
        if len(v)>6:
            for a,b in ((v[4],v[5]),(v[6],v[7])):
                if a and b and re.fullmatch(r'\d+',a) and re.fullmatch(r'\d+',b): add(m,int(a)/10,int(b)/10,'fishing: a water',u8(v[1]),None)
    for l in j.people.split('\n'):
        v=l.split('|')
        if len(v)>=6: add(v[3],v[4],v[5],'fishing: person',u8(v[1]),'npc:'+v[0])
    for key in ('tackle','quests','contest'):
        for l in j[key].split('\n'):
            v=l.split('|')
            for i,a in enumerate(v):
                w=re.fullmatch(r'(\d{4}),([\d.]+),([\d.]+)',a)
                if w: 
                    nm=v[6] if key=='quests' else v[2] if key=='tackle' else v[0]; add(*w.groups(),'fishing: tackle, quest or contest',u8(nm),('quest-start:'+v[0]) if key=='quests' else None)
    pickle.dump({k:list(v) for k,v in OUT.items()},open(HERE+'/asked.pkl','wb'))
    pickle.dump({k:list(v) for k,v in MARKS.items()},open(HERE+'/askedmarks.pkl','wb')); print(len(MARKS),'marks on the maps; left out:',dict(MARKS_other))
    c=collections.Counter(k[0] for v in OUT.values() for k in {(a[0],) for a in v}); print(len(OUT),'places'); [print('%6d %s'%(n,k)) for k,n in c.most_common()]; print(dict(skipped))
if __name__=='__main__': main()
