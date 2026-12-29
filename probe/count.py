import importlib.util, json, sys, collections
sys.path[:0] = ['.', 'tools']
from bake import world_bake
from bake.inputs import landform_facts as lf, pandora_survey
from bake.shared import keys as room_keys, words
from bake.facts import terrain_facts as tf

def load(name, path):
    spec = importlib.util.spec_from_file_location(name, path)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m

mm = pandora_survey.load_mmapper(world_bake.default_map())
keys = room_keys.overlay_keys(mm)
by_key = {keys[i]: i for i in mm}
readings = tf.load_readings(mm, 'data/world/readings')
got = {}
for name in ('main', 'mid', 'new'):
    if name == 'new':
        mod = tf
    else:
        mod = load('tf_' + name, 'probe/tf_%s.py' % name)
        mod.lf = load('lf_' + name, 'probe/lf_%s.py' % name)
    facts, info = mod.reading_facts(set(keys.values()), mm, keys, readings, tf.EVERYWHERE)
    got[name] = {f['id']: f for f in facts}
    print('==', name, 'facts', len(facts), 'contradictions', len(info['contradictions']),
          'neighbour cliff dropped', info['counts'].get("a neighbour's cliff rows on a side the room excepts (that way is open)", 0))

def summary(by, a, b):
    out = []
    for f in by.values():
        if {f.get('a'), f.get('b')} == {a, b}:
            out.append('%s %s %s%s%s' % (f['kind'], f['a'] == a and '>' or '<', round(f['value'], 2) if f['value'] is not None else None,
                                         ' held' if f.get('held') else '', ' from ' + f['from'] if f.get('from') else ''))
    return sorted(out)

shown = set()
for old in ('main', 'mid'):
    pairs = set()
    for i in set(got[old]) | set(got['new']):
        x, y = got[old].get(i), got['new'].get(i)
        if x != y:
            f = x or y
            if f.get('b') is None:
                print('single', i, x, y)
                continue
            pairs.add(tuple(sorted((f['a'], f['b']))))
    values = [p for p in sorted(pairs) if summary(got[old], *p) != summary(got['new'], *p)]
    print('==== %s -> new: %d pairs with a changed record, %d with a changed kind, value or hold' % (old, len(pairs), len(values)))
    for a, b in sorted(pairs):
        mark = 'VALUE' if (a, b) in values else 'TEXT'
        print('PAIR', mark, by_key[a], by_key[b], '|', summary(got[old], a, b), '->', summary(got['new'], a, b))
        shown |= {by_key[a], by_key[b]}

print('==== words of the rooms')
for i in sorted(shown):
    r = readings.get(i) or {}
    print('ROOM', i, keys[i], mm[i]['name'], mm[i].get('exs'))
    print(' '.join(mm[i]['desc'].split()))
    print('  rel', json.dumps([x[1:] for x in r.get('features') or [] if x[0] == 'relief']), 'landform', (r.get('verdicts') or {}).get('landform'),
          'rises', r.get('rises'))

print('==== excepts census')
rooms = {i: lf.excepted_sides(r, lambda b: b in tf.READING_SIGMA) for i, r in readings.items() if i in mm}
rooms = {i: s for i, s in rooms.items() if s}
print('rooms with an excepted side', len(rooms), 'sides', sum(map(len, rooms.values())),
      'with a way', sum(1 for i, s in rooms.items() for side in s if side in (mm[i].get('exs') or {})))
for i, r in sorted(readings.items()):
    for row in (r.get('features') or []):
        if lf.is_relief_cliff(row) and any(words.excepts(lf.quote_of(row), w) and not words.excepts(row[2], w) for w in lf.SIDE_WORD.values()):
            print('only in the quote', i, row)

print('==== rows whose words hold no cliff word (the place-only question)')
import re
face = re.compile(r'cliff|wall|drop|fall|sheer|steep|crag|precip|bluff|face|chasm|ravine|gorge|rock|edge|abrupt|plunge|ledge|scarp|brink|abyss|below|above|ris|tower|loom|descen|climb|height|high|deep|down|up\b|slope|bank|side', re.I)
n = bare = 0
sample = []
for i, r in sorted(readings.items()):
    if i not in mm:
        continue
    for row in (r.get('features') or []):
        if lf.is_relief_cliff(row) and row[3] in tf.READING_SIGMA and lf.sides_of(row[2]):
            n += 1
            if not face.search(lf.quote_of(row)):
                bare += 1
                sample.append((i, row[1], row[2], lf.quote_of(row)))
print('usable rows with a side', n, 'quote without any face or height word', bare)
for s in sample:
    print('BARE', s)
