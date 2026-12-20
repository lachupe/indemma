#!/usr/bin/env python3
"""Dry run, a proposal of docs/current/map-knowledge.md, "The generated layers": the readings' heights as soft hints, in one area. Nothing is
written but the tables.

What it lists (the user's decision D, 2026-10-03: "use the height data based on descriptions, as a well used hint. If
there is big mismatch, may be manual labor is needed or additional analysis"):

1. The E-13 facts a `reading` source would add to bake/facts/terrain_facts.py's output (data/world/terrain_facts.json's
   form): one `rise` fact per exit pair from the `rises` rows (+ 1.5, ++ 4.6 units, = 0; - and -- the same downward),
   both rooms' rows of one exit counted once; sigma by basis (stated 0.8, implied 1.2, context 1.5); a `peak` or
   `valley` fact from `elevation` peak/high and sunken/pit/low when quoted. Decision D's tiering: quoted rows
   (stated, implied) are `soft`, `context` rows are `held` (listed, not applied), lore and guess are dropped.
   A `++`/`--` on an up or down exit, or on an exit whose far room is aloft or a storey, is a `storey`, not terrain.
2. Each fact against today's land: the rule's floor of both rooms (the proofreading's joined.jsonl, from the bake),
   classed agree / new relief (the rule level within 1 unit) / conflict (opposite signs, both beyond 1 unit) /
   the reading level where the land steps by more than 1.5.
3. The directional cues toward a side without an exit (relief_read's `high`/`low` dirs), which no exit fact holds.
4. The hand-work queue, the "big mismatch" list: quoted conflicts, the two rooms of an exit contradicting each other,
   and the zone pass's flags (zone-all.json) in the area, each with a draft line in data/world/relief_hand.json's
   `sides` form for the person who checks it (never written to the file).

  python3 tools/readings_dryrun_heights.py [--area=trollshaws] [--window=345,364,-71,-52]
writes <storage>/readings-proposals/dryrun-heights.tsv (the facts), dryrun-heights-queue.tsv (the hand-work queue) and
dryrun-heights.json (the counts).
"""
import collections
import json
import os

import readings_dryrun_common as c
from bake.shared import exit_rule  # noqa: E402  (readings_dryrun_common put the project on the path)
from bake.shared import vocab  # noqa: E402
import vocab_directions as ways

UNITS = {'++': 4.6, '+': 1.5, '=': 0.0, '-': -1.5, '--': -4.6}
SIGMA = {'stated': 0.8, 'implied': 1.2, 'context': 1.5}
SHORT = ways.letters()
OPP = ways.opposite(letters=True)
TIER = {'stated': 'soft', 'implied': 'soft', 'context': 'held'}
STOREY_STANCES = ('aloft_tree', 'aloft_built', 'upper_storey', 'rooftop', 'cellar')


def main():
    ap = c.args(__doc__, 'trollshaws')
    ap.add_argument('--window', default='345,364,-71,-52', help="x0,x1,y0,y1: the zone pilot's window, marked")
    a = ap.parse_args()
    w = c.World(a)
    ids = set(w.rooms())
    x0, x1, y0, y1 = (int(v) for v in a.window.split(','))
    joined = c.joined(None)
    floor = {j['id']: j['rule'].get('floor') for j in joined.values()}
    zone = json.load(open(c.ZONE, encoding='utf-8')) if os.path.exists(c.ZONE) else {'areas': {}}
    zflags = {k: v['flags'] for k, v in zone['areas'].get(a.area, {}).get('rooms', {}).items() if v.get('flags')}

    def in_window(i):
        x, y, _ = w.at(i)
        return x0 <= x <= x1 and y0 <= y <= y1

    def stance(i):
        v = w.verdict(i, 'stance')
        return v[0] if v else ''

    # 1. every rises row on an exit, oriented from the room that wrote it
    pairs = collections.defaultdict(list)          # (a, b) with a < b -> [(grade from a to b, basis, quote, writer)]
    cues = []
    for i in sorted(ids):
        room = w.mm[i]
        for row in w.read[i].get('rises') or []:
            if not c.rr.is_rise(row):
                continue
            side, grade, basis = row[0], row[1], row[2]
            ev = ([e for e in row[3:] if isinstance(e, str)] or [''])[0]
            d = SHORT.get(side)
            if side == '*':
                continue
            targets = [t for t in room['exs'].get(d, []) if t in w.mm] if d else []
            if not targets or not exit_rule.is_exit(room['xf'].get(d, ())):
                if basis in ('stated', 'implied') and grade != '=':
                    cues.append([i, w.mm[i]['name'], side, 'high' if grade.startswith('+') else 'low',
                                 'steep' if len(grade) == 2 else '', basis, ev[:70]])
                continue
            for t in targets:
                if i < t:
                    pairs[(i, t, d)].append((UNITS[grade], basis, ev, i, grade))
                else:
                    pairs[(t, i, OPP[d])].append((-UNITS[grade], basis, ev, i, grade))

    facts, counts = [], collections.Counter()
    by_class = collections.Counter()
    queue = []
    for (p, q, d), rows in sorted(pairs.items()):
        if q not in w.read:
            counts['exit to a room with no reading'] += 1
        best = min(rows, key=lambda r: ('stated', 'implied', 'context', 'lore', 'guess').index(r[1])
                   if r[1] in ('stated', 'implied', 'context', 'lore', 'guess') else 9)
        value, basis, ev, writer, grade = best
        signs = {(r[0] > 0) - (r[0] < 0) for r in rows}
        contradict = len(signs - {0}) > 1
        storey = d in ('u', 'd') and abs(value) > 4 or stance(p) in STOREY_STANCES or stance(q) in STOREY_STANCES
        kind = 'storey' if storey else 'rise'
        tier = 'dropped' if basis not in SIGMA else TIER[basis]
        if contradict:
            tier = 'queue'
        fp, fq = floor.get(p), floor.get(q)
        rule = round(fq - fp, 2) if fp is not None and fq is not None else None
        if rule is None or kind == 'storey':
            cls = 'no rule floor' if rule is None else 'storey (kept out of the terrain)'
        elif abs(value) < 0.1:
            cls = 'reading level, land steps' if abs(rule) > 1.5 else 'agree (level)'
        elif abs(rule) <= 1.0:
            cls = 'agree (rule leans the same way)' if rule * value > 0 and abs(rule) >= 0.3 else 'new relief'
        elif rule * value > 0:
            cls = 'agree'
        else:
            cls = 'conflict'
        by_class[(tier, cls)] += 1
        counts[tier] += 1
        both = len({r[3] for r in rows}) > 1
        fid = 'rr:%s>%s' % (w.keys[p], w.keys[q])
        facts.append([fid, kind, w.keys[p], w.keys[q], w.mm[p]['name'], d, w.mm[q]['name'], value,
                      SIGMA.get(basis, ''), basis, 'both' if both else 'one', tier, rule if rule is not None else '',
                      cls, 'yes' if in_window(p) or in_window(q) else '', ev[:80]])
        if contradict or (cls == 'conflict' and basis in ('stated', 'implied')):
            why = 'the two rooms contradict each other' if contradict else 'quoted, against the land by %+.1f' % rule
            upper, lower = (q, p) if value > 0 else (p, q)
            queue.append([why, w.label(p), d, w.label(q), '%+.1f' % value, basis, rule, ev[:80],
                          json.dumps({'upper': w.keys[upper], 'lower': w.keys[lower],
                                      'least': 1.0 if abs(value) < 4 else 4.6,
                                      'names': '%s over %s' % (w.mm[upper]['name'], w.mm[lower]['name']),
                                      'why': 'reading (%s): "%s"; the land today %+.1f' % (basis, ev[:60], rule or 0)},
                                     ensure_ascii=False)])

    # 2. elevation verdicts as local peak / valley facts
    elev = collections.Counter()
    for i in sorted(ids):
        v = w.verdict(i, 'elevation')
        if not v:
            continue
        val, basis = v[0], v[1]
        kind = {'peak': 'peak', 'high': 'peak', 'low': 'valley', 'sunken': 'valley', 'pit': 'valley'}.get(val)
        if not kind:
            continue
        tier = 'dropped' if basis not in SIGMA else TIER[basis]
        if w.mm[i]['terrain'] in vocab.terrain('water_and_under') and basis == 'context':
            tier = 'held (rivers: decision D2 open)'
        elev[(kind, tier)] += 1
        if tier == 'soft':
            ev = ([e for e in v[2:] if isinstance(e, str)] or [''])[0]
            facts.append(['rr:%s:%s' % (kind, w.keys[i]), kind, w.keys[i], '', w.mm[i]['name'], '', '',
                          0.5 if kind == 'peak' else 0.0, SIGMA[basis], basis, 'one', tier, '', 'elevation ' + val,
                          'yes' if in_window(i) else '', ev[:80]])

    # 3. the zone pass's flags in the area
    for key, flags in sorted(zflags.items()):
        i = w.index.get(key)
        if i is None:
            continue
        queue.append(['zone pass: ' + '; '.join(flags), w.label(i), '', '', '', '', floor.get(i), '', ''])

    summary = {
        'area': a.area, 'rooms': len(ids), 'exit pairs with a rises row': len(pairs),
        'tiers (exit facts)': dict(counts),
        'exit facts by tier and against the land': {'%s / %s' % k: n for k, n in sorted(by_class.items())},
        'elevation facts by kind and tier': {'%s / %s' % k: n for k, n in sorted(elev.items())},
        'directional cues toward a side without an exit (quoted)': len(cues),
        'hand-work queue (big mismatches)': len(queue),
        'of them zone-pass flags': len([q for q in queue if q[0].startswith('zone')]),
        'facts touching the zone pilot window': sum(1 for f in facts if f[14] == 'yes'),
    }
    c.write(a, 'dryrun-heights', facts,
            ['id', 'kind', 'a', 'b', 'a name', 'exit', 'b name', 'value', 'sigma', 'basis', 'rows', 'tier',
             'rule (floor b - floor a)', 'against the land', 'in pilot window', 'evidence'], summary)
    with open(os.path.join(a.out_dir, 'dryrun-heights-queue.tsv'), 'w', encoding='utf-8') as f:
        f.write('why\troom\texit\tother room\treading\tbasis\trule\tevidence\tdraft relief_hand sides line\n')
        for r in queue:
            f.write('\t'.join(str(x) for x in r) + '\n')
    with open(os.path.join(a.out_dir, 'dryrun-heights-cues.tsv'), 'w', encoding='utf-8') as f:
        f.write('id\troom\tside\tcue\tsteep\tbasis\tevidence\n')
        for r in cues:
            f.write('\t'.join(str(x) for x in r) + '\n')


if __name__ == '__main__':
    main()
