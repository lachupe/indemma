import json, sys
rows=[json.loads(l) for l in open(sys.argv[1])]
def cell(r): return (round(r['px']/16+.5,2), round(r['py']/16+.5,2))
def top(r): return max(l[2] for l in r['lower'])
over=[r for r in rows if r['lower']]
alive=[r for r in rows if not r['gone']]
ch=[r for r in rows if abs(r['new']-r['old'])>0.0015]
print('posts',len(rows),'gone',sum(r['gone'] for r in rows),'over a lower room',len(over))
print('changed',len(ch),'raised',sum(r['new']>r['old'] for r in ch),'lowered',sum(r['new']<r['old'] for r in ch),'top moved',sum(abs(r['new']+r['new_h']-r['old_top'])>0.005 for r in ch),'gone among changed',sum(r['gone'] for r in ch))
def inside(r,f): return any(f < l[2]-0.01 and f+ (r['old_top']-f) > l[1]+0.01 for l in r['lower'])
print('foot in a lower room before',sum(inside(r,r['old']) for r in over),'after',sum(inside(r,r['new']) for r in over if not r['gone']))
gap=[r for r in ch if r['own'] is not None and r['new']>max(r['old'],r['own'])+0.01]
print('gaps over own ground (dense 39x39 of the uncovered part)',len(gap))
for r in gap: print('  GAP',r['key'],cell(r),r['old'],r['new'],r['own'])
def hangs(r,f): return f<r['floor']-0.01 and any(f<l[2]-0.01 for l in r['lower']) and (r['surf'] is None or r['surf']>f+0.01)
if rows and 'surf' in rows[0]:
    print('below own floor with no own ground there: before',sum(hangs(r,r['old']) for r in over),'after',sum(hangs(r,r['new']) for r in over if not r['gone']))
    for r in over:
        if not r['gone'] and hangs(r,r['new']): print('  HANG',r['key'],cell(r),r['old'],r['new'],r['floor'],r['surf'])
print('new over own floor',sum(r['new']>max(r['floor'],r['old'])+0.01 for r in ch))
for r in sorted(ch,key=lambda r:r['key']): print('  CH',r['key'],cell(r),r['level'],'old %.3f new %.3f floor %.3f top %s own %s free %.2f'%(r['old'],r['new'],r['floor'],[round(l[2],2) for l in r['lower']],None if r['own'] is None else round(r['own'],3),r['free']))
sh=[r for r in alive if r['shown']]
def cat(r):
    t=top(r)
    if r['new']>=r['floor']-0.01: return 'floor'
    if r['new']<min(t,r['floor'])-0.01: return 'capped'
    return 'other'
from collections import Counter
print('STANDING IN',len(sh),Counter((cat(r), abs(r['new']-r['old'])>0.0015) for r in sh))
for r in sorted(sh,key=lambda r:(cat(r),-max(s['deep'] for s in r['shown']))):
    for s in r['shown']:
        print('  IN',cat(r),r['key'],cell(r),'foot %.3f->%.3f floor %.3f'%(r['old'],r['new'],r['floor']),'room',s['room'],'top %.2f deep %.2f wide %.2fx%.2f of %.2f hidden %.2f walls %d'%(s['top'],s['deep'],*s['wide'],s['post'],s['hidden'],s['walls']))
print('110034'); 
for r in rows:
    if '110034' in r['key']: print(r)
