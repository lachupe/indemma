#!/usr/bin/env python3
"""Pick eventful (and some quiet) windows of play from the logs and write a claude_batch RUN folder (pass 0)."""
import hashlib, json, os, random, re, sys
sys.path.insert(0, os.path.dirname(__file__))
import log_templates as lt
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
from bake.shared import paths as store_paths
RUN = os.path.join(os.environ.get('LOG_SURVEY', os.path.join(os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..')), 'storage', 'logs-survey')), 'pass0')
FOLDERS = [os.path.join(store_paths.keep(), 'info', 'logs'), os.path.join(store_paths.keep(), 'mume-logs', 'elvenrunes')]
W, N, QUIET = 300, 1800, 0.15
HOT = re.compile(r"dead!|R\.I\.P|flee|panic|tells you|tells the group|narrates|yells|YELLS|day has begun|night has begun|"
                 r"sun (rises|sets)|locked|shatters|blocks your|prevents you|drown|collaps|bleed|blind|poison|boulder|"
                 r"really hurt|PAIN|You fall|bash|disarm|gives you|stunned|light|assist|pitch black|You are dead|"
                 r"hit you|misses you|charm|reboot|experienced", re.I)
HPN = ['fine', 'hurt', 'wounded', 'bad', 'awful', 'dying']
def render(seq):
    out, lastp = [], False
    for x in seq:
        if x[0] in ('D',): continue
        if x[0] == 'P':
            if lastp: continue
            out.append('> hp=%s' % (HPN[x[1]] if x[1] is not None else '?')); lastp = True
        elif x[0] in ('L', 'T'):
            t = x[1] if len(x[1]) <= 220 else x[1][:219] + '~'
            out.append(('[room] ' if x[0] == 'T' else '') + t); lastp = False
    return out
def main():
    random.seed(7)
    files = lt.listing(FOLDERS); seen = set(); wins = []
    for i, p in enumerate(files):
        text = lt.read_text(p)
        if text is None: continue
        h = hashlib.sha1(text.encode('utf-8', 'replace')).hexdigest()
        if h in seen: continue
        seen.add(h)
        lines = render(lt.classify_lines(lt.events(text)))
        corpus = 0 if p.startswith(FOLDERS[0]) else 1
        for s in range(0, max(1, len(lines) - W // 2), W):
            w = lines[s:s + W]
            if len(w) < 120: continue
            score = sum(1 for l in w if HOT.search(l)) + 3 * sum(1 for l in w if re.search(r'hp=(bad|awful|dying)', l))
            wins.append((score, corpus, os.path.relpath(p, FOLDERS[corpus]), s, w))
        if i % 300 == 0: print(i, len(wins), file=sys.stderr, flush=True)
    random.shuffle(wins)
    per, hot, quiet = {}, [], []
    for wd in sorted(wins, key=lambda x: -x[0]):
        k = (wd[1], wd[2])
        if len(hot) < int(N * (1 - QUIET)) and per.get(k, 0) < 3 and wd[0] >= 12:
            per[k] = per.get(k, 0) + 1; hot.append(wd)
    hs = set(id(x) for x in hot)
    pool = [x for x in wins if id(x) not in hs and x[0] < 12]
    quiet = pool[:N - len(hot)]
    pick = hot + quiet
    random.shuffle(pick)
    os.makedirs(RUN + '/in', exist_ok=True)
    reqs = []; man = {}
    for n, (sc, c, f, s, w) in enumerate(pick):
        rid = 'w%05d' % n
        open('%s/in/%s.txt' % (RUN, rid), 'w').write('WINDOW %s corpus=%d file=%s offset=%d\n\n' % (rid, c, f, s) + '\n'.join(w) + '\n')
        reqs.append({'id': rid, 'file': 'in/%s.txt' % rid}); man[rid] = {'score': sc, 'corpus': c, 'file': f, 'offset': s}
    with open(RUN + '/requests.jsonl', 'w') as fh:
        for r in reqs: fh.write(json.dumps(r) + '\n')
    json.dump(man, open(RUN + '/manifest.json', 'w'))
    print(len(wins), 'windows total;', len(hot), 'hot,', len(quiet), 'quiet;', len({(m['corpus'], m['file']) for m in man.values()}), 'files')
main()
