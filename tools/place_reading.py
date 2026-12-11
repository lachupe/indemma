#!/usr/bin/env python3
"""The place reading (docs/tasks/place-readings/DESIGN.md): one reader reads ALL the rooms of one of the client's
local spaces together and says what the place is, each room's setting (under the sky on a slope, under rock,
indoors ...), how every way up or down runs (straight over, or along the ground towards a side) and where the place
opens to the outside. This tool does the mechanical parts round the reading, never the reading itself:

  prepare  writes ONE text file a reader opens: the prompt (data/world/readings/place_prompt.md), the lore card of
           each area the place's rooms lie in, and the place's bundle, a JSON object: the space as the client's rules
           found it (data/overlays/found.json), the rooms outside that lead in, and every room with its text, flags
           and exits (tools/room_reading.py's record), the stored reading of the single room where there is one
           (data/world/readings/*.jsonl.gz) and where MMapper and the Pandora map draw it. Prints the bundle's size.
  check    (--partial: a reading still being written, its rooms some of the bundle's in its order; only what is written is
           held, and what is missing is no problem. For a large place written in sittings; `store` refuses it.)
           checks a reading against the map and the bundle: one row for every room and none for another, the
           vocabulary, every quote a verbatim substring of its room's text (whitespace folded), the sun flag (a
           SUNDEATH room is under the sky, a NO_SUNDEATH room is not on open ground), every `ways` row an exit that
           exists and none for a RANDOM exit, a row for every way up or down inside, every way out among `openings`.
  store    checks, then writes data/world/readings/places/<place>.json: the reading stamped with the prompt's
           version, the bundle's hash, the reader and the day.
  restamp  each stored reading's `bundle_hash` brought to what its place's bundle is now, where the reading still
           checks (--list: say only; --found=FILE: against another found layer, as tools/place_readings_land.sh does
           with a dry run's). A bundle carries what the rules find, so a landed batch changes some hashes.
  derive   what a program takes from a stored reading. (a) the layout: `place.runs` rows for tools/pandora_place.py,
           one for every way up or down the reading says runs `along` the ground, with its bearing; (b) the drawing:
           an overlay layer with each room's `sky` and `masonry` as the reading says them, only where a dump of the
           client's layout (--today, as tools' space_dump writes) says the client draws another sky today, or for
           every room without one. Writes --out (JSON: {"runs": [...], "layer": {...}, "table": [...]}).
  propose  the place as the reading proposes it, in ONE layer for a capture or a test: the placer's layer for it
           (--fixture: the draft's, or the variant made with `tools/pandora_place.py --place=...`) with the reading's
           `sky` and `masonry` lines laid into its rooms.
  place    the placer's layer for a place, with the reading's ways along the ground (`place.runs`, rule 14) or, with
           --no-runs, without them: tools/pandora_place.py's build() on the place's Pandora area where it has one
           (data/world/pandora_areas.json: its `place` with `heights` taken away and the reading's rows as `runs`),
           and for a place that is no area on one made up for the run from the found layer: the space's rooms and
           the way in the client anchors it at, `pieces: beside`, `lines: none`. --hand=FILE lays a JSON object over
           that `place` as the placer's --place does (a null takes a field away): a hand's `moves`, `rooms` or
           bearing. A refusal of the placer (a row whose rooms would stand in others, a way with no side) is
           printed and nothing is written: it is the proposal's answer for that place. Never the shipped layer.
  draft    every stored reading's lines of drawing in ONE draft layer (data/overlays/drafts/place-readings.json: nothing
           loads it): `derive`'s layer for each place, with --today (a dump of all of them: tools/place_reading_today.gd).
  plan     every space of the found layer with its rooms and its bundle's size: what reading them all would cost.

Usage:
  python3 tools/place_reading.py prepare --space=cave:mume:12206087 --place=angmar-mound --out=FILE [--json=FILE]
  python3 tools/place_reading.py check --space=cave:mume:12206087 READING.json
  python3 tools/place_reading.py store --space=cave:mume:12206087 --place=angmar-mound --reader=NAME READING.json
  python3 tools/place_reading.py derive --place=angmar-mound [--today=DUMP.json] --out=FILE
  python3 tools/place_reading.py propose --place=angmar-mound --fixture=tests/fixtures/pandora_angmar-mound.json [--today=DUMP.json] --out=FILE
  python3 tools/place_reading.py place --place=mine-entrance-6255226 [--no-runs] [--hand=FILE] --out=FILE
  python3 tools/place_reading.py draft --today=DUMP.json [--out=data/overlays/drafts/place-readings.json]
  python3 tools/place_reading.py plan [--mask=misty-block] [--min-rooms=2]
  options: --map= (else $(tools/store_paths.py map), MUME_MAP first) --found=data/overlays/found.json --match=data/world/pandora_match.json
           --readings=data/world/readings

Keys are the overlay's (docs/current/map-layout.md, "The grid and the catalogue"). The flags are hard facts and win over any reading.
"""
import argparse
import collections
import datetime
import hashlib
import json
import os
import re
import sys

sys.path[:0] = [os.path.dirname(os.path.dirname(os.path.abspath(__file__))), os.path.dirname(os.path.abspath(__file__))]  # the project (the package bake), then tools/
from bake.inputs import overlay_layer  # noqa: E402
from bake.inputs import room_reading as rr  # noqa: E402
import space_ids  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402  (the default map, S1)
from bake.shared import vocab  # noqa: E402

ROOT = store_paths.ROOT
READINGS = os.path.join(ROOT, 'data', 'world', 'readings')
PLACES = os.path.join(READINGS, 'places')
PROMPT_FILE = os.path.join(READINGS, 'place_prompt.md')
SETTINGS = ('outdoor_slope', 'outdoor_level', 'ravine', 'pit', 'under_rock', 'indoors', 'water')
OPEN_GROUND = ('outdoor_slope', 'outdoor_level')            # never a NO_SUNDEATH room's
UNDER_SKY = ('outdoor_slope', 'outdoor_level', 'ravine', 'pit', 'water')
MADE = ('natural', 'hewn', 'built')
RUNS = ('over', 'along', 'fall')
RISES = ('step', 'storey', 'deep')
BEARING_BY = ('text', 'passage', 'map', '')
ARRANGEMENTS = ('single', 'stacked', 'terraces', 'serpentine', 'mixed')
BASES = ('stated', 'implied', 'context', 'guess')
COMPASS = ('north', 'east', 'south', 'west')
SIX = COMPASS + ('up', 'down')
# What the client's overlay can say of a room (OverlaySchema.SKY_NAMES, MASONRY) for each setting and making.
SKY = {'outdoor_slope': 'open', 'outdoor_level': 'open', 'ravine': 'open', 'pit': 'open', 'water': 'open',
       'under_rock': 'underground', 'indoors': 'roofed'}
MASONRY = {'natural': 'natural', 'hewn': 'worked', 'built': 'worked'}
# A way's rise in the client's units (a storey is 4.6, Grid.LEVEL_HEIGHT): what `derive` offers where no map gives a height.
RISE_UNITS = {'step': 2.3, 'storey': 4.6, 'deep': 9.2}
CHARS_PER_TOKEN = 3.6       # an estimate for English prose inside JSON; no tokenizer is run


def prompt_version(path=PROMPT_FILE):
    with open(path, encoding='utf-8') as handle:
        found = re.search(r'\((pr-\d+)\)', handle.readline())
    if not found:
        raise SystemExit('%s: no version (pr-N) in its first line' % path)
    return found.group(1)


def prompt_text(path=PROMPT_FILE):
    """The prompt as a reader gets it: what follows the first `---` line."""
    with open(path, encoding='utf-8') as handle:
        text = handle.read()
    return text.split('\n---\n', 1)[1].strip() if '\n---\n' in text else text.strip()


def fold(text):
    return ' '.join((text or '').split())


# --- The place ----------------------------------------------------------------------------------------------

def space_rooms(found, space, index):
    """The rooms the space itself holds, as map ids: those its entry lists as its `own` where a smaller space inside
    it holds others (the goblin caves under the slopes), else the bake section's list less what a space nested in it
    holds."""
    entry = found.get('spaces', {}).get(space)
    listed = found.get('bake', {}).get('spaces', {}).get(space)
    if entry is None or (listed is None and not isinstance(entry.get('rooms'), list)):
        raise SystemExit('%s: no such space in the found layer' % space)
    if isinstance(entry.get('own'), list):
        return [index[k] for k in entry['own'] if k in index]
    if listed is None:
        # The rules still find the place, but a hand space draws its rooms (the arrow fixes of S-2 step 2, 2026-10-11:
        # an instance or a slot miniature taking a found house, tower or cave whole), so the bake has no row of its
        # own: the place is the rooms the rules find for it. A place a hand turned down (spaces.json `rejected`: MAPEDIT.62,
        # MAPEDIT.63, laid on the map) has no row either; it was read whole while the bake drew it, the places the rules
        # nest in it with it (Deep in a Thicket's tunnels, the Forest of Cobwebs' hatchery, the Stagnant Swamp's caves),
        # so the place keeps the rooms of the spaces nested in it too, after its own.
        nested = []
        for other, row in found['spaces'].items():
            up, seen = row.get('parent', ''), {other}
            while up and up not in seen:
                if up == space:
                    nested += [k for k in row.get('rooms', []) if k not in nested]
                seen.add(up)
                up = found['spaces'].get(up, {}).get('parent', '')
        own = [k for k in entry['rooms'] if k not in nested] + [k for k in nested if k not in entry['rooms']]
        return [index[k] for k in own if k in index]
    held = set()
    for other, row in found['bake']['spaces'].items():
        up, seen = found['spaces'].get(other, {}).get('parent', ''), {other}
        while up and up not in seen:
            if up == space:
                held |= {int(r) for r in row.get('rooms', [])}
            seen.add(up)
            up = found['spaces'].get(up, {}).get('parent', '')
    return [int(r) for r in listed['rooms'] if int(r) not in held]


def walk_order(mm, members, entrance):
    """The rooms as a walker meets them: breadth-first from the room the place is entered by, the rest by id."""
    inside, order, seen = set(members), [], set()
    for start in [entrance] + sorted(members):
        if start not in inside or start in seen:
            continue
        queue = [start]
        seen.add(start)
        while queue:
            room = queue.pop(0)
            order.append(room)
            for d in rr.exit_dirs(mm[room]):
                for target in mm[room]['exs'][d]:
                    if target in inside and target not in seen:
                        seen.add(target)
                        queue.append(target)
    return order


def stored_of(readings_dir):
    """{key: the stored reading of that single room} (data/world/readings/*.jsonl.gz)."""
    out = {}
    if readings_dir and os.path.isdir(readings_dir):
        for _, _, line in rr.read_lines([readings_dir]):
            try:
                row = json.loads(line)
            except ValueError:
                continue
            if isinstance(row, dict) and row.get('key'):
                out[row['key']] = row
    return out


def lean_reading(row):
    """What the reader of a single room wrote that bears on the place: a second opinion, kept short."""
    verdicts = row.get('verdicts') or {}
    out = {'summary': row.get('summary', '')}
    for name in ('sky', 'stance', 'elevation', 'landform', 'indoors'):
        value = verdicts.get(name)
        if isinstance(value, list) and value:
            out[name] = value[:2]
    if row.get('rises'):
        out['rises'] = [r[:3] for r in row['rises'] if isinstance(r, list)]
    return out


def way_in(entry, members, index, keys, mm):
    """A found space's way in, {room, side, to} by keys, schema 3 or 4 (space_ids.anchor_of(): a schema-4 space's room
    inside from the map, as the game takes it)."""
    return space_ids.anchor_of(entry, members, index.get, keys.get, lambda i: tuple(mm[i]['at']),
                               lambda i, d: [t for t in mm[i]['exs'].get(rr.DIRS.get(d, d), []) if t in mm] if i in mm else [])


def bundle(mm, keys, index, found, match, stored, space, place=''):
    """The place as a reader gets it."""
    members = space_rooms(found, space, index)
    inside = set(members)
    entry = found['spaces'][space]
    anchor = index.get(way_in(entry, members, index, keys, mm).get('to', ''))
    entrance = anchor if anchor in inside else members[0]
    rooms = []
    for i in walk_order(mm, members, entrance):
        full = rr.record(mm, keys, i)
        row = {k: full[k] for k in ('key', 'name', 'area', 'terrain', 'description', 'contents', 'note') if full.get(k)}
        flags = {k: v for k, v in (full.get('flags') or {}).items() if k in ('light', 'sundeath')}
        if flags:
            row['flags'] = flags
        if full.get('deathtrap'):
            row['deathtrap'] = True
        exits = {}
        for direction, e in full['exits'].items():
            targets = [t for t in mm[i]['exs'][rr.DIRS[direction]] if t in mm]
            out = {k: e[k] for k in ('to', 'to_name', 'to_terrain', 'back', 'flags', 'door_flags', 'door', 'also_to', 'to_deathtrap') if k in e}
            if targets and min(targets) not in inside:
                out['outside'] = True
                out['to_head'] = fold(mm[min(targets)]['desc'])[:200]
            exits[direction] = out
        row['exits'] = exits
        if keys[i] in stored:
            row['reading'] = lean_reading(stored[keys[i]])
        where = {'mm': list(mm[i]['at'])}
        pair = match.get('rooms', {}).get(keys[i])
        if pair and pair.get('conf') == 'high':
            where['pandora'] = list(pair['pd_at'])
        row['map'] = where
        rooms.append(row)
    entered, seen = [], set()
    for i, room in mm.items():
        if i in inside:
            continue
        for d in rr.exit_dirs(room):
            for target in room['exs'][d]:
                if target in inside and (i, target) not in seen:
                    seen.add((i, target))
                    entered.append({'key': keys[i], 'name': room['name'], 'terrain': room['terrain'], 'exit': rr.WORD[d],
                                    'into': keys[target], 'sun': room['flags'].get('sundeath', ''),
                                    'head': fold(room['desc'])[:320]})
    entered.sort(key=lambda r: (r['into'], r['key']))
    # A schema-4 space's way up or down is its front's direction (schema 3 stored it as `way`).
    side = str(way_in(entry, members, index, keys, mm).get('side', ''))
    said = dict(entry, way=entry.get('way', side if side in ('up', 'down') else ''))
    return {'place': place or space, 'space': space,
            'found': {k: said[k] for k in ('kind', 'name', 'evidence', 'skies', 'notes', 'way') if said.get(k)},
            'entered': entered, 'rooms': rooms}


def bundle_hash(data):
    """A hash of the place's own facts as a reader is given them (what the rules found, the rooms outside that lead
    in, and each room's text, flags, exits and maps): a reading is stale when it changes. The stored reading of a
    single room (`reading`, a second opinion) is left out: the room readings grew from 13,234 stored rows to 29,937
    between 2026-10-02 and 2026-10-07 without a word of any room changing, and a place read before its rooms had one
    is not stale for it."""
    facts = dict(data, rooms=[{k: v for k, v in row.items() if k != 'reading'} for row in data['rooms']])
    return hashlib.sha256(json.dumps(facts, sort_keys=True, ensure_ascii=False).encode('utf-8')).hexdigest()[:12]


def bundle_text(prompt, cards, data):
    lines = [prompt, '', '---', '']
    for area, card in cards:
        lines += ['## Lore card: %s' % (area or 'no area'), '',
                  card or '(No lore card was written for this area.)', '']
    lines += ['---', '', '## The place: %s (%d rooms)' % (data['place'], len(data['rooms'])), '',
              'Write ONE JSON object for this place, as the prompt says.', '',
              json.dumps(data, ensure_ascii=False, indent=1)]
    return '\n'.join(lines) + '\n'


def cards_of(data, lore_dir):
    areas = [a for a, _ in collections.Counter(r.get('area', '') for r in data['rooms']).most_common()]
    return [(area, rr.lore_card(area, lore_dir)) for area in areas]


def tokens(chars):
    return int(round(chars / CHARS_PER_TOKEN))


# --- The check ----------------------------------------------------------------------------------------------

def room_text(row):
    return fold(' '.join([row.get('name', ''), row.get('description', ''), row.get('contents', ''), row.get('note', '')]
                         + [e.get('door', '') for e in row.get('exits', {}).values()]))


REFERENCE = ('flag:', 'terrain:', 'near:', 'map:', 'exit:')


def quote_problem(basis, quote, texts):
    """'' or what is wrong with a row's basis and quote; `texts` the folded texts a quote may come from."""
    if basis not in BASES:
        return 'basis %r' % (basis,)
    quote = fold(quote)
    if basis in ('stated', 'implied'):
        if len(quote.split()) < 2:
            return 'a %s row needs a quote' % basis
        if not any(quote in text for text in texts):
            return 'the quote %r is not in the room\'s text' % quote
    elif basis == 'context' and quote and not quote.startswith(REFERENCE):
        return 'a context row takes a reference (flag:, terrain:, near:, map:, exit:), not %r' % quote
    return ''


def check(data, reading, partial=False):
    """The problems of a reading against its bundle: [] for none. `partial` is for a reading still being written, a
    large place's in sittings: the rooms written so far are rooms of the bundle in its order (the first of them, or
    one part of a place cut by connection), every row there is (a room, a way, an opening) is checked as in a whole
    reading, and what is not written yet is no problem: the other rooms, a way or an opening of a room not written, and `summary`, `kind`, `ways`,
    `levels`, `openings` and `doubts` where they are absent. `store` never checks so."""
    problems = []
    if partial:
        reading = dict({'ways': []}, **reading)
        written = [row.get('key') for row in reading.get('rooms', [])]
    # A room the map has no name for (a deathtrap nobody walked back from) is in the bundle without one: its name is ''.
    by_key = {row['key']: dict(row, name=row.get('name', '')) for row in data['rooms']}
    text = {key: room_text(row) for key, row in by_key.items()}
    for field in ('summary', 'kind', 'rooms', 'ways', 'levels', 'openings', 'doubts'):
        if field not in reading and (field == 'rooms' or not partial):
            problems.append('no `%s`' % field)
    if problems:
        return problems
    if 'summary' in reading and not 1 <= len(re.findall(r'[.!?](?:\s|$)', reading['summary'])) <= 4:
        problems.append('summary: two or three sentences')
    seen = []
    for row in reading['rooms']:
        key = row.get('key')
        if key not in by_key:
            problems.append('rooms: %r is no room of the place' % (key,))
            continue
        seen.append(key)
        name = by_key[key]['name']
        if row.get('name') != name:
            problems.append('%s: the name is %r' % (key, name))
        if row.get('setting') not in SETTINGS:
            problems.append('%s %s: setting %r' % (key, name, row.get('setting')))
        if row.get('made') not in MADE:
            problems.append('%s %s: made %r' % (key, name, row.get('made')))
        if not isinstance(row.get('level'), int) or isinstance(row.get('level'), bool):
            problems.append('%s %s: level is an integer' % (key, name))
        wrong = quote_problem(row.get('basis'), row.get('quote', ''), [text[key]])
        if wrong:
            problems.append('%s %s: %s' % (key, name, wrong))
        sun = by_key[key].get('flags', {}).get('sundeath', '')
        if sun == 'SUNDEATH' and row.get('setting') not in UNDER_SKY:
            problems.append('%s %s: the sun reaches it (SUNDEATH), so it is under the sky, not %s' % (key, name, row.get('setting')))
        if sun == 'NO_SUNDEATH' and row.get('setting') in OPEN_GROUND:
            problems.append('%s %s: the sun does not reach it (NO_SUNDEATH), so it is not %s' % (key, name, row.get('setting')))
    if partial:
        if seen != [row['key'] for row in data['rooms'] if row['key'] in set(seen)] or len(seen) != len(written):
            problems.append('rooms: the rows written are rooms of the bundle, each once, in its order')
    elif seen != [row['key'] for row in data['rooms']]:
        missing = [k for k in by_key if k not in seen]
        problems.append('rooms: one row for every room, in the bundle\'s order%s' % ('; missing %s' % ', '.join(missing) if missing else ''))
    levels = {row['key']: row.get('level') for row in reading['rooms'] if row.get('key') in by_key}
    said = set()
    for row in reading['ways']:
        a, d, b = row.get('from'), row.get('exit'), row.get('to')
        where = 'ways %s %s' % (by_key.get(a, {}).get('name', a), d)
        exit_ = by_key.get(a, {}).get('exits', {}).get(d)
        if exit_ is None or exit_.get('to') != b or b not in by_key:
            problems.append('%s: no such exit inside the place' % where)
            continue
        if partial and not (a in seen and b in seen):
            problems.append('%s: a way is written once both its rooms are' % where)
            continue
        if 'RANDOM' in exit_.get('flags', ()):
            problems.append('%s: a RANDOM exit takes no row' % where)
        said.add(frozenset((a, b)))
        if row.get('run') not in RUNS:
            problems.append('%s: run %r' % (where, row.get('run')))
        if row.get('rise') not in RISES:
            problems.append('%s: rise %r' % (where, row.get('rise')))
        bearing, by = row.get('bearing', ''), row.get('bearing_by', '')
        if row.get('run') == 'along' and bearing not in COMPASS + ('',):
            problems.append('%s: bearing %r' % (where, bearing))
        if row.get('run') != 'along' and bearing:
            problems.append('%s: only a way `along` has a bearing' % where)
        if row.get('run') == 'along' and d in COMPASS and bearing != d:
            problems.append('%s: a compass exit runs along its own side' % where)
        if by not in BEARING_BY or bool(by) != bool(bearing):
            problems.append('%s: bearing_by is one of %s, and said exactly where a bearing is' % (where, ', '.join(BEARING_BY[:-1])))
        if by == 'map' and d in ('up', 'down'):
            ax, ay = by_key[a]['map']['mm'][:2]
            bx, by_ = by_key[b]['map']['mm'][:2]
            side = {(0, 1): 'north', (1, 0): 'east', (0, -1): 'south', (-1, 0): 'west'}.get((bx - ax, by_ - ay))
            if side != bearing:
                problems.append("%s: MMapper's sheet draws %s %s, not %s" % (where, by_key[b]['name'], side or 'not beside it', bearing))
        wrong = quote_problem(row.get('basis'), row.get('quote', ''), [text[a], text[b]])
        if wrong:
            problems.append('%s: %s' % (where, wrong))
        if d in ('up', 'down') and isinstance(levels.get(a), int) and isinstance(levels.get(b), int):
            climbs = (levels[b] - levels[a]) * (1 if d == 'up' else -1)
            if climbs < 0 or (climbs == 0 and row.get('rise') != 'step'):
                problems.append('%s: the levels (%d to %d) do not go the way of the exit' % (where, levels[a], levels[b]))
    for key, row in by_key.items():
        for d, exit_ in row['exits'].items():
            if partial and not (key in seen and exit_.get('to') in seen):
                continue
            if d in ('up', 'down') and exit_.get('to') in by_key and 'RANDOM' not in exit_.get('flags', ()) \
                    and frozenset((key, exit_['to'])) not in said:
                problems.append('ways: no row for the way %s from %s to %s' % (d, row['name'], exit_.get('to_name')))
    said_levels = reading.get('levels', {})
    arrangement = said_levels.get('arrangement')
    if arrangement not in ARRANGEMENTS and 'levels' in reading:
        problems.append('levels: arrangement %r' % (arrangement,))
    if said_levels.get('direction', '') not in COMPASS + ('',):
        problems.append('levels: direction %r' % (said_levels.get('direction'),))
    for quote in said_levels.get('evidence', []):
        if not quote.startswith(REFERENCE) and not any(fold(quote) in t for t in text.values()):
            problems.append('levels: the quote %r is in no room\'s text' % quote)
    outs = {(key, d) for key, row in by_key.items() for d, e in row['exits'].items() if e.get('outside')}
    led_to = {e.get('to') for row in by_key.values() for e in row['exits'].values() if e.get('outside')}
    one_way = {(row['into'], row['name']) for row in data.get('entered', []) if row['key'] not in led_to}
    if partial:
        # An opening is owed for a room that is written, once there is a list of them at all.
        outs = {(key, d) for key, d in outs if key in seen and 'openings' in reading}
        one_way = {(key, name) for key, name in one_way if key in seen and 'openings' in reading}
    openings = reading.get('openings', [])
    named = {(row.get('room'), row.get('exit')) for row in openings if row.get('exit')}
    named_in = {(row.get('room'), row.get('to')) for row in openings if not row.get('exit')}
    for key, d in sorted(outs - named):
        problems.append('openings: the way %s out of %s is missing' % (d, by_key[key]['name']))
    for key, d in sorted(named - outs, key=str):
        problems.append('openings: %s %s leads to no room outside' % (by_key.get(key, {}).get('name', key), d))
    for key, name in sorted(one_way - named_in):
        problems.append('openings: the way in from %s into %s, which has no way back, is missing' % (name, by_key[key]['name']))
    for key, name in sorted(named_in - one_way, key=str):
        problems.append('openings: no one-way entry from %s into %s' % (name, by_key.get(key, {}).get('name', key)))
    if not isinstance(reading.get('doubts', []), list):
        problems.append('doubts: a list')
    return problems


# --- What a program takes from a reading ----------------------------------------------------------------------

SHORT = vocab.letters()


def runs_of(reading):
    """(a) The layout: a `place.runs` row for every way up or down the reading says runs along the ground
    (tools/pandora_place.py, rule 14). Written from the lower room; a bearing the reading leaves open is left out,
    and the placer then takes the side MMapper draws the far room on."""
    rows = []
    for way in reading['ways']:
        if way['run'] != 'along' or way['exit'] not in ('up', 'down'):
            continue
        row = {'from': way['from'], 'exit': SHORT[way['exit']], 'to': way['to']}
        if way.get('bearing') and way.get('bearing_by') != 'map':
            row['bearing'] = SHORT[way['bearing']]      # a bearing only the map gives is the placer's to take from the sheet
        if way['rise'] == 'step' and way['basis'] in ('stated', 'implied'):
            row['rise'] = RISE_UNITS['step']            # the text's hop or dais, over a storey a map draws; else the map's height is kept
        row['reads'] = {'rise': way['rise'], 'bearing': way.get('bearing', ''), 'bearing_by': way.get('bearing_by', '')}
        row['why'] = ('%s: %s' % (way['basis'], way.get('quote', ''))).strip(': ')
        rows.append(row)
    return rows


def layer_of(reading, today=None):
    """(b) The drawing: the overlay entries that state each room's sky and masonry as the reading has them, and the
    table of every room: (key, name, the sky today, the reading's sky, the masonry, whether a line is written).
    `today` {key: sky} is the client's own answer (a dump of its layout): with it only the rooms the client draws
    under another sky get a `sky`; without it every room does. `masonry` "worked" is written for a room under rock
    that the reading says was hewn or built; natural rock is what the client draws unsaid."""
    rooms, table = {}, []
    for row in reading['rooms']:
        sky = SKY[row['setting']]
        entry = {}
        was = (today or {}).get(row['key'])
        if was != sky:
            entry['sky'] = sky
        if row['setting'] == 'under_rock' and MASONRY[row['made']] != 'natural':
            # Natural rock is what a cave room has unsaid (CaveRule.DEFAULT_FAMILY). Under rock only: a built room
            # under a roof is as often timber (a log hut, a cabin, a stockade's hall), and what its walls are made of
            # is the materials layer's to say (readings_materials.json, TODO Y.21), not a family of rock.
            entry['masonry'] = MASONRY[row['made']]
        if entry:
            entry['note'] = 'place reading %s: %s, %s (%s%s)' % (
                reading.get('prompt', ''), row['setting'], row['made'], row['basis'], ': ' + row['quote'] if row.get('quote') else '')
            rooms[row['key']] = entry
        table.append({'key': row['key'], 'name': row['name'], 'setting': row['setting'], 'made': row['made'],
                      'sky_today': was or '', 'sky': sky, 'changes': bool(was) and was != sky})
    return rooms, table


# --- The commands -----------------------------------------------------------------------------------------------

def loaded(a):
    mm = rr.load(a.map)
    keys, index = rr.by_key(mm)
    with open(a.found, encoding='utf-8') as handle:
        found = json.load(handle)
    match = {}
    if a.match and os.path.exists(a.match):
        with open(a.match, encoding='utf-8') as handle:
            match = json.load(handle)
    return mm, keys, index, found, match


def cmd_prepare(a):
    mm, keys, index, found, match = loaded(a)
    data = bundle(mm, keys, index, found, match, stored_of(a.readings), a.space, a.place)
    text = bundle_text(prompt_text(), cards_of(data, os.path.join(a.readings, 'lore')), data)
    if a.out:
        os.makedirs(os.path.dirname(os.path.abspath(a.out)), exist_ok=True)
        with open(a.out, 'w', encoding='utf-8') as handle:
            handle.write(text)
    if a.json:
        with open(a.json, 'w', encoding='utf-8') as handle:
            json.dump(data, handle, ensure_ascii=False, indent=1)
            handle.write('\n')
    body = len(json.dumps(data, ensure_ascii=False, indent=1))
    print('%s (%s): %d rooms, %d with a stored reading; the bundle %d characters, the file %d (prompt and lore cards %d): about %d tokens in; hash %s' % (
        data['place'], a.space, len(data['rooms']), sum(1 for r in data['rooms'] if 'reading' in r), body, len(text), len(text) - body,
        tokens(len(text)), bundle_hash(data)))
    return 0


def cmd_check(a, store=False):
    mm, keys, index, found, match = loaded(a)
    data = bundle(mm, keys, index, found, match, stored_of(a.readings), a.space, a.place)
    reading = store_paths.read_json(a.reading)
    body = {k: reading[k] for k in ('summary', 'kind', 'rooms', 'ways', 'levels', 'openings', 'doubts') if k in reading}
    partial = bool(getattr(a, 'partial', False)) and not store
    problems = check(data, body, partial)
    for problem in problems:
        print('  ' + problem)
    settings = collections.Counter(row.get('setting') for row in body.get('rooms', []))
    runs = collections.Counter(row.get('run') for row in body.get('ways', []))
    out_chars = len(json.dumps(body, ensure_ascii=False))
    print('%s: %d rooms (%s); %d ways (%s); %s; %d characters out, about %d tokens; %s' % (
        data['place'], len(body.get('rooms', [])), ', '.join('%d %s' % (n, s) for s, n in settings.most_common()),
        len(body.get('ways', [])), ', '.join('%d %s' % (n, s) for s, n in runs.most_common()),
        body.get('levels', {}).get('arrangement'), out_chars, tokens(out_chars),
        'passed' if not problems else '%d problems' % len(problems)))
    if partial:
        done = len(body.get('rooms', []))
        have = {row.get('key') for row in body.get('rooms', [])}
        left = [row for row in data['rooms'] if row['key'] not in have]
        print('partial: %d of %d rooms written; %s' % (done, len(data['rooms']), 'next %s %s' % (left[0]['key'], left[0].get('name', '')) if left else
              'every room is written: check again without --partial, then store'))
    if problems or not store:
        return 1 if problems else 0
    stamped = {'prompt': prompt_version(), 'place': data['place'], 'space': a.space, 'bundle_hash': bundle_hash(data),
               'reader': a.reader, 'read_on': a.date or datetime.date.today().isoformat()}
    stamped.update(body)
    os.makedirs(a.out_dir, exist_ok=True)
    path = os.path.join(a.out_dir, '%s.json' % data['place'])
    with open(path, 'w', encoding='utf-8') as handle:
        json.dump(stamped, handle, ensure_ascii=False, indent=1)
        handle.write('\n')
    print('stored %s' % path)
    return 0


def restamp(loaded_world, places_dir, readings_dir, write):
    """Each stored reading's `bundle_hash` brought to what the place's bundle is now: (restamped, failed, same).
    A bundle carries what the rules find (the found layer's skies, notes and evidence), so applying a place's own
    lines and refreshing the found layer changes its hash though the reading still fits. A reading is restamped only
    where check() passes against today's bundle; one that fails (a room left the place) is listed with its problems
    and left as it is. Only the hash's own characters are rewritten."""
    mm, keys, index, found, match = loaded_world
    stored = stored_of(readings_dir)
    restamped, failed, same = [], [], 0
    for place, reading in stored_places(places_dir):
        try:
            data = bundle(mm, keys, index, found, match, stored, reading['space'], place)
        except (SystemExit, KeyError) as gone:       # the rules no longer find the space
            failed.append((place, ['the space %s is not found: %s' % (reading['space'], gone)]))
            continue
        now = bundle_hash(data)
        if now == reading.get('bundle_hash'):
            same += 1
            continue
        problems = check(data, {k: reading[k] for k in ('summary', 'kind', 'rooms', 'ways', 'levels', 'openings', 'doubts') if k in reading})
        if problems:
            failed.append((place, problems))
            continue
        restamped.append((place, reading.get('bundle_hash'), now))
        if write:
            path = os.path.join(places_dir, '%s.json' % place)
            with open(path, encoding='utf-8') as handle:
                text = handle.read()
            old = '"bundle_hash": "%s"' % reading.get('bundle_hash')
            if text.count(old) != 1:
                raise SystemExit('restamp: %s does not hold its hash once' % path)
            with open(path, 'w', encoding='utf-8') as handle:
                handle.write(text.replace(old, '"bundle_hash": "%s"' % now))
    return restamped, failed, same


def cmd_restamp(a):
    restamped, failed, same = restamp(loaded(a), a.out_dir, a.readings, not a.list)
    for place, was, now in restamped:
        print('%s: %s to %s' % (place, was, now))
    for place, problems in failed:
        print('FAILS %s: %s' % (place, '; '.join(problems[:3])))
    print('restamp: %d readings %s, %d fail their check and are left, %d as they were' % (
        len(restamped), 'would be restamped (--list)' if a.list else 'restamped', len(failed), same))
    return 1 if failed else 0


def cmd_derive(a):
    reading = store_paths.read_json(os.path.join(a.out_dir, '%s.json' % a.place))
    rooms, table = layer_of(reading, today_of(a.today, reading['space']))
    out = {'place': reading['place'], 'space': reading['space'], 'prompt': reading['prompt'], 'runs': runs_of(reading),
           'layer': overlay_layer.layer(None, rooms=rooms),
           'table': table}
    if a.out:
        with open(a.out, 'w', encoding='utf-8') as handle:
            json.dump(out, handle, ensure_ascii=False, indent=1)
            handle.write('\n')
    print('%s: %d runs; %d rooms get a line (%d a sky the client does not draw today)' % (
        reading['place'], len(out['runs']), len(rooms), sum(1 for row in table if row['changes'])))
    for row in out['runs']:
        print('  run: %s %s %s, bearing %s, %s' % (row['from'], row['exit'], row['to'], row.get('bearing', "(MMapper's side)"),
                                                   '%s units (the text: a step)' % row['rise'] if 'rise' in row else "the map's height (%s)" % row['reads']['rise']))
    return 0


def today_of(path, space):
    """{key: sky} as the client draws the space's rooms today, from a dump of its layout; None without one."""
    if not path:
        return None
    return {key: row['sky'] for key, row in store_paths.read_json(path)['spaces'].get(space, {}).get('rooms', {}).items()}


def cmd_propose(a):
    """A place as the reading proposes it, in ONE layer to lay over the shipped ones: the placer's layer for it (the
    draft's, or the variant `place.runs` made) with the reading's `sky` and `masonry` lines laid into its rooms."""
    reading = store_paths.read_json(os.path.join(a.out_dir, '%s.json' % a.place))
    layer = store_paths.read_json(a.fixture)
    rooms, _ = layer_of(reading, today_of(a.today, reading['space']))
    fields = [f for f in a.lines.split(',') if f]
    if any(f not in ('sky', 'masonry') for f in fields):
        raise SystemExit('propose: --lines names sky, masonry or both')
    left = []
    for key, entry in sorted(rooms.items()):
        kept = {f: entry[f] for f in fields if f in entry}
        left += ['%s %s: %s' % (key, f, entry[f]) for f in ('sky', 'masonry') if f in entry and f not in fields]
        if kept:
            layer['rooms'].setdefault(key, {}).update(dict(kept, note=entry['note']))
    rooms = {key: entry for key, entry in rooms.items() if any(f in entry for f in fields)}
    layer['_comment'] = [
        'GENERATED by tools/place_reading.py propose from %s and the place reading data/world/readings/places/%s.json (%s). Never edit by hand.' % (
            os.path.relpath(os.path.abspath(a.fixture), ROOT) if os.path.abspath(a.fixture).startswith(os.path.abspath(ROOT) + os.sep) else os.path.abspath(a.fixture),
            a.place, reading['prompt']),
        'A PROPOSAL shown beside a draft (docs/tasks/place-readings/DESIGN.md): the placer\'s layer for the place, and in its rooms the `sky` and '
        '`masonry` the reading says where the client draws another today. Nothing loads it but a capture or a test.']
    if left:
        layer['_comment'].append('Left out (--lines=%s): %s. A room\'s stated `sky` is also read by the rules that FIND the spaces '
                                 '(SpaceRules.GridSky.stated_sky()), and with it the place is found in other pieces.' % (a.lines, '; '.join(left)))
    with open(a.out, 'w', encoding='utf-8') as handle:
        json.dump(layer, handle, ensure_ascii=False, indent=1, sort_keys=True)
        handle.write('\n')
    print('%s: %s with %d rooms\' lines from the reading into %s' % (a.place, a.fixture, len(rooms), a.out))
    return 0


def cmd_place(a):
    """The placer's layer for a place as its reading has it (the head): 0 written, 1 refused."""
    import pandora_place as pp
    import pandora_spaces as ps
    reading = store_paths.read_json(os.path.join(a.out_dir, '%s.json' % a.place))
    space = reading['space']
    match, configs, mm, keys = pp.load(a)
    by_key = {k: i for i, k in keys.items()}
    found = store_paths.read_json(a.found)
    runs = [] if a.no_runs else [{k: v for k, v in row.items() if k != 'reads'} for row in runs_of(reading)]
    name = next((n for n, cfg in configs.items() if cfg.get('place', {}).get('space') == space and n in match['areas']), None)
    if name:
        cfg, area = configs[name], match['areas'][name]
        said = dict(cfg.get('place', {}))
    else:
        name, entry = reading['place'], found['spaces'][space]
        if isinstance(entry.get('own'), list):
            ids = [by_key[k] for k in entry['own'] if k in by_key]
        elif space not in found['bake']['spaces']:
            ids = space_rooms(found, space, by_key)       # a hand space draws the place's rooms (space_rooms())
        else:
            held = ps.held_rooms(found, keys).get(space, set())
            ids = [int(r) for r in found['bake']['spaces'][space]['rooms'] if int(r) not in held]
        said = {'space': space, 'pieces': 'beside', 'lines': 'none', 'rooms': 'found'}
        if entry.get('name'):
            said['name'] = entry['name']        # the space keeps the name the found layer gives it
        anchor = way_in(entry, ids, by_key, keys, mm)
        if anchor.get('room') in by_key and by_key.get(anchor.get('to')) in ids and anchor.get('side') in SHORT:
            said['anchor'] = {'room': anchor['room'], 'exit': SHORT[anchor['side']], 'to': anchor['to']}
        area = {'kind': 'local_space', 'ok': True, 'step': 2.3, 'mask': [keys[m] for m in ids], 'anchors': [], 'checks': []}
        if not any(match['rooms'].get(keys[m], {}).get('conf') == 'high' for m in ids):
            # Pandora has no room of the place (Dunland's caves): the placer has no origin and no main floor to take
            # from it, and every room is then placed from its neighbours on MMapper's sheet.
            said.update(o=[0, 0], z_ref=0)
        cfg = {'name': name}
    if runs:
        said.pop('heights', None)       # rule 14 goes without stated heights (the placer's refusal says why)
        said['runs'] = runs
    elif a.no_runs:
        said.pop('runs', None)          # also an area's own (the burned forest is one since f5df192c)
    if a.hand:
        for field, value in store_paths.read_json(a.hand).items():
            if value is None:
                said.pop(field, None)
            elif not field.startswith('_'):
                said[field] = value
    cfg = dict(cfg, place=said)
    refused = pp.refusal(name, cfg, area, True)
    try:
        if refused:
            raise SystemExit(refused)
        spaces, rooms, numbers, placement = pp.build(name, cfg, area, match, mm, keys)
    except SystemExit as error:
        print('%s: REFUSED by the placer: %s' % (a.place, error))
        return 1
    numbers['variant'] = 'place reading %s (%s)%s' % (a.place, reading['prompt'], ', a hand: %s' % os.path.basename(a.hand) if a.hand else '')
    lines = [row for row in numbers['lines'] if 'kept' not in row]
    problems = (['%d level exits inside are still drawn as a line (%s)' % (len(lines), '; '.join('%s, %s' % (row['names'], row['exit']) for row in lines[:4]))] if lines else []) \
        + (['%d pairs of rooms share a place' % len(numbers['clashes'])] if numbers['clashes'] else [])
    print('%s (%s%s): %d rooms, %d by Pandora, %d derived, storeys %d..%d, %d runs applied (%d a ledge), %d lines, %d sharing a place%s' % (
        a.place, 'the area %s' % name if name in configs else 'no area: made up from the found layer', '' if runs or a.no_runs else ', the reading has no way along the ground',
        numbers['rooms'], numbers['from_pandora'], numbers['rooms'] - numbers['from_pandora'], numbers['storey_range'][0], numbers['storey_range'][1],
        len(numbers.get('runs', [])), sum(1 for row in numbers.get('runs', []) if 'ledge' in row), len(lines), len(numbers['clashes']),
        '; the placer would write nothing: ' + '; '.join(problems) if problems else ''))
    head = {'generated_by': 'tools/place_reading.py place (tools/pandora_place.py build)', 'source': match['source'], 'sha1': match['sha1'], 'map': match['map']}
    layer = pp.assemble(None, name, spaces, rooms, numbers, head)
    layer['_comment'] = ['GENERATED by tools/place_reading.py place for the place reading %s (%s)%s. A PROPOSAL: nothing loads it.' % (
        a.place, reading['prompt'], ' without its runs' if a.no_runs else '')] + (['The placer would refuse to write it: ' + '; '.join(problems)] if problems else [])
    if a.out:
        with open(a.out, 'w', encoding='utf-8') as handle:
            json.dump(layer, handle, ensure_ascii=False, indent=1, sort_keys=True)
            handle.write('\n')
    return 2 if problems else 0


def stored_places(folder=PLACES):
    """[(place, the stored reading)] of every reading in the store, by name."""
    return [(name[:-5], store_paths.read_json(os.path.join(folder, name))) for name in sorted(os.listdir(folder))
            if name.endswith('.json') and not name.endswith('.place.json')]


def cmd_draft(a):
    """Every stored reading's lines of drawing in one draft layer."""
    rooms, skies, places = {}, [], 0
    dump = store_paths.read_json(a.today)
    for place, reading in stored_places(a.out_dir):
        today = today_of(a.today, reading['space'])
        if not today:
            raise SystemExit('draft: %s has no rooms of %s (%s): every room would get a sky line' % (a.today, place, reading['space']))
        lines, _ = layer_of(reading, today)
        places += 1
        for key, entry in lines.items():
            if key in rooms:
                raise SystemExit('draft: %s is a room of two readings' % key)
            rooms[key] = entry
            if 'sky' in entry:
                skies.append(key)
    out = a.out or os.path.join(ROOT, 'data', 'overlays', 'drafts', 'place-readings.json')
    layer = overlay_layer.layer(comment=[
        'GENERATED from the %d place readings data/world/readings/places/*.json by tools/place_reading.py draft (--today: a dump of the '
        "client's layout and skies with the shipped layers, tools/place_reading_today.gd, map %s), all places' lines in one file. A DRAFT: "
        'nothing loads it (docs/tasks/place-readings/DESIGN.md, RESULTS.md).' % (places, os.path.basename(str(dump.get('map', '')))),
        'Each room: `sky` where the reading puts another sky over it than the client draws today, `masonry` "worked" where it is under rock '
        'and the reading says hewn or built, and a `note` with the reading\'s basis and quote.',
        'The %d `sky` lines are NOT to be applied as they are: the rules that find spaces read a stated sky (SpaceRules.GridSky.stated_sky()), '
        'and with it a place may be found in other pieces or not at all. Each wants the found layer\'s own run and review.' % len(skies)],
        rooms=rooms)
    with open(out, 'w', encoding='utf-8') as handle:
        json.dump(layer, handle, ensure_ascii=False, indent=1, sort_keys=True)
        handle.write('\n')
    print('%d places, %d rooms with a line (%d a sky, %d worked stone) into %s' % (
        places, len(rooms), len(skies), sum(1 for entry in rooms.values() if 'masonry' in entry), out))
    return 0


def cmd_plan(a):
    mm, keys, index, found, match = loaded(a)
    stored = stored_of(a.readings)
    mask = None
    if a.mask:
        mask = {index[k] for k in match['areas'][a.mask]['mask'] if k in index}
    head = len(prompt_text())
    rows = []
    for space in sorted(found['bake']['spaces']):
        try:
            members = space_rooms(found, space, index)
        except SystemExit:
            continue
        if len(members) < a.min_rooms or (mask is not None and not any(m in mask for m in members)):
            continue
        data = bundle(mm, keys, index, found, match, stored, space)
        cards = sum(len(card) for _, card in cards_of(data, os.path.join(a.readings, 'lore')))
        rows.append((space, len(members), len(json.dumps(data, ensure_ascii=False, indent=1)), cards))
    total_rooms = sum(r[1] for r in rows)
    chars = sum(r[2] + r[3] + head for r in rows)
    if a.list:
        for space, rooms, body, cards in rows:
            print('%-28s %4d rooms %7d characters' % (space, rooms, body + cards + head))
    print('%d spaces, %d rooms: %d characters in (%d the prompt each), about %d tokens in; the largest %d rooms' % (
        len(rows), total_rooms, chars, head, tokens(chars), max([r[1] for r in rows] or [0])))
    return 0


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('command', choices=('prepare', 'check', 'store', 'derive', 'propose', 'place', 'draft', 'plan', 'restamp'))
    ap.add_argument('--areas', default=os.path.join(ROOT, 'data', 'world', 'pandora_areas.json'), help='place: the Pandora areas')
    ap.add_argument('--no-runs', action='store_true', help="place: the placer's layer without the reading's ways along the ground")
    ap.add_argument('--hand', help="place: a JSON object laid over the area's `place` (a hand's moves, rooms, bearing)")
    ap.add_argument('--fixture', help="propose: the placer's layer for the place")
    ap.add_argument('--lines', default='sky,masonry', help='propose: which of the reading\'s lines are laid in (sky, masonry)')
    ap.add_argument('reading', nargs='?')
    ap.add_argument('--map', default=store_paths.map_path(),
                    help='the MMapper export; MUME_MAP names it for a machine')
    ap.add_argument('--found', default=os.path.join(ROOT, 'data', 'overlays', 'found.json'))
    ap.add_argument('--match', default=os.path.join(ROOT, 'data', 'world', 'pandora_match.json'))
    ap.add_argument('--readings', default=READINGS)
    ap.add_argument('--space')
    ap.add_argument('--place', default='')
    ap.add_argument('--out')
    ap.add_argument('--json')
    ap.add_argument('--out-dir', default=PLACES)
    ap.add_argument('--reader', default='')
    ap.add_argument('--date', default='')
    ap.add_argument('--today')
    ap.add_argument('--mask', default='')
    ap.add_argument('--min-rooms', type=int, default=1)
    ap.add_argument('--list', action='store_true')
    ap.add_argument('--partial', action='store_true',
                    help='check: a reading still being written (some of the rooms, in the bundle\'s order); store never takes it')
    a = ap.parse_args(argv)
    if a.command in ('prepare', 'check', 'store') and not a.space:
        ap.error('--space')
    if a.command in ('check', 'store') and not a.reading:
        ap.error('the reading, a JSON file')
    if a.command == 'prepare':
        return cmd_prepare(a)
    if a.command == 'check':
        return cmd_check(a)
    if a.command == 'store':
        if a.partial:
            ap.error('store takes a whole reading: no --partial')
        return cmd_check(a, store=True)
    if a.command == 'restamp':
        return cmd_restamp(a)
    if a.command == 'derive':
        return cmd_derive(a)
    if a.command == 'propose':
        if not (a.place and a.fixture and a.out):
            ap.error('propose: --place, --fixture and --out')
        return cmd_propose(a)
    if a.command == 'draft':
        if not a.today:
            ap.error('draft: --today')
        return cmd_draft(a)
    if a.command == 'place':
        if not a.place:
            ap.error('place: --place')
        return cmd_place(a)
    return cmd_plan(a)


if __name__ == '__main__':
    sys.exit(main())
