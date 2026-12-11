#!/usr/bin/env python3
"""Gem studies through the Message Batches API (the user, 2026-11-22: "For the studies, I asked you to use the batch API. I have
credit here."). A special place's study (indemma-knowledge readings/gem-studies/, ADR 0096: the rooms around, the lore, the exits and leaves, the size and fit, the
picture prompt with its machine spec, the open questions) is written by a model through tools/claude_batch.py, paid from the API
credit, not by a Claude Code agent. This tool does the mechanical parts round the writing, never the writing itself (the pattern of
tools/place_reading.py and tools/model_writeup.py):

  prepare PLACE...  gathers each place locally, with no model call, and writes a run folder for tools/claude_batch.py (--run=DIR):
                    the system prompt (data/gem_studies/study_prompt.md: the study format, the project's rules, Fable's checklist,
                    the example study; sent cached) and one request a place, the place's data as the user message:
                      - the place's rooms with names and full words (contents, flags, exits);
                      - the ring: the rooms on and around the bed's cells and the rooms the place's ways lead to, with their key words;
                      - the exits out of the place, their DOOR / HIDDEN flags and door names, the doors inside; the ways in
                        (found.json portals) and which of them arrive at the bed;
                      - the bed: its cells, metres and the room the model has (bed less the apron), in the world and in the model's frame;
                      - the mobs met in the rooms (data/mobs/mobs.json, matched by their room lines in the rooms' contents);
                      - the areas and their lore cards (data/world/readings/lore/);
                      - tools/gem_spec.py's spec of a draft row (the gems_hand.json row where there is one, else tools/gem_draft.py's),
                        its footprint set to fill the bed;
                      - the hand row's reason and the installed piece;
                      - ahead of the data, the user's notes for the place (indemma-knowledge readings/gem-studies/user-notes.json: `global` and the
                        place's entry, matched by slug, name, space or row; --note adds more): they win over the study's own
                        reading. A place whose entry says `skip` gets no request (the reason is printed).
                    A PLACE is a space id (`space:fornost-erain`; a gems_hand row of that space is taken with it, and its `also`
                    spaces), a row id (`gem.fornost`), room ids joined by commas (`3373,3855` or `mume:1685212`), or
                    `row:TEXT`: the table row of the sweep files (map-sweep.md, census.md, prominence.md under
                    docs/tasks/sockets/, in the checkout or on origin/docs/map-sweep and origin/docs/prominence; --rows=FILE
                    first) that names TEXT; its space ids, else its room ids, are the place. `top:N`: the first N places of the
                    prominence table's "Top 20 that still need work" (section 2b), each as `row:NAME`; a name no row resolves to a
                    space or rooms is printed and left out.
  submit RUN        sends the run through tools/claude_batch.py (without --yes only prints what it would cost). One model and
                    effort a run (prepare --model, --effort: claude-opus-5-5 at high, as the readings). --review asks for a
                    second pass on --review-model (claude-fable-5-2, high) that reviews each study and returns its verdict and the
                    corrected prompt and spec (data/gem_studies/review_prompt.md); it is sent by `wait` once the studies are in
                    (RUN/review/, its own run folder). --wait waits at once.
  wait RUN          waits for the batches, fetches; with a review asked, prepares and sends it from the studies that pass
                    `check` and waits for it too. Prints the cost of both passes (tools/claude_batch.py's usage.json).
  check RUN         checks each answer: the study's sections in order, the prompt and the spec in section 5, the rules a machine
                    can see (every solid wall said strongly, one opening per way in at the bed, the gate widths in their class, no
                    HIDDEN way open, the footprint filling the bed, the prompt's words, no year after T.A. 2941, a polycount), and the
                    review's verdict and corrected prompt and spec by the same rules. Writes RUN/problems.txt and RUN/again.txt.
  store RUN         checks, then writes indemma-knowledge readings/gem-studies/<slug>.md: the study, with the review's corrected prompt and spec in
                    section 5 and its section 7 after it, and the run's provenance. A study that fails its check is not written
                    (--force writes it with its problems listed at the end).
  cost RUN          the cost of the run so far, both passes.

Usage:
  python3 tools/gem_study.py prepare space:fornost-erain --run=<storage>/gem-studies/fornost-1 [--note=TEXT]
  python3 tools/gem_study.py prepare top:20 --run=<storage>/gem-studies/top20-1
  python3 tools/gem_study.py submit <storage>/gem-studies/fornost-1 --review [--yes] [--wait]
  python3 tools/gem_study.py wait <storage>/gem-studies/fornost-1
  python3 tools/gem_study.py check <storage>/gem-studies/fornost-1
  python3 tools/gem_study.py store <storage>/gem-studies/fornost-1
  options: --map= (else the store's map) --found=data/overlays/found.json --gems=data/overlays/gems_hand.json
"""
from __future__ import annotations

import argparse
import datetime
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path[:0] = [ROOT, HERE]
from bake.shared import paths as store_paths  # noqa: E402
from bake.shared import map_seed  # noqa: E402
from bake.shared import mapxml  # noqa: E402
import claude_batch  # noqa: E402
import gem_draft  # noqa: E402
import gem_spec  # noqa: E402

STUDIES = os.path.join(store_paths.knowledge_repo(), 'readings', 'gem-studies')
PROMPTS = os.path.join(ROOT, 'data', 'gem_studies')
STUDY_PROMPT = os.path.join(PROMPTS, 'study_prompt.md')
REVIEW_PROMPT = os.path.join(PROMPTS, 'review_prompt.md')
EXAMPLE = os.path.join(PROMPTS, 'example_blackened_outpost.md')
FAMILY = os.path.join(HERE, 'meshy', 'family.json')
FOUND = os.path.join(ROOT, 'data', 'overlays', 'found.json')
MOBS = os.path.join(ROOT, 'data', 'mobs', 'mobs.json')
LORE = os.path.join(ROOT, 'data', 'world', 'readings', 'lore')
# The sweep files a `row:` or `top:` place is looked up in: in the checkout, else on the branch that holds them (REF:PATH).
SWEEP_FILES = ('docs/tasks/sockets/map-sweep.md', 'origin/docs/map-sweep:docs/tasks/sockets/map-sweep.md',
               'docs/tasks/sockets/census.md', 'docs/tasks/sockets/prominence.md',
               'origin/docs/prominence:docs/tasks/sockets/prominence.md')
PROMINENCE = ('docs/tasks/sockets/prominence.md', 'origin/docs/prominence:docs/tasks/sockets/prominence.md')
USER_NOTES = os.path.join(STUDIES, 'user-notes.json')
from bake.shared.grid import CELL_UNITS as CELL  # noqa: E402  (FIX.800: the one home; metres a cell (the design note 4.2))
APRON = 0.5                 # metres each side
FILL_MIN = 0.9              # the footprint's least share of the bed's room, per axis (rule 7)
FILL_MAX = 1.02
MODEL = 'claude-opus-5-5'
EFFORT = 'high'
REVIEW_MODEL = 'claude-fable-5-2'
MAX_TOKENS = 64000
OUT_TOKENS = 12000          # the study and the thinking, a guess for the estimate
SECTIONS = ('1. The place', '2. Legend and lore', '3. Exits and door leaves', '4. Size and fit', '5. The prompt',
            '6. Open questions')
VERDICTS = ('READY', 'FIXED', 'NEEDS USER')
LATER = ('war of the ring', 'fellowship', 'fourth age', 'five armies', 'elessar', 'ring-bearer', 'return of the king',
         'battle of the pelennor', 'downfall of sauron')
PROJECT_WORDS = ('mume', 'mmapper', 'socket', 'room id', 'gem')
OPENING = 'A single 3D game asset'
WORLD_SIDES = ('N', 'E', 'S', 'W')


# --- The prompts ---------------------------------------------------------------------------------------------------------------

def prompt_version(path):
    with open(path, encoding='utf-8') as handle:
        found = re.search(r'\((gsr?-\d+)\)', handle.readline())
    if not found:
        raise SystemExit('%s: no version (gs-N) in its first line' % path)
    return found.group(1)


def prompt_body(path):
    with open(path, encoding='utf-8') as handle:
        text = handle.read()
    return text.split('\n---\n', 1)[1].strip() if '\n---\n' in text else text.strip()


def study_system():
    with open(FAMILY, encoding='utf-8') as handle:
        family = json.load(handle)
    with open(EXAMPLE, encoding='utf-8') as handle:
        example = handle.read().strip()
    return prompt_body(STUDY_PROMPT).replace('{ARCHITECTURE_LOOK}', family['shared']['looks']['architecture']) \
        .replace('{EXAMPLE}', example)


def review_system():
    return prompt_body(REVIEW_PROMPT).replace('{STUDY_PROMPT}', study_system())


def gem_words():
    with open(FAMILY, encoding='utf-8') as handle:
        return [w.lower() for w in json.load(handle)['gems']['words']]


# --- The world -------------------------------------------------------------------------------------------------------------------

def load_rooms(path):
    return {r.id: r for r in mapxml.rooms_of(path)}


def space_rooms(found, space):
    entry = (found.get('bake') or {}).get('spaces', {}).get(space) or found.get('spaces', {}).get(space) or {}
    return [str(k) for k in entry.get('rooms') or ()]


def space_entry(found, space):
    return (found.get('bake') or {}).get('spaces', {}).get(space) or {}


def slug_of(text):
    return re.sub(r'[^a-z0-9]+', '-', text.lower()).strip('-')[:60] or 'place'


def source_lines(path, cache={}):
    """The lines of a sweep file: a path in the checkout, else REF:PATH read with git show (no file: no lines)."""
    if path in cache:
        return cache[path]
    full = path if os.path.isabs(path) else os.path.join(ROOT, path)
    out = []
    if os.path.exists(full):
        with open(full, encoding='utf-8') as handle:
            out = handle.read().splitlines()
    elif ':' in path:
        import subprocess
        done = subprocess.run(['git', '-C', ROOT, 'show', path], capture_output=True, text=True)
        out = done.stdout.splitlines() if done.returncode == 0 else []
    cache[path] = out
    return out


def cells_of_row(line):
    return [c.strip() for c in line.strip().strip('|').split('|')]


def sweep_row(text, files):
    """The table row of the sweep files that names the place `text` (case folded): (its space ids, its room ids, the line). A row
    whose first or second column starts with the name wins over one that only holds it; a row with no space or room id (the
    prominence table names places only) is followed to the row of the same name that has them."""
    needle = text.lower().strip()
    found = []
    for path in files:
        for line in source_lines(path):
            if line.startswith('|') and needle in line.lower() and not line.startswith('|---'):
                cols = [c.lower().replace('*', '') for c in cells_of_row(line)]
                named = any(c.startswith(needle) for c in cols[:2])
                found.append((not named, line))
    for _, line in sorted(found, key=lambda f: f[0]):
        spaces = list(dict.fromkeys(re.findall(r'space:[a-z0-9-]+', line)))
        rooms = [] if spaces else re.findall(r'\brooms? (\d{3,7}(?:, \d{3,7})*)', line)
        rooms = [r for group in rooms for r in group.split(', ')]
        if spaces or rooms:
            return spaces, rooms, line.strip()
    raise SystemExit('gem_study: no row with a space or room id names %r in %s' % (text, ', '.join(files)))


def top_places(count, files=PROMINENCE):
    """The names of the first `count` places of the prominence table's "Top 20 that still need work" (section 2b)."""
    for path in files:
        lines_in, names, inside = source_lines(path), [], False
        for line in lines_in:
            if line.startswith('### 2b.'):
                inside = True
            elif inside and line.startswith('#'):
                break
            elif inside and line.startswith('| ') and not line.startswith('| #'):
                names.append(re.sub(r'\s*\(.*$', '', cells_of_row(line)[1]).split(' - ')[0].strip())
        if names:
            return names[:count]
    raise SystemExit('gem_study: no prominence table (section 2b) in %s' % ', '.join(files))


def user_notes(place, path=USER_NOTES):
    """The user's notes for a place (indemma-knowledge readings/gem-studies/user-notes.json): (the global notes and the place's, the skip reason or
    None). A place entry applies when its key or one of its `match` words (case folded) is in the place's slug, name, space
    ids, row id or source."""
    data = store_paths.read_json(path, missing_ok=True, default={}) or {}
    hay = ' '.join([place['slug'], place['name'], place.get('source') or ''] + list(place['spaces'])
                   + ([place['row']['id']] if place.get('row') else [])).lower()
    notes, skip = list(data.get('global') or ()), None
    for key, entry in (data.get('places') or {}).items():
        words = [key] + list(entry.get('match') or ())
        if any(w.lower() in hay for w in words):
            notes += list(entry.get('notes') or ())
            skip = skip or entry.get('skip')
    return notes, skip


def grow_rooms(rooms, seeds, limit):
    """The seed rooms plus up to `limit` more, taken nearest first over exits into rooms of the seeds' own areas (open land:
    Carrock, Isengard, the barrow hills, named by only a few rooms in the sweep rows)."""
    ids, areas = list(seeds), {rooms[i].area for i in seeds if rooms[i].area}
    seen, queue, added = set(ids), list(ids), 0
    while queue and added < limit:
        for e in rooms[queue.pop(0)].exits:
            for t in e.to:
                if t and t in rooms and t not in seen and rooms[t].area in areas and added < limit:
                    seen.add(t)
                    ids.append(t)
                    queue.append(t)
                    added += 1
    return ids


def resolve(arg, rows, found, rooms, by_server, row_files=SWEEP_FILES, grow=0):
    """A PLACE argument as {slug, name, spaces, rooms, cells, row, source}. `grow` adds up to that many neighbouring rooms of
    the same area to a place named by rooms only (the bed stays the named rooms' cells)."""
    row, spaces, ids, source = None, [], [], arg
    if arg.startswith('gem.'):
        row = next((r for r in rows if r['id'] == arg), None)
        if row is None:
            raise SystemExit('gem_study: no gems_hand row %s' % arg)
    elif space_rooms(found, arg) or any(r.get('space') == arg for r in rows):
        # (a space's id as the found layer or a gem row names it, never read from its prefix: architecture_smoke space_family)
        row = next((r for r in rows if r.get('space') == arg), None)
        spaces = [arg]
    elif arg.startswith('row:'):
        spaces, ids, source = sweep_row(arg[4:], row_files)
        ids = [i for i in ids if i in rooms]
        row = next((r for r in rows if r.get('space') in spaces), None)
    else:
        ids = [by_server.get(k[5:], k[5:]) if k.startswith('mume:') else k for k in arg.split(',') if k]
    if row is not None:
        spaces = list(dict.fromkeys(([row['space']] if row.get('space') else []) + spaces + list(row.get('also') or ())))
        if not spaces and not ids:
            ids = [by_server.get(k.split(':', 1)[1], k.split(':', 1)[1]) for k in (row.get('rooms') or {})]
    for space in spaces:
        if not space_rooms(found, space):
            raise SystemExit('gem_study: no space %s in the found layer' % space)
        ids += [k for k in space_rooms(found, space) if k not in ids]
    missing = [k for k in ids if k not in rooms]
    if missing:
        raise SystemExit('gem_study: not on the map: %s' % ', '.join(missing[:10]))
    cells = None
    if row is not None and isinstance(row.get('cells'), list) and row['cells'] and isinstance(row['cells'][0], list):
        cells = [[int(c[0]), int(c[1])] for c in row['cells']]
    if cells is None and spaces:
        cells = []
        for space in spaces:
            for c in space_entry(found, space).get('footprint') or ():
                if [c[0], c[1]] not in cells:
                    cells.append([c[0], c[1]])
    if not cells and not spaces:
        cells = sorted({(rooms[k].x, rooms[k].y) for k in ids if rooms[k].z == 0}) or [(rooms[ids[0]].x, rooms[ids[0]].y)]
        cells = [list(c) for c in cells]
        if grow > 0:
            ids = grow_rooms(rooms, ids, grow)
    if row is not None:
        slug = row['id'].split('.', 1)[1]
    elif spaces:
        slug = spaces[0].split(':', 1)[1]
    else:
        slug = '%s-%s' % (slug_of(rooms[ids[0]].name), ids[0])
    name = ' and '.join(s.split(':', 1)[1].replace('-', ' ').title() for s in spaces) if spaces else rooms[ids[0]].name
    return {'slug': slug_of(slug), 'name': name, 'spaces': spaces, 'rooms': ids, 'cells': cells, 'row': row, 'source': source}


# --- The place's data ----------------------------------------------------------------------------------------------------------

def lines(text):
    return [line.strip() for line in (text or '').splitlines() if line.strip()]


def room_record(rooms, i, inside):
    r = rooms[i]
    out = {'id': i, 'server': r.server, 'name': r.name, 'cell': [r.x, r.y, r.z], 'area': r.area, 'terrain': r.terrain,
           'description': ' '.join(r.desc.split())}
    if lines(r.contents):
        out['contents'] = lines(r.contents)
    if r.note.strip():
        out['note'] = r.note.strip()
    flags = {k: v for k, v in (('light', r.light), ('sundeath', r.sundeath), ('align', r.align)) if v}
    if r.loadflags:
        flags['load'] = list(r.loadflags)
    if r.mobflags:
        flags['mob'] = list(r.mobflags)
    if flags:
        out['flags'] = flags
    exits = {}
    for e in r.exits:
        if not e.dir:
            continue
        x = {'to': [t for t in e.to if t]}
        x['to_name'] = [rooms[t].name for t in x['to'] if t in rooms]
        if not all(t in inside for t in x['to']):
            x['leaves_place'] = True
        if [f for f in e.flags if f and f != 'EXIT']:
            x['flags'] = [f for f in e.flags if f and f != 'EXIT']
        if [f for f in e.doorflags if f]:
            x['door_flags'] = [f for f in e.doorflags if f]
        if e.doorname:
            x['door'] = e.doorname
        exits[e.dir] = x
    out['exits'] = exits
    return out


def ring_of(rooms, place_ids, cells):
    """The rooms on and around the bed (within a cell of it, storeys -1 to 1) and the rooms the place's exits lead to, outside
    the place: [{id, name, cell, terrain, where, words}]."""
    inside = set(place_ids)
    bed = {(c[0], c[1]) for c in cells}
    out, seen = [], set()
    for r in rooms.values():
        if r.id in inside or abs(r.z) > 1:
            continue
        near = min((max(abs(r.x - x), abs(r.y - y)) for x, y in bed), default=9)
        if near <= 1:
            where = 'on the bed' if (r.x, r.y) in bed else 'beside the bed'
            out.append((r.id, where))
            seen.add(r.id)
    for i in place_ids:
        for e in rooms[i].exits:
            for t in e.to:
                if t and t in rooms and t not in inside and t not in seen:
                    out.append((t, 'reached from %s %s' % (i, e.dir)))
                    seen.add(t)
    rows = []
    for t, where in sorted(out, key=lambda p: (p[1] != 'on the bed', p[1] != 'beside the bed', rooms[p[0]].y, rooms[p[0]].x)):
        r = rooms[t]
        row = {'id': t, 'name': r.name, 'cell': [r.x, r.y, r.z], 'terrain': r.terrain, 'area': r.area, 'where': where,
               'words': ' '.join(r.desc.split())[:320]}
        ways = {e.dir: [x for x in e.to if x in inside] for e in r.exits if any(x in inside for x in e.to)}
        if ways:
            row['into_place'] = {d: {'to': v, 'flags': [f for f in e.flags if f and f != 'EXIT'],
                                     'door_flags': [f for f in e.doorflags if f], 'door': e.doorname}
                                 for e in r.exits for d, v in ways.items() if e.dir == d}
        rows.append(row)
    return rows


def exits_of(rooms, place_ids):
    """The ways out of the place's rooms ({key, from, to, flags, door_flags, door}) and its doors inside."""
    inside = set(place_ids)
    out, doors = [], []
    for i in place_ids:
        for e in rooms[i].exits:
            if not e.dir:
                continue
            row = {'key': '%s %s' % (i, e.dir), 'from': rooms[i].name, 'to': [t for t in e.to if t],
                   'to_name': [rooms[t].name for t in e.to if t in rooms]}
            flags = [f for f in e.flags if f and f != 'EXIT']
            if flags:
                row['flags'] = flags
            if [f for f in e.doorflags if f]:
                row['door_flags'] = [f for f in e.doorflags if f]
            if e.doorname:
                row['door'] = e.doorname
            if not all(t in inside for t in row['to']):
                out.append(row)
            elif 'DOOR' in flags or e.doorname:
                doors.append(row)
    return out, doors


def ways_in(found, spaces, cells, row, rooms=None):
    """The ways into the place the client enters it by (found.json portals of each space, the row's exit table) and whether each
    arrives at the bed (its cell on or beside the bed, or the space's front)."""
    bed = {(c[0], c[1]) for c in cells}
    out = []
    for space in spaces:
        entry = space_entry(found, space)
        for p in entry.get('portals') or ():
            at = p.get('at') or [None, None]
            near = bool(bed) and at[0] is not None and min(max(abs(at[0] - x), abs(at[1] - y)) for x, y in bed) <= 1
            out.append({'space': space, 'key': p['key'], 'at': at, 'by': p.get('by'), 'front': bool(p.get('front')),
                        'icon': p.get('icon'), 'at_bed': bool(near)})
        if entry.get('front') and not any(w['key'] == entry['front'] for w in out):
            real = rooms is None or _exists(rooms, entry['front'])
            out.append({'space': space, 'key': entry['front'], 'front': True, 'at_bed': real,
                        'by': 'front (no portal)' if real else 'front (no portal, and no such exit on the map: the space\'s anchor only)'})
    for e in (row or {}).get('exits') or ():
        if not any(w['key'] == e['key'] for w in out):
            out.append({'key': e['key'], 'by': 'hand row', 'at_bed': True})
    return out


def bed_of(cells, main_side, share=1.0):
    if not cells:
        return {'cells': [], 'none': 'no bed on the map: the place has no outside footprint (an instance with no cell of its own); '
                                      'size the pieces the study names from their words', 'main_side': main_side}
    xs, ys = [c[0] for c in cells], [c[1] for c in cells]
    world = [(max(xs) - min(xs) + 1) * CELL, (max(ys) - min(ys) + 1) * CELL]      # [west-east, south-north]
    room = [round(w * share - 2 * APRON, 2) for w in world]
    model = room if main_side in ('N', 'S') else [room[1], room[0]]               # [across the front, front to back]
    return {'cells': cells, 'metres_world': world, 'share': share, 'apron': APRON, 'room_for_world': room,
            'main_side': main_side, 'room_for_model': model,
            'note': 'world [west-east, south-north]; model [x across the front, z front to back], the front facing the main way'}


def mobs_in(rooms, place_ids, mobs):
    """The mob database's mobs whose room line stands in a room's contents: {key: {names, race, side, rooms}}."""
    by_line = {}
    for key, mob in mobs.items():
        for line in mob.get('room') or ():
            by_line.setdefault(' '.join(line.split()), key)
    out = {}
    for i in place_ids:
        for line in lines(rooms[i].contents):
            key = by_line.get(' '.join(line.split()))
            if key:
                m = out.setdefault(key, {'names': mobs[key].get('names'), 'race': mobs[key].get('race'),
                                         'side': mobs[key].get('side'), 'rooms': []})
                if i not in m['rooms']:
                    m['rooms'].append(i)
    return out


def lore_cards(areas):
    out = {}
    for area in areas:
        path = os.path.join(LORE, slug_of(re.sub(r'^the ', '', area.lower())) + '.md')
        if os.path.isfile(path):
            with open(path, encoding='utf-8') as handle:
                out[area] = handle.read().strip()
    return out


def mentions(spaces, row, files=SWEEP_FILES, limit=12):
    """Lines of the sweep files that name the place's spaces or row (what the census and sweep already say)."""
    needles = list(spaces) + ([row['id']] if row else [])
    out = []
    for path in files:
        full = os.path.join(ROOT, path)
        if not os.path.exists(full) or not needles:
            continue
        with open(full, encoding='utf-8') as handle:
            for line in handle:
                if any(n in line for n in needles):
                    out.append('%s: %s' % (path, line.strip()[:600]))
    return out[:limit]


def draft_row(place, found, rooms, ways, map_path):
    """The row the spec is made from: the hand row where there is one, else tools/gem_draft.py's from the ways in at the bed."""
    if place['row'] is not None:
        row = json.loads(json.dumps(place['row']))
    else:
        view, server = gem_draft.map_view(map_path)
        at_bed = {w['key'] for w in ways if w['at_bed']}
        front = next((w['key'] for w in ways if w.get('front') and w['at_bed']), None)
        row = gem_draft.draft(view, place['rooms'], 'away' if place['spaces'] else 'atop', place['cells'], 'instance_front',
                              server, at_bed if place['spaces'] else None, None, front, place['spaces'][0] if place['spaces'] else None)
    return row


def main_side(row):
    exits = [e for e in row.get('exits') or () if e.get('side') in WORLD_SIDES]
    main = next((e for e in exits if e.get('main')), exits[0] if exits else None)
    return main['side'] if main else 'S'


def piece_info(row):
    if not row or not row.get('piece'):
        return None
    entry = gem_spec.piece_entry(row['piece'])
    keep = {k: entry[k] for k in ('path', 'size', 'height', 'triangles', 'gem', 'source', 'made') if k in entry}
    return {'piece': row['piece'], 'model': row.get('model'), 'entry': keep}


def bundle(place, found, rooms, mobs, map_path, notes=()):
    """Everything one request carries about one place."""
    ids, inside = place['rooms'], set(place['rooms'])
    ways = ways_in(found, place['spaces'], place['cells'], place['row'], rooms)
    row = draft_row(place, found, rooms, ways, map_path)
    share = row.get('share') if isinstance(row.get('share'), (int, float)) else 1.0
    bed = bed_of(place['cells'], main_side(row), share)
    row = dict(row, size=bed.get('room_for_model') or [0.0, 0.0])
    spec = gem_spec.spec_of(row)
    out_exits, doors = exits_of(rooms, ids)
    ring = ring_of(rooms, ids, place['cells'])
    areas = sorted({rooms[i].area for i in ids if rooms[i].area} | {r['area'] for r in ring if r['area']})
    drafted = {o.get('exit') for ops in spec['walls'].values() for o in ops}
    flagged = mapxml.hidden_ways(rooms.values())       # either face of a way (the map often flags only one)
    hidden = sorted(k for k in {w['key'] for w in ways if w['at_bed']} | drafted if k and tuple(k.split(' ', 1)) in flagged)
    head = {'name': place['name'], 'slug': place['slug'], 'spaces': place['spaces'], 'source': place['source'],
            'rooms': len(ids), 'row': place['row'], 'current_model': piece_info(place['row']),
            'already_said': mentions(place['spaces'], place['row'])}
    return {'user_notes': list(notes), 'place': head, 'bed': bed, 'ways_in': ways, 'hidden_at_bed': hidden, 'spec': spec,
            'spec_prompt_lines': gem_spec.prompt_lines(spec), 'exits': out_exits, 'doors_inside': doors,
            'mobs': mobs_in(rooms, ids, mobs), 'areas': areas, 'lore': lore_cards(areas), 'ring': ring,
            'rooms': [room_record(rooms, i, inside) for i in ids]}


def _exists(rooms, key):
    room, direction = key.split(' ', 1)
    return room in rooms and any(e.dir == direction and any(e.to) for e in rooms[room].exits)


def user_text(data, today):
    """The user message: the place's data, one JSON value a part, rooms one a line."""
    parts = ['Write the gem study of this place. Today is %s.' % today, '']
    if data.get('user_notes'):
        parts += ['## The user\'s notes (they win over your own reading of the data below)', '']
        parts += ['- %s' % n for n in data['user_notes']] + ['']
    for key in ('place', 'bed', 'ways_in', 'hidden_at_bed', 'spec', 'spec_prompt_lines', 'exits', 'doors_inside', 'mobs',
                'areas', 'lore'):
        parts += ['## %s' % key, json.dumps(data[key], ensure_ascii=False), '']
    for key in ('ring', 'rooms'):
        parts += ['## %s (%d)' % (key, len(data[key]))] + [json.dumps(r, ensure_ascii=False) for r in data[key]] + ['']
    return '\n'.join(parts)


# --- prepare ---------------------------------------------------------------------------------------------------------------------

def write_job(run, model, effort, system, note, extra=None):
    os.makedirs(os.path.join(run, 'in'), exist_ok=True)
    with open(os.path.join(run, 'system.txt'), 'w', encoding='utf-8') as handle:
        handle.write(system)
    job = {'model': model, 'effort': effort, 'max_tokens': MAX_TOKENS, 'system_file': 'system.txt', 'out_tokens': OUT_TOKENS,
           'note': note}
    job.update(extra or {})
    store_paths.write_json(os.path.join(run, 'job.json'), job)
    return job


def cmd_prepare(a):
    found = json.load(open(a.found, encoding='utf-8'))
    rows = gem_spec.gems_rows(a.gems)
    rooms = load_rooms(a.map)
    by_server = {r.server: r.id for r in rooms.values() if r.server}
    mobs = json.load(open(MOBS, encoding='utf-8'))['mobs']
    today = datetime.date.today().isoformat()
    version = prompt_version(STUDY_PROMPT)
    write_job(a.run, a.model, a.effort, study_system(), 'gem studies %s, tools/gem_study.py prepare' % version,
              {'prompt': version})
    manifest = store_paths.read_json(os.path.join(a.run, 'manifest.json'), missing_ok=True, default={'places': {}})
    manifest.update(prompt=version, map=map_seed.file_name(a.map))
    requests, places = [], []
    for arg in a.places:
        places += ['row:%s' % name for name in top_places(int(arg[4:]))] if arg.startswith('top:') else [arg]
    for arg in places:
        try:
            place = resolve(arg, rows, found, rooms, by_server, tuple(a.rows or ()) + SWEEP_FILES, a.grow)
        except SystemExit as error:
            print('%s: left out: %s' % (arg, error))
            continue
        notes, skip = user_notes(place, a.notes_file)
        if skip:
            print('%s (%s): left out by the user\'s notes: %s' % (arg, place['slug'], skip))
            continue
        data = bundle(place, found, rooms, mobs, a.map, notes + list(a.note or ()))
        text = user_text(data, today)
        with open(os.path.join(a.run, 'in', '%s.txt' % place['slug']), 'w', encoding='utf-8') as handle:
            handle.write(text)
        store_paths.write_json(os.path.join(a.run, 'in', '%s.json' % place['slug']), data)
        manifest['places'][place['slug']] = {'arg': arg, 'name': place['name'], 'spaces': place['spaces'],
                                             'cells': place['cells'], 'bed': data['bed'], 'spec': data['spec'],
                                             'hidden_at_bed': data['hidden_at_bed'], 'rooms': len(place['rooms'])}
        requests.append({'id': place['slug'], 'file': 'in/%s.txt' % place['slug']})
        print('%s <- %s: %s, %d rooms, %d in the ring, bed %s m (room %s), %d ways in at the bed; %d characters, about %d tokens' % (
            place['slug'], arg, place['name'], len(place['rooms']), len(data['ring']), data['bed'].get('metres_world', 'none'),
            data['bed'].get('room_for_model', '-'), sum(1 for w in data['ways_in'] if w['at_bed']), len(text),
            len(text) / claude_batch.CHARS_PER_TOKEN))
    old = []
    path = os.path.join(a.run, 'requests.jsonl')
    if os.path.exists(path):
        old = [json.loads(line) for line in open(path, encoding='utf-8') if line.strip()]
    ids = {r['id'] for r in requests}
    with open(path, 'w', encoding='utf-8') as handle:
        for request in [r for r in old if r['id'] not in ids] + requests:
            handle.write(json.dumps(request) + '\n')
    store_paths.write_json(os.path.join(a.run, 'manifest.json'), manifest)
    print('run %s: %d place(s) on %s at %s; next: tools/gem_study.py submit %s --review' % (
        a.run, len(requests), a.model, a.effort, a.run))
    return 0


# --- submit, wait, cost ----------------------------------------------------------------------------------------------------------

def review_run(run):
    return os.path.join(run, 'review')


def cmd_submit(a):
    job = store_paths.read_json(os.path.join(a.run, 'job.json'))
    if a.review:
        job['review'] = {'model': a.review_model, 'effort': a.review_effort}
        store_paths.write_json(os.path.join(a.run, 'job.json'), job)
    code = claude_batch.main(['submit', a.run] + (['--yes'] if a.yes else []) + (['--limit=%d' % a.limit] if a.limit else []))
    if job.get('review'):
        tokens_in = sum(os.path.getsize(os.path.join(a.run, r['file'])) for r in _requests(a.run)) / claude_batch.CHARS_PER_TOKEN
        tokens_in += len(review_system()) / claude_batch.CHARS_PER_TOKEN * len(_requests(a.run))
        tokens_in += OUT_TOKENS * len(_requests(a.run)) / 2          # the study itself, about half of the writer's output
        print('the review (%s, %s) after it: about %d tokens in, %d out: about $%.2f' % (
            job['review']['model'], job['review']['effort'], tokens_in, OUT_TOKENS * len(_requests(a.run)),
            claude_batch.cost(job['review']['model'], tokens_in, OUT_TOKENS * len(_requests(a.run)))))
    if code or not a.yes or not a.wait:
        return code
    return cmd_wait(a)


def _requests(run):
    path = os.path.join(run, 'requests.jsonl')
    return [json.loads(line) for line in open(path, encoding='utf-8') if line.strip()] if os.path.exists(path) else []


def prepare_review(run):
    """The review's run folder (RUN/review): one request a study that passes its check, the place's data and the study."""
    job = store_paths.read_json(os.path.join(run, 'job.json'))
    sub = review_run(run)
    write_job(sub, job['review']['model'], job['review']['effort'], review_system(),
              'gem study review %s, tools/gem_study.py' % prompt_version(REVIEW_PROMPT), {'prompt': prompt_version(REVIEW_PROMPT)})
    manifest = store_paths.read_json(os.path.join(run, 'manifest.json'))
    requests, skipped = [], []
    for slug, place in sorted(manifest['places'].items()):
        study = answer(run, slug)
        if study is None or check_study(study, place):
            skipped.append(slug)
            continue
        with open(os.path.join(run, 'in', '%s.txt' % slug), encoding='utf-8') as handle:
            data = handle.read()
        with open(os.path.join(sub, 'in', '%s.txt' % slug), 'w', encoding='utf-8') as handle:
            handle.write(data.replace('Write the gem study of this place.', 'Review the gem study of this place.', 1)
                         + '\n## The study to review\n\n' + study + '\n')
        requests.append({'id': slug, 'file': 'in/%s.txt' % slug})
    with open(os.path.join(sub, 'requests.jsonl'), 'w', encoding='utf-8') as handle:
        for request in requests:
            handle.write(json.dumps(request) + '\n')
    if skipped:
        print('review: left out (no study, or it fails its check): %s' % ', '.join(skipped))
    return requests


def cmd_wait(a):
    code = claude_batch.main(['wait', a.run, '--every=%d' % a.every])
    if code:
        return code
    job = store_paths.read_json(os.path.join(a.run, 'job.json'))
    if job.get('review'):
        sub = review_run(a.run)
        # Every passing study gets its review, also one that passed only later (a fixed check); the batch tool
        # sends only the requests with no answer and none in a running batch.
        if not prepare_review(a.run):
            print('review: nothing to send')
            return cmd_cost(a)
        code = claude_batch.main(['submit', sub, '--yes'])
        if code:
            return code
        code = claude_batch.main(['wait', sub, '--every=%d' % a.every])
        if code:
            return code
    return cmd_cost(a)


def usage_of(run):
    return store_paths.read_json(os.path.join(run, 'usage.json'), missing_ok=True,
                                 default={'input': 0, 'output': 0, 'cache_write': 0, 'cache_read': 0, 'dollars': 0.0})


def cmd_cost(a):
    total, answered = 0.0, 0
    for name, run in (('studies', a.run), ('review', review_run(a.run))):
        if not os.path.exists(os.path.join(run, 'job.json')):
            continue
        job, u = store_paths.read_json(os.path.join(run, 'job.json')), usage_of(run)
        n = sum(1 for r in _requests(run) if os.path.exists(os.path.join(run, 'out', '%s.txt' % r['id'])))
        answered = max(answered, n)
        total += u['dollars']
        print('%-8s %s %s: %d answers, %d tokens in (%d cache writes, %d cache reads), %d out: $%.2f' % (
            name, job['model'], job.get('effort'), n, u['input'], u['cache_write'], u['cache_read'], u['output'], u['dollars']))
    print('both passes: $%.2f%s' % (total, ' ($%.2f a place)' % (total / answered) if answered else ''))
    return 0


# --- check ----------------------------------------------------------------------------------------------------------------------

def answer(run, slug):
    path = os.path.join(run, 'out', '%s.txt' % slug)
    if not os.path.exists(path):
        return None
    with open(path, encoding='utf-8') as handle:
        return unfenced(handle.read())


def unfenced(text):
    """The answer without a fence round the whole of it (```markdown ... ```)."""
    text = text.strip()
    m = re.match(r'^```[a-z]*\n(.*)\n```$', text, re.S)
    return (m.group(1) if m else text).strip() + '\n'


def section(text, heading, level=2):
    """The body under `## heading` up to the next heading of the same level (None when missing)."""
    marks = '#' * level
    m = re.search(r'^%s %s[^\n]*\n(.*?)(?=^%s [^#]|\Z)' % (marks, re.escape(heading), marks), text, re.S | re.M)
    return m.group(1) if m else None


def block(text, kind):
    m = re.search(r'```%s\s*\n(.*?)\n```' % kind, text or '', re.S)
    return m.group(1).strip() if m else None


def sentences(text):
    return [s.strip() for s in re.split(r'(?<=[.;])\s+', text) if s.strip()]


def check_prompt(prompt, spec):
    """The rules a machine can see in a picture prompt: rules 2, 11 and 12 of the study prompt."""
    problems = []
    if not prompt.startswith(OPENING):
        problems.append('the prompt does not open with "%s ..."' % OPENING)
    words = len(prompt.split())
    if words > 420 or words < 150:
        problems.append('the prompt has %d words (about 220 to 330)' % words)
    low = prompt.lower()
    for w in gem_words() + list(PROJECT_WORDS):
        if re.search(r'\b%s\b' % re.escape(w), low):
            problems.append('the prompt says "%s"' % w)
    for wall, ops in (spec or {}).get('walls', {}).items():
        if ops:
            continue
        said = [s for s in sentences(low) if re.search(r'\b%s (\([a-z]+\) )?(wall|side|cliff|face|edge|is)\b' % wall, s)
                and re.search(r'unbroken|no (gate|door|gap|opening)|solid', s)]
        if not said:
            problems.append('the solid %s wall is not said strongly ("The %s wall is one unbroken wall with no gate, door, gap or '
                            'opening of any kind.")' % (wall, wall))
    return problems


def check_spec(spec, place):
    """The machine spec against the place: one opening per way in at the bed, widths in their class, no HIDDEN way open, the
    footprint filling the bed."""
    problems = []
    if not isinstance(spec, dict) or not isinstance(spec.get('walls'), dict) or sorted(spec['walls']) != sorted(gem_spec.WALLS):
        return ['the spec has no walls left, front, right and back']
    size, room = spec.get('size'), place['bed'].get('room_for_model')
    if not (isinstance(size, list) and len(size) == 2 and all(isinstance(v, (int, float)) for v in size)):
        problems.append('the spec has no size [x, z]')
    elif room:
        for axis, have, want in zip(('x', 'z'), size, room):
            if not FILL_MIN * want <= have <= FILL_MAX * want:
                problems.append('the footprint %s %g m is not the bed\'s room %g m (%.0f%%; at least %.0f%%)' % (
                    axis, have, want, 100.0 * have / want, 100 * FILL_MIN))
    asked = {o.get('exit') for ops in place['spec']['walls'].values() for o in ops}
    have = [o for ops in spec['walls'].values() for o in ops]
    got = [o.get('exit') for o in have]
    for key in sorted(asked - set(got) - set(place.get('hidden_at_bed', ()))):      # a HIDDEN way may stay plain wall
        problems.append('no opening for the way in %s' % key)
    for key in sorted({k for k in got if got.count(k) > 1}):
        problems.append('more than one opening for %s' % key)
    for o in have:
        if o.get('exit') not in asked:
            problems.append('an opening for %s, which is no way in at the bed' % o.get('exit'))
        if o.get('kind') == 'gate' and o.get('size') == 'small':
            problems.append('%s: a gate is large, cart or great, never small (a person\'s door)' % o.get('exit'))
        lo, hi = gem_spec.WIDTH_RANGE.get(o.get('size'), (0, 0))
        if not isinstance(o.get('width'), (int, float)) or not lo <= o['width'] <= hi:
            problems.append('%s: width %s outside its class %s (%g-%g m)' % (o.get('exit'), o.get('width'), o.get('size'), lo, hi))
        if o.get('exit') in place.get('hidden_at_bed', ()) and (o.get('kind') == 'gap' or not o.get('shut')):
            problems.append('%s is HIDDEN on the map but open in the spec' % o.get('exit'))
    return problems


def check_lore(text):
    problems = []
    for year in re.findall(r'T\.\s?A\.\s?(\d{3,4})', text):
        if int(year) > 2941:
            problems.append('a year after T.A. 2941: %s' % year)
    low = text.lower()
    for phrase in LATER:
        if phrase in low:
            problems.append('names something after T.A. 2941: "%s"' % phrase)
    return problems


def check_study(text, place):
    """The study's problems (an empty list: it passes)."""
    problems = []
    if not text.lstrip().startswith('# Gem study: '):
        problems.append('no title "# Gem study: ..."')
    at = -1
    for heading in SECTIONS:
        m = re.search(r'^## %s' % re.escape(heading), text, re.M)
        if not m:
            problems.append('no section "## %s"' % heading)
        elif m.start() < at:
            problems.append('section "## %s" out of order' % heading)
        else:
            at = m.start()
    five = section(text, '5. The prompt') or ''
    prompt, raw = block(five, 'text'), block(five, 'json')
    if not prompt:
        problems.append('section 5 has no ```text prompt')
    spec = None
    if raw:
        try:
            spec = json.loads(raw)
        except ValueError as error:
            problems.append('section 5\'s spec is no JSON: %s' % error)
    else:
        problems.append('section 5 has no ```json spec')
    if spec is not None:
        problems += check_spec(spec, place)
    if prompt:
        problems += check_prompt(prompt, spec)
    if not re.search(r'target_polycount\D{0,30}\d[\d,]{2,}', five):
        problems.append('section 5 names no target_polycount')
    if not (section(text, '6. Open questions') or '').strip():
        problems.append('section 6 is empty')
    return problems + check_lore(text)


def check_review(text, place):
    problems = []
    body = text if text.lstrip().startswith('## 7.') else None
    if body is None:
        m = re.search(r'^## 7\. Fable review.*', text, re.S | re.M)
        body = m.group(0) if m else ''
    if not body:
        return ['no section "## 7. Fable review"']
    verdict = re.search(r'\*\*Verdict: (%s)' % '|'.join(VERDICTS), body)
    if not verdict:
        problems.append('no verdict (READY, FIXED or NEEDS USER)')
    prompt = block(section(body, 'Corrected prompt', 3), 'text')
    raw = block(section(body, 'Corrected spec', 3), 'json')
    spec = None
    if not prompt:
        problems.append('no corrected prompt')
    try:
        spec = json.loads(raw) if raw else None
    except ValueError as error:
        problems.append('the corrected spec is no JSON: %s' % error)
    if spec is None:
        problems.append('no corrected spec')
    else:
        problems += check_spec(spec, place)
    if prompt:
        problems += check_prompt(prompt, spec)
    return problems + check_lore(body)


def review_parts(text):
    """(the review section without its corrected blocks, the corrected prompt, the corrected spec text, the verdict)."""
    m = re.search(r'^## 7\. Fable review.*', text, re.S | re.M)
    body = m.group(0) if m else text
    prompt = block(section(body, 'Corrected prompt', 3), 'text')
    spec = block(section(body, 'Corrected spec', 3), 'json')
    verdict = re.search(r'\*\*Verdict: (%s)' % '|'.join(VERDICTS), body)
    head = re.split(r'^### Corrected prompt', body, flags=re.M)[0].rstrip() + '\n'
    return head, prompt, spec, verdict.group(1) if verdict else None


def results(run):
    """{slug: (study problems or None, review problems or None)}: None where no answer came."""
    manifest = store_paths.read_json(os.path.join(run, 'manifest.json'))
    job = store_paths.read_json(os.path.join(run, 'job.json'))
    out = {}
    for slug, place in sorted(manifest['places'].items()):
        study = answer(run, slug)
        review = answer(review_run(run), slug) if job.get('review') else None
        out[slug] = (None if study is None else check_study(study, place),
                     None if review is None else check_review(review, place))
    return out


def cmd_check(a):
    job = store_paths.read_json(os.path.join(a.run, 'job.json'))
    again, lines_out, bad = [], [], 0
    for slug, (study, review) in results(a.run).items():
        if study is None:
            again.append(slug)
            lines_out.append('%s: no study' % slug)
        else:
            lines_out += ['%s: study: %s' % (slug, p) for p in study] or ['%s: study passes' % slug]
            if study:
                again.append(slug)
        if job.get('review'):
            if review is None:
                lines_out.append('%s: no review' % slug)
            else:
                lines_out += ['%s: review: %s' % (slug, p) for p in review] or ['%s: review passes' % slug]
        bad += bool(study) or study is None or bool(review)
    with open(os.path.join(a.run, 'again.txt'), 'w', encoding='utf-8') as handle:
        handle.write(''.join(s + '\n' for s in again))
    with open(os.path.join(a.run, 'problems.txt'), 'w', encoding='utf-8') as handle:
        handle.write(''.join(line + '\n' for line in lines_out))
    print('\n'.join(lines_out))
    return 1 if bad else 0


# --- store ----------------------------------------------------------------------------------------------------------------------

def merged(study, review):
    """The study with the review's corrected prompt and spec in section 5 and its section 7 after section 6."""
    if review is None:
        return study.rstrip() + '\n'
    head, prompt, spec, _ = review_parts(review)
    five = section(study, '5. The prompt')
    new = five
    if prompt:
        new = re.sub(r'```text\s*\n.*?\n```', lambda m: '```text\n%s\n```' % prompt, new, count=1, flags=re.S)
    if spec:
        new = re.sub(r'```json\s*\n.*?\n```', lambda m: '```json\n%s\n```' % spec, new, count=1, flags=re.S)
    text = study.replace(five, new, 1) if five else study
    text = re.split(r'^## 7\. ', text, flags=re.M)[0]
    return text.rstrip() + '\n\n' + head.rstrip() + '\n'


def cmd_store(a):
    manifest = store_paths.read_json(os.path.join(a.run, 'manifest.json'))
    job = store_paths.read_json(os.path.join(a.run, 'job.json'))
    today = datetime.date.today().isoformat()
    os.makedirs(a.out, exist_ok=True)
    written = 0
    for slug, (study_problems, review_problems) in results(a.run).items():
        if study_problems is None:
            print('%s: no study, not written' % slug)
            continue
        problems = study_problems + (review_problems or [])
        if job.get('review') and review_problems is None:
            problems.append('no review yet')
        if problems and not a.force:
            print('%s: not written (%d problems; tools/gem_study.py check %s, or --force)' % (slug, len(problems), a.run))
            continue
        review = answer(review_run(a.run), slug) if job.get('review') else None
        text = merged(answer(a.run, slug), review)
        meta = store_paths.read_json(os.path.join(a.run, 'out', '%s.meta.json' % slug), missing_ok=True, default={})
        line = '_Written by %s (effort %s) through the Message Batches API, prompt %s, run `%s`, %s' % (
            meta.get('model') or job['model'], job.get('effort'), manifest.get('prompt'), os.path.basename(os.path.abspath(a.run)), today)
        if review is not None:
            rjob = store_paths.read_json(os.path.join(review_run(a.run), 'job.json'))
            line += '; reviewed by %s (effort %s), prompt %s: the prompt and spec in section 5 are the corrected ones' % (
                rjob['model'], rjob.get('effort'), rjob.get('prompt'))
        text += '\n' + line + ' (tools/gem_study.py)._\n'
        if problems:
            text += '\n## Check problems (stored with --force)\n\n' + ''.join('- %s\n' % p for p in problems)
        path = os.path.join(a.out, '%s.md' % slug)
        with open(path, 'w', encoding='utf-8') as handle:
            handle.write(text)
        written += 1
        print('%s: written to %s' % (slug, path))
    return 0 if written else 1


# --- main -----------------------------------------------------------------------------------------------------------------------

def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('command', choices=('prepare', 'submit', 'wait', 'check', 'store', 'cost'))
    ap.add_argument('args', nargs='+', help='prepare: the places; the others: the run folder')
    ap.add_argument('--run', help='prepare: the run folder')
    ap.add_argument('--map', default='')
    ap.add_argument('--found', default=FOUND)
    ap.add_argument('--gems', default=None)
    ap.add_argument('--rows', action='append', help='prepare: another file of table rows for row:TEXT')
    ap.add_argument('--grow', type=int, default=0, help='prepare: for a place named by rooms (row:TEXT, ids), add up to N '
                    'neighbouring rooms of the same area over exits; or name the rooms yourself: prepare 1234,1235,...')
    ap.add_argument('--note', action='append', help='prepare: words for the place (an earlier try, why it was rejected)')
    ap.add_argument('--notes-file', default=USER_NOTES, help='prepare: the user\'s notes per place (they win over the study\'s reading)')
    ap.add_argument('--model', default=MODEL)
    ap.add_argument('--effort', default=EFFORT)
    ap.add_argument('--review', action='store_true')
    ap.add_argument('--review-model', default=REVIEW_MODEL)
    ap.add_argument('--review-effort', default=EFFORT)
    ap.add_argument('--yes', action='store_true')
    ap.add_argument('--wait', action='store_true')
    ap.add_argument('--limit', type=int, default=0)
    ap.add_argument('--every', type=int, default=60)
    ap.add_argument('--force', action='store_true')
    ap.add_argument('--out', default=STUDIES)
    a = ap.parse_args(argv)
    if a.command == 'prepare':
        if not a.run:
            ap.error('prepare: --run=DIR')
        a.places = a.args
        a.map = a.map or store_paths.map_path()
        return cmd_prepare(a)
    a.run = a.args[0]
    return {'submit': cmd_submit, 'wait': cmd_wait, 'check': cmd_check, 'store': cmd_store, 'cost': cmd_cost}[a.command](a)


if __name__ == '__main__':
    sys.exit(main())
