import os
import json,collections,random,sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import log_parse
S=os.environ.get('LOG_SURVEY', os.path.join(os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..')), 'storage', 'logs-survey')) + '/'
r1=json.load(open(S+'pass1-merged.json'));r2,miss2=log_parse.parse(S+'pass2')
T={}
for l in open(S+'templates.tsv'):
    p=l.rstrip('\n').split('\t')
    if p[0]!='id' and len(p)>=7:T[p[0]]=p
rows=[];conf=[]
for i,p in T.items():
    a=r1.get(i);b=r2.get(i)
    f=b or a
    if f is None:f=dict(pri=-1,cat='unclassified',who='',cond='',conf='u',note='no answer');src='none'
    else:src='sonnet' if b else 'haiku'
    pri=max(0,min(4,f['pri'])) if f['pri']>=0 else -1
    if a and b and (abs(a['pri']-b['pri'])>=2 or (a['cat']!=b['cat'] and max(a['pri'],b['pri'])>=3)):conf.append((i,a,b))
    rows.append((i,p[5],int(p[1]),p[2],f['cat'] or ('noise' if pri==0 else 'unspecified'),pri,f['who'],f['cond'],f['conf'],src,f['note'],p[6],(a or {}).get('pri',''),(b or {}).get('pri','')))
with open(S+'classified.tsv','w') as o:
    o.write('id\ttemplate\tcount\tfiles\tcategory\tpriority\tabout_whom\tcondition\tconfidence\tsource\tnote\texample\thaiku_pri\tsonnet_pri\n')
    for r in rows:o.write('\t'.join(str(x).replace('\t',' ') for x in r)+'\n')
json.dump([(i,a,b) for i,a,b in conf],open(S+'conflicts.json','w'))
base=set('comms/tell comms/gtell comms/narrate comms/yell comms/sing comms/say comms/emote sun gift block door death attacked flee bash disarm combat light trap/hazard drown/fall poison/bleed blind charm group mount help/assist system level/xp magic env social loot other noise unclassified'.split())
cat=collections.defaultdict(lambda:[0,0,[]]);
for r in rows:
    if r[5]<1:continue
    c=cat[r[4]];c[0]+=1;c[1]+=r[2];c[2].append(r)
o=['# Classified MUME log templates\n','Templates: %d. Priority counts: %s. Sonnet re-read: %d; Haiku only: %d; unanswered: %d. Haiku/Sonnet conflicts (priority differs by >=2, or category differs at >=3): %d.\n'%(len(rows),sorted(collections.Counter(r[5] for r in rows).items()),sum(1 for r in rows if r[9]=='sonnet'),sum(1 for r in rows if r[9]=='haiku'),sum(1 for r in rows if r[9]=='none'),len(conf))]
o.append('## Categories (priority >=1): templates, occurrences, top examples\n\n| category | templates | occurrences | pri>=3 | top examples |\n|---|---|---|---|---|')
for k,(n,occ,rs) in sorted(cat.items(),key=lambda kv:-kv[1][1]):
    rs.sort(key=lambda r:-r[2]);ex=' ; '.join(('%s (%d)'%(r[1][:70],r[2])).replace('|','/') for r in rs[:3])
    o.append('| %s%s | %d | %d | %d | %s |'%(k,'' if k in base else ' **NEW**',n,occ,sum(1 for r in rs if r[5]>=3),ex))
o.append('\n## NEW categories (not in the briefed list)\n')
for k,(n,occ,rs) in sorted(cat.items(),key=lambda kv:-kv[1][0]):
    if k in base or n<5:continue
    rs.sort(key=lambda r:(-r[5],-r[2]));o.append('- **%s** (%d templates, %d occ): '%(k,n,occ)+' ; '.join(r[1][:80] for r in rs[:3]))
o.append('\n## Top 100 rare-but-critical templates (priority >=3, seen <=5 times; ordered by priority, Sonnet-confirmed first)\n')
rare=[r for r in rows if r[5]>=3 and r[2]<=5 and r[9]=='sonnet' and r[8]=='s']
rare.sort(key=lambda r:(-r[5],r[2],r[0]))
# diversify: one per category round-robin
bycat=collections.defaultdict(list)
for r in rare:bycat[r[4]].append(r)
pick=[];
while len(pick)<100 and any(bycat.values()):
    for k in list(bycat):
        if bycat[k] and len(pick)<100:pick.append(bycat[k].pop(0))
for r in pick:o.append('- [%s p%d n=%d] %s -- %s'%(r[4],r[5],r[2],r[1][:110],(r[7]+' '+r[10])[:80]))
o.append('\n## Haiku vs Sonnet conflicts (sample of 60 of %d)\n'%len(conf))
random.seed(5)
for i,a,b in random.sample(conf,min(60,len(conf))):o.append('- %s | Haiku p%d %s vs Sonnet p%d %s'%(T[i][5][:90],a['pri'],a['cat'],b['pri'],b['cat']))
open(S+'classified-summary.md','w').write('\n'.join(o)+'\n')
print(len(rows),len(conf),miss2,sorted(collections.Counter(r[5] for r in rows).items()));print(o[0])
