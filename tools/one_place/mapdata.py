# The S-18 probe (docs/current/map-knowledge.md, "The dynamic rules"): reads the map (MUME_MAP, default tools/store_paths.py map) and
# data/overlays/found.json with no Godot. survey.py: which spaces S-18 would merge (from found.json, approximate);
# diff_summary.py [RUN_DIR]: the places a found run made, from .found/. Scratch goes to build/.
import json, pickle, os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
from bake import paths as store_paths
from bake import mapxml
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '../..'))
CACHE = os.path.join(ROOT, 'build', 'one_place_map.pkl')  # scratch, gitignored
DIRS = {'north': (0, 1, 0), 'south': (0, -1, 0), 'east': (1, 0, 0), 'west': (-1, 0, 0), 'up': (0, 0, 1), 'down': (0, 0, -1)}


def found():
    return json.load(open(os.path.join(ROOT, 'data/overlays/found.json')))


def load():
    if os.path.exists(CACHE):
        return pickle.load(open(CACHE, 'rb'))
    rooms = {}
    for m in mapxml.rooms_of(store_paths.map_path()):
        r = {'id': m.id, 'name': m.name, 'sid': m.server, 'area': m.area, 'terrain': m.terrain,
             'xyz': (m.x, m.y, m.z), 'desc': m.desc, 'align': m.align,
             'loadflags': list(m.loadflags), 'mobflags': list(m.mobflags), 'contents': m.contents,
             'exits': [{'dir': ex.dir, 'to': list(ex.to), 'flags': list(ex.flags), 'door': list(ex.doorflags)}
                       for ex in m.exits]}
        rooms[r['id']] = r
    key = {i: ('mume:' + r['sid']) if r['sid'] else None for i, r in rooms.items()}
    import hashlib
    L = {'north': 'N', 'south': 'S', 'east': 'E', 'west': 'W', 'up': 'U', 'down': 'D'}

    def ftext(i, ext=False):
        r = rooms[i]
        ex = {}
        for e in r['exits']:
            if e['dir'] in L and 'NO_EXIT' not in e['flags']:
                ex[L[e['dir']]] = e
        letters = sorted(ex)
        names, descs = [], []
        for l in letters:
            tos = [t.strip() for t in ex[l]['to'] if t]
            t = min(tos, key=lambda s: int(s)) if tos else ''
            there = rooms.get(t, {})
            names.append(there.get('name', ''))
            descs.append(there.get('desc', ''))
        s = '%s\n%s\n%s\n%s\n%s' % (r['name'], r['desc'], r['terrain'], ','.join(letters), '\n'.join(names))
        if ext:
            s += '\n' + '\n'.join(descs)
        return hashlib.sha256(s.encode()).hexdigest()[:12]
    groups = {}
    for i, r in rooms.items():
        if not r['sid']:
            groups.setdefault(ftext(i), []).append(i)
    second = {}
    for g, ids in groups.items():
        if len(ids) == 1:
            key[ids[0]] = 'fp:' + g
        else:
            for i in ids:
                second.setdefault(ftext(i, True), []).append(i)
    for g, ids in second.items():
        if len(ids) == 1 and g not in groups:
            key[ids[0]] = 'fp:' + g
    f = found()
    fp = {}
    bs = f['bake']['spaces']
    changed = True
    while changed:
        changed = False
        for sid, s in f['spaces'].items():
            if sid not in bs:
                continue
            keys = [k for k in s['rooms'] if not k.startswith('mume:') and k not in fp]
            used = set(fp.values())
            ids = [i for i in bs[sid]['rooms'] if key.get(i) is None and i not in used]
            if len(keys) == 1 and len(ids) == 1:
                fp[keys[0]] = ids[0]
                changed = True
    cell = {}
    for i, r in rooms.items():
        cell.setdefault(r['xyz'], []).append(i)
    for k, v in f['rooms'].items():
        if k.startswith('mume:') or k in fp:
            continue
        w = v.get('position', {}).get('was')
        if w:
            c = [i for i in cell.get(tuple(w), []) if key[i] is None]
            if len(c) == 1:
                fp[k] = c[0]
    for k, i in fp.items():
        key[i] = k
    tomap = {k: i for i, k in key.items() if k}
    data = {'rooms': rooms, 'key': key, 'tomap': tomap}
    pickle.dump(data, open(CACHE, 'wb'))
    return data


def resolve(d, k):
    if k.startswith('local:'):
        return k.rsplit(':', 1)[1]
    return d['tomap'].get(k)
