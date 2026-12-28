#!/usr/bin/env python3
"""The room reading (TODO R.5): batches for the readers, and the checks of what they wrote.

docs/current/map-knowledge.md, "Room readings" is the design: the schema, the prompt, the storage and the run. This tool does the mechanical
parts around the reading, never the reading itself:

  plan     lists every area with its rooms (outdoor and indoor), the batches they make at --batch rooms a batch,
           whether it has a lore card, and with --skip-done how many rooms are read already.
  prepare  writes batches. One batch (--seed or --keys, --out): the rooms as JSON, as the pilot's were. A whole area
           (--area=X --all --out-dir=DIR; --area=all for every area): the area walked breadth-first from its
           best-connected room, its outdoor rooms first, cut into batches of --batch rooms (--batch-indoor for the indoor ones); each batch is ONE text
           file a reader opens: the prompt, the area's lore card and the rooms, a JSON object a line. DIR/batches.json
           lists them for the runner. --skip-done=DIR leaves out the rooms a reading in DIR already covers with the
           room's current text hash and a prompt version of --since (rr-4) or later. An area with fewer rooms
           left than half a batch rides in the next area's batch (with both lore cards): no tiny batches.
           --batch=80 is fine for outdoor rooms: the runner tells a reader to write in parts. --keys-file=FILE (with --area=all) reads only
           the rooms whose keys the file lists, for a hand-picked set.
  check    checks readings (JSONL, or .jsonl.gz) against the map: the key exists, the text hash is current (a changed
           room is re-read), every quote is a verbatim substring of the room's own text (whitespace folded), the basis
           values and the required fields, and the rules of the reading's own prompt version (rr-3: rows, `deathtrap` as MMapper's flag; rr-4:
           the four provenance rows; rr-5: the hard facts are written in from the flags and what contradicts them
           is dropped, see `normalised`; rr-6: `pos` and `rises`, the reader's cover kept as a `light` `look`, the
           scene rows only from the text). Prints a census, the height's bases and how the rises of an exit's two
           rooms agree, how often each scene field appears, what `restamp` would change in rr-4 lines and, with
           --tokens, the size of input and output; --failed=FILE lists the keys that have to be read again.
  merge    joins the readers' batch files into one JSONL sorted by key (lines run together are split).
  store    takes the readers' batch files and keeps every line that passes the check in the per-area files
           data/world/readings/<area>.jsonl.gz (sorted by key, a room's newest line winning), and writes index.json.
  restamp  rewrites the stored rr-4 readings with the hard facts stamped as rr-5 and later have them (the sky of a
           SUNDEATH room open, the reader's cover kept as a `light` `look`; the light, maze and deathtrap from the
           flags; a service without its flag kept as `forage` or dropped), and counts the contradictions before and
           after. Nothing is read again; `store` never does this silently.
  zone     the zone's logic after the reading, a program: per area, one relative height a room solved from the
           `rises` of both rooms of every exit (weighed by basis) and a weak pull toward `pos`, and the flags where a
           room's reading disagrees with the solved land (a way read up that solves down, a peak below all its
           neighbours). Writes --out (JSON); nothing in data/ unless --out names it.
  stale    lists the rooms of a readings directory whose text hash no longer matches the map.
  runner-args  prints the `args` for the runner (tools/room_reading_workflow.js, a Workflow script) from a run folder
           that `prepare --all` wrote: the batches not yet written, in order, with today's date.
  keys     writes the overlay keys of a block's rooms (the mask tools/pandora_match.py resolved for an area of
           data/world/pandora_areas.json, e.g. misty-block), one a line, for --keys-file: --only=outdoor for its
           outdoor rooms, --skip-done=DIR for those no stored reading covers.

The sides supplement (docs/current/map-knowledge.md, "Room readings"; prompt sd-1, data/world/readings/sides_prompt.md) is a reading of
its own beside the room reading: per room one row for each side its text speaks of (a sheer cliff, a steep slope, a
bank; rising or falling; here, in the next room or far off; climbed, run along or blocked) and one row for what the
room itself stands on. `prepare --sides` writes its batches (--batch-sides rooms, no lore card), `check` and `store`
know its lines by their shape, and they are stored apart from the room readings, in
data/world/readings/sides/<area>.jsonl.gz with an index.json of their own.

Usage:
  python3 tools/room_reading.py plan --map=$MUME_MAP [--batch=50] [--batch-indoor=40] [--skip-done=data/world/readings]
  python3 tools/room_reading.py prepare --map=... --area="the Shire" --all --out-dir=DIR [--batch=50] [--batch-indoor=40] [--only=outdoor]
  python3 tools/room_reading.py prepare --map=... --seed=mume:10158749 --count=25 --out=b.json
  python3 tools/room_reading.py prepare --map=... --keys=mume:1,fp:abc... --out=b.json
  python3 tools/room_reading.py check --map=... DIR/out [--tokens=batch.txt,...] [--failed=again.txt]
  python3 tools/room_reading.py store --map=... --out-dir=data/world/readings DIR/out
  python3 tools/room_reading.py stale --map=... data/world/readings/
  python3 tools/room_reading.py runner-args DIR [--areas=bree,shire] [--kinds=o] [--limit=40] [--width=2] [--model-id=...]
  python3 tools/room_reading.py keys --map=... --block=misty-block --match=data/world/pandora_match.json --only=outdoor [--skip-done=data/world/readings] --out=FILE
  python3 tools/room_reading.py prepare --map=... --sides [--area=all] [--keys-file=FILE] --out-dir=DIR [--batch-sides=80]
          [--skip-done=data/world/readings/sides]        then runner-args, check and store as for any run folder

Keys are the overlay's (docs/current/map-layout.md, "The grid and the catalogue"), made by tools/pandora_match.py's overlay_keys().
"""
import argparse
import collections
import datetime
import glob
import gzip
import hashlib
import json
import os
import re
import sys

from bake.shared import code_ran, exit_rule, map_seed
from bake.shared import keys as room_keys  # noqa: E402
from bake.shared import mapxml, vocab  # noqa: E402

from bake.shared.paths import ROOT  # noqa: E402
from bake.shared.gzip_io import gzip_writer
READINGS = os.path.join(ROOT, 'data', 'world', 'readings')
PROMPT_FILE = os.path.join(READINGS, 'prompt.md')
SUPPLEMENT_PROMPT = os.path.join(READINGS, 'prompt-supplement.md')
DIRS = vocab.letters()
WORD = {v: k for k, v in DIRS.items()}
STOREY_STANCES = ('aloft_tree', 'aloft_built', 'upper_storey', 'rooftop', 'cellar')
BASES = ('stated', 'implied', 'context', 'lore', 'guess')
SCHEMA = 2
VERDICTS = ('sky', 'stance', 'up_a_tree', 'storey', 'elevation', 'landform', 'ground', 'light', 'maze',
            'deathtrap', 'indoors')
# A room is "outdoor" for the run's order (the relief reading takes these first) when its terrain is none of these.
ENCLOSED = vocab.terrain('enclosed')
# rr-4's provenance rows, which every room has (docs/current/map-knowledge.md, "Room readings"): whose work the place is, who is in
# it now, how it has fared and how old it is.
PROVENANCE = ('built_by', 'used_by', 'state', 'age')
# The words that let a room's own text call it a maze (rr-3); a RANDOM exit does too.
MAZE_WORDS = re.compile(r'\b(maze|labyrinth|lost|astray|bewilder\w*|disorient\w*|twist\w* back|same place|going in circles)\b')
# rr-6's height (docs/current/map-knowledge.md, "Room readings"): the verdict `pos` [[p, class], basis, ...] places the room in its
# zone in tools/relief_read.py's classes, and `rises` grades every way it climbs.
POS_CLASSES = ('river', 'valley', 'foot', 'pass', 'slope', 'shoulder', 'ridge', 'peak')
GRADES = ('++', '+', '=', '-', '--')
ELEVATIONS = ('peak', 'high', 'raised', 'level', 'low', 'sunken', 'pit')
# A lore source may not be the card or the prompt (rr-3).
NOT_A_SOURCE = re.compile(r'lore card|handover|the prompt|the card', re.I)


# Rooms a batch (docs/current/map-knowledge.md, "Room readings"): measured with Sonnet readers as subagents, 50 outdoor rooms cost 2,290
# tokens a room and 40 indoor ones 3,000, each written in one call; an indoor room's reading is a quarter longer.
BATCH = 50
BATCH_INDOOR = 40
# The supplement (rr-6's height and scene rows for a stored reading): a room's answer is about a quarter of a full
# reading, so a batch is larger; its input (about 1,450 characters a room with the neighbours' first words) keeps it
# near the size of a full batch file, which one Read takes.
BATCH_SUPPLEMENT = 100
# A reading of this prompt version or a later one counts as read (`--since`): rr-5 made the output leaner and moved
# the hard facts to the tool, it did not make rr-4's readings wrong.
SINCE = 'rr-4'
# The sides supplement (docs/current/map-knowledge.md, "Room readings"): a prompt, a record and a store of its own.
SIDES_PROMPT = os.path.join(READINGS, 'sides_prompt.md')
SIDES_DIR = 'sides'             # under the readings directory: sides/<area>.jsonl.gz, sides/index.json
BATCH_SIDES = 80
READER_MODEL = 'claude-sonnet-5-5'


def prompt_version(path=PROMPT_FILE):
    """The version the prompt file's heading names: "rr-4" (the sides prompt: "sd-1")."""
    with open(path, encoding='utf-8') as f:
        found = re.search(r'\(((?:rr|sd)-\d+)\)', f.readline())
    if not found:
        raise SystemExit('%s: the heading names no version (rr-N or sd-N)' % path)
    return found.group(1)


def prompt_text(path=PROMPT_FILE):
    """What a reader is given: the file from its first rule on (the heading is for the maintainers). The
    supplement prompt takes its sections "Elevation" and "Scene rows" from prompt.md (`{{ELEVATION}}`, `{{SCENE}}`),
    so both say the same."""
    with open(path, encoding='utf-8') as f:
        text = f.read()
    text = text.split('\n---\n', 1)[1].strip() if '\n---\n' in text else text.strip()
    for part in ('elevation', 'scene'):
        if '{{%s}}' % part.upper() in text:
            with open(PROMPT_FILE, encoding='utf-8') as f:
                main = f.read()
            section = main.split('<!-- %s -->' % part, 1)[1].split('<!-- /%s -->' % part, 1)[0].strip()
            text = text.replace('{{%s}}' % part.upper(), section)
    return re.sub(r'\n?<!-- /?(elevation|scene) -->\n?', '\n', text)


@code_ran.memo(2, key=lambda seed: id(seed))
def _load_of_seed(seed):
    rooms = {}
    for r in mapxml._rooms_of_seed(seed):
        exs, xf, door, dflags = {}, {}, {}, {}
        for e in r.exits:
            d = DIRS.get(e.dir, '?')
            exs[d] = [int(v) for v in e.to if (v or '').strip().isdigit()]
            xf[d] = {(f or '').strip() for f in e.flags}
            dflags[d] = sorted((f or '').strip() for f in e.doorflags)
            if e.doorname:
                door[d] = e.doorname
        flags = {t: v for t, v in (('align', r.align), ('light', r.light), ('portable', r.portable),
                                   ('ridable', r.ridable), ('sundeath', r.sundeath)) if v}
        rooms[int(r.id)] = dict(
            name=r.name, desc=r.desc, contents=r.contents, note=r.note, area=r.area, server=r.server,
            terrain=r.terrain, at=[r.x, r.y, r.z],
            mob=[(f or '').strip() for f in r.mobflags],
            load=[(f or '').strip() for f in r.loadflags], flags=flags,
            exs=exs, xf=xf, door=door, dflags=dflags)
    return rooms


def load(path):
    """Every room, with the fields the overlay keys need (name, desc, terrain, server, exs, xf) and the rest."""
    return {i: dict(r) for i, r in _load_of_seed(map_seed.read_cached(path)).items()}


def exit_dirs(room):
    return [d for d in 'neswud' if d in room['exs'] and exit_rule.is_exit(room['xf'].get(d, ()))]


def far_of(mm, i, d, among):
    """The one room room `i`'s exit `d` (a letter) pairs with (exit_rule.far(), FIX.926: the target whose exit back leads here, else
    the first), of `among` (its targets this reader takes); None where it is none of them. `mm` the reading's letter graph."""
    def rows(k):
        return [(WORD[x], list(mm[k]['exs'][x]), list(mm[k]['xf'].get(x, ()))) for x in mm[k]['exs'] if x in WORD] if k in mm else []
    view = {k: rows(k) for k in [i] + [t for t in mm[i]['exs'][d] if t in mm]}
    far = exit_rule.far(view, i, WORD[d])
    return far if far in among else (among[0] if among else None)


def text_hash(mm, i):
    """What a reading reads: the room's own words, flags and exits, and the names of the rooms its exits reach.
    A change to any of them makes the reading stale."""
    r = mm[i]
    parts = [r['name'], r['desc'], r['contents'], r['note'], r['terrain'], ' '.join(sorted(r['mob'] + r['load']))]
    for d in exit_dirs(r):
        names = sorted(mm[t]['name'] for t in r['exs'][d] if t in mm)
        parts.append('%s|%s|%s|%s|%s' % (d, ','.join(sorted(r['xf'][d])), ','.join(r['dflags'].get(d, [])),
                                         r['door'].get(d, ''), ';'.join(names)))
    return hashlib.sha256('\n'.join(parts).encode('utf-8')).hexdigest()[:12]


def area_of(mm, i, cache={}):
    """The room's area, or for the 4,348 rooms without one, the nearest area by exits (ties: the lower id)."""
    if mm[i]['area']:
        return mm[i]['area']
    if i in cache:
        return cache[i]
    seen, frontier = {i}, [i]
    while frontier:
        nxt = []
        for j in sorted(frontier):
            for d in exit_dirs(mm[j]):
                for t in mm[j]['exs'][d]:
                    if t in mm and t not in seen:
                        if mm[t]['area']:
                            cache[i] = mm[t]['area']
                            return cache[i]
                        seen.add(t)
                        nxt.append(t)
        frontier = nxt
        if len(seen) > 400:
            break
    cache[i] = ''
    return ''


def slug(area):
    return re.sub(r'[^a-z0-9]+', '-', (area or 'no-area').lower().replace('the ', '', 1)).strip('-')


def outdoor(room):
    return room['terrain'] not in ENCLOSED


def deathtrap(room):
    """MMapper's DEATHTRAP load flag. The user (2026-10-02): "all deathtraps are known and marked in mmapper", so a
    reading never judges one: it copies this, and `check` refuses a line that differs."""
    return 'DEATHTRAP' in room['load']


def blank(room):
    """A room the mapper never saw: no name and no description. There is nothing to read."""
    return not room['name'].strip() and not room['desc'].strip()


def record(mm, keys, i, lean=False):
    """A room as a reader gets it. `lean` (the area batches) leaves out the targets' keys, which a reader never uses."""
    r = mm[i]
    out = {'key': keys[i], 'text_hash': text_hash(mm, i), 'name': r['name'], 'area': area_of(mm, i),
           'terrain': r['terrain'], 'description': r['desc'].rstrip('\n')}
    if r['contents']:
        out['contents'] = r['contents'].rstrip('\n')
    if r['note']:
        out['note'] = r['note'].rstrip('\n')
    flags = {k: v for k, v in r['flags'].items() if not lean or k in ('light', 'sundeath')}
    if r['mob']:
        flags['mob'] = r['mob']
    if r['load']:
        flags['load'] = r['load']
    if flags:
        out['flags'] = flags
    if deathtrap(r):        # MMapper's mark, which the reader copies: every deathtrap is known and marked there
        out['deathtrap'] = True
    exits = {}
    for d in exit_dirs(r):
        e = {}
        targets = [t for t in r['exs'][d] if t in mm]
        if targets:
            t = min(targets)
            if not lean:
                e['to'] = keys[t]
            e['to_name'] = mm[t]['name']
            e['to_terrain'] = mm[t]['terrain']
            if area_of(mm, t) != out['area']:
                e['to_area'] = area_of(mm, t)
            back = [b for b in exit_dirs(mm[t]) if i in mm[t]['exs'][b]]
            if back:
                e['back'] = WORD[back[0]]
            if d in 'ud':
                e['to_description_start'] = ' '.join(mm[t]['desc'].split())[:320]
            elif lean and mm[t]['desc'].strip():        # rr-6: the far room's first words, for the height
                e['to_head'] = ' '.join(mm[t]['desc'].split())[:100]
            climbs = ''.join(x for x in 'ud' if x in exit_dirs(mm[t]))
            if lean and climbs:
                e['to_climbs'] = climbs
            if len(targets) > 1:
                e['also_to'] = [mm[x]['name'] for x in targets[1:]]
            if any(deathtrap(mm[x]) for x in targets):
                e['to_deathtrap'] = True
        else:
            e['to'] = None
        fl = sorted(r['xf'][d] - {'EXIT'})
        if fl:
            e['flags'] = fl
        if r['dflags'].get(d):
            e['door_flags'] = r['dflags'][d]
        if r['door'].get(d):
            e['door'] = r['door'][d]
        exits[WORD[d]] = e
    out['exits'] = exits
    return out


def supplement_record(mm, keys, i, stored):
    """A room as the supplement's reader gets it: its words and its ways, and for each neighbour whose height
    was read from its own text (`stated` or `implied`) that reading as `to_elev` [elevation, landform]."""
    full = record(mm, keys, i, lean=True)
    out = {k: full[k] for k in ('key', 'text_hash', 'name', 'area', 'terrain', 'description', 'contents', 'note')
           if k in full}
    exits = {}
    for direction, e in full['exits'].items():
        e = {k: v for k, v in e.items() if k in ('to_name', 'to_terrain', 'to_area', 'back', 'to_head',
                                                   'to_description_start', 'to_climbs')}
        targets = [t for t in mm[i]['exs'][DIRS[direction]] if t in mm]
        known = stored.get(keys[min(targets)]) if targets else None
        verdicts = (known or {}).get('verdicts') or {}
        if is_feature(verdicts.get('elevation')) and verdicts['elevation'][1] in ('stated', 'implied'):
            land = verdicts.get('landform')
            e['to_elev'] = [verdicts['elevation'][0]] + ([land[0]] if is_feature(land) else [])
        exits[direction] = e
    out['exits'] = exits
    return out


def stored_readings(dirs):
    """{key: reading} of a readings directory: the reading of the newest prompt version wins, and of two of the
    same version the later line (the pilot's rr-2 pilot.jsonl sorts after the .jsonl.gz files and must not hide
    their readings)."""
    found = {}
    for _, _, line in read_lines(dirs):
        try:
            r = json.loads(line)
        except ValueError:
            continue
        if isinstance(r, dict) and r.get('key'):
            old = found.get(r['key'])
            if old is None or version_of(r) >= version_of(old):
                found[r['key']] = r
    return found


def cmd_prepare_supplement(a, mm, keys, index):
    """Batches for the supplement: the rooms whose stored reading (in --from, of prompt --of) is current, has no
    supplement yet and has its elevation with a basis in --basis (default all), walked area by area,
    --batch-supplement rooms a batch. The reader writes rr-6's height and scene rows only."""
    stored = stored_readings(a.from_dir or [READINGS])
    bases = set(a.basis.split(','))
    wanted = None
    if a.keys_file:
        with open(a.keys_file, encoding='utf-8') as f:
            wanted = {index[k] for k in f.read().split() if k in index}
    picked = set()
    for key, r in stored.items():
        i = index.get(key)
        e = (r.get('verdicts') or {}).get('elevation')
        if (i is None or r.get('text_hash') != text_hash(mm, i) or (wanted is not None and i not in wanted)
                or (a.of != 'all' and (r.get('reader') or {}).get('prompt') != a.of)
                or (r.get('reader') or {}).get('supplement')):
            continue
        if 'all' in bases or (is_feature(e) and e[1] in bases):
            picked.add(i)
    os.makedirs(os.path.join(a.out_dir, 'out'), exist_ok=True)
    prompt, text = prompt_version(), prompt_text(SUPPLEMENT_PROMPT)
    manifest = {'schema': SCHEMA, 'mode': 'supplement', 'prompt': prompt, 'batch': a.batch_supplement,
                'reader_model': a.model_id, 'map': {'file': os.path.basename(a.map)},
                'batches': [], 'text_hash': {}}
    near = neighbours(mm)
    for area, ids in sorted(areas(mm).items(), key=lambda item: (-len(item[1]), item[0])):
        if a.area and a.area not in ('all', area, slug(area)):
            continue
        order = [i for i in area_order(mm, ids, near) if i in picked]
        for n, part in enumerate(cut(order, a.batch_supplement), 1):
            name = 'supp.%s.%03d' % (slug(area), n)
            rooms_in = [supplement_record(mm, keys, i, stored) for i in part]
            for r in rooms_in:
                manifest['text_hash'][r['key']] = r.pop('text_hash')
            path = os.path.join(a.out_dir, name + '.txt')
            with open(path, 'w', encoding='utf-8') as f:
                f.write(batch_text(text, [(area, lore_card(area, a.lore))], name, rooms_in))
            manifest['batches'].append({'name': name, 'area': area, 'areas': [area], 'kind': 'supplement',
                                        'rooms': len(part), 'in': os.path.abspath(path),
                                        'out': os.path.abspath(os.path.join(a.out_dir, 'out', name + '.jsonl')),
                                        'chars': os.path.getsize(path), 'card': bool(lore_card(area, a.lore))})
    with open(os.path.join(a.out_dir, 'batches.json'), 'w', encoding='utf-8') as f:
        json.dump(manifest, f, ensure_ascii=False, indent=1)
    rooms = sum(b['rooms'] for b in manifest['batches'])
    chars = sum(b['chars'] for b in manifest['batches'])
    print('%d supplement batches, %d rooms -> %s; %d chars in all, about %d input tokens a room'
          % (len(manifest['batches']), rooms, a.out_dir, chars, chars / 3.6 / max(rooms, 1)))
    return 0


# ------------------------------------------------------------------ the sides supplement (sd-1)
# docs/current/map-knowledge.md, "Room readings". The user: "The places likely have to be studied from the description perspective."
# One row for each side a room's text speaks of, one row for what the room itself stands on.
COMPASS_SIDES = ('north', 'northeast', 'east', 'southeast', 'south', 'southwest', 'west', 'northwest')
SIDE_WORDS = COMPASS_SIDES + ('up', 'down')
SIDE_SHORT = {**{''.join(p[0] for p in re.findall('north|south|east|west', side)): side for side in COMPASS_SIDES},
              'u': 'up', 'd': 'down'}   # n, ne, e, se, s, sw, w, nw, u, d
# `slope` is a rise or fall whose grade the text does not say: without it a reader calls every mountainside steep or
# sheer, which is what the stored `cliff` rows did (the study's finding).
SIDE_KINDS = ('sheer_cliff', 'steep_slope', 'gentle_slope', 'slope', 'scree', 'ledge', 'chasm', 'gorge', 'waterfall',
              'bank', 'water', 'wooded', 'open', 'built', 'other')
SIDE_SENSES = ('up', 'down', 'level', None)     # None: the text does not say whether the ground rises or falls there
SIDE_WHERE = ('here', 'next', 'far')
SIDE_WAYS = ('climbs', 'along', 'toward', 'blocked')
SIDE_BASES = ('stated', 'implied')              # a side row always quotes
SELF_ON = ('summit', 'ridge', 'slope', 'ledge', 'cliff_top', 'cliff_foot', 'valley_floor', 'gully', 'plateau',
           'riverbank', 'water', 'level', 'other')
SELF_BASES = ('stated', 'implied', 'context', 'guess')
# sd-2 (docs/current/map-knowledge.md, "Room readings"): the natural and ruined features of the land a room's text names, for the feature
# catalogue (tools/feature_catalogue.py) and from it the bake and the client's dressing.
FEATURE_KINDS = ('overhang', 'arch', 'spire', 'outcrop', 'boulders', 'scree', 'cave_mouth', 'cleft', 'ledge',
                 'ruined_wall', 'standing_stones', 'thicket', 'lone_tree', 'other')
FEATURE_COUNTS = ('one', 'few', 'many', None)
# What makes a quote name a side: the compass word at the start of a word ("northern", "south-west", "eastwards"),
# or for the ways up and down a word of climbing or of above and below.
SAYS_COMPASS = re.compile(r'\b(north|south|east|west)')
SAYS_UP = re.compile(r'\b(up|upwards?|uphill|above|overhead|atop|climb\w*|ascen\w+|scal\w+)\b')
SAYS_DOWN = re.compile(r'\b(down|downwards?|downhill|below|beneath|underneath|descen\w+|bottom)\b')


def is_sides(reading):
    """A line of the sides supplement: `sides` or `self` and no verdicts."""
    return isinstance(reading, dict) and 'verdicts' not in reading and ('sides' in reading or 'self' in reading)


def side_name(value):
    """'north' for "North", "n"; 'northeast' for "north-east", "NE"; None for what is no side."""
    word = re.sub(r'[^a-z]', '', str(value or '').lower())
    word = SIDE_SHORT.get(word, word)
    return word if word in SIDE_WORDS else None


def says_side(quote, side):
    """Whether the folded quote names this very side: its compass word (each half of a diagonal), or for up and
    down a word of climbing, above or below."""
    if side == 'up':
        return bool(SAYS_UP.search(quote))
    if side == 'down':
        return bool(SAYS_DOWN.search(quote))
    halves = [h for h in ('north', 'south', 'east', 'west') if h in side]
    return all(re.search(r'(\b|north[- ]?|south[- ]?)' + h, quote) for h in halves)


def way_words(mm, room):
    """The words by which a room's text may name a way without a direction: its doors' keywords and the names of
    the rooms its exits reach (folded, without the article)."""
    words = {fold(w) for w in room['door'].values()}
    for d in exit_dirs(room):
        words.update(re.sub(r'^(the|a|an) ', '', fold(mm[t]['name'])) for t in room['exs'][d] if t in mm)
    return {w for w in words if len(w) >= 4}


def says_a_direction(quote, words):
    return bool(SAYS_COMPASS.search(quote) or SAYS_UP.search(quote) or SAYS_DOWN.search(quote)
                or any(w in quote for w in words))


def side_shape(row, census):
    """(a side row with its nine fields in order and its words normalised, '') or (None, why it is no row): the
    vocabulary only, not the text. A kind off the list becomes `other` with the reader's word."""
    if not isinstance(row, dict):
        return None, 'not an object'
    side = side_name(row.get('side'))
    if not side:
        return None, 'the side is no direction'
    out = {'side': side, 'kind': row.get('kind')}
    if not isinstance(out['kind'], str) or not out['kind'].strip():
        return None, 'no kind'
    if out['kind'] not in SIDE_KINDS:
        census['mended: a kind off the list kept as other'] += 1
        out['kind'], out['word'] = 'other', str(row.get('kind'))[:40]
    elif out['kind'] == 'other':
        out['word'] = str(row.get('word') or '')[:40] or None
    sense = row.get('sense')
    for name, value, allowed in (('sense', sense, SIDE_SENSES), ('where', row.get('where'), SIDE_WHERE),
                                 ('way', row.get('way'), SIDE_WAYS), ('basis', row.get('basis'), SIDE_BASES)):
        if value not in allowed:
            return None, '%s off the list' % name
        out[name] = value
    for name in ('height', 'rock'):
        value = row.get(name)
        out[name] = value.strip() if isinstance(value, str) and value.strip() else None
    if not isinstance(row.get('quote'), str) or not row['quote'].strip():
        return None, 'no quote'
    out['quote'] = row['quote'].strip()
    order = ('side', 'kind', 'word', 'sense', 'where', 'way', 'height', 'rock', 'basis', 'quote')
    return {k: out[k] for k in order if k in out}, ''


def sides_checked(mm, index, reading, census, prompt=None):
    """(a sides line as it is stored, '') or (None, why its room has to be read again). The rules (docs/current/map-knowledge.md, "Room readings"):
    the key known and the text hash current; `self` there with a known basis; every side row's side a
    direction, its sense, where, way and basis from the vocabulary, its quote in the room's own text and naming a
    direction (a compass word, a word of up or down, a door's keyword or the name of a room an exit reaches). A row
    that breaks a rule is dropped and counted, the room is kept; a `self` quote that is not in the text makes the
    row a guess. `census` counts everything."""
    if not isinstance(reading, dict):
        return None, 'not an object'
    key = reading.get('key')
    if key not in index:
        return None, 'unknown key %s' % key
    i = index[key]
    room = mm[i]
    if reading.get('text_hash') != text_hash(mm, i):
        return None, 'stale text hash'
    if prompt and (reading.get('reader') or {}).get('prompt') != prompt:
        return None, 'prompt %s, not %s' % ((reading.get('reader') or {}).get('prompt'), prompt)
    rows, stands = reading.get('sides', []), reading.get('self')
    if not isinstance(rows, list):
        return None, 'sides is not a list'
    if not isinstance(stands, dict) or not isinstance(stands.get('on'), str) or stands.get('basis') not in SELF_BASES:
        return None, 'self missing or malformed'
    own, words = own_text(mm, i), way_words(mm, room)
    there = {WORD[d] for d in exit_dirs(room)}
    kept, lost = [], 0
    for row in rows:
        census['rows: written'] += 1
        row, why = side_shape(row, census)
        quote = fold(row['quote']) if row else ''
        if row and quote not in own:
            why = 'quote not found in the text'
            census.setdefault('examples', []).append('%s %s: "%s"' % (key, row['side'], row['quote'][:90]))
        elif row and not says_a_direction(quote, words):
            why = 'quote without a direction'
            census.setdefault('examples', []).append('%s %s (no direction): "%s"' % (key, row['side'], row['quote'][:90]))
        if why:
            census['dropped: ' + why] += 1
            lost += 1
            continue
        kept.append(row)
        census['rows: kept'] += 1
        for name in ('kind', 'sense', 'where', 'way', 'basis'):
            census['%s: %s' % (name, row[name])] += 1
        census['side: ' + ('diagonal' if len(row['side']) > 5 else row['side'])] += 1
        if not says_side(quote, row['side']):
            census["noted: the quote names another direction than the row's side"] += 1
        if len(row['quote'].split()) > 12:
            census['noted: quotes over 12 words'] += 1
        for name in ('height', 'rock'):
            if row[name]:
                census['rows: with a %s' % name] += 1
                census["noted: a %s not in the text's words" % name] += fold(row[name]) not in own
        if row['way'] == 'climbs' and row['side'] not in there:
            census['noted: a way climbs where the map has no exit'] += 1
        if row['way'] == 'blocked' and row['side'] in there:
            census['noted: blocked where the map has an exit'] += 1
    feats = []
    for row in reading.get('features') or []:
        census['features: written'] += 1
        if not isinstance(row, dict) or not isinstance(row.get('kind'), str):
            census['features dropped: not a row with a kind'] += 1
            continue
        f = {'kind': row['kind']}
        if f['kind'] not in FEATURE_KINDS:
            census['features mended: a kind off the list kept as other'] += 1
            f['kind'], f['word'] = 'other', row['kind'][:40]
        elif f['kind'] == 'other':
            f['word'] = str(row.get('word') or '')[:40] or None
        f['side'] = side_name(row.get('side'))
        if row.get('where') not in SIDE_WHERE or row.get('count') not in FEATURE_COUNTS or row.get('basis') not in SIDE_BASES:
            census['features dropped: where, count or basis off the list'] += 1
            continue
        f['where'], f['count'] = row['where'], row.get('count')
        for name in ('size', 'look'):
            value = row.get(name)
            f[name] = value.strip() if isinstance(value, str) and value.strip() else None
        quote = row.get('quote')
        if not isinstance(quote, str) or fold(quote.strip()) not in own:
            census['features dropped: quote not found in the text'] += 1
            census.setdefault('examples', []).append('%s feature %s: "%s"' % (key, f['kind'], str(quote)[:90]))
            continue
        f['basis'], f['quote'] = row['basis'], quote.strip()
        feats.append({k: f[k] for k in ('kind', 'word', 'side', 'where', 'count', 'size', 'look', 'basis', 'quote') if k in f})
        census['features: kept'] += 1
        census['feature: %s %s' % (f['kind'], f['where'])] += 1
    on = stands['on'] if stands['on'] in SELF_ON else 'other'
    mine = {'on': on}
    if on == 'other':
        mine['word'] = str(stands.get('word') or (stands['on'] if stands['on'] != 'other' else ''))[:40] or None
        census['mended: an `on` off the list kept as other'] += stands['on'] != 'other'
    mine['slopes'] = side_name(stands.get('slopes'))
    around = stands.get('around')
    mine['around'] = around.strip() if isinstance(around, str) and around.strip() else None
    if mine['around']:
        census["noted: an `around` not in the text's words"] += fold(mine['around']) not in own
    mine['basis'], quote = stands['basis'], stands.get('quote')
    mine['quote'] = quote.strip() if isinstance(quote, str) and quote.strip() else None
    if mine['basis'] in SIDE_BASES and (not mine['quote'] or fold(mine['quote']) not in own):
        census['mended: a self row whose quote is not in the text set to a guess'] += 1
        census.setdefault('examples', []).append('%s self: "%s"' % (key, (mine['quote'] or '')[:90]))
        mine['basis'], mine['quote'] = 'guess', None
    elif mine['basis'] not in SIDE_BASES:
        mine['quote'] = None
    census['on: ' + on] += 1
    census['self basis: ' + mine['basis']] += 1
    census['rooms: kept'] += 1
    census['rooms: without a side row'] += not kept
    census['rooms: that lost a row to the rules'] += bool(lost)
    census['rooms: with a sheer cliff'] += any(r['kind'] == 'sheer_cliff' for r in kept)
    out = {k: reading[k] for k in ('key', 'text_hash', 'reader') if k in reading}
    out.update(name=room['name'], sides=kept, self=mine)
    if 'features' in reading:
        out['features'] = feats
    return out, ''


def sides_report(census, show=30):
    """The sides census, a line a group."""
    groups = collections.defaultdict(dict)
    for name, n in census.items():
        if name != 'examples' and n:
            group, _, word = name.partition(': ')
            groups[group if word else 'sides'][word or name] = n
    rooms, rows = census['rooms: kept'], census['rows: kept']
    print('sides: %d lines, %d rooms kept, %d to read again; %d side rows kept of %d written, %.2f a room'
          % (census['lines'], rooms, census['rooms to read again'], rows, census['rows: written'], rows / max(rooms, 1)))
    for group in ('rooms', 'rows', 'dropped', 'mended', 'noted', 'side', 'kind', 'sense', 'where', 'way', 'basis',
                  'on', 'self basis'):
        if groups.get(group):
            print('sides %s:' % group, dict(sorted(groups[group].items(), key=lambda item: -item[1])))
    for line in census.get('examples', [])[:show]:
        print('sides, not kept:', line)


def sides_done(mm, index, dirs):
    """The keys a stored sides reading covers with the room's current text hash. A directory given is read with
    its `sides` folder when it has one (so --skip-done=data/world/readings works too); a folder that is not there
    yet (the first run) covers nothing."""
    done = set()
    paths = [os.path.join(d, SIDES_DIR) if os.path.isdir(os.path.join(d, SIDES_DIR)) else d for d in dirs]
    paths = [p for p in paths if os.path.exists(p)]
    for _, _, line in read_lines(paths):
        try:
            r = json.loads(line)
        except ValueError:
            continue
        i = index.get(r.get('key')) if is_sides(r) else None
        if i is not None and r.get('text_hash') == text_hash(mm, i):
            done.add(r['key'])
    return done


def cmd_prepare_sides(a, mm, keys, index):
    """Batches for the sides supplement: the rooms of --area (default all; --only=outdoor, --keys-file for a
    hand-picked set), each area walked breadth-first so that neighbours are read together, cut into batches of
    --batch-sides whatever their area (there is no lore card to keep them apart). Each batch is one file: the sides
    prompt and the rooms as the room reading's batches give them."""
    wanted = None
    if a.keys_file:
        with open(a.keys_file, encoding='utf-8') as f:
            wanted = {index[k] for k in f.read().split() if k in index}
    done = sides_done(mm, index, a.skip_done) if a.skip_done else set()
    near = neighbours(mm)
    order, skipped = [], 0
    for area, ids in sorted(areas(mm).items(), key=lambda item: (-len(item[1]), item[0])):
        if a.area and a.area not in ('all', area, slug(area)):
            continue
        if wanted is not None and not wanted & set(ids):
            continue
        for i in readable(mm, area_order(mm, ids, near)):
            if (wanted is not None and i not in wanted) or (a.only != 'all' and outdoor(mm[i]) != (a.only == 'outdoor')):
                continue
            if keys[i] in done:
                skipped += 1
            else:
                order.append(i)
    os.makedirs(os.path.join(a.out_dir, 'out'), exist_ok=True)
    prompt, text = prompt_version(SIDES_PROMPT), prompt_text(SIDES_PROMPT)
    manifest = {'schema': SCHEMA, 'mode': 'sides', 'prompt': prompt, 'batch': a.batch_sides,
                'reader_model': a.model_id, 'map': {'file': os.path.basename(a.map)},
                'batches': [], 'text_hash': {}}
    for n, part in enumerate(cut(order, a.batch_sides), 1):
        name = 'sides.%03d' % n
        rooms_in = [record(mm, keys, i, lean=True) for i in part]
        for r in rooms_in:
            manifest['text_hash'][r['key']] = r.pop('text_hash')
        path = os.path.join(a.out_dir, name + '.txt')
        with open(path, 'w', encoding='utf-8') as f:
            f.write(batch_text(text, [], name, rooms_in))
        here = list(dict.fromkeys(area_of(mm, i) for i in part))
        manifest['batches'].append({'name': name, 'area': here[-1], 'areas': here, 'kind': 'sides', 'rooms': len(part),
                                    'in': os.path.abspath(path),
                                    'out': os.path.abspath(os.path.join(a.out_dir, 'out', name + '.jsonl')),
                                    'chars': os.path.getsize(path), 'card': False})
    with open(os.path.join(a.out_dir, 'batches.json'), 'w', encoding='utf-8') as f:
        json.dump(manifest, f, ensure_ascii=False, indent=1)
    rooms = sum(b['rooms'] for b in manifest['batches'])
    chars = sum(b['chars'] for b in manifest['batches'])
    print('%d sides batches, %d rooms (%d read already and left out) -> %s; %d chars in all, about %d input tokens a room'
          % (len(manifest['batches']), rooms, skipped, a.out_dir, chars, chars / 3.6 / max(rooms, 1)))
    return 0


def neighbours(mm):
    """Each room's neighbours through exits either way."""
    near = collections.defaultdict(set)
    for i, r in mm.items():
        for d in exit_dirs(r):
            for t in r['exs'][d]:
                if t in mm and t != i:
                    near[i].add(t)
                    near[t].add(i)
    return near


def select(mm, keys, seed, count, area=None):
    """Breadth-first from the seed, through exits both ways, within the area when one is given."""
    near = neighbours(mm)
    order, seen, frontier = [], {seed}, [seed]
    while frontier and len(order) < count:
        nxt = []
        for j in frontier:
            order.append(j)
            if len(order) >= count:
                break
            for t in sorted(near[j]):
                if t not in seen and (area is None or area_of(mm, t) == area):
                    seen.add(t)
                    nxt.append(t)
        frontier = nxt
    return order


def areas(mm):
    """{area: [room ids]} with every room in exactly one area (area_of)."""
    found = collections.defaultdict(list)
    for i in sorted(mm):
        found[area_of(mm, i)].append(i)
    return found


def readable(mm, ids):
    return [i for i in ids if not blank(mm[i])]


def area_order(mm, ids, near):
    """An area's rooms breadth-first from its best-connected room, so that neighbours are read together; a part the
    walk does not reach starts again from its own best-connected room."""
    inside = set(ids)
    degree = {i: len(near[i] & inside) for i in ids}
    order, seen = [], set()
    for start in sorted(ids, key=lambda i: (-degree[i], i)):
        if start in seen:
            continue
        seen.add(start)
        frontier = [start]
        while frontier:
            nxt = []
            for j in frontier:
                order.append(j)
                for t in sorted(near[j] & inside):
                    if t not in seen:
                        seen.add(t)
                        nxt.append(t)
            frontier = nxt
    return order


def cut(ids, size):
    """Batches of `size`; a last batch under a quarter of that joins the one before it."""
    parts = [ids[n:n + size] for n in range(0, len(ids), size)]
    if len(parts) > 1 and len(parts[-1]) < max(1, size // 4):
        parts[-2].extend(parts.pop())
    return parts


def by_key(mm):
    keys = room_keys.overlay_keys(mm)
    return keys, {k: i for i, k in keys.items()}


def opened(path):
    return gzip.open(path, 'rt', encoding='utf-8') if path.endswith('.gz') else open(path, encoding='utf-8')


def reading_files(paths):
    for p in paths:
        if os.path.isdir(p):
            for f in sorted(glob.glob(os.path.join(p, '*.jsonl')) + glob.glob(os.path.join(p, '*.jsonl.gz'))):
                yield f
        else:
            yield p


def read_lines(paths):
    for f in reading_files(paths):
        with opened(f) as h:
            for n, line in enumerate(h, 1):
                line = line.strip()
                if line:
                    yield f, n, line


def manifest_of(path, cache={}):
    """The batches.json of the run folder a reader's file lies in (its out/), or {} elsewhere."""
    folder = os.path.dirname(os.path.abspath(path))
    if folder not in cache:
        manifest = os.path.join(os.path.dirname(folder), 'batches.json')
        cache[folder] = {}
        if os.path.basename(folder) == 'out' and os.path.isfile(manifest):
            with open(manifest, encoding='utf-8') as f:
                cache[folder] = json.load(f)
    return cache[folder]


def given_hashes(path):
    """{key: text hash} of the rooms a run folder gave its readers. It is the hash of the text the reader was shown,
    so a reading of a text the map has since changed stays stale."""
    return manifest_of(path).get('text_hash') or {}


def slips_mended(reading):
    """Two slips Sonnet makes in about one room in fifty, mended in place since the content is whole: a verdict
    whose basis was left out before a flag (`"sky": ["open", "flag:SUNDEATH"]`, the flag is its evidence, so the
    basis is `context`), and a hazard row without its name (`["hazard", {"what": ...}, ...]`, the name is
    always `danger`)."""
    if not isinstance(reading, dict):
        return reading
    for row in (reading.get('verdicts') or {}).values() if isinstance(reading.get('verdicts'), dict) else ():
        if (isinstance(row, list) and len(row) == 2 and isinstance(row[1], str) and row[1].startswith('flag:')):
            row.insert(1, 'context')
    for row in reading.get('features') or []:
        if isinstance(row, list) and len(row) >= 3 and row[0] == 'hazard' and isinstance(row[1], dict):
            row.insert(1, 'danger')
    return reading


def stamped(path, reading):
    """The reading with what its run folder knows and a reader does not copy: the text hash and, when the reader
    wrote none (rr-5), who read it, with which prompt and when (the file's day). The readers' two known slips are
    mended first (`slips_mended`)."""
    reading = slips_mended(reading)
    manifest = manifest_of(path)
    given = manifest.get('text_hash') or {}
    if not isinstance(reading, dict) or reading.get('key') not in given:
        return reading
    out = {'key': reading['key'], 'text_hash': given[reading['key']]}
    out['reader'] = reading.get('reader') or {
        'model': manifest.get('reader_model') or READER_MODEL, 'prompt': manifest.get('prompt'),
        'date': datetime.date.fromtimestamp(os.path.getmtime(path)).isoformat()}
    out.update((k, v) for k, v in reading.items() if k not in out)
    return out


def version_number(prompt):
    """4 for "rr-4"; 0 for anything else."""
    m = re.match(r'rr-(\d+)$', str(prompt))
    return int(m.group(1)) if m else 0


def version_of(reading):
    return version_number((reading.get('reader') or {}).get('prompt'))


def service_flags(room):
    return [f for f in room['mob'] if 'SHOP' in f or 'GUILD' in f or f == 'RENT']


# A service row a reader wrote without the room's mob flag that names something to gather (rr-4 had herbs in 134 of
# 144 herb rooms, rr-5 dropped them with the services): kept as a `forage` row, the rest dropped.
FORAGE_WORDS = re.compile(r'herb|plant|berr|fruit|food|forag|mushroom|fung|apple|plum|pear|cherr|nut|potato|carrot|'
                          r'turnip|cabbage|leek|onion|lily|flower|weed|moss|root|leaf|leaves|pick|currant|grape|athelas|'
                          r'pipe.?weed|tobacco|honey|sloe|hip', re.I)
# rr-6's sparse rows (docs/current/map-knowledge.md, "Room readings"): only when the room's own text says so, so only `stated` or
# `implied`; with the values the prompt suggests, for the census (a word off the list is counted, not refused).
SPARSE = {
    ('ambience', 'fog'): {'kind': ('mist', 'fog', 'haze', 'smoke', 'steam', 'dust'), 'density': ('light', 'thick')},
    ('ambience', 'particles'): ('falling_leaves', 'snow', 'rain', 'ash', 'pollen', 'spray', 'embers', 'fireflies',
                                'drips'),
    ('ambience', 'sound'): {'source': ('water', 'waterfall', 'wind', 'birds', 'insects', 'bells', 'voices', 'forge',
                                       'howling', 'creaking'), 'loudness': ('faint', 'loud')},
    ('ambience', 'wind'): ('breeze', 'strong', 'gale'),
    ('light', 'look'): {'quality': ('dim', 'dappled', 'gloomy', 'bright', 'glowing')},
    ('ground', 'cover'): ('snow', 'ice', 'frost', 'mud', 'puddles', 'ash', 'fallen_leaves'),
    ('water', 'current'): ('still', 'slow', 'fast', 'torrent'),
    ('water', 'feature'): ('waterfall', 'rapids', 'whirlpool', 'spring', 'foam'),
    ('height', 'drop_below'): ('small', 'high', 'very_high'),
    ('blocked', None): ('cliff', 'wall', 'thorns', 'river', 'chasm', 'rubble', 'hedge', 'forest', 'water'),
    ('view', None): None,
    ('forage', None): None,
}


def sparse_key(row):
    """The SPARSE entry a feature row belongs to, or None."""
    if not is_row(row):
        return None
    for key in ((row[0], row[1]), (row[0], None)):
        if key in SPARSE:
            return key
    return None


def off_list(row):
    """The words of an rr-6 sparse row that are not among the suggested values ([] when all are)."""
    wanted = SPARSE.get(sparse_key(row))
    value = row[2]
    if wanted is None:
        return []
    if isinstance(wanted, tuple):
        values = value if isinstance(value, list) else [value]
        return [v for v in values if isinstance(v, str) and v not in wanted]
    if not isinstance(value, dict):
        return [json.dumps(value, ensure_ascii=False)[:30]]
    return ['%s=%s' % (k, value[k]) for k, allowed in wanted.items()
            if isinstance(value.get(k), str) and value[k] not in allowed]


def normalised(mm, index, reading, census, older=False):
    """A reading with MMapper's hard facts written in and whatever contradicts them taken out. The user
    (2026-10-02): "If we get this flag from the MMAPPER, i would not interfer with it ... No point trying to realise
    it from the desc". So the reader writes neither `maze` nor `deathtrap` (they are stamped here), the sun flag
    decides whether the sky is open (and without the flag a cover that is only guessed is no cover) and the light
    flag whether the room is dark; a service without its mob flag (kept as `forage` when it names something to
    gather), a door on an exit without DOOR, `hidden`, `mentioned`, a danger of "death" and `deathtrap_hint` are
    dropped. Each change is counted in `census`.

    The reader's cover under SUNDEATH is kept as a look (the user, 2026-10-02: "Well, it IS sundeath, but probably
    the sun is less visible. So, take this over for lighting effects, but not for sundeath handling."): a row
    `["light", "look", {"cover": ...}, <the reader's basis and evidence>]`, while `sky` stays the flag's open.

    rr-5 and later always; rr-4 only with `older` (`restamp` and `check`, never a silent `store`): its eleven
    verdicts and complete exits stay, only the facts are stamped. rr-6 also drops a sparse row (ambience, light
    look, ground cover, water current ...) that is not `stated` or `implied`. Older readings are returned as they
    are."""
    version = version_of(reading) if isinstance(reading, dict) else 0
    if version < (4 if older else 5) or reading.get('key') not in index:
        return reading
    if 'verdicts' not in reading:       # a supplement line: its rises cleaned, only scene rows from the text kept
        room = mm[index[reading['key']]]
        out = dict(reading, rises=clean_rises(room, reading.get('rises'), census))
        rows = []
        for row in reading.get('features') or []:
            if not sparse_key(row):
                census['a supplement row that is not a scene row dropped'] += 1
            elif row[3] not in ('stated', 'implied'):
                census['a sparse row not from the text dropped'] += 1
            else:
                rows.append(row)
        out['features'] = rows
        return out
    room = mm[index[reading['key']]]
    out = {k: reading[k] for k in ('key', 'text_hash', 'reader') if k in reading}
    out['name'] = room['name']
    out.update((k, v) for k, v in reading.items() if k not in out)
    look = []
    verdicts = reading.get('verdicts')
    if isinstance(verdicts, dict):
        verdicts = dict(verdicts)
        sun, light = room['flags'].get('sundeath'), room['flags'].get('light')
        sky, lit = verdicts.get('sky'), verdicts.get('light')
        if is_feature(sky) and sun == 'SUNDEATH':   # the flag is the basis, whatever the reader gave as one
            if sky[0] != 'open':
                census['sky set open by the sun flag'] += 1
                census["the reader's cover kept as a look"] += 1
                look.append(['light', 'look', {'cover': sky[0]}] + list(sky[1:]))
            verdicts['sky'] = ['open', 'context', 'flag:SUNDEATH']
        elif is_feature(sky) and not sun and sky[0] in ('canopy', 'mixed') and sky[1] in ('guess', 'context'):
            census['a cover guessed without a sun flag set open'] += 1    # no canopy from the terrain alone
            verdicts['sky'] = ['open', 'guess']
        elif is_feature(sky) and sun == 'NO_SUNDEATH' and sky[0] == 'open':
            census['sky set shaded by the sun flag'] += 1
            verdicts['sky'] = ['shaded', 'context', 'flag:NO_SUNDEATH']
        if is_feature(lit) and light == 'DARK' and lit[0] != 'dark':
            census['light set dark by the flag'] += 1
            verdicts['light'] = ['dark', 'context', 'flag:DARK']
        elif is_feature(lit) and light == 'LIT' and lit[0] == 'dark':
            census['light set lit by the flag'] += 1
            verdicts['light'] = ['lit', 'context', 'flag:LIT']
        random = [WORD[d] for d in exit_dirs(room) if 'RANDOM' in room['xf'].get(d, ())]
        maze = [bool(random), 'context'] + ['exit:' + d for d in random[:1]]
        trap = [deathtrap(room), 'context'] + (['flag:DEATHTRAP'] if deathtrap(room) else [])
        if version < 5 and is_feature(verdicts.get('maze')) and verdicts['maze'][0] != maze[0]:
            census['maze set by the RANDOM flag'] += 1
        if version < 5 and is_feature(verdicts.get('deathtrap')) and verdicts['deathtrap'][0] is not trap[0]:
            census['deathtrap set by the flag'] += 1
        verdicts['maze'], verdicts['deathtrap'] = maze, trap
        out['verdicts'] = verdicts
    features = reading.get('features')
    if isinstance(features, list):
        kept = []
        for row in features:
            if is_row(row) and row[0] == 'services' and not service_flags(room):
                if FORAGE_WORDS.search(row[1] + ' ' + json.dumps(row[2], ensure_ascii=False)):
                    census['a service without its mob flag kept as forage'] += 1
                    kept.append(['forage'] + list(row[1:]))
                else:
                    census['a service without its mob flag dropped'] += 1
            elif is_row(row) and row[0] == 'hazard' and row[1] == 'deathtrap_hint':
                census['a deathtrap hint dropped'] += 1
            elif version >= 6 and sparse_key(row) and row[3] not in ('stated', 'implied'):
                census['a sparse row not from the text dropped'] += 1
            elif version >= 6 and is_row(row) and row[:3] == ['water', 'kind', 'waterfall']:
                census['a waterfall written as a water kind moved to water.feature'] += 1
                moved = ['water', 'feature'] + list(row[2:])
                kept.extend(r for r in (moved,) if r not in features and r not in kept)
            else:
                kept.append(row)
        out['features'] = kept + [row for row in look if row not in kept]
    elif look:
        out['features'] = look
    exits = reading.get('exits')
    if exits is None:
        exits = {}
    if isinstance(exits, dict):
        there = {WORD[d]: d for d in exit_dirs(room)}
        kept = {}
        for direction, e in exits.items():
            if direction not in there or not isinstance(e, dict):
                census['an exit the map does not have dropped'] += 1
                continue
            if 'hidden' in e:
                census['a hidden mark dropped'] += 1
            e = {k: v for k, v in e.items() if k != 'hidden' and (k != 'mentioned' or version < 5)}
            if 'door' in e and 'DOOR' not in room['xf'].get(there[direction], ()):
                census['a door without the DOOR flag dropped'] += 1
                del e['door']
            if is_feature(e.get('danger')) and e['danger'][0] == 'death':
                del e['danger']
            if e or version < 5:
                kept[direction] = e
        out['exits'] = kept
    if version >= 6:
        out['rises'] = clean_rises(room, reading.get('rises'), census)
    return out


def parsed(line):
    """(the JSON objects on a line, whether it was repaired). A reader sometimes runs two lines together, and
    sometimes writes a backslash before the quotes of an object inside a list; both are mended here, and a line that
    still does not parse raises ValueError."""
    try:
        objs = split_objects(line)
        return objs, len(objs) > 1
    except ValueError as first:
        if '\\"' not in line:
            raise
        try:
            return split_objects(line.replace('\\"', '"')), True
        except ValueError:
            raise first


def done_keys(mm, index, dirs, since):
    """The keys a reading in `dirs` covers with the room's current text hash and a prompt version of `since`
    ("rr-4") or later: an older reading is read again, a newer prompt alone does not re-read anything."""
    done = set()
    for f, _, line in read_lines(dirs):
        try:
            r = json.loads(line)
        except ValueError:
            continue
        i = index.get(r.get('key')) if isinstance(r, dict) else None
        if i is None:
            continue
        if r.get('text_hash') == text_hash(mm, i) and version_of(r) >= version_number(since):
            done.add(r['key'])
    return done


def lore_card(area, lore_dir):
    path = os.path.join(lore_dir, slug(area) + '.md')
    if os.path.isfile(path):
        with open(path, encoding='utf-8') as f:
            return f.read().strip()
    return ''


def batch_text(prompt, cards, name, rooms):
    """One file for one reader: the prompt, the lore card of each area in the batch, the rooms a JSON object a
    line. `cards` is [(area, card text)]."""
    lines = [prompt, '', '---', '']
    for area, card in cards:
        lines += ['## Lore card: %s' % (area or 'no area'), '',
                  card or '(No lore card was written for this area. Lore then rests on what you know of the books and '
                          'of MUME: cite the book, or mark it `guess`.)', '']
    lines += (['---', ''] if cards else []) + ['## Batch %s: %d rooms' % (name, len(rooms)), '',
              'Write %d lines, one JSON object for each room below, in this order.' % len(rooms), '']
    lines += [json.dumps(r, ensure_ascii=False, separators=(',', ':')) for r in rooms]
    return '\n'.join(lines) + '\n'


def plan_rows(mm, keys, index, size, done, size_indoor=0):
    near = neighbours(mm)
    rows = []
    for area, ids in sorted(areas(mm).items(), key=lambda item: (-len(item[1]), item[0])):
        order = readable(mm, area_order(mm, ids, near))
        left = [i for i in order if keys[i] not in done]
        out_ids = [i for i in left if outdoor(mm[i])]
        in_ids = [i for i in left if not outdoor(mm[i])]
        rows.append({'area': area, 'slug': slug(area), 'rooms': len(ids), 'blank': len(ids) - len(order),
                     'done': len(order) - len(left),
                     'outdoor': out_ids, 'indoor': in_ids,
                     'batches_outdoor': len(cut(out_ids, size)), 'batches_indoor': len(cut(in_ids, size_indoor or size))})
    return rows


def cmd_plan(a):
    mm = load(a.map)
    keys, index = by_key(mm)
    prompt = prompt_version()
    done = done_keys(mm, index, a.skip_done, a.since) if a.skip_done else set()
    rows = plan_rows(mm, keys, index, a.batch, done, a.batch_indoor)
    if a.json:
        slim = [{k: (len(v) if isinstance(v, list) else v) for k, v in row.items()} for row in rows]
        print(json.dumps({'prompt': prompt, 'batch': a.batch, 'batch_indoor': a.batch_indoor or a.batch, 'areas': slim}, ensure_ascii=False, indent=1))
        return 0
    print('prompt %s, %d outdoor and %d indoor rooms a batch; rooms to read: outdoor first, then indoor (terrain %s)'
          % (prompt, a.batch, a.batch_indoor or a.batch, ', '.join(ENCLOSED)))
    print('(blank: rooms with no name and no description, which nobody mapped; they are not read)')
    print('%-34s %6s %6s %6s %8s %7s %8s %7s  %s' % ('area', 'rooms', 'blank', 'done', 'outdoor', 'batches', 'indoor',
                                                  'batches', 'lore'))
    total = collections.Counter()
    for row in rows:
        card = 'yes' if lore_card(row['area'], a.lore) else 'NO CARD'
        print('%-34s %6d %6d %6d %8d %7d %8d %7d  %s' % (row['area'] or '(no area)', row['rooms'], row['blank'],
                                                        row['done'], len(row['outdoor']), row['batches_outdoor'],
                                                        len(row['indoor']), row['batches_indoor'], card))
        total.update(rooms=row['rooms'], blank=row['blank'], done=row['done'], outdoor=len(row['outdoor']),
                     bo=row['batches_outdoor'], indoor=len(row['indoor']), bi=row['batches_indoor'], cards=card == 'yes')
    print('%-34s %6d %6d %6d %8d %7d %8d %7d  %d of %d cards' % (
        'TOTAL (%d areas)' % len(rows), total['rooms'], total['blank'], total['done'], total['outdoor'], total['bo'],
        total['indoor'], total['bi'], total['cards'], len(rows)))
    return 0


def cmd_prepare(a):
    mm = load(a.map)
    keys, index = by_key(mm)
    if a.sides:
        if not a.out_dir:
            raise SystemExit('prepare --sides wants --out-dir=DIR')
        return cmd_prepare_sides(a, mm, keys, index)
    if not a.all and not a.supplement:
        if a.keys:
            ids = [index[k] for k in a.keys.split(',') if k]
        else:
            seed = index[a.seed]
            ids = select(mm, keys, seed, a.count, area_of(mm, seed) if a.same_area else None)
        batch = {'schema': SCHEMA, 'map': {'file': os.path.basename(a.map)},
                 'rooms': [record(mm, keys, i) for i in ids]}
        with open(a.out, 'w', encoding='utf-8') as f:
            json.dump(batch, f, ensure_ascii=False, indent=1)
        print('%d rooms -> %s (%d chars)' % (len(ids), a.out, os.path.getsize(a.out)))
        return 0
    if a.supplement:
        if not a.out_dir:
            raise SystemExit('prepare --supplement wants --out-dir=DIR')
        return cmd_prepare_supplement(a, mm, keys, index)
    if not a.area or not a.out_dir:
        raise SystemExit('prepare --all wants --area=NAME (or --area=all) and --out-dir=DIR')
    prompt, text = prompt_version(), prompt_text()
    done = done_keys(mm, index, a.skip_done, a.since) if a.skip_done else set()
    rows = plan_rows(mm, keys, index, a.batch, done, a.batch_indoor)
    if a.area != 'all':
        rows = [row for row in rows if row['area'] == a.area or row['slug'] == a.area]
        if not rows:
            raise SystemExit('no area named %r (see `plan`)' % a.area)
    if a.keys_file:     # a hand-picked set (a pilot's square of the map): only these rooms, still cut by area
        with open(a.keys_file, encoding='utf-8') as f:
            wanted = {index[k] for k in f.read().split() if k in index}
        for row in rows:
            row['outdoor'] = [i for i in row['outdoor'] if i in wanted]
            row['indoor'] = [i for i in row['indoor'] if i in wanted]
    os.makedirs(os.path.join(a.out_dir, 'out'), exist_ok=True)
    manifest = {'schema': SCHEMA, 'prompt': prompt, 'batch': a.batch, 'batch_indoor': a.batch_indoor or a.batch,
                'reader_model': a.model_id,
                'map': {'file': os.path.basename(a.map)}, 'batches': []}
    kinds = [k for k in ('outdoor', 'indoor') if a.only in ('all', k)]
    hashes = {}
    cards = {row['area']: lore_card(row['area'], a.lore) for row in rows}

    def write(name, kind, ids):
        """One batch file; its rooms may come from several areas (a small area's rooms ride with the next one's)."""
        rooms_in = [record(mm, keys, i, lean=True) for i in ids]
        for r in rooms_in:      # the reader does not copy a hash: `given_hashes` stamps it from here
            hashes[r['key']] = r.pop('text_hash')
        here = list(dict.fromkeys(area_of(mm, i) for i in ids))
        path = os.path.join(a.out_dir, name + '.txt')
        with open(path, 'w', encoding='utf-8') as f:
            f.write(batch_text(text, [(area, cards.get(area) or lore_card(area, a.lore)) for area in here], name,
                               rooms_in))
        manifest['batches'].append({'name': name, 'area': here[-1], 'areas': here, 'kind': kind, 'rooms': len(ids),
                                    'in': os.path.abspath(path),
                                    'out': os.path.abspath(os.path.join(a.out_dir, 'out', name + '.jsonl')),
                                    'chars': os.path.getsize(path), 'card': all(cards.get(x) for x in here)})

    for kind in kinds:      # every area's outdoor rooms before any area's indoor ones
        size = a.batch_indoor if kind == 'indoor' and a.batch_indoor else a.batch
        carried, last = [], None        # a reader costs about 50,000 tokens whatever it reads: no tiny batch
        for row in rows:
            ids = carried + row[kind]
            if len(ids) < size // 2:    # too few for a batch of their own: they go with the next area
                carried = ids
                continue
            carried = []
            for n, part in enumerate(cut(ids, size), 1):
                last = ('%s.%s.%03d' % (row['slug'], kind[0], n), kind)
                write(last[0], kind, part)
        if carried and last and manifest['batches'][-1]['rooms'] + len(carried) <= size * 3 // 2:
            # the map's last few: into the last batch written, rewritten with them
            b = manifest['batches'].pop()
            before = [index[k] for k in list(hashes)[-b['rooms']:]]
            write(b['name'], kind, before + carried)
        elif carried:
            write('%s.%s.%03d' % (slug(area_of(mm, carried[-1])), kind[0], 1 if not last else 999), kind, carried)
    manifest['text_hash'] = hashes
    with open(os.path.join(a.out_dir, 'batches.json'), 'w', encoding='utf-8') as f:
        json.dump(manifest, f, ensure_ascii=False, indent=1)
    rooms = sum(b['rooms'] for b in manifest['batches'])
    chars = sum(b['chars'] for b in manifest['batches'])
    print('%d batches, %d rooms (%d read already and left out) -> %s; %d chars in all, about %d input tokens a room'
          % (len(manifest['batches']), rooms, len(done), a.out_dir, chars, chars / 3.6 / max(rooms, 1)))
    return 0


def fold(text):
    return ' '.join(text.replace('’', "'").split()).lower()


def own_text(mm, i):
    r = mm[i]
    parts = [r['name'], r['desc'], r['contents'], r['note']] + list(r['door'].values())
    return fold('\n'.join(parts))


def neighbour_text(mm, i):
    r = mm[i]
    return fold('\n'.join(mm[t]['name'] + '\n' + mm[t]['desc'] for d in exit_dirs(r) for t in r['exs'][d] if t in mm))


REFERENCE = ('flag:', 'terrain:', 'exit:', 'door:', 'near:', 'src:')


def is_feature(node):
    """rr-2's feature: [value, basis, evidence...]."""
    return isinstance(node, list) and len(node) >= 2 and isinstance(node[1], str) and node[1] in BASES


def is_row(node):
    """rr-3's feature row: [group, name, value, basis, evidence...]."""
    return (isinstance(node, list) and len(node) >= 4 and isinstance(node[0], str) and isinstance(node[1], str)
            and isinstance(node[3], str) and node[3] in BASES)


def features_of(reading):
    """Every feature of a reading as (path, value, basis, evidence): the verdicts, the features (rr-3's flat rows or
    rr-2's groups), every exit's features."""
    for name, f in (reading.get('verdicts') or {}).items():
        if is_feature(f):
            yield 'verdicts.' + name, f[0], f[1], f[2:]
    features = reading.get('features')
    if isinstance(features, list):
        for row in features:
            if is_row(row):
                yield 'features.%s.%s' % (row[0], row[1]), row[2], row[3], row[4:]
    elif isinstance(features, dict):
        for group, names in features.items():
            if not isinstance(names, dict):
                continue
            for name, f in names.items():
                if is_feature(f):
                    yield 'features.%s.%s' % (group, name), f[0], f[1], f[2:]
                elif isinstance(f, list):
                    for item in f:
                        if is_feature(item):
                            yield 'features.%s.%s' % (group, name), item[0], item[1], item[2:]
    for direction, names in (reading.get('exits') or {}).items():
        if isinstance(names, dict):
            for name, f in names.items():
                if is_feature(f):
                    yield 'exits.%s.%s' % (direction, name), f[0], f[1], f[2:]
    for row in reading.get('rises') or []:
        if is_rise(row):
            yield 'rises.' + row[0], row[1], row[2], row[3:]
    if 'verdicts' not in reading:       # a supplement line
        for name in ('elevation', 'pos'):
            if is_feature(reading.get(name)):
                yield name, reading[name][0], reading[name][1], reading[name][2:]


def is_rise(row):
    """rr-6's grade of a way: [direction or "*", grade, basis, evidence...]."""
    return (isinstance(row, list) and len(row) >= 3 and isinstance(row[0], str) and row[1] in GRADES
            and isinstance(row[2], str) and row[2] in BASES)


def is_pos(f):
    """rr-6's `pos`: [[p, class], basis, ...], p from 0 to 1."""
    return (is_feature(f) and isinstance(f[0], list) and len(f[0]) == 2 and isinstance(f[0][0], (int, float))
            and not isinstance(f[0][0], bool) and 0 <= f[0][0] <= 1 and f[0][1] in POS_CLASSES)


COMPASS = ('north', 'northeast', 'east', 'southeast', 'south', 'southwest', 'west', 'northwest')


def clean_rises(room, rises, census):
    """The rows of `rises` with a known grade that name a way the room has, "*", or a compass side without a way
    (the land rising or falling that way, which the text tells: a directional cue for the relief, not an exit); the
    rest dropped, each counted."""
    there = {WORD[d] for d in exit_dirs(room)} | {'*'}
    kept = []
    for row in rises if isinstance(rises, list) else []:
        if is_rise(row) and row[0] in there:
            kept.append(row)
        elif is_rise(row) and row[0] in COMPASS:
            census['a rise toward a side without a way (kept as the land)'] += 1
            kept.append(row)
        else:
            census['a rise that is malformed or names no exit dropped'] += 1
    return kept


def loose_quotes(reading):
    """The `e` lists of props and notes: (path, quote)."""
    for field in ('props', 'other'):
        for n, item in enumerate(reading.get(field) or []):
            if isinstance(item, dict):
                quotes = item.get('e') or []
                for q in [quotes] if isinstance(quotes, str) else quotes:
                    yield '%s[%d]' % (field, n), q


def is_quote(text):
    """A string of evidence that claims to be the room's words: not a reference, and not a bare flag ("SUNDEATH",
    which a reader of rr-5 sometimes writes for `flag:SUNDEATH`)."""
    return (isinstance(text, str) and bool(text.strip()) and not text.startswith(REFERENCE)
            and not re.match(r'[A-Z][A-Z_]+$', text.strip()))


def must_reread(mm, index, reading, prompt=None, since=None):
    """Why a line cannot be kept and its room has to be read again ('' when it can): the reasons a program can see.
    The rules are those of the prompt version the reading itself names; `prompt` asks for exactly that version,
    `since` for that one or a later one."""
    if not isinstance(reading, dict):
        return 'not an object'
    key = reading.get('key')
    if key not in index:
        return 'unknown key %s' % key
    i = index[key]
    if reading.get('text_hash') != text_hash(mm, i):
        return 'stale text hash'
    version = version_of(reading)
    if 'verdicts' not in reading and 'elevation' in reading:     # a supplement line (rr-6's height and scene)
        if not is_feature(reading.get('elevation')) or not is_pos(reading.get('pos')):
            return 'elevation or pos missing or malformed'
        return ''
    if prompt and (reading.get('reader') or {}).get('prompt') != prompt:
        return 'prompt %s, not %s' % ((reading.get('reader') or {}).get('prompt'), prompt)
    if since and version < version_number(since):
        return 'prompt %s is older than %s' % ((reading.get('reader') or {}).get('prompt'), since)
    verdicts = reading.get('verdicts')
    if not isinstance(verdicts, dict) or any(not is_feature(verdicts.get(v)) for v in VERDICTS):
        return 'verdicts missing or malformed'
    exits = reading.get('exits')
    wanted = set(WORD[d] for d in exit_dirs(mm[i]))
    if not isinstance(exits, dict) or (version < 5 and wanted - set(exits)):     # rr-5 writes only the exits the
        return 'exits missing'                                                 # text tells something about
    features = reading.get('features')
    if version >= 3 and verdicts['deathtrap'][0] is not deathtrap(mm[i]):
        return "deathtrap differs from MMapper's flag"
    if version >= 3 and not isinstance(features, list):
        return 'features are not rows'
    if isinstance(features, list) and any(not is_row(row) for row in features):
        return 'a feature row is malformed'
    if version >= 6 and not is_pos(verdicts.get('pos')):
        return 'pos missing or malformed'
    if version >= 4:
        given = {row[1] for row in features if row[0] == 'provenance'}
        if set(PROVENANCE) - given:
            return 'provenance missing: %s' % ', '.join(sorted(set(PROVENANCE) - given))
    return ''


def checked_lines(paths, problems, census):
    """(file, line number, line, reading) of every reading in the files, mended and stamped; what does not parse is
    counted and listed."""
    seen = set()
    for f, n, line in read_lines(paths):
        try:
            objs, mended = parsed(line)
        except ValueError as e:
            problems.append('%s:%d not JSON: %s' % (f, n, e))
            census['lines that do not parse'] += 1
            continue
        census['lines mended'] += mended
        for obj in objs:
            yield f, n, line if obj is objs[0] else '', stamped(f, obj)
        seen.add(f)


SIGN = {'++': 1, '+': 1, '=': 0, '-': -1, '--': -1}


def grade_of(reading, direction):
    """The grade a reading gives a way: its own row, else for a compass way the "*" row; None when it says none."""
    rows = {row[0]: row[1] for row in reading.get('rises') or [] if is_rise(row)}
    return rows.get(direction, None if direction in ('up', 'down') else rows.get('*'))


def height_census(mm, keys, index, readings):
    """The zone's logic as a program sees it, over the readings given ({key: reading}): an exit both of whose rooms
    were read should climb one way and fall the other, and a way up should not lead to a `pos` lower by more than
    0.25. Returns (census, [the disagreements])."""
    census, odd = collections.Counter(), []
    for key, r in sorted(readings.items()):
        i = index.get(key)
        if i is None:
            continue
        pos = (r.get('verdicts') or r).get('pos')
        for d in exit_dirs(mm[i]):
            here = grade_of(r, WORD[d])
            targets = [t for t in mm[i]['exs'][d] if t in mm and t != i]
            t = far_of(mm, i, d, targets)
            other = readings.get(keys[t]) if t is not None else None
            if here is None or other is None:
                continue
            back = [WORD[b] for b in exit_dirs(mm[t]) if i in mm[t]['exs'][b]]
            there = grade_of(other, back[0]) if back else None
            if there is not None and key < keys[t]:
                if SIGN[here] == -SIGN[there]:
                    census['exit pairs that agree'] += 1
                elif SIGN[here] == SIGN[there]:
                    census['exit pairs that both climb or both fall'] += 1
                    odd.append('%s %s %s / %s %s %s' % (key, WORD[d], here, keys[t], back[0], there))
                else:
                    census['exit pairs level on one side only'] += 1
            other_pos = (other.get('verdicts') or other).get('pos')
            if SIGN[here] > 0 and is_pos(pos) and is_pos(other_pos) and other_pos[0][0] < pos[0][0] - 0.25:
                census['a way up to a pos lower by more than 0.25'] += 1
                odd.append('%s %s %s to a lower pos (%s -> %s)' % (key, WORD[d], here, pos[0], other_pos[0]))
    return census, odd


def cmd_check(a):
    mm = load(a.map)
    keys, index = by_key(mm)
    prompt = a.prompt or None
    census = collections.Counter()
    bases = collections.Counter()
    bad_quotes, problems, again = [], [], []
    per_reader = collections.defaultdict(collections.Counter)
    out_chars = 0
    height, fields, off, everyone = collections.Counter(), collections.Counter(), collections.Counter(), {}
    would = collections.Counter()
    sides = collections.Counter()
    for f, n, line, r in checked_lines(a.paths, problems, census):
        out_chars += len(line)
        if is_sides(r):         # the sides supplement: a record and rules of its own
            sides['lines'] += 1
            _, why = sides_checked(mm, index, r, sides, prompt)
            if why:
                sides['rooms to read again'] += 1
                again.append('%s\t%s' % (r.get('key'), why))
                problems.append('%s:%d %s: %s' % (f, n, r.get('key'), why))
            continue
        census['lines'] += 1
        if isinstance(r, dict) and version_of(r) == 4:      # checked by rr-4's rules; what `restamp` would do
            normalised(mm, index, r, would, older=True)
        r = normalised(mm, index, r, census)
        why = must_reread(mm, index, r, prompt)
        key = r.get('key') if isinstance(r, dict) else None
        if why:
            census['rooms to read again'] += 1
            again.append('%s\t%s' % (key, why))
            problems.append('%s:%d %s: %s' % (f, n, key, why))
            if key not in index:
                continue
        i = index[key]
        reader = (r.get('reader') or {}).get('model', '?')
        own, near = own_text(mm, i), None
        quotes = [(path, q, basis) for path, _, basis, evidence in features_of(r) for q in evidence if is_quote(q)]
        quotes += [(path, q, None) for path, q in loose_quotes(r) if is_quote(q)]
        for path, q, basis in quotes:
            census['quotes'] += 1
            per_reader[reader]['quotes'] += 1
            if fold(q) in own:
                continue
            near = near if near is not None else neighbour_text(mm, i)
            if fold(q) in near:
                census['quotes from a neighbour'] += 1
                per_reader[reader]['neighbour'] += 1
                continue
            census['quotes not found'] += 1
            per_reader[reader]['not found'] += 1
            bad_quotes.append('%s %s %s: "%s"' % (key, reader, path, q[:90]))
        random_exit = any('RANDOM' in mm[i]['xf'].get(d, ()) for d in exit_dirs(mm[i]))
        for path, value, basis, evidence in features_of(r):
            bases[basis] += 1
            census['features'] += 1
            per_reader[reader]['features'] += 1
            quoted = sum(1 for q in evidence if is_quote(q))
            if basis in ('stated', 'implied') and quoted == 0:
                census['stated or implied without a quote'] += 1
                per_reader[reader]['unquoted'] += 1
            for q in evidence:
                if isinstance(q, str) and q.startswith('src:') and NOT_A_SOURCE.search(q):
                    census['a source that is the card or the prompt'] += 1
            if path == 'verdicts.deathtrap' and value is True:
                census['deathtrap true'] += 1
            if path == 'verdicts.maze' and value is True:
                census['maze true'] += 1
                if not random_exit and not MAZE_WORDS.search(own):
                    census['maze true without a RANDOM exit or the words'] += 1
                    again.append('%s\tmaze true without a RANDOM exit or the words' % key)
        per_reader[reader]['rooms'] += 1
        everyone[key] = r
        verdicts = r.get('verdicts') or r       # a supplement line has them at the top
        if is_feature(verdicts.get('elevation')):
            height['elevation ' + verdicts['elevation'][1]] += 1
        if is_feature(verdicts.get('pos')):
            height['pos ' + verdicts['pos'][1]] += 1
        rises = [row for row in r.get('rises') or [] if is_rise(row)]
        height['rooms with rises'] += bool(rises)
        height['rise rows'] += len(rises)
        for row in rises:
            height['rise ' + row[2]] += 1
        seen_here = set()
        for row in r.get('features') or []:
            if sparse_key(row):
                seen_here.add('%s.%s' % (row[0], row[1]) if sparse_key(row)[1] else row[0])
                off.update('%s.%s %s' % (row[0], row[1], w) for w in off_list(row))
        for direction, e in (r.get('exits') or {}).items():
            d = DIRS.get(direction)
            if isinstance(e, dict) and d and 'HIDDEN' in mm[i]['dflags'].get(d, []) and is_feature(e.get('door')):
                seen_here.add('exits.door on a secret door')
        if any(isinstance(p, dict) and p.get('text') for p in r.get('props') or []):
            seen_here.add('props.text')
        fields.update(seen_here)
    zone, odd = height_census(mm, keys, index, everyone)
    left_out = sum(len(mm[index[k]]['exs'].get('?', ())) > 0 for k in everyone if k in index)
    if left_out:
        census['rooms with an exit of unknown direction (left out of the pairing)'] = left_out
    if sides:
        sides_report(sides, a.show)
    if census['lines'] or not sides:    # a run folder of sides only has no room readings to report
        print('census:', dict(census))
        if would:
            print('restamp would, in the rr-4 lines:', dict(would))
        print('height:', dict(sorted(height.items())))
        print('height across exits:', dict(zone))
        for line in odd[:a.show]:
            print('height disagreement:', line)
        print('rooms with each scene field (of %d):' % len(everyone), dict(fields.most_common()))
        if off:
            print('scene values off the list:', dict(off.most_common(20)))
        print('bases:', dict(bases))
    elif +census:
        print('census:', dict(+census))
    for reader, c in sorted(per_reader.items()):
        print('reader %s: %s' % (reader, dict(c)))
    for p in problems[:40]:
        print('problem:', p)
    for q in bad_quotes[:a.show]:
        print('quote not in the text:', q)
    if a.tokens:
        in_chars = sum(os.path.getsize(p) for p in a.tokens.split(','))
        print('input batch chars %d (~%d tokens at 3.6 chars/token), output chars %d (~%d tokens at 3.0 chars/token for '
              'JSON), %d lines' % (in_chars, in_chars / 3.6, out_chars, out_chars / 3.0,
                                   census['lines'] + sides['lines']))
    if a.failed:
        with open(a.failed, 'w', encoding='utf-8') as f:
            f.write(''.join(line + '\n' for line in again))
        print('%d rooms to read again -> %s' % (len(again), a.failed))
    return 1 if problems else 0


def split_objects(line):
    """The JSON objects on one line: a reader sometimes runs two lines together."""
    decoder, found, at = json.JSONDecoder(), [], 0
    while at < len(line):
        while at < len(line) and line[at] in ' \t,':
            at += 1
        if at >= len(line):
            break
        obj, at = decoder.raw_decode(line, at)
        found.append(obj)
    return found


def gathered(paths):
    """{key: reading} from the readers' files, the last reading of a key winning; lines run together are split,
    escaped quotes mended, a run folder's text hashes stamped; lines that do not parse are reported and left out."""
    rooms, repaired, broken = {}, 0, []
    for f, n, line in read_lines(paths):
        try:
            objs, mended = parsed(line)
        except ValueError as e:
            broken.append('%s:%d %s' % (f, n, e))
            continue
        repaired += mended
        for obj in objs:
            if isinstance(obj, dict) and obj.get('key'):
                rooms[obj['key']] = stamped(f, obj)
    return rooms, repaired, broken


def dumped(reading):
    return json.dumps(reading, ensure_ascii=False, separators=(',', ':'))


def cmd_merge(a):
    """Readers' batch files -> one JSONL sorted by key (the run reads the rooms left out again)."""
    rooms, repaired, broken = gathered(a.paths)
    with open(a.out, 'w', encoding='utf-8') as h:
        for key in sorted(rooms):
            h.write(dumped(rooms[key]) + '\n')
    print('%d rooms -> %s; %d lines mended, %d left out' % (len(rooms), a.out, repaired, len(broken)))
    for b in broken:
        print('left out:', b)


def write_gz(path, lines):
    with gzip_writer(path, 'wt') as handle:
        handle.writelines(line + '\n' for line in lines)


def cmd_store(a):
    """The readers' files into data/world/readings/<area>.jsonl.gz: only lines that need no re-reading, sorted by
    key, over what the area's file already holds; and index.json."""
    mm = load(a.map)
    keys, index = by_key(mm)
    prompt = a.prompt
    rooms, repaired, broken = gathered(a.paths)
    kept, refused = collections.defaultdict(dict), []
    heights = collections.defaultdict(dict)
    facts = collections.Counter()
    side_rooms, side_census = collections.defaultdict(dict), collections.Counter()
    for key, reading in rooms.items():
        if is_sides(reading):       # the sides supplement: stored apart, in <out-dir>/sides
            reading, why = sides_checked(mm, index, reading, side_census, prompt)
            if why:
                refused.append('%s\t%s' % (key, why))
            else:
                side_rooms[slug(area_of(mm, index[key]))][key] = reading
            continue
        reading = normalised(mm, index, reading, facts)
        why = must_reread(mm, index, reading, prompt, a.since)
        if why:
            refused.append('%s\t%s' % (key, why))
        elif 'verdicts' not in reading:
            heights[slug(area_of(mm, index[key]))][key] = reading
        else:
            kept[slug(area_of(mm, index[key]))][key] = reading
    os.makedirs(a.out_dir, exist_ok=True)
    census = {}
    merged = 0
    for area in sorted(set(kept) | set(heights)):
        new = kept.get(area, {})
        path = os.path.join(a.out_dir, area + '.jsonl.gz')
        old = {}
        if os.path.isfile(path):
            for _, _, line in read_lines([path]):
                r = json.loads(line)
                if not newer_copy(old.get(r['key']), r):
                    old[r['key']] = r
        old.update(new)
        for key, h in heights.get(area, {}).items():
            # A supplement goes into the stored reading of the same text, which keeps its own version (and so its own
            # rules): its height replaces the old, its scene rows replace the old reading's rows of the same names;
            # `reader.supplement` says who read them, with which prompt and when.
            if key not in old or old[key].get('text_hash') != h.get('text_hash'):
                refused.append('%s\tno stored reading of this text to take the supplement' % key)
                continue
            r = dict(old[key])
            r['verdicts'] = dict(r.get('verdicts') or {}, elevation=h['elevation'], pos=h['pos'])
            r['rises'] = h.get('rises') or []
            scene = [row for row in h.get('features') or [] if sparse_key(row)]
            named = {sparse_key(row) for row in scene}
            r['features'] = [row for row in r.get('features') or [] if sparse_key(row) not in named] + scene
            r['reader'] = dict(r.get('reader') or {}, supplement=h.get('reader'))
            old[key] = r
            merged += 1
        write_gz(path, [dumped(old[key]) for key in sorted(old)])
        census[area] = len(old)
    drop_doubles(a.out_dir, kept)
    if side_rooms:
        store_sides(a, side_rooms, side_census)
    if kept or heights or not side_rooms:       # a run of sides only leaves the room readings' index as it is
        write_index(a.out_dir, a.map, prompt_version())
    print('%d readings kept in %d areas -> %s; %d lines mended, %d did not parse, %d to read again'
          % (sum(len(v) for v in kept.values()), len(kept), a.out_dir, repaired, len(broken), len(refused)))
    if heights:
        print('%d supplements taken into their stored readings' % merged)
    if facts:
        print('set from the flags:', dict(facts))
    if a.failed:
        with open(a.failed, 'w', encoding='utf-8') as f:
            f.write(''.join(line + '\n' for line in refused + ['?\t' + b for b in broken]))
    for line in (refused + broken)[:20]:
        print('to read again:', line)
    return 0


def write_index(out_dir, map_path, prompt):
    """index.json of a readings directory: per area file its rooms, readers and prompt versions."""
    summary = {'schema': SCHEMA, 'prompt': prompt, 'map': {'file': os.path.basename(map_path)}, 'areas': {}}
    for path in sorted(glob.glob(os.path.join(out_dir, '*.jsonl.gz'))):
        readers, prompts, count = collections.Counter(), collections.Counter(), 0
        for _, _, line in read_lines([path]):
            r = json.loads(line)
            count += 1
            readers[(r.get('reader') or {}).get('model', '?')] += 1
            prompts[(r.get('reader') or {}).get('prompt', '?')] += 1
        summary['areas'][os.path.basename(path)[:-len('.jsonl.gz')]] = {'rooms': count, 'readers': dict(readers),
                                                                      'prompts': dict(prompts)}
    summary['rooms'] = sum(v['rooms'] for v in summary['areas'].values())
    summary['stored'] = datetime.date.today().isoformat()
    with open(os.path.join(out_dir, 'index.json'), 'w', encoding='utf-8') as f:
        json.dump(summary, f, ensure_ascii=False, indent=1, sort_keys=True)
        f.write('\n')


def store_sides(a, side_rooms, census):
    """The sides readings that passed, into <out-dir>/sides/<area>.jsonl.gz (sorted by key, over what the area's
    file holds, a room's newest line winning), and sides/index.json. Never into the room readings' files."""
    out_dir = os.path.join(a.out_dir, SIDES_DIR)
    os.makedirs(out_dir, exist_ok=True)
    for area, new in sorted(side_rooms.items()):
        path = os.path.join(out_dir, area + '.jsonl.gz')
        old = {}
        if os.path.isfile(path):
            for _, _, line in read_lines([path]):
                r = json.loads(line)
                old[r['key']] = r
        old.update(new)
        write_gz(path, [dumped(old[key]) for key in sorted(old)])
    write_index(out_dir, a.map, prompt_version(SIDES_PROMPT))
    print('%d sides readings kept in %d areas -> %s (%d side rows; %d rows dropped by the rules)'
          % (sum(len(v) for v in side_rooms.values()), len(side_rooms), out_dir, census['rows: kept'],
             sum(n for k, n in census.items() if k.startswith('dropped: '))))


def cmd_keys(a):
    """The overlay keys of a block's rooms, one a line: the mask tools/pandora_match.py resolved for the area
    (data/world/pandora_match.json), its blank rooms left out; --only=outdoor or indoor; --skip-done leaves out
    the rooms a stored room reading covers (so what is written is what a full read still has to read)."""
    mm = load(a.map)
    keys, index = by_key(mm)
    with open(a.match, encoding='utf-8') as f:
        blocks = json.load(f)['areas']
    if not (blocks.get(a.block) or {}).get('mask'):
        raise SystemExit('%s has no mask for %r (it has: %s)' % (a.match, a.block, ', '.join(
            sorted(k for k, v in blocks.items() if v.get('mask')))))
    ids = [index[k] for k in blocks[a.block]['mask'] if k in index and not blank(mm[index[k]])]
    if a.only != 'all':
        ids = [i for i in ids if outdoor(mm[i]) == (a.only == 'outdoor')]
    if a.skip_done:
        done = done_keys(mm, index, a.skip_done, a.since)
        ids = [i for i in ids if keys[i] not in done]
    with open(a.out, 'w', encoding='utf-8') as f:
        f.write(''.join(key + '\n' for key in sorted(keys[i] for i in ids)))
    by_area = collections.Counter(area_of(mm, i) or '(no area)' for i in ids)
    print('%d keys of %s (%s%s) -> %s: %s' % (len(ids), a.block, a.only, ', not read yet' if a.skip_done else '',
                                              a.out, ', '.join('%s %d' % item for item in by_area.most_common())))
    return 0


def newest_lines(paths):
    """({key: (file, line number, reading)}, [(key, file, line number, reading)]): per key the line of the newest
    reader date (the later file on a tie), and the older lines of the same key in another place, the doubles a
    room that changed area leaves behind."""
    newest, doubles = {}, []
    for f, n, line in read_lines(paths):
        r = json.loads(line)
        key = r.get('key')
        old = newest.get(key)
        if old is None:
            newest[key] = (f, n, r)
        elif (r.get('reader') or {}).get('date', '') >= (old[2].get('reader') or {}).get('date', ''):
            doubles.append((key,) + old)
            newest[key] = (f, n, r)
        else:
            doubles.append((key, f, n, r))
    return newest, doubles


def stale_rooms(mm, index, paths):
    """([(key, name)] of the newest lines whose text_hash is not the room's, [(key, name, file)] of the doubles)."""
    newest, doubles = newest_lines(paths)
    stale = []
    for key, (f, n, r) in sorted(newest.items(), key=lambda item: str(item[0])):
        i = index.get(key)
        if i is None or r.get('text_hash') != text_hash(mm, i):
            stale.append((key, mm[i]['name'] if i is not None else '(gone)'))
    return stale, [(key, mm[index[key]]['name'] if key in index else '(gone)', f) for key, f, n, r in doubles
                   if key in index and r.get('text_hash') != text_hash(mm, index[key])]


def stale_sides(mm, index, paths):
    """[(key, name)] of the newest sides lines (prompt sd-2, the `sides` folder of each readings folder) whose text_hash is not the
    room's. The bake does not look at this hash (bake/surface/land_world.py takes the last line of a key as it is)."""
    folders = [os.path.join(p, SIDES_DIR) for p in paths if os.path.isdir(os.path.join(p, SIDES_DIR))]
    if not folders:
        return []
    return stale_rooms(mm, index, folders)[0]


def stale_lines(mm, index, paths):
    """What a person needs after a map edit, one line a room: the key, the name and the next step; then the totals.
    ([], 0) when every newest reading fits its room and no key is stored twice."""
    stale, doubles = stale_rooms(mm, index, paths)
    lines = ['stale %s %s: read this room again (prepare --keys=%s, read, check, store)' % (key, name, key)
             for key, name in stale]
    lines += ['double %s %s: an older copy lies in %s; `room_reading.py stale --drop-doubles` drops it' % (key, name, f)
              for key, name, f in doubles]
    lines += ['stale-sides %s %s: read its sides again (prepare --sides --keys-file=FILE, read, check, store)' % (key, name)
              for key, name in stale_sides(mm, index, paths)]
    return lines


def stale_summary(map_path, paths=None):
    """A map edit's one line for the tools that write the map (tools/map_import.py): how many stored readings the
    edit left out of date, and the command that names them."""
    paths = paths or [READINGS]
    mm = load(map_path)
    keys, index = by_key(mm)
    stale, doubles = stale_rooms(mm, index, paths)
    if not stale and not doubles:
        return 'readings: every stored room reading fits its room'
    return ('readings: %d stored room readings no longer fit their room (%d stored twice); the rooms are named by: '
            'python3 tools/room_reading.py stale --map=%s %s' % (len(stale), len(doubles), map_path, ' '.join(paths)))


def cmd_stale(a):
    """Rooms whose newest stored reading was made for another text, one `stale KEY NAME` a line; and `double`
    lines for a key stored twice (an older copy, no longer fitting the room, in another area's file), which `--drop-doubles` removes."""
    mm = load(a.map)
    keys, index = by_key(mm)
    stale, doubles = stale_rooms(mm, index, a.paths)
    if a.drop_doubles and doubles:
        dropped, folders = drop_older_copies(mm, index, a.paths)
        for folder in folders:
            write_index(folder, a.map, prompt_version())
        print('%d older copies dropped' % dropped)
        doubles = stale_rooms(mm, index, a.paths)[1]
    for key, name in stale:
        print('stale %s %s' % (key, name))
    sides = stale_sides(mm, index, a.paths)
    for key, name in sides:
        print('stale-sides %s %s' % (key, name))
    for key, name, f in doubles:
        print('double %s %s: older copy in %s, drop it' % (key, name, f))
    print('%d stale' % len(stale) + (', %d sides stale' % len(sides) if sides else '') + (', %d doubles' % len(doubles) if doubles else ''))
    return 1 if doubles else 0


def drop_older_copies(mm, index, paths):
    """Writes the files again without the older copies of a key that no longer fit the room (a copy that still
    fits is harmless and stays). Only .jsonl.gz files are written. The folders written are returned with the count."""
    _, doubles = newest_lines(paths)
    gone, count = collections.defaultdict(set), 0
    for key, f, n, r in doubles:
        if key in index and r.get('text_hash') != text_hash(mm, index[key]) and f.endswith('.gz'):
            gone[f].add(n)
            count += 1
    for f, numbers in gone.items():
        write_gz(f, [line for g, n, line in read_lines([f]) if n not in numbers])
    return count, sorted({os.path.dirname(f) for f in gone})


def newer_copy(held, line):
    """True when `held` (a stored reading of the key) is of the same text as `line` and read on a later date: the
    newest copy counts, whatever its place in the file (newest_lines says the same for the stale check)."""
    return (held is not None and held.get('text_hash') == line.get('text_hash')
            and (held.get('reader') or {}).get('date', '') > (line.get('reader') or {}).get('date', ''))


def drop_doubles(out_dir, kept):
    """Lines of the keys just stored in <area>.jsonl.gz leave every other area file of the folder."""
    elsewhere = {area: {k for other, v in kept.items() if other != area for k in v} for area in kept}
    for path in sorted(glob.glob(os.path.join(out_dir, '*.jsonl.gz'))):
        area = os.path.basename(path)[:-len('.jsonl.gz')]
        lines = [line for _, _, line in read_lines([path])]
        gone = elsewhere.get(area)
        if gone is None:
            gone = {k for v in kept.values() for k in v}
        keep = [line for line in lines if json.loads(line)['key'] not in gone]
        if len(keep) != len(lines):
            write_gz(path, keep)
            print('%d older copies of re-stored rooms left %s' % (len(lines) - len(keep), os.path.basename(path)))


# Each grade as a step in height (storeys of 4.6 units, the relief reading's ledge: docs/current/map-knowledge.md, "The relief reading"), and the weight of a basis.
STEP = {'++': 4.6, '+': 1.5, '=': 0.0, '-': -1.5, '--': -4.6}
WEIGHT = {'stated': 1.0, 'implied': 0.7, 'context': 0.4, 'lore': 0.3, 'guess': 0.1}
# How far p = 1 stands over p = 0 in an area, in the same units, and how much pos pulls a room toward it.
ZONE_BAND = 30.0
POS_WEIGHT = 0.05


def zone_heights(mm, keys, index, readings, rounds=400):
    """The zone's logic as a program (docs/current/map-knowledge.md, "Room readings"): one relative height a room from the rises of its
    exits (both rooms' rows, each weighed by its basis) and a weak pull toward its `pos` in the area's band, solved by
    Gauss-Seidel; then the flags where the read rooms disagree with the solved land. ({key: entry}, Counter)."""
    rows, pulls = collections.defaultdict(list), {}
    for key, r in readings.items():
        i = index.get(key)
        if i is None:
            continue
        verdicts = r.get('verdicts') or r
        pos = verdicts.get('pos')
        if is_pos(pos) and pos[1] != 'guess':
            pulls[key] = (pos[0][0] * ZONE_BAND, POS_WEIGHT * WEIGHT.get(pos[1], 0.1))
        basis = {row[0]: row[2] for row in r.get('rises') or [] if is_rise(row)}
        for d in exit_dirs(mm[i]):
            grade = grade_of(r, WORD[d])
            targets = [t for t in mm[i]['exs'][d] if t in mm and t != i and keys[t] in readings]
            if grade is None or not targets:
                continue
            w = WEIGHT.get(basis.get(WORD[d], basis.get('*')), 0.1)
            if d in 'ud' and grade in ('++', '--'):
                w *= 0.5
            other = keys[far_of(mm, i, d, targets)]
            rows[key].append((other, STEP[grade], w, WORD[d], grade))
            rows[other].append((key, -STEP[grade], w, None, None))
    nodes = sorted(set(rows) | set(pulls))
    height = {k: pulls.get(k, (ZONE_BAND * 0.3, 0))[0] for k in nodes}
    for _ in range(rounds):
        for k in nodes:
            num = den = 0.0
            for other, step, w, _, _ in rows[k]:
                num += w * (height[other] - step)
                den += w
            if k in pulls:
                num += pulls[k][1] * pulls[k][0]
                den += pulls[k][1]
            if den:
                height[k] = num / den
    low = min(height.values()) if height else 0.0
    out, census = {}, collections.Counter()
    for k in nodes:
        flags = []
        for other, step, w, direction, grade in rows[k]:
            if direction is None:
                continue
            solved = height[other] - height[k]
            if step and solved * step < 0 and abs(solved) > 1.0:
                flags.append('%s read %s, solved %+.1f' % (direction, grade, solved))
        r = readings[k] if k in readings else {}
        e = (r.get('verdicts') or r).get('elevation')
        around = [height[o] for o, _, _, d, _ in rows[k] if d]
        if is_feature(e) and around:
            if e[0] in ('peak', 'high') and height[k] < min(around) - 1.0:
                flags.append('read %s, lower than every neighbour' % e[0])
            if e[0] in ('low', 'sunken', 'pit') and height[k] > max(around) + 1.0:
                flags.append('read %s, higher than every neighbour' % e[0])
        census['rooms'] += 1
        census['rooms flagged'] += bool(flags)
        out[k] = {'h': round(height[k] - low, 1), 'flags': flags}
    return out, census


def cmd_zone(a):
    """The zone pass over the readings of the given files (a run's out/ or the store), area by area: relative
    heights and flags, written to --out (JSON); nothing in data/ is written unless --out names it."""
    mm = load(a.map)
    keys, index = by_key(mm)
    readings = {}
    for f, _, line in read_lines(a.paths):
        try:
            objs, _ = parsed(line)
        except ValueError:
            continue
        for r in objs:
            if isinstance(r, dict) and r.get('key') in index:
                readings[r['key']] = normalised(mm, index, stamped(f, r), collections.Counter())
    by_area = collections.defaultdict(dict)
    for key, r in readings.items():
        by_area[slug(area_of(mm, index[key]))][key] = r
    result, total = {}, collections.Counter()
    for area, group in sorted(by_area.items()):
        heights, census = zone_heights(mm, keys, index, group)
        result[area] = {'census': dict(census), 'rooms': heights}
        total.update(census)
        print('%s: %d rooms, %d flagged, heights 0 to %.1f' % (area, census['rooms'], census['rooms flagged'],
                                                              max([v['h'] for v in heights.values()] or [0])))
        for key, v in list(heights.items()):
            for flag in v['flags'][:2]:
                if a.show > 0:
                    print('  flag %s %s: %s' % (key, mm[index[key]]['name'], flag))
                    a.show -= 1
    if a.out:
        with open(a.out, 'w', encoding='utf-8') as f:
            json.dump({'schema': SCHEMA, 'prompt': prompt_version(), 'areas': result}, f, ensure_ascii=False, indent=1)
    print('in all:', dict(total))
    return 0


def contradictions(room, reading):
    """The hard facts a reading contradicts (the laptop's analysis of 2026-10-02 counted 555 rr-4 readings): a sky
    not open with SUNDEATH, a service without its mob flag, not dark with DARK, a maze without a RANDOM exit."""
    verdicts = reading.get('verdicts') or {}
    found = []
    if room['flags'].get('sundeath') == 'SUNDEATH' and is_feature(verdicts.get('sky')) and verdicts['sky'][0] != 'open':
        found.append('sky not open with SUNDEATH')
    if not service_flags(room) and any(is_row(row) and row[0] == 'services' for row in reading.get('features') or []):
        found.append('services without a mob flag')
    if room['flags'].get('light') == 'DARK' and is_feature(verdicts.get('light')) and verdicts['light'][0] != 'dark':
        found.append('not dark with DARK')
    random = any('RANDOM' in room['xf'].get(d, ()) for d in exit_dirs(room))
    if is_feature(verdicts.get('maze')) and verdicts['maze'][0] is True and not random:
        found.append('maze without RANDOM')
    return found


def cmd_restamp(a):
    """Stored rr-4 readings with the hard facts stamped as rr-5 and later have them (`normalised(older=True)`): the
    sun flag's open sky with the reader's cover kept as a look, the light flag, the maze and the deathtrap from the
    flags, a service without its flag kept as forage or dropped. The files are rewritten in place (with --dry, only
    counted); a restamped reading carries `reader.stamped`, the tool's version. Nothing is read again."""
    mm = load(a.map)
    keys, index = by_key(mm)
    version = prompt_version()
    census, before, after = collections.Counter(), collections.Counter(), collections.Counter()
    for path in sorted(glob.glob(os.path.join(a.dir, '*.jsonl.gz'))):
        lines, changed = [], 0
        for _, _, line in read_lines([path]):
            r = json.loads(line)
            if version_of(r) == 4 and r.get('key') in index:
                room = mm[index[r['key']]]
                census['rr-4 readings'] += 1
                was = contradictions(room, r)
                before.update(was)
                if was:
                    before['readings with a contradiction'] += 1
                new = normalised(mm, index, r, census, older=True)
                now = contradictions(room, new)
                after.update(now)
                if now:
                    after['readings with a contradiction'] += 1
                if new != r:
                    new['reader'] = dict(new.get('reader') or {}, stamped=version)
                    changed += 1
                    line = dumped(new)
            lines.append(line)
        census['readings changed'] += changed
        if changed and not a.dry:
            write_gz(path, lines)
        print('%s: %d readings changed' % (os.path.basename(path), changed))
    print('census:', dict(census))
    print('contradictions before:', dict(before))
    print('contradictions after:', dict(after))
    return 0


def cmd_runner_args(a):
    """The runner's args: the batches of a run folder whose output is not written yet, in the manifest's order."""
    with open(os.path.join(a.dir, 'batches.json'), encoding='utf-8') as f:
        manifest = json.load(f)
    areas_wanted = set(filter(None, (a.areas or '').split(',')))
    kinds = set(filter(None, (a.kinds or 'o,i,s').split(',')))
    picked, written = [], 0
    for b in manifest['batches']:
        area_slug, kind = b['name'].rsplit('.', 2)[0], b['kind'][0]
        if (areas_wanted and area_slug not in areas_wanted) or kind not in kinds:
            continue
        if os.path.isfile(b['out']) and os.path.getsize(b['out']) > 0:
            written += 1
            continue
        picked.append([b['name'], b['rooms']])
    if a.limit:
        picked = picked[:a.limit]
    out = {'dir': os.path.abspath(a.dir), 'date': a.date or datetime.date.today().isoformat(), 'model': a.model,
           'modelId': a.model_id, 'batches': picked}
    if manifest.get('mode') == 'supplement':
        out['partsOver'] = 400       # the lines are short (about 270 characters): one Write holds a batch
    if a.effort:
        out['effort'] = a.effort
    if a.width:
        out['width'] = a.width
    print(json.dumps(out, ensure_ascii=False, separators=(',', ':')))
    print('%d batches, %d rooms (%d batches are written already); prompt %s'
          % (len(picked), sum(b[1] for b in picked), written, manifest['prompt']), file=sys.stderr)
    return 0


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    sub = ap.add_subparsers(dest='cmd', required=True)
    lore = os.path.join(READINGS, 'lore')
    q = sub.add_parser('plan')
    q.add_argument('--map', required=True)
    q.add_argument('--batch', type=int, default=BATCH)
    q.add_argument('--batch-indoor', type=int, default=BATCH_INDOOR)
    q.add_argument('--skip-done', action='append', default=[])
    q.add_argument('--since', default=SINCE, help='a stored reading of this prompt version or later counts as read')
    q.add_argument('--lore', default=lore)
    q.add_argument('--json', action='store_true')
    p = sub.add_parser('prepare')
    p.add_argument('--map', required=True)
    p.add_argument('--seed')
    p.add_argument('--keys')
    p.add_argument('--count', type=int, default=25)
    p.add_argument('--same-area', action='store_true')
    p.add_argument('--out')
    p.add_argument('--all', action='store_true')
    p.add_argument('--area')
    p.add_argument('--out-dir')
    p.add_argument('--batch', type=int, default=BATCH)
    p.add_argument('--batch-indoor', type=int, default=BATCH_INDOOR)
    p.add_argument('--only', choices=('all', 'outdoor', 'indoor'), default='all')
    p.add_argument('--keys-file', help='with --all: read only the rooms whose keys this file lists (one a line)')
    p.add_argument('--skip-done', action='append', default=[])
    p.add_argument('--since', default=SINCE, help='a stored reading of this prompt version or later counts as read')
    p.add_argument('--model-id', default=READER_MODEL, help='what the readers are, for the reader stamp')
    p.add_argument('--lore', default=lore)
    p.add_argument('--supplement', '--elevation', dest='supplement', action='store_true',
                   help="rr-6's height and scene rows for stored readings (prompt-supplement.md), into --out-dir")
    p.add_argument('--from', dest='from_dir', action='append', default=[],
                   help='with --supplement: the stored readings (default data/world/readings)')
    p.add_argument('--of', default='rr-5', help='with --supplement: the prompt version to supplement (or all)')
    p.add_argument('--basis', default='all', help='with --supplement: only rooms whose elevation has these bases')
    p.add_argument('--batch-supplement', type=int, default=BATCH_SUPPLEMENT)
    p.add_argument('--sides', action='store_true',
                   help='the sides supplement (sides_prompt.md, sd-1): batches of --batch-sides rooms into --out-dir; '
                        '--area, --keys-file and --only choose the rooms, --skip-done=DIR leaves out those a stored '
                        'sides reading (DIR or DIR/sides) covers')
    p.add_argument('--batch-sides', type=int, default=BATCH_SIDES)
    c = sub.add_parser('check')
    c.add_argument('--map', required=True)
    c.add_argument('--tokens')
    c.add_argument('--show', type=int, default=30)
    c.add_argument('--prompt', help='the prompt version every line must carry (rooms of another are read again)')
    c.add_argument('--failed', help='write the keys to read again, and why, to this file')
    c.add_argument('paths', nargs='+')
    m = sub.add_parser('merge')
    m.add_argument('--out', required=True)
    m.add_argument('paths', nargs='+')
    t = sub.add_parser('store')
    t.add_argument('--map', required=True)
    t.add_argument('--out-dir', default=READINGS)
    t.add_argument('--prompt', help='keep only readings of exactly this prompt version')
    t.add_argument('--since', default=SINCE, help='keep readings of this prompt version or later (default rr-4)')
    t.add_argument('--failed')
    t.add_argument('paths', nargs='+')
    s = sub.add_parser('stale')
    s.add_argument('--drop-doubles', action='store_true', help='write the files again without the older copy of a key stored twice')
    s.add_argument('--map', required=True)
    s.add_argument('paths', nargs='+')
    r = sub.add_parser('runner-args')
    r.add_argument('dir')
    r.add_argument('--areas', help='area slugs, comma-separated (default: all)')
    r.add_argument('--kinds', help='o (outdoor), i (indoor), s (supplement); default all')
    r.add_argument('--limit', type=int, default=0)
    r.add_argument('--date')
    r.add_argument('--model', default='sonnet')
    r.add_argument('--model-id', default='claude-sonnet-5-5')
    r.add_argument('--effort')
    r.add_argument('--width', type=int, default=0, help='readers at once (default: the harness decides)')
    k = sub.add_parser('keys')
    k.add_argument('--map', required=True)
    k.add_argument('--block', required=True, help='an area of data/world/pandora_areas.json, e.g. misty-block')
    k.add_argument('--match', required=True, help="the matcher's output, which holds the block's mask (a release's data/world/pandora_match.json)")
    k.add_argument('--only', choices=('all', 'outdoor', 'indoor'), default='all')
    k.add_argument('--skip-done', action='append', default=[],
                   help='leave out the rooms a stored room reading in this directory covers')
    k.add_argument('--since', default=SINCE)
    k.add_argument('--out', required=True)
    z = sub.add_parser('zone')
    z.add_argument('--map', required=True)
    z.add_argument('--out', help='write the heights and flags here (JSON)')
    z.add_argument('--show', type=int, default=20)
    z.add_argument('paths', nargs='+')
    w = sub.add_parser('restamp')
    w.add_argument('--map', required=True)
    w.add_argument('--dir', default=READINGS)
    w.add_argument('--dry', action='store_true', help='count, write nothing')
    a = ap.parse_args(argv)
    return {'keys': cmd_keys, 'zone': cmd_zone, 'restamp': cmd_restamp, 'runner-args': cmd_runner_args, 'plan': cmd_plan, 'prepare': cmd_prepare, 'check': cmd_check, 'merge': cmd_merge, 'store': cmd_store,
            'stale': cmd_stale}[a.cmd](a) or 0


if __name__ == '__main__':
    sys.exit(main())
