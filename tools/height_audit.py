# usage: tools/height_audit.py CENSUS.json [MAP.xml] [--block=x0,x1,z0,z1] [--area="MMapper area name"]
# Plain compass ways whose rooms stand more than a storey apart, the texts' own climb words excepted.
# Default selection (no filter): the Misty block, MMapper x 430..470, y -75..-40, without the patch frames.
# --block=x0,x1,z0,z1 selects that MMapper box instead; --area=NAME selects the rooms of that MMapper area (the
# census "area" field), patch frames included.
import json, re, sys
args = [a for a in sys.argv[1:] if not a.startswith('--')]
block, area = (430, 470, -75, -40), None
for a in sys.argv[1:]:
    if a.startswith('--block='):
        block = tuple(float(v) for v in a[8:].split(','))
    elif a.startswith('--area='):
        area = a[7:]
census = json.load(open(args[0]))
d, spaces = census['rooms'], census.get('spaces', {})
texts = {}
if len(args) > 1:
    t = open(args[1], encoding='utf-8', errors='replace').read()
    for m in re.finditer(r'<room id="(\d+)"[^>]*>(.*?)</room>', t, re.S):
        dm = re.search(r'<description>(.*?)</description>', m.group(2), re.S)
        texts[m.group(1)] = (dm.group(1) if dm else '').lower()
CLIMB = re.compile(r'climb|cliff|ledge|precipice|sheer|far below|overhang|chasm|you cannot go|too steep')
seen, rows = set(), []
for i, r in d.items():
    x, y = r['mm'][:2]
    if area is not None:
        if r['area'] != area:
            continue
    elif not (block[0] <= x <= block[1] and block[2] <= y <= block[3]) or (spaces.get(r['frame'], {}).get('family') == 'patch' and '--block=' not in ' '.join(sys.argv)):
        continue
    for w in r['ways']:
        dirn, to, how = w[0], w[1], w[2]
        if dirn not in ('north', 'south', 'east', 'west') or to not in d or how != 'touch':
            continue
        pair = tuple(sorted([i, to]))
        if pair in seen:
            continue
        seen.add(pair)
        gap = abs(r['at'][1] - d[to]['at'][1])
        if gap <= 4.6:
            continue
        said = bool(CLIMB.search(texts.get(i, '')) or CLIMB.search(texts.get(to, '')))
        rows.append((gap, i, r['name'][:20], round(r['at'][1], 1), dirn, to, d[to]['name'][:20], round(d[to]['at'][1], 1), 'said' if said else 'UNSAID'))
rows.sort(reverse=True)
print('plain ways more than a storey apart: %d, of them not said by either text: %d' % (len(rows), sum(1 for r in rows if r[-1] == 'UNSAID')))
for r in rows:
    print('%5.1f  %6s %-20s %6.1f %-5s -> %6s %-20s %6.1f  %s' % r)
