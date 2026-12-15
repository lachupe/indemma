#!/usr/bin/env python3
"""The room readings as sides of a relief reading (TODO MAPEDIT.19, Y.1, Y.18; docs/readings-proposals/heights.md,
section 2): what a room's reading STATES about a way's rise or fall becomes a `side` of the area's relief, in the form
of data/world/relief_hand.json's `sides`, with the room's sentence as its `why`. A generated input, kept apart from the
hand's file: tools/relief_read.py takes it with --sides=FILE, and the hand's own side on the same two rooms wins.

  tools/relief_reading_sides.py --area=misty-block [--with=eoghha-hills] --out=FILE [--least=order|grade] [--report]
  tools/relief_reading_sides.py --all --dry       every surface area of pandora_areas.json: the counts only

What is taken (bake/facts/terrain_facts.py reading_facts(), the one reader of the stored readings' heights):
  - the hard orders along an exit: a `rises` row of basis stated or implied on a way between two rooms of the area,
    the two rooms not contradicting each other. The upper room stands at least the order's margin over the lower:
    0.5 for `+`/`-`, 1.0 for `++`/`--` (the user, 2026-10-03: the ORDER a text states is near-hard, the AMOUNT is
    soft). --least=grade asks for the grade's own amount instead, 1.5 and 4.6: a measure of what the amounts would
    do, not the default.
  - a way up or down the reading calls `++`/`--` (a `storey` fact there) between two rooms under the open sky, neither
    built, dug nor aloft: in open country that is a climb of the land, not a floor of a building.
Not taken: context rows (a neighbour's name, an exit, a flag: decision D holds them), the long-range orders, peaks
and valleys (relief_read reads those from the text itself), rooms outside the area's mask, a pair the hand's file
has a side for (--hand, default data/world/relief_hand.json).

Reads only; writes --out. Exit 0; 2 on a usage error.
"""
import argparse
import collections
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.dirname(HERE))  # the project, for the package bake
from bake.inputs import pandora_survey  # noqa: E402
from bake.shared import keys as room_keys, paths  # noqa: E402
from bake.facts import terrain_facts as tf  # noqa: E402

ROOT = paths.ROOT
GRADE = {0.25: 0.75, 0.5: 1.5, 1.0: 4.6}
# "A bit" (the derived rows' `+~`/`-~`, terrain_facts.compared_rows()) is an upper bound too: at most a walked step a
# cell of the way's length (relief_read's `step_max`), so three cells of "descended a bit" are at most 7.2.
BIT_MARGIN = 0.25
UP_LEAST = {0.5: 1.5, 1.0: 4.6}        # a way up or down in open country: the grade's amount, `+` and `++`
BIT_MOST_A_CELL = 2.4
OPEN_STANCES = ('', 'ground', 'on_ground', 'slope', 'water')
# An IMPLIED row is the reader's inference from a few quoted words. Where those words name no rise or fall of the
# ground or the way ("a mountain chain in the north", "towards the mountains", "takes you", "into the Ettenmoors") the
# row is a sight or a destination, and it is no side (2026-10-08: Bend in the Path rose 3.8 on such a row). The words
# asked are the whole SENTENCE the quote is cut from. A stated row is not asked: its quote is the statement.
SAYS_RISE_OR_FALL = re.compile(
    r"\b(?:climb\w*|ascend\w*|descend\w*|ris(?:e|es|ing|en)|slop\w+|slant\w*|tilt\w*|steep\w*|up|upwards?|uphill|upstream|down|downwards?|"
    r"downhill|downstream|lower|higher|above|below|beneath|drops?|dropping|falls?|falling|cliffs?|top|bottom|foot of|pit|"
    r"hole|deeper|incline|plunge\w*|sink\w*|sunk\w*)\b", re.I)
BLOCKS_THE_WAY = re.compile(r"\bblock(?:s|ed|ing)? (?:your|the|all|any) (?:way|path|passage|progress)\b", re.I)


def sides_of(mask, mm, keys, readings, area_name, least='order', hand_pairs=frozenset()):
    """(sides, counts) for the rooms of `mask` (overlay keys)."""
    facts, info = tf.reading_facts(mask, mm, keys, readings, 'readings', area_name)
    mask = set(mask)
    by_key = {keys[i]: i for i in mm}
    counts = collections.Counter()
    sides, seen = [], set()

    def stance(key):
        verdict = tf.reading_verdict(readings.get(by_key[key]), 'stance')
        return verdict[0] if verdict else ''

    def sentence_of(part):
        """The whole sentence of the room's text a row's quote is cut from (the quote itself where it is not found):
        the reader quotes five words or so, and the verb may come after them ("Twisting west and north, the")."""
        key, quote = part.split(' ', 1)[0], ' '.join(part.split('"', 1)[-1].rstrip('"').split())
        room = mm.get(by_key.get(key))
        for sentence in tf.sentences_of(room) if room else []:
            if quote and quote in ' '.join(sentence.split()):
                return sentence
        return quote

    def open_way_up(a, b):
        """An exit up or down joins the two, and both stand in open country (neither built, dug nor aloft)."""
        ia, ib = by_key[a], by_key[b]
        joined = any(t == ib for d in 'ud' for t in mm[ia]['exs'].get(d, [])) or any(t == ia for d in 'ud' for t in mm[ib]['exs'].get(d, []))
        return (joined and not any(mm[i]['terrain'] in tf.ENCLOSED for i in (ia, ib))
                and not any(stance(k) in tf.STOREY_STANCES for k in (a, b)))

    def add(upper, lower, margin, basis, evidence, what):
        if upper not in mask or lower not in mask:
            counts['a room outside the area'] += 1
            return
        pair = frozenset((upper, lower))
        if pair in hand_pairs:
            counts['the hand has a side for the pair'] += 1
            return
        if pair in seen:
            counts['a second fact on one pair (the first kept)'] += 1
            return
        seen.add(pair)
        a, b = mm[by_key[upper]], mm[by_key[lower]]
        row = {'upper': upper, 'lower': lower, 'least': margin if least == 'order' else GRADE.get(margin, margin)}
        if basis == tf.COMPARED_BASIS and abs(margin - BIT_MARGIN) < 1e-9:
            row['most'] = round(BIT_MOST_A_CELL * max(1, abs(a['x'] - b['x']), abs(a['y'] - b['y'])), 2)
            counts['sides with an upper bound ("a bit")'] += 1
        sides.append({**row, 'place': 'room-reading', 'basis': basis,
                      'names': '%s (%s,%s) over %s (%s,%s)' % (a['name'], a['x'], a['y'], b['name'], b['x'], b['y']),
                      'why': 'room reading (%s): %s' % (what, evidence)})
        counts['sides: %s' % what] += 1

    for f in sorted(facts, key=lambda f: f['id']):
        if f.get('held') or f.get('basis') not in ('stated', tf.COMPARED_BASIS, 'implied'):
            continue
        if f['kind'] == tf.ORDER_KIND and f.get('tier', 'exit') == 'exit':
            quoted = [part for part in f['evidence'].split('; ') if '(%s)' % f['basis'] in part]
            if quoted and all(BLOCKS_THE_WAY.search(part) for part in quoted):
                # "To the east a tall cliff blocks your way" (8309; the exit east is a crevice into a canyon's bottom)
                counts['the quote says the way is blocked: a sight, not the way\'s rise'] += 1
                continue
            if f['basis'] == 'implied' and quoted and not any(SAYS_RISE_OR_FALL.search(sentence_of(part)) for part in quoted):
                counts['an implied row whose words name no rise or fall: a sight or a destination'] += 1
                continue
            if open_way_up(f['a'], f['b']) and f['value'] >= 0.5:
                # A way up or down in open country is a climb of the land, and a climb has its grade's own amount
                # (1.5 for `+`; the user, 2026-10-08: "the exits down should form a real ladder").
                add(f['b'], f['a'], UP_LEAST[f['value']], f['basis'], f['evidence'], 'a way up or down in open country')
                continue
            add(f['b'], f['a'], f['value'], f['basis'], f['evidence'], 'a stated rise along a way')
        elif f['kind'] == 'storey' and f.get('b') and not f['id'].startswith('rr:drop:') and abs(f['value']) > 1e-6:
            rooms = [mm[by_key[f['a']]], mm[by_key[f['b']]]]
            if any(r['terrain'] in tf.ENCLOSED for r in rooms) or any(stance(k) in tf.STOREY_STANCES for k in (f['a'], f['b'])):
                counts['a storey of something built, dug or aloft (not the land\'s)'] += 1
                continue
            upper, lower = (f['b'], f['a']) if f['value'] > 0 else (f['a'], f['b'])
            add(upper, lower, UP_LEAST[1.0], f['basis'], f['evidence'], 'a way up or down in open country')
    counts['contradicted between the two rooms (no side)'] = len(info['contradictions'])
    return sides, counts


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('--area')
    ap.add_argument('--with', dest='also', default='')
    ap.add_argument('--all', action='store_true')
    ap.add_argument('--map', default=None, help="the MMapper XML map (default: map.conf's, as tools/world_bake.py finds it)")
    ap.add_argument('--match', default=os.path.join(ROOT, 'data/world/pandora_match.json'))
    ap.add_argument('--areas', default=os.path.join(ROOT, 'data/world/pandora_areas.json'))
    ap.add_argument('--readings', default=os.path.join(ROOT, 'data/world/readings'))
    ap.add_argument('--hand', default=os.path.join(ROOT, 'data/world/relief_hand.json'))
    ap.add_argument('--least', default='order', choices=('order', 'grade'))
    ap.add_argument('--no-compared', action='store_true',
                    help="without the derived rows (terrain_facts.with_compared(): a sentence that compares the room's height with a named way)")
    ap.add_argument('--out')
    ap.add_argument('--dry', action='store_true')
    ap.add_argument('--report', action='store_true')
    a = ap.parse_args(argv)
    if not a.area and not a.all:
        ap.error('name an area with --area=<name>, or --all')
    if not a.dry and not a.out:
        ap.error('--out=FILE (or --dry)')
    with open(a.match, encoding='utf-8') as handle:
        match = json.load(handle)
    with open(a.areas, encoding='utf-8') as handle:
        configs = {c['name']: c for c in json.load(handle)['areas']}
    if not a.map:
        from bake import world_bake
        a.map = world_bake.default_map()
    mm = pandora_survey.load_mmapper(a.map)
    keys = room_keys.overlay_keys(mm)
    readings = tf.load_readings(mm, a.readings)
    compared = {'added': []}
    if not a.no_compared:
        readings, compared = tf.with_compared(mm, readings)
        print('derived rows (a sentence comparing the room with a named way): %d in %d rooms map-wide; %d the reader has quoted the same way, %d left to the reader\'s quoted row that says the other way'
              % (len(compared['added']), len({row['room'] for row in compared['added']}), compared['agreed'], len(compared['against'])))
        if a.report:
            for row in compared['added']:
                print('  %s %s (%s): %s %s [%s; the reader had %s] "%s"' % (
                    row['room'], mm[row['room']]['name'], keys[row['room']], row['way'], row['mark'], row['rule'],
                    ', '.join(row['had']) or 'no row', row['sentence']))
    hand = {}
    if a.hand and os.path.exists(a.hand):
        with open(a.hand, encoding='utf-8') as handle:
            hand = json.load(handle).get('areas', {})
    names = [a.area] + [n for n in a.also.split(',') if n] if a.area else \
        [n for n, c in configs.items() if c.get('kind', 'surface') == 'surface' and n in match['areas']]
    out = {'schema': 1, 'generated_by': 'tools/relief_reading_sides.py', 'least': a.least,
           'about': 'GENERATED from the stored room readings (never edited by hand): what they state of a way\'s rise or '
                    'fall, as sides for tools/relief_read.py --sides. The hand\'s file wins on a pair both name.',
           'map': {'sha1': room_keys.file_hash(a.map, 'sha1')},
           'compared': [dict(row, room=keys[row['room']], name=mm[row['room']]['name']) for row in compared['added']], 'areas': {}}
    for name in names:
        entry = match['areas'].get(name)
        if entry is None:
            sys.exit('no area %r in %s' % (name, a.match))
        pairs = {frozenset((row['upper'], row['lower'])) for row in hand.get(name, {}).get('sides', [])}
        sides, counts = sides_of(entry['mask'], mm, keys, readings, name, a.least, pairs)
        out['areas'][name] = {'sides': sides, 'counts': dict(sorted(counts.items()))}
        print('%s%s: %d rooms, %d sides (%s)' % (name, ' [draft]' if configs.get(name, {}).get('draft') else '', len(entry['mask']),
                                               len(sides), '; '.join('%s %d' % kv for kv in sorted(counts.items()))))
        if a.report:
            for row in sides:
                print('  %s least %s: %s' % (row['names'], row['least'], row['why'][:150]))
    if not a.dry:
        with open(a.out, 'w', encoding='utf-8') as handle:
            json.dump(out, handle, indent=1, ensure_ascii=False)
            handle.write('\n')
    return 0


if __name__ == '__main__':
    sys.exit(main())
