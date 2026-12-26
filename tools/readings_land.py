#!/usr/bin/env python3
"""The land reading (prompt lc-3, indemma-knowledge/prompts/land-canyons-lc3-2026-11-15.md): land cover, form of the land,
cut sides, trees, enclosure, floor (material and builder), road and ways in per room, from the room's words. The run itself is tools/claude_batch.py over a run
folder; this tool builds the folder, checks every answer and merges the checked answers into
data/overlays/readings_land.json.gz (a generated layer, a bake input; nothing in the game reads it).

  python3 tools/readings_land.py prepare RUN [--map=M] [--prompt=FILE] [--group=20] [--model=claude-sonnet-5-5]
                                         [--effort=low] [--keys=FILE] [--areas=A,B] [--no-earlier] [--max-dollars=D]
      writes RUN/system.txt (the prompt from its first `---` line on), RUN/in/land-NNNN.txt, requests.jsonl, manifest.json
      and job.json. Scope (lc-2): z 0 rooms of terrain FIELD HILLS MOUNTAINS BRUSH ROAD FOREST WATER SHALLOW RAPIDS, every INDOORS
      room (floor, builder, enclosure, ceiling, notice, props, way_in only), plus any other room except CITY UNDERWATER with an exit to
      a CAVERN or TUNNEL room. --max-dollars: refuse (exit 1, job.json keeps the limit) when the estimate is over it. Each room carries `earlier`: hints from the rr-6 readings and the older readings_*.json layers
      (landform verdict, vegetation, relief rows, ground/side/water/climb rows) that the reader may overrule.
  python3 tools/readings_land.py check RUN [--calibration=FILE] [--map=M]
      checks RUN/out/*.txt; writes report.json, missing.txt (request ids with a room still unanswered, for
      `claude_batch.py submit --only=... --redo`) and kept/ (the valid lines of those requests, so a retry keeps them)
  python3 tools/readings_land.py score --run=RUN --expected=FILE      (tools/lc_score.py: pass/fail per field against expectations)
  python3 tools/readings_land.py merge RUN [RUN ...] --out=data/overlays/readings_land.json.gz [--date=D]
      check inside; one entry per room with provenance; when the new answer is unknown the room's earlier data fills the
      field, tagged source "earlier". A run's job.json `date` stamps its entries; --date is the fallback.

Entry: {"reader": {"model", "prompt", "date", "input_hash"}, "cover": {...}, "form": [...], "sides": {...},
"rock": [...], "name_facts", "notice", "props", "trees", "enclosure", "ceiling_m", "floor", "way_in" (lc-2), "builder", "road" (lc-3), "source": {"cover": "earlier", ...} (only fields filled from earlier data), "discarded": [...]}.
"""
import argparse
import collections
import datetime
import glob
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.shared.keys import resolver
from bake.inputs import landform_facts  # noqa: E402
from bake.inputs import overlay_layer  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402
from bake.inputs import room_reading as rr  # noqa: E402
from bake.shared.gzip_io import gzip_writer  # noqa: E402
import claude_batch  # noqa: E402
from bake.surface import land_fields as lf  # noqa: E402
from bake.shared import vocab  # noqa: E402

OUT = os.path.join(rr.ROOT, 'data', 'overlays', 'readings_land.json.gz')
DEFAULT_PROMPT = os.path.join(store_paths.sibling_checkout('indemma-knowledge'), 'prompts', 'land-canyons-lc3-2026-11-15.md')
PROMPT_NAME = 'lc-3'
MODEL = 'claude-sonnet-5-5'

# --- The scope ---------------------------------------------------------------------------------------------------
SCOPE_TERRAIN = ('FIELD', 'HILLS', 'MOUNTAINS', 'BRUSH', 'ROAD', 'FOREST', 'WATER', 'SHALLOW', 'RAPIDS')
NOT_SCOPE = ('CITY', 'UNDERWATER')
INDOORS = 'INDOORS'      # in scope at any storey, answers floor, builder, enclosure, ceiling_m, notice, props, way_in only
WATER = vocab.terrain('water')
CAVE = ('CAVERN', 'TUNNEL')
OUT_PER_ROOM = 760     # lc-3: road, builder, floor material and accent size add about 60 tokens a room
# Older readings_*.json layers that say something about the land; the others (materials, skies, light ...) do not.
LAYERS = ('readings_ground', 'readings_sides', 'readings_water', 'readings_climbs', 'readings_place')
SD2_DIR = 'sides'      # the sides reading (sd-2) under the readings directory
HINT_CHARS = 700

# --- The closed vocabularies, copied from the prompt -------------------------------------------------------------
COVER_BASE = ('grass', 'meadow', 'turf', 'tall_grass', 'dry_grass', 'heath', 'crop_grain', 'crop_vegetables', 'orchard',
              'vineyard', 'crop_other', 'pasture', 'fallow', 'marsh_grass', 'mud', 'sand', 'dunes', 'salt', 'gravel', 'scree',
              'bare_earth', 'clay', 'loam', 'peat', 'chalk', 'bare_rock', 'ash', 'snow', 'leaf_litter', 'moss', 'unknown')
# lc-3: thorns split (thistles, nettles, brambles, roses); holly cut (a tree or bush, census surprise 4)
COVER_ACCENT = ('wildflowers', 'clover', 'named_bloom', 'bushes', 'hedge', 'thorns', 'thistles', 'nettles', 'brambles', 'roses',
                'thicket', 'weeds', 'bracken', 'gorse', 'reeds', 'boulders', 'stones', 'stumps', 'fallen_trees')
STATE = ('growing', 'harvested', 'fallow', 'withered', 'burnt', 'frozen', 'unknown')
FORM = ('hilltop', 'hillside', 'ridge', 'downs', 'pass', 'plateau', 'ledge', 'cliff_top', 'cliff_foot', 'valley_floor',
        'trench_floor', 'trench_rim', 'gully', 'hollow', 'flat', 'slope', 'riverbank', 'shore', 'unknown')
CUT = ('wall', 'drop', 'slope_up', 'slope_down', 'level', 'unknown')
SIDE_KIND = ('canyon', 'ravine', 'cliff', 'scarp', 'bank', 'hill', 'scree', 'none', 'unknown')
HEIGHT_CLASS = ('low', 'storey', 'high', 'immense', 'unknown')
MOUTH_SETTING = ('rock_face', 'hillside', 'outcrop', 'hole', 'fissure', 'arch', 'built', 'unknown')
MOUTH_ROCK = ('granite', 'limestone', 'chalk', 'sandstone', 'basalt', 'slate', 'grey_rock', 'dark_rock', 'red_rock', 'earth',
              'unknown')
ROCK_FAMILY = ('granite', 'limestone', 'chalk', 'sandstone', 'dark_rock', 'slate_shale', 'clay', 'earth_bank', 'peat', 'ice',
               'grey_rock', 'unknown')
TINT = ('grey', 'black', 'white', 'red', 'brown', 'yellow', 'green', None)
CONFS = (0.9, 0.7, 0.4, 0.2)
CONF_FIX = {0.8: 0.7, 0.5: 0.4, 0.3: 0.2}
QUOTE_WORDS = 15   # lc-2 pilot r2: 17 right answers ("The scarp is cut with many small channels - too steep to climb") fell at 10
REQUIRED = ('form', 'notice')   # every room answers them; `unknown` / worth `none` is an answer, a missing row is not
LETTER = {'north': 'n', 'east': 'e', 'south': 's', 'west': 'w', 'up': 'u', 'down': 'd'}

# What a quote of a cover must hold (the FEAT.196 P0 vocabulary data/vocab/land_cover.json when it exists; until then
# the words in the prompt's parentheses). A 0.9/0.7 quote with none of its cover's words is lowered to 0.4; a 0.4 one is discarded.
COVER_WORDS = {
    'grass': r'grass|lawn|plain|green|field|heath', 'meadow': r'meadow|grassland|field|grass|flower|plain',
    'turf': r'turf|sward|lawn|grass|cropped|grazed|springy', 'tall_grass': r'grass|prairie|tall|high|long',
    'dry_grass': r'grass|dry|brown|withered|yellow|wiry|tough|coarse|straw', 'heath': r'heath|heather|moor',
    'crop_grain': r'wheat|barley|oat|rye|corn|grain|stubble|harvest|stalk', 'crop_vegetables': r'vegetable|potato|cabbage|turnip|bean|garden',
    'orchard': r'orchard|apple|pear|cherry|plum|fruit|tree', 'vineyard': r'vine|grape', 'crop_other': r'cultivat|plough|furrow|crop|farm|field',
    'pasture': r'pasture|graz|hay|paddock|herd|meadow|grass', 'fallow': r'fallow|overgrown|once|stubble|weed|abandon|field',
    'marsh_grass': r'marsh|bog|fen|mire|soggy|wet|swamp|reed', 'sand': r'sand|beach',
    'mud': r'mud|silt|mire|wet|ooze|sludge', 'dunes': r'dune|drift', 'salt': r'salt', 'scree': r'scree|talus|loose|slide|shale',
    'clay': r'clay|red earth', 'loam': r'loam|soil|plough|plow|till|furrow|earth', 'peat': r'peat|black earth|turf',
    'chalk': r'chalk|white', 'gravel': r'gravel|pebble|stone|stony|rock|scree|boulder|shingle', 'bare_earth': r'dust|parched|cracked|earth|soil|bare|dirt|barren|dry|ground',
    'bare_rock': r'rock|stone|boulder|shelf|outcrop', 'ash': r'ash|burnt|burned|charred|scorch|cinder', 'snow': r'snow|drift',
    'leaf_litter': r'leaves|leaf|needle|litter|forest floor', 'moss': r'moss|lichen',
}
SIGNAL = {name: re.compile(words, re.I) for name, words in COVER_WORDS.items()}
DIRECTION_WORD = re.compile(r'north|south|east|west|either side|both sides|all sides|other direction|all direction|surround|walls? of|'
                            r'\bside\b|all around', re.I)

EARLIER_FORM, EARLIER_BASIS = lf.EARLIER_FORM, lf.EARLIER_BASIS   # the rr-6 landform -> form map lives in land_fields (land_world reads it too)
EARLIER_COVER = {'grass': 'grass', 'flowers': 'meadow'}


def fold(text):
    return ' '.join((text or '').split())


# --- The scope and the records ------------------------------------------------------------------------------------

def in_scope(mm, i):
    r = mm[i]
    if rr.blank(r) or r['terrain'] in NOT_SCOPE:
        return False
    if r['terrain'] == INDOORS or (r['terrain'] in SCOPE_TERRAIN and r['at'][2] == 0):
        return True
    return any(mm[t]['terrain'] in CAVE for d in rr.exit_dirs(r) for t in r['exs'][d] if t in mm)


def ordered(mm, ids):
    """Rooms in the order of the readings: by area slug, then the walk order inside the area."""
    near = rr.neighbours(mm)
    by_area = collections.defaultdict(list)
    for i in ids:
        by_area[rr.area_of(mm, i)].append(i)
    out = []
    for area in sorted(by_area, key=lambda a: (rr.slug(a), a)):
        want = set(by_area[area])
        every = [i for i in rr.areas(mm).get(area, []) if i in want] if area else sorted(want)
        walk = [i for i in rr.area_order(mm, every, near) if i in want]
        rest = sorted(want - set(walk))
        out.append((area, walk + rest))
    return out


def groups(areas, size):
    """Groups of `size` rooms that do not straddle an area unless the remainder is under 5."""
    out = []
    for area, ids in areas:
        chunks = [ids[k:k + size] for k in range(0, len(ids), size)]
        if len(chunks) > 1 and len(chunks[-1]) < 5:
            last = chunks.pop()
            chunks[-1] = chunks[-1] + last
        out.extend(chunks)
    return out


def layer_rows(layers_dir):
    rows = {}
    for name in LAYERS:
        path = os.path.join(layers_dir, name + '.json')
        if os.path.exists(path):
            rows[name] = store_paths.read_json(path).get('rooms', {})
    return rows


def earlier_of(reading, layers, key, sd2=None):
    """The hint block of a room: the rr-6 reading's landform verdict, vegetation, relief and ground rows, and the older
    layers' rows. Returns {} when nothing is known."""
    out = {}
    if reading:
        v = (reading.get('verdicts') or {})
        if v.get('landform'):
            out['landform'] = v['landform']
        for name in ('elevation', 'ground'):
            if v.get(name):
                out[name] = v[name]
        rows = [f for f in reading.get('features') or [] if isinstance(f, list) and len(f) >= 3
                and ((f[0] == 'vegetation' and f[1] in ('grass', 'flowers', 'undergrowth', 'none'))
                     or (f[0] == 'relief') or (f[0] == 'ground' and f[1] in ('cover', 'path')))]
        if rows:
            out['rows'] = rows[:8]
    for name, rooms in layers.items():
        if key in rooms:
            out[name] = rooms[key]
    if sd2:
        rows = [[r.get('side'), r.get('kind'), r.get('where'), r.get('height'), r.get('rock')] for r in sd2.get('sides') or []
                if isinstance(r, dict)]
        if rows or sd2.get('self'):
            out['sd2'] = {'sides': rows[:6], 'on': (sd2.get('self') or {}).get('on')}
    while len(json.dumps(out, ensure_ascii=False)) > HINT_CHARS and out.get('rows'):
        out['rows'] = out['rows'][:-1] or None
        if not out['rows']:
            del out['rows']
    return out


# --- prepare ------------------------------------------------------------------------------------------------------

def split_prompt(text):
    """(version, the part the reader gets): everything after the first `---` line of the prompt file."""
    m = re.search(r'\blc-\d+\b', text.split('\n', 1)[0])
    body = text.split('\n---\n', 1)
    if len(body) != 2:
        raise SystemExit('the prompt has no --- line')
    return (m.group(0) if m else PROMPT_NAME), body[1].strip() + '\n'


HEADER = ('Write one JSON line for each of these %d rooms, in this order.\n\n'
          'A room\'s `earlier` object, where present, holds hints from earlier readings (rr-6 landform, vegetation and relief '
          'rows, older layers). They are hints, not facts: overrule them where this room\'s own words say otherwise, and '
          'quote only this room\'s own name, description or note.\n\n')


def build_run(mm, keys, ids, run, prompt_text, group, model, effort, readings, layers, sd2=None, max_dollars=None):
    version, system = split_prompt(prompt_text)
    areas = ordered(mm, ids)
    os.makedirs(os.path.join(run, 'in'), exist_ok=True)
    with open(os.path.join(run, 'system.txt'), 'w', encoding='utf-8') as f:
        f.write(system)
    records, manifest, requests = {}, {}, []
    for chunk in groups(areas, group):
        rid = 'land-%04d' % (len(requests) + 1)
        lines = []
        for i in chunk:
            rec = rr.record(mm, keys, i, lean=True)
            rec.pop('contents', None)
            hints = earlier_of(readings.get(keys[i]), layers, keys[i], (sd2 or {}).get(keys[i]))
            if hints:
                rec['earlier'] = hints
            records[keys[i]] = rec
            lines.append(json.dumps({k: v for k, v in rec.items() if k != 'text_hash'}, ensure_ascii=False,
                                    separators=(',', ':')))
        with open(os.path.join(run, 'in', rid + '.txt'), 'w', encoding='utf-8') as f:
            f.write((HEADER % len(chunk)) + '\n'.join(lines) + '\n')
        manifest[rid] = {'keys': [keys[i] for i in chunk]}
        requests.append({'id': rid, 'file': 'in/%s.txt' % rid, 'out_tokens': OUT_PER_ROOM * len(chunk)})
    with open(os.path.join(run, 'requests.jsonl'), 'w', encoding='utf-8') as f:
        for r in requests:
            f.write(json.dumps(r) + '\n')
    with open(os.path.join(run, 'manifest.json'), 'w', encoding='utf-8') as f:
        json.dump({'prompt': version, 'requests': manifest, 'inputs': records}, f, ensure_ascii=False, indent=1)
        f.write('\n')
    job = {'model': model, 'effort': effort, 'max_tokens': 16000, 'system_file': 'system.txt', 'out_tokens': 8000,
           'date': datetime.date.today().isoformat(),
           'note': 'land reading %s (cover, form, sides, rock, name_facts, notice, props, trees, enclosure, ceiling, floor, builder, road, way_in), %d rooms a request, tools/readings_land.py prepare'
                   % (version, group)}
    if max_dollars:
        job['max_dollars'] = max_dollars
    with open(os.path.join(run, 'job.json'), 'w', encoding='utf-8') as f:
        json.dump(job, f, indent=1)
        f.write('\n')
    tokens_in, tokens_out, dollars = claude_batch.estimate(run, job, system, requests)
    return len(records), len(requests), tokens_in, tokens_out, dollars


def cmd_prepare(a):
    mm = rr.load(a.map)
    keys, index = rr.by_key(mm)
    if a.terrains:
        want = {t.strip().upper() for t in a.terrains.split(',')}
        ids = [i for i in mm if not rr.blank(mm[i]) and mm[i]['terrain'] in want]
    else:
        ids = [i for i in mm if in_scope(mm, i)]
    if a.keys:
        with open(a.keys, encoding='utf-8') as f:
            wanted = {line.strip() for line in f if line.strip()}
        resolve = resolver(mm, own=True)
        wanted_ids = {resolve(key) for key in wanted}
        ids = [i for i in ids if i in wanted_ids]
    if a.areas:
        want = {x.strip() for x in a.areas.split(',')}
        ids = [i for i in ids if rr.area_of(mm, i) in want]
    with open(a.prompt, encoding='utf-8') as f:
        prompt_text = f.read()
    readings = {} if a.no_earlier else rr.stored_readings([rr.READINGS])
    layers = {} if a.no_earlier else layer_rows(os.path.join(rr.ROOT, 'data', 'overlays'))
    sd2 = {} if a.no_earlier else rr.stored_readings([os.path.join(rr.READINGS, SD2_DIR)])
    n, req, tin, tout, dollars = build_run(mm, keys, ids, a.run, prompt_text, a.group, a.model, a.effort, readings, layers,
                                           sd2, a.max_dollars)
    print('%d rooms in %d requests into %s; about %d input and %d output tokens (thinking not counted), $%.2f at the batch '
          'price (%s)' % (n, req, a.run, tin, tout, dollars, a.model))
    if a.max_dollars and dollars > a.max_dollars:
        print('REFUSED: the estimate is over the --max-dollars limit of $%.2f; the run folder is not to be submitted' % a.max_dollars)
        return 1
    return 0


# --- check --------------------------------------------------------------------------------------------------------

class Room:
    """One room's checked answers and the reasons for the discarded ones."""

    def __init__(self, record):
        self.record = record
        self.text = fold(' '.join((record.get('name') or '', record.get('description') or '', record.get('note') or '')))
        self.name = fold(record.get('name'))
        self.exits = {LETTER[d]: e for d, e in (record.get('exits') or {}).items() if d in LETTER}
        self.discards = []
        self.counts = collections.Counter()
        self.confs = collections.defaultdict(collections.Counter)

    def drop(self, field, reason):
        self.discards.append('%s: %s' % (field, reason))

    def quote(self, field, conf, quote, allow95=False, text=None, min_words=2, max_words=QUOTE_WORDS):
        """(conf, quote) after the quote rule, or None with the room's discard recorded. `allow95`: the name_facts tier
        (0.95, the quote must be in `text`, the room's NAME); `min_words` 1 for a one-word name; `max_words` 25 for a prop's
        whole sentence."""
        if conf in CONF_FIX:
            conf = CONF_FIX[conf]
        if conf == lf.NAME_CONF and not allow95:      # the name tier outside name_facts: the text's own top tier
            conf = 0.9
        if conf not in CONFS and not (allow95 and conf == lf.NAME_CONF):
            self.drop(field, 'conf')
            return None
        if conf == 0.2:
            return conf, None
        if quote is None or quote == '':
            if conf == 0.4:
                return conf, None
            self.drop(field, 'quote_missing')
            return None
        if not isinstance(quote, str):
            self.drop(field, 'quote_missing')
            return None
        q = fold(quote)
        if conf in (0.95, 0.9, 0.7) and not min_words <= len(q.split()) <= max_words:
            self.drop(field, 'quote_length')
            return None
        if q not in (self.text if text is None else text):
            self.drop(field, 'quote_not_found')
            return None
        return conf, q


def number(x):
    return isinstance(x, (int, float)) and not isinstance(x, bool)


def check_base(room, rows):
    if not isinstance(rows, list):
        room.drop('cover.base', 'shape')
        return []
    good = []
    for row in rows:
        if not (isinstance(row, list) and len(row) == 4 and row[0] in COVER_BASE and number(row[1]) and number(row[2])):
            room.drop('cover.base', 'vocabulary')
            continue
        got = room.quote('cover.base', row[2], row[3])
        if got is None:
            continue
        conf, quote = got
        if row[0] != 'unknown' and quote is not None and not SIGNAL[row[0]].search(quote):
            room.counts['base_word_miss'] += 1
            if conf == 0.4:
                room.drop('cover.base', 'base_word_miss')
                continue
            conf = 0.4
        good.append([row[0], float(row[1]), conf, quote])
    if len(good) > 2:
        room.drop('cover.base', 'shares')
        return []
    if good and abs(sum(r[1] for r in good) - 1.0) > 0.01:
        total = sum(r[1] for r in good)
        if total <= 0:
            room.drop('cover.base', 'shares')
            return []
        for r in good:
            r[1] = round(r[1] / total, 2)
        room.counts['shares_normalised'] += 1
    return good


def check_cover(room, cover):
    empty = {'base': [], 'accents': [], 'state': 'unknown'}
    if not isinstance(cover, dict):
        room.drop('cover', 'shape')
        return empty
    base = check_base(room, cover.get('base') or [])
    accents = []
    for row in cover.get('accents') or []:
        if not (isinstance(row, list) and len(row) == 5 and row[0] in COVER_ACCENT and row[2] in lf.SIZE and number(row[3])):
            room.drop('cover.accents', 'vocabulary')
            continue
        got = room.quote('cover.accents', row[3], row[4])
        if got:
            accents.append([row[0], lf.check_accent_amount(room, row[1]), lf.accent_size(room, row[2], got[1], row[0]), got[0], got[1]])
    state = cover.get('state', 'unknown')
    if state not in STATE:
        room.drop('cover.state', 'vocabulary')
        state = 'unknown'
    if room.record.get('terrain') in WATER and (base or accents):
        room.drop('cover', 'cover_on_water')
        return empty
    return {'base': base, 'accents': accents, 'state': state}


def check_form(room, row):
    if not (isinstance(row, list) and len(row) == 3 and row[0] in FORM and number(row[1])):
        room.drop('form', 'vocabulary')
        return None
    got = room.quote('form', row[1], row[2])
    return [row[0], got[0], got[1]] if got else None


def check_sides(room, sides):
    out = {}
    for d, row in (sides or {}).items() if isinstance(sides, dict) else ():
        field = 'sides.%s' % d
        if d not in 'nesw' or len(d) != 1:
            room.drop(field, 'direction')
            continue
        if not (isinstance(row, list) and len(row) == 5 and row[0] in CUT and row[1] in SIDE_KIND and number(row[3])):
            room.drop(field, 'vocabulary')
            continue
        height = 'unknown' if row[2] is None else row[2]      # a slope with no height said: r2 dropped two right rows for null
        if not ((number(height) and 1 <= height <= 2000) or height in HEIGHT_CLASS):
            room.drop(field, 'vocabulary')
            continue
        if row[1] == 'none' and row[0] != 'level':
            room.drop(field, 'vocabulary')
            continue
        got = room.quote(field, row[3], row[4])
        if not got:
            continue
        conf, quote = got
        if conf in (0.9, 0.7) and not DIRECTION_WORD.search(quote):
            room.counts['side_no_direction_word'] += 1      # counted for the hand check; the row keeps its direction and conf
        out[d] = [row[0], row[1], height, conf, quote]
    return out


def check_rock(room, row):
    if not (isinstance(row, list) and len(row) == 4 and row[0] in ROCK_FAMILY and row[1] in TINT and number(row[2])):
        room.drop('rock', 'vocabulary')
        return None
    got = room.quote('rock', row[2], row[3])
    return [row[0], row[1], got[0], got[1]] if got else None


CONF_AT = {'form': 1, 'rock': 2, 'notice': 3, 'trees': 5, 'enclosure': 2, 'ceiling_m': 1, 'floor': 2, 'builder': 1}


def check_answer(record, answer):
    """(the checked answer, the Room with discards and counts). A field that fails is absent (or empty) in the result."""
    room = Room(record)
    out = {'cover': check_cover(room, answer.get('cover')), 'sides': check_sides(room, answer.get('sides')),
           'name_facts': lf.check_name_facts(room, answer.get('name_facts'), FORM), 'props': lf.check_props(room, answer.get('props')),
           'way_in': lf.check_way_in(room, answer.get('way_in'), LETTER)}
    road = lf.check_road(room, answer.get('road'), COVER_BASE)
    if road:
        out['road'] = road
    for name, fn in (('form', check_form), ('rock', check_rock), ('notice', lf.check_notice), ('trees', lf.check_trees),
                     ('enclosure', lf.check_enclosure), ('ceiling_m', lf.check_ceiling), ('floor', lf.check_floor),
                     ('builder', lf.check_builder)):
        if name in REQUIRED and not answer.get(name):
            room.drop(name, 'required_missing')
            room.counts['missing_' + name] += 1
            continue
        row = fn(room, answer.get(name))
        if row:
            out[name] = row
    if record.get('terrain') == INDOORS:
        for name in (('rock', 'trees', 'road') if record.get('deathtrap') else ('form', 'rock', 'trees', 'road')):
            if out.pop(name, None):
                room.counts['indoors_' + name] += 1
        if out['cover']['base'] or out['cover']['accents'] or out['sides']:
            room.counts['indoors_land'] += 1
        out.update(cover={'base': [], 'accents': [], 'state': 'unknown'}, sides={})
    for name, row in out.items():
        if name in CONF_AT:
            room.confs[name][row[CONF_AT[name]]] += 1
        elif name in ('sides', 'way_in', 'name_facts'):
            for r in row.values():
                room.confs[name][r[3] if name == 'sides' else r[1]] += 1
        elif name == 'props':
            for r in row:
                room.confs[name][r[3]] += 1
        elif name == 'cover':
            for r in row['base']:
                room.confs['cover'][r[2]] += 1
        elif name == 'road':
            room.confs['road'][row['surface'][2]] += 1
    return out, room


def parse_text(text):
    """([answer objects], lines that did not parse): one JSON object a line; a code fence or blank line is skipped."""
    rows, bad = [], 0
    for line in text.splitlines():
        line = line.strip().rstrip(',')
        if not line or line.startswith('```'):
            continue
        try:
            d = json.loads(line)
        except ValueError:
            bad += 1
            continue
        if isinstance(d, dict) and isinstance(d.get('key'), str):
            rows.append(d)
        else:
            bad += 1
    return rows, bad


def read_dir(path):
    out = []
    for name in sorted(glob.glob(os.path.join(path, '*.txt'))):
        with open(name, encoding='utf-8') as f:
            out.append((os.path.basename(name)[:-4], f.read()))
    return out


def check_run(run):
    """Checks RUN/out (and RUN/kept, valid lines kept from an earlier round). Returns the result dict:
    answers {key: checked}, rooms {key: Room}, missing {key}, bad, report."""
    manifest = store_paths.read_json(os.path.join(run, 'manifest.json'))
    inputs = manifest['inputs']
    owner = {k: rid for rid, r in manifest['requests'].items() for k in r['keys']}
    raw = {}
    bad = 0
    for sub in ('kept', 'out'):
        for _, text in read_dir(os.path.join(run, sub)):
            rows, b = parse_text(text)
            if sub == 'out':
                bad += b
            for d in rows:
                if d['key'] in owner:
                    raw[d['key']] = d
                else:
                    bad += 1
    answers, rooms, discards, counts = {}, {}, collections.Counter(), collections.Counter()
    confs = collections.defaultdict(collections.Counter)
    shares, forms, sides_cut, notices = collections.Counter(), collections.Counter(), collections.Counter(), collections.Counter()
    floors, enclosures, way_ins = collections.Counter(), collections.Counter(), collections.Counter()
    materials, builders, roads, sizes = collections.Counter(), collections.Counter(), collections.Counter(), collections.Counter()
    for key, d in raw.items():
        checked, room = check_answer(inputs[key], d)
        answers[key], rooms[key] = checked, room
        for text in room.discards:
            discards[text.split(': ', 1)[1]] += 1
        counts.update(room.counts)
        for field, c in room.confs.items():
            confs[field].update(c)
        for r in checked['cover']['base']:
            shares[r[0]] += r[1]
        if 'form' in checked:
            forms[checked['form'][0]] += 1
        for r in checked['sides'].values():
            sides_cut[r[0] + '/' + r[1]] += 1
        if 'notice' in checked:
            notices[checked['notice'][2]] += 1
        if 'floor' in checked:
            floors[checked['floor'][0]] += 1
            materials[checked['floor'][1]] += 1
        if 'builder' in checked:
            builders[checked['builder'][0]] += 1
        if 'road' in checked:
            roads[checked['road']['surface'][0]] += 1
        for r in checked['cover']['accents']:
            sizes[r[2]] += 1
        if 'enclosure' in checked:
            enclosures[checked['enclosure'][0]] += 1
        for r in checked['way_in'].values():
            way_ins[r[0]] += 1
    missing = sorted(set(inputs) - set(raw))
    report = {'rooms': len(inputs), 'answered': len(raw), 'missing': len(missing), 'bad_lines': bad,
              'discards': dict(discards), 'counts': dict(counts),
              'conf': {f: {str(k): v for k, v in sorted(c.items())} for f, c in confs.items()},
              'cover_share_by_base': {k: round(v, 1) for k, v in shares.most_common()}, 'form': dict(forms.most_common()),
              'side_rows_per_cut': dict(sides_cut.most_common()), 'notice_worth': dict(notices.most_common()),
              'floor': dict(floors.most_common()), 'enclosure': dict(enclosures.most_common()),
              'way_in': dict(way_ins.most_common()), 'floor_material': dict(materials.most_common()),
              'builder': dict(builders.most_common()), 'road_surface': dict(roads.most_common()),
              'accent_size': dict(sizes.most_common())}
    return dict(answers=answers, rooms=rooms, missing=missing, owner=owner, raw=raw, report=report, manifest=manifest)


def print_report(report):
    print('rooms %(rooms)d, answered %(answered)d, missing %(missing)d, lines that did not parse %(bad_lines)d' % report)
    total = sum(report['discards'].values())
    print('discards %d: %s' % (total, ', '.join('%s %d' % kv for kv in sorted(report['discards'].items())) or 'none'))
    print('counts', json.dumps(report['counts'], sort_keys=True))
    for field in ('conf', 'cover_share_by_base', 'form', 'side_rows_per_cut', 'notice_worth', 'floor', 'enclosure', 'way_in',
                  'floor_material', 'builder', 'road_surface', 'accent_size'):
        print(field, json.dumps(report.get(field, {}), sort_keys=True))


def write_missing(run, result):
    manifest = result['manifest']
    ids = sorted({result['owner'][k] for k in result['missing']})
    with open(os.path.join(run, 'missing.txt'), 'w', encoding='utf-8') as f:
        f.write(''.join(i + '\n' for i in ids))
    with open(os.path.join(run, 'missing_keys.txt'), 'w', encoding='utf-8') as f:
        f.write(''.join(k + '\n' for k in result['missing']))
    kept = os.path.join(run, 'kept')
    os.makedirs(kept, exist_ok=True)
    for rid in ids:
        lines = [json.dumps(result['raw'][k], ensure_ascii=False) for k in manifest['requests'][rid]['keys'] if k in result['raw']]
        with open(os.path.join(kept, rid + '.txt'), 'w', encoding='utf-8') as f:
            f.write(''.join(l + '\n' for l in lines))
    with open(os.path.join(run, 'report.json'), 'w', encoding='utf-8') as f:
        json.dump(result['report'], f, indent=1, sort_keys=True)
        f.write('\n')
    return ids


def cmd_check(a):
    if a.calibration:
        return calibration(a)
    result = check_run(a.run)
    ids = write_missing(a.run, result)
    print_report(result['report'])
    print('%d requests have a room without an answer: %s/missing.txt (retry: claude_batch.py submit %s --only=%s/missing.txt '
          '--redo --yes; the valid answers are kept in kept/)' % (len(ids), a.run, a.run, a.run))
    return 0


def calibration(a):
    """The checks over CALIBRATION.jsonl against the live map's texts; each row's `_expect.discards` must be met."""
    mm = rr.load(a.map)
    keys, _ = rr.by_key(mm)
    resolve = resolver(mm, own=True)
    failed = 0
    with open(a.calibration, encoding='utf-8') as f:
        rows = [json.loads(line) for line in f if line.strip()]
    for row in rows:
        i = resolve(row['key'])
        if i is None:
            print('%s: not in the map' % row['key'])
            failed += 1
            continue
        record = rr.record(mm, keys, i, lean=True)
        _, room = check_answer(record, row)
        want = row.get('_expect', {}).get('discards', 0)
        ok = len(room.discards) == want
        failed += not ok
        print('%-12s discards %d (expected %d) %s %s' % (row['key'], len(room.discards), want, 'ok' if ok else 'FAIL',
                                                          '; '.join(room.discards)))
    return 1 if failed else 0


# --- merge --------------------------------------------------------------------------------------------------------

def earlier_fill(record, entry, hints, text):
    """Fills what the new pass left unknown from the earlier data; returns the fields filled (tagged source "earlier")."""
    filled = {}
    if not hints:
        return filled
    form = entry.get('form')
    land = (hints.get('landform') or [None, None, None])
    if (not form or form[0] == 'unknown') and land[0] in EARLIER_FORM and land[1] in EARLIER_BASIS:
        quote = land[2] if isinstance(land[2], str) and fold(land[2]) in text else None
        entry['form'] = [EARLIER_FORM[land[0]], EARLIER_BASIS[land[1]], quote]
        filled['form'] = 'earlier'
    cover = entry.get('cover') or {}
    if record.get('terrain') not in WATER and not [r for r in cover.get('base', []) if r[0] != 'unknown']:
        for row in hints.get('rows') or []:
            if row[0] == 'vegetation' and row[1] in EARLIER_COVER and isinstance(row[3], str) and row[3] != 'none':
                quote = row[4] if len(row) > 4 and isinstance(row[4], str) and fold(row[4]) in text else None
                entry['cover'] = {'base': [[EARLIER_COVER[row[1]], 1.0, 0.4 if row[2] == 'stated' else 0.2, quote]],
                                  'accents': cover.get('accents', []), 'state': cover.get('state', 'unknown')}
                filled['cover'] = 'earlier'
                break
    sides = entry.setdefault('sides', {})
    for row in hints.get('rows') or []:
        if landform_facts.is_relief_cliff(row) and row[-2] in EARLIER_BASIS:
            quote = landform_facts.quote_of(row)
            cut = 'wall' if row[1] == 'cliff' else 'drop'
            for letter in landform_facts.sides_of(' '.join(str(x) for x in row[2:3] + [quote])):
                if letter not in sides:
                    q = quote if fold(quote) in text else None
                    sides[letter] = [cut, 'cliff', 'unknown', 0.4, q]
                    filled['sides.' + letter] = 'earlier'
    return filled


def merge(runs, date=None, model=MODEL):
    entries = {}
    for run in runs:
        result = check_run(run)
        version = result['manifest']['prompt']
        job = store_paths.read_json(os.path.join(run, 'job.json'))
        run_date = job.get('date') or date
        for key, checked in result['answers'].items():
            record = result['manifest']['inputs'][key]
            entry = {'reader': {'model': job.get('model', model), 'prompt': version, 'date': run_date,
                                'input_hash': record.get('text_hash')},
                     'cover': checked['cover'], 'sides': checked['sides'], 'way_in': checked['way_in'],
                     'name_facts': checked['name_facts'], 'props': checked['props'], 'discarded': result['rooms'][key].discards}
            for name in ('form', 'rock', 'notice', 'trees', 'enclosure', 'ceiling_m', 'floor', 'builder', 'road'):
                if name in checked:
                    entry[name] = checked[name]
            filled = earlier_fill(record, entry, record.get('earlier'), result['rooms'][key].text)
            if filled:
                entry['source'] = filled
            entries[key] = entry
    return entries


def cmd_merge(a):
    entries = merge(a.runs, a.date)
    comment = ['GENERATED by tools/readings_land.py merge (prompt lc-3, the land reading): per room cover, form, sides, rock, name_facts, notice, props, trees, enclosure, ceiling, floor, builder, road and way_in, '
               'each answer quoted and checked; fields filled from earlier data are tagged in `source`. A bake input, not a game layer. '
               'Never edit by hand: run the tool again.', 'Rooms written: %d.' % len(entries)]
    data = overlay_layer.layer(comment, rooms=entries)
    if a.out.endswith('.gz'):
        with gzip_writer(a.out + '.tmp', 'wt') as handle:
            handle.write(overlay_layer.text(data))
        os.replace(a.out + '.tmp', a.out)
    else:
        overlay_layer.write_layer(a.out, data)
    print('wrote %s (%d rooms)' % (a.out, len(entries)))
    return 0


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    sub = ap.add_subparsers(dest='cmd', required=True)
    p = sub.add_parser('prepare')
    p.add_argument('run')
    p.add_argument('--map', default=store_paths.map_path())
    p.add_argument('--prompt', default=DEFAULT_PROMPT)
    p.add_argument('--group', type=int, default=20)
    p.add_argument('--model', default=MODEL)
    p.add_argument('--effort', default='low')
    p.add_argument('--keys')
    p.add_argument('--terrains', help='rooms of these map terrains at any storey, instead of the default scope '
                                      '(e.g. INDOORS,CITY,TUNNEL,CAVERN for the floors run)')
    p.add_argument('--areas')
    p.add_argument('--no-earlier', action='store_true')
    p.add_argument('--max-dollars', type=float)
    p.set_defaults(fn=cmd_prepare)
    p = sub.add_parser('check')
    p.add_argument('run', nargs='?')
    p.add_argument('--calibration')
    p.add_argument('--map', default=store_paths.map_path())
    p.set_defaults(fn=cmd_check)
    p = sub.add_parser('score')
    p.add_argument('--run', required=True)
    p.add_argument('--expected', required=True)
    p.set_defaults(fn=lambda a: __import__('lc_score').run(a.run, a.expected))
    p = sub.add_parser('merge')
    p.add_argument('runs', nargs='+')
    p.add_argument('--out', default=OUT)
    p.add_argument('--date', default=datetime.date.today().isoformat())
    p.set_defaults(fn=cmd_merge)
    a = ap.parse_args(argv)
    return a.fn(a)


if __name__ == '__main__':
    sys.exit(main())
