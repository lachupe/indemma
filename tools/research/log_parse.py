import glob,json,sys,collections
def parse(run):
    man=json.load(open(run+'/manifest.json'));res={};miss=0;
    for rid,ids in man.items():
        try:t=open('%s/out/%s.txt'%(run,rid)).read()
        except FileNotFoundError:continue
        got={}
        for l in t.splitlines():
            p=l.strip().split('|')
            if p and p[0].isdigit():p[0]='t'+p[0]
            if len(p)<2 or not p[0].startswith('t') or not p[1].strip().isdigit():continue
            p=[x.strip() for x in p]
            if int(p[1])==0:got[p[0]]=dict(pri=0,cat='',who='',cond='',conf='s',note='');continue
            p+=['']*(7-len(p))
            ci=next((i for i in range(4,len(p)) if p[i] in('s','u')),None)
            if ci is None:got[p[0]]=dict(pri=int(p[1]),cat=p[2],who=p[3],cond=p[4],conf='u',note='|'.join(p[5:]))
            else:got[p[0]]=dict(pri=int(p[1]),cat=p[2],who=p[3],cond='|'.join(p[4:ci]),conf=p[ci],note='|'.join(p[ci+1:]))
        for i in ids:
            if i in got:res[i]=got[i]
            else:miss+=1
    return res,miss
if __name__=='__main__':
    r,m=parse(sys.argv[1]);print(len(r),m,collections.Counter(v['pri'] for v in r.values()),collections.Counter(v['conf'] for v in r.values()))
