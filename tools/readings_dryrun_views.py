#!/usr/bin/env python3
"""Dry run, a proposal of docs/current/map-knowledge.md, "The generated layers": the readings' views ("what a room overlooks") as renderer hints
and horizon landmarks, in one area. Nothing is written but the tables.

A `["view", side or far, what, basis, quote]` row is free prose (5,034 distinct values map-wide), so it is sorted by a
keyword pass into what a renderer could use:
  landmark   a proper name (Fornost, Weathertop, the Misty Mountains ...) or a tower, a ruin, walls on the horizon:
             a candidate for data/landmarks.json's `visible_from` (src/runtime/map/horizon_landmarks.gd), with the rooms that
             see it, their box and the direction; set against the two landmarks that exist (ered_luin, fornost)
  relief     hills, a ridge, mountains, cliffs, a plateau, a valley below: a backdrop hint for the land beyond the
             side (what rises or falls there), for relief_read's far cues and the horizon's silhouettes
  land       fields, a road, a forest, a river, brush: what the side looks onto; the neighbours already draw it, so
             only a check (the room beyond the side should be that terrain)
  other      the rest
Only quoted rows count; diagonal sides are kept (a horizon hint may be diagonal, a boundary may not).

  python3 tools/readings_dryrun_views.py [--area=road-to-fornost]
writes <storage>/readings-proposals/dryrun-views.tsv (every row), dryrun-views-landmarks.tsv (landmark candidates) and
dryrun-views.json.
"""
import collections
import json
import os
import re

import readings_dryrun_common as c

PROPER = re.compile(r'\b(?!The\b|A\b|An\b)([A-Z][a-z]+(?:[- ](?:[A-Z][a-z]+|of|the|en|nu|i))*)')
LANDMARK = re.compile(r'tower|ruin|walls?|ramparts|keep|fortress|castle|city|town|village|beacon|spire|statue|monolith')
RELIEF = re.compile(r'hills?|ridge|mountains?|peaks?|cliffs?|plateau|valley|downs|escarpment|crags?|tor|bluff|slope|'
                    r'badlands|gorge|ravine|heights?|summit')
LAND = re.compile(r'fields?|road|path|trail|forest|woods?|trees|river|stream|brush|scrub|plains?|meadow|marsh|bog|'
                  r'pond|lake|farm|paddock|bushes|thicket|grass|flatlands|bridge|lands?')
STOP = {'North', 'South', 'East', 'West', 'Far', 'Old', 'Great', 'Road', 'Many', 'Several'}


def main():
    a = c.args(__doc__, 'road-to-fornost').parse_args()
    w = c.World(a)
    marks = json.load(open(os.path.join(c.rr.ROOT, 'data', 'landmarks.json'), encoding='utf-8'))
    known = {m['id']: m['name'] for m in marks['landmarks']}
    rows, census = [], collections.Counter()
    cand = collections.defaultdict(list)
    for i in w.rooms():
        for row in w.features(i, 'view'):
            if row[3] not in c.QUOTED:
                continue
            side, what = str(row[1]), str(row[2])
            names = [n for n in PROPER.findall(what) if n not in STOP]
            low = what.lower()
            if names or LANDMARK.search(low):
                cls = 'landmark'
                key = names[0] if names else LANDMARK.search(low).group(0)
                cand[key].append((i, side, what, c.ev(row, 4)))
            elif RELIEF.search(low):
                cls = 'relief'
            elif LAND.search(low):
                cls = 'land'
            else:
                cls = 'other'
            census[cls] += 1
            rows.append([i, w.mm[i]['name'], side, what[:60], row[3], cls, c.ev(row, 4)[:60],
                         '%d,%d' % tuple(w.at(i)[:2])])
    lm = []
    for key, seen in sorted(cand.items(), key=lambda kv: -len(kv[1])):
        xs = [w.at(i)[0] for i, *_ in seen]
        ys = [w.at(i)[1] for i, *_ in seen]
        exists = next((k for k, n in known.items() if key.lower() in n.lower() or k in key.lower()), '')
        lm.append([key, len(seen), len({i for i, *_ in seen}), ' '.join(sorted({s for _, s, *_ in seen})),
                   '[%d, %d, %d, %d]' % (min(xs), min(ys), max(xs), max(ys)), exists or 'new',
                   ' | '.join(sorted({wh[:30] for _, _, wh, _ in seen}))[:120]])
    summary = {'area': a.area, 'quoted view rows': len(rows), 'by class': dict(census),
               'landmark candidates': len(lm), 'of them already landmarks': sum(1 for r in lm if r[5] != 'new'),
               'top landmark candidates': {r[0]: r[1] for r in lm[:12]}}
    c.write(a, 'dryrun-views', rows, ['id', 'room', 'side', 'what', 'basis', 'class', 'evidence', 'x,y'], summary)
    with open(os.path.join(a.out_dir, 'dryrun-views-landmarks.tsv'), 'w', encoding='utf-8') as f:
        f.write('candidate\trows\trooms\tsides\tbox (x0,y0,x1,y1)\tin data/landmarks.json\twords\n')
        for r in lm:
            f.write('\t'.join(str(x) for x in r) + '\n')


if __name__ == '__main__':
    main()
