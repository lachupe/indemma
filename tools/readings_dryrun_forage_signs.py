#!/usr/bin/env python3
"""Dry run, a proposal of docs/current/map-knowledge.md, "The generated layers": forage rows and sign texts for the game UI, in one area (and
the sign texts map-wide, since there are only about 60). Nothing is written but the tables.

Forage: a quoted `["forage", herb|berries|fruit|nuts|mushrooms|roots|crop, species, basis, quote]` row. MMapper's HERB
load flag stays the fact for herbs (flags are hard facts); the reading adds the species and the other kinds. The
proposal shows it two ways, both restrained: a prop (the `herbs`, `mushrooms`, `crops`, `bush` kinds exist; an `add`
only where the room lacks it, as the props proposal does) and one short line on the room card (src/runtime/hud/info_bar.gd) in the
editor or as an opt-in, never a floating label in play.

Signs: a prop with a `text` (notice, signpost): the words go on the existing `notice`/`signpost` prop's hover (the
prop's evidence itself stands in the room's details only, ADR 0226) and, read aloud by `look sign` in MUME, never invented.

  python3 tools/readings_dryrun_forage_signs.py [--area=shire]
writes <storage>/readings-proposals/dryrun-forage.tsv, dryrun-signs.tsv (map-wide) and dryrun-forage-signs.json.
"""
import collections
import os

import readings_dryrun_common as c

PROP_OF = {'herb': 'herbs', 'mushrooms': 'mushrooms', 'crop': 'crops', 'berries': 'bush', 'fruit': 'tree',
           'nuts': 'tree', 'roots': 'herbs'}


def main():
    a = c.args(__doc__, 'shire').parse_args()
    w = c.World(a)
    now = c.today()
    rows, census = [], collections.Counter()
    for i in w.rooms():
        herb_flag = 'HERB' in w.mm[i]['load']
        have = {str(p['prop']).split(':')[0].split('@')[0] for p in now.get(i, {}).get('props', [])}
        for row in w.features(i, 'forage'):
            if row[3] not in c.QUOTED:
                continue
            kind, species = str(row[1]), str(row[2])
            prop = PROP_OF.get(kind, '')
            if not prop:
                outcome = 'card line only (no prop kind)'
            elif kind == 'herb' and not herb_flag:
                outcome = 'card line only (no HERB flag: the flag decides herbs)'
            elif prop in have:
                outcome = 'prop there today; card line'
            else:
                outcome = 'add prop %s; card line' % prop
            census[outcome.split(' prop')[0] if outcome.startswith('add') else outcome] += 1
            rows.append([i, w.mm[i]['name'], kind, species[:40], row[3], 'yes' if herb_flag else '', outcome,
                         c.ev(row, 4)[:60]])
    herb_rooms = [i for i in w.rooms() if 'HERB' in w.mm[i]['load']]
    read_herb = {r[0] for r in rows if r[2] == 'herb'}
    signs = []
    for i in sorted(w.read):
        for p in w.read[i].get('props') or []:
            if isinstance(p, dict) and p.get('text'):
                signs.append([i, w.area[i], w.mm[i]['name'], p.get('kind', ''), str(p['text'])[:120],
                              str(p.get('e', ''))[:50]])
    summary = {'area': a.area, 'forage rows (quoted)': len(rows),
               'kinds': dict(collections.Counter(r[2] for r in rows)), 'outcome': dict(census),
               "rooms with MMapper's HERB flag": len(herb_rooms),
               'of them with a herb row (species)': len(read_herb & set(herb_rooms)),
               'herb rows without the flag (the reader saw herbs the flag does not mark)': len(read_herb - set(herb_rooms)),
               'sign texts map-wide': len(signs), 'sign texts in the area': sum(1 for s in signs if s[1] == a.area)}
    c.write(a, 'dryrun-forage', rows, ['id', 'room', 'kind', 'species', 'basis', 'HERB flag', 'outcome', 'evidence'],
            summary)
    os.replace(os.path.join(a.out_dir, 'dryrun-forage.json'), os.path.join(a.out_dir, 'dryrun-forage-signs.json'))
    with open(os.path.join(a.out_dir, 'dryrun-signs.tsv'), 'w', encoding='utf-8') as f:
        f.write('id\tarea\troom\tkind\ttext\tevidence\n')
        for s in signs:
            f.write('\t'.join(str(x).replace('\t', ' ').replace('\n', ' ') for x in s) + '\n')


if __name__ == '__main__':
    main()
