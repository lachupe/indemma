#!/usr/bin/env python3
"""Dry run, a proposal of docs/current/map-knowledge.md, "The generated layers": the hidden doors' looks from the readings, as a family of
src/runtime/rooms/room_doors.gd's leaves, in one area. Nothing is written but the table.

For every exit of the area that MMapper marks HIDDEN, it sets the reading's `exits.<dir>.door` ({look, material},
basis, quote) beside the family the game gives the door today (MapPresentation.door_family() from the door's name;
tools/bake_props.gd --dump (FEAT.126 stage 2; the old readings_dryrun_today.gd is gone)'s dump). The reading's words go through a keyword list onto the families the client
builds: rock (a boulder, a slab of rock), growth (a clump of scrub, a hedge), ground (a turf mound with a dark mouth:
docs/current/room-rendering.md, "Doors"), wall (a slab of the wall), cloth, furniture, built ("": the
kit's own leaf in grey stone). Precedence (docs/current/room-rendering.md, "Doors"'s order): a hand `door_looks` entry, then the
reading (stated or implied only: a guess or lore is held), then the name's words, then the land.

  python3 tools/readings_dryrun_doors.py [--area=shire]
writes <storage>/readings-proposals/dryrun-doors.tsv and .json.
"""
import collections
import json
import re

import readings_dryrun_common as c

FAMILY_WORDS = [
    ('ground', r'turf|hillside|\bbank|mound|burrow|earth|dirt|soil|\bsod\b'),
    ('furniture', r'bookcase|shelf|shelves|wardrobe|cupboard|closet|fireplace|hearth|painting|mirror|chest|barrel|table'),
    ('cloth', r'curtain|tapestry|cloth|hanging|\bweb'),
    ('growth', r'bush|hedge|shrub|thorn|bramble|ivy|vine|foliage|leaves|brush|thicket|root|branches|tree|trunk|reeds?|'
               r'grass|stalks|moss'),
    ('rock', r'rock|boulder|stone slab|crag|cliff|cave|natural stone|granite|limestone|scree|\bstone\b'),
    ('wall', r'wall|panel|masonry|brick|plaster|slab'),
    ('built', r'wood|plank|oak|iron|metal|door|gate|hatch|trapdoor|round|grate|bars|carved'),
]


def family_of(look):
    words = ' '.join(str(v) for v in look.values()) if isinstance(look, dict) else str(look)
    words = words.lower()
    for fam, pat in FAMILY_WORDS:
        if re.search(pat, words):
            return fam
    return '?'


def main():
    a = c.args(__doc__, 'shire').parse_args()
    w = c.World(a)
    now = c.today()
    rows, census, pairs = [], collections.Counter(), collections.Counter()
    for i in w.rooms():
        room = w.mm[i]
        for d, flags in room['dflags'].items():
            if 'HIDDEN' not in flags:
                continue
            word = c.rr.WORD.get(d, d)
            ex = (w.read[i].get('exits') or {}).get(word)
            door = ex.get('door') if isinstance(ex, dict) else None
            today = now.get(i, {}).get('doors', {}).get(word, {})
            today_fam = today.get('family', '(no name)') if today else '(no name: the land decides)'
            if not c.rr.is_feature(door):
                census['no door look read'] += 1
                rows.append([i, room['name'], word, room['door'].get(d, ''), '', '', '', today_fam, '', 'no reading'])
                continue
            look, basis = door[0], door[1]
            fam = family_of(look)
            if basis not in c.QUOTED:
                outcome = 'held (%s): the name decides' % basis
            elif fam == '?':
                outcome = 'no family word: the name decides'
            elif fam == ('built' if today_fam == '' else today_fam):
                outcome = 'same as today'
            else:
                outcome = 'changes: %s -> %s' % (today_fam or 'built', fam)
            census[outcome.split(' (')[0].split(':')[0]] += 1
            pairs[(today_fam or 'built', fam)] += 1
            rows.append([i, room['name'], word, room['door'].get(d, ''), json.dumps(look, ensure_ascii=False)[:70],
                         basis, c.ev(door, 2)[:60], today_fam or 'built', fam, outcome])
    summary = {'area': a.area, 'hidden door sides': len(rows), 'outcome': dict(census),
               'today -> reading family (all bases)': {'%s -> %s' % k: n for k, n in pairs.most_common()}}
    c.write(a, 'dryrun-doors', rows, ['id', 'room', 'exit', 'door name', 'reading look', 'basis', 'evidence',
                                      'family today', 'family read', 'outcome'], summary)


if __name__ == '__main__':
    main()
