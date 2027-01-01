"""platforms.py: every lift platform of the game: where it stands, how it moves (the game's own table), how big it is"""
import csv,pickle,collections,sys,os
import here; SC=here.SC; D=SC+'/db2/'
def rows(t): return list(csv.DictReader(open(D+t+'.csv',encoding='utf-8')))
A=collections.defaultdict(list)
for r in rows('TransportAnimation'): A[int(r['TransportID'])].append((int(r['TimeIndex']),float(r['Pos_0']),float(r['Pos_1']),float(r['Pos_2'])))
B={int(r['ID']):tuple(float(r['GeoBox_%d'%k]) for k in range(6)) for r in rows('GameObjectDisplayInfo')}; F={int(r['ID']):int(r['FileDataID']) for r in rows('GameObjectDisplayInfo')}
if __name__=='__main__':
    db=pickle.load(open(SC+'/r/db.pkl','rb')); print('moving things in the table',len(A))
    for t,l in sorted(A.items()):
        l.sort(); z=[p[3] for p in l]; x=[p[1] for p in l]; y=[p[2] for p in l]
        print(t,db['gname'].get(t,'?'),'type',db['gtype'].get(t),'keys',len(l),'secs %.1f'%(l[-1][0]/1000),'z %.1f..%.1f'%(min(z),max(z)),'x %.1f..%.1f y %.1f..%.1f'%(min(x),max(x),min(y),max(y)),'at',[(p[0],*[round(v,1) for v in p[1:4]]) for p in db['gob'].get(t,[])][:3])
