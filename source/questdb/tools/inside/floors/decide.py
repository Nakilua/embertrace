"""decide.py: which floor each asked place is on, by the rules a, b, c, d -> list of rows
  a  somebody's true position with a height. Many spawns: one right at the spot decides, else the storey most of the nearest are on
  b  sure words or a sure fact (heights/evidence.json, the landings of boats and zeppelins)
  c  only one floor there can be reached, and no sure words against it
  d  unknown"""
import re,os,pickle,json,math,collections,look
HERE=look.HERE; SC=look.SC
SAME=2.5; NEW=(1453,1454)          # (Stormwind and Orgrimmar were rebuilt: an old position counts there only when it lies on today's floor to the yard)
fl=lambda v:float(v)
def cands(rows,m):
    """the floors at a spot: nearest first, one each; without ground nobody can come to"""
    B=[r for r in rows if r[2]]; o=[]
    for r in rows:
        if r[2] is None and r[3]!='water':
            if m==1455 and r[1]>600: continue                                   # the mountain over Ironforge: not on the map of the city
            if m==1458 and r[1]>50 and any(b[1]<0 for b in B if b[0]<=r[0]+3): continue                    # the open ground over Undercity
            if m==1453 and any(b[1]-r[1]>8 for b in B if b[0]<=r[0]+2): continue     # the bare ground under Stormwind
        if r[3]=='land' and any(q.get('bare') for q in o): continue          # (the bare ground is one sheet: a second height is the same slope a step on)
        q=next((q for q in o if q['uid']==r[2] and (q['what']=='water')==(r[3]=='water') and abs(q['z']-r[1])<=1.6),None)
        if q: q['off']=min(q['off'],r[0]); continue
        o.append(dict(off=fl(r[0]),z=fl(r[1]),uid=r[2],bare=r[3]=='land',cut=r[9],what='land' if r[3]=='thing' else r[3],spot=[fl(r[5]),fl(r[6]),fl(r[1])]))
    return o
def same(a,b): return a['uid']==b['uid'] and abs(a['z']-b['z'])<=SAME
def one(L):
    """is that all one floor?"""
    return all(same(a,b) for a in L for b in L)
DAL=65105198                        # new Dalaran: whoever stood in the old crater is under the town or gone
def old_town(a,s): return a[4]=='cmangos' and DAL in s.get('over',()) or a[4]=='cmangos' and in_dal(a[0],a[1])
CONT=[0]
def in_dal(x,y): return CONT[0]==0 and DBOX[0]<=x<=DBOX[2] and DBOX[1]<=y<=DBOX[3]
DBOX=(-62,60,536,540)               # (its box; only asked on continent 0, see main)
def pick(src,rule,why,sure,closed=False,**k):
    """a decision from a floor. When nobody can walk off that patch of floor, the spot is the nearest one beside it people can walk to"""
    d=dict(uid=src['uid'],z=fl(src['z']),what='land' if src['what']=='thing' else src['what'],spot=[round(fl(v),2) for v in src['spot']],rule=rule,why=why,sure=bool(sure),closed=closed,**k); c=src.get('cut')
    if c and c[1]: t=c[1]; d.update(spot=[round(fl(v),2) for v in t['spot']],uid=t['uid'],what='land' if t['what']=='thing' else t['what'],closed=True,why=why+'; behind a counter or on a ledge, so the nearest spot you can walk to')
    elif c and c[0]<400: d.update(closed=True,noway=True,why=why+'; my walk finds no way on to that patch of floor')
    return d
SRC={'cmangos':'cMaNGOS','client-object':"the game's own placed object",'client-trigger':"the game's own trigger",'client-poi':"the game's own quest mark",'taxi':"the game's own flight point",'door-trigger':'the dungeon door'}
def nm(w,names): return names.get(w) or w
def mine(s):
    """the floor right under a player, even where my own walk does not get to it"""
    if s['reached'] and not s['closed']: return s
    z,uid,what,piece,spot=s['own']; return dict(s,z=z,uid=uid,what=what,piece=piece,spot=spot,reached=True,closed=False,cut=None)
def person(e,i,C,S,names,m):
    """rule a for somebody or something that stands at one spot -> decision or None, and what forever-db's players say"""
    kn=[(math.hypot(a[0]-e['x'],a[1]-e['y']),a) for a in i['known']]; kn=[k for k in kn if k[0]<=60]; kn.sort(key=lambda k:(k[1][4] not in('cmangos','client-object','door-trigger'),k[0])); A=None; note=''; passed=False
    far=[k for k in kn if k[1][4]==kn[0][1][4]] if kn else []
    for d,a in kn[:4]:
        s=S.get((e['c'],)+tuple(a[:3]))
        if d<=15 and (not s or not s['reached'] or old_town(a,s)): passed=True
        if s and old_town(a,s): note=note or 'its old position lies where new Dalaran stands now'; continue
        if not s or not s['reached']: note=note or ('no floor people can reach where %s has %s'%(SRC[a[4]],nm(a[3],names))); continue
        if m in NEW and a[4]=='cmangos' and (s['err']>0.6 or d>15): note=note or 'the old position does not fit the rebuilt city'; continue
        sure=d<=25 or one(C) and C and same(C[0],s)
        if s['err']>2.5: sure=sure and bool(C) and one(C) and same(C[0],s) and s['err']<=5; note=note or 'the floor is %.1f yd away from that height'%s['err']
        if passed and d>12: sure=False
        for d2,a2 in far:                 # another spawn as near, on another floor
            s2=S.get((e['c'],)+tuple(a2[:3]))
            if s2 and a2 is not a and abs(d2-d)<=3 and d2<=25 and not(s2['uid']==s['uid'] and abs(s2['z']-s['z'])<=SAME) and (s2['uid'] or s['uid']): sure=False; note='it stands on two floors here'
        A=pick(s,'a','%s stands there, %.0f yd from the spot, height %.1f (%s)'%(nm(a[3],names),d,a[2],SRC[a[4]])+('; behind something, so the nearest spot you can walk to' if s['closed'] else '')+('; '+note if note else ''),sure,s['closed']); A['d']=d; A['err']=s['err']; A['at0']=a[:3]; break
    P=None; L=[(math.hypot(a[0]-e['x'],a[1]-e['y']),a,S.get((e['c'],)+tuple(a[:3]))) for a in i['played']]; L=[(l[0],l[1],mine(l[2])) for l in L if l[0]<=12 and l[2] and l[2]['err']<=3]           # (a player stood there, so one can get there)
    if L:
        gs=[[l for l in L if same(l[2],q[2]) or l[2]['uid']==q[2]['uid'] and abs(l[2]['z']-q[2]['z'])<=3] for q in L]; g=max(gs,key=lambda g:sum(l[1][4] for l in g)); b=max(g,key=lambda l:(l[1][3],l[1][4])); sure=sum(l[1][4] for l in g)>=.8*sum(l[1][4] for l in L) and any(l[1][3] or l[1][4]>1 for l in g)
        if any(l[1][3] for l in g) and b[2]['what']!='roofed' and not b[2]['uid']: sure=False           # (the game said indoors, the floor there is open land)
        # on that very floor at the asked spot itself, when it goes on till there
        c=next((c for c in C if c['off']<=2 and same(c,b[2])),None); s=dict(b[2]); 
        if c: s['spot']=c['spot']
        P=pick(s,'a','players stood at height %.1f to use %s, %.0f yd from the spot%s, %d visit(s) (forever-db)'%(b[1][2],nm(b[1][5],names),b[0],', the game said indoors' if b[1][3] else '',b[1][4]),sure); P['d']=b[0]; P['ind']=b[1][3]; P['n']=b[1][4]; P['tot']=sum(l[1][4] for l in g); P['h']=b[1][2]; P['err']=b[2]['err']
    return A,P,note
def linked(a,b):
    """two spawns on one storey: same building (or both on open land), and no steeper between them than one can walk"""
    return (a[2]['uid'] or 0)==(b[2]['uid'] or 0) and (not a[2]['uid'] or abs(a[2]['z']-b[2]['z'])<=2.5+.35*math.hypot(a[1][0]-b[1][0],a[1][1]-b[1][1]))
def storeys(N):
    """the spawns sorted by storey, not only by building: a cave or a keep has several"""
    left=list(N); G=[]
    while left:
        g=[left.pop(0)]; i=0
        while i<len(g):
            for k in [k for k in left if linked(g[i],k)]: g.append(k); left.remove(k)
            i+=1
        G.append(g)
    return G
def area(e,i,C,S,names,m):
    """rule a for something with many spawns. A spawn right at the asked spot says the floor; else the storey most of the nearest are on"""
    kn=[(math.hypot(a[0]-e['x'],a[1]-e['y']),a,S.get((e['c'],)+tuple(a[:3]))) for a in i['known']]; kn=[k for k in kn if k[0]<=130 and k[2] and k[2]['reached'] and k[2]['err']<=2.5 and not(m in NEW and k[2]['err']>0.6) and not old_town(k[1],k[2])]
    gone=[a for a in i['known'] if math.hypot(a[0]-e['x'],a[1]-e['y'])<=max(5.0,e['near']+2.5) and not any(k[1] is a for k in kn)]; lost=bool(gone); far_off=lambda z:min((abs(a[2]-z) for a in gone),default=0)>4          # (one stands at the spot itself, where no floor was found)
    if not kn: return None
    kn.sort(key=lambda k:k[0]); N=kn[:12]; G=storeys(N); G.sort(key=lambda g:(-len(g),g[0][0])); word=lambda g:'in this building' if g[0][2]['uid'] else 'in the open'
    H=[k for k in kn if k[0]<=max(5.0,e['near']+2.5)]
    if H:
        F=[]
        for k in H:
            f=next((f for f in F if same(f[0][2],k[2])),None)
            if f: f.append(k)
            else: F.append([k])
        mine=lambda f:sum(len(g) for g in G if any(k is q for k in f for q in g))
        F.sort(key=lambda f:(-len(f),-mine(f),f[0][0])); f=F[0]; n=mine(f); s=f[0][2]; c=next((c for c in sorted(C,key=lambda c:abs(c['z']-s['z'])) if c['off']<=2 and same(c,s)),None)
        many=i['kind'] in('guide do','camp to fight at') and len(N)>4
        if not many or n>=3 or n>=len(N)*.25:
            w='%s stands right there, %.0f yd from the spot, height %.1f (%s)'%(nm(f[0][1][3],names),f[0][0],f[0][1][2],SRC[f[0][1][4]])+('; another one there is on another floor' if len(F)>1 else '')
            return pick(c or s,'a',w,True,s['closed'] and not c,at=True,d=f[0][0])
        alone=True
    else: alone=False
    g=G[0]; share=len(g)/len(N); who=', '.join(dict.fromkeys(nm(k[1][3],names) for k in g[:6])); w='%d of the %d nearest of %s are on this floor, %s'%(len(g),len(N),who[:90],word(g)); u=g[0][2]['uid']; L=[]
    for c in C:
        if c['off']>2 or (c['uid'] or 0)!=(u or 0): continue
        if not u:
            L.append((0 if c.get('bare') or c['what']=='water' else 1,c)); continue           # (the ground before the top of a thing that stands on it)
        q=min((abs(c['z']-k[2]['z'])+.25*k[0],abs(c['z']-k[2]['z']),k[0]) for k in g)
        if q[1]<=2.5+.35*q[2]: L.append((q[0],c))
    L.sort(key=lambda t:t[0]); apart=u and len(L)>1 and L[1][0]-L[0][0]<1.5 and not same(L[0][1],L[1][1])
    if L: return pick(L[0][1],'a',w+' (%s)'%SRC[g[0][1][4]]+('; two storeys fit' if apart else '')+('; but one stands right at the spot on another floor' if alone else ''),share>=.7 and not apart and not alone and not(lost and (far_off(L[0][1]['z']) or not(C and one(C)))),d=50)
    if alone and g[0][0]>20:           # (the others are a way off: whoever stands at the spot itself is who the guide means)
        s=F[0][0][2]; return pick(c or s,'a',w+', %.0f yd off and more; %s stands right at the spot, height %.1f (%s)'%(g[0][0],nm(F[0][0][1][3],names),F[0][0][1][2],SRC[F[0][0][1][4]]),False,s['closed'] and not c,at=True,d=F[0][0][0])
    s=g[0][2]; return pick(s,'a',w+'; the spot itself is not on that floor, so the nearest one, %.0f yd off (%s)'%(g[0][0],SRC[g[0][1][4]]),share>=.7 and g[0][0]<=60 and not alone and not lost,s['closed'],d=50,moved=round(g[0][0],1))
def evidence(rows,C):
    """rule b: what is left of the floors after the sure entries, and in whose words"""
    L=list(C); said=[]
    for r in rows:
        if not r['sure']: continue
        zs=sorted(c['z'] for c in L)
        if not L: break
        if r['says']=='z': K=[c for c in L if abs(c['z']-r['z'])<=r.get('tol',3)]
        elif r['says']=='covered': K=[c for c in L if c['what']=='roofed'] or [c for c in L if c['uid']]
        elif r['says'] in('lower','cellar'): K=[c for c in L if c['z']<zs[-1]-SAME]; K=K if r['says']=='lower' else [c for c in K if c['z']<=zs[0]+SAME]
        elif r['says']=='upper': K=[c for c in L if c['z']>zs[0]+SAME]
        elif r['says']=='top': K=[c for c in L if c['z']>=zs[-1]-SAME]
        elif r['says']=='open': K=[c for c in L if c['what']!='roofed']
        else: continue
        if K: L=K; said.append(r['fact'][:140]+' ('+r['source'][:60]+')')
        else: said.append('against: '+r['fact'][:100]); return L,said,True
    return L,said,False
def single(C,i,water=False):
    """rule c: the only floor there"""
    near=[c for c in C if c['off']<=2]
    if water:
        W=[c for c in near if c['what']=='water'] or [c for c in C if c['what']=='water']
        if W and one(W): return pick(W[0],'c','a school lies on the water, and there is one water here',True)
    if C and C[0]['off']>7.5: return pick(C[0],'c','nobody can stand at the spot itself: the nearest floor people can reach is %.0f yd off'%C[0]['off'],False,True) if one(C) else None
    if C and one(C): return pick(C[0],'c','the only floor people can reach there',True)
    if near and max(c['z'] for c in C)-min(c['z'] for c in C)<=SAME and not any(c['what']=='water' for c in C):
        b=min(near,key=lambda c:c['off']); return pick(b,'c','one height only: a building and the land beside it, no more than a step apart',not any(c['what']=='roofed' for c in C))
    if near and one(near):
        o=min((c['off'] for c in C if not same(c,near[0])),default=0); return pick(near[0],'c','the only floor people can reach at the very spot, but there is another %.0f yd beside it'%o,False)
    return None
def drowned(e,i,C):
    """a thing whose height is known, with nothing to stand on there and water over it: one swims to where it lies and dives"""
    n=[(math.hypot(a[0]-e['x'],a[1]-e['y']),a) for a in i['known']]; n=[k for k in n if k[0]<=5]
    if not n: return None
    z=min(n,key=lambda k:k[0])[1][2]; w=[c for c in C if c['what']=='water' and c['off']<=2.5 and c['z']>z+1]
    if not w or any(abs(c['z']-z)<=3 or z<c['z']<w[0]['z']-1 for c in C if c['what']!='water'): return None
    w.sort(key=lambda c:(bool(c['uid']),c['off'])); return pick(w[0],'a','it lies under the water here, %.0f yd down (height %.1f); this is the water above it'%(w[0]['z']-z,z),True)
DRY={'boat, zeppelin or tram','innkeeper','flight master','seller','class trainer','profession trainer','banker','auctioneer','stable master','mailbox','riding trainer or mount seller','recipe seller or owner'}
def hunt():
    """what the Level 60 page itself says about the floor of a stop"""
    s=open(look.A+'NakisEmber_Sixty/Data.lua',encoding='utf-8').read(); s=s[s.index('NR.sixtyHunt = [['):]; o={}
    for l in s[:s.index(']]')].split('\n')[1:]:
        v=l.split('|')
        if len(v)>6:
            t=v[6]+' '; k='top' if re.search(r'on the top floor|at the top of',t) else 'lower' if 'down the' in t else None
            if k: o[v[5]]=dict(says=k,fact='"'+t.strip()[:110]+'"',source='the Level 60 page',sure=True)
    return o
HUNT=hunt()
def item(e,i,C,S,EV,names,m):
    kind=i['kind']
    if kind in DRY: C=[c for c in C if c['what']!='water'] or C          # (nobody of these stands in the water)
    if i.get('roof'): EV=(EV or [])+[dict(says='covered',fact='the talk was recorded indoors ('+', '.join(i['roof'])+')',source='our own recorded play',sure=True)]
    if kind=='level 60 hunt' and HUNT.get(i['name']): EV=(EV or [])+[HUNT[i['name']]]
    if i.get('dock'): z,t,w=i['dock']; EV=(EV or [])+[dict(says='z',z=z,tol=t,fact=w,source='cMaNGOS' if 'tram' in w else 'Shortest Path Forever',sure=True)]
    A=P=None; note=''; x=None
    if i['area']: A=area(e,i,C,S,names,m)
    else: A,P,note=person(e,i,C,S,names,m)
    if A and P: x=same(A,P) or abs(A['z']-P['z'])<=5.5 and not('roofed' in(A['what'],P['what']) and A['uid']!=P['uid'] and abs(A['z']-P['z'])>2.5)
    d=None
    if A and A['sure'] and P and P['sure'] and not x and A['d']>10 and P['d']+4<A['d']: return P,(A,P,x)            # (another one of its kind: the one at the spot counts)
    if A and A['sure'] and P and P['sure'] and not x: return dict(rule='d',clash=True,why='two sources disagree: %s; %s'%(A['why'],P['why']),sure=False,uid=None,spot=None,left=C),(A,P,x)
    if A and A['sure'] and not i['area'] and not P and A['at0']:          # players used him right there, but on another floor
        g=[a for a in i['played'] if math.hypot(a[0]-A['at0'][0],a[1]-A['at0'][1])<=8]
        if sum(a[4] for a in g)>1 and all(abs(a[2]-A['at0'][2])>5.5 for a in g) and any(S[(e['c'],)+tuple(a[:3])] and S[(e['c'],)+tuple(a[:3])]['err']<=1.5 for a in g if (e['c'],)+tuple(a[:3]) in S):
            return dict(rule='d',clash=True,why='two sources disagree: %s; players used him at height %.1f (forever-db)'%(A['why'],g[0][2]),sure=False,uid=None,spot=None,left=C),(A,P,x)
    if A and P and x and A.get('closed') and P['d']<=8: P=dict(P,sure=True,closed=True,why=A['why'].split('; behind')[0].split('; my walk')[0]+'; nobody can stand there, but '+P['why']); return P,(A,P,x)
    if A and A['sure']: return A,(A,P,x)
    if P and not P['sure']:            # one visit only, but it is also the only floor there
        q=single(C,i)
        if q and q['sure'] and abs(q['z']-P['z'])<=3 and not(P['ind'] and q['what']!='roofed'): P=dict(P,sure=True,why=P['why']+'; and it is the only floor people can reach there')
    if P and P['sure']: return P,(A,P,x)
    L=C
    if EV:
        L,said,bad=evidence(EV,C)
        if said and not bad and L and one(L): return pick(L[0],'b','; '.join(said[:2]),True),(A,P,x)
        if i.get('dock') and not bad and L and max(c['z'] for c in L)-min(c['z'] for c in L)<=SAME: return pick(min(L,key=lambda c:c['off']),'b','; '.join(said[:2]),True),(A,P,x)
        if bad:
            L=C; X=C+[c for c in i.get('shut',[]) if not any(same(c,q) for q in C)]; T,said2,bad2=evidence(EV,X); found=[c for c in T if c.get('shut')] if not bad2 else []
            if i.get('dock'): return dict(rule='d',why='%s, but no floor people can reach was found there'%i['dock'][2],sure=False,uid=None,spot=None,left=C),(A,P,x)
    if EV and bad and not A and not P:          # sure words against the only floor my walk finds
        c=drowned(e,i,X)
        if c: return c,(A,P,x)
        if found and one(T): return pick(T[0],'b','; '.join(said2[:2])+'; my walk does not get on to that floor, so do not call it certain',False,doubt=True),(A,P,x)
        q=single(X,i); w=said[-1].lower()
        if q and q['sure'] and ('players stood' in w or 'height' in w) and any(r['says']=='z' and abs(r['z']-q['z'])<=5.5 for r in EV if r['sure']): return q,(A,P,x)
        if q and one(X) and re.search(r"\b(tent|dock|pier|hut|camp|wagon)\b",w): q['sure']=False; q['doubt']=True; q['why']+='; the words name a tent or a dock, which is not in my map of floors ('+said[-1][9:]+')'; return q,(A,P,x)
        return dict(rule='d',clash=True,why='what is known does not fit the floor people can reach here ('+said[-1]+')',sure=False,uid=None,spot=None,left=X),(A,P,x)
    if A: return A,(A,P,x)
    if P: return P,(A,P,x)
    c=single(L,i,kind.startswith('fishing: school')) 
    if c:                          # a height is known, but no floor there: is it under the water, or is a floor missing?
        n=[(math.hypot(a[0]-e['x'],a[1]-e['y']),a) for a in list(i['known'])+list(i['played'])]; n=[k for k in n if k[0]<=25]
        if n and not any(abs(k[1][2]-c['z'])<=3 for k in n):
            k=min(n,key=lambda k:k[0])[1]
            if c['what']=='water' and k[2]<c['z'] and not c['uid']: c['why']='it lies under the water here, %.0f yd down (height %.1f); this is the water above it'%(c['z']-k[2],k[2])
            else: c['sure']=False; c['why']+=', but %s is known at height %.1f, where no floor was found'%(nm(k[3] if len(k)<6 else k[5],names),k[2])
    if c and e['c']==0 and c['sure'] and any(old_town(a,S.get((0,)+tuple(a[:3])) or {}) for a in i['known']): c['sure']=False; c['doubt']=True; c['why']+='; new Dalaran stands here now, and only old positions are known'
    if c: return c,(A,P,x)
    if not L and i.get('shut'):
        X=i['shut']; return dict(rule='d',why=(note+'; ' if note else '')+'there is a floor, but my walk does not get to it',sure=False,uid=None,spot=None,left=X),(A,P,x)
    return dict(rule='d',why=(note+'; ' if note else '')+('no floor people can reach near the spot' if not L else 'no height known, and %d floors it could be'%len(L)),sure=False,uid=None,spot=None,left=L),(A,P,x)
def main(marks=False,say=True):
    K=pickle.load(open(HERE+'/known.pkl','rb')); A,S=look.load(); db=pickle.load(open(SC+'/r/db.pkl','rb')); names={'npc:%d'%k:v for k,v in db['cname'].items()}; names.update({'object:%d'%k:v for k,v in db['gname'].items()}); EV=collections.defaultdict(list)
    for f,p in (('npcs','npc:'),('objects','object:'),('items','item:')):
        for k,v in json.load(open(look.R+'/questdb/data/%s.json'%f)).items():
            if v.get('name'): names[p+k]=v['name']
    for r in look.extra('evidence.json',[]): EV[json.dumps(r['id'])].append(r)
    BY=collections.defaultdict(list)            # the same words count for the same person at a spot beside it
    for s in pickle.load(open(SC+'/stops.pkl','rb')):
        for r in EV.get(json.dumps(s['id']),()):
            if r['sure'] and s['k']!='do':
                for w in s['who']: BY[w].append((s['c'],s['x'],s['y'],r))
    names.update(poi='what the quest wants',trigger='what the quest wants'); out=[]; cross=[]
    for key,e in K.items():
        if bool(e.get('mark'))!=marks or key not in A: continue
        CONT[0]=e['c']; m=key[0]; C=cands(A[key][0],m); X=[dict(off=fl(r[0]),z=fl(r[1]),uid=r[2],bare=r[3]=='land',what=r[3],cut=None,shut=True,spot=[fl(r[5]),fl(r[6]),fl(r[1])]) for r in A[key][1]]; D=[]
        for i in e['items']:
            ev=EV.get(i['ref'][5:]) if (i['ref'] or '').startswith('stop:') else None
            i['shut']=X; more=[r for w in i.get('who',()) if not i['area'] for c,x,y,r in BY.get(w,()) if c==e['c'] and math.hypot(x-e['x'],y-e['y'])<=10]
            more=[r for j,r in enumerate(more) if r not in(ev or []) and r not in more[:j]]
            if more: ev=(ev or [])+more
            d,x=item(e,i,C,S,ev,names,m); D.append((d,i)); 
            if x[0] and x[1]: cross.append((key,i['kind'],i['name'],x))
        rank=lambda t:(not t[1]['kind'].startswith('guide'),not t[0]['sure'],'abcd'.index(t[0]['rule']),t[0].get('d',0),t[1]['area'])
        # somebody the guide sends you to decides; where the guide does not know, whoever else stands there may
        D.sort(key=rank); b,bi=D[0]; doubt=any(t[0].get('doubt') or t[0].get('clash') for t in D if t[1]['kind'].startswith('guide')); o=next((t for t in D if t[0]['sure'] and (t[0]['rule']=='a' or not doubt)),None)          # (a guess from the shape of the world does not outvote sure words)
        if not b['sure'] and o: b=dict(o[0],sure=not bi['kind'].startswith('guide') or o[0]['rule'] in 'bc' or o[1]['name'] in bi['name'] or bool(o[1]['ref']) and o[1]['ref'] in {a[3] for a in bi['known']}|{a[5] for a in bi['played']},why=o[0]['why']+('' if o[1]['name'] in bi['name'] else ' (known from %s at the same spot)'%o[1]['name']))
        # does somebody else who is looked for at this very spot stand on another floor (or do his sources disagree)?
        each=[]; target=set(bi.get('who',())) if bi['kind'].startswith('guide') else set()
        if b['sure']:
            for d,i in D:
                if i is bi or target and target&set(i.get('who',())) and i['area']: continue
                if d.get('clash'): each.append((d,i)); continue
                if d['sure'] and not((not d['uid'] or not b['uid']) and abs(d['z']-b['z'])<=1.5) and not(d['uid']==b['uid'] and (abs(d['z']-b['z'])<=3 or not d['uid'])): each.append((d,i))
        row=dict(c=e['c'],m=m,px=key[1],py=key[2],ask=[round(e['x'],2),round(e['y'],2)],kinds=sorted({i['kind'] for i in e['items']}),name=bi['name'],names=list(dict.fromkeys(i['name'] for i in e['items'] if i['name']))[:8])
        if each:
            seen=set(); row['each']=[]
            for d,i in D:
                if (i['name'],i['kind']) in seen: continue
                seen.add((i['name'],i['kind'])); ok=d['sure'] and d['spot']; w=dict(name=i['name'],kind=i['kind'],status=('inside' if d['uid'] else 'outside') if ok else 'unknown',uid=d['uid'] if ok else None,spot=d['spot'] if ok else None,why=d['why'])
                if ok and d.get('closed'): w['closed']=True
                row['each'].append(w)
            b=dict(rule='d',why='who is looked for at this spot stands on different floors: see each',sure=False,uid=None,spot=None,left=C+[c for c in X if any(t[0].get('clash') for t in D) and not any(same(c,q) for q in C)])
        n2=[c for c in C if c['off']<=2]
        F=(n2 or C) if b['spot'] else (b.get('left') or C); row.update(status='unknown' if not b['spot'] else 'inside' if b['uid'] else 'outside',uid=b['uid'],spot=b['spot'],sure=b['sure'],why=b['why'],rule=b['rule'],floors=[dict(z=round(c['z'],1),uid=c['uid'],what=c['what'],off=c['off'],**({'shut':True} if c.get('shut') else {})) for c in F])
        zs=sorted(c['z'] for c in n2); row['storeys']=1+sum(1 for a,q in zip(zs,zs[1:]) if q-a>SAME) if zs else 0
        if b.get('what') : row['on']=b['what']
        if b.get('closed'): row['closed']=True
        if b.get('noway'): row['noway']=True
        if b['spot'] and b.get('what')=='water':
            dn=[(math.hypot(a[0]-e['x'],a[1]-e['y']),b['spot'][2]-a[2]) for i in e['items'] for a in i['known']]; dn=[q for q in dn if q[0]<=25]
            if dn and min(dn)[1]>2.5:
                row['depth']=round(min(dn)[1],1)
                if 'under the water' not in row['why']: row['why']+='; it lies under the water, %.0f yd down, and this is the water above it'%row['depth']
        if b['spot'] and math.hypot(b['spot'][0]-e['x'],b['spot'][1]-e['y'])>8: row['moved']=round(math.hypot(b['spot'][0]-e['x'],b['spot'][1]-e['y']),1)
        out.append(row)
    return out,cross
if __name__=='__main__':
    out,cross=main(); pickle.dump((out,cross),open(HERE+'/out.pkl','wb')); print(len(out)); c=collections.Counter((r['status'],r['rule'],r['sure']) for r in out); [print(k,n) for k,n in sorted(c.items(),key=str)]
    print('more than one storey',sum(r['storeys']>1 for r in out)); print(collections.Counter((r['status'],r['sure']) for r in out if r['storeys']>1)); print('each',sum('each' in r and not r.get('also') for r in out),'also',sum('also' in r for r in out))
    n=collections.Counter()
    for key,kind,name,(A,P,x) in cross: n[key[0] in(1455,1456),bool(P['sure']),P['ind'],P['n']>1,x]+=1
    for k,v in sorted(n.items(),key=str): print('cross city %s sure %s indoors %s visits>1 %s : same %s'%k,v)
