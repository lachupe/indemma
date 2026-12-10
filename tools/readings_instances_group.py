#!/usr/bin/env python3
"""The instances step as a map reading v2 group reading (FEAT.224 R1b, FEAT.225 L3; prompt gri-3 in indemma-knowledge,
prompts/group-reading-gri3-instances-2026-11-11.md, branch reading/v2-entrances-1111). One group = one place (a space with a way in, as
tools/readings_instances.py gathers it) or one group of rooms drawn smaller than their cell in the world (FEAT.210),
put to the reader in v2's group format: `members` (the place's rooms with exits and grid positions), `rims` (the rooms
outside it), `around` (the rims' compass neighbours outside the place: the cliff, yard or clearing is often described
from the room beside the rim), `ways` (every way in, and every one-way way out), `geometry` (measured: overlaps, exits
the grid cannot draw, span, storeys) and fixed `questions` (type, sites, parts, one per way, show, site_land). The answers are v2's
`{answers: {qid: {value, rooms, conf, quotes}}, relations, unknown}`.

  python3 tools/readings_instances_group.py small OUT [--world=data/world] [--map=M]
      OUT (JSON): the groups of world rooms drawn smaller than their cell (the edge table's `world` rows), gathered as
      readings_instances.py gathers a space (id small:<lowest room id>).
  python3 tools/readings_instances_group.py prepare GATHERED RUN --spaces=FILE [--rules=FILE] [--prompt=FILE]
                                                    [--model=claude-sonnet-5-5] [--effort=medium] [--group=2]
      a run folder for tools/claude_batch.py. GATHERED may be several files joined by commas (spaces and small groups).
  python3 tools/readings_instances_group.py check GATHERED RUN --out=TABLE
      checks every answer (closed lists, every way answered, quotes verbatim in the named room's own words, no cave
      mouth in open ground; HIDDEN from the map, a nameless HIDDEN front door a plain door; site_land's closed fields
      per site) and writes TABLE.
  python3 tools/readings_instances_group.py show TABLE
      the rows in game terms, Markdown.
  python3 tools/readings_instances_group.py merge TABLE [TABLE ...] [--out=data/overlays/readings_instances.json] [--fresh]
      the bake's input: the checked rows with their provenance, a later TABLE winning; bake/planes/sites.py reads it between
      the hand and the rule pass.

Nothing the reader wrote is dropped (Fable gri-3b review, 3.3-3.9): a word off its closed list is kept under `raw` with
a doubt line, every answer keeps its rooms, quotes and own confidence (`evidence`; on each way row), the free `words`
and `seen` of gri-3c are stored. The reader sees the ways' rooms and every rim whole, the first `around` rooms whole.
"""
import argparse
import collections
import datetime
import gzip
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import readings_instances as ri  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402
from bake.inputs import room_reading as rr  # noqa: E402
from bake.inputs import sky as room_sky  # noqa: E402

ROOT = store_paths.ROOT
DEFAULT_PROMPT = os.path.join(store_paths.sibling_checkout('indemma-knowledge'), 'prompts', 'group-reading-gri3-instances-2026-11-11.md')
MAX_MEMBERS = 70             # rooms of a big place given to the reader, nearest the ways first
TEXT_MEMBERS = 16            # of those, how many get their words (beside the ways' own rooms)
TEXT_MEMBER = 260            # characters of a far member's words; the ways' member rooms and every rim are given whole
AROUND_WHOLE = 4             # the first `around` rooms given whole (Fable gri-3b 3.1: the words a quote needs were past the cut)
TEXT_AROUND = 600            # characters of a further `around` room's words
MAX_AROUND = 8               # the rims' neighbours given to the reader
OUT_PER_GROUP = 1100         # an answer, tokens (900 measured on the R1b test run; gri-3 adds frame and site_land)

# gri-3: one-way ways take the kind of what is seen (no outflow/drop); ruin is a STATE, not a type; culvert and
# window are kinds, bank a setting; every way has a frame; site_land is closed fields per site.
TYPES = tuple(t for t in ri.TYPES if t != 'ruin')
KINDS = ri.SITE_KINDS
SET_INTO = ri.SITE_SET_INTO                        # fence: gri-3b
FRAMES = ri.FRAMES
BEHIND = ('rock_face', 'hillside', 'mound', 'bank', 'wall', 'trees', 'nothing', 'unknown')
APPROACH = ('path', 'road', 'steps', 'bridge', 'none', 'unknown')
GROUND = ('level_clearing', 'yard', 'trampled', 'shore', 'slope', 'street', 'level', 'unknown')  # level: gri-3b
ENCLOSURE = ('palisade', 'wall', 'hedge', 'stakes', 'fence', 'none', 'unknown')
SITE_LAND = (('behind', BEHIND), ('approach', APPROACH), ('ground', GROUND), ('enclosure', ENCLOSURE))
COMPASS = ('n', 'e', 's', 'w')
STATES = ri.STATES
SHOW = ri.SHOW
REASONS = ('does_not_fit', 'odd_exits', 'overlaps', 'many_storeys', 'indoors', 'underground', 'entered',
           'seen_from_outside', 'open_air', 'small_scale', 'fits', 'too_big')
PARTS = ri.PARTS
RELS = ('above', 'below', 'level', 'wall_between', 'opens_to')
STEP = {'n': (0, 1, 0), 's': (0, -1, 0), 'e': (1, 0, 0), 'w': (-1, 0, 0), 'u': (0, 0, 1), 'd': (0, 0, -1)}


# --- the group record -------------------------------------------------------------------------------------------------

class Map:
    """The map's rooms, their overlay keys, the stored readings and who holds each grid cell."""

    def __init__(self, map_path, world):
        self.mm = room_sky.stamp(rr.load(map_path))
        self.keys, _ = rr.by_key(self.mm)
        self.readings = rr.stored_readings([rr.READINGS])
        self.cells = collections.defaultdict(set)
        for i, r in self.mm.items():
            self.cells[tuple(r['at'])].add(i)
        with gzip.open(os.path.join(world, 'edges.json.gz'), 'rt', encoding='utf-8') as handle:
            edges = json.load(handle)
        self.shown = {}
        for space, frame in (edges.get('frames') or {}).items():
            for rid in frame.get('rooms') or {}:
                self.shown.setdefault(int(rid), frame.get('kind', ''))
        for rid, row in (edges.get('world') or {}).items():
            small = min(float(row[2]), float(row[3]), float(row[6]) if len(row) > 6 else 1.0) < 1.0
            self.shown.setdefault(int(rid), 'world_small' if small else 'world')
        self.world_rows = edges.get('world') or {}

    def key(self, i):
        return self.keys.get(i, 'map:%d' % i)

    def hints(self, i):
        reading = self.readings.get(self.keys.get(i), {})
        out = {}
        for kind, field, name in (('place', 'kind', 'place'), ('built', 'material', 'built'),
                                  ('provenance', 'state', 'state')):
            vals = [f[2] for f in ri.reading_rows(reading, kind) if f[1] == field and isinstance(f[2], str)]
            if vals:
                out[name] = vals[0]
        v = reading.get('verdicts') or {}
        if v.get('landform'):
            out['landform'] = v['landform'][0]
        return out


def geometry(members, ways, m):
    """Measured facts for the show question: overlaps, odd exits, span, storeys, free cells beside the ways."""
    mm = m.mm
    inside = [i for i in members if i in mm]
    overlaps = sum(1 for i in inside if m.cells[tuple(mm[i]['at'])] - set(members))
    odd = 0
    for i in inside:
        for d, ts in mm[i]['exs'].items():
            for t in ts:
                if t in members and t in mm and d in STEP:
                    delta = tuple(b - a for a, b in zip(mm[i]['at'], mm[t]['at']))
                    odd += delta != STEP[d]
    xs = [mm[i]['at'][0] for i in inside] or [0]
    ys = [mm[i]['at'][1] for i in inside] or [0]
    zs = [mm[i]['at'][2] for i in inside] or [0]
    free = [not (m.cells[tuple(a + s for a, s in zip(mm[w['rim_id']]['at'], STEP[w['side']]))] - set(members))
            for w in ways if w['side'] in 'nesw' and w['rim_id'] in mm]
    shown = collections.Counter(m.shown.get(i, 'apart') for i in inside)
    return {'rooms': len(inside), 'storeys': max(zs) - min(zs) + 1, 'span': '%dx%d' % (max(xs) - min(xs) + 1,
                                                                                       max(ys) - min(ys) + 1),
            'overlaps': overlaps, 'odd_exits': odd, 'free': '%d of %d' % (sum(free), len(free)),
            'roofed': round(sum(1 for i in inside if room_sky.covered(room_sky.of_room(mm[i]))) / max(1, len(inside)), 2),
            'shown': shown.most_common(1)[0][0] if shown else 'apart'}


def ways_of(rec, m, inner=()):
    """Every way in (the gathered entrances) and every one-way way out of the place, as the reader gets them. `inner`:
    the rooms of the place's child spaces (a way into one is the child's way in, not a way out of this place)."""
    mm, members = m.mm, set(rec['members'])
    out, seen = [], set()
    for e in rec['entrances']:
        rim, mem = e['outside']['id'], e['inside']['id']
        seen.add((mem, rim))
        flags = sorted(set(e['door_flags']) | set(e['exit_flags']))
        out.append({'way': e['way'], 'rim_id': rim, 'member_id': mem, 'side': e['side'],
                    'dir': 'both' if e['back'] else 'in', 'door': e['door'], 'flags': flags,
                    'hidden': 'HIDDEN' in flags or e['way_kind'] == 'hidden'})
    for i in sorted(members):
        if i not in mm:
            continue
        for d in rr.exit_dirs(mm[i]):
            for t in mm[i]['exs'][d]:
                if t in members or t in inner or t not in mm or (i, t) in seen:
                    continue
                if any(i in v for v in mm[t]['exs'].values()):
                    continue        # a way back: an ordinary way, gathered as an entrance where it is one
                seen.add((i, t))
                flags = sorted((mm[i]['xf'].get(d, set()) - {'EXIT'}) | set(mm[i]['dflags'].get(d, [])))
                back = {'n': 's', 's': 'n', 'e': 'w', 'w': 'e', 'u': 'd', 'd': 'u'}[d]
                out.append({'way': 'out:%d:%s' % (i, d), 'rim_id': t, 'member_id': i, 'side': back, 'dir': 'out',
                            'door': mm[i]['door'].get(d, ''), 'flags': flags, 'hidden': 'HIDDEN' in flags})
    return out


def nearest_first(members, ways, mm):
    """The members in breadth-first order from the ways' rooms (a big place keeps the rooms by its ways)."""
    order, seen = [], set()
    frontier = [w['member_id'] for w in ways if w['member_id'] in members]
    while frontier:
        nxt = []
        for i in frontier:
            if i in seen or i not in mm:
                continue
            seen.add(i)
            order.append(i)
            nxt += [t for d in rr.exit_dirs(mm[i]) for t in mm[i]['exs'][d] if t in members and t not in seen]
        frontier = nxt
    return order + sorted(i for i in members if i not in seen and i in mm)


def descendants(gathered):
    """{space: the rooms of its child spaces, at any depth}."""
    out = collections.defaultdict(set)
    for r in gathered.values():
        s, seen = r.get('parent'), set()
        while s and s not in seen:
            seen.add(s)
            out[s] |= set(r['members'])
            s = (gathered.get(s) or {}).get('parent')
    return out


def whole(text):
    return ' '.join(str(text or '').split())


def around(rims, ways, outside, m):
    """The rims' compass neighbours outside the place (not a member, not a rim), at most MAX_AROUND, nearest first:
    for each way in turn the rooms beside its rim across the way's side (they see the same cliff or front), then the
    room behind the rim, round-robin over the ways so every way gets its neighbours."""
    mm, rim_ids = m.mm, set(rims)
    queues = []
    for w in ways:
        i = w['rim_id']
        if i not in mm:
            continue
        side = w['side']
        across = [d for d in COMPASS if d != side and d != ri.OPPOSITE.get(side)] if side in COMPASS else list(COMPASS)
        order = across + [d for d in COMPASS if d not in across and d != side]
        queues.append([(i, d, t) for d in order for t in mm[i]['exs'].get(d, ())[:1]])
    out, seen = [], set()
    while queues and len(out) < MAX_AROUND:
        queues = [q for q in queues if q]
        for q in queues:
            i, d, t = q.pop(0)
            if t in seen or t in rim_ids or t in outside or t not in mm:
                continue
            seen.add(t)
            r = mm[t]
            out.append({'key': m.key(t), 'name': r['name'], 'terrain': r['terrain'], 'at': r['at'],
                        'text': whole(r['desc']) if len(out) < AROUND_WHOLE else ri.clip(r['desc'], TEXT_AROUND),
                        'beside': m.key(i)})
            if len(out) >= MAX_AROUND:
                break
    return out


def group_record(rec, rule, m, inner=()):
    """The reader's record of one place: v2's group input with the instance questions."""
    mm = m.mm
    members = set(rec['members'])
    ways = ways_of(rec, m, inner)
    order = nearest_first(members, ways, mm)
    kept = order[:MAX_MEMBERS]
    names = collections.Counter(mm[i]['name'] for i in kept)
    at_ways = {w['member_id'] for w in ways}
    texted = at_ways | set([i for i in kept if names[mm[i]['name']] == 1][:TEXT_MEMBERS])
    out_members = []
    for i in kept:
        r = mm[i]
        ex = {}
        for d in rr.exit_dirs(r):
            t = [k for k in r['exs'][d] if k in mm]
            if t:
                ex[d] = m.key(t[0]) if t[0] in members else 'out:' + m.key(t[0])
        row = {'key': m.key(i), 'name': r['name'], 'terrain': r['terrain'], 'at': r['at'], 'exits': ex}
        if i in texted:
            row['text'] = whole(r['desc']) if i in at_ways else ri.clip(r['desc'], TEXT_MEMBER)
        h = m.hints(i)
        if h:
            row['hints'] = h
        out_members.append(row)
    rims = {}
    for w in ways:
        i = w['rim_id']
        if i in rims or i not in mm:
            continue
        r = mm[i]
        others = {}
        for d in rr.exit_dirs(r):
            t = [k for k in r['exs'][d] if k in mm and k not in members]
            if t:
                others[d] = '%s (%s)' % (mm[t[0]]['name'], mm[t[0]]['terrain'])
        rims[i] = {'key': m.key(i), 'name': r['name'], 'terrain': r['terrain'], 'at': r['at'],
                   'text': whole(r['desc']), 'others': others}
        h = m.hints(i)
        if h:
            rims[i]['hints'] = h
    group_around = around(rims, ways, members | set(inner), m)
    questions = [{'id': 'type', 'text': 'the place as a whole'}, {'id': 'sites', 'text': 'the separate things seen '
                 'in the land, with their ways and rooms'}, {'id': 'parts', 'text': 'what the place is made of'}]
    questions += [{'id': 'way:' + w['way'], 'text': 'what the player walks through at this way'} for w in ways]
    questions += [{'id': 'show', 'text': 'instance, miniature or world, and why'},
                  {'id': 'site_land', 'text': 'per site: what rises behind the way, the approach, the ground, '
                   'the enclosure, the tree; and the words'}]
    group = {'id': rec['space'], 'kind': 'instance', 'name': rec['name'],
             'map': {k: rec[k] for k in ('kind', 'icon', 'display') if rec.get(k)},
             'geometry': geometry(members, ways, m), 'members': out_members}
    if rule:
        # the rule pass still knows `ruin` as a type: hint the reader with a type it may answer
        group['rule'] = {'type': 'other' if rule['type'] == 'ruin' else rule['type'], 'recipe': rule['recipe'],
                         'ways': {e['way']: [e['kind'], e['set_into']] for e in rule['entrances']}}
    if len(order) > len(kept):
        group['more_members'] = len(order) - len(kept)
    group['rims'] = list(rims.values())
    group['around'] = group_around
    group['ways'] = [{'way': w['way'], 'rim': m.key(w['rim_id']), 'member': m.key(w['member_id']), 'side': w['side'],
                      'dir': w['dir'], 'door': w['door'], 'flags': w['flags']} for w in ways]
    group['questions'] = questions
    return {'group': group}, ways


# --- groups of small rooms (FEAT.210) -------------------------------------------------------------------------------

def small_groups(world, mm):
    """{small:<id>: room ids}: the connected groups of world rooms drawn smaller than their cell."""
    with gzip.open(os.path.join(world, 'edges.json.gz'), 'rt', encoding='utf-8') as handle:
        rows = json.load(handle).get('world') or {}
    small = {int(r) for r, row in rows.items()
             if min(float(row[2]), float(row[3]), float(row[6]) if len(row) > 6 else 1.0) < 1.0 and int(r) in mm}
    out, seen = {}, set()
    for s in sorted(small):
        if s in seen:
            continue
        group, stack = set(), [s]
        while stack:
            x = stack.pop()
            if x in seen:
                continue
            seen.add(x)
            group.add(x)
            stack += [t for ts in mm[x]['exs'].values() for t in ts if t in small and t not in seen]
        out['small:%d' % min(group)] = group
    return out


def cmd_small(a):
    mm = room_sky.stamp(rr.load(a.map))
    groups = small_groups(a.world, mm)
    rows = ri.gather(a.world, a.map, extra=groups)
    store_paths.write_json(a.out, rows)
    sizes = collections.Counter(len(g) for g in groups.values())
    print('%s: %d groups of small rooms (%d rooms), %d with a way in; sizes %s' % (
        a.out, len(groups), sum(sizes[k] * k for k in sizes), len(rows), dict(sorted(sizes.items()))))


# --- prepare, check, show -------------------------------------------------------------------------------------------

def split_prompt(text):
    m = re.search(r'\bgri-\d+[a-z]?\b', text.split('\n', 1)[0])
    body = text.split('\n---\n', 1)
    if not m or len(body) != 2:
        raise SystemExit('the prompt needs its version (gri-N, gri-Nb) in the heading and a --- line before the reader\'s part')
    return m.group(0), body[1].lstrip('\n')


def read_gathered(spec):
    out = {}
    for path in spec.split(','):
        for r in store_paths.read_json(path):
            out[r['space']] = r
    return out


def read_list(path):
    with open(path, encoding='utf-8') as handle:
        return [w.split('#')[0].strip() for w in handle if w.split('#')[0].strip()]


def cmd_prepare(a):
    gathered = read_gathered(a.gathered)
    rules = {r['space']: r for r in store_paths.read_json(a.rules)} if a.rules else {}
    want = read_list(a.spaces)
    missing = [s for s in want if s not in gathered]
    if missing:
        raise SystemExit('not gathered: %s' % ', '.join(missing))
    with open(a.prompt, encoding='utf-8') as handle:
        version, system = split_prompt(handle.read())
    m = Map(a.map, a.world)
    os.makedirs(os.path.join(a.run, 'in'), exist_ok=True)
    with open(os.path.join(a.run, 'system.txt'), 'w', encoding='utf-8') as handle:
        handle.write(system)
    requests, manifest, records = [], {}, {}
    inner = descendants(gathered)
    sizes = []
    for k in range(0, len(want), a.group):
        rid = 'gri-%04d' % (k // a.group + 1)
        lines = []
        for s in want[k:k + a.group]:
            rec, ways = group_record(gathered[s], rules.get(s) or ri.rule_row(gathered[s]), m, inner[s])
            lines.append(json.dumps(rec, ensure_ascii=False))
            sizes.append(len(lines[-1]))
            records[s] = rec['group']
        with open(os.path.join(a.run, 'in', rid + '.txt'), 'w', encoding='utf-8') as handle:
            handle.write('\n'.join(lines) + '\n')
        requests.append({'id': rid, 'file': 'in/%s.txt' % rid})
        manifest[rid] = want[k:k + a.group]
    with open(os.path.join(a.run, 'requests.jsonl'), 'w', encoding='utf-8') as handle:
        handle.write(''.join(json.dumps(r) + '\n' for r in requests))
    store_paths.write_json(os.path.join(a.run, 'manifest.json'), manifest)
    store_paths.write_json(os.path.join(a.run, 'records.json'), records)
    store_paths.write_json(os.path.join(a.run, 'job.json'), {
        'model': a.model, 'effort': a.effort, 'max_tokens': 12000, 'system_file': 'system.txt',
        'out_tokens': OUT_PER_GROUP * a.group, 'prompt': version,
        'note': 'FEAT.224 R1b instances group reading %s: %d groups' % (version, len(want))})
    print('%s: %d groups in %d requests (prompt %s)' % (a.run, len(want), len(requests), version))
    if sizes:
        # the price is re-measured from this (claude_batch.py estimate counts characters / 3.6 as it does)
        print('input a group: %d characters on average (about %d tokens), largest %d; the shared prompt %d characters' % (
            sum(sizes) / len(sizes), sum(sizes) / len(sizes) / 3.6, max(sizes), len(system)))


def room_texts(group):
    """{key: folded words the reader was given for that room}."""
    out = {}
    for r in group['members'] + group['rims'] + group.get('around', []):
        out[r['key']] = ri.fold('%s %s' % (r['name'], r.get('text', '')))
    return out


def quoted(texts, answer, need=True):
    """The answer's confidence after its quotes are held to the named rooms' own words, and the bad quotes. `need`:
    the answer rests on words (type, ways, site_land), so no quote is a guess; sites, parts and show may rest on geometry."""
    conf = ri.snap(answer.get('conf'))
    quotes = answer.get('quotes') if isinstance(answer.get('quotes'), dict) else {}
    bad = [k for k, q in quotes.items() if not (k in texts and ri.check_quote(texts[k], q or ''))]
    if conf > 0.2 and (bad or need and not quotes):
        conf = 0.4 if quotes and len(bad) < len(quotes) else 0.2
    return conf, bad


def evidence(answer, conf, bad):
    """What an answer rests on, kept whole (Fable gri-3b 3.3): the reader's own confidence, the rooms and quotes it gave."""
    quotes = answer.get('quotes')
    return {'conf': conf, 'conf_raw': answer.get('conf'), 'rooms': list(answer.get('rooms') or []) if isinstance(
        answer.get('rooms'), list) else [], 'quotes': quotes if isinstance(quotes, dict) else {}, 'bad_quotes': bad}


def free_words(value):
    """gri-3c: the free `words` (at most 40, what the words show) and `seen` (free nouns) of a `way:` or `type` answer."""
    out = {}
    words = value.get('words')
    if isinstance(words, str) and words.strip():
        out['words'] = ' '.join(words.split())
    seen = value.get('seen')
    if isinstance(seen, str):
        seen = [seen]
    if isinstance(seen, list):
        nouns = [' '.join(str(x).split()) for x in seen if str(x).strip()]
        if nouns:
            out['seen'] = nouns
    return out


class Doubts:
    """The doubt lines of a group, each "<question id>: what", and the questions they are on (sites.py takes no row with a
    doubt on `type` or `sites`, and no way with a doubt of its own)."""

    def __init__(self):
        self.lines, self.on = [], collections.defaultdict(list)

    def __call__(self, qid, text):
        line = '%s: %s' % (qid, text)
        self.lines.append(line)
        self.on[qid].append(line)


WAY_VOCAB = (('kind', KINDS), ('set_into', SET_INTO), ('door', ri.DOORS), ('leaf', ri.LEAVES), ('frame', FRAMES),
             ('size', ri.SIZES))


def check_way(w, value, doubt):
    """One way's row: always one (never dropped). A word off its list is kept under `raw`, its field left '' and a doubt
    written; the map's HIDDEN wins (the reader's own door is `read_door`)."""
    qid = 'way:' + w['way']
    side = w['side']
    row = {'way': w['way'], 'room': w['rim_id'], 'member': w['member_id'], 'side': side, 'dir': w['dir'],
           'facing': ri.OPPOSITE[side] if side in 'nesw' else ('up' if side == 'd' else 'down'),
           'map_hidden': w['hidden'], 'answered': isinstance(value, dict)}
    if not isinstance(value, dict):
        row.update({f: '' for f, _ in WAY_VOCAB}, closed_side=None, site=1, read_door='')
        if w['hidden']:
            row['door'] = 'hidden'
        if value is not None:
            row['raw'] = {'value': value}
            doubt(qid, 'no value %r' % (value,))
        return row
    raw = {}
    for f, vocab in WAY_VOCAB:
        v = value.get(f, '')
        if v not in vocab:
            raw[f] = v
            doubt(qid, '%s %r off the list' % (f, v))
            v = ''
        row[f] = v
    closed = value.get('closed_side')
    if not isinstance(closed, bool):
        raw['closed_side'] = closed
        doubt(qid, 'closed_side %r not true or false' % (closed,))
        closed = None
    row['closed_side'] = closed
    if row['kind'] == 'cave_mouth' and row['set_into'] in ('open', 'building', 'wall'):
        doubt(qid, 'a cave mouth set into %s' % row['set_into'])
    row['read_door'] = value.get('door', '')
    door = row['door']
    if w['hidden']:
        # the map's HIDDEN wins, except a nameless HIDDEN door the reader calls a plain door (R1b C7)
        door = 'leaf' if (not w['door'] and door == 'leaf') else 'hidden'
    elif door == 'hidden':
        door = 'leaf'
    row['door'] = door
    site = value.get('site', 1)
    if not isinstance(site, int) or isinstance(site, bool):
        raw['site'] = site
        doubt(qid, 'site %r not a number' % (site,))
        site = 1
    row['site'] = site
    row.update(free_words(value))
    if raw:
        row['raw'] = raw
    return row


def check_site_land(value, sites, doubt):
    """site_land: one row per site, its closed fields; a value off its list is `unknown`, kept under `raw`, and a doubt.
    The words are kept whole."""
    out = []
    for n, x in enumerate(value if isinstance(value, list) else []):
        if not isinstance(x, dict):
            doubt('site_land', 'row %r not an object' % (x,))
            out.append(dict({f: 'unknown' for f, _ in SITE_LAND}, site=n + 1, tree='', words='', raw={'value': x}))
            continue
        site = x.get('site')
        row, raw = {'site': site if isinstance(site, int) and not isinstance(site, bool) else n + 1}, {}
        if 'site' in x and row['site'] != site:
            raw['site'] = site
        for field, vocab in SITE_LAND:
            v = x.get(field, 'unknown')
            if v not in vocab:
                doubt('site_land', '%d: %s %r off the list' % (row['site'], field, v))
                raw[field] = v
                v = 'unknown'
            row[field] = v
        row['tree'] = x.get('tree') if isinstance(x.get('tree'), str) else ''
        if x.get('tree') not in (None, '') and not isinstance(x.get('tree'), str):
            raw['tree'] = x.get('tree')
        row['words'] = ' '.join(str(x.get('words') or '').split())
        if raw:
            row['raw'] = raw
        out.append(row)
    if value is not None and not isinstance(value, list):
        doubt('site_land', 'value %r not a list' % (value,))
        out.append(dict({f: 'unknown' for f, _ in SITE_LAND}, site=1, tree='', words='', raw={'value': value}))
    missing = sorted({s['site'] for s in sites} - {r['site'] for r in out})
    if missing and value is not None:
        doubt('site_land', 'no row for site %s' % ','.join(map(str, missing)))
    return out


def check_group(group, ways, answer):
    """(the checked row, doubt lines). Nothing the reader wrote is dropped: a word off its list becomes the list's
    fallback (`other`, '' or `unknown`) with the word under `raw` and a doubt line; every answer keeps its rooms,
    quotes and the reader's own confidence under `evidence`."""
    doubt = Doubts()
    texts = room_texts(group)
    answers = answer.get('answers') if isinstance(answer.get('answers'), dict) else {}
    unknown = [q for q in answer.get('unknown') or [] if isinstance(q, str)]
    keys = set(texts)
    way_ids = {w['way'] for w in ways}
    row = {'space': group['id'], 'name': group['name'], 'geometry': group['geometry'], 'unknown': unknown,
           'evidence': {}}
    raws = {}

    def ans(qid):
        a = answers.get(qid)
        if not isinstance(a, dict) or 'value' not in a:
            if qid not in unknown:
                doubt(qid, 'no answer')
            return None, 0.2, None
        conf, bad = quoted(texts, a, need=qid not in ('sites', 'parts', 'show'))
        if bad:
            doubt(qid, 'quote not verbatim in %s' % ','.join(bad))
        ev = evidence(a, conf, bad)
        if not qid.startswith('way:'):
            row['evidence'][qid] = ev
        return a['value'], conf, ev

    v, conf, _ = ans('type')
    if isinstance(v, dict):
        raw = {}
        typ = v.get('type')
        if typ not in TYPES:
            raw['type'] = typ
            doubt('type', 'type %r off the list: other' % (typ,))
            typ, conf = 'other', 0.2
        variant = v.get('variant') or ''
        if variant and variant not in ri.VARIANTS.get(typ, ()):
            raw['variant'] = variant
            doubt('type', 'variant %r off the list for %s' % (variant, typ))
            variant = ''
        culture = v.get('culture') or ''
        if culture and culture not in ri.CULTURES:
            raw['culture'] = culture
            doubt('type', 'culture %r off the list' % (culture,))
            culture = ''
        state = v.get('state') or ''
        if state not in STATES:
            raw['state'] = state
            doubt('type', 'state %r off the list' % (state,))
            state = ''
        row.update(type=typ, variant=variant, culture=culture, state=state, conf=conf, **free_words(v))
        if raw:
            raws['type'] = raw
    else:
        if v is not None:
            raws['type'] = {'value': v}
            doubt('type', 'value %r not an object' % (v,))
        row.update(type='other', variant='', culture='', state='', conf=0.2)

    v, conf, _ = ans('sites')
    sites = []
    if v is not None and not isinstance(v, list):
        raws['sites'] = {'value': v}
        doubt('sites', 'value %r not a list' % (v,))
    for n, s in enumerate(v if isinstance(v, list) else []):
        if not isinstance(s, dict):
            doubt('sites', 'site %r not an object' % (s,))
            sites.append({'site': n + 1, 'type': 'other', 'recipe': '', 'ways': [], 'rooms': [], 'raw': {'value': s}})
            continue
        number = s.get('site')
        site = {'site': number if isinstance(number, int) and not isinstance(number, bool) else n + 1,
                'type': s.get('type'), 'recipe': s.get('recipe'),
                'ways': [w for w in s.get('ways') or [] if isinstance(w, str)],
                'rooms': [k for k in s.get('rooms') or [] if isinstance(k, str)]}
        raw = {}
        if site['type'] not in TYPES:
            raw['type'] = site['type']
            doubt('sites', 'site %d: type %r off the list: other' % (site['site'], site['type']))
            site['type'] = 'other'
        if site['recipe'] not in ri.RECIPES:
            raw['recipe'] = site['recipe']
            doubt('sites', 'site %d: recipe %r off the list' % (site['site'], site['recipe']))
            site['recipe'] = ''
        stray = [w for w in site['ways'] if w not in way_ids]
        if stray:
            doubt('sites', 'site %d: ways %s are no way of the place' % (site['site'], ', '.join(stray)))
        outside = [k for k in site['rooms'] if k not in keys]
        if outside:
            site['rooms_unseen'] = len(outside)   # rooms past MAX_MEMBERS (the reader may know them by key from exits)
        if raw:
            site['raw'] = raw
        sites.append(site)
    row['sites'], row['sites_conf'] = sites, conf

    v, conf, _ = ans('parts')
    parts = []
    if v is not None and not isinstance(v, list):
        raws['parts'] = {'value': v}
        doubt('parts', 'value %r not a list' % (v,))
    for p in v if isinstance(v, list) else []:
        if not isinstance(p, dict):
            doubt('parts', 'part %r not an object' % (p,))
            parts.append({'part': 'other', 'rooms': [], 'site': 0, 'raw': {'value': p}})
            continue
        part = {'part': p.get('part'), 'rooms': [k for k in p.get('rooms') or [] if isinstance(k, str)],
                'site': p.get('site', 0)}
        if part['part'] not in PARTS:
            part['raw'] = {'part': part['part']}
            doubt('parts', 'part %r off the list: other' % (part['part'],))
            part['part'] = 'other'
        parts.append(part)
    row['parts'], row['parts_conf'] = parts, conf

    entrances = []
    for w in ways:
        qid = 'way:' + w['way']
        v, conf, ev = ans(qid)
        e = check_way(w, v, doubt)
        e['conf'] = conf
        if ev:
            e.update(conf_raw=ev['conf_raw'], rooms=ev['rooms'], quotes=ev['quotes'])
            if ev['bad_quotes']:
                e['bad_quotes'] = ev['bad_quotes']
        if qid in unknown:
            e['unknown'] = True
        if doubt.on.get(qid):
            e['doubt'] = list(doubt.on[qid])
        entrances.append(e)
    row['entrances'] = entrances

    v, conf, _ = ans('show')
    if isinstance(v, dict):
        show = v.get('show')
        if show not in SHOW:
            raws['show'] = {'show': show}
            doubt('show', 'show %r off the list' % (show,))
            show = ''
        reasons = v.get('reasons') or []
        reasons = reasons if isinstance(reasons, list) else [reasons]
        off = [r for r in reasons if r not in REASONS]
        if off:
            raws.setdefault('show', {})['reasons'] = off
            doubt('show', 'reasons %s off the list' % ', '.join(map(repr, off)))
        row.update(show=show, reasons=[r for r in reasons if r in REASONS], show_conf=conf)
    elif v is not None:
        raws['show'] = {'value': v}
        doubt('show', 'value %r not an object' % (v,))

    v, conf, _ = ans('site_land')
    row['site_land'] = check_site_land(v, sites, doubt)
    row['site_land_conf'] = conf

    rels = []
    for r in answer.get('relations') or []:
        if not isinstance(r, list) or len(r) < 3:
            doubt('relations', 'relation %r not [a, REL, b, conf, quote]' % (r,))
            rels.append({'raw': r})
            continue
        a_key, rel, b_key = r[0], r[1], r[2]
        quote = str(r[4]) if len(r) > 4 else ''
        ok = len(r) < 5 or (a_key in texts and ri.check_quote(texts[a_key], quote))
        x = {'a': a_key, 'rel': rel, 'b': b_key, 'conf': ri.snap(r[3]) if len(r) > 3 and ok else 0.2,
             'conf_raw': r[3] if len(r) > 3 else None, 'quote': quote}
        off = [what for what, bad in (('rel %r' % (rel,), rel not in RELS), ('room %r' % (a_key,), a_key not in keys),
                                      ('room %r' % (b_key,), b_key not in keys)) if bad]
        if off:
            x['off_list'] = off
            doubt('relations', '%s off the list' % ', '.join(off))
        rels.append(x)
    row['relations'] = rels
    if raws:
        row['raw'] = raws
    row['doubt'] = doubt.lines
    row['doubt_on'] = sorted(doubt.on)
    return row, doubt.lines


def cmd_check(a):
    gathered = read_gathered(a.gathered)
    job = store_paths.read_json(os.path.join(a.run, 'job.json'))
    manifest = store_paths.read_json(os.path.join(a.run, 'manifest.json'))
    records = store_paths.read_json(os.path.join(a.run, 'records.json'))
    m = Map(a.map, a.world)
    inner = descendants(gathered)
    table, usage, again = [], collections.Counter(), []
    for rid, spaces in sorted(manifest.items()):
        path = os.path.join(a.run, 'out', rid + '.txt')
        if not os.path.exists(path):
            again.append(rid)
            continue
        meta = store_paths.read_json(os.path.join(a.run, 'out', rid + '.meta.json'), missing_ok=True, default={})
        for k, v in (meta.get('usage') or {}).items():
            if isinstance(v, int):
                usage[k] += v
        with open(path, encoding='utf-8') as handle:
            answers = {x.get('group'): x for x in ri.parse_lines(handle.read())}
        for space in spaces:
            if space not in answers:
                print('  %s: no answer' % space)
                again.append(rid)
                continue
            ways = ways_of(gathered[space], m, inner[space])
            row, problems = check_group(records[space], ways, answers[space])
            row['reader'] = {'model': job['model'], 'prompt': job.get('prompt'), 'request': rid,
                             'run': os.path.basename(os.path.normpath(a.run))}
            table.append(row)
            if problems:
                print('  %s: %s' % (space, '; '.join(problems)))
    store_paths.write_json(a.out, {'schema': 1, 'prompt': job.get('prompt'), 'model': job['model'], 'rows': table})
    print('read %d groups; requests to send again: %s' % (len(table), ', '.join(sorted(set(again))) or 'none'))
    if usage:
        print('usage: %s' % dict(usage))


def cmd_merge(a):
    """The bake's input (data/overlays/readings_instances.json, read by bake/planes/sites.py between the hand and the rule pass):
    the checked rows whole (raw words, quotes, evidence, geometry), each with its provenance (model, prompt, run, request,
    table). Rows of an existing --out are kept unless a table has a row for the same space (--fresh: start empty); among
    the TABLEs a later one wins."""
    old = {} if a.fresh else (store_paths.read_json(a.out, missing_ok=True, default={}) or {}).get('rows') or {}
    rows, tables = dict(old), []
    for path in a.tables:
        table = store_paths.read_json(path)
        for r in table['rows']:
            r = dict(r)
            reader = dict(r.get('reader') or {})
            reader.setdefault('model', table.get('model'))
            reader.setdefault('prompt', table.get('prompt'))
            reader['table'] = os.path.basename(path)
            r['reader'] = reader
            rows[r['space']] = r
        tables.append({'table': os.path.basename(path), 'prompt': table.get('prompt'), 'model': table.get('model'),
                       'rows': len(table['rows'])})
    document = {'schema': 1, 'tool': 'tools/readings_instances_group.py merge',
                'what': 'the instances group reading (FEAT.224 R1b, prompt gri-3*), one checked row per space: read by '
                        'bake/planes/sites.py between the hand (instances_hand.json) and the rule pass; a row with a doubt on its '
                        'type or sites, or a type below conf 0.4, is not taken',
                'made': datetime.date.today().isoformat(), 'tables': tables, 'rows': dict(sorted(rows.items()))}
    store_paths.write_json(a.out, document)
    print('%s: %d rows (%d from %d tables over %d before)' % (
        a.out, len(rows), sum(t['rows'] for t in tables), len(tables), len(old)))


def cmd_show(a):
    table = store_paths.read_json(a.table)
    for r in table['rows']:
        g = r['geometry']
        print('### %s (%s%s%s, %d rooms)\n' % (r['name'], r['type'], '/' + r['variant'] if r['variant'] else '',
                                               ', ' + r['state'] if r['state'] else '', g['rooms']))
        print('- Show: **%s** (%s; conf %s); today %s; geometry: span %s, %d storeys, overlaps %d, odd exits %d, '
              'free beside the ways %s, roofed %s' % (r.get('show', '?'), ', '.join(r.get('reasons') or []),
                                                      r.get('show_conf'), g['shown'], g['span'], g['storeys'],
                                                      g['overlaps'], g['odd_exits'], g['free'], g['roofed']))
        lands = {x['site']: x for x in r.get('site_land') or []}
        for s in r['sites']:
            x = lands.get(s['site'], {})
            land = ('behind %s, approach %s, ground %s, enclosure %s%s; %s' % (
                x['behind'], x['approach'], x['ground'], x['enclosure'], ', tree ' + x['tree'] if x['tree'] else '',
                x['words'])) if x else ''
            print('- Site %d: %s, recipe %s; %d rooms; land: %s' % (s['site'], s['type'], s['recipe'], len(s['rooms']),
                                                                   land))
        for e in r['entrances']:
            print('- Way %s (site %s) from %s, %s side%s: %s set into %s, frame %s, door %s%s, %s, %s' % (
                e['way'], e['site'], e['room'], ri.SIDE_WORD.get(e['side'], e['side']),
                {'in': ', one way in', 'out': ', ONE WAY OUT', 'both': ''}[e['dir']], e['kind'], e['set_into'],
                e.get('frame') or '-',
                e['door'] + (' (map: hidden)' if e['map_hidden'] and e['door'] != 'hidden' else ''),
                ' (%s)' % e['leaf'] if e['leaf'] else '', e['size'], 'closed' if e['closed_side'] else 'free-standing'))
        if r['parts']:
            print('- Parts: %s' % '; '.join('%s (site %s): %d rooms' % (p['part'], p['site'], len(p['rooms']))
                                            for p in r['parts']))
        if r['doubt']:
            print('- Doubt: %s' % '; '.join(r['doubt']))
        print()


def main(argv=None):
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = p.add_subparsers(dest='cmd', required=True)
    for name in ('small', 'prepare', 'check'):
        q = sub.add_parser(name)
        q.add_argument('--world', default=os.path.join(ROOT, 'data', 'world'))
        q.add_argument('--map', default=store_paths.map_path())
        if name == 'small':
            q.add_argument('out')
            continue
        q.add_argument('gathered')
        q.add_argument('run')
        if name == 'prepare':
            q.add_argument('--spaces', required=True)
            q.add_argument('--rules')
            q.add_argument('--prompt', default=DEFAULT_PROMPT)
            q.add_argument('--model', default=ri.MODEL)
            q.add_argument('--effort', default='medium')
            q.add_argument('--group', type=int, default=2)
        else:
            q.add_argument('--out', required=True)
    s = sub.add_parser('show')
    s.add_argument('table')
    g = sub.add_parser('merge')
    g.add_argument('tables', nargs='+')
    g.add_argument('--out', default=os.path.join(ROOT, 'data', 'overlays', 'readings_instances.json'))
    g.add_argument('--fresh', action='store_true')
    a = p.parse_args(argv)
    {'small': cmd_small, 'prepare': cmd_prepare, 'check': cmd_check, 'show': cmd_show, 'merge': cmd_merge}[a.cmd](a)


if __name__ == '__main__':
    main()
