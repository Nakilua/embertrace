"""know.py: for every asked place, the true positions (with a height) of who or what is looked for there -> known.pkl
    {(m,px,py): dict(c, x, y, near=yards of coarseness, items=[dict(kind, name, area, known=[(x,y,z,who,src)], played=[(x,y,z,indoors,visits,who)])])}
src: cmangos, client-object, client-trigger, client-poi, taxi, door-trigger"""
import sys,os,pickle,json,math,csv,re,gzip,collections
from look import SC,HERE,R,here,extra
MAPS={int(k):v for k,v in json.load(open(R+'/route/map_sizes.json'))['maps'].items() if len(v)>=7}
def world(m,px,py):
    b=MAPS[m]; return b[2],b[5]-(b[5]-b[3])*py/100,b[6]-(b[6]-b[4])*px/100
def usable(a):
    """player heights in Stormwind are those of the bare ground under the city, and some in Undercity have lost their minus sign: not used"""
    c,x,y,z=a[:4]; inm=lambda b:c==b[2] and b[3]<=x<=b[5] and b[4]<=y<=b[6]
    return not inm(MAPS[1453]) and not(inm(MAPS[1458]) and z>0)
J=lambda n: json.load(open(R+'/questdb/data/%s.json'%n,encoding='utf-8'))
norm=lambda s:re.sub(r'^innkeeper ','',(s or '').strip().lower())
def main():
    asked=pickle.load(open(HERE+'/asked.pkl','rb')); db=pickle.load(open(SC+'/r/db.pkl','rb')); cre,gob,path=db['cre'],db['gob'],db['path']; N,O,I,Q=J('npcs'),J('objects'),J('items'),J('quests'); stops={json.dumps(s['id']):s for s in pickle.load(open(SC+'/stops.pkl','rb'))}; hz=extra('hz.json',{})
    byname=collections.defaultdict(set)
    for i,n in db['cname'].items(): byname[norm(n)].add('npc:%d'%i)
    for i,r in N.items(): byname[norm(r.get('name'))].add('npc:'+i)
    for i,n in db['gname'].items(): byname['o '+norm(n)].add('object:%d'%i)
    for i,r in O.items(): byname['o '+norm(r.get('name'))].add('object:'+i)          # (the game's new things too: its own mailboxes)
    gobj=collections.defaultdict(list)
    for r in csv.DictReader(open(SC+'/db2/GameObjects.csv')): gobj[norm(r['Name_lang'])].append((int(r['OwnerID']),float(r['Pos_0']),float(r['Pos_1']),float(r['Pos_2'])))
    trig={int(r['ID']):(int(r['ContinentID']),*(float(r['Pos_%d'%i]) for i in range(3)),float(r['Radius'])) for r in csv.DictReader(open(SC+'/db2/AreaTrigger.csv'))}
    taxi={int(r['ID']):(int(r['ContinentID']),*(float(r['Pos_%d'%i]) for i in range(3))) for r in csv.DictReader(open(SC+'/db2/TaxiNodes.csv'))}
    fp=J('flightpaths'); tele=[]
    t=gzip.open(here.dump(),'rt',errors='replace').read(); i=t.index('INSERT INTO `areatrigger_teleport`'); t=t[i:t.index(';\n',i)]
    # the doors of dungeons: where you step in (the game's own trigger), and where the game puts you when you come out (cMaNGOS)
    for a,b,to,x,y,z in re.findall(r"\((\d+),('(?:[^'\\]|\\.)*'|NULL),\d+,\d+,\d+,\d+,(\d+),([-\d.]+),([-\d.]+),([-\d.]+),",t):
        a,to=int(a),int(to); b=b.strip("'").replace("\\'","'")
        if to not in (0,1) and a in trig and trig[a][0] in (0,1): tele.append((to,b)+trig[a])
        if to in (0,1) and not(a in trig and trig[a][0] in (0,1)) and 'after' not in b and 'Fall' not in b: tele.append((None,b,to,float(x),float(y),float(z),0))
    pickle.dump(tele,open(HERE+'/tele.pkl','wb'))
    def exp(w,depth=0):
        k,_,i=w.partition(':')
        if k=='item' and depth<2:
            o=[]
            for s in (I.get(i) or {}).get('sources') or {}: o+=exp(s,depth+1)
            return o
        return [w] if k in('npc','object') and i.isdigit() else []
    def spots(w):
        k,_,i=w.partition(':')
        if k not in('npc','object') or not i.isdigit(): return []
        i=int(i); l=[(a[0],a[1],a[2],a[3],w,'cmangos') for a in (cre if k=='npc' else gob).get(i,())]
        if k=='object' and not l:
            n=(O.get(str(i)) or {}).get('name') or db['gname'].get(i); l=[a+(w,'client-object') for a in gobj.get(norm(n),())] if n else []
        return l
    dock=[]; T=open(here.SPF+'/Data/Routes.lua').read()
    for l in re.findall(r'^\t\{ (map = .*) \},$',T[T.index('ns.Docks = {'):T.index('ns.Docks = {')+6000],re.M):
        v=[tuple(map(float,q)) for q in re.findall(r'map = (\d+), x = (-?[\d.]+), y = (-?[\d.]+), z = (-?[\d.]+)',l)]; h=v[0]
        if h[3]>40 and h[0]<2 and (len(v)<2 or math.hypot(h[1]-v[1][1],h[2]-v[1][2])>30): dock.append((int(h[0]),)+h[1:3]+(h[3]-19,5,'the zeppelin hangs at height %.0f here, and its landing is about 19 yd below that'%h[3]))        # (so at all the towers: 53.6 under 71.9, 31.3 under 49.5, 97.0 under 117.7)
        else: w=v[-1]; dock.append((int(w[0]),)+w[1:4]+(3.5,'the landing is at height %.0f'%w[3]))
    for t in tele:
        if 'Deeprun' in t[1] and t[0] is None: dock.append((t[2],t[3],t[4],t[5],3,'the way out of the tram ends at height %.1f'%t[5]))
    # people talked to indoors in our own recorded play (a way in is written only then)
    ind=collections.defaultdict(set); import glob
    for f in sorted(glob.glob(os.path.join(R,'questdb','recorded','*.json'))):
        d=json.load(open(f)); 
        for k,v in (d.get('doors') or {}).items():
            q,_,t=k.partition(':')
            for w in (Q.get(q) or {}).get({'accept':'start','turnin':'end'}.get(t),[]) or []:
                if v.get('at'): ind[w].add(tuple(v['at'])+(k,))
    # everybody and everything by where it stands, to find who an errand names ("buy Coarse Thread from Abigail Shiel")
    G=collections.defaultdict(list); called={}
    for t,p,nn in ((cre,'npc:','cname'),(gob,'object:','gname')):
        for i,l in t.items():
            v=(( N if p=='npc:' else O).get(str(i)) or {}).get('name') or db[nn].get(i)
            if v and len(v)>=5:
                called[p+str(i)]=v.lower()
                for a in l: G[a[0],int(a[1]//20),int(a[2]//20)].append((a[1],a[2],p+str(i)))
    for k,l in hz.items():
        w=('npc:' if k[0]=='c' else 'object:')+k[1:]; v=((N if k[0]=='c' else O).get(k[1:]) or {}).get('name') or called.get(w)
        if v and len(v)>=5:
            called[w]=v.lower()
            for a in l: G[a[0],int(a[1]//20),int(a[2]//20)].append((a[1],a[2],w))
    def called_for(text,c,x,y,far=12):
        t=text.lower(); return sorted({w for i in range(int((x-far)//20),int((x+far)//20)+1) for j in range(int((y-far)//20),int((y+far)//20)+1) for a,b,w in G.get((c,i,j),()) if math.hypot(a-x,b-y)<=far and re.search(r"(?<![a-z'])"+re.escape(called[w])+r"(?![a-z])",t)})
    out={}; n=collections.Counter()
    for key,L in asked.items():
        m=key[0]; c,x,y=world(*key); b=MAPS[m]; dec=lambda v:0.01 if abs(v*10-round(v*10))>1e-6 else 0.1; items=[]
        for kind,name,ref in L:
            who=[]; kn=[]; dz=None; area=False; door=False; reach=60; played=[]
            if ref and ref.startswith('stop:'):
                s=stops[ref[5:]]; who=s['who']; kn=[tuple(a) for a in s['known']]; area=s['k']=='do'; reach=130 if area else 60
                kn=[a for a in kn if math.hypot(a[0]-x,a[1]-y)<=reach]
                if area and not any(math.hypot(a[0]-x,a[1]-y)<=12 for a in kn):          # an errand to somebody who stands right there, though the list of targets does not say so
                    ws=called_for(s['text'],c,x,y)
                    if ws: who=ws; area=False; reach=60; kn=[a[1:] for w in ws for a in spots(w) if a[0]==c and math.hypot(a[1]-x,a[2]-y)<=60]
            else:
                if ref:
                    k,_,v=ref.partition(':')
                    if k in('npc','object','item'): who=[ref]
                    elif k=='doorname': door=next((t[0] for t in tele if t[0] and v.lower() in t[1].lower()),True)
                    elif k=='hunt': who=sorted(byname.get(norm(v),set())|byname.get('o '+norm(v),set())|byname.get('o '+norm(v).replace('the ',''),set()))
                    elif k=='name': who=sorted(byname.get(norm(v),set())|(byname.get('o '+norm(v),set()) if kind=='mailbox' else set()))
                    elif k=='pool': who=['object:'+a for a in v.split(',')]
                    elif k=='quest-start': who=(Q.get(v) or {}).get('start') or []
                    elif k=='quest-end': who=(Q.get(v) or {}).get('end') or []
                    elif k=='quest-any':
                        q=Q.get(v) or {}; who=[o.get('target') for o in q.get('objectives') or [] if o.get('target')]+[f for o in q.get('objectives') or [] for f in o.get('from') or []]+(q.get('start') or [])+(q.get('end') or [])
                    elif k=='taxi':
                        t=taxi.get(int(v)); who=['npc:%d'%a for a in (fp.get(v) or {}).get('npcs') or []]
                        if t and t[0]==c and math.hypot(t[1]-x,t[2]-y)<=40: kn.append((t[1],t[2],t[3],'flight point','taxi'))
                    elif k=='door': door=int(v)
                inside=[w for w in who if w.startswith('npc:') and (N.get(w[4:]) or {}).get('pos_source')=='foreverdb-door']
                if inside and len(inside)==len(who): door=True
                if door is not False:
                    for t in tele:
                        if t[2]==c and math.hypot(t[3]-x,t[4]-y)<=60 and (door is True or t[0] in (door,None)): kn.append((t[3],t[4],t[5],t[1],'door-trigger'))
                    kn.sort(key=lambda a:math.hypot(a[0]-x,a[1]-y)); who=[]
                area=kind in('camp to fight at',)
                ex=[w for v in who for w in exp(v)]
                sp=[a for w in ex for a in spots(w) if a[0]==c]
                if kind in('profession page: person or foe','look up: person or foe','look up: thing','quest giver','quest taker','one of several spots'):
                    near=[a for a in sp if math.hypot(a[1]-x,a[2]-y)<=130]
                    if len(near)>3 and not kind.startswith('quest'): area=True
                reach=130 if area else 60
                kn+=[a[1:] for a in sp if math.hypot(a[1]-x,a[2]-y)<=reach]
            for w in who:
                for v in exp(w):
                    for r in hz.get(v[0].replace('n','c')+v.split(':')[1],[]):
                        if r[0]==c and math.hypot(r[1]-x,r[2]-y)<=25 and usable(r): played.append((r[1],r[2],r[3],r[4],r[7],v))
            if kind=='boat, zeppelin or tram':
                near=sorted((math.hypot(d[1]-x,d[2]-y),)+d for d in dock if d[0]==c); near=[d for d in near if d[0]<=60]
                if near: dz=near[0][4:7]
            roof=sorted({a[3] for w in who for a in ind.get(w,()) if a[0]==m and math.hypot(a[1]-key[1],a[2]-key[2])<1.0})
            kn=sorted(set(kn),key=lambda a:math.hypot(a[0]-x,a[1]-y))[:60 if area else 12]
            items.append(dict(who=who[:60],kind=kind,name=name,ref=ref,area=area,door=door is not False,roof=roof[:3],dock=dz,known=kn,played=sorted(set(played),key=lambda a:math.hypot(a[0]-x,a[1]-y))[:12])); n[kind,'known' if kn else 'played' if played else 'nothing']+=1
        out[key]=dict(c=c,x=x,y=y,near=round(math.hypot(b[0]*dec(key[1])/100,b[1]*dec(key[2])/100)/2,2),items=items)
    grid=collections.defaultdict(list); mk=0
    for key,L in pickle.load(open(HERE+'/askedmarks.pkl','rb')).items():
        if key in out: continue
        m=key[0]; c,x,y=world(*key); b=MAPS[m]; items=[]
        for w,nm in L:
            kn=[a[1:] for a in spots(w) if a[0]==c and math.hypot(a[1]-x,a[2]-y)<=15]; items.append(dict(who=[w],kind='mark',name=nm or w,ref=w,area=False,door=False,known=sorted(set(kn),key=lambda a:math.hypot(a[0]-x,a[1]-y))[:3],played=[]))
        out[key]=dict(c=c,x=x,y=y,near=round(math.hypot(b[0],b[1])/2000,2),items=items,mark=True); mk+=1
    print(mk,'marks besides')
    pickle.dump(out,open(HERE+'/known.pkl','wb'))
    print(len(out)); 
    for k in sorted({a[0] for a in n}): print('%-36s'%k,{b:n[k,b] for b in ('known','played','nothing')})
if __name__=='__main__': main()
