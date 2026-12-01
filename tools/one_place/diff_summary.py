"""Summarise the found run's diff under S-18 (one place in pieces): the places it made and the diff's entries."""
import json, collections, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
run = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, '../../.found')
nxt = json.load(open(os.path.join(run, 'found.next.json')))
diff = json.load(open(os.path.join(run, 'found.diff.json')))
old = json.load(open(os.path.join(HERE, '../../data/overlays/found.json')))
S, O = nxt['spaces'], old['spaces']
places = []
for sid, s in S.items():
    note = next((n for n in s.get('notes', []) if n.startswith('one place found')), None)
    if note:
        before = O.get(sid, {}).get('rooms', [])
        gone = sorted({o for k in s['rooms'] for o, v in O.items() if o != sid and k in v['rooms'] and o not in S})
        places.append((len(s['rooms']), sid, s.get('name'), s.get('kind'), s.get('rule'), len(before), gone, note))
places.sort(reverse=True)
by = collections.Counter(x['type'] for x in diff)
out = []
out.append('S-18 found run on adra.xml (worktree branch, rules with S-18), diff against main\'s data/overlays/found.json')
out.append('diff entries: %d %s' % (len(diff), dict(by)))
out.append('places S-18 made: %d; of them joining 2+ pieces: %d; only a pocket absorbed: %d' % (
    len(places), sum(1 for p in places if 'pieces' in p[7] and not p[7].startswith('one place found in 1 piece')),
    sum(1 for p in places if p[7].startswith('one place found in 1 piece'))))
out.append('rooms in the places: %d (were %d in their keepers)' % (sum(p[0] for p in places), sum(p[5] for p in places)))
too_large = [(sid, f['reason']) for sid, s in S.items() for f in [] ]
for sid, s in S.items():
    for fl in s.get('flags', []):
        if (fl if isinstance(fl, str) else fl.get('kind', '')).startswith('one place too large'):
            out.append('too large: %s %s' % (sid, fl))
for n in s.get('notes', []) if False else []:
    pass
out.append('')
out.append('Places that mix open rooms (open sky: courtyards, yards, battlements, roofs) into a cave- or keep-ruled space')
out.append('(the user wants outdoor parts treated as outdoor; skies are the rules\' own counts, open/roofed/underground):')
mixed = 0
for rooms, sid, name, kind, rule, before, gone, note in places:
    skies = S[sid].get('skies', {})
    if rule in ('cave', 'keep') and int(skies.get('open', 0)) > 0:
        mixed += 1
        out.append('  %-30s %-22.22s rule %-5s kind %-7s open %3d, roofed %3d, underground %3d, of %d rooms' % (
            sid, name, rule, kind, skies.get('open', 0), skies.get('roofed', 0), skies.get('underground', 0), rooms))
out.append('  %d places' % mixed)
out.append('')
for rooms, sid, name, kind, rule, before, gone, note in places:
    out.append('%4d (was %3d) %-34s %-22.22s %-10s %s' % (rooms, before, sid, name, kind, note[:220]))
    if gone:
        out.append('      takes in: %s' % ', '.join(gone))
print('\n'.join(out))
