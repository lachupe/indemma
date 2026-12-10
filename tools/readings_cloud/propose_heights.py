#!/usr/bin/env python3
"""What the cloud room heights' readings come to (TASK.md in data/world/readings/cloud/, "What the information is for"): the
checked readings as PROPOSALS for the desktop, never applied. Nothing the game loads is written.

    python3 tools/readings_cloud/propose_heights.py [--readings=DIR] [--out=DIR]

The map is --map=, else store_paths.map_path(). Reads readings/*.jsonl in data/world/readings/cloud/ (or --readings), checks every record
(check_heights.py: a record with a problem stops the run) and writes into proposals/ (or --out):

  ceilings.json   {"rooms": {key: {"ceiling_rise": metres, "ceiling": {"verdict", "kind": "vault|rock|none", ...},
                  "evidence": "..."}}}: `ceiling_rise` is the overlay field as the game reads it, there only where
                  it can be drawn; `ceiling` is the record behind it
  SUMMARY.md      the counts, the tallest and the lowest with their quotes, the halls whose rooms disagree, the rooms
                  for the sky rules, the rooms whose stored sky and text pull apart, and what the game cannot draw yet

**`ceiling_rise` is the knob the branch `memorials` adds** (origin/memorials at bbd0df7f; indemma-knowledge proposals/statues/
prominent-statues.md there, "The huge ones"): a room's flat overlay field, a number from 0 to 20, read in
RoomCeiling.outline_of(): how far the ceiling's middle stands over the walls' top, in metres. The walls' top (the
ceiling's edge) is about EDGE m over the floor; without the knob a room's rise is 1.0 to 1.3 m, 1.6 to 3.0 for a
cavern or a room whose words say vast, and under a room overhead no more than the storey leaves. So a rise of R
draws the ceiling's middle at about EDGE + R.

The table below is the coordinator's to tune. A told height is drawn as told up to RISE_MAX: the play camera
stands about 21 m over the floor and 29 m off, and a ceiling as high as the camera would hide the room from it, so
a hall of "a hundred feet" (30 m) is drawn 14 m over its walls (17 m in all, the rise `memorials` gave the Stone
Hall) and keeps its told height in `told_m`. A ceiling LOWER than the default (crawl, low) is not drawable yet: the knob
takes 0 to 20 and nothing presses a ceiling down. Those rooms keep their verdict and told height in `ceiling`, with
`drawable: false` and NO proposed number, and are counted in SUMMARY.md.
"""
import argparse
import collections
import glob
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.dirname(os.path.dirname(HERE)))
from bake.shared import paths as store_paths  # noqa: E402
import check_heights as ch  # noqa: E402
import find_candidates as fc  # noqa: E402

EDGE = 3.1          # the ceiling's edge over the floor (RoomCeiling.standard_edge(): just under the walls' tops)
RISE_MAX = 14.0     # the highest rise drawn: the ceiling's middle then stands at about 17 m, under the camera's 21
RISE_KNOB = (0.0, 20.0)     # what the knob accepts (OverlaySchema's "rise" on the branch memorials)
# verdict -> the rise proposed where the text gives no number; None: no entry, the rules' own ceiling stays.
RISE = {
    'crawl': None,          # not drawable yet: the verdict is kept, no number proposed
    'low': None,            # the same
    'ordinary': None,
    'high': 4.0,            # about 7 m, two storeys or so
    'very_high': 8.0,       # about 11 m, a great hall
    'out_of_sight': 14.0,   # lost in the dark: no ceiling drawn, or a far one (kind none)
    'open': None,           # no ceiling at all: the sky rules' matter, listed in SUMMARY.md
}
NOT_DRAWN = ('crawl', 'low')
SKY_OPEN = ('open', 'canopy', 'shaded', 'mist')


def kind_of(world, i, verdict):
    if verdict in ('out_of_sight', 'open'):
        return 'none'
    return 'rock' if world.mm[i]['terrain'] in ('CAVERN', 'TUNNEL') else 'vault'


def rise_of(verdict, height):
    """(rise, clamped): from the told height where there is one, else from the table."""
    if height is not None and verdict in ('high', 'very_high'):
        rise = max(height - EDGE, 0.0)
        return round(min(rise, RISE_MAX), 2), rise > RISE_MAX
    return RISE[verdict], False


def parts_of(record):
    """(rooms, part) for each group of a hall's rooms with a verdict: the record itself and its `others`."""
    keys = record['rooms'] if record['span'] == 'hall' else record['at']
    yield keys, record
    for part in record.get('others') or []:
        yield part['rooms'], part


def proposals(world, records):
    rooms = {}
    for record in records:
        for keys, part in parts_of(record):
            verdict, height = part['ceiling'], part.get('height_m')
            rise, clamped = rise_of(verdict, height)
            if rise is None and verdict != 'open' and verdict not in NOT_DRAWN:
                continue
            quotes = '; '.join('"%s"' % q['text'] for q in part.get('quotes', [])[:2])
            for key in keys:
                i = world.index[key]
                entry = {'verdict': verdict, 'kind': kind_of(world, i, verdict), 'hall': record['hall'], 'basis': part['basis']}
                if verdict == 'open':
                    entry['for'] = 'the sky rules: no ceiling'
                elif verdict in NOT_DRAWN:
                    entry['drawable'] = False
                else:
                    entry['height'] = round(EDGE + rise, 2)
                if height is not None:
                    entry['told_m'] = height
                    entry['told'] = part.get('height_words', '')
                    if clamped:
                        entry['clamped'] = True
                if 'u' in fc.rr.exit_dirs(world.mm[i]):
                    entry['room_overhead'] = True
                rooms[key] = dict({'ceiling_rise': rise} if rise is not None else {}, ceiling=entry, evidence='cloud room heights, %s (%d %s): %s %s' % (
                    record['hall'], i, world.mm[i]['name'], part['basis'], quotes))
    return rooms


def summary(world, records, rooms, found):
    lines = []
    name = lambda key: '%d %s' % (world.index[key], world.mm[world.index[key]]['name'])
    area = lambda record: fc.hall_area(world, [world.index[k] for k in record['rooms']])
    quote = lambda part: '; '.join('"%s"' % q['text'] for q in part.get('quotes', [])[:2]) or '-'
    verdicts, by_area, bases = collections.Counter(), collections.defaultdict(collections.Counter), collections.Counter()
    for record in records:
        for keys, part in parts_of(record):
            verdicts[part['ceiling']] += len(keys)
            by_area[area(record)][part['ceiling']] += len(keys)
        bases[record['basis']] += 1
    lines.append('%d halls read, %d rooms in them; %d rooms get a proposal (ceilings.json). Halls by basis: %s.' % (
        len(records), sum(len(r['rooms']) for r in records), len(rooms), ', '.join('%s %d' % kv for kv in bases.most_common())))
    lines.append('A hall of basis `none` is a word-search match that was not about the room\'s height.')
    lines += ['', '## Rooms by verdict and area', '', '| Area | ' + ' | '.join(ch.VERDICTS) + ' |', '|---|' + '---:|' * len(ch.VERDICTS)]
    for a in sorted(by_area):
        lines.append('| %s | %s |' % (a, ' | '.join(str(by_area[a][v] or '') for v in ch.VERDICTS)))
    lines.append('| **all** | %s |' % ' | '.join(str(verdicts[v] or '') for v in ch.VERDICTS))

    guess = {'crawl': 1.4, 'low': 2.2}      # only to order the lowest; no number is proposed for them

    def ranked(tall):
        rows = []
        for record in records:
            for keys, part in parts_of(record):
                rise, _ = rise_of(part['ceiling'], part.get('height_m'))
                if (rise is not None) if tall else (part['ceiling'] in NOT_DRAWN):
                    told = part.get('height_m')
                    rows.append((told if told is not None else (EDGE + rise if tall else guess[part['ceiling']]),
                                 record['hall'], name(keys[0]), len(keys), part, rise))
        return sorted(rows, key=lambda r: (-r[0] if tall else r[0], r[1]))[:20]

    for title, tall in (('The twenty tallest', True), ('The twenty lowest', False)):
        lines += ['', '## %s' % title, '', '| Hall | Room | Rooms | Verdict | Told | Proposed rise | Quote |', '|---|---|---:|---|---|---:|---|']
        for told, hall, room, count, part, rise in ranked(tall):
            lines.append('| %s | %s | %d | %s | %s | %s | %s |' % (
                hall, room, count, part['ceiling'], '%s (%.1f m)' % (part.get('height_words'), part['height_m']) if part.get('height_m') is not None else '-',
                '%.1f' % rise if rise is not None else 'none', quote(part)))
    lines += ['', '## Halls whose rooms disagree', '']
    split = [r for r in records if r.get('others')]
    for record in split:
        lines.append('- %s (%s): %s at %s; %s. Doubts: %s' % (
            record['hall'], area(record), record['ceiling'], ', '.join(name(k) for k in record['at']),
            '; '.join('%s at %s' % (p['ceiling'], ', '.join(name(k) for k in p['rooms'])) for p in record['others']),
            ' '.join(record['doubts'])))
    lines += [] if split else ['None.']
    lines += ['', '## For the sky rules', '', 'Rooms read as having no ceiling, and read rooms the word search marked SHAFT or OPEN_SKY:', '']
    sky = []
    for record in records:
        for keys, part in parts_of(record):
            for key in keys:
                classes = sorted({m['class'] for m in found.get(world.index[key], []) if m['class'] in ('SHAFT', 'OPEN_SKY')})
                if part['ceiling'] == 'open' or classes:
                    sky.append('- %s (%s, stored sky %s): read %s%s; %s' % (
                        name(key), key, world.sky_of(world.index[key]) or 'none', part['ceiling'],
                        ', marked ' + ' '.join(classes) if classes else '', quote(part)))
    lines += sky or ['None.']
    lines += ['', '## Stored sky against the text', '',
              'The stored reading says roofed or under rock and the text says open, or the reverse:', '']
    apart = []
    for record in records:
        for keys, part in parts_of(record):
            for key in keys:
                stored = world.sky_of(world.index[key])
                if part['ceiling'] == 'open' and stored in fc.ENCLOSED_SKY:
                    apart.append('- %s (%s): stored sky %s, the text says no ceiling: %s' % (name(key), key, stored, quote(part)))
                elif part['ceiling'] != 'open' and part['basis'] == 'stated' and stored in SKY_OPEN:
                    apart.append('- %s (%s): stored sky %s, the text names a ceiling (%s): %s' % (name(key), key, stored, part['ceiling'], quote(part)))
    lines += apart or ['None.']
    lines += ['', '## What the game cannot draw yet', '']
    entries = [e['ceiling'] for e in rooms.values()]
    low = [e for e in entries if e.get('drawable') is False]
    lines.append('- **A ceiling lower than the default is not drawable yet**: %d rooms (%d crawl, %d low) keep their verdict '
                 'and get no proposed number. `ceiling_rise` takes 0 to 20 m; a pressing ceiling in first person, and a '
                 'wall kit cut to it, do not exist.' % (
                     len(low), sum(1 for e in low if e['verdict'] == 'crawl'), sum(1 for e in low if e['verdict'] == 'low')))
    lines.append('- **A ceiling out of sight**: %d rooms. Proposed as the highest rise with kind `none`: the game has no '
                 '"draw no ceiling, only dark" for a roofed room.' % sum(1 for e in entries if e['verdict'] == 'out_of_sight'))
    lines.append('- **A told height over the camera\'s reach**: %d rooms drawn at the highest rise (%.0f m) and not at their '
                 'told height.' % (sum(1 for e in entries if e.get('clamped')), RISE_MAX))
    lines.append('- **A rise under a room overhead**: %d rooms with a way up, where the storey above caps the rise unless '
                 'the room over it moves.' % sum(1 for e in rooms.values() if e['ceiling'].get('room_overhead') and e.get('ceiling_rise')))
    lines.append('- **No ceiling over a roofed room**: %d rooms read `open`; the sky rules decide, not a rise.' % verdicts['open'])
    widths = [(r['hall'], name(r['rooms'][0]), r['width']) for r in records if r.get('width')]
    lines += ['', '## Widths the text states', '']
    lines += ['- %s (%s): %s' % w for w in widths] or ['None.']
    doubts = [(r['hall'], d) for r in records for d in r['doubts']]
    lines += ['', '## Doubts', ''] + (['- %s: %s' % d for d in doubts] or ['None.'])
    return '\n'.join(lines) + '\n'


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('--map', default=store_paths.map_path())
    ap.add_argument('--readings', default=fc.READINGS)
    ap.add_argument('--out', default=os.path.join(ROOT, 'data', 'world', 'readings'), help='where ceilings.json is written')
    ap.add_argument('--summary', default=os.path.join(store_paths.reports('readings-cloud', create=False), 'room-heights-SUMMARY.md'))
    a = ap.parse_args(argv)
    if not a.map:
        ap.error('--map, or a map in the store')
    paths = sorted(glob.glob(os.path.join(a.readings, '*.jsonl')))
    world = fc.World(a.map)
    _, stats = fc.build(world)
    problems, count = ch.check_files(world, stats['halls'], paths)
    if problems:
        for p in problems:
            print(p)
        print('%d problems: nothing written. Mend the readings first.' % len(problems))
        return 1
    records = [record for _, _, record, _ in ch.records_of(paths)]
    rooms = proposals(world, records)
    os.makedirs(a.out, exist_ok=True)
    head = {'_comment': 'PROPOSALS of the cloud room heights, not applied and loaded by nothing. `ceiling_rise` is metres '
                        'of the ceiling\'s middle over the walls\' top (about %.1f m), the overlay field of the branch '
                        'memorials (0 to 20); `drawable: false` is a ceiling lower than the default, which nothing draws '
                        'yet: no number is proposed. See propose_heights.py and TASK.md.' % EDGE,
            'table': RISE, 'edge': EDGE, 'rise_max': RISE_MAX, 'halls': count, 'rooms': {k: rooms[k] for k in sorted(rooms)}}
    with open(os.path.join(a.out, 'ceilings.json'), 'w', encoding='utf-8') as handle:
        json.dump(head, handle, ensure_ascii=False, indent=1)
        handle.write('\n')
    os.makedirs(os.path.dirname(a.summary), exist_ok=True)
    with open(a.summary, 'w', encoding='utf-8') as handle:
        handle.write(summary(world, records, rooms, stats['found']))
    print('%d halls, %d rooms with a proposal: %s' % (count, len(rooms), a.out))
    return 0


if __name__ == '__main__':
    sys.exit(main())
