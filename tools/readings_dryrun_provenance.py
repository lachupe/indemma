#!/usr/bin/env python3
"""Dry run, a proposal of docs/current/map-knowledge.md, "The generated layers": provenance (who built a place, its state, its age) as the look
of built things, in one area. Nothing is written but the table.

Only built rooms count (built_by not natural, or a `built` structure or material row); the rest is nature, which
provenance does not dress. Per room it proposes, from quoted rows only (age is a guess in 72% of rows map-wide, so
age alone never drives anything):
  wear     0..4 from `state`: thriving, lived_in 0; worn 1; neglected 2; abandoned, haunted, defiled 3; ruined,
           long_forgotten 4. Wear 3-4 asks for the `ruins`/`rubble` props and broken roofs (map_roof.gd), 1-2 for
           weathered colour steps and moss on stone (a new shader parameter).
  masonry  `worked` (dwarven, numenorean, elven, mannish stone) or `natural` (orcish, trollish), the existing overlay
           field, against the region's (data/overlays/regions.json; unset is the cave rule's default).
  culture  the builder's culture for a later kit choice (elven, dwarven, numenorean, mannish, hobbit, orcish); a hobbit
           builder outside the Shire is flagged (hobbit-holes belong to the Shire only).
  material from `built.material` through a keyword pass (stone, timber, brick, thatch ...).

  python3 tools/readings_dryrun_provenance.py [--area=trollshaws]
writes <storage>/readings-proposals/dryrun-provenance.tsv and .json.
"""
import collections
import json
import os
import re

import readings_dryrun_common as c

WEAR = {'thriving': 0, 'lived_in': 0, 'worn': 1, 'neglected': 2, 'abandoned': 3, 'haunted': 3, 'defiled': 3,
        'ruined': 4, 'long_forgotten': 4}
CULTURE = [('hobbit', 'hobbit'), ('dwarv', 'dwarven'), ('numenor', 'numenorean'), ('elv', 'elven'), ('noldor', 'elven'),
           ('silvan', 'elven'), ('sindar', 'elven'), ('orc', 'orcish'), ('troll', 'trollish'), ('mann', 'mannish'),
           ('dunlend', 'mannish'), ('rohirrim', 'mannish'), ('bree', 'mannish')]
WORKED = {'dwarven', 'numenorean', 'elven', 'mannish'}
MATERIAL = [('stone', r'stone|granite|marble|basalt|rock|masonry|flag'), ('timber', r'wood|timber|log|plank|oak|beam'),
            ('brick', r'brick'), ('thatch', r'thatch|straw|reed'), ('earth', r'earth|turf|mud|clay|sod'),
            ('metal', r'iron|metal|bronze|steel')]


def word(v):
    return str(v.get('who') if isinstance(v, dict) else v).lower()


def main():
    a = c.args(__doc__, 'trollshaws').parse_args()
    w = c.World(a)
    regions = json.load(open(os.path.join(c.rr.ROOT, 'data', 'overlays', 'regions.json'), encoding='utf-8'))
    rows, census = [], collections.Counter()
    for i in w.rooms():
        rowsof = {}
        for name in ('built_by', 'state', 'age'):
            got = [r for r in w.features(i, 'provenance', name) if r[3] in c.QUOTED]
            if got:
                rowsof[name] = got[0]
        mats = [r for r in w.features(i, 'built', 'material') if r[3] in c.QUOTED]
        structs = [r for r in w.features(i, 'built', 'structures') if r[3] in c.QUOTED]
        who = word(rowsof['built_by'][2]) if 'built_by' in rowsof else ''
        if (not who or who == 'natural') and not mats and not structs:
            continue
        culture = next((cul for k, cul in CULTURE if k in who), '')
        state = word(rowsof['state'][2]) if 'state' in rowsof else ''
        wear = WEAR.get(state, '')
        material = ''
        if mats:
            text = json.dumps(mats[0][2]).lower()
            material = next((m for m, pat in MATERIAL if re.search(pat, text)), 'other: ' + text[:20])
        region = regions['areas'].get(w.mm[i]['area'], {}).get('region', '')
        region_masonry = regions['regions'].get(region, {}).get('masonry', '(cave rule default)')
        masonry = 'worked' if culture in WORKED else 'natural' if culture in ('orcish', 'trollish') else ''
        flags = []
        if culture == 'hobbit' and a.area != 'shire':
            flags.append('hobbit builder outside the Shire: check (hobbit-holes are Shire-only)')
        if wear != '' and wear >= 3:
            census['ruin look (wear 3-4)'] += 1
        elif wear != '' and wear >= 1:
            census['weathered (wear 1-2)'] += 1
        elif wear == 0:
            census['kept (wear 0)'] += 1
        else:
            census['built, no quoted state'] += 1
        rows.append([i, w.mm[i]['name'], w.mm[i]['terrain'], who, culture, state, wear, material,
                     masonry, region_masonry, ' '.join(flags),
                     c.ev(rowsof.get('state') or rowsof.get('built_by') or (mats or structs)[0], 4)[:60]])
    places = w.places([r[0] for r in rows if r[6] != '' and r[6] >= 3])
    summary = {'area': a.area, 'built rooms (quoted)': len(rows), 'looks': dict(census),
               'cultures': dict(collections.Counter(r[4] or '-' for r in rows)),
               'materials': dict(collections.Counter(r[7] or '-' for r in rows)),
               'ruin places (wear 3-4, joined by exits)': [[w.place_name(p), len(p)] for p in places[:12]]}
    c.write(a, 'dryrun-provenance', rows, ['id', 'room', 'terrain', 'built by', 'culture', 'state', 'wear', 'material',
                                           'masonry proposed', 'masonry today (region)', 'flags', 'evidence'], summary)


if __name__ == '__main__':
    main()
