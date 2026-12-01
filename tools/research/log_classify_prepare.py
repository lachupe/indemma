#!/usr/bin/env python3
"""Prepare a claude_batch RUN folder that classifies MUME log templates (TODO 9.7b).
  prepare --run=DIR --model=M [--effort=low] [--per=200] [--ids=FILE]
Pass 1: all templates. Pass 2: --ids lists template ids to read again (one a line)."""
import argparse, json, os, sys
S = os.environ.get('LOG_SURVEY', os.path.join(os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..')), 'storage', 'logs-survey'))
SYSTEM = open(os.path.join(os.path.dirname(__file__), 'log_classify_system.txt')).read()
for _n, _t in (('brief.txt', '\n\nSITUATION BRIEF (distilled from 1,795 readings of real play windows; follow it):\n'),
               ('situation-guide.md', '\n\nFULL SITUATION GUIDE (reference):\n')):
    if os.path.exists(S + '/' + _n):
        SYSTEM += _t + open(S + '/' + _n).read()
SYSTEM += ('\n\nPriority rule: give the highest priority the line deserves in any plausible player state (race, fight, HP); put the state that '
           'triggers it in the condition (e.g. "troll outdoors", "in fight", "hp bad"). Judge each template against the situations its example '
           'contexts show.\n')

def clip(s, n=110):
    s = s.strip()
    return s if len(s) <= n else s[:n - 1] + '~'

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--run', required=True); ap.add_argument('--model', required=True)
    ap.add_argument('--effort'); ap.add_argument('--per', type=int, default=200)
    ap.add_argument('--ids'); ap.add_argument('--out-tokens', type=int, default=5000)
    a = ap.parse_args()
    want = None
    if a.ids:
        want = set(l.strip() for l in open(a.ids) if l.strip())
    hp = {}
    with open(S + '/hp_drops.tsv') as f:
        next(f)
        for l in f:
            p = l.rstrip('\n').split('\t')
            hp[p[0]] = (p[2], p[4])
    tmpl = {}
    with open(S + '/templates.tsv') as f:
        next(f)
        for l in f:
            p = l.rstrip('\n').split('\t')
            if len(p) < 7: continue
            if want is not None and p[0] not in want: continue
            tmpl[p[0]] = p
    os.makedirs(a.run + '/in', exist_ok=True)
    open(a.run + '/system.txt', 'w').write(SYSTEM)
    items = []
    with open(S + '/contexts.jsonl') as f:
        for l in f:
            d = json.loads(l)
            if d['id'] not in tmpl: continue
            p = tmpl[d['id']]
            cnt = int(p[1]); nctx = 1 if cnt < 3 else 2
            parts = ['#%s n=%d f=%s' % (p[0], cnt, p[2]) + (' hp=%s/%s' % (hp[p[0]][1], hp[p[0]][0]) if p[0] in hp else '') + (' hint=%s' % p[4] if p[4] else ''),
                     'T: ' + clip(p[5], 160)]
            for ex in d['examples'][:nctx]:
                b = ' / '.join(clip(x, 70) for x in ex['before'][-3:])
                af = ' / '.join(clip(x, 70) for x in ex['after'][:1])
                parts.append('X: %s  <<%s>>  %s' % (b, clip(ex['line'], 140), af) if True else '')
            items.append((p[5], d['id'], '\n'.join(parts)))
    items.sort()
    reqs = []
    for i in range(0, len(items), a.per):
        rid = 'r%05d' % (i // a.per)
        chunk = items[i:i + a.per]
        open('%s/in/%s.txt' % (a.run, rid), 'w').write('\n\n'.join(c[2] for c in chunk) + '\n')
        reqs.append({'id': rid, 'file': 'in/%s.txt' % rid, 'ids': [c[1] for c in chunk]})
    with open(a.run + '/requests.jsonl', 'w') as f:
        for r in reqs:
            f.write(json.dumps({'id': r['id'], 'file': r['file']}) + '\n')
    json.dump({r['id']: r['ids'] for r in reqs}, open(a.run + '/manifest.json', 'w'))
    job = {'model': a.model, 'max_tokens': 16000, 'system_file': 'system.txt', 'out_tokens': a.out_tokens,
           'note': 'log template classification'}
    if a.effort: job['effort'] = a.effort
    json.dump(job, open(a.run + '/job.json', 'w'), indent=1)
    print(len(items), 'templates,', len(reqs), 'requests')
main()
