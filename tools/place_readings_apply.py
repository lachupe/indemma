#!/usr/bin/env python3
"""What the stored place readings would change in the game, a place and a line, sorted into batches
(docs/tasks/place-readings/APPLY-2026-10-08.md is its output; DESIGN.md beside it says what a reading is).

    python3 tools/place_readings_apply.py table --today=DUMP.json --stands=STANDS.tsv
        [--out=data/world/readings/place-apply/APPLY-2026-10-08] [--map=...]

--today is tools/place_reading_today.gd's dump of every read space (the game's own sky and storey of each room with the
shipped layers), --stands tools/found_stands.gd's file (each room's frame). Writes <out>.md, <out>.tsv (a row a place)
and <out>-lines.tsv (a row for every line a reading differs by: a room's sky, a way up or down).

The rules of evidence (the coordinator, 2026-10-08). A reading is evidence, not truth:
  - a line is taken only where its basis is `stated`, or `implied` with a quote that itself names what the line says
    (SKY_WORDS for a sky, LEVEL_WORDS for a way); `context` and `guess` are never taken;
  - a doubt of the reading that names the room (for a way: either room) and speaks of the same matter blocks the line;
  - a room a hand layer states a sky or an environment for (data/overlays/readings.json, spaces.json, pandora.json) and
    a room tools/readings_skies.py holds back (SKY_HELD) keep what they have;
  - a sky the sun flag stands against is not taken (NO_SUNDEATH and the open sky: a `ravine`, a `pit` or `water` the
    check lets through; SUNDEATH and anything else);
  - a way's `run` (over, along) is the weak line of a reading (the blind second reading of six places agreed on 7 ways
    of 11: docs/tasks/cloud-place-readings/agreement/AGREEMENT.md): the table lists them, and none is applied from one
    reading alone;
  - the reading's `water` (in or on water under the sky) is not taken as a sky: MMapper's terrain already says it.

The batches:
  A  skies only: the place stands in no hand instance and no Pandora area, and no way of it is to be stacked;
  B  stacking, 2 to 10 rooms, found by the rules: a way the reading says runs straight `over` whose two rooms the game
     draws on one storey or not over each other. B1: every such way of the place is `stated` with a quote that names a
     vertical thing (VERTICAL_WORDS: a ladder, a hatch, a shaft, a hole in the ceiling ...), and may be stacked from one
     reading; B2: the others, which want a second, blind reading of the place's ways;
  C  the same in a larger place, and every place with a way the reading says runs `along` the ground that the game
     stacks (the placer's rule 14: a layout, not an entry);
  D  the place is a Pandora area or a hand instance, stands inside one, or has a room a hand placed: not applied, listed.
A place with skies AND ways to stack is in B or C, and its skies go with batch A only if they move nothing.

    python3 tools/place_readings_apply.py masonry --today=DUMP.json [--write]
        [--out=data/world/readings/place-apply/APPLY-masonry.tsv]

The walls' stone (docs/tasks/place-readings/APPLY-PLAN.md, batches M1 and M2): every room a reading puts under rock
that the game draws under the ground too, in the other stone than the reading's `made` gives (tools/place_reading.py's
MASONRY: natural rock for a natural room, worked stone for a hewn or built one; the dump's `masonry` is what the layers
resolve). No sky changes, so no space is found anew. A row a room into --out with its verdict (MASONRY_FIELDS); --write
puts the rows of batch M1 into data/world/readings/places_accept.json as `"line": "masonry"` rows in place of the M1
rows there, for tools/readings_places.py to write. `made` has no basis of its own (DESIGN.md, question 8), so:
  - M1, taken: `natural` and `built`, the room's basis `stated` or `implied`, no doubt of the place that names the room
    and speaks of what it is made of, no hand's masonry, and the single-room materials silent or of the same stone;
  - M2, not taken, the user's: `hewn` (a mine, a tunnel, a barrow's passage: cut by hands or claws), which
    MASONRY draws as worked stone where the game draws most of them as a cave's rock today.
"""
import argparse
import collections
import csv
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for the package bake
import place_reading as pr  # noqa: E402
import readings_skies  # noqa: E402
import space_ids  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402
from bake.shared import found_layer  # noqa: E402

ROOT = pr.ROOT
OVERLAYS = os.path.join(ROOT, 'data', 'overlays')
SMALL = 10          # batch B: a place of at most this many rooms
from bake.shared.grid import LEVEL_HEIGHT as STOREY  # noqa: E402  (FIX.800: the one home; Grid.LEVEL_HEIGHT)
LIFTED = 0.5        # a room raised more than this over another on its spot stands over it (the smallest miniature's storey is 1.0)

# A quote that itself says the sky the line gives the room: under the ground, under a roof, under the sky.
SKY_WORDS = {
    'underground': re.compile(
        r'\b(underground|subterranean|under|underneath|beneath|below|buried|cave\w*|cavern\w*|tunnel\w*|grotto|burrow\w*|den|lair|'
        r'hole|dug|delved|hewn|carved|mine\w*|shaft|rock|bedrock|earth\w*|cellar\w*|basement|crypt\w*|tomb\w*|vault\w*|dungeon\w*|'
        r'barrow\w*|mound|smial\w*|pit|depths?|deep)\b', re.I),
    'roofed': re.compile(
        r'\b(roof\w*|ceiling\w*|rafter\w*|thatch\w*|beam\w*|loft|attic|wall\w*|window\w*|door\w*|chimney|hearth|fireplace|hall\w*|'
        r'chamber\w*|house\w*|hut|cottage|cabin|tent\w*|tower\w*|building\w*|inside|indoor\w*|interior|floor\w*|hollow|trunk|'
        r'shed|barn|stable\w*|shop|inn|tavern|kitchen|bedroom|canvas|planks?|timber\w*|logs?)\b', re.I),
    'open': re.compile(
        r'\b(sky|skies|stars?|sun\w*|moon\w*|rain\w*|wind\w*|cloud\w*|open|air|outside|outdoor\w*|roofless|ruin\w*|'
        r'tree\w*|branch\w*|bough\w*|canopy|leaves|forest|glade|clearing|courtyard|yard|garden\w*|field\w*|path\w*|road\w*|slope\w*|'
        r'hill\w*|ledge\w*|cliff\w*|ravine|gorge|valley|shore|bank\w*|river\w*|stream\w*|lake\w*|pond\w*|pit|daylight)\b', re.I),
}
# A quote that itself says one room is over the other.
LEVEL_WORDS = re.compile(
    r'\b(up|upwards?|down|downwards?|under|underneath|over|overhead|above|below|beneath|stairs?|staircase|stairway|steps?|ladder\w*|'
    r'rungs?|cellar\w*|basement|loft|attic|upstairs|downstairs|climb\w*|descend\w*|ascend\w*|hatch\w*|trap ?door\w*|shaft\w*|'
    r'hole|pit|rope\w*|floor\w*|storey\w*|story|stories|level\w*|top|bottom|drop\w*|fall\w*|jump\w*|lower\w*|upper|chute)\b', re.I)
# A quote that names a vertical thing: a way read `over` on the text's own word with one of these may be stacked from
# one reading (batch B1; the coordinator, 2026-10-08). A plain "stairs lead up" may run along a wall: batch B2, which
# wants a second, blind reading of the place's ways.
VERTICAL_WORDS = re.compile(
    r'\b(ladder\w*|rungs?|trap ?door\w*|hatch\w*|shaft\w*|well|chimney\w*|rope\w*|spiral\w*|winding stair\w*|'
    r'straight (?:up|down)|directly (?:above|below|over|under|overhead|beneath)|right (?:above|below)|'
    r'hole in the (?:ceiling|floor|roof|ground)|(?:ceiling|floor|roof)\W+(?:\w+\W+){0,4}hole|hole\W+(?:\w+\W+){0,4}(?:ceiling|floor|roof)|'
    r'opening in the (?:ceiling|floor|roof)|through the (?:ceiling|floor|roof)|climb\w* (?:up|down) through|'
    r'in the (?:ceiling|floor)|from the ceiling|overhead)\b', re.I)
# The kinds of space whose rooms the rules found under rock, and under a roof: a sky that takes a room OUT of its
# space's kind is the one that re-finds the place (a guess for the table; the found layer's run is the answer).
ROCK_KINDS = ('cave', 'mine', 'shaft', 'barrow')
ROOF_KINDS = ('house', 'hut', 'inn', 'tower', 'keep', 'temple', 'gate', 'door', 'dark tower')
# Places whose skies were looked at before and held, with the reason (TODO B.6).
HOLDS = {
    'inside-the-hut-11187317': 'held (TODO B.6): roofed, the hut is a building on 2x3 cells where the baked land holds 2x2; it waits for the next world bake',
    'crack-in-the-mountain-wall-5358887': 'held (TODO B.6): underground, the ice cave is drawn as a squared stone hall, not ice or rock',
}
OPEN_TOPS = 'held (FIX.2261): an open tower top by its own words, the open sky of readings_skies.json stands'
ROOM_HOLDS = {'mume:3038659': OPEN_TOPS, 'mume:4959263': OPEN_TOPS, 'mume:10776337': OPEN_TOPS, 'mume:11996681': OPEN_TOPS}
APPLY_DIR = os.path.join(ROOT, 'data', 'world', 'readings', 'place-apply')
DEFAULT_OUT = os.path.join(APPLY_DIR, 'APPLY-2026-10-08')
# The generated page of the tables goes to <storage>/reports/place-readings (the hand-written page of the task,
# docs/tasks/place-readings/APPLY-2026-10-08.md, stays where it is and is no longer touched by this tool); a head
# above MARK already in that file is kept.
OUT_DOC = os.path.join(store_paths.reports('place-readings', create=False), 'APPLY-2026-10-08.md')
DOUBTS = os.path.join(APPLY_DIR, 'APPLY-2026-10-08-doubts.tsv')


def shipped_layer(name):
    """A shipped layer, its space ids as they are since FEAT.83's rekey (space_ids.read_layer())."""
    return space_ids.read_layer(os.path.join(OVERLAYS, name))


def taken(basis, quote, words):
    """'' where the rules of evidence take a line with this basis and quote, else why not."""
    if basis == 'stated':
        return ''
    if basis == 'implied':
        return '' if words.search(quote or '') else 'implied, the quote names no such thing'
    return basis or 'no basis'


def line_id(place, line, key, exit_=''):
    return '|'.join([place, 'way' if line in ('stack', 'run') else line, key] + ([exit_] if exit_ else []))


def doubts_read(path=DOUBTS):
    """{line id: (verdict, which doubt, why)}: a reader's answer, for each line the evidence would take, whether a doubt
    of its reading contradicts it (`blocks`) or none does (`clear`). A line with no answer is not taken."""
    out = {}
    if os.path.exists(path):
        with open(path, encoding='utf-8', newline='') as handle:
            for row in csv.DictReader(handle, delimiter='\t'):
                out[row['id']] = (row['verdict'], row.get('doubt', ''), row.get('why', ''))
    return out


def doubt_verdict(answers, ident, doubts):
    """'' where no doubt stands against the line, else why it is not taken."""
    if not doubts:
        return ''
    verdict, which, why = answers.get(ident, ('', '', ''))
    if verdict == 'clear':
        return ''
    if verdict == 'blocks':
        text = doubts[int(which) - 1] if which.isdigit() and 0 < int(which) <= len(doubts) else ''
        return 'doubt: %s%s' % (why, ' ("%s")' % text if text else '')
    return 'doubts not looked at'


def stands_of(path):
    """{key: (frame, space)} of every room, from tools/found_stands.gd's file."""
    out = {}
    with open(path, encoding='utf-8') as handle:
        for line in handle:
            cells = line.rstrip('\n').split('\t')
            if len(cells) >= 4:
                out[cells[0]] = (cells[2], cells[3])
    return out


class Layers:
    """What the shipped layers hold that a reading must not touch."""

    def __init__(self):
        self.found = shipped_layer(os.path.basename(found_layer.REL))
        spaces = shipped_layer(space_ids.HAND)
        # pandora.json was retired into the hand layer 2026-10-24 (FEAT.109): its lines are space_ids.HAND's now.
        pandora = {'spaces': {}, 'rooms': {}}
        hand = shipped_layer('readings.json')
        self.skies_layer = shipped_layer('readings_skies.json')['rooms']
        self.hand_spaces = {k for k, v in spaces['spaces'].items() if v.get('state') != 'rejected'}
        self.hand_rooms = set(spaces['rooms'])
        self.pandora_spaces = set(pandora['spaces'])
        self.pandora_rooms = set(pandora['rooms'])
        self.pandora_hand = {k for k, v in pandora['rooms'].items()
                             if str(v.get('note', '')).startswith('hand') or str(v.get('position', {}).get('evidence', '')).startswith('hand')}
        self.stated = {}        # {key: (layer, field, value)}: a sky or an environment a hand layer states
        for name, rooms in (('readings.json', hand['rooms']), (space_ids.HAND, spaces['rooms']), ('pandora.json', pandora['rooms'])):
            for key, entry in rooms.items():
                for field in ('sky', 'environment'):
                    if field in entry:
                        self.stated.setdefault(key, (name, field, entry[field]))
        self.held = readings_skies.SKY_HELD

    def chain(self, space):
        """The space and every space over it in the found layer."""
        out, seen = [], set()
        while space and space not in seen:
            seen.add(space)
            out.append(space)
            space = self.found['spaces'].get(space, {}).get('parent', '')
        return out


def single_sky(row):
    """The sky the stored single-room reading gives the room, in the overlay's words, or ''."""
    verdict = (row.get('verdicts') or {}).get('sky')
    value = verdict[0] if isinstance(verdict, list) and verdict else ''
    return {'under_rock': 'underground', 'roofed': 'roofed', 'open': 'open', 'canopy': 'open'}.get(value, '')


def place_rows(name, reading, today, stands, layers, singles, answers, suns):
    """(the place's row, its lines)."""
    space = reading['space']
    dump = today['spaces'].get(space, {})
    rooms_today = dump.get('rooms', {})
    entry = layers.found['spaces'].get(space, {})
    doubts = reading.get('doubts', [])
    keys = [row['key'] for row in reading['rooms']]
    names = {row['key']: row['name'] for row in reading['rooms']}
    # --- the risks -------------------------------------------------------------------------------------------
    risks = []
    frames = {s for key in keys for s in stands.get(key, ()) if s}
    over = set(layers.chain(space)) | {s for f in frames for s in layers.chain(f)}
    if space in layers.pandora_spaces:
        risks.append('a Pandora area')
    elif over & layers.pandora_spaces:
        risks.append('inside the Pandora area %s' % sorted(over & layers.pandora_spaces)[0])
    if space in layers.hand_spaces:
        risks.append('a hand instance')
    elif over & layers.hand_spaces:
        risks.append('inside the hand instance %s' % sorted(over & layers.hand_spaces)[0])
    placed = [k for k in keys if k in layers.hand_rooms]
    if placed:
        risks.append('%d rooms a hand placed (%s)' % (len(placed), space_ids.HAND))
    by_pandora = [k for k in keys if k in layers.pandora_rooms]
    if by_pandora and not any(r.startswith(('a Pandora', 'inside the Pandora')) for r in risks):
        risks.append('%d rooms in the Pandora layer' % len(by_pandora))
    if any(k in layers.pandora_hand for k in keys):
        risks.append('%d hand entries in the Pandora layer' % sum(1 for k in keys if k in layers.pandora_hand))
    hands_off = bool(risks)
    for flag in entry.get('flags', []):
        if flag in ('maze', 'split place'):
            risks.append(flag)
    lines = []
    # --- the skies -------------------------------------------------------------------------------------------
    disagree = 0
    for row in reading['rooms']:
        key = row['key']
        was = rooms_today.get(key, {}).get('sky', '')
        sky = pr.SKY[row['setting']]
        single = single_sky(singles.get(key, {}))
        layer_sky = layers.skies_layer.get(key, {}).get('sky', '')
        if (single and single != sky) or (layer_sky and layer_sky != sky):
            disagree += 1
        if not was or was == sky:
            continue
        why = taken(row['basis'], row.get('quote', ''), SKY_WORDS[sky])
        sun = suns.get(key, '')
        if not why and ((sun == 'NO_SUNDEATH' and sky == 'open') or (sun == 'SUNDEATH' and sky != 'open')):
            why = 'the flag %s stands against %s' % (sun, sky)
        if not why and row['setting'] == 'water':
            why = 'water: the terrain says it'
        if not why and key in layers.stated:
            why = 'a hand states %s %s (%s)' % (layers.stated[key][1], layers.stated[key][2], layers.stated[key][0])
        if not why and layer_sky and layer_sky != sky:
            why = 'the skies layer states %s (a single-room reading, Y.8): a disagreement, for a reader' % layer_sky
        if not why and name in HOLDS:
            why = HOLDS[name]
        if not why and key in layers.held:
            why = 'held (SKY_HELD)'
        ident = line_id(name, 'sky', key)
        evidence = why
        if not why:
            why = doubt_verdict(answers, ident, doubts)
        kind = entry.get('kind', '')
        out_of_kind = (kind in ROCK_KINDS and sky != 'underground') or (kind in ROOF_KINDS and sky != 'roofed') \
            or (kind not in ROCK_KINDS + ROOF_KINDS)
        lines.append({'id': ident, 'evidence': 'yes' if not evidence else 'no', 'cellar': 'cellar' if row['setting'] == 'under_rock' and row['made'] == 'built' else '',
                      'refind': 'likely' if out_of_kind else '',
                      'place': name, 'space': space, 'line': 'sky', 'key': key, 'name': row['name'], 'today': was, 'reading': sky,
                      'basis': row['basis'], 'quote': row.get('quote', ''), 'verdict': 'take' if not why else 'no', 'why_not': why,
                      'single': single, 'skies_layer': layer_sky, 'detail': '%s, %s' % (row['setting'], row['made'])})
    # --- the ways --------------------------------------------------------------------------------------------
    for way in reading['ways']:
        if way['exit'] not in ('up', 'down'):
            continue
        a, b = rooms_today.get(way['from']), rooms_today.get(way['to'])
        if not a or not b:
            continue
        sign = 1 if way['exit'] == 'up' else -1
        if a.get('space') != b.get('space'):
            stands_as = 'in two spaces'
        else:
            stands_as = drawn_as(a, b, sign)
        wanted = {'over': 'over', 'along': 'beside', 'fall': 'over'}[way['run']]
        if way['run'] == 'fall' or stands_as == wanted or stands_as == 'in two spaces':
            continue
        if way['run'] == 'along' and stands_as != 'over':
            continue        # beside or a storey apart already: the ledge is the client's
        why = taken(way['basis'], way.get('quote', ''), LEVEL_WORDS)
        ident = line_id(name, 'stack', way['from'], way['exit'])
        evidence = why
        if not why:
            why = doubt_verdict(answers, ident, doubts)
        sure = way['run'] == 'over' and way['basis'] == 'stated' and bool(VERTICAL_WORDS.search(way.get('quote', '')))
        lines.append({'id': ident, 'evidence': 'yes' if not evidence else 'no', 'cellar': '', 'refind': '', 'vertical': 'yes' if sure else '',
                      'place': name, 'space': space, 'line': 'stack' if way['run'] == 'over' else 'run', 'key': way['from'],
                      'name': '%s %s to %s' % (names.get(way['from'], ''), way['exit'], names.get(way['to'], '')),
                      'today': stands_as, 'reading': way['run'], 'basis': way['basis'], 'quote': way.get('quote', ''),
                      'verdict': 'take' if not why else 'no', 'why_not': why, 'single': '', 'skies_layer': '',
                      'detail': '%s; to %s; bearing %s (%s)' % (way['rise'], way['to'], way.get('bearing', '') or '-', way.get('bearing_by', '') or '-')})
    # --- the levels ------------------------------------------------------------------------------------------
    entrance = dump.get('entrance', '')
    level = {row['key']: row['level'] for row in reading['rooms']}
    base_level = level.get(entrance, 0)
    base_storey = rooms_today.get(entrance, {}).get('storey', 0)
    moved = [k for k in keys if k in rooms_today and rooms_today[k].get('space') == rooms_today.get(entrance, {}).get('space', space)
             and (level[k] - base_level > 0) - (level[k] - base_level < 0)
             != (rooms_today[k]['storey'] - base_storey > 0) - (rooms_today[k]['storey'] - base_storey < 0)]
    take = collections.Counter(l['line'] for l in lines if l['verdict'] == 'take')
    kinds = collections.Counter('%s->%s' % (l['today'], l['reading']) for l in lines if l['line'] == 'sky' and l['verdict'] == 'take')
    no = collections.Counter(l['line'] for l in lines if l['verdict'] == 'no')
    skies = [l for l in lines if l['line'] == 'sky' and l['verdict'] == 'take']
    if hands_off:
        batch = 'D' if lines else '-'
    elif take['run'] or (take['stack'] and len(keys) > SMALL):
        batch = 'C'
    elif take['stack']:
        ways = [l for l in lines if l['line'] == 'stack' and l['verdict'] == 'take']
        batch = 'B1' if all(l['vertical'] for l in ways) else 'B2'
    elif skies:
        batch = 'A2' if any(l['cellar'] or l['refind'] for l in skies) else 'A1'
    else:
        batch = '-'
    row = {'place': name, 'space': space, 'rooms': len(keys), 'kind': entry.get('kind', ''), 'display': dump.get('display', ''),
           'arrangement': reading['levels'].get('arrangement', ''), 'batch': batch, 'risk': '; '.join(risks),
           'sky_take': take['sky'], 'sky_kinds': ', '.join('%s %d' % kv for kv in sorted(kinds.items())),
           'sky_cellar': sum(1 for l in skies if l['cellar']), 'sky_refind': sum(1 for l in skies if l['refind']), 'sky_no': no['sky'],
           'stack_take': take['stack'], 'stack_no': no['stack'], 'run_take': take['run'], 'run_no': no['run'],
           'rooms_off_level': len(moved), 'way_in': space_ids.anchor_of(entry).get('side', ''),
           'entrance_level': level.get(entrance, ''), 'single_disagrees': disagree, 'doubts': len(doubts)}
    return row, lines


PLACE_FIELDS = ['place', 'space', 'rooms', 'kind', 'display', 'arrangement', 'batch', 'risk', 'sky_take', 'sky_kinds', 'sky_cellar',
                'sky_refind', 'sky_no', 'stack_take', 'stack_no', 'run_take', 'run_no', 'rooms_off_level', 'way_in', 'entrance_level',
                'single_disagrees', 'doubts']
LINE_FIELDS = ['id', 'place', 'space', 'line', 'key', 'name', 'today', 'reading', 'basis', 'quote', 'verdict', 'why_not', 'single',
               'skies_layer', 'cellar', 'refind', 'vertical', 'evidence', 'detail']
BATCHES = ('A1', 'A2', 'B1', 'B2', 'C', 'D', '-')
MARK = '<!-- Below this line: written by tools/place_readings_apply.py table. Do not edit by hand. -->'


def drawn_as(a, b, sign):
    """How the game draws the way from room `a` to room `b` of one space (two rows of the dump), `sign` 1 for a way up:
    `over` where both stand on one spot and `b` is lifted the way the exit goes, by a storey of the frame or by its
    raising off the storey (`elevation`: a miniature keeps a house's loft and cellar on the storey of its ground floor
    and raises them a storey of its own scale, 1.0 units at a scale of 0.22; until 2026-10-08 this read the storey
    alone and called 81 such ways `beside`); `beside` on one storey and not on one spot, raised or not; `a storey apart,
    not over`; `against the exit` where `b` stands lower than `a` on a way up."""
    storeys = (b['storey'] - a['storey']) * sign
    lift = storeys * STOREY + (b.get('elevation', 0.0) - a.get('elevation', 0.0)) * sign
    same = abs(a['at'][0] - b['at'][0]) < 0.01 and abs(a['at'][1] - b['at'][1]) < 0.01
    if storeys < 0 or lift < -LIFTED:
        return 'against the exit'
    if same:
        return 'over' if lift > LIFTED else 'on one spot, not raised'
    return 'beside' if storeys == 0 else 'a storey apart, not over'


def write_tsv(path, fields, rows):
    with open(path, 'w', encoding='utf-8', newline='') as handle:
        writer = csv.DictWriter(handle, fields, delimiter='\t', lineterminator='\n', extrasaction='ignore')
        writer.writeheader()
        writer.writerows(rows)


def cell(text):
    return str(text).replace('|', '/').replace('\n', ' ')


def tables(places, lines):
    """The generated half of the page: the counts, then each batch a place and a line."""
    batch = {r['place']: r['batch'] for r in places}
    of = collections.defaultdict(list)
    for l in lines:
        of[l['place']].append(l)
    out = ['', '## The counts', '', '| Batch | Places | Rooms | Skies taken | Ways to stack | Ways along the ground | Lines not taken |', '|---|---:|---:|---:|---:|---:|---:|']
    for b in BATCHES:
        rows = [r for r in places if r['batch'] == b]
        out.append('| %s | %d | %d | %d | %d | %d | %d |' % (
            b, len(rows), sum(r['rooms'] for r in rows), sum(r['sky_take'] for r in rows), sum(r['stack_take'] for r in rows),
            sum(r['run_take'] for r in rows), sum(r['sky_no'] + r['stack_no'] + r['run_no'] for r in rows)))
    out.append('| all | %d | %d | %d | %d | %d | %d |' % (
        len(places), sum(r['rooms'] for r in places), sum(r['sky_take'] for r in places), sum(r['stack_take'] for r in places),
        sum(r['run_take'] for r in places), sum(r['sky_no'] + r['stack_no'] + r['run_no'] for r in places)))
    kinds = collections.Counter((batch[l['place']], '%s to %s' % (l['today'], l['reading'])) for l in lines if l['line'] == 'sky' and l['verdict'] == 'take')
    out += ['', 'Skies taken, by kind of change: ' + '; '.join('%s %s %d' % (b, k, n) for (b, k), n in sorted(kinds.items())) + '.']
    why = collections.Counter((l['line'], l['why_not'].split(':')[0].split(' (')[0]) for l in lines if l['verdict'] == 'no')
    out += ['', 'Lines not taken, by reason: ' + '; '.join('%s: %s %d' % (line, reason, n) for (line, reason), n in sorted(why.items())) + '.']
    for b, title in (('A1', 'Batch A1: skies that keep the room in its place\'s kind'), ('A2', 'Batch A2: skies that take a room out of its place\'s kind, and cellars'),
                     ('B1', 'Batch B1: small places whose every way to stack names a vertical thing (from one reading)'),
                     ('B2', 'Batch B2: small places with a way to stack that wants a second reading'), ('C', 'Batch C: larger places, and ways along the ground'),
                     ('D', 'Batch D: hand instances and Pandora areas (not applied)')):
        rows = [r for r in places if r['batch'] == b]
        out += ['', '## %s (%d places)' % (title, len(rows)), '', '| Place | Rooms | Kind | Line | Room or way | Today | Reading | Basis and quote |%s' % (' Risk |' if b == 'D' else ''),
                '|---|---:|---|---|---|---|---|---|%s' % ('---|' if b == 'D' else '')]
        for r in rows:
            first = True
            for l in of[r['place']]:
                if l['verdict'] != 'take':
                    continue
                mark = ' (cellar)' if l['cellar'] else ''
                out.append('| %s | %s | %s | %s | %s %s | %s | %s%s | %s: "%s" |%s' % (
                    r['place'] if first else '', r['rooms'] if first else '', r['kind'] if first else '', l['line'], cell(l['name']), l['key'] if l['line'] == 'sky' else '',
                    l['today'], l['reading'], mark, l['basis'], cell(l['quote']), (' %s |' % cell(r['risk'] if first else '')) if b == 'D' else ''))
                first = False
            if first and b == 'D':
                out.append('| %s | %s | %s | - | (no line the evidence takes; %d not taken) | | | | %s |' % (
                    r['place'], r['rooms'], r['kind'], r['sky_no'] + r['stack_no'] + r['run_no'], cell(r['risk'])))
    return '\n'.join(out) + '\n'


def cmd_table(a):
    layers = Layers()
    with open(a.today, encoding='utf-8') as handle:
        today = json.load(handle)
    stands = stands_of(a.stands)
    singles = pr.stored_of(a.readings)
    answers = doubts_read(a.doubts)
    mm = pr.rr.load(a.map)
    keys_of, _ = pr.rr.by_key(mm)
    suns = {keys_of[i]: room['flags'].get('sundeath', '') for i, room in mm.items()}
    places, lines, review = [], [], []
    for name, reading in pr.stored_places(a.places):
        row, its = place_rows(name, reading, today, stands, layers, singles, answers, suns)
        places.append(row)
        lines += its
        asked = [l for l in its if l['evidence'] == 'yes' and not l['why_not'].startswith(('a hand', 'held', 'water', 'the flag', 'the skies layer', 'held'))]
        if asked and reading.get('doubts'):
            review.append({'place': name, 'summary': reading.get('summary', ''), 'doubts': reading['doubts'], 'lines': [
                {k: l[k] for k in ('id', 'line', 'name', 'today', 'reading', 'basis', 'quote', 'detail')} for l in asked]})
    order = {b: i for i, b in enumerate(BATCHES)}
    places.sort(key=lambda r: (order[r['batch']], r['rooms'], r['place']))
    write_tsv(a.out + '.tsv', PLACE_FIELDS, places)
    write_tsv(a.out + '-lines.tsv', LINE_FIELDS, lines)
    head = ''
    doc = OUT_DOC if a.out == DEFAULT_OUT else a.out + '.md'
    os.makedirs(os.path.dirname(os.path.abspath(doc)), exist_ok=True)
    if os.path.exists(doc):
        with open(doc, encoding='utf-8') as handle:
            head = handle.read().split(MARK)[0]
    with open(doc, 'w', encoding='utf-8') as handle:
        handle.write(head + MARK + '\n' + tables(places, lines))
    if a.review:
        with open(a.review, 'w', encoding='utf-8') as handle:
            json.dump(review, handle, ensure_ascii=False, indent=1)
    count = collections.Counter()
    for r in places:
        count['places ' + r['batch']] += 1
    for l in lines:
        count['%s %s' % (l['line'], l['verdict'])] += 1
        if l['verdict'] == 'no':
            count['%s no: %s' % (l['line'], l['why_not'].split(':')[0].split(' (')[0])] += 1
    count['rooms where the single-room reading or its layer says another sky'] = sum(r['single_disagrees'] for r in places)
    count['lines a reader of the doubts is asked about'] = sum(len(r['lines']) for r in review)
    for key in sorted(count):
        print('%5d  %s' % (count[key], key))
    return 0


MASONRY_FIELDS = ['place', 'space', 'key', 'name', 'terrain', 'made', 'today', 'reading', 'basis', 'quote', 'materials', 'batch', 'verdict', 'why_not']
MADE_WORDS = re.compile(r'\b(natural\w*|hewn|built|carved|chisel\w*|masonry|made|dug|worked|cut|laid|man-?made|living rock)\b', re.I)


def masonry_rows(readings, today, stone, materials):
    """A row for every room read under rock and drawn under the ground whose drawn masonry is not its `made`'s
    (MASONRY_FIELDS). `readings` [(place, reading)], `today` the dump's spaces, `stone` readings_places.hand_masonry(),
    `materials` the single-room materials layer's rooms."""
    import readings_places
    rows = []
    for place, reading in readings:
        dump = today.get(reading.get('space', ''), {}).get('rooms', {})
        for room in reading['rooms']:
            now = dump.get(room['key'])
            if now is None or room['setting'] != 'under_rock' or now.get('sky') != 'underground' or 'masonry' not in now:
                continue
            want = pr.MASONRY[room['made']]
            if want == now['masonry']:
                continue
            theirs = readings_places.materials_masonry(materials.get(room['key'], {}).get('materials'))
            doubt = next((d for d in reading.get('doubts', []) if room['name'].lower() in d.lower() and MADE_WORDS.search(d)), '')
            why = ''
            if room['made'] == 'hewn':
                why = 'hewn: batch M2, the user\'s word'
            elif room['basis'] not in ('stated', 'implied'):
                why = room['basis']
            elif room['key'] in stone:
                why = 'a hand states ' + stone[room['key']]
            elif theirs and theirs != want:
                why = 'the materials layer makes it ' + theirs
            elif doubt:
                why = 'doubt: ' + pr.fold(doubt)[:160]
            rows.append({'place': place, 'space': reading.get('space', ''), 'key': room['key'], 'name': room['name'],
                         'terrain': now.get('terrain', ''), 'made': room['made'], 'today': now['masonry'], 'reading': want,
                         'basis': room['basis'], 'quote': pr.fold(room.get('quote', '')), 'materials': theirs,
                         'batch': 'M2' if room['made'] == 'hewn' else 'M1', 'verdict': 'take' if not why else 'no', 'why_not': why})
    rows.sort(key=lambda r: (r['batch'], r['place'], r['key']))
    return rows


def cmd_masonry(a):
    import readings_places
    with open(a.today, encoding='utf-8') as handle:
        today = json.load(handle)['spaces']
    materials = store_paths.read_json(os.path.join(OVERLAYS, 'readings_materials.json'))['rooms']
    rows = masonry_rows(list(pr.stored_places(a.places)), today, readings_places.hand_masonry(), materials)
    out = a.out if a.out.endswith('.tsv') else os.path.join(APPLY_DIR, 'APPLY-masonry.tsv')
    write_tsv(out, MASONRY_FIELDS, rows)
    count = collections.Counter()
    for r in rows:
        count['%s %s: %s to %s' % (r['batch'], r['verdict'], r['today'], r['reading'])] += 1
        if r['verdict'] == 'no':
            count['%s no: %s' % (r['batch'], r['why_not'].split(':')[0].split(' makes')[0].split(' states')[0])] += 1
    taken = [r for r in rows if r['verdict'] == 'take' and r['batch'] == 'M1']
    count['M1 places with a line taken'] = len({r['place'] for r in taken})
    for key in sorted(count):
        print('%5d  %s' % (count[key], key))
    if a.write:
        accept = store_paths.read_json(readings_places.ACCEPT)
        accept['rooms'] = [row for row in accept['rooms'] if row.get('batch') != 'M1'] + [
            {'place': r['place'], 'key': r['key'], 'batch': 'M1', 'line': 'masonry'} for r in taken]
        with open(readings_places.ACCEPT, 'w', encoding='utf-8') as handle:
            handle.write(json.dumps(accept, ensure_ascii=False, indent=1) + '\n')
        print('%s: %d rows of batch M1' % (os.path.relpath(readings_places.ACCEPT, ROOT), len(taken)))
    return 0


PUSH_FIELDS = ['place', 'space', 'batch', 'line', 'key', 'name', 'today', 'reading', 'basis', 'quote', 'with', 'verdict', 'group', 'why']
PUSH_OUT = os.path.join(APPLY_DIR, 'PUSH-lines.tsv')
# The words of a doubt that speak of a room's sky, or of what it is made of.
SKY_DOUBT = re.compile(r'\b(sky|open|roof\w*|ceiling|under(ground| rock|neath)?|outdoors?|indoors?|cave\w*|cellar\w*|sun\w*|NO_SUNDEATH|SUNDEATH)\b', re.I)


# A doubt that leaves the line open, not one that explains it ("written under_rock: the drawing should keep it under the house").
UNSURE = re.compile(r"\b(may|might|could|unclear|unsure|uncertain|not said|not clear|would also|second look|check whether|for want of|"
                    r"no text says|is a guess|guess(ed)?|perhaps|possibly|arguabl\w+|either|whether|doubtful|cannot tell|hard to say|binds|forbids)\b", re.I)


def push_rows(readings, today, layers, answers, suns, hands_off, stone, materials):
    """Every line a reading states that the game does not draw, with what becomes of it (PUSH_FIELDS). The user,
    2026-10-08: "push all the readings, push almost as they are! only in cases of uncertainty ask". `take`: into the
    accept list. `uncertain`, with its group: the basis is context or a guess; a doubt of the reading speaks of the
    line; the sun flag stands against it; a hand layer of the user's states otherwise (readings.json, spaces.json) or
    the room was held by the user's word (SKY_HELD, TODO B.6). `later`: a place in a hand instance or a Pandora area
    (`hands_off` {place}), which is the second commit's. A sky: where the game draws another; a cellar (under rock and
    built) keeps its house by `building`; the single-room readings' layer is written over, the place reading having
    read the whole place. The stone: where the game draws another, or the reading says `hewn`."""
    import readings_places
    rows = []
    for place, reading in readings:
        dump = today.get(reading.get('space', ''), {}).get('rooms', {})
        doubts = reading.get('doubts', [])
        for room in reading['rooms']:
            now = dump.get(room['key'])
            if now is None:
                continue
            key, name = room['key'], room['name']
            named = [d for d in doubts if name.lower() in d.lower()]

            def row(line, was, want, extra, group, why):
                verdict = 'take' if not group else 'uncertain'
                if not group and place in hands_off:
                    verdict = 'later'
                rows.append({'place': place, 'space': reading.get('space', ''), 'batch': 'P1', 'line': line, 'key': key, 'name': name,
                             'today': was, 'reading': want, 'basis': room['basis'], 'quote': pr.fold(room.get('quote', '')),
                             'with': extra, 'verdict': verdict, 'group': group, 'why': why})

            sky = pr.SKY[room['setting']]
            if now.get('sky') and now['sky'] != sky and room['setting'] != 'water':
                sun = suns.get(key, '')
                answer = answers.get(line_id(place, 'sky', key), ('', '', ''))
                doubt = next((d for d in named if SKY_DOUBT.search(d) and UNSURE.search(d)), '') if answer[0] != 'clear' else ''
                group, why = '', ''
                if room['basis'] not in ('stated', 'implied'):
                    group, why = 'basis', room['basis']
                elif sun == 'NO_SUNDEATH' and sky == 'open' and room['setting'] in ('ravine', 'pit'):
                    # Open above and sunless: the flag says the sun does not reach the floor, not that rock is overhead (the
                    # coordinator, 2026-10-09). The open sky with `gloom`, which keeps the daylight out.
                    why = 'open and sunless (NO_SUNDEATH in a %s): sky open with gloom' % room['setting']
                elif (sun == 'NO_SUNDEATH' and sky == 'open') or (sun == 'SUNDEATH' and sky != 'open'):
                    group, why = 'sun flag', 'the flag %s stands against %s' % (sun, sky)
                elif key in layers.stated and layers.stated[key][0] != 'pandora.json':
                    group, why = 'a hand', '%s states %s %s' % (layers.stated[key][0], layers.stated[key][1], layers.stated[key][2])
                elif key in ROOM_HOLDS:
                    group, why = 'held', ROOM_HOLDS[key]
                elif place in HOLDS or key in layers.held:
                    group, why = 'held', HOLDS.get(place, 'held (SKY_HELD): ' + pr.fold(str(layers.held.get(key, '')))[:120])
                elif answer[0] == 'blocks' or doubt:
                    # The user, 2026-10-09, of the lines a doubt leaves open: "Apply them". Kept in `why`.
                    why = 'applied over a doubt: ' + pr.fold(doubt or doubt_verdict(answers, line_id(place, 'sky', key), doubts))[:200]
                extra = []
                if room['setting'] == 'under_rock' and room['made'] == 'built':
                    extra.append('building')
                if why.startswith('open and sunless'):
                    extra.append('gloom')
                if layers.skies_layer.get(key, {}).get('sky', sky) != sky:
                    extra.append('over_skies')
                if key in layers.stated and layers.stated[key][0] == 'pandora.json' and not group:
                    group, why = '', 'pandora.json states %s %s: the generated layer lies under it' % layers.stated[key][1:]
                    row('sky', now['sky'], sky, ' '.join(extra), 'under a layer', why)
                else:
                    row('sky', now['sky'], sky, ' '.join(extra), group, why)
            if room['setting'] == 'under_rock' and (now.get('sky') == 'underground' or sky == 'underground') and 'masonry' in now:
                want = readings_places.STONE[room['made']]
                if want != now['masonry']:
                    theirs = readings_places.materials_masonry(materials.get(key, {}).get('materials'))
                    doubt = next((d for d in named if MADE_WORDS.search(d) and UNSURE.search(d)), '')
                    group, why = '', ''
                    if room['basis'] not in ('stated', 'implied'):
                        group, why = 'basis', room['basis']
                    elif key in stone:
                        group, why = 'a hand', 'the user\'s own word in the Pandora layer: ' + stone[key]
                    elif doubt:
                        why = 'applied over a doubt: ' + pr.fold(doubt)[:200]
                    row('masonry', now['masonry'], want, 'over_materials' if theirs and theirs != readings_places.STONE_FAMILY[want] else '', group, why)
    # A room's stone goes in only where the room is under the ground: drawn so today, or by its own sky line taken here.
    skies = {r['key']: r for r in rows if r['line'] == 'sky'}
    for r in rows:
        if r['line'] == 'masonry' and r['key'] in skies and skies[r['key']]['verdict'] != 'take' and r['verdict'] == 'take':
            r['verdict'], r['group'], r['why'] = skies[r['key']]['verdict'], skies[r['key']]['group'] or 'follows its sky', 'its sky line: ' + skies[r['key']]['why']
    rows.sort(key=lambda r: (r['verdict'], r['group'], r['line'], r['place'], r['key']))
    return rows


def cmd_push(a):
    import readings_places
    layers = Layers()
    with open(a.today, encoding='utf-8') as handle:
        today = json.load(handle)['spaces']
    mm = pr.rr.load(a.map)
    keys_of, _ = pr.rr.by_key(mm)
    suns = {keys_of[i]: room['flags'].get('sundeath', '') for i, room in mm.items()}
    with open(os.path.join(APPLY_DIR, 'APPLY-2026-10-08.tsv'), encoding='utf-8', newline='') as handle:
        hands_off = {r['place'] for r in csv.DictReader(handle, delimiter='\t') if r['batch'] == 'D'}
    if a.all:
        hands_off = set()
    materials = store_paths.read_json(os.path.join(OVERLAYS, 'readings_materials.json'))['rooms']
    rows = push_rows(list(pr.stored_places(a.places)), today, layers, doubts_read(a.doubts), suns, hands_off, readings_places.hand_masonry(), materials)
    accept = store_paths.read_json(readings_places.ACCEPT)
    kept = [r for r in accept['rooms'] if r.get('batch') != a.batch]
    have = {(r['key'], r.get('line', 'sky')) for r in kept}
    out = a.out if a.out.endswith('.tsv') else PUSH_OUT
    dropped = set()
    if a.drop and os.path.exists(a.drop):
        with open(a.drop, encoding='utf-8') as handle:
            dropped = {tuple(line.split('\t')[:2]) for line in handle.read().splitlines() if line and not line.startswith('#')}
    added = []
    for r in rows:
        if (r['key'], r['line']) in have:
            r['verdict'], r['group'], r['why'] = 'applied', '', 'in the accept list already'
            continue
        if r['verdict'] != 'take':
            continue
        if (r['key'], r['line']) in dropped or (r['line'] == 'masonry' and (r['key'], 'sky') in dropped and r['today'] != ''
                                                 and today.get(r['space'], {}).get('rooms', {}).get(r['key'], {}).get('sky') != 'underground'):
            r['verdict'], r['group'], r['why'] = 'uncertain', 'moves its place', 'the rules find the place without the room, or another place, with this line'
            continue
        new = {'place': r['place'], 'key': r['key'], 'batch': a.batch}
        if r['line'] == 'masonry':
            new['line'] = 'masonry'
        if 'building' in r['with']:
            new['with'] = {'building': True}
        if 'gloom' in r['with']:
            new['with'] = {'gloom': 0.6}
        for flag in ('over_skies', 'over_materials'):
            if flag in r['with']:
                new[flag] = True
        added.append(new)
    rows.sort(key=lambda r: (r['verdict'], r['group'], r['line'], r['place'], r['key']))
    write_tsv(out, PUSH_FIELDS, rows)
    count = collections.Counter('%s %s%s' % (r['verdict'], r['line'], ': ' + r['group'] if r['group'] else '') for r in rows)
    for key in sorted(count):
        print('%5d  %s' % (count[key], key))
    print('%5d  rows for the accept list (batch %s), %d there already' % (len(added), a.batch, sum(1 for r in rows if (r['key'], r['line']) in have)))
    if a.write:
        accept['rooms'] = kept + added
        with open(readings_places.ACCEPT, 'w', encoding='utf-8') as handle:
            handle.write(json.dumps(accept, ensure_ascii=False, indent=1) + '\n')
    return 0


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('command', choices=('table', 'masonry', 'push'))
    ap.add_argument('--today', required=True)
    ap.add_argument('--stands')
    ap.add_argument('--write', action='store_true', help='masonry: put batch M1 into the accept list; push: batch P1')
    ap.add_argument('--batch', default='P1', help='push: the batch the new rows are written as (rows of other batches stay)')
    ap.add_argument('--all', action='store_true', help='push: the hand instances\' and Pandora areas\' places too')
    ap.add_argument('--drop', help='push: a file of key<TAB>line rows that move a room out of its place: uncertain, not accepted')
    ap.add_argument('--out', default=DEFAULT_OUT)
    ap.add_argument('--map', default=store_paths.map_path(), help='the MMapper export; else MUME_MAP, else the store\'s current map')
    ap.add_argument('--doubts', default=DOUBTS, help="a reader's answers on the doubts (a tsv: id, verdict, doubt, why)")
    ap.add_argument('--review', help='write the lines whose doubts want a reader, with the doubts (JSON)')
    ap.add_argument('--readings', default=pr.READINGS)
    ap.add_argument('--places', default=pr.PLACES)
    a = ap.parse_args(argv)
    if a.command == 'masonry':
        return cmd_masonry(a)
    if a.command == 'push':
        if not a.map:
            ap.error('push: --map or a map in the store')
        return cmd_push(a)
    if not a.map or not a.stands:
        ap.error('table: --stands, and --map or a map in the store')
    return cmd_table(a)


if __name__ == '__main__':
    sys.exit(main())
