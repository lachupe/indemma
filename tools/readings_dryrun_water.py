#!/usr/bin/env python3
"""Dry run, a proposal of docs/current/map-knowledge.md, "The generated layers": the readings' water current and water features, as
tools/found_gd/ground/water_flow.gd's pace and the effects the client lacks, in one area. Nothing is written but the table.

Today WaterFlow.solve() gives each water room a pace of PACE[terrain] (RAPIDS 1.8, WATER 1.0, SHALLOW 0.55,
UNDERWATER 0.45) times its spread and agreement; the direction comes from FLOW exits. The proposal: a quoted
`water.current` sets the base pace instead of the terrain's (still 0.15, slow 0.6, fast 1.4, torrent 2.0), the spread
and agreement still apply, the direction stays FLOW's; MMapper's terrain stays the class (a RAPIDS room read `slow`
keeps its rapids foam, only its streaks slow). A place's rooms are smoothed (a lone `fast` room between `slow` ones
takes the mean) so that the water does not jump at a cell edge. `water.feature` rows list the effects to build:
waterfall (a falling sheet and spray at the side it falls), rapids and foam (the shader's foam up), spring (the
`spring` prop kind exists), whirlpool (a swirl decal).

  python3 tools/readings_dryrun_water.py [--area=shire]
writes <storage>/readings-proposals/dryrun-water.tsv and .json.
"""
import collections
import statistics

import readings_dryrun_common as c

PACE = {'RAPIDS': 1.8, 'WATER': 1.0, 'SHALLOW': 0.55, 'UNDERWATER': 0.45}
READ = {'still': 0.15, 'slow': 0.6, 'fast': 1.4, 'torrent': 2.0}
EFFECT = {'waterfall': 'NEW falling sheet + spray emitter at its side', 'rapids': 'foam up (shader), white streaks',
          'foam': 'foam up (shader)', 'spring': 'prop `spring` (exists)', 'whirlpool': 'NEW swirl decal on the surface'}


def main():
    a = c.args(__doc__, 'shire').parse_args()
    w = c.World(a)
    cur, feats = {}, collections.defaultdict(list)
    for i in w.rooms():
        for row in w.features(i, 'water', 'current'):
            if row[3] in c.QUOTED and str(row[2]) in READ:
                cur[i] = (str(row[2]), row[3], c.ev(row, 4))
        for row in w.features(i, 'water', 'feature'):
            if row[3] in c.QUOTED:
                feats[i].append((str(row[2]), row[3], c.ev(row, 4)))
    # smoothing inside a place: each room's pace is the mean of itself and its read neighbours
    smooth = {}
    for i in cur:
        vals = [READ[cur[i][0]]] + [READ[cur[t][0]] for t in w.near[i] if t in cur]
        smooth[i] = round(statistics.mean(vals), 2)
    rows, census = [], collections.Counter()
    for i in sorted(set(cur) | set(feats)):
        room = w.mm[i]
        base = PACE.get(room['terrain'])
        value, basis, ev = cur.get(i, ('', '', ''))
        if value:
            if base is None:
                outcome = 'not a water terrain (%s): a stream beside the room; pace not used' % room['terrain']
            else:
                change = smooth[i] / base
                outcome = 'slower x%.2f' % change if change < 0.8 else 'faster x%.2f' % change if change > 1.25 else 'about the same'
        else:
            outcome = ''
        census[outcome.split(' x')[0].split(' (')[0] or 'feature only'] += 1
        fl = '; '.join('%s (%s)' % (f[0], EFFECT.get(f[0], 'off the list')) for f in feats.get(i, []))
        rows.append([i, room['name'], room['terrain'], value, basis, ev[:60], base if base else '',
                     smooth.get(i, ''), outcome, fl, '; '.join(f[2][:40] for f in feats.get(i, []))])
    fcount = collections.Counter(f[0] for fs in feats.values() for f in fs)
    summary = {'area': a.area, 'rooms with a quoted current': len(cur), 'rooms with a quoted feature': len(feats),
               'current values': dict(collections.Counter(v[0] for v in cur.values())), 'pace outcome': dict(census),
               'features': dict(fcount)}
    c.write(a, 'dryrun-water', rows, ['id', 'room', 'terrain', 'current read', 'basis', 'evidence', 'pace today (base)',
                                      'pace proposed (smoothed)', 'outcome', 'features -> effect', 'feature evidence'],
            summary)


if __name__ == '__main__':
    main()
