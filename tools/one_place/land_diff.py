"""Where a bake's height.bin differs from another, by the S-18 places whose rooms changed space (scratch probe).

    python3 tools/one_place/land_diff.py OLD_height.bin NEW_height.bin OLD_found.json [NEW_found.json]

Each differing texel goes to the nearest room (in MMapper cells) whose space differs between the two found.json files,
grouped by the place that room is in now; prints, per place, the texels, the cell box and the largest change.
"""
import sys, os, json, zlib, struct, collections, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mapdata

W, H = 2644, 1244
WEST, NORTH = -360, 181


def heights(path):
    raw = open(path, 'rb').read()
    for wbits in (15, -15):
        try:
            data = zlib.decompress(raw, wbits)
            break
        except zlib.error:
            data = None
    n = len(data) // 2
    return struct.unpack('<%de' % n, data[:n * 2])


old_h, new_h = heights(sys.argv[1]), heights(sys.argv[2])
old_f = json.load(open(sys.argv[3]))['spaces']
new_f = json.load(open(sys.argv[4] if len(sys.argv) > 4 else os.path.join(mapdata.ROOT, 'data/overlays/found.json')))['spaces']
d = mapdata.load()
R = d['rooms']


def owners(spaces):
    own = {}
    for sid, s in spaces.items():
        for k in s['rooms']:
            i = mapdata.resolve(d, k)
            if i is None:
                continue
            if i not in own or len(spaces[own[i]]['rooms']) > len(s['rooms']):
                own[i] = sid
    return own


o_old, o_new = owners(old_f), owners(new_f)
changed = {}
for i in set(o_old) | set(o_new):
    if o_old.get(i) != o_new.get(i):
        changed[i] = o_new.get(i) or ('world (was %s)' % o_old.get(i))
grid = collections.defaultdict(list)
for i, place in changed.items():
    x, y, _ = R[i]['xyz']
    grid[(x // 8, y // 8)].append((x, y, place))
by_place = collections.defaultdict(lambda: {'texels': 0, 'box': [10 ** 9, 10 ** 9, -10 ** 9, -10 ** 9], 'max': 0.0, 'at': None})
far = {'texels': 0, 'max': 0.0, 'box': [10 ** 9, 10 ** 9, -10 ** 9, -10 ** 9]}
for t in range(min(len(old_h), len(new_h))):
    if old_h[t] == new_h[t]:
        continue
    cx, cy = WEST + (t % W) / 2.0, NORTH - (t // W) / 2.0
    best, place = 1e9, None
    gx, gy = int(cx // 8), int(cy // 8)
    for dx in (-2, -1, 0, 1, 2):
        for dy in (-2, -1, 0, 1, 2):
            for x, y, p in grid.get((gx + dx, gy + dy), []):
                dist = math.hypot(x - cx, y - cy)
                if dist < best:
                    best, place = dist, p
    dh = abs(new_h[t] - old_h[t])
    rec = by_place[place] if place is not None and best <= 16 else far
    rec['texels'] += 1
    b = rec['box']
    b[0], b[1], b[2], b[3] = min(b[0], int(cx)), min(b[1], int(cy)), max(b[2], int(cx)), max(b[3], int(cy))
    if dh > rec['max']:
        rec['max'] = dh
        rec['at'] = (int(cx), int(cy))
names = {sid: s.get('name', '') for sid, s in new_f.items()}
rows = sorted(by_place.items(), key=lambda kv: -kv[1]['texels'])
print('changed rooms (space differs):', len(changed))
print('texels differing: %d; near no changed room (over 16 cells): %d (max %.2f, box %s)' % (
    sum(r['texels'] for r in by_place.values()) + far['texels'], far['texels'], far['max'], far['box']))
for place, r in rows:
    b = r['box']
    print('%6d texels  max %6.2f at %-12s cells x %d..%d, y %d..%d  %s %s' % (r['texels'], r['max'], r['at'], b[0], b[2], b[1], b[3],
                                                                         place, names.get(place, '')))
