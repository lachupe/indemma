"""The room card's two lines, "Drawn" and "Missing", written from the room records (plan: fable-room-record-2026-11-12.md, section 3).

    python3 tools/room_record.py notes      # reads data/world/room_records/, writes data/world/room_notes.json.gz

`{schema, made, rooms: {key: {d: [items], m: [items], r: [items]}}}`: per room every thing the bake drew (d), every one that is read
but not drawn (m, a drawn-as-the-wrong-thing one first, marked DISAGREE) and every parked row that names a thing no stage draws
(r, "Read, not drawn": toys sold, a picture on a wall), best first; nothing is cut, the card shows the first few and "+N more".
A drawn stand-in says what it stands in as ("kilns as pottery"); a size the reading names rides along ("trees (gigantic)").
An empty line is left out; a room with none is left out. `made` is a digest of the records, not a clock: the same records write the same bytes.
The client only shows these lines; nothing is decided there.

Ranking per item (higher first): landmark / hand note 100 > a named or unique prop 80 > entrance, mouth, door look 60 > land
feature (cliff, hill, fall, water) 50 > ground / ambience 30 > generic kit (tree, bush, boulder, rubble) 10.
"""
import glob
import gzip
import hashlib
import io
import json
import os
import re

import room_record_checks as chk
from bake.shared import vocab
from bake.shared.gzip_io import gzip_writer

SCHEMA = 1
TEXT_MAX = 40
READ_MAX = 60       # a parked row is a whole phrase; "never drop read data" wants its words
BUDGET_BYTES = 1_600_000

# Parked rows (story, view, lore, unreadable checks) are never drawn by any bake stage, so they are not "missing" by
# default. The one rule that lets one reach the Missing line: a parked *view* row counts when it names a built thing or a
# land feature from this list ("a gate into a filthy camp" does, "the road to the Shire" does not: a road and a far
# country are not a thing to draw here). A rule, not a list of rooms.
VIEW_THINGS = set(('gate gates wall walls tower towers camp castle fort fortress keep barn house hut huts bridge ruin ruins '
                   'statue monument fountain well mill farm village temple cave cliff hill hills mountain waterfall lake').split())
KIT = {'tree', 'bush', 'rubble', 'boulder_field', 'cleft', 'scree'}
SLOPE_WORD = {'S': 'slope', 'T': 'steep slope', 'C': 'cliff', 'L': 'ledge', 'F': 'flat'}
WATER_PARTS = ('water',)


def clean(s):
    """A reading's phrase without the leading article or the trailing "(where)"."""
    s = re.sub(r'\s*\([^)]*\)\s*$', '', chk.text(s)).strip()
    s = re.sub(r'^(a|an|the)\s+', '', s)
    return s.replace('_', ' ')


def fit(s, room=TEXT_MAX):
    s = ' '.join(s.split())
    s = s if len(s) <= room else s[:room].rsplit(' ', 1)[0] if ' ' in s[:room] else s[:room]
    return s.rstrip(' ,;:-')


def side_in(item):
    m = re.search(r'\((?:on the |to the |at the )?(?:[a-z ]*?)\b(north|east|south|west)\b', item.get('what', ''))
    return m.group(1) if m else ''


SIDE_WORDS = ('north', 'east', 'south', 'west')
SMALL_WORDS = ('the', 'and', 'for', 'its', 'off', 'out', 'all', 'one', 'two')


def stem_set(s):
    return {w[:4] for w in re.findall(r'[a-z]+', s.lower()) if len(w) > 2 and w not in SMALL_WORDS}


UNNAMED_KINDS = ('other', 'built')


def side_set(s):
    return {w for w in re.findall(r'[a-z]+', s.lower()) if w in SIDE_WORDS}


def shared_words(row, other):
    return (row['stems'] & other['stems']) - {w[:4] for w in row['sides'] | other['sides']}


def says_same(row, other):
    if row['unnamed']:
        return bool(row['sides'] & other['sides'])
    return bool(shared_words(row, other)) and len(row['stems'] & other['stems']) * 2 >= len(row['stems'])


def after_colon(what):
    return what.split(': ', 1)[1] if ': ' in what else what


def lost_detail(item, label):
    detail = [w for w in re.findall(r'[a-z]+', clean(item['what']).lower()) if w in chk.DETAIL]
    return ' '.join(detail)


# The builder a reading names, as the card says it (the user, 11-12: a Numenorean place wants the Numenorean wall kit, so
# the card shows whether the walls carry it). The first word of provenance.built_by; "natural" and "unknown" name none.
PEOPLE = {'numenorean': 'Númenórean', 'dwarven': 'dwarven', 'elven': 'elven', 'elven_noldor': 'Noldorin',
          'elven_silvan': 'Silvan', 'mannish': 'Mannish', 'mannish_bree': 'Bree-folk', 'mannish_dunlending': 'Dunlending',
          'mannish_hillmen': 'hillmen', 'mannish_woodmen': 'woodmen', 'mannish_beorning': 'Beorning', 'hobbit': 'hobbit',
          'orcish': 'orcish', 'trollish': 'troll'}


MOUTH_KINDS = ('cave', 'cave_system', 'mine', 'lair', 'den', 'burrow', 'nest', 'tunnel')    # found kinds whose way in is a mouth in rock or earth


WALLED = vocab.terrain("indoor")


def builder(item, terrain=None):
    """(rank, label, key) for a named builder of a walled room, or None. Ranked under the land features: on a walled
    room it is usually the first thing to say, outdoors it never shows."""
    if terrain not in WALLED or not item['what'].startswith('provenance.built_by:'):
        return None
    words = after_colon(item['what']).split()
    people = PEOPLE.get(words[0]) if words else None
    if not people:
        return None
    plain = item['drawn']['state'] in ('missing', 'generic')
    return 45, '%s walls%s' % (people, ' (plain kit)' if plain else ''), 'builder'


def describe(group, item, terrain=None):
    """(rank, label, key) for an item, or None where it is not worth a line."""
    what, state, value = item['what'], item['drawn']['state'], item['drawn'].get('value')
    src = item['source']
    if state == 'n/a':
        return None
    if state == 'parked' and parked_thing(what):
        return 40, fit(clean(after_colon(what)).removeprefix('into ').strip(), READ_MAX), 'thing'
    if group == 'culture':          # only a named builder reaches the card; the review list keeps every culture row
        return builder(item, terrain)
    if group == 'place':
        if what.startswith('mouth '):
            side = what.split()[1].rstrip(':')
            kind = value.split('/')[0] if isinstance(value, str) else ''
            # a building's way in is its entrance, not a mouth (87: "tower mouth east" for the Dwarven Guard Tower's archway)
            word = 'mouth' if (kind or 'cave') in MOUTH_KINDS else 'entrance'
            return 60, '%s %s %s' % (kind or 'cave', word, side), 'mouth'
        if what.startswith('landmark '):
            return 100, what[len('landmark '):], 'landmark'
        if what.startswith('hand: ') and what[6:] not in ('readings', 'layout_hand'):
            return 100, what[6:], 'hand'
        return None
    if group == 'entrances':
        m = re.match(r'exit (\w+) (\w+): (.*)', what)
        if not m or m.group(2) == 'kind':
            return None
        direction, field, look = m.groups()
        kind = value if isinstance(value, str) else field
        look = re.sub(r'\b(\w+) \1\b', r'\1', look)    # "long roots roots": the look, then the material
        return (10 if kind in ('heap', 'rubble') else 60), fit('%s %s: %s' % (kind, direction, look)), 'door:' + direction
    if group == 'objects':
        if src == 'rr-6:props' or what.startswith('built.'):
            phrase = clean(after_colon(what) if what.startswith('built.') else what)
            side = side_in(item)
            label = fit(phrase, TEXT_MAX - (len(side) + 1 if side and side not in phrase else 0)) + (' ' + side if side and side not in phrase else '')
            kit = value in KIT
            return (10 if kit else 70 if what.startswith('built.') else 80), label, 'obj'
        if src == 'rr-6:exits' or what.startswith('exit '):
            return None
        return None
    if group == 'growth':
        if what.startswith('vegetation.'):
            return 10, clean(after_colon(what)), 'growth'
        return None
    if group == 'ground':
        if state == 'generic' and value is None:
            return None
        if what.startswith('ground.cover'):
            return 30, '%s ground' % clean(after_colon(what)), 'ground'
        if what.startswith('ground.floor'):
            return 30, '%s floor' % clean(after_colon(what)), 'ground'
        return None
    if group == 'ambience':
        if what.startswith('ambience.particles'):
            return 30, '%s fall' % clean(after_colon(what)), 'particles'
        if what.startswith(('ambience.fog', 'light.look')):
            return 30, clean(after_colon(what)), 'amb'
        return None
    if group == 'water':
        if what.startswith('water.named'):
            return 50, 'the ' + clean(after_colon(what)).removeprefix('the ').strip(), 'water'
        return None if what.startswith('water.') and state == 'parked' else (50, clean(after_colon(what)), 'water')
    if group == 'land':
        if what.startswith('landform') and state != 'drawn':
            sides = value.rsplit(' ', 1)[-1] if isinstance(value, str) else ''
            tail = ' (sides %s)' % ('flat' if sides and set(sides) <= set('FS') else sides) if sides else ''
            why = re.match(r'(no face|not above|not below)', str(value))     # the land's own verdict (chk.landform_state(), FIX.499)
            if why:
                tail = ' (%s)' % {'no face': 'no face', 'not above': 'not above its neighbours', 'not below': 'not below its neighbours'}[why.group(1)]
            return 50, fit(what.split(' ', 1)[1].replace('_', ' '), TEXT_MAX - len(tail)) + tail, 'land'
        if what.startswith('exit ') and state == 'missing':
            return 50, fit(re.sub(r'^exit (\w+) seen: (.*)$', lambda m: '%s %s' % (clean(m.group(2)), m.group(1)), what)), 'land'
        return None
    if group == 'sides':
        if what.startswith('place.enclosure'):
            kind = clean(after_colon(what))
            tail = ' (no sides)' if state == 'missing' else ''
            return 50, '%s enclosure%s' % (kind, tail), 'fence' if kind == 'fenced' else 'enclosure'
        m = re.match(r'height (.*?)(?: high)? (north|east|south|west)$', what)
        if m:
            drawn = re.match(r'(\d+) u', str(value))
            tail = ' (%s u)' % drawn.group(1) if drawn else ''
            return 50, fit('%s cliff "%s"' % (m.group(2), m.group(1).replace('feet', 'ft')), TEXT_MAX - len(tail)) + tail, 'height'
        m = re.match(r'(\w+) (north|east|south|west)?$', what)
        if m:
            kind, side = m.group(1).replace('sheer_', '').replace('_', ' '), m.group(2) or ''
            name = kind + ('s' if kind == 'boulder' else '')
            if kind in ('boulders', 'boulder field'):
                return 10, ('boulders %s' % side).strip(), 'boulder'
            if kind in ('cleft', 'scree'):
                return 10, ('%s %s' % (kind, side)).strip(), 'cleft'
            if state == 'disagree' and '→' in str(value):
                shape = SLOPE_WORD.get(str(value).rsplit('→', 1)[-1], 'something else')
                return 50, '%s %s drawn as %s' % (side, kind, shape), 'cliff'
            return 50, ('%s %s' % (kind, side)).strip(), 'unnamed' if kind in UNNAMED_KINDS else 'cliff'
        return None
    if group == 'story':
        if state == 'parked' and what.startswith('view.') and stem_words(after_colon(what)) & VIEW_THINGS:
            side = what.split('.')[1].split(':')[0]
            return 40, fit('%s %s' % (clean(after_colon(what)).removeprefix('into ').strip(), side)), 'view'
        return None
    return None


def parked_thing(what):
    """Whether a parked row names a thing to put in a place (a decoration, wall, floor, what is sold, a notable object); a row about
    the people there (life.*), the weather or the lore is the game's or the bake's to read, not a thing missing from the room."""
    return what.startswith(('built.', 'services.sells', 'story.notable'))


def stem_words(s):
    return set(re.findall(r'[a-z]+', s.lower()))


def state_suffix(group, item, label):
    state = item['drawn']['state']
    if state == 'disagree':
        return ' (DISAGREE)'
    size = ' '.join(item.get('size') or []) if group in ('objects', 'growth') else ''
    if state == 'generic':
        value = item['drawn'].get('value')
        detail = ' '.join(w for w in (size, lost_detail(item, label)) if w) or (str(value) if isinstance(value, str) else '')
        standin = item['drawn'].get('as')
        if standin:     # drawn as another thing: "kilns as pottery"
            return ' as %s%s' % (standin, ' (%s)' % size if size else '')
        return ' (%s: generic)' % detail if detail else ' (generic)'
    return ' (%s)' % size if size and not set(size.split()) <= stem_words(label) else ''


def entries(record):
    """(line, rank, label+suffix, merge key, stems) for each item of the record worth a line; line is 'd' or 'm'."""
    out = []
    for group, items in record['groups'].items():
        for item in items:
            got = describe(group, item, record.get('terrain'))
            if not got:
                continue
            rank, label, key = got
            state = item['drawn']['state']
            if is_bridge(item):
                key = 'bridge'
            if state == 'parked':
                line = {'thing': 'r', 'view': 'm'}.get(key)
            else:
                line = 'd' if state in ('drawn', 'generic') else 'm' if state in ('missing', 'disagree') else None
            if not line:
                continue
            out.append({'line': line, 'rank': rank, 'text': fit(label, READ_MAX if line == 'r' else TEXT_MAX) + state_suffix(group, item, label), 'key': key,
                        'disagree': state == 'disagree', 'conf': item['conf'], 'stems': stem_set(label), 'sides': side_set(label),
                        'unnamed': key == 'unnamed'})
    return out


BRIDGE_PROPS = ('bridge', 'bridge_cross', 'drawbridge')


def is_bridge(item):
    """Whether the item is the room's bridge as its one drawer drew it (or failed to): the deck of the catalogue or a reading,
    the bridge over the room, or the baked bridge prop. The words name one bridge in several rows (the structures, the props,
    the crossing); the card says it once (FIX.491: the Last Bridge's three Drawn lines)."""
    drawn = item['drawn']
    return drawn.get('by') in chk.BRIDGE_SOURCES or (str(drawn.get('by', '')).startswith('props.json') and str(drawn.get('value')) in BRIDGE_PROPS)


def pick(rows, line):
    chosen = [r for r in rows if r['line'] == line]
    if line == 'd':
        # the ash on the ground and the ash in the air are one thing to say
        ash = [r for r in chosen if r['key'] in ('ground', 'particles')]
        if len(ash) == 2 and ash[0]['text'].split(' ')[0] == ash[1]['text'].split(' ')[0]:
            ground = next(r for r in ash if r['key'] == 'ground')
            ground['text'] = '%s+%s' % (ground['text'], next(r for r in ash if r['key'] == 'particles')['text'])
            chosen = [r for r in chosen if r['key'] != 'particles']
    chosen.sort(key=lambda r: (not r['disagree'], -r['rank'], -r['conf'], r['text']))
    kept = []
    for r in chosen:
        # one bridge, one line (is_bridge())
        if r['key'] == 'bridge' and any(k['key'] == 'bridge' for k in kept):
            continue
        # a fence read in the props, the structures and the enclosure is one missing thing
        if line == 'm' and any(shared_words(r, k) and len(r['stems'] & k['stems']) >= max(1, min(len(r['stems']), len(k['stems'])) // 2) and r['key'] in ('obj', 'fence', 'enclosure')
               and k['key'] in ('obj', 'fence', 'enclosure') for k in kept):
            continue
        kept.append(r)
    return kept


def room_entry(record):
    rows = entries(record)
    picked = {line: pick(rows, line) for line in ('d', 'm', 'r')}
    shown = picked['d'] + picked['m']
    # One thing, one line (FIX.490, the user at 104164 Trail along the Hedge: "how is the long hedge along north both drawn and
    # missing in this room??"): a missing item whose words a drawn item already says (half its stems or more) is the same thing read
    # twice, once as the side the bake drew and once as an object; it stays on Drawn. Drawn as the wrong thing is DISAGREE, kept.
    picked['m'] = [r for r in picked['m'] if r['disagree'] or not any(says_same(r, d) for d in picked['d'])]
    shown = picked['d'] + picked['m']
    found = {}
    for line in ('d', 'm', 'r'):
        got = picked[line]
        if line == 'r':     # a parked phrase whose words a drawn or missing item already says is on the card twice
            got = [r for r in got if not any(r['stems'] and len(r['stems'] & s['stems']) * 2 >= len(r['stems']) for s in shown)]
        if got:
            found[line] = [r['text'] for r in got]
    if record.get('fallbacks'):
        labels = []
        for item in record['fallbacks']:
            name = clean(item['drawn'])
            label = fit('%s %s' % (name, item['direction']))
            reason = 'fallback, storey mismatch' if item['kind'] == 'storeys' else 'fallback for ' + item['wanted']
            labels.append('%s (%s)' % (label, reason))
        found['d'] = labels + found.get('d', [])
    return found


def make(records_dir, out_path):
    paths = sorted(glob.glob(os.path.join(records_dir, '*.jsonl.gz')))
    digest = hashlib.sha256()
    rooms = {}
    for path in paths:
        with open(path, 'rb') as handle:
            raw = handle.read()
        digest.update(os.path.basename(path).encode() + b'\0' + raw)
        for line in gzip.decompress(raw).decode('utf-8').splitlines():
            if line.strip():
                record = json.loads(line)
                if 'fallbacks' not in record:
                    raise ValueError('rebuild room records before generating notes with model fallbacks')
                entry = room_entry(record)
                if entry:
                    rooms[record['key']] = entry
    data = {'schema': SCHEMA, 'made': 'records:' + digest.hexdigest()[:16], 'rooms': rooms}
    text = json.dumps(data, sort_keys=True, ensure_ascii=False, separators=(',', ':'))
    buf = io.BytesIO()
    with gzip_writer(buf, 'wt') as handle:
        handle.write(text)
    payload = buf.getvalue()
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    with open(out_path, 'wb') as handle:
        handle.write(payload)
    return len(rooms), len(payload)
