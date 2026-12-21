#!/usr/bin/env python3
"""A place's people as a generated overlay layer: a room that reads one culture marks its whole PLACE (the user,
2026-11-11, the Numenorean wall kit: 125 of Fornost's 180 and 182 of Tharbad's 201 rooms read nothing, so a kit worn
only where a room's own words name its builders would be a patchwork).

A place is
  - the settlement space a room belongs to (found.json's rules' spaces, with the hand's layout_hand.json spaces over
    them: a hand space's `rooms`/`members` replace, `add` and `remove` change; a rejected one is no space), else
  - the connected run of BUILT rooms round it (terrain CITY or INDOORS, or a room the readings put under a roof), walked
    over exits between built rooms, over rooms no space holds, and stopped at every other room: a field, a road, the
    water, rock, a room whose own words say its walls are not stone, even where that room reads the culture itself.
A place is of a culture when some of its rooms read it and no other culture outnumbers them (a tie between two
cultures is no place). Every room of the place that reads no culture of its own gets `culture` in a room patch; a room's
own reading, whatever it is, wins (MapOverlay.culture_of), so nothing is written for it. A space's wild rooms (a field, a
wood, hills, water, rock) are untouched. A room two places of different cultures claim is left out.

Only the cultures in CULTURES are spread over a place (numenorean for now; main() passes SPREAD); the walker knows none by name.

The reading's own builder, for a room the materials layer gives none (the user, 2026-11-12: "if there is a strong indication of
room or ruins or building origins, use the proper kit"). The materials layer only writes a culture for a room it finds built;
the readings' provenance.built_by row of a walled room (indoors, a tunnel, a cave, a city street, or a roofed room) names its
builder for many more. A row is STRONG, and the room gets its builder (and its quoted state, ruined or abandoned, which picks the
ruined kit) written here, when
  - its basis is stated or implied (the readers' confidence 0.9 and 0.7), or
  - the room's own name or words name the people (WORDS), or
  - its place reads the same culture (the walker above marks the room).
A WEAK row (a guess, a context row from a neighbour, canon lore with no word of the room in it) stays plain, and goes to the
review list (--review=DIR: review.tsv, census.json) with its quote and why it is weak; no read row is dropped. A people with no
wall kit (hobbit, silvan, troll, orc: WallKitRule.CULTURE_KITS) is counted, not written.

  python3 tools/place_culture.py [--map=$MUME_MAP] [--out=data/overlays/place_culture.json] [--check] [--review=DIR]
"""
import argparse
import collections
import copy
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.shared import vocab
from bake.shared import exit_rule  # noqa: E402
from bake.shared import found_layer  # noqa: E402
from bake.inputs import overlay_layer  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402
from bake.inputs import room_reading as rr  # noqa: E402
sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'tools'))
import readings_materials as rm  # noqa: E402

ROOT = rr.ROOT
LAYER = os.path.join(ROOT, 'data', 'overlays', 'place_culture.json')
CULTURES = ('numenorean',)
# The cultures a place's reading spreads over its other rooms (main()), and the ones a reading's own builder is written for:
# the cultures with a wall kit (WallKitRule.CULTURE_KITS; the orcs' is the cave's own and stays with the materials layer).
SPREAD = ('numenorean', 'dwarven', 'elven', 'mannish')
KIT_CULTURES = ('numenorean', 'dwarven', 'elven', 'mannish', 'dunlending')
# Who built it (provenance.built_by) as a culture of the materials layer; hillmen and woodmen are Men.
WHO = dict(rm.CULTURE_OF, mannish_hillmen='mannish', mannish_woodmen='mannish')
CONF = {'stated': 0.9, 'implied': 0.7, 'context': 0.5, 'lore': 0.5, 'guess': 0.3}
STRONG_CONF = 0.7
WALLED_TERRAINS = vocab.terrain("walled")
# The words of a room that name a people (its name, description or contents).
WORDS = {
    'dwarven': re.compile(r'\bdwar(?:f|ves|ven|rows?|vish)\b|\bkhazad|\bdurin'),
    'elven': re.compile(r'\belf\b|\belves\b|\belven\b|\belvish\b|\bnoldor|\bsindar|\beldar\b'),
    'mannish': re.compile(r'\bbree\b|\bbree-|\bhumans?\b|\bmannish\b|\brohirrim\b|\bbeorning|\bwoodmen\b|\bhillmen\b|\bmen of\b'),
    'dunlending': re.compile(r'\bdunlend|\bdunland'),
    'numenorean': re.compile(r'\bnumenor|\bdunedain\b|\barnor|\bcardolan|\barthedain|\brhudaur|\bgondor'),
}
BUILT_TERRAINS = vocab.terrain("town")
WILD_TERRAINS = ('FIELD', 'BRUSH', 'FOREST', 'HILLS', 'MOUNTAINS', 'WATER', 'SHALLOW', 'RAPIDS', 'UNDERWATER', 'CAVERN', 'TUNNEL')
NOT_STONE = ('timber', 'earth', 'hide', 'wattle', 'living_wood', 'living_rock', 'hewn_rock')
ROOFED_SKIES = ('roofed',)


def tally_of(rooms, own):
    return collections.Counter(own[i] for i in rooms if own.get(i))


def verdict(tally, cultures=CULTURES):
    """(culture, why) of a place whose rooms' own readings are `tally`: the culture of `cultures` some rooms read and no other
    culture outnumbers, or ('', why not)."""
    wins = [c for c in cultures if tally.get(c, 0) > 0 and all(n <= tally[c] for n in tally.values())]
    if not wins:
        return '', ('outnumbered' if any(tally.get(c) for c in cultures) else 'none of %s' % '/'.join(cultures))
    if len(wins) > 1:
        return '', 'tie'
    return wins[0], ''


def runs(built, ways, free):
    """The connected runs of `built` rooms among `free` (rooms no space holds), by `ways` {room: [rooms]}; a list of sets."""
    seen, out = set(), []
    for start in sorted(built & free):
        if start in seen:
            continue
        run, todo = {start}, [start]
        while todo:
            i = todo.pop()
            for j in ways.get(i, ()):
                if j in built and j in free and j not in run:
                    run.add(j)
                    todo.append(j)
        seen |= run
        out.append(run)
    return out


def plan(own, built, wild, ways, spaces, names=None, cultures=CULTURES):
    """own {room: culture the room's own reading gives}; built {rooms}; wild {rooms never marked}; ways {room: [rooms]};
    spaces {id: set of rooms}. Returns ({room: (culture, evidence, place)}, report)."""
    names = names or {}
    claims = collections.defaultdict(dict)  # room -> {culture: (evidence, place)}
    report = collections.OrderedDict(places=[], left_out=[])
    places = [(sid, 'space', set(members)) for sid, members in sorted(spaces.items())]
    held = set().union(*spaces.values()) if spaces else set()
    for run in runs(built, ways, set(built) - held):
        if any(own.get(i) for i in run):
            first = min(run)
            places.append(('run of %d built rooms round %s' % (len(run), names.get(first, first)), 'run', run))
    for label, kind, members in places:
        tally = tally_of(members, own)
        culture, why = verdict(tally, cultures)
        if not culture:
            if why == 'outnumbered' or why == 'tie':
                report['left_out'].append('%s: %s %s' % (label, why, dict(tally)))
            continue
        entry = {'place': label, 'kind': kind, 'culture': culture, 'rooms': len(members), 'read': tally[culture], 'marked': 0}
        report['places'].append(entry)
        for i in sorted(members):
            if own.get(i) or i in wild:
                continue
            claims[i][culture] = ('%s, %d of %d rooms read %s: %s' % (
                label, tally[culture], len(members), culture, ', '.join('%s %d' % kv for kv in sorted(tally.items()))), entry)
    rooms = {}
    report['conflicts'] = 0
    for i, by in claims.items():
        if len(by) > 1:
            report['conflicts'] += 1
            continue
        culture, (evidence, entry) = next(iter(by.items()))
        rooms[i] = (culture, evidence)
        entry['marked'] += 1
    return rooms, report


def judge(culture, basis, words, place_culture):
    """(strong, why) for a built_by row of `culture` with `basis`, in a room whose own words are `words` (lower case) and whose
    place reads `place_culture` ('' for none)."""
    if CONF.get(basis, 0.0) >= STRONG_CONF:
        return True, 'basis %s (confidence %.1f)' % (basis, CONF[basis])
    pattern = WORDS.get(culture)
    found = pattern.search(words) if pattern else None
    if found:
        return True, 'the room\'s own words name the people ("%s")' % found.group(0)
    if place_culture == culture:
        return True, 'its place reads %s' % culture
    return False, {'guess': 'a guess, no word of the room names the people',
                   'context': 'a neighbour\'s row (context), no word of the room names the people',
                   'lore': 'canon lore only, no word of the room names the people'}.get(basis, 'basis %s, no word of the room names the people' % basis)


def reader_rows(readings, mm, index):
    """{room id: (culture, who, basis, quote, (state, its basis) or None)}: the first provenance.built_by row of a current reading that
    names a people (not 'natural' or 'unknown'), with the room's strong state (STATE_OF, a quoted basis) where it says one.
    Rows that are no people, or whose reading is not current, are not returned."""
    out = {}
    for key, r in readings.items():
        i = index.get(key)
        if i is None or r.get('text_hash') != rr.text_hash(mm, i):
            continue
        for value, basis, quote in rm.rows(r, 'provenance', 'built_by'):
            who = value.get('who') if isinstance(value, dict) else value
            culture = WHO.get(who) if isinstance(who, str) else None
            if culture:
                state = rm.state_of(r)
                out[i] = (culture, who, basis, quote, (state[0], state[1]) if state else None)
                break
    return out


def classify(reads, own, mm, stonework, roofed, place_of):
    """Sorts the reading rows of rooms that have no culture of their own (`own`): returns (strong, weak, other), each
    {room: (culture, who, basis, quote, state, why)}. `place_of` {room: culture its place reads}. A room counts only where it
    is walled (WALLED_TERRAINS, or roofed) and its walls are stone (`stonework`); `other` is the rest, by why."""
    strong, weak, other = {}, {}, {}
    for i, (culture, who, basis, quote, state) in sorted(reads.items()):
        if own.get(i):
            continue
        room = mm[i]
        if not (room['terrain'] in WALLED_TERRAINS or i in roofed):
            other[i] = (culture, who, basis, quote, state, 'not a walled room (%s)' % room['terrain'])
        elif not stonework.get(i, True):
            other[i] = (culture, who, basis, quote, state, 'walls are not stone')
        elif culture not in KIT_CULTURES:
            other[i] = (culture, who, basis, quote, state, 'no wall kit for this people')
        else:
            words = ' '.join((room.get('name', ''), room.get('desc', ''), room.get('contents', ''))).lower()
            ok, why = judge(culture, basis, words, place_of.get(i, ''))
            (strong if ok else weak)[i] = (culture, who, basis, quote, state, why)
    return strong, weak, other


def materials_entry(entry, culture, basis, quote, state, why):
    """A room's materials with the builder (and state) the reading names added: what the materials layer would have written had it
    found the room built, so the culture's masonry (MaterialRule.CULTURE_MASONRY) follows as for any room that names its builders."""
    out = copy.deepcopy(entry) if entry else {}
    how = out.setdefault('how', {})
    out['culture'] = culture
    # `how` is one of OverlaySchema.MATERIAL_BASES: the reader's own where it is stated or implied, else the room's words or its place.
    how['culture'] = basis if basis in ('stated', 'implied') else 'building' if why.startswith('its place') else 'desc'
    said = 'built by %s (%s) "%s"; %s' % (culture, basis, rm.clip(quote.replace('\n', ' ')), why)
    if state and not out.get('state'):
        out['state'] = state[0]
        how['state'] = state[1]
        said += '; %s (%s)' % state
    out['evidence'] = (out['evidence'] + '; ' if out.get('evidence') else 'place_culture: ') + said
    return out


# ---- the map's side: the only part that reads files ----------------------------------------------------------------
def merged_spaces(found, hand, index):
    """{space id: set of room ids}: found.json's spaces under the hand's (layout_hand.json); keys read through `index`."""
    def ids(keys):
        return {index[k] for k in keys if k in index}
    spaces = {sid: ids(v.get('rooms') or v.get('members') or []) for sid, v in found.items() if not v.get('state') == 'rejected'}
    for sid, v in hand.items():
        if v.get('state') == 'rejected':
            spaces.pop(sid, None)
            continue
        given = v.get('rooms') or v.get('members')
        if given:
            spaces[sid] = ids(given)
        spaces.setdefault(sid, set())
        spaces[sid] |= ids(v.get('add') or [])
        spaces[sid] -= ids(v.get('remove') or [])
    return {sid: m for sid, m in spaces.items() if m}


def layer_of(rooms, read_rooms, keys):
    """The layer's rooms by overlay key `keys` {room id: key}: the place's rooms ({id: (culture, why)}) and the readings' own
    ({id: entry}). The map's own id is no key (it is neither the server id nor the fingerprint)."""
    out = {keys[i]: {'culture': c, 'note': e} for i, (c, e) in sorted(rooms.items())}
    out.update({keys[i]: v for i, v in sorted(read_rooms.items())})
    return out


def review_rows(weak, conflicts, mm):
    """The review list: a line per weak row (and per room the place gave another culture than its reading guessed)."""
    rows = [('room', 'name', 'terrain', 'builder_read', 'basis', 'quote', 'why_weak')]
    for i, (culture, who, basis, quote, state, why) in sorted(weak.items()):
        rows.append((i, mm[i]['name'], mm[i]['terrain'], who, basis, quote, why))
    for i, (culture, who, basis, quote, placed) in sorted(conflicts.items()):
        rows.append((i, mm[i]['name'], mm[i]['terrain'], who, basis, quote,
                     'a weak reading; its place reads %s, which is written instead' % placed))
    return rows


def write_review(folder, weak, conflicts, mm, census):
    os.makedirs(folder, exist_ok=True)
    with open(os.path.join(folder, 'review.tsv'), 'w', encoding='utf-8') as handle:
        for row in review_rows(weak, conflicts, mm):
            handle.write('\t'.join(' '.join(str(c).split()) for c in row) + '\n')
    with open(os.path.join(folder, 'census.json'), 'w', encoding='utf-8') as handle:
        json.dump(census, handle, ensure_ascii=False, indent=1, sort_keys=True)
        handle.write('\n')


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('--map', default=store_paths.map_path())
    ap.add_argument('--out', default=LAYER)
    ap.add_argument('--check', action='store_true', help='fail when the layer on disk is not what the tool writes')
    ap.add_argument('--review', default='', help='write review.tsv (weak rows) and census.json into this folder')
    a = ap.parse_args()
    mm = rr.load(a.map)
    keys, index = rr.by_key(mm)    # the overlay key of each room: mume:<server id> or fp:<fingerprint>, never the map's own id
    overlays = os.path.join(ROOT, 'data', 'overlays')
    materials = store_paths.read_json(os.path.join(overlays, 'readings_materials.json'))['rooms']
    skies = store_paths.read_json(os.path.join(overlays, 'readings_skies.json'))['rooms']
    own, stonework, roofed, entry_of = {}, {}, set(), {}
    for key, v in materials.items():
        i = index.get(key)
        m = v.get('materials') or {}
        if i is None:
            continue
        entry_of[i] = m
        if m.get('culture'):
            own[i] = m['culture']
        stonework[i] = m.get('walls') not in NOT_STONE
    for key, v in skies.items():
        if index.get(key) is not None and v.get('sky') in ROOFED_SKIES:
            roofed.add(index[key])
    reads = reader_rows(rr.stored_readings([rr.READINGS]), mm, index)
    strong, weak, other = classify(reads, own, mm, stonework, roofed, {})
    tally_own = dict(own)
    tally_own.update({i: v[0] for i, v in strong.items()})
    built = {i for i, r in mm.items() if (r['terrain'] in BUILT_TERRAINS or i in roofed) and stonework.get(i, True)
             and r['terrain'] not in WILD_TERRAINS}
    wild = {i for i, r in mm.items() if r['terrain'] in WILD_TERRAINS}
    ways = {i: sorted({j for d, ts in r['exs'].items() if exit_rule.is_exit(r['xf'].get(d, ())) for j in ts if j in mm})
            for i, r in mm.items()}
    spaces = merged_spaces(found_layer.load(os.path.join(overlays, os.path.basename(found_layer.REL)))['spaces'],
                           store_paths.read_json(os.path.join(overlays, 'layout_hand.json'))['spaces'], index)
    rooms, report = plan(tally_own, built, wild, ways, spaces, {i: r['name'] for i, r in mm.items()}, cultures=SPREAD)
    # A weak row its place agrees with is strong (its place reads the same culture); one the place contradicts stays weak and
    # the place's culture is written, as for any room that reads nothing.
    by_place, conflicts = {}, {}
    for i in sorted(weak):
        culture, who, basis, quote, state, why = weak[i]
        if i in rooms and rooms[i][0] == culture:
            by_place[i] = (culture, who, basis, quote, state, 'its place reads %s' % culture)
        elif i in rooms:
            conflicts[i] = (culture, who, basis, quote, rooms[i][0])
    weak = {i: v for i, v in weak.items() if i not in by_place}
    strong = dict(strong)
    strong.update(by_place)
    read_rooms = {}
    for i, (culture, who, basis, quote, state, why) in sorted(strong.items()):
        read_rooms[i] = {'culture': culture, 'materials': materials_entry(entry_of.get(i), culture, basis, quote, state, why),
                         'note': 'reading: %s' % why}
    for i in by_place:
        rooms.pop(i, None)
    census = collections.OrderedDict()
    for group, rows in (('strong', strong), ('weak', weak), ('other', other)):
        count = collections.Counter()
        for i, v in rows.items():
            count['%s: %s' % (v[0], v[5].split(' (')[0] if group != 'strong' else ('place' if i in by_place else v[5].split(' (')[0]))] += 1
        census[group] = dict(sorted(count.items()))
    census['place_spread'] = dict(sorted(collections.Counter(c for c, _ in rooms.values()).items()))
    census['conflicts'] = len(conflicts)
    census['rooms_written'] = len(rooms) + len(read_rooms)
    layer_rooms = layer_of(rooms, read_rooms, keys)
    out = overlay_layer.layer(
        comment=[
            'GENERATED by tools/place_culture.py: a room that reads a culture marks its whole place (the settlement space it '
            'belongs to, else the connected run of built rooms round it, stopping at fields, roads, water and rock); and a walled room whose '
            'reading names its builders strongly (stated or implied, or its own words, or its place), with its `materials` as the materials '
            'layer has them plus the builder; per room `culture` and why in `note`. A room\'s own reading wins and is not written here. A SHIPPED layer '
            '(MapOverlay.DEFAULTS) under readings.json and every hand layer, over the readings\' materials. Never edit by hand: run the tool again.',
            'Rooms written: %d.' % len(layer_rooms)],
        rooms=layer_rooms)
    print(json.dumps(report, ensure_ascii=False, indent=1))
    print(json.dumps(census, ensure_ascii=False, indent=1))
    if a.review:
        write_review(a.review, weak, conflicts, mm, census)
    if a.check:
        with open(a.out, encoding='utf-8') as handle:
            if handle.read() != overlay_layer.text(out):
                print('place_culture: the layer is not what the tool writes', file=sys.stderr)
                sys.exit(1)
        return
    overlay_layer.write_layer(a.out, out)
    print('wrote', a.out, '(%d rooms)' % len(layer_rooms))


if __name__ == '__main__':
    main()
