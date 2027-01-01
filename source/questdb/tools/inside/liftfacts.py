"""liftfacts.py -> r/lifts.pkl: every lift platform: entry, name, map, x, y, turned, low z, high z, seconds for the whole round, its path [(s, dz)], its model and how big"""
import sys,os,gzip,re,csv,pickle,collections,math; import here
import platforms as P
SC=P.SC; SRC=here.dump(); T=re.compile(r"\(((?:'(?:\\.|[^'\\])*'|[^()'])*)\)")
def rows(line):
    for m in T.finditer(line): yield next(csv.reader([m[1]],quotechar="'",escapechar='\\'))
disp={}; sp=[]
with gzip.open(SRC,'rt',encoding='utf-8',errors='replace') as f:
    for l in f:
        if l.startswith('INSERT INTO `gameobject_template`'):
            for r in rows(l):
                if int(r[1])==11: disp[int(r[0])]=(int(r[2]),r[3],float(r[6]) if re.match(r'^[\d.]+$',r[6]) else None)
        elif l.startswith('INSERT INTO `gameobject`'):
            for r in rows(l): sp.append((int(r[1]),int(r[2]),float(r[4]),float(r[5]),float(r[6]),float(r[7])))
out=[]
for e,m,x,y,z,o in sp:
    if e in disp and e in P.A and m in (0,1):
        a=sorted(P.A[e]); d=disp[e]; out.append(dict(e=e,name=d[1],c=m,x=x,y=y,turn=o,low=z+min(p[3] for p in a),high=z+max(p[3] for p in a),secs=a[-1][0]/1000,path=[(p[0]/1000,round(z+p[3],2)) for p in a],disp=d[0],box=P.B.get(d[0]),file=P.F.get(d[0]),size=d[2]))
pickle.dump(out,open(SC+'/r/lifts.pkl','wb'))
for l in sorted(out,key=lambda l:(l['c'],l['name'],l['x'])): print({k:(round(v,1) if isinstance(v,float) else tuple(round(q,1) for q in v) if k=='box' and v else v) for k,v in l.items() if k!='path'},l['path'][:60])
