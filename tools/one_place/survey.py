"""Survey: which found.json spaces would one-place merging join (S-18 draft), from adra.xml and found.json only."""
import mapdata, collections, json, sys, os
from bake.shared import exit_rule  # mapdata put the project on the path

CUT = 10            # S-2's long exit
POCKET_MAX = 40     # a free part of a frame no larger than this, reached only through the group, joins it
CAP = 320           # a merged place larger than this is not merged (flagged)
SKIP_RULES = {'special', 'perch'}

d = mapdata.load()
R = d['rooms']
f = mapdata.found()
S = f['spaces']
members = {sid: [mapdata.resolve(d, k) for k in s['rooms']] for sid, s in S.items()}
parent = {sid: (s.get('parent') or '') for sid, s in S.items()}
for sid in parent:
    if parent[sid] and parent[sid] not in S:
        parent[sid] = ''   # a parent the layers turn down: the world holds it
owner = {}
for sid, ids in members.items():
    for i in ids:
        if i not in owner or len(members[owner[i]]) > len(ids):
            owner[i] = sid


def chain(i):
    c = []
    s = owner.get(i, '')
    while s:
        c.append(s)
        s = parent[s]
    c.append('')
    return c


def top_area(ids):
    c = collections.Counter(R[i]['area'] for i in ids if R[i]['area'])
    return c.most_common(1)[0][0] if c else ''


area = {sid: top_area(ids) for sid, ids in members.items()}


def compatible(a, b):
    return a == '' or b == '' or a == b


def candidate(sid):
    s = S[sid]
    return s['rule'] not in SKIP_RULES and 'maze' not in s.get('flags', [])


def span(i, j):
    return sum(abs(R[i]['xyz'][k] - R[j]['xyz'][k]) for k in range(3))


# Short exits, both ways, as undirected pairs.
pairs = set()
for i, r in R.items():
    for e in r['exits']:
        if not exit_rule.is_exit(e['flags']):
            continue
        for j in e['to']:
            if j in R and j != i and span(i, j) < CUT:
                pairs.add((min(i, j), max(i, j)))

uf = {}


def find(x):
    while uf.setdefault(x, x) != x:
        uf[x] = uf[uf[x]]
        x = uf[x]
    return x


def union(a, b):
    a, b = find(a), find(b)
    if a != b:
        uf[max(a, b)] = min(a, b)


direct = collections.Counter()
for i, j in pairs:
    ci, cj = chain(i), chain(j)
    common = next(p for p in ci if p in cj)
    ki, kj = ci.index(common), cj.index(common)
    if ki == 0 or kj == 0:
        continue   # one side is the parent's own room: a way in, not a sibling
    a, b = ci[ki - 1], cj[kj - 1]
    if a == b or not (candidate(a) and candidate(b)) or not compatible(area[a], area[b]):
        continue
    union(a, b)
    direct[(min(a, b), max(a, b))] += 1

# Pockets: per frame, the parts of its own rooms (not in a child) over short exits; the largest is the frame's
# body; a smaller part touching only candidate children of that frame, of one area, joins them.
free = collections.defaultdict(set)
for i in R:
    free[owner.get(i, '')].add(i)
adj = collections.defaultdict(set)
for i, j in pairs:
    adj[i].add(j)
    adj[j].add(i)
pockets = []
for frame, rooms in free.items():
    seen = set()
    parts = []
    for i in rooms:
        if i in seen:
            continue
        part, stack = [], [i]
        seen.add(i)
        while stack:
            x = stack.pop()
            part.append(x)
            for y in adj[x]:
                if y in rooms and y not in seen:
                    seen.add(y)
                    stack.append(y)
        parts.append(part)
    if len(parts) < 2:
        continue
    parts.sort(key=len, reverse=True)
    for part in parts[1:]:
        if len(part) > POCKET_MAX:
            continue
        touched = set()
        ok = True
        pset = set(part)
        for x in part:
            for y in adj[x]:
                if y in pset:
                    continue
                c = chain(y)
                if frame not in c or c[0] == frame:
                    ok = False      # reaches outside the frame, or the frame's own body
                    break
                touched.add(c[c.index(frame) - 1])
            if not ok:
                break
        if not ok or not touched:
            continue
        pa = top_area(part)
        if not all(candidate(t) and compatible(area[t], pa) for t in touched):
            continue
        if len(touched) == 1:
            pockets.append((frame, part, touched, 'absorbed'))
            continue
        pockets.append((frame, part, touched, 'joins'))
        ts = sorted(touched)
        for t in ts[1:]:
            union(ts[0], t)

groups = collections.defaultdict(list)
for sid in S:
    if sid in uf:
        groups[find(sid)].append(sid)
pocket_of = collections.defaultdict(list)
for frame, part, touched, how in pockets:
    pocket_of[find(sorted(touched)[0])].append((part, how))

out = []
for g, sids in groups.items():
    if len(sids) < 2:
        continue
    sids.sort(key=lambda s: -len(members[s]))
    rooms = set()
    for s in sids:
        rooms |= set(members[s])
    extra = sum(len(p) for p, _ in pocket_of.get(g, []))
    per_z = collections.Counter(R[i]['xyz'][2] for i in rooms)
    out.append({'keeps': sids[0], 'parent': parent[sids[0]], 'area': area[sids[0]],
                'rooms': len(rooms), 'pocket_rooms': extra, 'widest_storey': max(per_z.values()),
                'over_cap': len(rooms) + extra > CAP,
                'parts': [{'id': s, 'rule': S[s]['rule'], 'name': S[s].get('name'), 'rooms': len(members[s])} for s in sids]})
out.sort(key=lambda o: -o['rooms'])
absorbed = [(fr, len(p), sorted(t)[0]) for fr, p, t, how in pockets if how == 'absorbed']
json.dump({'groups': out, 'absorbed_pockets': absorbed}, open(os.path.join(mapdata.ROOT, 'build', 'one_place_survey.json'), 'w'), indent=1)
print('groups', len(out), 'spaces merged', sum(len(o['parts']) for o in out), 'rooms', sum(o['rooms'] for o in out),
      'gone ids', sum(len(o['parts']) - 1 for o in out), 'over cap', sum(o['over_cap'] for o in out))
print('pockets joining', sum(1 for p in pockets if p[3] == 'joins'), 'pockets absorbed into one', len(absorbed),
      'pocket rooms', sum(len(p[1]) for p in pockets))
print('by parent kind', collections.Counter('world' if not o['parent'] else S[o['parent']]['rule'] for o in out))
print('rule mixes', collections.Counter(tuple(sorted(set(p['rule'] for p in o['parts']))) for o in out).most_common(12))
for o in out[:int(sys.argv[1]) if len(sys.argv) > 1 else 40]:
    print(f"{o['rooms']:4d}+{o['pocket_rooms']:2d} w{o['widest_storey']:3d} {o['area'][:22]:22s} par={o['parent'][:22]:22s}",
          '; '.join(f"{p['rule']}:{p['name']}({p['rooms']})" for p in o['parts'])[:260])
