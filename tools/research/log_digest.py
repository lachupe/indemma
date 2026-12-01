import os
import glob,re,json,collections,random
random.seed(3)
S=os.environ.get('LOG_SURVEY', os.path.join(os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..')), 'storage', 'logs-survey')) + '/'
def load(f):
    t=re.sub(r'^```\w*\n|\n```$','',open(f).read().strip())
    try:return json.loads(t)
    except Exception:
        try:return json.loads(t[:-1]+'"}')
        except Exception:return None
def norm(l):
    l=re.sub(r'\*[^*]{2,60}\*','*<N>*',l);l=re.sub(r"\b[A-Z][a-zà-ÿ]{2,}\b(?= (tells|narrates|yells|says|gives|sings))",'<N>',l)
    return re.sub(r'\d+','<#>',l)[:120]
crit=collections.defaultdict(lambda:[0,0,'',set()]);dec=collections.Counter();decw={};shifts=collections.defaultdict(list);narr=collections.defaultdict(list);sit=collections.Counter()
n=0
for f in sorted(glob.glob(S+'pass0/out/w*.txt')):
    d=load(f)
    if not d:continue
    n+=1;ss=d.get('situation') or ['other']
    for s in ss:sit[s]+=1
    shifts[ss[0]].append(d.get('shifts',''));narr[ss[0]].append(d.get('narrative',''))
    for c in d.get('critical',[]):
        k=(c.get('kind','?'),norm(c.get('line','')));e=crit[k]
        e[0]+=1;e[1]=max(e[1],c.get('priority',0));e[2]=e[2] or c.get('why','');e[3].add(c.get('missed'))
    for c in d.get('decoys',[]):
        k=norm(c.get('line',''));dec[k]+=1;decw[k]=c.get('why','')
out=['# Pass 0 digest: %d windows read\nSituation counts: %s\n'%(n,dict(sit.most_common()))]
bykind=collections.defaultdict(list)
for (k,l),e in crit.items():bykind[k].append((e[0],e[1],l,e[2],True in e[3]))
out.append('## Critical/important lines by kind (count of windows, max priority, line, why, ever-missed)')
for k,v in sorted(bykind.items(),key=lambda kv:-sum(x[0] for x in kv[1])):
    v.sort(key=lambda x:(-x[0],-x[1]))
    keep=v[:25]+[x for x in v[25:] if x[1]>=4][:25]+random.sample([x for x in v[25:] if x[1]<4],min(10,len([x for x in v[25:] if x[1]<4])))
    out.append('### %s (%d distinct lines, %d windows)'%(k,len(v),sum(x[0] for x in v)))
    for c,p,l,w,m in keep:out.append('%d|p%d|%s|%s%s'%(c,p,l,w[:90],'|MISSED' if m else ''))
out.append('## Decoys (lines that look important but are not)')
for l,c in dec.most_common(70):out.append('%d|%s|%s'%(c,l,decw[l][:90]))
out.append('## Per situation: sample narratives and importance shifts')
for s,v in sorted(shifts.items(),key=lambda kv:-len(kv[1])):
    out.append('### %s (%d)'%(s,len(v)))
    for t in random.sample(v,min(7,len(v))):out.append('- '+t[:400])
    for t in random.sample(narr[s],min(2,len(narr[s]))):out.append('  narr: '+t[:400])
open(S+'pass0/digest.md','w').write('\n'.join(out)+'\n');print(n,len('\n'.join(out))//3.6)
