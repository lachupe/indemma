import json,sys
# usage: noc_shift_mapedit36_flood.py CENSUS.json OUT_SET.json (CENSUS: tools/arrow_census.gd --out)
d=json.load(open(sys.argv[1]))['rooms']
stop={'8215','8300','8416'}
seed=['8258','8239','8238','8237']
seen=set(seed); q=list(seed)
while q:
    i=q.pop()
    for w in d[i]['ways']:
        t=w[1]
        if t in seen or t in stop or t not in d: continue
        r=d[t]
        if r['cell'][1]>-54 or r['frame'].startswith('patch'): continue
        if r['frame']!='' and not r['frame'].startswith(('cave','enclosed','house','fp','tower','hut')): continue
        x,y=r['cell'][:2]
        if not (446<=x<=470 and -75<=y<=-54): continue
        seen.add(t); q.append(t)
xs=[d[i]['cell'][0] for i in seen]; ys=[d[i]['cell'][1] for i in seen]
print(len(seen),'rooms; x',min(xs),max(xs),'y',min(ys),max(ys))
json.dump(sorted(seen),open(sys.argv[2],'w'))
# boundary ways: from set to outside that is not moving
out={}
for i in seen:
    for w in d[i]['ways']:
        t=w[1]
        if t not in seen and t in d: out.setdefault(t,[]).append((i,w[0]))
for t,v in sorted(out.items(), key=lambda kv:d[kv[0]]['cell']):
    print(' edge', t, d[t]['name'][:22], d[t]['cell'], d[t]['area'][:18], v[:3])
