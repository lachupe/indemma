#!/usr/bin/env python3
"""Dry run, a proposal of docs/current/map-knowledge.md, "The generated layers": the readings' props as P-1 `add` entries, in one area. Nothing
is written but the tables.

Per room it sets the reading's props beside what the room shows today (MapOverlay.room_items(), from
tools/bake_props.gd --dump (FEAT.126 stage 2; the old readings_dryrun_today.gd is gone)'s dump: P-1's word rules plus the overlay layers, without the seeded accents):
  covered        the kind is in the room today: nothing to do (P-1 and the reading agree)
  span           a bridge: data/overlays/readings.json's bridge survey (hand) decides spans, never a reading
  add            a kind the client knows (data/props/rules.json, or an alias of one) that the room lacks today: an `add`
                 entry `kind[@side]` with origin `reading` and the reader's quote as evidence, in a generated layer
                 under data/overlays/readings.json
  new kind       a thing the client has no kind for (corpse, nest, skeleton, roots, pool ...): counted, for a kind list
  not a prop     a creature or a person (`fixed: false`, or a creature word): the crowd's, not P-1's
  boundary       a wall, a door, a cliff: a side's business (the sides proposal), not a prop
and per room the kinds P-1 shows that the reading does not name (`P-1 only`), the measure of which word rules a later
comparison could retire. Limits: an `add` beyond rules.json's max_props (6) a room is marked `over the limit`.

  python3 tools/readings_dryrun_props.py [--area=shire]
writes <storage>/readings-proposals/dryrun-props.tsv (one line a reading prop), dryrun-props-kinds.tsv (the kinds wanted)
and dryrun-props.json.
"""
import collections
import json
import os
import re

import readings_dryrun_common as c

ALIAS = {'fence': 'fence_run', 'fences': 'fence_run', 'skeleton': 'bones', 'skull': 'bones', 'sign': 'notice',
         'signboard': 'notice', 'stump': 'stumps', 'stones': 'boulder', 'rock': 'boulder', 'rocks': 'boulder',
         'pillar': 'column', 'pillars': 'column', 'grave': 'graves', 'tomb': 'sarcophagus', 'web': 'cobweb',
         'cobwebs': 'cobweb', 'webs': 'cobweb', 'fire': 'campfire', 'fireplace': 'hearth', 'stool': 'chair',
         'crop': 'crops', 'field': 'crops', 'garden': 'flowers', 'shrub': 'bush', 'bushes': 'bush', 'shrubs': 'bush',
         'trees': 'tree', 'logs': 'log', 'mushroom': 'mushrooms', 'herb': 'herbs', 'lantern': 'lamp',
         'barrels': 'barrel', 'crates': 'crate', 'boxes': 'crate', 'shelves': 'shelf', 'bookshelf': 'shelf',
         'bookcase': 'shelf', 'tapestry': 'wall_painting', 'painting': 'wall_painting', 'mural': 'wall_relief',
         'stall_counter': 'counter', 'bar': 'counter', 'oven': 'bread_oven', 'forge': 'smithy', 'carpet': 'rug',
         'rope_ladder': 'ladder', 'gate': 'archway', 'arch': 'archway', 'monument': 'statue', 'menhir': 'standing_stone'}
BOUNDARY = {'wall', 'walls', 'door', 'doors', 'cliff', 'cliffs', 'gate_wall', 'window', 'windows', 'stairs',
            'staircase', 'steps', 'hole', 'tunnel', 'path', 'road', 'trail', 'river', 'stream', 'ceiling', 'floor'}
CREATURE = re.compile(r'^(person|people|man|woman|child|hobbit\w*|elf|dwarf|orc\w*|troll|guard\w*|bounder|animal\w*|'
                      r'rabbit|deer|fox|cow\w*|sheep|pig\w*|horse\w*|pony|dog\w*|cat|bird\w*|crow\w*|raven\w*|duck\w*|'
                      r'goose|geese|chicken\w*|hen\w*|fish|frog\w*|insect\w*|bee\w*|spider\w*|wolf|wolves|bear|'
                      r'squirrel\w*|owl\w*|bat\w*|rat\w*|mouse|mice|snake\w*|creature\w*|swan\w*|heron\w*)$', re.I)


def main():
    a = c.args(__doc__, 'shire').parse_args()
    w = c.World(a)
    rules = json.load(open(os.path.join(c.rr.ROOT, 'data', 'props', 'rules.json'), encoding='utf-8'))
    known = set(rules['kinds'])
    max_props = int(rules['limits']['max_props'])
    now = c.today()
    rows, census, wanted, p1_only = [], collections.Counter(), collections.Counter(), collections.Counter()
    rooms_add = set()
    for i in w.rooms():
        today_kinds = [str(p['prop']).split(':')[0].split('@')[0] for p in now.get(i, {}).get('props', [])]
        have = set(today_kinds)
        named = set()
        adds = 0
        for p in w.read[i].get('props') or []:
            if not isinstance(p, dict):
                continue
            raw = str(p.get('kind', '')).strip().lower().replace(' ', '_')
            kind = raw if raw in known else ALIAS.get(raw, '')
            if p.get('fixed') is False or CREATURE.match(raw):
                outcome = 'not a prop'
            elif raw in BOUNDARY:
                outcome = 'boundary'
            elif not kind:
                outcome = 'new kind'
                wanted[raw] += 1
            elif kind in have:
                outcome = 'covered'
                named.add(kind)
            elif rules['kinds'][kind].get('place') == 'span':
                outcome = 'span: the bridge survey (hand) decides'
            else:
                adds += 1
                named.add(kind)
                outcome = 'add' if len(have) + adds <= max_props else 'add (over the limit)'
                rooms_add.add(i)
            census[outcome] += 1
            side = str(p.get('where', ''))
            entry = ''
            if outcome.startswith('add'):
                m = re.search(r'\b(north|east|south|west)\b', side)
                entry = json.dumps({'prop': kind + ('@' + m.group(1) if m and rules['kinds'][kind].get('sided') else ''),
                                    'origin': 'reading', 'evidence': 'reading: ' + str(p.get('e', ''))[:60]},
                                   ensure_ascii=False)
            rows.append([i, w.keys[i], w.mm[i]['name'], raw, kind, outcome, ' '.join(sorted(have)) or '-',
                         str(p.get('what', ''))[:40], side[:40], str(p.get('e', ''))[:60], entry])
        for k in have - named:
            p1_only[k] += 1
    summary = {'area': a.area, 'rooms': len(w.rooms()), 'today dump present': bool(now),
               'reading props': sum(census.values()), 'outcome': dict(census), 'rooms that would get an add': len(rooms_add),
               'new kinds wanted (top)': dict(wanted.most_common(20)),
               "kinds P-1 shows that the reading does not name (top)": dict(p1_only.most_common(15))}
    c.write(a, 'dryrun-props', rows, ['id', 'key', 'room', 'reading kind', 'client kind', 'outcome', 'today (kinds)',
                                      'what', 'where', 'evidence', 'add entry'], summary)
    with open(os.path.join(a.out_dir, 'dryrun-props-kinds.tsv'), 'w', encoding='utf-8') as f:
        f.write('kind wanted\treading props in the area\n')
        for k, n in wanted.most_common():
            f.write('%s\t%d\n' % (k, n))


if __name__ == '__main__':
    main()
